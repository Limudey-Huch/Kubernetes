# Exercise 004 — Relabel a Pod

**Chapter:** 03 Resources, Labels & Selectors | **Time:** ~15 min

## Goal

Change a Pod's label and watch the ReplicaSet and the Service stop "seeing" it — then bring it back.

**Needs:** the `hello` Deployment (2 replicas) and Service from exercise 001.

## Tasks

Keep a second terminal open:

```bash
watch -n1 kubectl get pods --show-labels
```

**1.** Pick one Pod and save its name:

```bash
POD=$(kubectl get pods -l app=hello -o jsonpath='{.items[0].metadata.name}')
echo $POD
kubectl get pod $POD -o jsonpath='{.metadata.ownerReferences[0].name}{"\n"}'
```

**2.** Change its `app` label:

```bash
kubectl label pod $POD app=debug --overwrite
```

**3.** Check the Pod's owner, the Service endpoints and the Pod count:

```bash
kubectl get pod $POD -o jsonpath='{.metadata.ownerReferences}{"\n"}'
kubectl get endpointslices -l kubernetes.io/service-name=hello
kubectl get pods -l app=hello
```

**4.** Put the label back:

```bash
kubectl label pod $POD app=hello --overwrite
sleep 5
kubectl get pods -l app=hello
kubectl get events --sort-by=.lastTimestamp | grep -E "SuccessfulCreate|SuccessfulDelete" | tail -3
```

**5.** Relabel again, then delete the Deployment:

```bash
kubectl label pod $POD app=debug --overwrite
kubectl delete deployment hello
sleep 5
kubectl get pods --show-labels
```

## Questions

1. After task 2, how many Pods had `app=hello`? Where did the extra Pod come from?
2. Who owns `$POD` after task 2? What is a Pod without an owner called?
3. Is `$POD` still in the Service's EndpointSlice? Does it still get traffic?
4. After task 4, three Pods matched but the Deployment wants 2. What did the ReplicaSet do?
5. After task 5, which Pod survived the deletion of the Deployment? Why?
6. Why is relabeling a useful trick when one Pod misbehaves in production?

<details>
<summary>Solution</summary>

1. Two. The ReplicaSet counts **matching** Pods; it saw 1 instead of 2 and created a new one.
2. Nobody — `ownerReferences` is empty. The ReplicaSet released it. It is an **orphan**: still running, but no controller manages it.
3. No. The Service selects `app=hello`, so the Pod was removed from the EndpointSlice and gets no traffic.
4. It **adopted** the Pod back (set itself as owner again) and deleted one Pod to get back to 2 (`SuccessfulDelete`).
5. `$POD`. It had no owner, so the garbage collector did not delete it with the Deployment.
6. The bad Pod leaves the Service (no more user traffic) and the ReplicaSet replaces it with a healthy one — but the bad Pod keeps running, so you can inspect it (logs, exec) without pressure.

</details>

## Cleanup

```bash
kubectl delete pod -l app=debug
```

Keep the `hello` Service for the next exercise.
