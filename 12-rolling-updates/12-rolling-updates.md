# 12 — Rolling Updates & Rollbacks

How Kubernetes replaces a running version of an application with a new one — without downtime — and how to go back when the new version is bad.

**Before you start:** [chapter 10](../10-deploying-and-health/10-deploying-and-health.md) (readiness) and [chapter 11](../11-scaling/11-scaling.md) (scaling). The `lifecycle` lab is used again.

This chapter explains. The hands-on part is in the [exercises](exercises/README.md).

---

## Goals

By the end of this chapter you can:

- Explain how a **rolling update** replaces Pods step by step, using two ReplicaSets.
- Tune a rollout with `maxSurge` and `maxUnavailable`.
- Read the rollout history, and roll back to an earlier revision.
- Explain how readiness protects users from a bad release, and when to use the `Recreate` strategy.

---

## 1. What triggers an update

A rollout starts when the **Pod template** changes — the image, an environment variable, a probe, a label in the template. Scaling (`replicas`) does **not** start a rollout (chapter 11).

| Command | Changes the template? |
|---|---|
| `kubectl set image deployment/demo demo=app:v2` | Yes |
| `kubectl set env deployment/demo VERSION=v2` | Yes |
| edit the file, `kubectl apply` | Yes, if the template changed |
| `kubectl rollout restart deployment/demo` | Yes (adds a restart timestamp) — new Pods, same version |
| `kubectl scale ...` | No |

Each different template gets its own **ReplicaSet**, named by the template's hash (chapter 02). The Deployment then moves Pods from the old ReplicaSet to the new one.

---

## 2. A rolling update, step by step

`replicas: 3`, default strategy, update v1 → v2:

```text
            old RS (v1)    new RS (v2)    Ready Pods serving
start           3              0           v1 v1 v1
step 1          3              1 (starting) v1 v1 v1         ← surge: 4 Pods total
step 2          2              1 ✓          v1 v1 v2         ← one old removed only after new is Ready
step 3          2              2 (starting) v1 v1 v2
   ...
end             0              3            v2 v2 v2
```

Two settings in `spec.strategy.rollingUpdate` decide the speed and the safety:

| Setting | Meaning | Default |
|---|---|---|
| `maxSurge` | How many Pods **above** `replicas` may exist during the update | 25% (rounded **up**) |
| `maxUnavailable` | How many Pods **below** `replicas` may be not-ready during the update | 25% (rounded **down**) |

With 3 replicas: surge = 1, unavailable = 0 → always 3 Ready Pods, one extra while updating.

| Choice | Effect |
|---|---|
| `maxSurge: 1, maxUnavailable: 0` | Safest: never fewer Pods than `replicas`. Needs room for one extra Pod |
| `maxSurge: 0, maxUnavailable: 1` | No extra resources, but capacity drops by one during the update |
| Large `maxSurge` | Faster rollout, more resources at the peak |

During the update, both versions answer requests — clients may see v1 and v2 mixed for a short time. Applications must tolerate that (for example, compatible APIs and database changes).

---

## 3. Readiness is the safety net

The Deployment removes an old Pod only after a new Pod is **Ready**. So if the new version never becomes ready (crash, bad config, failing readiness probe):

- the rollout **stops** after the first new Pod(s),
- the old Pods keep serving — users are not affected,
- after `progressDeadlineSeconds` the Deployment reports `Progressing=False` (chapter 05), and `kubectl rollout status` fails.

Without a readiness probe, a Pod is "ready" as soon as it starts — and a broken version can replace every working Pod.

---

## 4. History and rollback

Old ReplicaSets are kept (scaled to 0) — by default the last 10 (`revisionHistoryLimit`). Each one is a **revision**:

| Command | Does |
|---|---|
| `kubectl rollout history deployment/demo` | List revisions (with `CHANGE-CAUSE`, from the `kubernetes.io/change-cause` annotation) |
| `kubectl rollout history deployment/demo --revision=2` | Show the template of one revision |
| `kubectl rollout undo deployment/demo` | Go back to the previous revision |
| `kubectl rollout undo deployment/demo --to-revision=2` | Go back to a specific revision |
| `kubectl rollout status deployment/demo` | Wait for the current rollout to finish |

A rollback **is** a rolling update — to an old template. The old ReplicaSet is scaled up again and gets a **new** revision number.

> **In a declarative workflow** (chapter 04, later Argo CD) the file in Git is the source of truth. `rollout undo` changes only the cluster — the next `apply` brings the bad version back. Use `undo` to stop the damage quickly, then revert the change in Git.

---

## 5. The other strategy: Recreate

```yaml
spec:
  strategy:
    type: Recreate
```

All old Pods are stopped **first**, then the new ones start. There is downtime — from the moment the old Pods stop until the new ones are Ready.

Use it only when two versions must **never** run at the same time — for example, an app that changes a database schema in a way the old version can't handle, or that holds an exclusive lock.

---

## Summary

- Changing the **Pod template** starts a rollout; each template version is a ReplicaSet (a **revision**).
- A **rolling update** moves Pods from the old to the new ReplicaSet step by step, controlled by `maxSurge` and `maxUnavailable`.
- Old Pods are removed only when new ones are **Ready** — readiness stops a bad release from taking the app down.
- `kubectl rollout history / undo / status` show and revert revisions; in a GitOps workflow, also revert the file.
- **Recreate** stops everything first — downtime, but never two versions at once.

### Check yourself

1. Which of these starts a rollout: changing the image, scaling to 5, adding a label to the Deployment's own metadata, changing an environment variable?
2. With 4 replicas and default settings, how many Pods can exist at most during an update? How many must be ready at least?
3. The new version fails its readiness probe. What happens to users?
4. After `kubectl rollout undo`, why might the bad version come back an hour later?
5. When would you choose `Recreate`?

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Rollout stuck, `Progressing=False ProgressDeadlineExceeded` | New Pods never Ready | Check new Pods' events and logs; fix, or `rollout undo` |
| Rollout stuck at "1 old replicas are pending termination" | Old Pods slow to stop (ignore `SIGTERM`) | Handle `SIGTERM`; check `terminationGracePeriodSeconds` |
| Nothing happens after `apply` | Template unchanged (only `replicas` or metadata) | Expected; `rollout restart` if you need new Pods |
| `CHANGE-CAUSE` is `<none>` | No `kubernetes.io/change-cause` annotation | `kubectl annotate deployment/demo kubernetes.io/change-cause="..."` |
| Bad version returns after an undo | The file / Git still has it | Revert the change in the file |

---

## Exercises

Update, break, and roll back: [exercises/](exercises/README.md)

---

## Further reading

- [Updating a Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#updating-a-deployment)
- [Rolling back a Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-back-a-deployment)
- [Deployment strategy](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#strategy)
- [Performing a rolling update (tutorial)](https://kubernetes.io/docs/tutorials/kubernetes-basics/update/update-intro/)
