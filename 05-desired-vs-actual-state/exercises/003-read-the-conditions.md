# Exercise 003 — Read the Conditions

**Chapter:** 05 Desired vs Actual State | **Time:** ~10 min

## Goal

Read the conditions of a healthy Deployment and a healthy Pod, so you know what "good" looks like.

**Needs:** the `demo` Deployment from exercise 002.

## Tasks

**1.** Deployment conditions, three ways:

```bash
kubectl describe deployment demo | grep -A4 "^Conditions"
kubectl get deployment demo -o jsonpath='{range .status.conditions[*]}{.type}={.status} ({.reason}){"\n"}{end}'
kubectl get deployment demo -o json | jq '.status.conditions'
```

**2.** Pod conditions:

```bash
POD=$(kubectl get pods -l app=demo -o jsonpath='{.items[0].metadata.name}')
kubectl get pod $POD -o jsonpath='{range .status.conditions[*]}{.type}={.status}{"\n"}{end}'
kubectl describe pod $POD | grep -A7 "^Conditions"
```

**3.** Watch conditions change from the start. In one command, create a new Pod and print its conditions every second:

```bash
kubectl run fresh --image=nginx:1.27
for i in 1 2 3 4 5; do
  kubectl get pod fresh -o jsonpath='{range .status.conditions[*]}{.type}={.status} {end}{"\n"}'
  sleep 1
done
```

## Questions

1. What are the two Deployment conditions, and what are their reasons when healthy?
2. List the Pod conditions in the order a Pod passes through them. Which component sets `PodScheduled`?
3. In task 3, which conditions were `False` at first? Which became `True` last?
4. What is the difference between `ContainersReady` and `Ready`?
5. Which command is easiest for a human, and which for a script?

<details>
<summary>Solution</summary>

1. `Available=True (MinimumReplicasAvailable)` and `Progressing=True (NewReplicaSetAvailable)`.
2. `PodScheduled` → `Initialized` → `PodReadyToStartContainers` → `ContainersReady` → `Ready`. `PodScheduled` is set by the scheduler; the rest by the kubelet.
3. Right after creation, `PodReadyToStartContainers`, `ContainersReady` and `Ready` were `False` (the image was being prepared). `ContainersReady` and `Ready` became `True` last. If the image was already on the node, it can all happen within one second.
4. `ContainersReady`: every container is ready. `Ready`: the whole Pod may receive traffic — usually the same moment, but extra "readiness gates" can delay `Ready`.
5. `describe` for humans; `jsonpath`/`jq` for scripts.

</details>

## Cleanup

```bash
kubectl delete pod fresh
```

Keep `demo` for the next exercise.
