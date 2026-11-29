# 03 — Resources, Labels & Selectors

How Kubernetes objects find and connect to each other, how to explore the API, and why labels are the glue that holds everything together.

**Before you start:** [chapter 02](../02-reconciliation-loop/02-reconciliation-loop.md) — the Deployment → ReplicaSet → Pod chain.

This chapter explains. The hands-on part is in the [exercises](exercises/README.md).

---

## Goals

By the end of this chapter you can:

- Name the three ways objects relate: **ownership**, **selection**, **reference**.
- Choose the right command to explore any object in the cluster.
- Explain what **labels** and **selectors** are.
- Predict what happens when a Pod's labels change.

---

## 1. How objects relate

Objects in Kubernetes don't live alone. They are connected in three different ways:

```text
OWNERSHIP                 SELECTION                  REFERENCE
(parent → child)          (query by labels)          (points to one exact object)

Deployment                Service                    EndpointSlice
    │ owns                    │ selector: app=hello        │ targetRef
    ▼                         ▼                            ▼
ReplicaSet                "every Pod with             Pod hello-...-whcqz
    │ owns                 app=hello"                 Pod hello-...-pc9vq
    ▼
Pod
```

| Relationship | Stored as | Example | Fixed or dynamic? |
|---|---|---|---|
| **Ownership** | `metadata.ownerReferences` on the child | ReplicaSet → Pod | Set when the child is created; removed if the child stops matching |
| **Selection** | `spec.selector` on the selecting object | Service → Pods | Dynamic — recalculated all the time |
| **Reference** | A field naming another object | EndpointSlice → Pod | Points to one exact object |

- **Ownership** decides who manages an object and what is deleted with it (chapter 02).
- **Selection** is just a stored **query**. A Service owns nothing — it describes which Pods it wants.
- Kubernetes turns that query into a concrete list of Pod IPs, stored in an **EndpointSlice** that **references** each Pod. Traffic to the Service goes to those IPs.

```text
Service ──selector──► (matching Pods) ──► EndpointSlice ──references──► Pod IPs
```

### Why do we need a Service at all?

Every Pod gets its own IP, but you cannot point clients at Pod IPs:

| Problem | Example |
|---|---|
| Pods are replaced, and the new Pod gets a **new IP** | Pod `10.244.0.104` is deleted; its replacement is `10.244.0.107` |
| There are usually **several copies** | Which of the 2 `hello` Pods should a client call? |
| Copies come and go | Scaling 2 → 4 → 1 |

A **Service** solves this: it gives a group of Pods **one stable name and one stable IP** (the ClusterIP) that never changes, and spreads traffic across whichever Pods match its selector right now. Clients talk to the Service, never to a Pod directly.

That is why the Service uses a **selector** and not a fixed list: the Pods behind it keep changing, but the query `app=hello` stays the same. How the traffic actually gets there is chapter 06.

---

## 2. Exploring the API

Every object in the cluster — Pod, Service, Node, Deployment — is an **API resource**. Before changing anything, learn to look:

| Command | Answers |
|---|---|
| `kubectl api-resources` | What **types** exist? (with short names, API version, namespaced or not) |
| `kubectl get <type>` | Which **objects** of that type exist? |
| `kubectl describe <type> <name>` | What is going on with this object? Human view + recent **events** |
| `kubectl explain <type>.<field>` | What does this field mean? (built-in docs, served by the API server) |
| `kubectl get <type> <name> -o yaml` | What **exactly** is stored? |

### The shape of every object

```yaml
apiVersion: apps/v1      # which API group and version
kind: Deployment         # which type
metadata:                # identity: name, namespace, labels, owner...
  name: hello
  labels:
    app: hello
spec:                    # DESIRED state — written by you
  replicas: 2
status:                  # ACTUAL state — written by Kubernetes
  availableReplicas: 2
```

`spec` vs `status` is the desired vs actual state from chapter 02 — inside one object. You only ever write `spec`; the controllers write `status`.

---

## 3. Labels

A **label** is a `key=value` tag in an object's `metadata`. You choose the keys and values; Kubernetes gives them no meaning by itself.

| Common key | Example values | Used for |
|---|---|---|
| `app` | `web`, `db` | Which application |
| `env` | `dev`, `prod` | Which environment |
| `tier` | `frontend`, `backend` | Which layer |
| `version` | `v1`, `v2` | Which release |

