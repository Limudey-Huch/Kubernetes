# Exercise 004 — A Bad Release

**Chapter:** 12 Rolling Updates | **Time:** ~15 min

## Goal

Ship a version that never becomes ready, see that users are protected, and roll it back.

**Needs:** the `lifecycle` lab with 3 Ready replicas.

## Tasks

**1.** Shorten the progress deadline, so the Deployment gives up after 30 seconds:

```bash
kubectl patch deployment demo -n lifecycle -p '{"spec":{"progressDeadlineSeconds":30}}'
kubectl rollout status deployment demo -n lifecycle
```

**2.** Open **two terminals**.

Terminal 1 — the client:

```bash
kubectl exec -n lifecycle client -- sh -c 'while true; do wget -qO- -T 1 http://demo || echo FAILED; sleep 1; done'
```

Terminal 2 — release a "bad" version: it would need 10 minutes to become ready:

```bash
kubectl set env deployment/demo -n lifecycle VERSION=bad START_DELAY=600
kubectl rollout status deployment demo -n lifecycle --timeout=60s
echo "exit code: $?"
```

**3.** Terminal 2 — investigate:

```bash
kubectl get deployment demo -n lifecycle
kubectl get rs,pods -n lifecycle -l app=demo
kubectl get deployment demo -n lifecycle -o jsonpath='{range .status.conditions[*]}{.type}={.status} ({.reason}){"\n"}{end}'
```

**4.** Terminal 2 — roll back:

```bash
kubectl rollout undo deployment demo -n lifecycle
kubectl rollout status deployment demo -n lifecycle
kubectl get rs,pods -n lifecycle -l app=demo
```

Stop terminal 1 with `Ctrl+C`.

## Questions

1. Did terminal 1 ever print `FAILED` or `Version: bad`?
2. How many "bad" Pods were created? Why did the rollout not continue?
3. What did `rollout status` print, and with which exit code? Which condition explains it?
4. What happened to the bad Pods after the undo?
5. What would have happened if the app had **no** readiness probe?

<details>
<summary>Solution</summary>

1. Neither. The old Pods kept answering; the bad Pod never became Ready, so it got no traffic.
2. One (`maxSurge` 1, `maxUnavailable` 0): the Deployment waits for it to be Ready before removing an old Pod — which never happens.
3. `error: deployment "demo" exceeded its progress deadline`, exit code `1`. Condition `Progressing=False (ProgressDeadlineExceeded)`, while `Available=True`.
4. The bad ReplicaSet was scaled to 0 and its Pod deleted. The previous ReplicaSet was already at 3, so nothing else changed.
5. Without a readiness probe, "started" = "ready". The bad Pods would have been counted as ready at once, the old Pods removed, and every user would hit the broken version.

</details>

## Cleanup

```bash
kubectl patch deployment demo -n lifecycle -p '{"spec":{"progressDeadlineSeconds":600}}'
```
