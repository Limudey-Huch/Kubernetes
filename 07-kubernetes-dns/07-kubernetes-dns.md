# 07 — Kubernetes DNS

How applications find Services **by name**, who answers those names, and what the name of a Service looks like.

**Before you start:** [chapter 06](../06-pod-networking-and-services/06-pod-networking-and-services.md) — Services and ClusterIPs.

This chapter explains. The hands-on part is in the [exercises](exercises/README.md).

---

## Goals

By the end of this chapter you can:

- Explain why applications use Service **names** instead of IPs.
- Name the component that answers DNS in the cluster, and how Pods find it.
- Build the full DNS name of any Service, and know when the short name works.
- Explain what the search list and `ndots` in a Pod's `/etc/resolv.conf` do.

---

## 1. From IP to name

A Service's ClusterIP is stable — but nobody wants `10.107.192.226` in their config. It differs between clusters, and it changes if the Service is recreated. Applications use **names**:

```text
App config:  DATABASE_HOST=db
                 │
                 ▼  "what is the IP of db?"
             CoreDNS   ──►  10.104.12.7  (ClusterIP of Service "db")
                 │
                 ▼
             kube-proxy rules ──► one of the db Pods
```

Kubernetes creates a DNS record for **every Service, automatically**, the moment the Service is created. Nobody registers anything by hand.

---

## 2. Who answers — CoreDNS

| Piece | What it is |
|---|---|
| **CoreDNS** | The cluster DNS server. A Deployment with 2 Pods in `kube-system` |
| **kube-dns** Service | A ClusterIP Service in front of the CoreDNS Pods — always `10.96.0.10` in our cluster (the 10th IP of the Service range) |
| **Corefile** | CoreDNS configuration, stored in the ConfigMap `coredns` |

CoreDNS watches Services in the API and answers for the zone **`cluster.local`**. Everything else (`google.com`) it **forwards** to the node's own DNS servers.

DNS itself is reached through a Service — the same ClusterIP + kube-proxy mechanism from chapter 06. If the CoreDNS Pods are down, the `kube-dns` Service has no endpoints and **every** name lookup in the cluster fails, while connections by IP keep working.

---

## 3. How a Pod knows where to ask

The kubelet writes `/etc/resolv.conf` into every Pod:

```text
search networking.svc.cluster.local svc.cluster.local cluster.local
nameserver 10.96.0.10
options ndots:5
```

| Line | Meaning |
|---|---|
| `nameserver 10.96.0.10` | Ask the `kube-dns` Service |
| `search ...` | Suffixes to try for short names — **starting with the Pod's own namespace** |
| `ndots:5` | A name with fewer than 5 dots is treated as short: try every search suffix first |

---

## 4. The name of a Service

```text
   web . networking . svc . cluster.local
   ─┬─   ────┬─────   ─┬─   ──────┬─────
 service  namespace  "it's a    cluster
  name               service"   domain
```

Thanks to the search list, a Pod can use shorter forms:

| A Pod in namespace `networking` asks for | Tried as | Result |
|---|---|---|
| `web` | `web.networking.svc.cluster.local` | ✅ same namespace |
| `api` (Service in namespace `shop`) | `api.networking.svc.cluster.local`, then `api.svc.cluster.local`, ... | ❌ not found |
| `api.shop` | ..., then `api.shop.svc.cluster.local` | ✅ |
| `api.shop.svc.cluster.local` | — | ✅ always works |

> **Rule:** the short name works **inside the same namespace**. To reach another namespace, add `.<namespace>`.

### The cost of `ndots:5`

`api.shop` has one dot — fewer than 5 — so the resolver first tries `api.shop.networking.svc.cluster.local` (not found), then `api.shop.svc.cluster.local` (found). An external name like `google.com` tries all three cluster suffixes before the real name. It works, but every miss is an extra query. That is why some apps use the full name ending with a dot (`google.com.`), which skips the search list.

---

## Summary

- Every Service gets a DNS name automatically: `<service>.<namespace>.svc.cluster.local`.
- **CoreDNS** (Deployment in `kube-system`) answers, behind the **kube-dns** Service `10.96.0.10`.
- The kubelet writes `/etc/resolv.conf` into each Pod: nameserver, search list, `ndots:5`.
- Short name = same namespace; `name.namespace` = across namespaces.
- DNS gives the **ClusterIP**; kube-proxy then picks a Pod. If CoreDNS is down, names fail but IPs still work.

### Check yourself

1. Does DNS return a Pod IP or the Service IP for a normal Service?
2. Your app in namespace `frontend` calls `http://api`, but `api` lives in namespace `backend`. What happens, and how do you fix it?
3. Where does a Pod get the address `10.96.0.10` from?
4. CoreDNS is scaled to 0. Which still works: `wget http://web` or `wget http://<ClusterIP>`?
5. Why does `ndots:5` cause extra DNS queries for `google.com`?

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `bad address 'api'` | Service is in another namespace | Use `api.<namespace>` |
| All names fail, IPs work | CoreDNS down / no endpoints for `kube-dns` | `kubectl get pods -n kube-system -l k8s-app=kube-dns` |
| Only external names fail | CoreDNS can't reach the upstream DNS (node's `/etc/resolv.conf`) | Check DNS on the node itself |
| busybox `nslookup web` prints `NXDOMAIN` lines but also an answer | busybox tries every search suffix and prints each miss | Use the full name, or test with `wget` |

---

## Exercises

Names, namespaces and a broken DNS: [exercises/](exercises/README.md)

---

## Advanced topic

**Network Policies** — controlling which Pods may talk to which — need a different CNI plugin than Flannel. They are in [advanced/01-network-policies](../advanced/01-network-policies/01-network-policies.md), to be taught if the class has time.

---

## Further reading

- [DNS for Services and Pods](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)
- [Debugging DNS resolution](https://kubernetes.io/docs/tasks/administer-cluster/dns-debugging-resolution/)
- [CoreDNS](https://coredns.io/)
