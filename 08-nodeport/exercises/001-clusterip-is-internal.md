# Exercise 001 — ClusterIP Is Internal

**Chapter:** 08 NodePort | **Time:** ~10 min

## Goal

Deploy an app behind a normal ClusterIP Service and prove that it cannot be reached from your host machine.

You need **two places** to type commands:

- **VM** — the Ubuntu VM (SSH session).
- **Host** — a terminal (or browser) on your laptop, **outside** the VM.

## Tasks

**1. (VM)** Deploy the app — it answers with its Pod name:

```bash
mkdir -p ~/labs/08 && cd ~/labs/08
cat > web.yaml <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
spec:
  replicas: 2
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
        - name: web
          image: busybox:1.36
          command: ["sh", "-c", "mkdir -p /www && hostname > /www/index.html && httpd -f -p 8080 -h /www"]
          ports:
            - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 8080
EOF
kubectl apply -f web.yaml
kubectl rollout status deployment web
```

**2. (VM)** Call it from inside — from the node:

```bash
kubectl get svc web
curl -s http://$(kubectl get svc web -o jsonpath='{.spec.clusterIP}')
ip -4 -br addr
```

Write down the **ClusterIP** and the VM's main IP (for example `172.16.71.10`).

If `curl` prints nothing the first time, wait 3 seconds and try again — kube-proxy needs a moment to write the rules for a new Service.

**3. (Host)** Try the same from your laptop:

```bash
curl -m 5 http://<ClusterIP>
ping -c 2 <VM-IP>
```

**4. (VM)** Try a `LoadBalancer` Service. Compare it with the `web` Service in `web.yaml` — only the name and one line, `type: LoadBalancer`, are different:

```bash
cat > web-lb.yaml <<EOF
apiVersion: v1
kind: Service
metadata:
  name: web-lb
spec:
  type: LoadBalancer
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 8080
EOF
kubectl apply -f web-lb.yaml
kubectl get svc web-lb
```

## Questions

1. Did the ClusterIP work from the VM? From the host?
2. Could the host ping the VM? So why could it not reach the ClusterIP?
3. What is the `EXTERNAL-IP` of `web-lb`? Why? Look at its `PORT(S)` column — what else did Kubernetes create?

<details>
<summary>Solution</summary>

1. From the VM: yes (kube-proxy rules exist on the node). From the host: no — a timeout or a connection error.
2. Yes — the VM's IP is on a network the host knows. The ClusterIP range (`10.96.0.0/12`) is not: the host has no route to it, and outside the node no rule translates it.
3. `<pending>` forever — there is no cloud load balancer on a VM. `PORT(S)` shows `80:3xxxx/TCP`: a LoadBalancer Service is a NodePort Service too.

</details>

## Cleanup

```bash
kubectl delete -f web-lb.yaml
```

Keep `web` for the next exercise.
