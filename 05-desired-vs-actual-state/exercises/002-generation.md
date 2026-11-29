# Exercise 002 — Generation

**Chapter:** 05 Desired vs Actual State | **Time:** ~10 min

## Goal

Use `generation` and `observedGeneration` to see which changes count as a new desired state.

**Needs:** the `demo` Deployment and `~/labs/05/demo.yaml` from exercise 001.

## Tasks

Use this command after every task (save it as an alias):

```bash
alias gen='kubectl get deployment demo -o jsonpath="generation={.metadata.generation}  observedGeneration={.status.observedGeneration}{\"\n\"}"'
gen
```

**1.** Change `metadata` only — add a label:

```bash
kubectl label deployment demo team=web
gen
```

**2.** Change `spec` — scale:

```bash
kubectl scale deployment demo --replicas=4
gen
```

**3.** Change `spec` from the file — the image:

```bash
cd ~/labs/05
sed -i 's/nginx:1.27/nginx:1.28/' demo.yaml
kubectl apply -f demo.yaml
gen
kubectl rollout status deployment demo
gen
```

**4.** Apply the same file again:

```bash
kubectl apply -f demo.yaml
gen
```

## Questions

1. Did adding a label change `generation`? Why not?
2. By how much did `generation` grow in task 2? In task 3?
3. In task 3, was `observedGeneration` already equal to `generation` before the rollout finished? What does that tell you — and what does it **not** tell you?
4. Did task 4 change `generation`?
5. (Think) In task 3 the file said `replicas: 3`, but you had scaled to 4. How many replicas were there after the apply?

<details>
<summary>Solution</summary>

1. No. `generation` counts changes to **`spec`** only. Labels live in `metadata`.
2. +1 for the scale. The apply in task 3 changed the image **and** set replicas back to 3 — both in one update, so +1.
3. Usually yes, within a second. It tells you the controller **saw** the change and started working. It does not tell you the rollout is done — `rollout status` and the conditions tell you that.
4. No — `unchanged`, nothing was sent.
5. 3. The file manages `replicas`, so `apply` set it back (drift, chapter 04).

</details>

## Cleanup

Keep `demo` for the next exercise.
