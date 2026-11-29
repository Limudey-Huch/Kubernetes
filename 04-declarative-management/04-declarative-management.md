# 04 — Declarative Management

Why we manage Kubernetes with YAML files instead of commands, and how `kubectl apply` turns a file into desired state.

**Before you start:** [chapter 03](../03-labels-and-selectors/03-labels-and-selectors.md) — the shape of an object (`apiVersion`, `kind`, `metadata`, `spec`, `status`).

This chapter explains. The hands-on part is in the [exercises](exercises/README.md).

---

## Goals

By the end of this chapter you can:

- Explain the difference between **imperative** and **declarative** management.
- Describe what a **manifest** is and how to generate one.
- Explain what `kubectl apply` does, and why it can be run again and again.
- Use `kubectl diff` to preview a change, and explain why live edits are risky.

---

## 1. Imperative vs declarative

There are two ways to tell Kubernetes what you want:

| | Imperative | Declarative |
|---|---|---|
| You say | **How**: "create this", "scale to 5", "change the image" | **What**: "this is how the app should look" |
| Commands | `kubectl create`, `scale`, `set image`, `edit` | `kubectl apply -f <file>` |
| Run it twice | Error (`AlreadyExists`), or a second change | Nothing happens (`unchanged`) |
| Record of the state | Your shell history | A file you can read, review and keep in Git |
| Good for | Quick tests, learning, emergencies | Everything that should last |

Kubernetes itself is always declarative inside — controllers only see the desired state in the API (chapter 02). The question is only **how you write** that desired state: one command at a time, or a whole file.

> In real projects the files are the **source of truth**. Later in the course, Argo CD applies files from Git for you — that is declarative management taken one step further (GitOps).

---

## 2. Manifests

A **manifest** is a YAML (or JSON) file that describes one or more API objects:

```yaml
apiVersion: apps/v1          # API group/version  ─┐
kind: Deployment             # object type         ├─ "what is this?"
metadata:                    # name, labels       ─┘
  name: web
spec:                        # desired state — the part you edit
  replicas: 2
  ...
```

- You write `apiVersion`, `kind`, `metadata` and `spec`. You never write `status`.
- Several objects can live in one file, separated by a line with `---`.
- A folder of manifests can be applied (and deleted) with one command.
- YAML and JSON are two spellings of the same object — humans usually write YAML, tools usually use JSON.

### Don't write manifests from zero — generate them

Any imperative `create` command can **print** the manifest instead of creating the object:

| Flag | Meaning |
|---|---|
| `--dry-run=client` | Don't send anything to the cluster |
| `-o yaml` | Print the object as YAML |

`kubectl create deployment web --image=nginx:1.27 --dry-run=client -o yaml > web.yaml` gives a correct starting file. Remove the empty fields (`status: {}`, `resources: {}`, `strategy: {}`) and edit the rest. `kubectl explain` (chapter 03) tells you what every field means.

---

## 3. What `kubectl apply` does

```text
web.yaml ──► kubectl apply ──► API server ──► etcd (desired state)
                                                   │
                                                   ▼
                                          controllers reconcile
```

`apply` compares three things and sends only the difference:

| | Where |
|---|---|
| What you want now | The file |
| What you applied last time | An annotation on the object (`kubectl.kubernetes.io/last-applied-configuration`) |
| What is live in the cluster | The API server |

That gives the three possible answers:

| `apply` prints | Meaning |
|---|---|
| `created` | The object did not exist — it was created |
| `configured` | The object existed and the file changed something |
| `unchanged` | The file already matches — nothing was sent |

Because of this, applying the same file 10 times is safe. This property is called **idempotent**, and it is what makes automation (CI/CD, GitOps) possible.

`kubectl create -f` has no such comparison — the second run fails with `AlreadyExists`.

---

## 4. Preview, change, delete

| Step | Command | What it does |
|---|---|---|
| Preview | `kubectl diff -f web.yaml` | Shows what **would** change in the live object. Changes nothing |
| Change | edit the file, then `kubectl apply -f web.yaml` | Updates only what differs |
| Delete | `kubectl delete -f web.yaml` | Deletes every object described in the file |

The workflow is always the same: **edit the file → diff → apply**. The file and the cluster stay in sync.

---

## 5. Live edits and drift

Imperative commands still work on objects you created from a file — `kubectl scale`, `kubectl set image`, `kubectl edit` (opens the live object in an editor). But they change only the **cluster**, not the file:

```text
web.yaml says:  replicas: 3
kubectl scale web --replicas=6      ──► cluster: 6     file: still 3   ◄── DRIFT
kubectl apply -f web.yaml           ──► cluster: 3     (the live change is gone)
```

The difference between the file and the cluster is called **drift**. The next `apply` — yours, a teammate's, or a CI pipeline's — silently undoes the live change.

> **Rule:** in an emergency a live change is fine. Afterwards, put the same change into the file, or it will be lost.

---

## Summary

- **Imperative** commands say how; **declarative** files say what. Kubernetes reconciles toward the declared state either way.
- A **manifest** is a YAML file describing objects; generate one with `--dry-run=client -o yaml`.
- `kubectl apply` is **idempotent**: `created`, `configured` or `unchanged` — safe to run again.
- Workflow: **edit file → `kubectl diff` → `kubectl apply`**. Delete with `kubectl delete -f`.
- Live edits create **drift**; the next `apply` overwrites them.

### Check yourself

1. You run `kubectl create -f web.yaml` twice. What happens the second time? And with `apply`?
2. What do `--dry-run=client` and `-o yaml` do together?
3. How does `kubectl apply` know what changed since last time?
4. A teammate ran `kubectl scale --replicas=10` on a Deployment that comes from a file with `replicas: 3`. You apply the file. How many replicas now?
5. Why does declarative management fit Git and automation better?

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `AlreadyExists` | Used `kubectl create -f` on an existing object | Use `kubectl apply -f` |
| Warning: `missing the kubectl.kubernetes.io/last-applied-configuration annotation` | Object was created imperatively, then applied | Harmless — kubectl adds the annotation. From now on use only `apply` |
| `error: error parsing ... yaml` | Indentation (tabs, wrong spaces) | YAML uses spaces only; check with `kubectl apply --dry-run=client -f` |
| A setting keeps coming back after you changed it live | Someone (or CI) re-applied the file — drift | Change the file, not the live object |
| `kubectl diff` prints nothing | No difference — the cluster matches the file | — |

---

## Exercises

From commands to files: [exercises/](exercises/README.md)

---

## Further reading

- [Object management techniques](https://kubernetes.io/docs/concepts/overview/working-with-objects/object-management/)
- [Declarative management with config files](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/declarative-config/)
- [kubectl diff](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_diff/)
