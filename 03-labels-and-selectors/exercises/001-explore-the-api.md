# Exercise 001 — Explore the API

**Chapter:** 03 Resources, Labels & Selectors | **Time:** ~15 min

## Goal

Use the five discovery commands to answer questions about the cluster without guessing.

## Tasks

**1.** Create something to explore:

```bash
kubectl create deployment hello --image=nginx:1.27 --replicas=2
kubectl rollout status deployment hello
```

| Command | What it does |
|---|---|
| `kubectl create deployment` | Creates a Deployment `hello` → a ReplicaSet → 2 nginx Pods, labeled `app=hello` |
| `kubectl rollout status` | Changes nothing — waits until both Pods are Ready |

Now put a **Service** in front of those Pods. Write its manifest and apply it:

```bash
mkdir -p ~/labs/03 && cd ~/labs/03
cat > hello-svc.yaml <<EOF
apiVersion: v1
kind: Service
metadata:
  name: hello
spec:
  selector:
    app: hello
  ports:
    - port: 80
      targetPort: 80
EOF
kubectl apply -f hello-svc.yaml
```

| Field | Meaning |
|---|---|
| `kind: Service` | The type of object. No `type:` field → the default type, `ClusterIP` |
| `selector:` `app: hello` | Which Pods belong to the Service — every Pod with this label |
| `port: 80` | The port clients call on the Service |
| `targetPort: 80` | The port the container listens on (nginx listens on 80) |

Look at the Service and its IP:

```bash
kubectl get service hello
kubectl get service hello -o jsonpath='{.spec.clusterIP}{"\n"}'
kubectl get endpointslices -l kubernetes.io/service-name=hello
kubectl get pods -l app=hello -o wide
```

The `CLUSTER-IP` is the Service's own address — it does not belong to any Pod. The EndpointSlice lists the real **Pod IPs** behind it; compare them with the `IP` column of the Pods.

**2.** Which kinds of objects exist?

```bash
kubectl api-resources | head -1
kubectl api-resources | grep -E "^(pods|services|deployments|replicasets|endpointslices|nodes|namespaces) "
```

**3.** Use the short names:

```bash
kubectl get deploy,rs,po,svc
```

**4.** Read the built-in documentation, one level at a time:

```bash
kubectl explain deployment
kubectl explain deployment.spec
kubectl explain deployment.spec.replicas
kubectl explain pod.spec.containers.image
```

**5.** Look at the full object and find its four top-level parts:

```bash
kubectl get deployment hello -o yaml | grep -E "^[a-z]"
kubectl get deployment hello -o yaml | less
```

**6.** Compare `spec` and `status`:

```bash
kubectl get deployment hello -o jsonpath='{.spec.replicas}{"\n"}'
kubectl get deployment hello -o jsonpath='{.status.availableReplicas}{"\n"}'
```

**7.** The human view:

```bash
kubectl describe deployment hello
```

## Questions

1. What is the `APIVERSION` of a Deployment? Of a Pod? Why are they different?
2. Which of the resources in task 2 are **not** namespaced?
3. What is the type of `deployment.spec.replicas`, and what is its default value?
4. What are the four top-level fields of every object in task 5?
5. Who writes `spec`? Who writes `status`?
6. Which command would you use to find out **why** something is wrong: `get -o yaml` or `describe`? Why?

<details>
<summary>Solution</summary>

1. Deployment: `apps/v1` (the `apps` API group). Pod: `v1` (the original "core" group, which has no group name). Newer resources are organized into named groups.
2. `nodes` and `namespaces` (`NAMESPACED false`).
3. `<integer>`, default `1`.
4. `apiVersion`, `kind`, `metadata`, `spec` — plus `status`, which Kubernetes adds.
5. You write `spec` (the desired state). Kubernetes (the controllers) writes `status` (the actual state).
6. `describe` — it adds the recent **events** at the bottom, which usually explain the problem. `-o yaml` shows exactly what is stored, but no events.

</details>

## Cleanup

Keep `hello` for the next exercise.
