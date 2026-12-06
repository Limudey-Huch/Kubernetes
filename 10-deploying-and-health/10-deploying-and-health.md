# 10 — Deploying Applications & Health Probes

When is an application really "up"? How the kubelet checks the health of containers with **probes**, and what Kubernetes does with the answers.

**Before you start:** [chapter 05](../05-desired-vs-actual-state/05-desired-vs-actual-state.md) (conditions) and [chapter 06](../06-pod-networking-and-services/06-pod-networking-and-services.md) (Services and EndpointSlices).

This chapter explains. The hands-on part is in the [exercises](exercises/README.md).

---

## Goals

By the end of this chapter you can:

- Explain why a `Running` Pod is not necessarily ready to serve.
- Describe the three probes — **startup**, **readiness**, **liveness** — and what Kubernetes does when each one fails.
- Read probe settings and probe failures in `kubectl describe`.
- Avoid the common probe mistakes.

---

## 1. Running is not Ready

`Running` only means the container's main process has started. A real application often needs more time:

```text
container starts ──► loads config ──► connects to DB ──► warms cache ──► can serve requests
   "Running"                                                                "Ready"
     │◄───────────────────────── 5 seconds … 2 minutes ─────────────────────────►│
```

If the Service sends traffic as soon as the process starts, users get errors. Kubernetes needs a way to **ask the application** whether it is ready — and later, whether it is still healthy.

A **rollout** — the process of making a Deployment available — is complete only when the new Pods are **Ready**, not when they are Running. `kubectl rollout status` waits for exactly that.

---

## 2. Probes

A **probe** is a check that the **kubelet** runs against a container, again and again. Each probe has one question and one consequence:

| Probe | Question | While it fails | Runs |
|---|---|---|---|
| **startup** | Has the app finished starting? | The other two probes wait. If it fails for too long, the container is restarted | Only until it first succeeds |
| **readiness** | Can it take traffic **right now**? | Pod is `Ready=false` → **removed from Service endpoints**. Not restarted | The whole life of the container |
| **liveness** | Is it still alive (not stuck)? | Container is **restarted** (same Pod, `RESTARTS` +1) | The whole life of the container |

```text
start ─► [startup probe ...... ✓] ─► readiness + liveness, every few seconds, forever
                                      │                    │
                                 fail: no traffic      fail: restart container
```

Readiness and liveness are independent: an app can be alive but temporarily not ready (overloaded, reloading data) — then it should get no traffic, but it should **not** be killed.

---

## 3. How to probe

| Type | Check | Example |
|---|---|---|
| `httpGet` | HTTP request; 200–399 = success | `path: /healthz`, `port: 8080` |
| `tcpSocket` | A TCP connection can be opened | `port: 5432` |
| `exec` | A command in the container exits with 0 | `command: ["cat", "/tmp/ready"]` |

| Setting | Default | Meaning |
|---|---|---|
| `periodSeconds` | 10 | How often to probe |
| `timeoutSeconds` | 1 | How long to wait for an answer |
| `failureThreshold` | 3 | How many failures in a row count as "failed" |
| `successThreshold` | 1 | How many successes to count as "OK" again |
| `initialDelaySeconds` | 0 | Wait before the first probe (prefer a startup probe instead) |

A startup probe allows a slow start without weakening liveness: the maximum start time is `failureThreshold × periodSeconds` (for example 30 × 2 s = 60 s).

```yaml
containers:
  - name: demo
    startupProbe:
      httpGet: { path: /healthz, port: 8080 }
      periodSeconds: 2
      failureThreshold: 30        # up to 60 s to start
    readinessProbe:
      httpGet: { path: /ready, port: 8080 }
      periodSeconds: 2
    livenessProbe:
      httpGet: { path: /healthz, port: 8080 }
      periodSeconds: 3
      failureThreshold: 2         # restart after ~6 s of failures
```

---

## 4. Restart vs replace

| Event | What Kubernetes does | Pod name / IP | Data in the container's filesystem |
|---|---|---|---|
| Liveness fails | The **kubelet restarts the container** inside the same Pod | Same | **Lost** — a fresh container starts |
| Pod deleted / node lost | The **ReplicaSet creates a new Pod** (chapter 02) | New | Lost |
| Readiness fails | Nothing restarts; the Pod leaves the Service | Same | Kept |

When a container keeps failing, the kubelet waits longer and longer between restarts — the Pod shows **`CrashLoopBackOff`**.

---

## 5. Common mistakes

| Mistake | What happens |
|---|---|
| No readiness probe | Traffic goes to Pods that are still starting → errors during every deployment |
| Liveness checks a dependency (DB, another service) | DB has a hiccup → **all** Pods restart at once, making it worse |
| Liveness too aggressive, no startup probe | Slow-starting app is killed before it ever starts → endless restarts |
| Wrong path or port in the probe | Healthy app is marked unhealthy → restarts / never Ready |
| Same endpoint for readiness and liveness, doing heavy work | Probes themselves overload the app |

> **Rule of thumb:** liveness asks "is **this process** stuck?", readiness asks "should I get traffic **now**?". Keep both cheap.

---

## Summary

- `Running` = process started; **`Ready`** = passed the readiness probe and may receive traffic. A rollout completes when Pods are Ready.
- The kubelet runs three probes: **startup** (wait for a slow start), **readiness** (traffic on/off), **liveness** (restart if stuck).
- Readiness failure removes the Pod from the Service; liveness failure restarts the container.
- Probes can be `httpGet`, `tcpSocket` or `exec`, with period, timeout and thresholds.
- A restarted container loses whatever it kept in memory or in its own filesystem.

### Check yourself

1. A Pod is `Running` but `0/1` READY. Does the Service send it traffic?
2. Which probe failure restarts the container? Which one only stops traffic?
3. Why use a startup probe instead of a long `initialDelaySeconds` on the liveness probe?
4. After a liveness restart, does the Pod get a new name or IP?
5. Why should a liveness probe not check the database?

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Pod `Running` but `0/1`, Service refuses connections | Readiness (or startup) probe failing | `kubectl describe pod` → `Unhealthy` events with the reason |
| `RESTARTS` keeps growing, `CrashLoopBackOff` | Liveness failing, or the app crashing | `describe` events; `kubectl logs <pod> --previous` |
| Rollout never finishes | New Pods never become Ready | Check the new Pods' probe events (chapter 05: `ProgressDeadlineExceeded`) |
| `Startup probe failed ... statuscode: 404` | Wrong path, or app not started yet | Check `path`/`port`; allow more time with `failureThreshold` |
| Container takes 30 s to stop | The app ignores `SIGTERM`; Kubernetes waits `terminationGracePeriodSeconds` then kills it | Handle `SIGTERM` in the app |

---

## Exercises

Watch the kubelet judge your app: [exercises/](exercises/README.md)

---

## Further reading

- [Liveness, readiness and startup probes](https://kubernetes.io/docs/concepts/configuration/liveness-readiness-startup-probes/)
- [Configure probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)
- [Pod lifecycle — container restarts](https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/#restart-policy)
