# Exercise 002 — veth and cni0

**Chapter:** 06 Pod Networking & Services | **Time:** ~15 min

## Goal

Find the other end of a Pod's network cable on the node, and watch Pod-to-Pod traffic cross the `cni0` bridge.

**Needs:** the lab from exercise 000.

## Tasks

**1.** List the veth interfaces on the node:

```bash
ip -br link | grep veth
```

**2.** Find which veth belongs to `pod-a`.

A veth pair is a virtual cable with two ends: `eth0` inside the Pod, and a `veth...` interface on the node, plugged into the `cni0` bridge. The veth names on the node are random, so you can't tell which one is `pod-a`'s by looking at them.

```text
   inside pod-a                  on the node
   ┌────────┐                   ┌──────────────┐
   │  eth0  │═══════ cable ═════│ veth1a2b3c4d │──► cni0 (bridge)
   └────────┘                   └──────────────┘
```

Every interface in Linux has an index number. The file `/sys/class/net/eth0/iflink` holds the index of the **other end** of the cable:

```bash
kubectl exec pod-a -- cat /sys/class/net/eth0/iflink
```

`ip -o link` prints one interface per line, starting with its index. Use the number to find that line on the node:

```bash
ip -o link | grep "^<number>:"
```

**3.** Does every Pod have its own veth on `cni0`? Count both sides and compare:

```bash
ip -o link show master cni0 | wc -l
kubectl get pods -A -o wide | grep -c 10.244.0.
```

| Command | Counts |
|---|---|
| `ip -o link show master cni0 \| wc -l` | Interfaces plugged into the `cni0` bridge — the Pods' veths |
| `kubectl get pods -A -o wide \| grep -c 10.244.0.` | Pods whose IP comes from this node's Pod network (`10.244.0.x`) |

**4.** Watch the traffic. Open **two terminals** on the VM.

Terminal 1 — capture ICMP on the bridge:

```bash
sudo tcpdump -ni cni0 icmp
```

Terminal 2 — ping from `pod-a` to `pod-b`:

```bash
B=$(kubectl get pod pod-b -o jsonpath='{.status.podIP}')
kubectl exec pod-a -- ping -c 3 $B
```

Stop the capture with `Ctrl+C`.

## Questions

1. How many veth interfaces are there? Compare with the number of Pods on the node.
2. What is the name of `pod-a`'s veth on the node? What does `master cni0` in its line mean?
3. In task 3, did the two numbers match? Which Pods are **not** counted, and why?
4. Which source and destination IPs did tcpdump show? Was there any NAT?
5. Draw the path of one ping packet from `pod-a` to `pod-b`.

<details>
<summary>Solution</summary>

1. One veth per Pod that uses the Pod network (`pod-a`, `pod-b`, the `web` Pods, CoreDNS...).
2. Something like `veth8eabed2b@if2`. `@if2` is the index of its other end — `eth0` inside the Pod — so the link is confirmed from both sides. `master cni0` means it is plugged into the `cni0` bridge.
3. Close, but not always equal. Pods with `hostNetwork: true` (kube-apiserver, etcd, kube-proxy, flannel...) use the node's own network — they have the node IP, not a `10.244.` IP, and no veth. Count only `10.244.0.x` Pods.
4. `pod-a`'s IP → `pod-b`'s IP, and the reply back. No NAT — real Pod IPs on both sides.
5. `pod-a eth0` → its veth on the node → `cni0` bridge → `pod-b`'s veth → `pod-b eth0`, and the reply the same way back.

</details>

## Cleanup

None.
