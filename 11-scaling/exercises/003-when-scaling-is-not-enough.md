# Exercise 003 — When Scaling Is Not Enough

**Chapter:** 11 Scaling | **Time:** ~5 min

## Goal

Scale an app that keeps state inside the Pod — a counter — and see why the copies stop agreeing.

**Needs:** the `lifecycle` lab with 1 Ready replica. The app's `/cgi-bin/increment` adds 1 to a counter kept **inside the container** and prints it.

## Tasks

**1.** Scale to 3 and increment the counter 9 times:

```bash
kubectl scale deployment demo -n lifecycle --replicas=3
kubectl rollout status deployment demo -n lifecycle
for i in $(seq 1 9); do kubectl exec -n lifecycle client -- wget -qO- http://demo/cgi-bin/increment; done
```

## Questions

1. Did the counter go up 1, 2, 3 … 9? What did you see instead?
2. How would you make this app scale correctly?

<details>
<summary>Solution</summary>

1. No. The numbers jump around (`1`, `1`, `2`, `3`, `1`, `2`…): each Pod keeps its **own** counter, and kube-proxy sends every request to a random Pod. There is no "real" value.
2. Move the counter **out** of the Pod into a shared store (a database, Redis), so every Pod reads and writes the same value. Until then, keep it at **one** replica.

</details>

## Cleanup

```bash
kubectl scale deployment demo -n lifecycle --replicas=1
```

Keep the `lifecycle` lab for chapter 12.
