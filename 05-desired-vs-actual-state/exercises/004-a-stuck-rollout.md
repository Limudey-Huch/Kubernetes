# Exercise 004 — A Stuck Rollout

**Chapter:** 05 Desired vs Actual State | **Time:** ~15 min

## Goal

Make a rollout that can never finish, and see how conditions, `rollout status` and events report it.

**Needs:** the `demo` Deployment and `~/labs/05/demo.yaml` from exercise 003.

## Tasks

**1.** Shorten the progress deadline to 30 seconds (the default is 600), so you don't wait 10 minutes:

```bash
cd ~/labs/05
sed -i 's/^spec:/spec:\n  progressDeadlineSeconds: 30/' demo.yaml
grep -A1 "^spec:" demo.yaml
kubectl apply -f demo.yaml
```

**2.** Break the image and apply:

```bash
sed -i 's/nginx:1.28/nginx:does-not-exist/' demo.yaml
kubectl apply -f demo.yaml
kubectl get deployment demo
kubectl get pods -l app=demo
```

**3.** Wait 40 seconds, then read the conditions:

```bash
sleep 40
kubectl get deployment demo -o jsonpath='{range .status.conditions[*]}{.type}={.status} ({.reason}): {.message}{"\n"}{end}'
```

**4.** Ask the way a CI pipeline would:

```bash
kubectl rollout status deployment demo --timeout=10s
echo "exit code: $?"
```

**5.** Find the cause in the events:

```bash
kubectl get events --field-selector type=Warning --sort-by=.lastTimestamp | tail -5
```

**6.** Fix the file and apply:

```bash
sed -i 's/nginx:does-not-exist/nginx:1.28/' demo.yaml
kubectl apply -f demo.yaml
kubectl rollout status deployment demo
kubectl get deployment demo -o jsonpath='{range .status.conditions[*]}{.type}={.status} ({.reason}){"\n"}{end}'
```

## Questions

1. During task 2, how many Pods were `Running`? Was the application down?
2. In task 3, what were `Available` and `Progressing`? Which reasons?
3. What did `rollout status` print, and with which exit code? Why does that matter for CI?
4. Which Warning event gave you the real cause?
5. After the fix, what was the reason of `Progressing`?

<details>
<summary>Solution</summary>

1. The 3 old Pods kept running, plus 1 new Pod in `ErrImagePull`/`ImagePullBackOff`. The app was **not** down — the Deployment does not remove old Pods until new ones are ready.
2. `Available=True (MinimumReplicasAvailable)` — the old Pods still serve. `Progressing=False (ProgressDeadlineExceeded)` — the new version made no progress for 30 seconds.
3. `error: deployment "demo" exceeded its progress deadline`, exit code `1`. A pipeline that runs `kubectl rollout status` after `apply` will fail the deployment step automatically.
4. `Failed  ... Failed to pull image "nginx:does-not-exist": ... not found` (followed by `ErrImagePull` and `ImagePullBackOff`).
5. `NewReplicaSetAvailable` — `Progressing` is `True` again.

</details>

## Cleanup

Keep `demo` for the next exercise.
