# Exercise 001 — Scale Up and Down

**Chapter:** 11 Scaling | **Time:** ~15 min

## Goal

Scale the demo app from 1 to 3 Pods and back, and follow how the ReplicaSet, the endpoints and the traffic change.

**Needs:** the `lifecycle` lab from [chapter 10, exercise 000](../../10-deploying-and-health/exercises/000-lab-setup.md), with 1 Ready replica.

## Tasks

Open **two terminals** on the VM.

**1.** Terminal 1 — watch:

```bash
watch -n1 kubectl get deploy,rs,pods -n lifecycle -l app=demo
```

**2.** Terminal 2 — scale to 3 and look at the endpoints **during** the startup (the new Pods need 20 seconds). Copy the whole block at once:

```bash
kubectl scale deployment demo -n lifecycle --replicas=3
sleep 5
kubectl get endpointslices -n lifecycle -o json | jq -c '.items[].endpoints[] | {pod: .targetRef.name, ready: .conditions.ready}'
for i in 1 2 3 4 5 6 7 8 9; do kubectl exec -n lifecycle client -- wget -qO- http://demo; done | sort | uniq -c
```

**3.** Terminal 2 — wait until all three are Ready, and send the same 9 requests:

```bash
kubectl rollout status deployment demo -n lifecycle
for i in 1 2 3 4 5 6 7 8 9; do kubectl exec -n lifecycle client -- wget -qO- http://demo; done | sort | uniq -c
```

`sort | uniq -c` counts how many answers came from each Pod.

**4.** Terminal 2 — scale back to 1. Which Pod survives?

```bash
kubectl get pods -n lifecycle -l app=demo
kubectl scale deployment demo -n lifecycle --replicas=1
kubectl rollout status deployment demo -n lifecycle
kubectl get pods -n lifecycle -l app=demo
kubectl get events -n lifecycle --sort-by=.lastTimestamp | grep -E "SuccessfulCreate|SuccessfulDelete|ScalingReplicaSet" | tail -6
```

Stop terminal 1 with `Ctrl+C`.

## Questions

1. Which number changed first in terminal 1 — the Deployment's, the ReplicaSet's or the Pods'?
2. In task 2, which Pods answered? Why not the new ones?
3. In task 3, did all three Pods answer? Was the split exactly even?
4. Did scaling create a new ReplicaSet? Did the original Pod restart?
5. On scale-down, which Pods were removed — the oldest or the newest?
6. Which event reasons tell the story of the scale-up and scale-down?

<details>
<summary>Solution</summary>

1. The Deployment's desired count, then the ReplicaSet's `DESIRED`, then new Pods appeared (`0/1` first).
2. Only the original Pod (all 9 answers). The new Pods were listed with `ready: false` — they were still starting, and get no traffic until Ready.
3. Usually yes, but not evenly (for example 4/3/2). kube-proxy picks a Pod at random for each connection, so with only 9 requests one Pod may even get none — run the loop again and it shows up. All three are in the endpoints with `ready: true`.
4. No new ReplicaSet — terminal 1 shows the same one with `DESIRED 3`. The original Pod kept running with 0 restarts.
5. The newest. With equal readiness, the ReplicaSet prefers to delete the Pods that have run for the shortest time.
6. `ScalingReplicaSet` on the Deployment (`Scaled up/down replica set ...`), `SuccessfulCreate` / `SuccessfulDelete` on the ReplicaSet.

</details>

## Cleanup

None — keep 1 replica.
