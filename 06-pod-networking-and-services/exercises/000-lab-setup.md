# Exercise 000 — Lab Setup

**Chapter:** 06 Pod Networking & Services | **Time:** ~5 min

## Goal

Create the lab used by all the exercises of this chapter (and chapter 07): two client Pods and a small web app that answers with its own Pod name.

## Tasks

**1.** Create the manifest:

```bash
mkdir -p ~/labs/06 && cd ~/labs/06
cat > lab.yaml <<EOF
apiVersion: v1
kind: Namespace
metadata:
  name: networking
---
apiVersion: v1
kind: Pod
metadata:
  name: pod-a
  namespace: networking
  labels:
    role: client
spec:
  containers:
    - name: shell
      image: busybox:1.36
      command: ["sleep", "infinity"]
---
apiVersion: v1
kind: Pod
metadata:
  name: pod-b
  namespace: networking
  labels:
    role: client
spec:
  containers:
    - name: shell
      image: busybox:1.36
      command: ["sleep", "infinity"]
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  namespace: networking
spec:
  replicas: 3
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
          # a tiny web server that answers with the Pod's name
          command: ["sh", "-c", "mkdir -p /www && hostname > /www/index.html && httpd -f -p 8080 -h /www"]
          ports:
            - containerPort: 8080
EOF
```

**2.** Apply and wait:

```bash
kubectl apply -f lab.yaml
kubectl wait -n networking --for=condition=Ready pod --all --timeout=120s
kubectl get pods -n networking -o wide
```

**3.** Save typing — make `networking` your default namespace for now:

```bash
kubectl config set-context --current --namespace=networking
kubectl get pods
```

## Questions

1. How many Pods are running, and what are their IPs? Do they all come from the same range?
2. What does the `web` container answer with? (Look at its `command`.)
3. What did `kubectl config set-context --current --namespace=networking` change?

<details>
<summary>Solution</summary>

1. Five (`pod-a`, `pod-b`, 3× `web`), all from `10.244.0.0/24` — the Pod slice of this node.
2. Its own hostname, which is the Pod name. That will show us which Pod answered a request.
3. The default namespace in your kubeconfig. `kubectl get pods` now means `-n networking`. Switch back at the end of chapter 07 with `--namespace=default`.

</details>

## Cleanup

None — keep the lab for the next exercises.
