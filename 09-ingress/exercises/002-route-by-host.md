# Exercise 002 — Route by Host

**Chapter:** 09 Ingress | **Time:** ~15 min

## Goal

Serve two applications through one entry point, chosen by host name — and open them in your browser.

**Needs:** Traefik from exercise 001.

## Tasks

**1. (VM)** Create two small apps, `shop` and `blog`, each with a Service. Each app answers on `/` and on `/<its-name>/`. Four objects in one file, separated by `---`. The Ingress (task 2) sends traffic to the Services, not to the Pods directly.

Note the quoted `'EOF'` — it keeps `$(hostname)` inside the file, so each Pod runs it at start:

```bash
cd ~/labs/09
cat > apps.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: shop
spec:
  replicas: 1
  selector:
    matchLabels:
      app: shop
  template:
    metadata:
      labels:
        app: shop
    spec:
      containers:
        - name: shop
          image: busybox:1.36
          command: ["sh", "-c", "mkdir -p /www/shop && echo \"shop: $(hostname)\" | tee /www/index.html > /www/shop/index.html && httpd -f -p 8080 -h /www"]
          ports:
            - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: shop
spec:
  selector:
    app: shop
  ports:
    - port: 80
      targetPort: 8080
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: blog
spec:
  replicas: 1
  selector:
    matchLabels:
      app: blog
  template:
    metadata:
      labels:
        app: blog
    spec:
      containers:
        - name: blog
          image: busybox:1.36
          command: ["sh", "-c", "mkdir -p /www/blog && echo \"blog: $(hostname)\" | tee /www/index.html > /www/blog/index.html && httpd -f -p 8080 -h /www"]
          ports:
            - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: blog
spec:
  selector:
    app: blog
  ports:
    - port: 80
      targetPort: 8080
EOF
kubectl apply -f apps.yaml
kubectl rollout status deployment shop
kubectl rollout status deployment blog
```

**2. (VM)** Write the Ingress:

```bash
cat > hosts-ingress.yaml <<EOF
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: by-host
spec:
  ingressClassName: traefik
  rules:
    - host: shop.local
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: shop
                port:
                  number: 80
    - host: blog.local
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: blog
                port:
                  number: 80
EOF
kubectl apply -f hosts-ingress.yaml
sleep 3
kubectl get ingress by-host
kubectl describe ingress by-host | grep -A6 "^Rules"
```

**3. (VM)** Test with a `Host` header:

```bash
curl -s -H "Host: shop.local" http://localhost:30080
curl -s -H "Host: blog.local" http://localhost:30080
curl -s -w " [%{http_code}]\n" -H "Host: other.local" http://localhost:30080
curl -s -w " [%{http_code}]\n" http://localhost:30080
```

**4. (Host)** Add the names to your laptop's hosts file:

- macOS / Linux: `sudo nano /etc/hosts`
- Windows (Notepad as Administrator): `C:\Windows\System32\drivers\etc\hosts`

Add one line:

```text
<VM-IP>  shop.local blog.local
```

Then in the browser open `http://shop.local:30080` and `http://blog.local:30080`.

**5. (VM)** See the requests in the controller log:

```bash
kubectl logs -n traefik deploy/traefik --tail=5
```

## Questions

1. What did the `Host: other.local` and the no-Host requests return? Why?
2. Which header does Traefik use to choose the app? How does `curl -H` imitate a browser?
3. Why did you need the hosts-file line on the laptop?
4. In the access log, which address does Traefik forward to — the Service ClusterIP or a Pod IP?
5. Add a third app now. What do you need to change on the network/firewall side?

<details>
<summary>Solution</summary>

1. `404 page not found` — no rule matches that host, so Traefik answers itself.
2. The `Host:` header. A browser sends `Host: shop.local` because you typed that name in the URL; `curl -H` sets the same header by hand.
3. The browser must turn `shop.local` into the VM's IP. There is no real DNS record, so the hosts file does it.
4. A **Pod IP** (`http://10.244.0.x:8080`). Traefik reads the Service's EndpointSlice and load-balances to the Pods itself.
5. Nothing — one more rule in an Ingress. The entry point (30080) stays the same.

</details>

## Cleanup

```bash
kubectl delete -f hosts-ingress.yaml
```

Keep `shop`, `blog` and Traefik for the next exercise.
