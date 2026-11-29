# Exercise 002 — Labels and Queries

**Chapter:** 03 Resources, Labels & Selectors | **Time:** ~15 min

## Goal

Add your own labels to Pods and find them with selectors.

## Tasks

**1.** Create three standalone Pods with different labels:

```bash
kubectl run web-dev  --image=nginx:1.27 --labels="app=web,env=dev"
kubectl run web-prod --image=nginx:1.27 --labels="app=web,env=prod"
kubectl run db-prod  --image=nginx:1.27 --labels="app=db,env=prod"
```

**2.** Show all labels, then show selected labels as columns:

```bash
kubectl get pods --show-labels
kubectl get pods -L app,env
```

**3.** Query with selectors. Before running each line, predict which Pods it returns:

```bash
kubectl get pods -l app=web
kubectl get pods -l env=prod
kubectl get pods -l app=web,env=prod
kubectl get pods -l env!=prod
kubectl get pods -l 'app in (web,db)'
kubectl get pods -l 'env notin (dev)'
kubectl get pods -l team
```

**4.** Add, change and remove labels:

```bash
kubectl label pod web-dev team=frontend
kubectl label pod web-dev env=staging --overwrite
kubectl label pod web-dev team-
kubectl get pods -L app,env,team
```

**5.** Act on many objects at once with a selector:

```bash
kubectl delete pods -l env=prod
kubectl get pods --show-labels
```

## Questions

1. What did `-l app=web,env=prod` return? Is the comma an AND or an OR?
2. What did `-l team` return before task 4? What does a selector with only a key mean?
3. Why did `kubectl label pod web-dev env=staging` need `--overwrite`?
4. What does the `-` at the end of `team-` do?
5. In task 5, how many Pods were deleted? Why is deleting by label useful — and why is it dangerous?

<details>
<summary>Solution</summary>

1. Only `web-prod`. The comma means **AND** — every condition must match.
2. Nothing. A key alone means "has this label, with any value". No Pod had `team` yet.
3. The label `env` already existed. Without `--overwrite`, kubectl refuses to change an existing label, to protect you from mistakes.
4. It removes the label `team` from the Pod.
5. Two (`web-prod` and `db-prod`). One command can act on any number of objects — useful for cleanup, dangerous if the selector matches more than you expect. Run `kubectl get ... -l ...` first to see what will be affected.

</details>

## Cleanup

```bash
kubectl delete pod web-dev
```
