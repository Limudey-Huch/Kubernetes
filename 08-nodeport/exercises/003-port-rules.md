# Exercise 003 — Port Rules

**Chapter:** 08 NodePort | **Time:** ~10 min

## Goal

Find out which node ports you may use: the range, automatic ports, and conflicts.

**Needs:** the `web` NodePort Service (30080) from exercise 002.

## Tasks

**1.** Let Kubernetes pick the port — a NodePort Service **without** a `nodePort` field:

```bash
cd ~/labs/08
cat > web-auto.yaml <<EOF
apiVersion: v1
kind: Service
metadata:
  name: web-auto
spec:
  type: NodePort
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 8080
EOF
kubectl apply -f web-auto.yaml
kubectl get svc web-auto
```

**2.** Ask for a port outside the range — a fixed `nodePort: 8080`:

```bash
cat > web-low.yaml <<EOF
apiVersion: v1
kind: Service
metadata:
  name: web-low
spec:
  type: NodePort
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 8080
      nodePort: 8080
EOF
kubectl apply -f web-low.yaml
```

**3.** Ask for a port that is already taken — `30080` belongs to the `web` Service from exercise 002:

```bash
cat > web-dup.yaml <<EOF
apiVersion: v1
kind: Service
metadata:
  name: web-dup
spec:
  type: NodePort
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 8080
      nodePort: 30080
EOF
kubectl apply -f web-dup.yaml
```

**4.** List every NodePort in the cluster:

```bash
kubectl get svc -A | grep NodePort
```

## Questions

1. Which port did `web-auto` get? Is it in the range?
2. What error did task 2 give?
3. What error did task 3 give?
4. When is a fixed `nodePort` useful, and when is an automatic one better?

<details>
<summary>Solution</summary>

1. A random free port between 30000 and 32767 (for example `32730`).
2. `The Service "web-low" is invalid: spec.ports[0].nodePort: Invalid value: 8080: provided port is not in the valid range. The range of valid ports is 30000-32767`.
3. `The Service "web-dup" is invalid: spec.ports[0].nodePort: Invalid value: 30080: provided port is already allocated`.
4. Fixed: when people or firewall rules must know the port in advance (a lab, a known entry point like an Ingress controller). Automatic: everywhere else — no conflicts between teams.

</details>

## Cleanup

```bash
kubectl delete -f web-auto.yaml
```

`web-low` and `web-dup` were rejected, so they don't exist in the cluster.

This is the last exercise of the chapter — remove the whole lab:

```bash
cd ~/labs/08
kubectl delete -f web.yaml
rm -rf ~/labs/08
```
