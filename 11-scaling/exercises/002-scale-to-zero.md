# Exercise 002 — Scale to Zero

**Chapter:** 11 Scaling | **Time:** ~5 min

## Goal

"Switch off" an application without deleting it, and switch it back on.

**Needs:** the `lifecycle` lab with 1 replica.

## Tasks

**1.** Scale to zero and see what is left:

```bash
kubectl scale deployment demo -n lifecycle --replicas=0
sleep 5
kubectl get all -n lifecycle
```

**2.** Call the Service:

```bash
kubectl exec -n lifecycle client -- wget -qO- -T 3 http://demo
```

**3.** Switch it back on:

```bash
kubectl scale deployment demo -n lifecycle --replicas=1
kubectl rollout status deployment demo -n lifecycle
kubectl exec -n lifecycle client -- wget -qO- http://demo
```

## Questions

1. Which objects were still there after task 1, and what was gone?
2. What did the client get in task 2, and why?
3. When is scale-to-zero useful?

<details>
<summary>Solution</summary>

1. The Deployment (`0/0`), the ReplicaSet (`DESIRED 0`) and the Service were still there. Only the `demo` Pods were gone (the `client` Pod is not part of the app).
2. An error (`Connection refused` or `download timed out`). The Service exists and its name resolves, but there is no Pod behind it to forward to.
3. To switch off an app that is not always needed (a test environment at night), or during maintenance — while keeping its configuration and history. Coming back takes as long as the app needs to become Ready (here ~20 s).

</details>

## Cleanup

None — the app is back at 1 replica.
