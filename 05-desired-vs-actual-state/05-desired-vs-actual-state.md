# 05 — Desired vs Actual State: Status, Conditions & Events

How Kubernetes tells you what it is doing: the `status` of an object, its **conditions**, its **generation**, and the **events** that explain how it got there.

**Before you start:** [chapter 04](../04-declarative-management/04-declarative-management.md) — applying manifests.

This chapter explains. The hands-on part is in the [exercises](exercises/README.md).

---

## Goals

By the end of this chapter you can:

- Read `spec` and `status` and explain who writes each one.
- Use `generation` and `observedGeneration` to tell whether a change was processed.
- Read the **conditions** of a Deployment and a Pod.
- Use **events** to find out why something did not happen.

---

## 1. Two halves of every object

```text
                API object
                    │
        ┌───────────┴───────────┐
        ▼                       ▼
      spec                    status
   DESIRED state           OBSERVED state
   written by you          written by controllers / kubelet
   "3 replicas, nginx"     "3 replicas, 2 ready"
```

- `apply` changes only `spec`. Nobody but Kubernetes writes `status`.
- `status` is a **report**, not a promise. It is updated each time a controller (or the kubelet, for Pods) looks at the real world.
- The columns of `kubectl get` are mostly read from `status`: `READY 2/3` for a Deployment is `status.readyReplicas` / `spec.replicas`.

When everything is fine, `status` matches `spec`. When it doesn't, the three tools below tell you **where** reconciliation is and **why** it is stuck.

---

## 2. generation and observedGeneration — "was my change seen?"

| Field | Where | Who updates it | When |
|---|---|---|---|
| `metadata.generation` | metadata | API server | +1 every time **`spec`** changes |
| `status.observedGeneration` | status | The controller | When it has processed that generation |

```text
apply replicas: 5  ──►  generation: 2   observedGeneration: 1   ← controller hasn't seen it yet
           (a moment later)
                        generation: 2   observedGeneration: 2   ← seen and acted on
```

- `generation == observedGeneration` → the controller has seen your latest change. It does **not** mean the work is finished — that is what conditions are for.
- Changing only `metadata` (a label, an annotation) does **not** change `generation`. Only `spec` changes do.

---

## 3. Conditions — "how is it going?"

**Conditions** are a short list of yes/no answers inside `status`. Each has a `type`, a `status` (`True`, `False`, `Unknown`), a `reason` (one word) and a `message` (a sentence).

### Deployment conditions

| Type | `True` means | When `False` |
|---|---|---|
| **Available** | Enough Pods are ready to serve (`MinimumReplicasAvailable`) | Too few ready Pods |
| **Progressing** | The rollout is moving or has completed (`NewReplicaSetAvailable`) | Stuck: `ProgressDeadlineExceeded` |

A Deployment can be `Available=True` **and** `Progressing=False` at the same time: the old Pods still serve traffic, but the new version is stuck. By default a rollout is declared stuck after `progressDeadlineSeconds` = 600 seconds without progress. `kubectl rollout status` then fails with an error — which is what a CI pipeline checks.

### Pod conditions

The kubelet and the scheduler report a Pod's way to "ready" as conditions, in order:

```text
PodScheduled ──► Initialized ──► PodReadyToStartContainers ──► ContainersReady ──► Ready
 (scheduler)       (init containers)     (sandbox + network)       (all containers)    (can get traffic)
```

The first condition that is `False` tells you where the Pod is stuck. For example, `PodScheduled=False` with reason `Unschedulable` means no node could take it.

---

## 4. Events — "what happened, and why?"

**Events** are short messages that components write about objects: the controller created a Pod, the scheduler placed it, the kubelet pulled an image, a pull failed.

| Field | Example |
|---|---|
| `TYPE` | `Normal` or `Warning` |
| `REASON` | `SuccessfulCreate`, `Scheduled`, `Pulled`, `Failed`, `FailedScheduling`, `BackOff` |
| `OBJECT` | `pod/web-6d4bc4d5fb-lxvwn` |
| `MESSAGE` | `0/1 nodes are available: 1 Insufficient cpu.` |

Where to see them:

| Command | Shows |
|---|---|
| `kubectl describe <type> <name>` | The events of **one** object, at the bottom |
| `kubectl get events --sort-by=.lastTimestamp` | All events in the namespace, oldest first |
| `kubectl get events --field-selector type=Warning` | Only the problems |
| `kubectl get events --field-selector involvedObject.name=<name>` | Events about one object |

Events are **temporary** — by default they are kept for one hour. They explain recent history, not the whole life of an object.

---

## 5. Putting it together — a debugging order

When something does not reach the desired state:

```text
1. kubectl get         → is READY / STATUS what I expect?
2. generation          → did the controller see my change?
3. conditions          → which step is False, and what is the reason?
4. events (describe)   → the message that explains it
```

| Symptom | Condition | Typical event |
|---|---|---|
| Pod `Pending` | `PodScheduled=False` | `FailedScheduling: Insufficient cpu` |
| Pod `ImagePullBackOff` | `ContainersReady=False` | `Failed to pull image ... not found` |
| Rollout never finishes | `Progressing=False, ProgressDeadlineExceeded` | Warnings on the new Pods |

---

## Summary

- **spec** = desired (you write it), **status** = observed (Kubernetes writes it).
- `generation` grows with every `spec` change; `observedGeneration` shows the controller caught up.
- **Conditions** are yes/no health answers with a reason; the first `False` one tells you where things are stuck.
- **Events** tell the story — `Normal` for progress, `Warning` for problems — and expire after about an hour.
- Debug in order: `get` → generation → conditions → events.

### Check yourself

1. Who writes `status`? Can you change it with `kubectl apply`?
2. You add a label to a Deployment. Does `generation` change? You change the image. Does it?
3. A Deployment shows `Available=True` and `Progressing=False`. Is the app down?
4. A Pod is `Pending`. Which condition do you check first, and which event?
5. Why might `kubectl get events` show nothing about a problem from yesterday?

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `observedGeneration` stays lower than `generation` | The controller is not running | Check `kube-controller-manager` in `kube-system` (chapter 02) |
| `kubectl rollout status` fails: `exceeded its progress deadline` | New Pods never became ready | Check the new Pods' events; fix the manifest and apply |
| No events for an old problem | Events expired (1 hour) | Reproduce the problem, or check logs |
| `describe` shows `<none>` under Events | Nothing happened recently to that object | Look at related objects (the ReplicaSet, the Pods) |

---

## Exercises

Read the cluster's reports: [exercises/](exercises/README.md)

---

## Further reading

- [Object spec and status](https://kubernetes.io/docs/concepts/overview/working-with-objects/#object-spec-and-status)
- [Deployment status and conditions](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#deployment-status)
- [Pod conditions](https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/#pod-conditions)
- [Debugging Pods](https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/)