Some labels are added automatically. A Deployment adds `pod-template-hash` to its Pods, so each ReplicaSet (one per version) can tell its own Pods apart.

Labels can be added, changed and removed at any time — on a running object, without restarting it.

---

## 4. Selectors

A **selector** is a **query** over labels:

| Selector | Matches objects that... |
|---|---|
| `app=web` | have `app` equal to `web` |
| `app!=web` | don't have `app=web` |
| `app=web,env=prod` | match **both** (comma = AND) |
| `app in (web,db)` | have `app` equal to one of the values |
| `env notin (dev)` | don't have `env=dev` |
| `team` | have a `team` label, any value |

You use selectors yourself (`kubectl get pods -l app=web`) — and so do the controllers:

| Object | Its selector | What it does with the result |
|---|---|---|
| ReplicaSet | `app=hello, pod-template-hash=...` | **Counts** matching Pods and adds or removes Pods to reach `replicas` |
| Service | `app=hello` | **Sends traffic** to matching Pods (via the EndpointSlice) |
| Deployment | `app=hello` | Finds its ReplicaSets |

> **A ReplicaSet does not count "the Pods it created". It counts "the Pods that match its selector".**

Selectors are evaluated **continuously**. New Pods with the right labels join automatically; you never update a Service when you scale.

---

## 5. What happens when a label changes

Take one Pod of a 2-replica Deployment that sits behind a Service, and change its label from `app=hello` to `app=debug`:

| Who | Sees | Does |
|---|---|---|
| ReplicaSet | Only 1 matching Pod, wants 2 | **Releases** the Pod (removes `ownerReferences`) and creates a new one |
| Service | The Pod no longer matches | Removes it from the EndpointSlice — no more traffic |
| The Pod | — | Keeps running, managed by nobody: an **orphan** |

Put the label back, and the ReplicaSet sees 3 matching Pods for 2 replicas: it **adopts** the Pod again and deletes one extra.

Two consequences:

- **A debugging trick:** relabel a misbehaving Pod. It leaves the Service and gets replaced, but stays alive so you can inspect it.
- **A trap:** an orphan is **not** deleted with its old Deployment. Check for leftovers with `kubectl get pods --show-labels`.

Try it in [exercise 004](exercises/004-relabel-a-pod.md).

---

## Summary

- Objects relate by **ownership** (`ownerReferences`), **selection** (`selector`) and **reference** (e.g. EndpointSlice → Pod).
- `api-resources`, `get`, `describe`, `explain` and `-o yaml` explore anything in the cluster.
- Every object has `metadata`, `spec` (desired) and `status` (actual).
- **Labels** are key=value tags; **selectors** are queries over labels.
- ReplicaSets and Services find Pods **by selector, continuously** — change a label and you change who manages a Pod and who sends it traffic.

### Check yourself

1. Does a Service own its Pods? How does it find them?
2. What is the difference between `kubectl describe` and `kubectl get -o yaml`?
3. Which field of an object holds the desired state, and which the actual state?
4. You change a Pod's label from `app=hello` to `app=test`. What happens to the ReplicaSet? The Service? The Pod itself?
5. Why is an orphan Pod not deleted when you delete the Deployment?

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Service has no endpoints, connections refused | Service selector does not match the Pod labels (typo) | Compare the selector in `kubectl describe svc <name>` with `kubectl get pods --show-labels` |
| Extra Pods keep running after deleting a Deployment | Orphan Pods (relabeled) | `kubectl get pods --show-labels`, delete them by label |
| `kubectl get pods -l app=x` returns nothing | Wrong label key/value, or wrong namespace | `kubectl get pods -A --show-labels` |
| `error: the server doesn't have a resource type` | Wrong resource name | Check `kubectl api-resources` |

---

## Exercises

Explore, label, and break a Service: [exercises/](exercises/README.md)

---

## Further reading

- [Labels and Selectors](https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/)
- [Owners and Dependents](https://kubernetes.io/docs/concepts/overview/working-with-objects/owners-dependents/)
- [Objects in Kubernetes (spec and status)](https://kubernetes.io/docs/concepts/overview/working-with-objects/)
- [EndpointSlices](https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/)
