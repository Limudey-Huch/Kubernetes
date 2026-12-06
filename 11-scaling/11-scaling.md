# 11 — Scaling Applications

How to run more (or fewer) copies of an application, how traffic follows, and why some applications cannot simply be scaled.

**Before you start:** [chapter 10](../10-deploying-and-health/10-deploying-and-health.md) — readiness probes and the `lifecycle` lab.

This chapter explains. The hands-on part is in the [exercises](exercises/README.md).

---

## Goals

By the end of this chapter you can:

- Scale a Deployment up and down, imperatively and declaratively.
- Explain how new Pods start receiving traffic, and which Pods are removed first on scale-down.
- Explain the difference between **stateless** and **stateful** applications, and why scaling a stateful app with a Deployment goes wrong.
- Make an application scale automatically with a **HorizontalPodAutoscaler (HPA)**.

---

## 1. Scaling = changing one number

Scaling a Deployment changes only `spec.replicas` — the desired state. The controllers do the rest (chapter 02):

```text
replicas: 1 ──► 3

Deployment controller   → updates its ReplicaSet: replicas 3
ReplicaSet controller   → 1 Pod exists, 3 wanted → creates 2 Pods
Scheduler               → places them on nodes
kubelet                 → starts containers, runs probes
EndpointSlice           → adds each Pod when it becomes Ready
Service / kube-proxy    → spreads new connections over 3 Pods
```

| How | Command | Notes |
|---|---|---|
| Imperative | `kubectl scale deployment demo --replicas=3` | Quick. Creates drift if the Deployment comes from a file (chapter 04) |
| Declarative | change `replicas:` in the file, `kubectl apply` | The file stays the source of truth |
| Automatic | HorizontalPodAutoscaler (section 4) | Kubernetes changes `replicas` for you |

Scaling **does not** create a new ReplicaSet and does not restart existing Pods — `replicas` is not part of the Pod template.

---

## 2. Traffic follows readiness

- A new Pod receives traffic only after it is **Ready** (chapter 10). With a slow start, scaling up is not instant — plan ahead for traffic peaks.
- Clients don't change anything: they keep calling the Service; the EndpointSlice grows and shrinks.
- On **scale-down**, the ReplicaSet chooses which Pods to remove — not-ready Pods first, then (roughly) the newest. Removed Pods are taken out of the endpoints and get `SIGTERM`, so a well-behaved app can finish its current requests.

**Scale to zero** (`--replicas=0`) keeps the Deployment, the Service and the history, but runs no Pods. The Service still exists, with no endpoints → connections are refused. A common way to "switch off" an app without deleting it.

---

## 3. Stateless vs stateful

Scaling works perfectly when every copy is **interchangeable**:

| | Stateless | Stateful |
|---|---|---|
| Keeps data between requests? | No — state lives elsewhere (database, cache) | Yes — in memory or on its own disk |
| Any copy can answer any request? | Yes | No — each copy knows different things |
| Examples | Web front end, REST API | Database, message queue, in-memory session store |
| Scale with a Deployment? | ✅ | ❌ Copies drift apart |

```text
Stateful app, scaled to 3 with a Deployment:

        Service (random Pod per request)
       ┌───────────┼───────────┐
       ▼           ▼           ▼
   counter=5   counter=0   counter=2      ← three different "truths"
```

A Deployment only manages **how many** Pods run. It knows nothing about the data inside them: it does not copy it, sync it, or give a Pod its data back when it is replaced.

The fix is to move the state **out** of the Pod — into a database or cache that every copy shares. Then the app becomes stateless, and it scales. Until then, run it with **one** replica.

---

## 4. Automatic scaling — HPA

A **HorizontalPodAutoscaler (HPA)** watches a metric and changes `replicas` between a minimum and a maximum for you:

```text
metrics-server ──► HPA: "average CPU 160% of request > target 50%" ──► Deployment replicas 1 → 4
```

It is one more reconciliation loop (chapter 02), run by kube-controller-manager: every 15 seconds it compares the measured value with the target and sets `replicas`.

| Needs | Why |
|---|---|
| **metrics-server** | Measures CPU and memory of every Pod (also what `kubectl top` shows). Not installed by kubeadm — you install it in exercise 004 |
| **`resources.requests.cpu`** on the containers | The target is a **percentage of the request**. No request → the HPA shows `<unknown>` and does nothing |
| `minReplicas` / `maxReplicas` | The limits it may move between |

- **Scale up** is fast: as soon as the average is above the target.
- **Scale down** waits — by default **5 minutes** of lower load (`stabilizationWindowSeconds`), so a short pause doesn't remove Pods that are needed again a moment later.
- Once an HPA controls a Deployment, don't scale it by hand and don't keep `replicas:` in a file you re-apply — the HPA overwrites it.

CPU and memory come from metrics-server. Scaling on other metrics (requests per second, queue length) needs Prometheus and an adapter — a later topic.

---

## Summary

- Scaling changes `spec.replicas`; the ReplicaSet adds or removes Pods. No new ReplicaSet, no restarts.
- New Pods get traffic when **Ready**; the Service and clients need no change.
- Scale-down removes not-ready, then newer Pods; scale to zero keeps everything but the Pods.
- **Stateless** apps scale freely. **Stateful** apps scaled by a Deployment end up with several different states.
- An **HPA** scales automatically: it needs metrics-server and CPU requests, scales up fast and down slowly.

### Check yourself

1. You scale from 2 to 5 replicas. Does Kubernetes create a new ReplicaSet? Do the 2 existing Pods restart?
2. Your app takes 60 seconds to become ready. A traffic peak starts now. When do the new Pods help?
3. What does a client of the Service see when the Deployment is scaled to 0?
4. Why does a Deployment not keep the state of 3 replicas in sync?
5. What does an HPA need in order to work? Why does it scale down more slowly than up?

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| New Pods stay `Pending` | Not enough CPU/memory on the nodes | `kubectl describe pod` → `FailedScheduling` (chapter 05) |
| Replicas jump back after `kubectl scale` | Someone re-applied the file, or an HPA controls `replicas` | Scale in the file; check `kubectl get hpa` |
| Users see different data on each request | A stateful app scaled with a Deployment | Move state out of the Pod, or use one replica |
| Scale-up is slow | Slow startup / readiness | Expected — readiness protects users. Scale earlier |
| HPA `TARGETS` shows `<unknown>` | metrics-server missing, or no CPU `requests` on the containers | `kubectl top pods`; add `resources.requests.cpu` |
| `kubectl top`: `Metrics API not available` | metrics-server not installed or not ready (on kubeadm: missing `--kubelet-insecure-tls`) | `kubectl get deploy metrics-server -n kube-system`, check its logs |

---

## Exercises

More Pods, fewer Pods, a counter that can't be scaled, and an HPA that scales by itself: [exercises/](exercises/README.md)

---

## Further reading

- [Scaling a Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#scaling-a-deployment)
- [Horizontal Pod Autoscaling](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/)
