# Exercise 005 — Fix a Broken Service

**Chapter:** 03 Resources, Labels & Selectors | **Time:** ~15 min

## Goal

A Service sends traffic nowhere. Find the label mismatch and fix it.

## Tasks

**1.** Clean up the old Service and create the broken app:

```bash
kubectl delete svc hello --ignore-not-found
mkdir -p ~/labs/03 && cd ~/labs/03
cat > shop.yaml <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: shop
spec:
  replicas: 2
  selector:
    matchLabels:
      app: shop
  template:
    metadata:
      labels:
        app: shop
        tier: frontend
    spec:
      containers:
        - name: nginx
          image: nginx:1.27
---
apiVersion: v1
kind: Service
metadata:
  name: shop
spec:
  selector:
    app: shop
    tier: front-end
  ports:
    - port: 80
EOF
kubectl apply -f shop.yaml
kubectl rollout status deployment shop
```

**2.** Test the Service from inside the cluster:

```bash
kubectl run test --rm -it --image=busybox:1.36 --restart=Never -- wget -qO- -T 3 http://shop
```

**3.** Investigate. Use only these commands:

```bash
kubectl get endpointslices -l kubernetes.io/service-name=shop
kubectl describe svc shop | grep -E "Selector|Endpoints"
kubectl get pods -l app=shop --show-labels
```

**4.** Find the mismatch, fix **`shop.yaml`**, and apply it again:

```bash
nano shop.yaml
kubectl apply -f shop.yaml
```

**5.** Test again (repeat task 2).

## Questions

1. What did the test in task 2 print?
2. How many endpoints did the Service have? How did you know?
3. Which label did not match? Which object did you fix — the Service or the Deployment? Why that one?
4. Why did the Deployment still run 2 healthy Pods while the Service was broken?

<details>
<summary>Solution</summary>

1. `wget: can't connect to remote host (10.x.x.x): Connection refused`. The name `shop` resolved to the Service IP, but there was no Pod behind it. After the fix it prints the nginx welcome page.
2. Zero. The EndpointSlice shows `<unset>` under `ENDPOINTS`, and `describe` shows `Endpoints:` empty.
3. The Service wants `tier=front-end`, the Pods have `tier=frontend`. Fix the **Service** selector (`tier: frontend`): changing the Pod labels would change the Pod template and roll out new Pods for no reason.
4. The Deployment and the Service are independent. The Deployment's own selector (`app=shop`) matched fine. Only the Service's query found nothing.

</details>

## Cleanup

```bash
kubectl delete -f shop.yaml
rm -f ~/labs/03/shop.yaml ~/labs/03/hello-svc.yaml
```
