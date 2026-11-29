# Exercise 002 — create vs apply

**Chapter:** 04 Declarative Management | **Time:** ~10 min

## Goal

See why `kubectl apply` can be run again and again, and `kubectl create` cannot.

**Needs:** `~/labs/04/web.yaml` from exercise 001.

## Tasks

**1.** Create with `create`, twice:

```bash
cd ~/labs/04
kubectl create -f web.yaml
kubectl create -f web.yaml
```

**2.** Delete it and do the same with `apply`, three times:

```bash
kubectl delete -f web.yaml
kubectl apply -f web.yaml
kubectl apply -f web.yaml
kubectl apply -f web.yaml
```

**3.** Find what `apply` remembers:

```bash
kubectl get deployment web -o jsonpath='{.metadata.annotations.kubectl\.kubernetes\.io/last-applied-configuration}{"\n"}'
```

**4.** Mix the two styles — create imperatively, then apply:

```bash
kubectl delete -f web.yaml
kubectl create deployment web --image=nginx:1.27 --replicas=2
kubectl apply -f web.yaml
```

## Questions

1. What error did the second `create` give?
2. What did `apply` print each of the three times?
3. What is stored in the `last-applied-configuration` annotation? Why does `apply` need it?
4. What warning did you get in task 4? Is it a problem?
5. A CI pipeline deploys your app on every Git push. Should it use `create` or `apply`? Why?

<details>
<summary>Solution</summary>

1. `Error from server (AlreadyExists): ... deployments.apps "web" already exists`.
2. `created`, then `unchanged`, then `unchanged`.
3. A copy of the file as it was last applied (as JSON). Next time, `apply` compares the new file with it to know what you added, changed or **removed**.
4. `resource deployments/web is missing the kubectl.kubernetes.io/last-applied-configuration annotation ...`. Harmless — kubectl adds the annotation automatically. It tells you the object was not created by `apply`.
5. `apply` — it works whether the object exists or not, and does nothing when nothing changed. `create` would fail on the second push.

</details>

## Cleanup

Keep the `web` Deployment and the files for the next exercise.
