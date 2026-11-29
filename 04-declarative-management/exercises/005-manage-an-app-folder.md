# Exercise 005 — Manage an App Folder

**Chapter:** 04 Declarative Management | **Time:** ~15 min

## Goal

Keep a whole application — several objects — in one folder, and create, update and delete it with single commands.

**Needs:** `~/labs/04/web.yaml` and `svc.yaml` from exercise 001.

## Tasks

**1.** Build the folder:

```bash
mkdir -p ~/labs/04/app && cd ~/labs/04/app
cp ../web.yaml ../svc.yaml .
ls
```

**2.** Add a second application, as **two objects in one file**:

```bash
cat > cache.yaml <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cache
spec:
  replicas: 1
  selector:
    matchLabels:
      app: cache
  template:
    metadata:
      labels:
        app: cache
    spec:
      containers:
        - name: redis
          image: redis:7
---
apiVersion: v1
kind: Service
metadata:
  name: cache
spec:
  selector:
    app: cache
  ports:
    - port: 6379
EOF
```

**3.** Apply the whole folder:

```bash
kubectl apply -f .
kubectl get deploy,svc
```

**4.** Apply again — nothing changed:

```bash
kubectl apply -f .
```

**5.** Change one file and apply the folder:

```bash
sed -i 's/replicas: 1/replicas: 2/' cache.yaml
kubectl diff -f . | grep -E '^[-+] '
kubectl apply -f .
```

**6.** Test that the Service reaches the cache:

```bash
kubectl run test --rm -it --image=redis:7 --restart=Never -- redis-cli -h cache ping
```

**7.** Delete everything the folder describes:

```bash
kubectl delete -f .
kubectl get deploy,svc
```

## Questions

1. How many objects did `kubectl apply -f .` create? How many files were there?
2. What separates two objects in one file?
3. In task 4 and 5, which objects printed `unchanged` and which `configured`?
4. What did the test in task 6 print?
5. After task 7, what was left? Was the `kubernetes` Service deleted? Why not?
6. Why is "one folder per application" a useful way to organize manifests?

<details>
<summary>Solution</summary>

1. Four objects (2 Deployments, 2 Services) from three files.
2. A line with `---`.
3. Task 4: all four `unchanged`. Task 5: `deployment.apps/cache configured`, the rest `unchanged`.
4. `PONG` — the Service `cache` found the Redis Pod by its label.
5. Only the `kubernetes` Service. `delete -f .` deletes only the objects described in the files; the `kubernetes` Service is not in any of them.
6. The folder **is** the application: one command creates, updates or removes it, and the folder can be kept in Git. This is exactly what Argo CD will do later — apply a folder from Git.

</details>

## Cleanup

```bash
rm -rf ~/labs/04
```
