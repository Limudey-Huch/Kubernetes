# Exercise 003 — Liveness Restarts a Container

**Chapter:** 10 Deploying & Health | **Time:** ~10 min

## Goal

Make the liveness probe fail, see the kubelet restart the container, and find where that is recorded.

**Needs:** the `lifecycle` lab with 1 replica, Ready.

## Tasks

**1.** Find the `demo` Pod and note its `RESTARTS`:

```bash
kubectl get pods -n lifecycle -l app=demo
POD=$(kubectl get pods -n lifecycle -l app=demo -o jsonpath='{.items[0].metadata.name}')
echo $POD
```

**2.** Break liveness — delete the file the probe checks (`/healthz`) — and watch:

```bash
kubectl exec -n lifecycle $POD -- rm /www/healthz
kubectl get pods -n lifecycle -l app=demo -w
```

Watch `READY` and `RESTARTS`. Stop with `Ctrl+C` when the Pod is `1/1` again (about 30 seconds).

**3.** Where is the restart recorded? In the Pod's events:

```bash
kubectl describe pod -n lifecycle $POD | grep -A10 "^Events:"
```

## Questions

1. What changed in the `kubectl get pods` output? Did the Pod name change?
2. Which event says why the container was restarted, and which component (`From`) did it?
3. Why was the Pod `0/1` for about 20 seconds after the restart?

<details>
<summary>Solution</summary>

1. `RESTARTS` went from `0` to `1` (with `(Xs ago)`), and `READY` was `0/1` for a while. The Pod name stayed the same: the **container** was restarted inside the **same Pod**.
2. `Unhealthy … Liveness probe failed: HTTP probe failed with statuscode: 404`, then `Killing … Container demo failed liveness probe, will be restarted`, then `Started`. From: **kubelet**. It runs the probes and restarts the container on its own node.
3. The new container starts from zero. It sleeps 20 s (`START_DELAY`) before it creates `/healthz` and `/ready`, so the startup probe and then readiness must pass again. Meanwhile the Pod is out of the Service.

</details>

## Cleanup

None — the restart already brought `/healthz` back. Keep the lab.
