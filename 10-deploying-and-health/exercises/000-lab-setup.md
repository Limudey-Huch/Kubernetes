# Exercise 000 — Lab Setup

**Chapter:** 10 Deploying & Health | **Time:** ~5 min

## Goal

Create the `lifecycle` lab used in chapters 10, 11 and 12: a small demo app with probes, a Service, and a client Pod.

The demo app (busybox):

| URL | Answer |
|---|---|
| `/` | `Pod: <pod-name>  Version: <VERSION>` |
| `/cgi-bin/increment` | Adds 1 to a counter kept **inside the container**, and prints it |
| `/healthz` | Exists only after `START_DELAY` seconds (used by startup and liveness probes) |
| `/ready` | Exists only after `START_DELAY` seconds (used by the readiness probe) |

Because `/healthz` and `/ready` are plain files, you can "break" the app with `rm` and "fix" it with `touch`.

## Tasks

**1.** Write the manifest. Note the quoted `'EOF'` — it keeps the `$` signs inside the file:

```bash
mkdir -p ~/labs/10 && cd ~/labs/10
cat > demo.yaml <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: lifecycle
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: demo
  namespace: lifecycle
spec:
  replicas: 1
  selector:
    matchLabels:
      app: demo
  template:
    metadata:
      labels:
        app: demo
    spec:
      containers:
        - name: demo
          image: busybox:1.36
          env:
            - name: VERSION
              value: v1
            - name: START_DELAY
              value: "20"
          command: ["sh", "-c"]
          args:
            - |
              trap "exit 0" TERM
              mkdir -p /www/cgi-bin
              echo "Pod: $(hostname)  Version: $VERSION" > /www/index.html
              printf '#!/bin/sh\necho Content-Type: text/plain\necho\nn=$(cat /tmp/count 2>/dev/null || echo 0)\nn=$((n+1))\necho $n > /tmp/count\necho "Pod: $(hostname)  Counter: $n"\n' > /www/cgi-bin/increment
              chmod +x /www/cgi-bin/increment
              httpd -f -p 8080 -h /www &
              sleep $START_DELAY
              touch /www/healthz /www/ready
              wait
          ports:
            - containerPort: 8080
          startupProbe:
            httpGet:
              path: /healthz
              port: 8080
            periodSeconds: 2
            failureThreshold: 30
          readinessProbe:
            httpGet:
              path: /ready
              port: 8080
            periodSeconds: 2
          livenessProbe:
            httpGet:
              path: /healthz
              port: 8080
            periodSeconds: 3
            failureThreshold: 2
---
apiVersion: v1
kind: Service
metadata:
  name: demo
  namespace: lifecycle
spec:
  selector:
    app: demo
  ports:
    - port: 80
      targetPort: 8080
---
apiVersion: v1
kind: Pod
metadata:
  name: client
  namespace: lifecycle
spec:
  containers:
    - name: client
      image: busybox:1.36
      command: ["sleep", "infinity"]
EOF
```

**2.** Read the probe section and answer the questions **before** you apply.

## Questions

1. Which URL does each probe check? Which two probes use the same URL?
2. How long may the app take to start before the startup probe gives up?
3. Once running, how quickly will a broken `/healthz` lead to a restart?
4. What does `trap "exit 0" TERM` do, and why is it there?

<details>
<summary>Solution</summary>

1. startup → `/healthz`, readiness → `/ready`, liveness → `/healthz`. Startup and liveness share `/healthz`.
2. `failureThreshold × periodSeconds` = 30 × 2 s = **60 seconds**.
3. `failureThreshold × periodSeconds` = 2 × 3 s ≈ **6 seconds**.
4. When Kubernetes stops the container it sends `SIGTERM`. A shell running as PID 1 ignores it by default, so Kubernetes would wait the full grace period (30 s) and then kill it. The `trap` makes the app exit at once.

</details>

## Cleanup

None — apply it in exercise 001.
