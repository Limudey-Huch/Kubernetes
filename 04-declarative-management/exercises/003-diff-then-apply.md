# Exercise 003 — Diff, then Apply

**Chapter:** 04 Declarative Management | **Time:** ~10 min

## Goal

Change the desired state through the file, and preview every change before it happens.

**Needs:** the `web` Deployment and `~/labs/04/web.yaml` from exercise 002.

## Tasks

**1.** Nothing changed yet — preview:

```bash
cd ~/labs/04
kubectl diff -f web.yaml
echo "exit code: $?"
```

**2.** Change the number of replicas in the file:

```bash
sed -i 's/replicas: 2/replicas: 3/' web.yaml
kubectl diff -f web.yaml
echo "exit code: $?"
```

**3.** Apply it:

```bash
kubectl apply -f web.yaml
kubectl get deployment web
```

**4.** Change the image in the file, preview, apply:

```bash
sed -i 's/nginx:1.27/nginx:1.28/' web.yaml
kubectl diff -f web.yaml | grep -E '^[-+] '
kubectl apply -f web.yaml
kubectl rollout status deployment web
kubectl get rs -l app=web
```

## Questions

1. What did `kubectl diff` print in task 1? What was the exit code?
2. In task 2, which lines start with `-` and which with `+`? What was the exit code?
3. Besides `replicas`, which other field changed in the diff? Who changes it?
4. After task 4, how many ReplicaSets exist? Why did changing the image create a new one, but changing replicas did not?
5. Why is `diff` before `apply` a good habit?

<details>
<summary>Solution</summary>

1. Nothing; exit code `0` — the cluster matches the file.
2. `-` is the live value (`replicas: 2`), `+` is the value after apply (`replicas: 3`). Exit code `1` = "there are differences" (not an error).
3. `metadata.generation` — the API server increases it every time `spec` changes (more about it in chapter 05).
4. Two. The image is part of the **Pod template**, so the Deployment made a new ReplicaSet for the new version (chapter 02). `replicas` is not part of the template — the same ReplicaSet just scaled.
5. You see exactly what will change in the live cluster — including surprises, like someone else's live change that your apply would undo.

</details>

## Cleanup

Keep the `web` Deployment and the files for the next exercise.
