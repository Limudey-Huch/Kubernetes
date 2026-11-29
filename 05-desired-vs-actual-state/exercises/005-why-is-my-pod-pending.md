# Exercise 005 — Why Is My Pod Pending?

**Chapter:** 05 Desired vs Actual State | **Time:** ~15 min

## Goal

Debug a Pod that never starts, using the order: `get` → conditions → events. Then fix it.

## Tasks

**1.** Create a Deployment whose Pod asks for far more CPU than the node has:

```bash
cd ~/labs/05
cat > greedy.yaml <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: greedy
spec:
  replicas: 1
  selector:
    matchLabels:
      app: greedy
  template:
    metadata:
      labels:
        app: greedy
    spec:
      containers:
        - name: nginx
          image: nginx:1.27
          resources:
            requests:
              cpu: "100"
EOF
kubectl apply -f greedy.yaml
```

**2.** Step 1 — `get`:

```bash
kubectl get deployment greedy
kubectl get pods -l app=greedy
```

**3.** Step 2 — conditions of the Pod:

```bash
kubectl get pods -l app=greedy -o jsonpath='{range .items[0].status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

**4.** Step 3 — events, three ways:

```bash
kubectl describe pod -l app=greedy | tail -5
kubectl get events --field-selector type=Warning
kubectl get events --field-selector involvedObject.kind=Pod --sort-by=.lastTimestamp | grep greedy
```

**5.** How much CPU does the node have?

```bash
kubectl get node -o jsonpath='{.items[0].status.allocatable.cpu}{"\n"}'
```

**6.** Fix it: ask for a realistic amount and apply:

```bash
sed -i 's/cpu: "100"/cpu: "100m"/' greedy.yaml
kubectl apply -f greedy.yaml
kubectl rollout status deployment greedy
kubectl get pods -l app=greedy
```

## Questions

1. What `STATUS` did the Pod have? How many conditions did it have, and which one was `False`?
2. What was the reason and the full event message?
3. How many CPUs can the node give to Pods? What does `100` mean vs `100m`?
4. After the fix, what happened to the Pending Pod?
5. Which part of the cluster decided the Pod cannot run — the kubelet or the scheduler? How do you know?

<details>
<summary>Solution</summary>

1. `Pending`. Only one condition: `PodScheduled=False` with reason `Unschedulable` — the Pod never reached a node, so the kubelet never reported the other conditions.
2. `FailedScheduling`: `0/1 nodes are available: 1 Insufficient cpu. ...`
3. The number of vCPUs of your VM (for example `4`). `100` = 100 whole CPUs; `100m` = 100 millicores = 0.1 CPU (resources are covered in a later chapter).
4. The change was in the Pod template, so the Deployment created a new ReplicaSet; the new Pod was scheduled, and the old Pending Pod was deleted.
5. The scheduler — the condition is `PodScheduled`, and the event `FailedScheduling` comes from `default-scheduler` (see the `From` column in `describe`).

</details>

## Cleanup

```bash
kubectl delete -f greedy.yaml
kubectl delete -f demo.yaml
rm -rf ~/labs/05
```
