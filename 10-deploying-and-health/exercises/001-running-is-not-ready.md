# Exercise 001 — Running Is Not Ready

**Chapter:** 10 Deploying & Health | **Time:** ~15 min

## Goal

Deploy an app that starts in 1 second but becomes ready only after 20, and see what the cluster does in between.

**Needs:** `~/labs/10/demo.yaml` from exercise 000.

## Tasks

Open **two terminals** on the VM.

**1.** Terminal 1 — watch before you deploy:

```bash
kubectl get pods -n lifecycle -w
```

**2.** Terminal 2 — deploy and **immediately** look around (you have 20 seconds). Copy the whole block at once:

```bash
cd ~/labs/10
kubectl apply -f demo.yaml
sleep 5
kubectl get deployment demo -n lifecycle
kubectl get endpointslices -n lifecycle -o json | jq '.items[].endpoints[].conditions'
kubectl describe pod -n lifecycle -l app=demo | grep -E "Startup|Readiness|Liveness|Unhealthy"
kubectl wait --for=condition=Ready pod/client -n lifecycle --timeout=60s
kubectl exec -n lifecycle client -- wget -qO- -T 2 http://demo
```

If you already applied `demo.yaml` before, the Pod is Ready long ago and you will see nothing interesting. Start fresh with `kubectl delete deployment demo -n lifecycle` and run the block again.

**3.** Terminal 2 — wait until the Pod is Ready, and look at its conditions:

```bash
kubectl rollout status deployment demo -n lifecycle
kubectl get pod -n lifecycle -l app=demo -o jsonpath='{range .items[0].status.conditions[*]}{.type}={.status}{"\n"}{end}'
```

Stop terminal 1 with `Ctrl+C`.

## Questions

1. In terminal 1, what did `READY` and `STATUS` show during the first 20 seconds?
2. What did the client get in task 2? Why — the app's web server was already running?
3. What were the endpoint conditions `ready` and `serving` in task 2? Which Pod condition in task 3 changes them?
4. Which probe failed in the events, and with which status code? Why were the readiness and liveness probes not failing?
5. When exactly did `kubectl rollout status` return?

<details>
<summary>Solution</summary>

1. `0/1` and `Running` — the process was up, but the Pod was not Ready. After ~20 s: `1/1`.
2. `Connection refused`. The web server was running, but the Pod was not Ready, so it was **not in the Service endpoints** — there was no Pod to forward to.
3. `ready: false, serving: false` — the Pod is listed but gets no traffic. The Pod condition `Ready=True` (task 3) flips them to `true`, and from then on `wget http://demo` works.
4. `Startup probe failed: HTTP probe failed with statuscode: 404` (`/healthz` did not exist yet). Readiness and liveness do not start until the startup probe succeeds.
5. When the Pod became **Ready** — not when it started running.

</details>

## Cleanup

None — keep the lab.
