# Exercise 001 — Rolling Update

**Chapter:** 12 Rolling Updates | **Time:** ~15 min

## Goal

Update the demo app from v1 to v2 while a client keeps calling it, and watch the two ReplicaSets trade Pods.

**Needs:** the `lifecycle` lab from [chapter 10, exercise 000](../../10-deploying-and-health/exercises/000-lab-setup.md).

## Tasks

**1.** Prepare: 3 replicas, and a shorter start delay (5 s) so the update doesn't take minutes. Then mark this revision:

```bash
kubectl set env deployment/demo -n lifecycle START_DELAY=5
kubectl scale deployment demo -n lifecycle --replicas=3
kubectl rollout status deployment demo -n lifecycle
kubectl annotate deployment demo -n lifecycle kubernetes.io/change-cause="v1, start delay 5s" --overwrite
kubectl get rs -n lifecycle
```

**2.** Open **three terminals** on the VM.

Terminal 1 — a client calling every second:

```bash
kubectl exec -n lifecycle client -- sh -c 'while true; do wget -qO- -T 1 http://demo || echo FAILED; sleep 1; done'
```

Terminal 2 — watch the ReplicaSets:

```bash
watch -n1 kubectl get rs,pods -n lifecycle -l app=demo
```

Terminal 3 — update to v2:

```bash
kubectl set env deployment/demo -n lifecycle VERSION=v2
kubectl annotate deployment demo -n lifecycle kubernetes.io/change-cause="v2" --overwrite
kubectl rollout status deployment demo -n lifecycle
```

Watch terminals 1 and 2 until the rollout finishes, then stop them with `Ctrl+C`.

**3.** Terminal 3 — look at the result:

```bash
kubectl get rs -n lifecycle
kubectl rollout history deployment demo -n lifecycle
kubectl get events -n lifecycle --sort-by=.lastTimestamp | grep ScalingReplicaSet | tail -6
```

## Questions

1. Did terminal 1 show any `FAILED` lines? Did v1 and v2 answers appear mixed for a while?
2. In terminal 2, how many Pods existed at most during the update? Why that number?
3. What was the order: was an old Pod removed before or after a new one was Ready?
4. How many ReplicaSets exist now, and what is `DESIRED` for each?
5. What do the `ScalingReplicaSet` events show?

<details>
<summary>Solution</summary>

1. No `FAILED` lines. For several seconds both `Version: v1` and `Version: v2` answered — both versions were Ready at the same time.
2. 4 = 3 replicas + `maxSurge` (25% of 3, rounded up = 1). `maxUnavailable` (25% of 3, rounded down = 0) kept 3 Ready Pods all the time.
3. After. A v1 Pod was removed only when a v2 Pod had become Ready.
4. Several (one per template so far: `START_DELAY=20`, `START_DELAY=5`, `v2`). The `v2` one has `DESIRED 3`, the others `0` — kept for rollback.
5. The trade, step by step: `Scaled up replica set <new> from 0 to 1`, `Scaled down replica set <old> from 3 to 2`, ... until new = 3 and old = 0.

</details>

## Cleanup

None — keep the lab.
