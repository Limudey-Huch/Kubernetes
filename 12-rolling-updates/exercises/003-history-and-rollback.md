# Exercise 003 — History and Rollback

**Chapter:** 12 Rolling Updates | **Time:** ~15 min

## Goal

Read the revision history, roll back one step, and roll back to a specific revision.

**Needs:** the `lifecycle` lab after exercise 002 (several revisions: v1 … v4).

## Tasks

**1.** The history:

```bash
kubectl rollout history deployment demo -n lifecycle
kubectl get rs -n lifecycle -o custom-columns=NAME:.metadata.name,REVISION:.metadata.annotations.deployment\\.kubernetes\\.io/revision,DESIRED:.spec.replicas
```

**2.** Look inside one revision — find the one with `VERSION=v2`:

```bash
kubectl rollout history deployment demo -n lifecycle --revision=3 | grep -E "^\s+(VERSION|START_DELAY):"
```

(If revision 3 is not v2 in your cluster, try the neighbours.)

**3.** Roll back one step:

```bash
kubectl rollout undo deployment demo -n lifecycle
kubectl rollout status deployment demo -n lifecycle
kubectl exec -n lifecycle client -- wget -qO- http://demo
kubectl rollout history deployment demo -n lifecycle
```

**4.** Roll back to the v2 revision you found in task 2:

```bash
kubectl rollout undo deployment demo -n lifecycle --to-revision=<v2-revision>
kubectl rollout status deployment demo -n lifecycle
kubectl exec -n lifecycle client -- wget -qO- http://demo
kubectl rollout history deployment demo -n lifecycle
```

**5.** What does the lab file say now?

```bash
grep -A1 "name: VERSION" ~/labs/10/demo.yaml
kubectl diff -f ~/labs/10/demo.yaml | grep -E "^[-+] " | head
```

## Questions

1. Which `CHANGE-CAUSE` values did you see? Why are some `<none>`?
2. How does a revision number relate to a ReplicaSet?
3. After task 3, which version answered? Did the old ReplicaSet come back, or was a new one created?
4. After the undo, did the revision you went back to keep its number, or get a new one?
5. Which warning did `rollout undo` print? What does `kubectl diff` in task 5 tell you about it?
6. In a team that deploys from Git, what are the two steps after a bad release?

<details>
<summary>Solution</summary>

1. The ones set with `kubectl annotate ... kubernetes.io/change-cause` (`v1, start delay 5s`, `v2`, `v3`, `v4`). Revision 1 was created before any annotation, so it shows `<none>`. Watch out: the annotation stays on the Deployment, so if you forget to update it, the **next** revisions inherit the old text — the history then lies.
2. Each revision **is** a ReplicaSet; its number is in the ReplicaSet's annotation `deployment.kubernetes.io/revision`.
3. v3 (the previous revision). The old ReplicaSet of v3 was scaled up again — no new ReplicaSet.
4. It got a **new** number (the highest); its old number disappears from the history.
5. `resource deployments/demo was previously managed with 'kubectl apply'. Rolling back will not update the kubectl.kubernetes.io/last-applied-configuration annotation...`. `kubectl diff` shows the file still differs from the cluster (`VERSION v1`, `START_DELAY 20`, 1 replica) — the next `apply` would undo the rollback.
6. (1) Stop the damage: `kubectl rollout undo` (or let Argo CD sync the previous commit). (2) Revert the change in Git, so the file matches what runs.

</details>

## Cleanup

None — keep the lab.
