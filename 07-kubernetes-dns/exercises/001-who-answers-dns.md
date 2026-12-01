# Exercise 001 — Who Answers DNS?

**Chapter:** 07 Kubernetes DNS | **Time:** ~10 min

## Goal

Find the cluster DNS server, the Service in front of it, and the place where Pods learn its address.

**Needs:** the lab from chapter 06 (namespace `networking` with `pod-a`, `pod-b`, `web` and the `web` Service). If you removed it, redo [06 exercise 000](../../06-pod-networking-and-services/exercises/000-lab-setup.md) and [003](../../06-pod-networking-and-services/exercises/003-create-a-service.md).

## Tasks

**1.** A Pod's DNS configuration:

```bash
kubectl exec -n networking pod-a -- cat /etc/resolv.conf
```

**2.** The Service behind `nameserver`:

```bash
kubectl get svc -n kube-system kube-dns
kubectl get endpointslices -n kube-system -l kubernetes.io/service-name=kube-dns
```

**3.** The Pods behind the Service:

```bash
kubectl get deployment coredns -n kube-system
kubectl get pods -n kube-system -l k8s-app=kube-dns -o wide
```

**4.** CoreDNS configuration:

```bash
kubectl get configmap coredns -n kube-system -o jsonpath='{.data.Corefile}'
```

**5.** Who writes `resolv.conf` into the Pod?

```bash
sudo grep -A2 clusterDNS /var/lib/kubelet/config.yaml
```

## Questions

1. What is the `nameserver` in the Pod? Which Service has that IP?
2. How many CoreDNS Pods are there? Do their IPs match the `kube-dns` EndpointSlice?
3. In the Corefile, which zone does the `kubernetes` plugin answer for? Where does `forward` send everything else?
4. Which component puts `nameserver 10.96.0.10` into every Pod, and where is it configured?
5. Is DNS in Kubernetes "special", or is it reached like any other Service?

<details>
<summary>Solution</summary>

1. `10.96.0.10` — the `kube-dns` Service in `kube-system`.
2. Two. Yes — the EndpointSlice lists the two CoreDNS Pod IPs (ports 53 UDP/TCP and 9153 for metrics).
3. `cluster.local` (plus reverse zones `in-addr.arpa`, `ip6.arpa`). `forward . /etc/resolv.conf` sends other names to the DNS servers of the node.
4. The kubelet, from `clusterDNS: [10.96.0.10]` and `clusterDomain: cluster.local` in `/var/lib/kubelet/config.yaml`.
5. Like any other Service: a ClusterIP, an EndpointSlice, kube-proxy rules, and a Deployment of Pods.

</details>

## Cleanup

None.
