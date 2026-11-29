# Exercise 004 — Live Edits and Drift

**Chapter:** 04 Declarative Management | **Time:** ~15 min

## Goal

Make "emergency" live changes, see the drift between the file and the cluster, and watch `apply` undo them.

**Needs:** the `web` Deployment (3 replicas, `nginx:1.28`) and `~/labs/04/web.yaml` from exercise 003.

## Tasks

**1.** An emergency: traffic is high, scale up live:

```bash
cd ~/labs/04
kubectl scale deployment web --replicas=6
kubectl get deployment web
grep replicas web.yaml
```

**2.** Another live change — add a label:

```bash
kubectl label deployment web owner=oncall
```

**3.** Compare the file with the cluster:

```bash
kubectl diff -f web.yaml | grep -E '^[-+] '
```

**4.** A teammate deploys from the file:

```bash
kubectl apply -f web.yaml
kubectl get deployment web --show-labels
```

**5.** Optional — the interactive way. Open the live object in an editor, change `replicas` to `4`, save and exit:

```bash
KUBE_EDITOR=nano kubectl edit deployment web
kubectl get deployment web
```

**6.** Do it right: put the change in the file, then apply:

```bash
sed -i 's/replicas: 3/replicas: 4/' web.yaml
kubectl diff -f web.yaml
kubectl apply -f web.yaml
```

## Questions

1. After task 1, what did the cluster say and what did the file say?
2. Which of the two live changes did `kubectl diff` show in task 3? Which not?
3. After task 4, how many replicas were there? Was the `owner=oncall` label still there?
4. Why did `apply` remove the replicas change but keep the label?
5. In task 6, did `kubectl diff` show anything? Why?
6. What is the rule for live changes in a team that keeps manifests in Git?

<details>
<summary>Solution</summary>

1. Cluster: 6. File: 3. This difference is **drift**.
2. `replicas` (`- 6` / `+ 3`). The label was not shown as a change, because the file says nothing about it.
3. 3 replicas. The label was still there.
4. `apply` changes the fields that the file manages. `replicas` is in the file, so the file's value wins. The `owner` label was never in the file, so `apply` leaves it alone.
5. Only if the live value differs from 4. If you did task 5 (live `replicas: 4`), the diff is empty — the file now matches. Otherwise it shows `3` → `4`.
6. Live changes are for emergencies only. Afterwards, make the same change in the file and commit it — otherwise the next `apply` (or Argo CD) silently undoes it.

</details>

## Cleanup

Keep the files for the next exercise.

```bash
kubectl delete -f web.yaml
```
