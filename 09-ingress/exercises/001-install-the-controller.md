# Exercise 001 — Install the Controller

**Chapter:** 09 Ingress | **Time:** ~15 min

## Goal

Install Traefik as the cluster's Ingress controller and see that it is made of ordinary Kubernetes objects.

## Tasks

**1. (VM)** Copy the manifest into your lab folder. It is in the course folder: [`09-ingress/manifests/traefik.yaml`](../manifests/traefik.yaml).

Replace `<mount-point>` with the folder in your VM where the course files are mounted — the folder that contains `09-ingress`:

```bash
mkdir -p ~/labs/09 && cd ~/labs/09
cp <mount-point>/09-ingress/manifests/traefik.yaml .
```

**2. (VM)** Read it before applying — list the objects it creates:

```bash
cd ~/labs/09
grep -E "^kind:" traefik.yaml
```

**3. (VM)** Install it:

```bash
kubectl apply -f traefik.yaml
kubectl rollout status deployment traefik -n traefik
kubectl get all -n traefik
kubectl get ingressclass
```

**4. (VM)** Call the entry point with no rules yet (wait a few seconds after the install, so kube-proxy has written the NodePort rules):

```bash
sleep 3
curl -s -w " [%{http_code}]\n" http://localhost:30080
```

**5. (VM)** Look at the controller's arguments and logs:

```bash
kubectl get deployment traefik -n traefik -o jsonpath='{.spec.template.spec.containers[0].args}' | tr ',' '\n'
kubectl logs -n traefik deploy/traefik | head -5
```

## Questions

1. Which object kinds does `traefik.yaml` create? Which one makes it reachable from outside?
2. What is the name of the IngressClass, and which `CONTROLLER` does it name?
3. What did the request in task 4 return? Who answered — an application or Traefik?
4. Which argument tells Traefik to watch Ingress objects? Which one makes it ignore Ingresses of other classes?
5. Why does Traefik need a ClusterRole?

<details>
<summary>Solution</summary>

1. Namespace, ServiceAccount, ClusterRole, ClusterRoleBinding, IngressClass, Deployment, Service. The **NodePort Service** (30080/30443) is the way in.
2. `traefik`, controller `traefik.io/ingress-controller`.
3. `404 page not found` — Traefik itself answered: it is running, but no rule matches yet.
4. `--providers.kubernetesingress=true` (watch Ingresses); `--providers.kubernetesingress.ingressClass=traefik` (only class `traefik`).
5. It must **read** Ingresses, Services, EndpointSlices and Secrets in all namespaces — and by default a Pod may read nothing from the API (RBAC is a later topic).

</details>

## Cleanup

None — keep Traefik for all the exercises of this chapter.
