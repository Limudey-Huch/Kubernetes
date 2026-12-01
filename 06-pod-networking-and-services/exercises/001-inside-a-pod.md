# Exercise 001 — Inside a Pod

**Chapter:** 06 Pod Networking & Services | **Time:** ~10 min

## Goal

Look at the network from inside a Pod, and reach another Pod directly by its IP.

**Needs:** the lab from exercise 000 (namespace `networking` set as default).

## Tasks

**1.** The Pod's own interface and routes:

```bash
kubectl exec pod-a -- ip addr show eth0
kubectl exec pod-a -- ip route
```

**2.** Compare with the node — run on the VM itself:

```bash
ip -4 addr show cni0
```

**3.** Reach `pod-b` by its IP:

```bash
B=$(kubectl get pod pod-b -o jsonpath='{.status.podIP}')
echo $B
kubectl exec pod-a -- ping -c 3 $B
```

**4.** Reach a `web` Pod by its IP on port 8080:

```bash
W=$(kubectl get pods -l app=web -o jsonpath='{.items[0].status.podIP}')
kubectl exec pod-a -- wget -qO- http://$W:8080
```

**5.** Delete that `web` Pod and try the same IP again:

```bash
kubectl delete pod $(kubectl get pods -l app=web -o jsonpath='{.items[0].metadata.name}')
kubectl exec pod-a -- wget -qO- -T 3 http://$W:8080
kubectl get pods -l app=web -o wide
```

## Questions

1. What is `pod-a`'s IP and mask? What is its default gateway? Which interface on the node has that address?
2. Did the ping need any port mapping or NAT? Which IP did `pod-b` see as the source?
3. What did `wget` print in task 4?
4. What happened in task 5? Which IP did the replacement Pod get?
5. Why is this a problem for a client that saved the Pod IP?

<details>
<summary>Solution</summary>

1. For example `10.244.0.102/24`. Default gateway `10.244.0.1`, which is `cni0` on the node.
2. No. Pods talk directly; `pod-b` sees `pod-a`'s real IP as the source.
3. The name of the `web` Pod that answered.
4. The request failed (timeout / no route) — that IP no longer exists. The replacement Pod has a **different** IP.
5. The saved IP is dead. Clients need an address that does not change — a Service (exercise 003).

</details>

## Cleanup

None.
