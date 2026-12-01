# Exercise 004 — Inside kube-proxy

**Chapter:** 06 Pod Networking & Services | **Time:** ~15 min

## Goal

Find the iptables rules that kube-proxy wrote for the `web` Service, and see them change when you scale.

**Needs:** the `web` Service from exercise 003. Run the `iptables` commands on the VM.

## Tasks

**1.** kube-proxy itself:

```bash
kubectl get daemonset kube-proxy -n kube-system
kubectl get pods -n kube-system -l k8s-app=kube-proxy -o wide
kubectl logs -n kube-system daemonset/kube-proxy | grep -i proxier
```

**2.** Find the Service's entry rule:

```bash
sudo iptables -t nat -L KUBE-SERVICES -n | grep networking/web
```

**3.** Follow the chain it jumps to (the `KUBE-SVC-...` name from task 2):

```bash
SVC_CHAIN=$(sudo iptables -t nat -L KUBE-SERVICES -n | grep networking/web | awk '{print $1}')
sudo iptables -t nat -L $SVC_CHAIN -n
```

**4.** Follow one backend chain (`KUBE-SEP-...`):

```bash
SEP_CHAIN=$(sudo iptables -t nat -L $SVC_CHAIN -n | grep KUBE-SEP | head -1 | awk '{print $1}')
sudo iptables -t nat -L $SEP_CHAIN -n
```

**5.** Scale to 5 and look again:

```bash
kubectl scale deployment web --replicas=5
kubectl rollout status deployment web
sudo iptables -t nat -L $SVC_CHAIN -n | grep KUBE-SEP
```

## Questions

1. What kind of object manages kube-proxy? How many kube-proxy Pods are there? What IP does the kube-proxy Pod have?
2. Which proxy mode does kube-proxy use?
3. In task 3, how many `KUBE-SEP` rules were there, and what were the probabilities?
4. What does the `DNAT` rule in task 4 do?
5. After scaling to 5, how many `KUBE-SEP` rules? Who added them?
6. Why is kube-proxy a DaemonSet?

<details>
<summary>Solution</summary>

1. A **DaemonSet**. One Pod (one per node). It has the **node's** IP — it runs with `hostNetwork`, because it must change the node's own iptables.
2. `Using iptables Proxier` — iptables mode.
3. Three: `probability 0.333`, then `0.5`, then the rest. 1/3 of the connections go to the first Pod; of the remaining 2/3, half go to the second; the rest to the third — equal shares.
4. It rewrites the packet's destination from the ClusterIP:80 to one Pod's `IP:8080`.
5. Five. kube-proxy saw the EndpointSlice change in the API and rewrote the rules.
6. The rules must exist on **every** node, because a client Pod can run on any node. A DaemonSet runs exactly one copy per node.

</details>

## Cleanup

```bash
kubectl scale deployment web --replicas=3
```
