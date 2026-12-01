# Exercise 004 — Break DNS

**Chapter:** 07 Kubernetes DNS | **Time:** ~10 min

## Goal

Take CoreDNS away and see exactly what stops working — and what doesn't.

**Needs:** the `networking` lab with the `web` Service.

## Tasks

**1.** Baseline — by name and by IP:

```bash
C=$(kubectl get svc web -n networking -o jsonpath='{.spec.clusterIP}')
kubectl exec -n networking pod-a -- wget -qO- -T 3 http://web
kubectl exec -n networking pod-a -- wget -qO- -T 3 http://$C
```

**2.** Stop CoreDNS:

```bash
kubectl scale deployment coredns -n kube-system --replicas=0
kubectl wait --for=delete pod -n kube-system -l k8s-app=kube-dns --timeout=60s
kubectl get endpointslices -n kube-system -l kubernetes.io/service-name=kube-dns
```

**3.** Try again:

```bash
kubectl exec -n networking pod-a -- wget -qO- -T 3 http://web
kubectl exec -n networking pod-a -- wget -qO- -T 3 http://$C
```

**4.** Bring it back:

```bash
kubectl scale deployment coredns -n kube-system --replicas=2
kubectl rollout status deployment coredns -n kube-system
sleep 5
kubectl exec -n networking pod-a -- wget -qO- -T 3 http://web
```

(The `sleep 5` gives the EndpointSlice and kube-proxy a moment to add the new CoreDNS Pods. Without it, the first request can still fail.)

## Questions

1. In task 2, what did the `kube-dns` EndpointSlice show?
2. In task 3, which request failed and which worked? With which error?
3. Was the `web` application broken during the test?
4. A user reports "the whole cluster is down — no service can reach any other". What is the first thing you check?
5. Why does a real cluster run at least 2 CoreDNS Pods?

<details>
<summary>Solution</summary>

1. No endpoints (`<unset>`).
2. By name failed: `wget: bad address 'web'`. By ClusterIP worked — kube-proxy and the `web` Pods were fine.
3. No. Only name resolution was broken.
4. DNS: are the CoreDNS Pods running, and does `kube-dns` have endpoints?
5. DNS is used by almost every request in the cluster. With 2+ Pods, losing one (crash, node failure, update) does not stop name resolution.

</details>

## Cleanup

Make sure CoreDNS is back (`2/2`), then remove the chapter labs and reset your default namespace:

```bash
kubectl get deployment coredns -n kube-system
kubectl delete namespace shop networking
kubectl config set-context --current --namespace=default
rm -rf ~/labs/06
```
