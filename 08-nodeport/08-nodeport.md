# 08 — NodePort: Traffic from Outside the Cluster

How a request from your laptop's browser reaches a Pod inside the cluster, using a **NodePort** Service — and when NodePort is the right tool.

**Before you start:** [chapter 06](../06-pod-networking-and-services/06-pod-networking-and-services.md) — ClusterIP Services.

This chapter explains. The hands-on part is in the [exercises](exercises/README.md).

---

## Goals

By the end of this chapter you can:

- Explain why a ClusterIP Service can't be reached from outside the cluster.
- Explain what a **NodePort** Service adds, and which address and port a client uses.
- Say where NodePort fits, where it doesn't, and what is used instead.

---

## 1. The problem: ClusterIP is internal

A ClusterIP (for example `10.107.13.58`) exists only **inside** the cluster. Your laptop has no route to it — it only knows the node's own IP (`172.16.71.10`).

So to reach an app from outside, something must listen on the **node's IP**.

---

## 2. NodePort — a door on the node

A **NodePort** Service is a normal ClusterIP Service **plus** one port opened on **every node's IP**. That port is the door from outside:

![The path of a request from the laptop through the NodePort to a Pod](images/nodeport-flow.svg)

1. The client calls **node IP : nodePort** — `http://172.16.71.10:30080`.
2. kube-proxy on the node hands the request to the Service.
3. The Service sends it to one of its Pods, exactly like a ClusterIP call.

The manifest is the same as a ClusterIP Service, with `type: NodePort`:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  type: NodePort
  selector:
    app: web
  ports:
    - port: 80          # the Service port — used inside the cluster
      targetPort: 8080  # the container port
      nodePort: 30080   # the port on every node — used from outside
```

| Field | Meaning |
|---|---|
| `nodePort` | Port on every node. Range **30000–32767**. Leave it out and Kubernetes picks a free one |
| `port` | The ClusterIP port — still works inside the cluster |
| `targetPort` | The port the container listens on |

`kubectl get svc` shows it as `80:30080/TCP` — Service port : node port.

Good to know:

- A NodePort Service **is also** a ClusterIP Service. Inside the cluster nothing changes.
- The port opens on **all** nodes, even nodes without a Pod of this app — the request is forwarded to a Pod wherever it runs.
- Each `nodePort` number can belong to only **one** Service in the cluster.

---

## 3. Where NodePort fits — and where it doesn't

| ✅ Good fit | ❌ Not a good fit |
|---|---|
| Labs, development, demos — like our VM | Public websites for end users |
| Quick access to one internal tool | Many apps — each one needs its own port |
| On-prem, with an external load balancer (F5, HAProxy) in front of the nodes | When clients need HTTPS, host names or URL paths |
| As the entry point of an **Ingress controller** (chapter 09) | When a node may go down and clients call it directly |

Why not for end users:

| Limit | Why it matters |
|---|---|
| Ports 30000–32767 only | Users expect `https://shop.com`, not `:30080` |
| One Service per port | 50 apps = 50 ports to remember and open in firewalls |
| Clients pick a node IP | If that node goes down, the client must switch by hand |
| No HTTP awareness | No routing by host name or path, no TLS |

What is used instead:

| Solution | What it does | Where |
|---|---|---|
| `type: LoadBalancer` | Gets an external load balancer with its own IP, in front of the NodePorts | Cloud (EKS, AKS, GKE), or MetalLB on-prem |
| **Ingress** | One entry point that routes HTTP by host and path to many Services | Next chapter |

On our VM there is no cloud, so a `LoadBalancer` Service stays `<pending>`. We use NodePort to reach the cluster, and in chapter 09 we put an Ingress controller behind a single NodePort.

---

## Summary

- ClusterIPs are reachable only inside the cluster.
- A **NodePort** Service opens the same port (30000–32767) on every node's IP and hands the traffic to a normal Service.
- Clients call **node IP : nodePort**.
- NodePort is simple — great for labs and as a building block, not for end users. Production puts a LoadBalancer and/or an Ingress in front.

### Check yourself

1. Why can't your laptop reach `http://<ClusterIP>`?
2. A Service shows `80:30080/TCP`. What does a Pod in the cluster use? What does a browser on your laptop use?
3. You have 3 nodes and the only Pod runs on node 2. A client calls node 1 on the NodePort. Does it work?
4. Two teams both want `nodePort: 30080`. What happens?
5. Give one place where NodePort is a good choice, and one where it isn't.

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `provided port is not in the valid range` | `nodePort` outside 30000–32767 | Pick a port in range, or leave it out |
| `provided port is already allocated` | Another Service uses that nodePort | `kubectl get svc -A \| grep <port>` |
| Works from the VM, not from the laptop | The laptop can't reach the VM IP (network, firewall) | `ping <VM IP>` from the laptop; check the hypervisor network |
| Connection refused / timeout on the NodePort | No endpoints, or wrong `targetPort` | `kubectl get endpointslices`, check `targetPort` |
| `LoadBalancer` Service stuck in `<pending>` | No cloud load balancer on a VM | Use NodePort (or install MetalLB) |

---

## Exercises

Reach the cluster from your laptop: [exercises/](exercises/README.md)

---

## Advanced topic

**Pod Egress** — controlling which interface and IP Pods use for traffic **leaving** the cluster — needs a different CNI plugin (Cilium) and a second network adapter. It is in [advanced/02-pod-egress](../advanced/02-pod-egress/02-pod-egress.md), to be taught if the class has time.

---

## Further reading

- [Service type NodePort](https://kubernetes.io/docs/concepts/services-networking/service/#type-nodeport)
- [Service type LoadBalancer](https://kubernetes.io/docs/concepts/services-networking/service/#loadbalancer)
