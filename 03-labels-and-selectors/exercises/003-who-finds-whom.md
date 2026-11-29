# Exercise 003 — Who Finds Whom

**Chapter:** 03 Resources, Labels & Selectors | **Time:** ~15 min

## Goal

Trace the three kinds of relationships — ownership, selection and reference — between real objects.

**Needs:** the `hello` Deployment and Service from exercise 001.

## Tasks

**1.** Ownership — who owns the Pods?

```bash
kubectl describe pods -l app=hello | grep -E "^Name:|^Controlled By:"
kubectl describe rs -l app=hello | grep -E "^Name:|^Controlled By:"
```

`Controlled By` is how `describe` shows the field `metadata.ownerReferences`. To see the raw field itself:

```bash
kubectl get pods -l app=hello -o yaml | grep -A6 ownerReferences
```

**2.** Selection — what do the ReplicaSet and the Service look for?

```bash
kubectl get rs -l app=hello -o jsonpath='{.items[0].spec.selector}{"\n"}'
kubectl get svc hello -o jsonpath='{.spec.selector}{"\n"}'
kubectl get pods --show-labels
```

**3.** Reference — what did the selector turn into?

```bash
kubectl get pods -l app=hello -o wide
kubectl get endpointslices -l kubernetes.io/service-name=hello
kubectl get endpointslices -l kubernetes.io/service-name=hello \
  -o jsonpath='{range .items[0].endpoints[*]}{.addresses[0]} -> {.targetRef.kind}/{.targetRef.name}{"\n"}{end}'
```

**4.** Does the Service have an owner?

```bash
kubectl get svc hello -o jsonpath='{.metadata.ownerReferences}{"\n"}'
```

**5.** Scale up and watch the EndpointSlice follow:

```bash
kubectl scale deployment hello --replicas=4
kubectl rollout status deployment hello
kubectl get endpointslices -l kubernetes.io/service-name=hello
```

## Questions

1. Fill in: Pod is owned by ____, which is owned by ____.
2. The ReplicaSet selector has two labels, the Service selector has one. What is the second label, and why does the ReplicaSet need it?
3. Do the IPs in the EndpointSlice match the Pod IPs from `-o wide`?
4. Does the Service have an owner? What happens to it if you delete the Deployment?
5. After scaling to 4, did you have to update the Service? Why not?

<details>
<summary>Solution</summary>

1. Pod → **ReplicaSet** → **Deployment**.
2. `pod-template-hash`. Each version of the Deployment has its own ReplicaSet; the hash makes sure each ReplicaSet counts only the Pods of **its** version. The Service doesn't care about versions — it wants all `app=hello` Pods.
3. Yes. The EndpointSlice is the list of matching Pod IPs, each one referencing its Pod by name.
4. No (empty). Nothing owns it, so deleting the Deployment does **not** delete the Service — you must delete it yourself.
5. No. The selector is evaluated continuously; new Pods with `app=hello` were added to the EndpointSlice automatically.

</details>

## Cleanup

```bash
kubectl scale deployment hello --replicas=2
```

Keep `hello` for the next exercise.
