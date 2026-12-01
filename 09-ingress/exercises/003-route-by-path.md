# Exercise 003 — Route by Path

**Chapter:** 09 Ingress | **Time:** ~10 min

## Goal

Serve both apps under one host name, chosen by URL path.

**Needs:** Traefik, `shop` and `blog` from exercise 002.

## Tasks

**1.** Write the Ingress:

```bash
cd ~/labs/09
cat > paths-ingress.yaml <<EOF
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: by-path
spec:
  ingressClassName: traefik
  rules:
    - host: site.local
      http:
        paths:
          - path: /shop
            pathType: Prefix
            backend:
              service:
                name: shop
                port:
                  number: 80
          - path: /blog
            pathType: Prefix
            backend:
              service:
                name: blog
                port:
                  number: 80
EOF
kubectl apply -f paths-ingress.yaml
sleep 3
```

**2.** Test four paths:

```bash
for p in /shop/ /blog/ /shop /other; do
  echo -n "$p -> "
  curl -s -w " [%{http_code}]\n" -H "Host: site.local" http://localhost:30080$p
done
```

**3.** Change `/shop` to `pathType: Exact` and test again:

```bash
sed -i '0,/pathType: Prefix/s//pathType: Exact/' paths-ingress.yaml
grep -B1 pathType paths-ingress.yaml
kubectl apply -f paths-ingress.yaml
sleep 3
curl -s -w " [%{http_code}]\n" -H "Host: site.local" http://localhost:30080/shop/
```

## Questions

1. Which paths reached which app? What did `/other` return?
2. `/shop` (no slash) returned `302`. Who sent the redirect — Traefik or the app? (Hint: `curl -sI -H "Host: site.local" http://localhost:30080/shop`.)
3. Why does each app need to serve its own path (`/shop/...`) for this to work?
4. After switching to `Exact`, why did `/shop/` stop matching?
5. When would you choose path routing instead of host routing?

<details>
<summary>Solution</summary>

1. `/shop/` → shop, `/blog/` → blog, `/other` → `404` from Traefik (no rule).
2. The app (busybox httpd): `/shop` is a folder, so it redirects to `/shop/`. Traefik passed the request through unchanged.
3. The Ingress forwards the **full** path. The app receives `/shop/` and must have content there. (Controllers can strip the prefix, but that is a controller-specific feature.)
4. `Exact` matches only the string `/shop` — `/shop/` is different.
5. When several services must live under one domain (one certificate, one origin for a web front end and its API): `example.com/` and `example.com/api`.

</details>

## Cleanup

```bash
kubectl delete -f paths-ingress.yaml
```
