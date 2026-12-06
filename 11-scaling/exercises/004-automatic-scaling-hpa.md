# Exercise 004 — Automatic Scaling with HPA

**Chapter:** 11 Scaling | **Time:** ~25 min

## Goal

Install the metrics source, put load on an application, and watch a HorizontalPodAutoscaler scale it up — and back down — on its own.

**Needs:** a working cluster. This exercise has its own lab (namespace `autoscale`); it doesn't use `lifecycle`.

## Tasks

**1.** Install **metrics-server** — the small component that measures the CPU and memory of every Pod. The HPA reads its numbers.

Download its manifest, and add one flag: `--kubelet-insecure-tls`. On a kubeadm cluster the kubelet uses a self-signed certificate, and without this flag metrics-server refuses to talk to it.

```bash
mkdir -p ~/labs/11 && cd ~/labs/11
curl -sL -o metrics-server.yaml https://github.com/kubernetes-sigs/metrics-server/releases/download/v0.9.1/components.yaml
sed -i 's/- --metric-resolution=15s/&\n        - --kubelet-insecure-tls/' metrics-server.yaml
grep -A7 "args:" metrics-server.yaml
kubectl apply -f metrics-server.yaml
kubectl rollout status deployment metrics-server -n kube-system
```

Wait about 30 seconds for the first measurement, then:

```bash
kubectl top nodes
kubectl top pods -n kube-system
```

If you see `metrics not available yet`, wait a few more seconds and try again.

**2.** The application. Its page `/cgi-bin/work` burns CPU for a moment on every request. Note the `resources` section — the HPA measures usage **as a percentage of the CPU request**:

```bash
cat > app.yaml <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: autoscale
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cpu-app
  namespace: autoscale
spec:
  replicas: 1
  selector:
    matchLabels:
      app: cpu-app
  template:
    metadata:
      labels:
        app: cpu-app
    spec:
      containers:
        - name: cpu-app
          image: busybox:1.36
          command: ["sh", "-c"]
          args:
            - |
              trap "exit 0" TERM
              mkdir -p /www/cgi-bin
              printf '#!/bin/sh\necho Content-Type: text/plain\necho\ni=0; while [ $i -lt 200000 ]; do i=$((i+1)); done\necho "done by $(hostname)"\n' > /www/cgi-bin/work
              chmod +x /www/cgi-bin/work
              httpd -f -p 8080 -h /www &
              wait
          ports:
            - containerPort: 8080
          resources:
            requests:
              cpu: 100m
            limits:
              cpu: 200m
---
apiVersion: v1
kind: Service
metadata:
  name: cpu-app
  namespace: autoscale
spec:
  selector:
    app: cpu-app
  ports:
    - port: 80
      targetPort: 8080
---
apiVersion: v1
kind: Pod
metadata:
  name: load
  namespace: autoscale
spec:
  containers:
    - name: load
      image: busybox:1.36
      command: ["sleep", "infinity"]
EOF
kubectl apply -f app.yaml
kubectl rollout status deployment cpu-app -n autoscale
kubectl wait --for=condition=Ready pod/load -n autoscale --timeout=60s
kubectl exec -n autoscale load -- wget -qO- http://cpu-app/cgi-bin/work
```

**3.** The HPA: keep the average CPU of `cpu-app` around **50% of its request**, with 1 to 5 replicas:

```bash
cat > hpa.yaml <<'EOF'
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: cpu-app
  namespace: autoscale
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: cpu-app
  minReplicas: 1
  maxReplicas: 5
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 50
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 60
EOF
kubectl apply -f hpa.yaml
sleep 30
kubectl get hpa -n autoscale
```

**4.** Open a **second terminal** on the VM and watch:

```bash
watch -n2 kubectl get hpa,pods -n autoscale
```

**5.** Back in the first terminal — put load on the app: two request loops inside the `load` Pod, each one stopped by `timeout` after 3 minutes. Watch terminal 2 meanwhile:

```bash
kubectl exec -n autoscale load -- sh -c 'for n in 1 2; do timeout 180 sh -c "while true; do wget -qO- http://cpu-app/cgi-bin/work >/dev/null; done" & done; wait'
```

While it runs, in a third terminal (or right after it ends):

```bash
kubectl top pods -n autoscale
kubectl describe hpa cpu-app -n autoscale | tail -8
```

**6.** The load stopped when the command in task 5 ended. Keep watching terminal 2 for **2–3 more minutes**.

## Questions

1. What did `kubectl top pods -n kube-system` show? Which component makes `kubectl top` work?
2. Before the load, what was the `TARGETS` column of the HPA (for example `cpu: 0%/50%`)? What do the two numbers mean?
3. During the load: how high did the CPU go, and how many replicas did the HPA create? Did it reach `maxReplicas`?
4. What did the `Events` in `kubectl describe hpa` say?
5. After the load stopped: how long did it take until replicas went down? Why not at once?
6. Delete the `resources.requests` section from the Deployment in your head. Why would the HPA stop working?
7. Who changes `spec.replicas` of the Deployment now? What happens if you also run `kubectl scale` by hand?

<details>
<summary>Solution</summary>

1. The CPU (in millicores, `m`) and memory each Pod uses right now. **metrics-server** collects it from the kubelet on every node and serves it through the Kubernetes API (`metrics.k8s.io`). Without it, `kubectl top` and the HPA have nothing to read.
2. Around `cpu: 0%/50%` — current average usage / target, both as a percentage of the CPU **request** (100m). 50% = 50m on average per Pod.
3. Well above 50% — with one Pod it runs at its limit (200m = 200% of the request). The HPA added replicas, usually up to the maximum of 5. More replicas share the same load, so each one uses less CPU (in the test: about 60–90m per Pod). It hit `maxReplicas`: `describe` shows the condition `ScalingLimited True TooManyReplicas` — the HPA wanted more Pods but was not allowed.
4. Lines like `New size: 4; reason: cpu resource utilization (percentage of request) above target`, and then `New size: 5`. The HPA records every scaling decision as an event. You may also see `FailedGetResourceMetric` at the start — the first minute before metrics-server had numbers for the new Pod.
5. About a minute or two — the `stabilizationWindowSeconds: 60` we set, plus the time the metrics take to drop. The HPA waits so it doesn't remove Pods during a short pause and add them back seconds later ("flapping"). The default window is **5 minutes**; we shortened it for the lab.
6. Utilization is a percentage **of the request**. With no request there is nothing to divide by — the HPA shows `<unknown>` and does not scale.
7. The **HPA controller** (part of kube-controller-manager) — it is one more reconciliation loop (chapter 02) that writes `replicas`. A manual `kubectl scale` is overwritten by the HPA at its next check. Also don't keep `replicas:` in a file you re-apply — it would fight the HPA.

</details>

## Cleanup

Remove the lab. Keep metrics-server — `kubectl top` is useful from now on, and later chapters can use it:

```bash
cd ~/labs/11
kubectl delete -f hpa.yaml
kubectl delete -f app.yaml
```

To remove metrics-server too (only if you want to): `kubectl delete -f metrics-server.yaml`.
