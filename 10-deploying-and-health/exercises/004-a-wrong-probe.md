# Exercise 004 — A Wrong Probe

**Chapter:** 10 Deploying & Health | **Time:** ~15 min

## Goal

A perfectly healthy nginx keeps restarting. Find the mistake in its probe and fix it.

## Tasks

**1.** Deploy it:

```bash
cd ~/labs/10
cat > restless.yaml <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: restless
  namespace: lifecycle
spec:
  replicas: 1
  selector:
    matchLabels:
      app: restless
  template:
    metadata:
      labels:
        app: restless
    spec:
      containers:
        - name: nginx
          image: nginx:1.27
          ports:
            - containerPort: 80
          livenessProbe:
            httpGet:
              path: /health
              port: 80
            periodSeconds: 3
            failureThreshold: 2
EOF
kubectl apply -f restless.yaml
```

**2.** Wait a minute and a half, then look:

```bash
sleep 90
kubectl get pods -n lifecycle -l app=restless
```

**3.** Investigate:

```bash
kubectl describe pod -n lifecycle -l app=restless | grep -E "Liveness:|Unhealthy|Killing|Back-off" | tail -5
kubectl logs -n lifecycle deployment/restless --tail=3
```

**4.** Is nginx itself fine? Read the access log of the **previous** (killed) container — the probe requests are in it:

```bash
kubectl logs -n lifecycle deployment/restless --previous | grep kube-probe | tail -3
```

**5.** Fix the probe in `restless.yaml` (nginx serves `/`, not `/health`), apply, and check that restarts stop:

```bash
sed -i 's#path: /health#path: /#' restless.yaml
kubectl apply -f restless.yaml
kubectl rollout status deployment restless -n lifecycle
sleep 20
kubectl get pods -n lifecycle -l app=restless
```

## Questions

1. What `STATUS` and how many `RESTARTS` did you see after 90 seconds?
2. Which status code did the probe get? Where did you see it (two places)?
3. Was nginx actually broken?
4. What does `CrashLoopBackOff` mean here, even though nothing crashed?
5. Why did the fix create a new Pod instead of just changing the probe in the old one?

<details>
<summary>Solution</summary>

1. Several restarts, and often `CrashLoopBackOff` between them.
2. `404` — in the `Unhealthy` events (`Liveness probe failed: HTTP probe failed with statuscode: 404`) and in the nginx log (`"GET /health HTTP/1.1" 404 ... "kube-probe/1.36"`).
3. No. nginx was running and answering every probe — with `404`, because `/health` does not exist. The probe asked the wrong question.
4. The container keeps getting restarted, so the kubelet waits longer and longer before each restart (back-off). It does not matter whether the container crashed or was killed by a probe.
5. Probes are part of the Pod **template**. Changing the template means a new ReplicaSet and new Pods (chapter 02).

</details>

## Cleanup

```bash
kubectl delete -f restless.yaml
```

Keep the `lifecycle` lab for chapter 11.
