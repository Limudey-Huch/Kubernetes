# 09 — Ingress & Ingress Controllers

How one entry point can serve many web applications, routing each HTTP request by **host name** and **path** — and terminating **TLS**.

**Before you start:** [chapter 08](../08-nodeport/08-nodeport.md) — NodePort and its limits.

This chapter explains. The hands-on part is in the [exercises](exercises/README.md).

---

## Goals

By the end of this chapter you can:

- Explain the difference between an **Ingress** (rules) and an **Ingress controller** (the proxy that applies them).
- Route requests by host name and by path to different Services.
- Explain how an Ingress terminates HTTPS with a TLS Secret.
- Debug an Ingress that returns `404`.

---

## 1. The problem with one NodePort per app

```text
shop  → http://172.16.71.10:30080
blog  → http://172.16.71.10:30081
api   → http://172.16.71.10:30082     ← users can't remember this, firewalls hate it
```

What we want instead:

```text
http://shop.local       ─┐
http://blog.local       ─┼──►  ONE entry point  ──►  the right Service
http://site.local/api   ─┘
```

All of this is **HTTP**: the request itself says which host (`Host:` header) and which path it wants. A component that understands HTTP can read that and route — a **reverse proxy**.

---

## 2. Two parts: Ingress and Ingress controller

| | What it is | Who provides it |
|---|---|---|
| **Ingress** | An API object with routing **rules**: host + path → Service | You write it (YAML) |
| **Ingress controller** | A reverse proxy running as Pods, that **watches** Ingress objects and configures itself | You install it (one per cluster) |
| **IngressClass** | Connects an Ingress to a controller (`ingressClassName: traefik`) | Comes with the controller |

> An Ingress object **receives no traffic** and runs nothing. Without a controller, Ingress objects do nothing at all.

Kubernetes does not ship a controller. Popular ones: **Traefik**, HAProxy, NGINX (F5), Envoy-based controllers, cloud controllers. In this course we use **Traefik**, installed from one small manifest ([manifests/traefik.yaml](manifests/traefik.yaml)): a Namespace, RBAC so it may read Ingresses and Services, a Deployment, a NodePort Service (30080 HTTP, 30443 HTTPS) and an IngressClass.

> **Note:** the once-popular community controller **ingress-nginx** was retired in 2026 and is no longer maintained. Its successor direction in Kubernetes is the **Gateway API** — a newer, richer set of routing objects. The ideas in this chapter (a controller watching routing rules) carry over directly. A short comparison of NGINX and Traefik is in [appendices/nginx-vs-traefik.md](appendices/nginx-vs-traefik.md).

---

## 3. The full path of a request

```text
Browser:  GET http://shop.local:30080/
              │   Host: shop.local
              ▼
NodePort 30080 on the node  (chapter 08)
              │
              ▼
Traefik Pod  — reads the Host header and path, matches an Ingress rule
              │
              ▼
Service "shop" → EndpointSlice → a shop Pod  (Traefik sends directly to the Pod IP)
```

The browser needs `shop.local` to resolve to the node IP. In a lab we add it to the **hosts file** of the client machine (`/etc/hosts`, or `C:\Windows\System32\drivers\etc\hosts`). In production it is a real DNS record.

---

## 4. Routing rules

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: site
spec:
  ingressClassName: traefik          # which controller
  rules:
    - host: site.local               # match the Host header
      http:
        paths:
          - path: /shop              # match the path
            pathType: Prefix
            backend:
              service:
                name: shop           # send to this Service
                port:
                  number: 80
```

| Routing by | Example | Typical use |
|---|---|---|
| **Host** | `shop.local` → shop, `blog.local` → blog | One app per domain / subdomain |
| **Path** | `site.local/shop` → shop, `site.local/blog` → blog | Several services behind one domain |

| `pathType` | Matches |
|---|---|
| `Prefix` | `/shop`, `/shop/`, `/shop/cart` |
| `Exact` | Only `/shop` |

A request that matches **no rule** gets the controller's default answer — with Traefik, `404 page not found`. The application is never reached.

The Service still matters: the Ingress points to a **Service**, and the controller uses the Service's EndpointSlice to find the Pods.

---

## 5. TLS termination

The controller can handle HTTPS, so the applications don't have to:

```text
Browser ══HTTPS══► Traefik ──HTTP──► Service ──► Pod
                     ▲
            certificate + key from a TLS Secret
```

```yaml
spec:
  tls:
    - hosts: [shop.local]
      secretName: shop-tls          # kubectl create secret tls shop-tls --cert=... --key=...
```

- A **TLS Secret** holds the certificate (`tls.crt`) and private key (`tls.key`).
- The controller decrypts the request ("terminates" TLS) and forwards plain HTTP inside the cluster.
- In a lab we use a self-signed certificate, so browsers warn about it. In production, certificates come from a real CA — often automated with **cert-manager** and Let's Encrypt.

---

## Summary

- An **Ingress** is a set of HTTP routing rules; an **Ingress controller** is the reverse proxy that applies them.
- One controller behind one entry point (here NodePort 30080/30443) serves many applications.
- Rules match **host** and **path**, and point to **Services**. No match → `404` from the controller.
- `ingressClassName` picks the controller; an Ingress without a matching class is ignored.
- TLS is terminated at the controller using a **TLS Secret**.

### Check yourself

1. You create an Ingress in a cluster with no Ingress controller. What happens?
2. What does the Ingress controller look at to decide where a request goes?
3. Why does `curl http://<VM-IP>:30080` return `404`, while `curl -H "Host: shop.local" http://<VM-IP>:30080` works?
4. Does an Ingress point to Pods or to Services?
5. Where are the certificate and key stored for HTTPS?

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `404 page not found` for every request | No rule matches the Host / path, or the Ingress has no / wrong `ingressClassName` | `kubectl get ingress` (check `CLASS` and `HOSTS`); send the right `Host` |
| `404` and `kubectl describe ingress` shows `<error: services "x" not found>` | Wrong Service name or port in the backend | Fix the backend; check `kubectl get svc` |
| Browser can't find `shop.local` | Name not in the client's hosts file | Add `<VM-IP> shop.local` to the hosts file |
| HTTPS shows the wrong / default certificate | Secret missing, wrong name, or `tls.hosts` does not match the host | `kubectl get secret`; match `hosts` to the rule's host |
| `ADDRESS` column of the Ingress is empty | Normal for this NodePort setup — it is filled by cloud load balancers | — |

Controller logs are the best source of truth: `kubectl logs -n traefik deploy/traefik`.

---

## Exercises

One entry point, many apps: [exercises/](exercises/README.md)

---

## Further reading

- [Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/)
- [Ingress controllers](https://kubernetes.io/docs/concepts/services-networking/ingress-controllers/)
- [Gateway API](https://gateway-api.sigs.k8s.io/)
- [Traefik Kubernetes Ingress provider](https://doc.traefik.io/traefik/providers/kubernetes-ingress/)
