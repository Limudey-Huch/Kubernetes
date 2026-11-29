# Exercise 001 — spec vs status

**Chapter:** 05 Desired vs Actual State | **Time:** ~10 min

## Goal

Find the desired and the observed state inside one object, and see where `kubectl get` reads its columns from.

## Tasks

**1.** Create a Deployment from a file:

```bash
mkdir -p ~/labs/05 && cd ~/labs/05
kubectl create deployment demo --image=nginx:1.27 --replicas=3 --dry-run=client -o yaml > demo.yaml
kubectl apply -f demo.yaml
kubectl rollout status deployment demo
```

**2.** Look at the two halves side by side:

```bash
kubectl get deployment demo -o json | jq '{spec: {replicas: .spec.replicas, image: .spec.template.spec.containers[0].image}, status: .status}'
```

**3.** Where do the `kubectl get` columns come from?

```bash
kubectl get deployment demo
kubectl get deployment demo -o jsonpath='{.status.readyReplicas}/{.spec.replicas}  up-to-date={.status.updatedReplicas}  available={.status.availableReplicas}{"\n"}'
```

**4.** Try to write `status` yourself — replace the empty `status: {}` at the end of the file with a fake one, and apply:

```bash
sed -i 's/^status: {}/status:\n  readyReplicas: 100/' demo.yaml
tail -3 demo.yaml
kubectl apply -f demo.yaml
kubectl get deployment demo -o jsonpath='{.status.readyReplicas}{"\n"}'
```

## Questions

1. In task 2, which numbers are in `spec`, and which in `status`?
2. Which `status` field is behind each column of `kubectl get deployment` (READY, UP-TO-DATE, AVAILABLE)?
3. After task 4, what was `status.readyReplicas`? Why did your value not stick?
4. Who writes `status` for a Deployment? For a Pod?

<details>
<summary>Solution</summary>

1. `spec`: `replicas: 3`, the image. `status`: `replicas`, `readyReplicas`, `availableReplicas`, `updatedReplicas`, `observedGeneration`, `conditions`.
2. READY = `readyReplicas`/`spec.replicas`, UP-TO-DATE = `updatedReplicas`, AVAILABLE = `availableReplicas`.
3. Still 3. `apply` printed `configured` (only its `last-applied-configuration` annotation changed), but the main API endpoint **ignores `status`** — status can only be written through a separate endpoint that controllers use. And the next time the controller looks, it would overwrite it with the truth anyway.
4. Deployment: the Deployment controller (in kube-controller-manager). Pod: the kubelet on the Pod's node.

</details>

## Cleanup

Remove the fake status, and keep `demo` for the next exercise:

```bash
sed -i '/^status:/,$d' demo.yaml
tail -3 demo.yaml
```
