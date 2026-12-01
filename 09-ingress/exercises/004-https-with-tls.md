# Exercise 004 — HTTPS with TLS

**Chapter:** 09 Ingress | **Time:** ~15 min

## Goal

Serve `shop.local` over HTTPS with your own certificate, terminated by the Ingress controller.

**Needs:** Traefik and `shop` from exercise 002.

## Tasks

**1.** Create a self-signed certificate for `shop.local`:

```bash
cd ~/labs/09
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout tls.key -out tls.crt \
  -subj "/CN=shop.local" -addext "subjectAltName=DNS:shop.local"
ls -l tls.*
```

**2.** Store it in a TLS Secret. A Secret keeps its values **base64-encoded** under `data:`, so the manifest takes the two files through `base64`. The `EOF` is **not** quoted here, so the shell fills in the `$(...)` while writing the file:

```bash
cat > shop-tls.yaml <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: shop-tls
type: kubernetes.io/tls
data:
  tls.crt: $(base64 -w0 tls.crt)
  tls.key: $(base64 -w0 tls.key)
EOF
head -c 300 shop-tls.yaml; echo
kubectl apply -f shop-tls.yaml
kubectl get secret shop-tls
kubectl describe secret shop-tls
```

| Field | Meaning |
|---|---|
| `type: kubernetes.io/tls` | A TLS Secret — Kubernetes checks that it has these two keys |
| `tls.crt` | The certificate, base64-encoded |
| `tls.key` | The private key, base64-encoded |

base64 is an **encoding**, not encryption — anyone who can read the Secret can decode it. That is why `shop-tls.yaml` holds a private key and must never be committed to Git.

**3.** An Ingress with a `tls` section:

```bash
cat > tls-ingress.yaml <<EOF
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: shop-tls
spec:
  ingressClassName: traefik
  tls:
    - hosts:
        - shop.local
      secretName: shop-tls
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
EOF
kubectl apply -f tls-ingress.yaml
sleep 3
kubectl get ingress shop-tls
```

**4.** Test HTTPS on NodePort 30443. `--resolve` makes curl use the VM IP for `shop.local` without a hosts file:

```bash
curl -s --resolve shop.local:30443:127.0.0.1 https://shop.local:30443
curl -s --cacert tls.crt --resolve shop.local:30443:127.0.0.1 https://shop.local:30443
curl -sk -v --resolve shop.local:30443:127.0.0.1 https://shop.local:30443 2>&1 | grep -E "subject:|issuer:"
```

**5. (Host)** With `shop.local` in your hosts file (exercise 002), open `https://shop.local:30443` in the browser. Accept the warning and look at the certificate.

## Questions

1. Which two keys does the Secret contain?
2. Why did the first `curl` in task 4 print nothing (or an error), and the second work?
3. Who is the `subject` and the `issuer` of the certificate? Why does the browser warn?
4. Does the `shop` Pod know anything about HTTPS? Which hop is encrypted?
5. How is this done in production?

<details>
<summary>Solution</summary>

1. `tls.crt` (certificate) and `tls.key` (private key).
2. The certificate is self-signed, so curl does not trust it and refuses the connection (`SSL certificate problem`). With `--cacert tls.crt` you tell curl to trust it.
3. Both are `CN=shop.local` — it signed itself. No trusted Certificate Authority vouches for it, so browsers warn.
4. No. Browser → Traefik is HTTPS; Traefik → Pod is plain HTTP inside the cluster.
5. Certificates from a trusted CA, usually issued and renewed automatically by **cert-manager** (for example with Let's Encrypt), stored in the same kind of TLS Secret.

</details>

## Cleanup

```bash
kubectl delete -f tls-ingress.yaml
kubectl delete -f shop-tls.yaml
```
