# Exercise 003 — Watch DNS Traffic

**Chapter:** 07 Kubernetes DNS | **Time:** ~15 min

## Goal

Capture the DNS questions a Pod sends, and see the search list and `ndots:5` at work.

**Needs:** the `networking` lab and the `shop` namespace from exercise 002.

## Tasks

Open **two terminals** on the VM.

**1.** Terminal 1 — capture DNS on the Pod bridge:

```bash
sudo tcpdump -ni cni0 port 53
```

**2.** Terminal 2 — a name in the same namespace:

```bash
kubectl exec -n networking pod-a -- wget -qO- http://web
```

Look at terminal 1, then clear it (press `Enter` a few times).

**3.** Terminal 2 — a name in another namespace:

```bash
kubectl exec -n networking pod-a -- wget -qO- http://api.shop
```

**4.** Terminal 2 — an external name, short and with a final dot:

```bash
kubectl exec -n networking pod-a -- nslookup google.com
kubectl exec -n networking pod-a -- nslookup google.com.
```

Stop the capture with `Ctrl+C`.

**5.** Which IP does the Pod send DNS to, and which IP answers?

```bash
kubectl get pods -n kube-system -l k8s-app=kube-dns -o wide
```

## Questions

1. In task 2, how many questions (`A?`) did the Pod ask before getting an answer?
2. In task 3, list the names the Pod asked, in order. Which one got `NXDomain` and which got the answer?
3. In task 4, how many queries for `google.com` vs `google.com.`? Why the difference?
4. tcpdump shows the queries going to a `10.244.0.x` IP, not to `10.96.0.10`. Why?
5. Why do Pods also ask `AAAA?` questions?

<details>
<summary>Solution</summary>

1. One `A?` (and one `AAAA?`): `web.networking.svc.cluster.local` — the first search suffix matched.
2. `api.shop.networking.svc.cluster.local` → `NXDomain`, then `api.shop.svc.cluster.local` → answer.
3. `google.com` has 1 dot (< 5), so the resolver tries the three cluster suffixes first (3 misses) and then `google.com`. With the final dot the name is "absolute" — one query.
4. The Pod sends to `10.96.0.10`, but kube-proxy's DNAT rewrote it to a CoreDNS Pod IP **before** the packet reached `cni0`. Same mechanism as any Service.
5. `AAAA` is the IPv6 record. The resolver asks for IPv4 (`A`) and IPv6 (`AAAA`) in parallel.

</details>

## Cleanup

None.
