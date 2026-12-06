# Exercise 002 — Readiness Takes a Pod Out

**Chapter:** 10 Deploying & Health | **Time:** ~10 min

## Goal

Make one Pod "not ready" and see it leave the Service — without being restarted.

**Needs:** the `lifecycle` lab, rolled out (exercise 001).

## Tasks

**1.** Run two replicas and note the endpoints:

```bash
kubectl scale deployment demo -n lifecycle --replicas=2
kubectl rollout status deployment demo -n lifecycle
kubectl get pods -n lifecycle -l app=demo -o wide
kubectl get endpointslices -n lifecycle
```

**2.** Make the first Pod not ready — remove its `/ready` file:

```bash
POD=$(kubectl get pods -n lifecycle -l app=demo -o jsonpath='{.items[0].metadata.name}')
echo $POD
kubectl exec -n lifecycle $POD -- rm /www/ready
sleep 8
```

**3.** Look at the result:

```bash
kubectl get pods -n lifecycle -l app=demo
kubectl get endpointslices -n lifecycle
kubectl get endpointslices -n lifecycle -o json | jq -c '.items[].endpoints[] | {pod: .targetRef.name, ready: .conditions.ready}'
for i in 1 2 3 4 5 6; do kubectl exec -n lifecycle client -- wget -qO- http://demo; done
kubectl describe pod -n lifecycle $POD | grep -E "Readiness probe failed" | tail -1
```

**4.** Make it ready again:

```bash
kubectl exec -n lifecycle $POD -- touch /www/ready
sleep 4
kubectl get pods -n lifecycle -l app=demo
kubectl get endpointslices -n lifecycle -o json | jq -c '.items[].endpoints[] | {pod: .targetRef.name, ready: .conditions.ready}'
```

## Questions

1. After task 2, what did `READY` show for `$POD`? How many restarts?
2. The `ENDPOINTS` column still listed both IPs. What did the `ready` condition say for each Pod? Which Pod answered all six requests?
3. Was `$POD` killed or replaced?
4. When is "not ready, but don't restart" the right reaction in a real app?

<details>
<summary>Solution</summary>

1. `0/1`, `RESTARTS 0`.
2. `$POD` had `ready: false`, the other Pod `ready: true`. The EndpointSlice keeps listing a not-ready Pod (with its condition), but kube-proxy sends traffic only to **ready** endpoints — so the other Pod answered all six requests.
3. Neither. It kept running; it just received no traffic. As soon as `/ready` was back, it rejoined the endpoints.
4. When the app is alive but temporarily can't serve: overloaded, reloading a large cache, waiting for a dependency, or draining before shutdown.

</details>

## Cleanup

```bash
kubectl scale deployment demo -n lifecycle --replicas=1
kubectl rollout status deployment demo -n lifecycle
```
