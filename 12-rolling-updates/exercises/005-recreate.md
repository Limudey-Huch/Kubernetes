# Exercise 005 — Recreate

**Chapter:** 12 Rolling Updates | **Time:** ~10 min

## Goal

Switch to the `Recreate` strategy, update, and measure the downtime.

**Needs:** the `lifecycle` lab with 3 Ready replicas.

## Tasks

**1.** Change the strategy (the `rollingUpdate` settings must be removed with it):

```bash
kubectl patch deployment demo -n lifecycle -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null}}}'
kubectl get deployment demo -n lifecycle -o jsonpath='{.spec.strategy}{"\n"}'
```

**2.** Open **two terminals**.

Terminal 1 — the client:

```bash
kubectl exec -n lifecycle client -- sh -c 'while true; do wget -qO- -T 1 http://demo || echo FAILED; sleep 1; done'
```

Terminal 2 — update and watch:

```bash
kubectl set env deployment/demo -n lifecycle VERSION=v5
kubectl get pods -n lifecycle -l app=demo -w
```

Stop both terminals with `Ctrl+C` when 3 new Pods are `1/1`.

**3.** Back to rolling updates:

```bash
kubectl patch deployment demo -n lifecycle -p '{"spec":{"strategy":{"type":"RollingUpdate","rollingUpdate":{"maxSurge":"25%","maxUnavailable":"25%"}}}}'
```

## Questions

1. In what order did things happen in terminal 2?
2. How many `FAILED` lines did terminal 1 print? Did v-old and v5 ever answer together?
3. What decides the length of the downtime?
4. Give one situation where `Recreate` is the right choice despite the downtime.

<details>
<summary>Solution</summary>

1. All three old Pods went to `Terminating` at once; only after they were gone, three new Pods were created, `0/1` for ~5 s, then `1/1`.
2. Several (about the time for old Pods to stop plus the new Pods' start and readiness). Never both versions together.
3. How fast the old Pods stop, plus how long the new Pods need to become Ready (`START_DELAY`, probe periods, image pull).
4. When two versions must never run at the same time: a database schema change the old version can't handle, an exclusive lock or license, a single-writer app.

</details>

## Cleanup

Remove the whole `lifecycle` lab (chapters 10–12):

```bash
kubectl delete namespace lifecycle
rm -rf ~/labs/10
```
