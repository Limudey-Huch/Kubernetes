# Exercise 001 — Generate a Manifest

**Chapter:** 04 Declarative Management | **Time:** ~10 min

## Goal

Let kubectl write the YAML for you, clean it up, and understand every line.

## Tasks

**1.** Print a Deployment manifest without creating anything:

```bash
kubectl create deployment web --image=nginx:1.27 --replicas=2 --dry-run=client -o yaml
kubectl get deployments
```

**2.** Save it to a file:

```bash
mkdir -p ~/labs/04 && cd ~/labs/04
kubectl create deployment web --image=nginx:1.27 --replicas=2 --dry-run=client -o yaml > web.yaml
cat web.yaml
```

**3.** Clean it up: remove the three empty fields `strategy: {}`, `resources: {}` and `status: {}`:

```bash
sed -i '/strategy: {}/d; /resources: {}/d; /status: {}/d' web.yaml
cat web.yaml
```

**4.** Generate a Service manifest the same way:

```bash
kubectl create service clusterip web --tcp=80:80 --dry-run=client -o yaml > svc.yaml
cat svc.yaml
```

**5.** Check both files against the API server without creating anything:

```bash
kubectl apply -f web.yaml --dry-run=server
kubectl apply -f svc.yaml --dry-run=server
```

**6.** Look up two fields you don't know:

```bash
kubectl explain deployment.spec.selector
kubectl explain service.spec.ports.targetPort
```

## Questions

1. After task 1, did a Deployment exist in the cluster?
2. Which labels did kubectl put on the Pod template? Which selector? Why must they match?
3. In `svc.yaml`, what is the selector? Will this Service find the Pods of `web.yaml`?
4. What is the difference between `--dry-run=client` and `--dry-run=server`?
5. What is the difference between `port` and `targetPort` in a Service?

<details>
<summary>Solution</summary>

1. No. `--dry-run=client` only printed the object.
2. Template labels `app: web`, selector `matchLabels: app: web`. The Deployment finds its Pods by selector (chapter 03); if the template labels don't match, the API server rejects the Deployment.
3. `app: web` — yes, it matches the Pod labels.
4. `client`: kubectl only builds the object locally. `server`: the object is sent to the API server, which validates it fully (schema, defaults, admission) — but does not store it.
5. `port` is the port of the Service itself; `targetPort` is the port on the Pod that traffic is sent to.

</details>

## Cleanup

Keep `~/labs/04/web.yaml` and `svc.yaml` for the next exercise.
