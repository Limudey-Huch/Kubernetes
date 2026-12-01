# 06 — Pod Networking & Services

How every Pod gets its own IP address, how Pods talk to each other, and why we put a **Service** in front of them.

**Before you start:** [chapter 03](../03-labels-and-selectors/03-labels-and-selectors.md) — selectors and EndpointSlices.

This chapter explains. The hands-on part is in the [exercises](exercises/README.md).

---

## Goals

By the end of this chapter you can:

- Explain the Kubernetes network model: one IP per Pod, no NAT between Pods.
- Describe how the CNI plugin connects a Pod to the node (`veth`, `cni0`).
- Explain why Pod IPs are not enough, and what a **Service** (ClusterIP) adds.
- Describe how kube-proxy turns a Service IP into a Pod IP.

---

## 1. The network model

Kubernetes has three simple rules:

| Rule | Meaning |
|---|---|
| Every Pod has its **own IP** | No port mapping like `docker run -p 8080:80`. Two Pods can both listen on port 80 |
| Every Pod can reach every other Pod **directly** | By its IP, on any node, without NAT |
| All containers in a Pod **share** that IP | They talk to each other on `localhost` |

Kubernetes defines these rules but does not implement them. The **CNI plugin** does — in our cluster, **Flannel**. It gives each node a slice of the Pod network and each Pod an address from that slice:

| Range | In our cluster | Who uses it |
|---|---|---|
| Pod network | `10.244.0.0/16` | All Pods in the cluster |
| Node slice | `10.244.0.0/24` | Pods on this node (`cni0` is `10.244.0.1`) |
| Service network | `10.96.0.0/12` | Service virtual IPs (next sections) |

---

## 2. How a Pod is connected

Each Pod gets its own **network namespace** — its own interfaces, routes and ports, isolated from the node. The CNI plugin then connects it to the node with a **veth pair**: a virtual cable with one end inside the Pod (`eth0`) and the other end on the node (`vethXXXX`), plugged into a Linux bridge, **`cni0`**.

```text
             Node (k8s-lab)
   ┌──────────────────────────────────────────┐
   │   Pod A                    Pod B          │
   │   eth0 10.244.0.102        eth0 10.244.0.101
   │     │                        │            │
   │   vethAAAA                 vethBBBB       │
   │     └──────────┬─────────────┘            │
   │             cni0  10.244.0.1  (bridge)     │
   │                │                          │
   │           Linux routing ──► ens33 ──► outside
   └──────────────────────────────────────────┘
```

- Inside the Pod, the default route points to `10.244.0.1` — the `cni0` bridge.
- Pod-to-Pod traffic on the same node goes Pod A → veth → `cni0` → veth → Pod B. Plain Linux bridging — you can watch it with `tcpdump -i cni0`.
- Between nodes, Flannel wraps Pod traffic in **VXLAN** (the `flannel.1` interface from chapter 01). That is why the MTU is 1450 instead of 1500. On our single node we don't see this path.

---

## 3. Why Pod IPs are not enough

Pod IPs work — but you cannot build on them:

| Problem | Example |
|---|---|
| Pods are replaced, and get a **new IP** | Deleted Pod `10.244.0.104` → new Pod `10.244.0.107` |
| There are usually **many** copies | Which of the 3 `web` Pods should the client call? |
| Copies come and go | Scaling 3 → 10 → 2 |

Clients need **one stable address** that always leads to a healthy copy. That is a **Service**.

---

## 4. Services (ClusterIP)

A **Service** gives a set of Pods one stable **virtual IP** (the ClusterIP) and one stable name:

```text
        Pod A (client)
              │  http://10.111.46.100:80   ← never changes
              ▼
     Service "web"  ClusterIP 10.111.46.100
     selector: app=web    port 80 → targetPort 8080
              │
              ▼  EndpointSlice: 10.244.0.103, .104, .105  (updated automatically)
     ┌────────┼────────┐
     ▼        ▼        ▼
   web-1    web-2    web-3     (port 8080)
```

