# Exercise 003 — Create a Service

**Chapter:** 06 Pod Networking & Services | **Time:** ~15 min

## Goal

Put a Service in front of the `web` Pods and reach them through one stable IP.

**Needs:** the lab from exercise 000.

## Tasks

**1.** Add a Service to the lab:

```bash
cd ~/labs/06
cat > web-svc.yaml <<EOF
apiVersion: v1
kind: Service
metadata:
  name: web
  namespace: networking
spec:
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 8080
EOF
kubectl apply -f web-svc.yaml
```

**2.** Look at it:

```bash
kubectl get svc web
kubectl describe svc web
kubectl get endpointslices -l kubernetes.io/service-name=web
kubectl get pods -l app=web -o wide
```

**3.** Call the Service six times:

```bash
C=$(kubectl get svc web -o jsonpath='{.spec.clusterIP}')
echo $C
for i in 1 2 3 4 5 6; do kubectl exec pod-a -- wget -qO- http://$C; done
```

**4.** Try `ping` to the Service:

```bash
kubectl exec pod-a -- ping -c 2 -W 1 $C
```

**5.** Try the Service from the **node** (the VM shell):

```bash
curl -s http://$C
```

**6.** Try the wrong port:

```bash
kubectl exec pod-a -- wget -qO- -T 3 http://$C:8080
```

## Questions

1. What is the ClusterIP? From which range does it come?
2. Do the EndpointSlice addresses match the Pod IPs? Which port do they list — 80 or 8080?
3. In task 3, did the same Pod answer every time?
4. Why did `ping` fail while `wget` worked?
5. Did the Service answer from the node in task 5? Could a laptop outside the VM reach it?
6. Why did task 6 fail?

<details>
<summary>Solution</summary>

1. Something like `10.111.46.100`, from the Service network `10.96.0.0/12`.
2. Yes. The EndpointSlice lists the **target** port, 8080 — the port on the Pods.
3. No — the answers were spread across the 3 `web` Pods (random, so the split is not perfectly even).
4. A Service only forwards the ports it defines (TCP 80 here). Nothing owns the ClusterIP, so nobody answers ICMP.
5. Yes — kube-proxy's rules exist on the node too. But the ClusterIP is internal: a machine outside the cluster has no route to it (chapter 08 shows NodePort).
6. The Service listens on port **80** only. 8080 is the Pods' port, not the Service's.

</details>

## Cleanup

None — keep the Service.
