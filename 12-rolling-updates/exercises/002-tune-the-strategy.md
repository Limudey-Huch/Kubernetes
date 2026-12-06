# Exercise 002 — Tune the Strategy

**Chapter:** 12 Rolling Updates | **Time:** ~15 min

## Goal

Change `maxSurge` and `maxUnavailable`, and see how the shape of the rollout changes.

**Needs:** the `lifecycle` lab, 3 replicas, `v2` (exercise 001).

## Tasks

**1.** The current strategy:

```bash
kubectl get deployment demo -n lifecycle -o jsonpath='{.spec.strategy}{"\n"}'
```

**2.** "No extra Pods" — surge 0, unavailable 1:

```bash
kubectl patch deployment demo -n lifecycle -p '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":0,"maxUnavailable":1}}}}'
```

Open a second terminal and watch:

```bash
watch -n1 kubectl get deployment,pods -n lifecycle -l app=demo
```

Then update to v3 and watch the `READY` column:

```bash
kubectl set env deployment/demo -n lifecycle VERSION=v3
kubectl annotate deployment demo -n lifecycle kubernetes.io/change-cause="v3" --overwrite
kubectl rollout status deployment demo -n lifecycle
```

**3.** "Fast" — surge 3, unavailable 0:

```bash
kubectl patch deployment demo -n lifecycle -p '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":3,"maxUnavailable":0}}}}'
date +%T
kubectl set env deployment/demo -n lifecycle VERSION=v4
kubectl annotate deployment demo -n lifecycle kubernetes.io/change-cause="v4" --overwrite
kubectl rollout status deployment demo -n lifecycle
date +%T
```

**4.** Back to the defaults:

```bash
kubectl patch deployment demo -n lifecycle -p '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":"25%","maxUnavailable":"25%"}}}}'
```

## Questions

1. What were the default values in task 1?
2. In task 2, what was the highest number of Pods? The lowest number of Ready Pods?
3. In task 3, how many Pods existed at the peak? Was it faster than task 2? Why?
4. Which setting would you choose for: (a) a cluster with no spare CPU; (b) an app that must never lose capacity; (c) a fast update of an app with many replicas?

<details>
<summary>Solution</summary>

1. `{"rollingUpdate":{"maxSurge":"25%","maxUnavailable":"25%"},"type":"RollingUpdate"}`.
2. Never more than 3 Pods. Ready dropped to 2 (`2/3`) while each new Pod started — one old Pod was removed first, then a new one created.
3. 6 Pods at the peak (3 old + 3 new). Faster — all 3 new Pods started together, so the update took about one start time instead of three.
4. (a) `maxSurge: 0, maxUnavailable: 1` — no extra resources. (b) `maxSurge: 1, maxUnavailable: 0`. (c) A large `maxSurge` (or percentages), `maxUnavailable: 0`.

</details>

## Cleanup

None — keep the lab.