| Field | Meaning |
|---|---|
| `selector` | Which Pods belong to the Service (chapter 03) |
| `port` | The port clients use on the Service IP |
| `targetPort` | The port the container listens on |
| ClusterIP | Virtual IP from `10.96.0.0/12`, reachable **only inside the cluster** |

Key points:

- A Service **runs nothing**. There is no process or container behind the ClusterIP.
- The ClusterIP stays the same for the life of the Service; the EndpointSlice behind it changes all the time.
- Traffic is spread across the Pods — each new connection may go to a different Pod.
- A deleted Pod disappears from the EndpointSlice within a second or two; the replacement is added when it is ready.

---

## 5. How it works — kube-proxy

If no process owns the ClusterIP, who answers? Nobody "answers" — the **Linux kernel rewrites the packet** on the way out of the client.

**kube-proxy** runs on every node (a **DaemonSet**: one Pod per node). It watches Services and EndpointSlices in the API and writes **iptables NAT rules**:

```text
packet to 10.111.46.100:80
        │
        ▼
KUBE-SERVICES          "is this a Service IP?"        → KUBE-SVC-YIFH...
        │
        ▼
KUBE-SVC-YIFH...       pick one backend at random:
                         1/3 → KUBE-SEP-BRP5...  (10.244.0.103:8080)
                         1/2 → KUBE-SEP-6HFE...  (10.244.0.104:8080)
                         rest → KUBE-SEP-BMYJ... (10.244.0.105:8080)
        │
        ▼
KUBE-SEP-...           DNAT: destination = Pod IP:8080
```

- **DNAT** (destination NAT) replaces the Service IP with a real Pod IP. After that it is normal Pod-to-Pod traffic.
- The probabilities (1/3, then 1/2, then the rest) give each Pod an equal share.
- Scale the Deployment and kube-proxy adds a `KUBE-SEP` rule per new Pod.
- The ClusterIP only handles the ports the Service defines. **`ping` to a ClusterIP does not work** — there is no rule for ICMP, and no machine owns that IP.

---

## Summary

- Every Pod has its own IP; Pods reach each other directly, without NAT.
- The CNI plugin (Flannel) creates the Pod network: a **veth pair** per Pod, connected to the **`cni0`** bridge.
- Pod IPs change and there are many Pods — a **Service** gives them one stable ClusterIP.
- A Service finds Pods by **selector**; the **EndpointSlice** holds the current Pod IPs.
- **kube-proxy** (a DaemonSet) turns the ClusterIP into a Pod IP with iptables **DNAT**, spreading connections across Pods.

### Check yourself

1. Two Pods on the same node both listen on port 80. Is that a problem? Why not?
2. What is at the two ends of a veth pair?
3. Why should a client not use a Pod IP directly?
4. You `ping` a ClusterIP and get no answer, but `wget` to it works. Why?
5. Why is kube-proxy a DaemonSet and not a Deployment?

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `Connection refused` on the Service | No endpoints (selector mismatch) or wrong `targetPort` | `kubectl get endpointslices`, compare `targetPort` with the container port |
| Service works but always the same Pod answers | Normal for one long-lived connection; each **new** connection is balanced | Test with many separate requests |
| Pods can't reach each other at all | CNI not running | `kubectl get pods -n kube-flannel`; check `cni0` exists |
| `ping` to the ClusterIP fails | Expected — Services are TCP/UDP only | Test with `wget`/`curl` |

---

## Exercises

From Pod IPs to Services: [exercises/](exercises/README.md)

---

## Further reading

- [The Kubernetes network model](https://kubernetes.io/docs/concepts/services-networking/#the-kubernetes-network-model)
- [Service](https://kubernetes.io/docs/concepts/services-networking/service/)
- [Virtual IPs and service proxies](https://kubernetes.io/docs/reference/networking/virtual-ips/)
- [Flannel](https://github.com/flannel-io/flannel)
