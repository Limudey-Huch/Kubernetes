# Exercise 002 — Create a NodePort

**Chapter:** 08 NodePort | **Time:** ~10 min

## Goal

Change the `web` Service to a NodePort and open the app from your laptop's browser.

**Needs:** `~/labs/08/web.yaml` from exercise 001.

## Tasks

**1. (VM)** Write a new version of the `web` Service with `type: NodePort` and a fixed `nodePort`, and apply it:

```bash
cd ~/labs/08
cat > svc-nodeport.yaml <<EOF
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  type: NodePort
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 8080
      nodePort: 30080
EOF
kubectl apply -f svc-nodeport.yaml
kubectl get svc web
kubectl describe svc web | grep -E "Type|IP:|Port|Endpoints"
```

**2. (VM)** Wait 3 seconds (kube-proxy writes the new rules), then call it three ways:

```bash
curl -s http://$(kubectl get svc web -o jsonpath='{.spec.clusterIP}'):80
curl -s http://localhost:30080
curl -s http://<VM-IP>:30080
```

**3. (Host)** From your laptop, a few times:

```bash
curl http://<VM-IP>:30080
curl http://<VM-IP>:30080
curl http://<VM-IP>:30080
```

Then open `http://<VM-IP>:30080` in the browser and refresh a few times.

**4. (VM)** Scale and test again from the host:

```bash
kubectl scale deployment web --replicas=4
```

## Questions

1. What does `kubectl get svc web` show in `TYPE` and `PORT(S)`? Did the ClusterIP change when the type changed?
2. Did the ClusterIP still work inside the cluster after the change?
3. Did the requests from the host reach different Pods?
4. After scaling to 4, did you need to change anything on the host?
5. Two files now describe the same Service (`web.yaml` and `svc-nodeport.yaml`). Why is that a problem? How would you fix it?

<details>
<summary>Solution</summary>

1. `NodePort`, `80:30080/TCP`. The ClusterIP stayed the same — the Service was updated, not recreated.
2. Yes. A NodePort Service is a ClusterIP Service plus the node port.
3. Yes — the same random load balancing as for the ClusterIP (each new connection). A browser may reuse one connection and show the same Pod several times.
4. No. The Service found the new Pods by selector.
5. If someone runs `kubectl apply -f web.yaml` again, the Service goes back to `ClusterIP` (drift, chapter 04). Keep one source of truth: put `type: NodePort` and `nodePort: 30080` into `web.yaml` and delete `svc-nodeport.yaml`.

</details>

## Cleanup

```bash
kubectl scale deployment web --replicas=2
```

Keep `web` (NodePort 30080) for the next exercises.
