# Exercise 002 — Names and Namespaces

**Chapter:** 07 Kubernetes DNS | **Time:** ~15 min

## Goal

Reach Services by name — in the same namespace and in another namespace — and find out which forms of the name work where.

**Needs:** the `networking` lab with the `web` Service.

## Tasks

**1.** Resolve and call `web` from `pod-a` (same namespace):

```bash
kubectl exec -n networking pod-a -- nslookup web.networking.svc.cluster.local
kubectl get svc web -n networking
kubectl exec -n networking pod-a -- wget -qO- http://web
```

**2.** Create a second application in another namespace. One file holds three objects: the Namespace, the Deployment and its Service. Note `namespace: shop` on the Deployment and the Service — a Service lives in the same namespace as its Pods:

```bash
cd ~/labs/06
cat > shop-api.yaml <<'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: shop
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api
  namespace: shop
spec:
  replicas: 1
  selector:
    matchLabels:
      app: api
  template:
    metadata:
      labels:
        app: api
    spec:
      containers:
        - name: api
          image: busybox:1.36
          command: ["sh", "-c", "mkdir -p /www && echo api-in-shop > /www/index.html && httpd -f -p 8080 -h /www"]
          ports:
            - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: api
  namespace: shop
spec:
  selector:
    app: api
  ports:
    - port: 80
      targetPort: 8080
EOF
kubectl apply -f shop-api.yaml
kubectl rollout status deployment api -n shop
```

`kubectl apply` creates the objects in the order of the file — the Namespace first, so the other two have somewhere to live.

**3.** Call it from `pod-a` with three forms of the name:

```bash
kubectl exec -n networking pod-a -- wget -qO- -T 3 http://api
kubectl exec -n networking pod-a -- wget -qO- -T 3 http://api.shop
kubectl exec -n networking pod-a -- wget -qO- -T 3 http://api.shop.svc.cluster.local
```

**4.** And the other way — from a Pod in `shop` to `web`:

```bash
kubectl run client -n shop --rm -it --image=busybox:1.36 --restart=Never -- wget -qO- -T 3 http://web.networking
```

**5.** An external name:

```bash
kubectl exec -n networking pod-a -- nslookup google.com
```

## Questions

1. In task 1, which IP did DNS return — a Pod IP or the ClusterIP?
2. In task 3, which forms worked and which failed? Why?
3. What did task 4 need, and why?
4. Who answered for `google.com` — CoreDNS itself, or somebody else?
5. You deploy the same app to namespaces `dev` and `prod`. Both call `http://db`. Which `db` does each one reach? Why is that useful?

<details>
<summary>Solution</summary>

1. The **ClusterIP** of the `web` Service. kube-proxy picks the Pod later.
2. `api` failed (`bad address 'api'`): the short name is searched only as `api.networking...`. `api.shop` and the full name worked.
3. `web.networking` — `client` runs in `shop`, so a short `web` would be searched in `shop`.
4. CoreDNS received it, saw it is not in `cluster.local`, and **forwarded** it to the node's DNS server.
5. Each one reaches the `db` in **its own** namespace (the search list starts with the Pod's namespace). The same manifests work in every environment without changing names.

</details>

## Cleanup

Keep the `shop` namespace for the next exercise.
