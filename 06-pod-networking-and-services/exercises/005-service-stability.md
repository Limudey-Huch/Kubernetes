# Exercise 005 — Service Stability

**Chapter:** 06 Pod Networking & Services | **Time:** ~10 min

## Goal

Delete backend Pods while a client keeps calling the Service, and see that the client never needs a new address.

**Needs:** the `web` Service from exercise 003.

## Tasks

**1.** Note the ClusterIP and the current Pod IPs:

```bash
C=$(kubectl get svc web -o jsonpath='{.spec.clusterIP}')
echo $C
kubectl get endpointslices -l kubernetes.io/service-name=web
```

**2.** Open **two terminals** on the VM.

Terminal 1 — a client that calls the Service every second:

```bash
C=$(kubectl get svc web -n networking -o jsonpath='{.spec.clusterIP}')
kubectl exec -n networking pod-a -- sh -c "while true; do wget -qO- -T 2 http://$C || echo FAILED; sleep 1; done"
```

Terminal 2 — delete all the `web` Pods at once:

```bash
kubectl delete pods -l app=web
kubectl get endpointslices -l kubernetes.io/service-name=web
```

Watch terminal 1 for about 20 seconds, then stop it with `Ctrl+C`.

**3.** Compare before and after:

```bash
kubectl get svc web -o jsonpath='{.spec.clusterIP}{"\n"}'
kubectl get endpointslices -l kubernetes.io/service-name=web
```

## Questions

1. Did the ClusterIP change? Did the Pod IPs in the EndpointSlice change?
2. Did terminal 1 show any `FAILED` lines? For how long?
3. Which new Pod names appeared in terminal 1?
4. What did the client have to change to keep working?
5. How could you avoid even a short failure when all Pods are replaced? (Hint: chapter 02 and the rolling updates chapter.)

<details>
<summary>Solution</summary>

1. The ClusterIP stayed the same. All Pod IPs changed.
2. Possibly a few — between the moment the old Pods were removed and the new ones became ready. With busybox starting in about a second, often none.
3. The names of the new `web` Pods.
4. Nothing. It kept calling the same ClusterIP.
5. Don't delete all Pods at once. Replace them gradually (a rolling update), and use readiness probes so a Pod gets traffic only when it can really answer — chapters 10 and 12.

</details>

## Cleanup

None — chapter 07 continues with this lab.
