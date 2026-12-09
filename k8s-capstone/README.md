# Final Capstone — Move Hangar from Docker Compose to Kubernetes

**Covers:** chapters 01–11 | **Time:** ~2.5 hours | **Level:** guided — you write the manifests and decide the commands

## Exercise type

**Migrate → Prove → Explain.** Take a working Docker Compose application, run it on Kubernetes with manifests only, prove it works, and explain every choice you made.

## Situation

The application team runs **Hangar**, a small fleet status board, on one Docker host. It has three services: a web front end, an API and a PostgreSQL database. They want it on the Kubernetes cluster.

Their handover is the folder [app/](app/README.md): a `docker-compose.yml`, a short README, and the source code. The images are already built and pushed to a registry — you don't build anything.

Compose did a lot for them quietly: it gave every service a name, waited for the database with `depends_on`, restarted crashed containers and published a port. On Kubernetes each of those jobs is done by a different object. Your job is to find which.

## Starting state

- The single-node cluster from the course is running.
- **Traefik** is installed (chapter 09) and listens on NodePort `30080`.
- `metrics-server` is needed only for the bonus (chapter 11, exercise 004).
- Nothing of Hangar exists in the cluster yet.

## Mission

Write Kubernetes manifests for Hangar, deploy them into the namespace `hangar`, and open the app in your browser at `http://hangar.local:30080`. Answer the questions in `answers.md` with evidence.

## Success

- All three services run in the namespace `hangar`, every Pod `Ready`.
- `hangar-api` runs **3 replicas**, `hangar-web` runs **2**, `hangar-db` runs **1**.
- The app opens at `http://hangar.local:30080` from your own machine, and changing an aircraft's status works.
- Every object comes from a file in `k8s/`. `kubectl diff -f k8s/` shows no difference.
- `answers.md` is complete — every answer backed by command output.
- `./verify.sh` passes.
- `./cleanup.sh` removes everything, and passes when run twice.

## Constraints

- **Manifests only.** Every object is created with `kubectl apply -f`. No `kubectl create`, `run` or `expose`. (`get`, `describe` and `logs` are fine for looking.)
- Work only in the namespace `hangar`. Don't touch `kube-system`, `traefik` or anything you didn't create.
- Use the **image names from `docker-compose.yml`** — don't build or retag images.
- Name each Deployment like its Compose service: `hangar-web`, `hangar-api`, `hangar-db`.
- Only `hangar-web` is reachable from outside the cluster — and only through the Ingress. No NodePort Services.
- Every object carries the label `app.kubernetes.io/part-of: hangar`.
- No persistent storage — it's not part of this course yet. The database runs without a volume. (You will see what that costs.)

## Get started

**1.** On the VM, copy this folder to your home folder. Replace `<mount-point>` with the folder in your VM where the course files are mounted:

```bash
cp -r <mount-point>/k8s-capstone ~/k8s-capstone
```

**2.** Check the cluster and create your work folder:

```bash
cd ~/k8s-capstone
chmod +x *.sh
./prepare-lab.sh
mkdir -p k8s
```

Put your manifests in `k8s/` (one file per service is a good idea) and your answers in `answers.md`.

## Work

### Step 1 — Read the handover

Read [app/README.md](app/README.md) and [app/docker-compose.yml](app/docker-compose.yml). For every line in the Compose file, decide what replaces it on Kubernetes — or whether anything does.

Fill in **Part A** of `answers.md` before you write any YAML.

### Step 2 — Namespace

Write the Namespace `hangar` with the label `app.kubernetes.io/part-of: hangar`. Apply it.

### Step 3 — The database

A Deployment and a Service for `hangar-db`. Translate the `environment` and the `healthcheck` of the Compose service. Think about how many replicas a database can have.

Apply it and check: is the Pod `Ready`? Is the Service's EndpointSlice filled?

### Step 4 — The API

A Deployment and a Service for `hangar-api`, with 3 replicas.

- Its settings come from environment variables (see the handover README). Which host name must `DB_HOST` hold, and why does that work in the cluster?
- Compose used `depends_on` and a `healthcheck` on `/ready`. Kubernetes has no `depends_on`. Decide which probe checks `/ready` and which checks `/healthz` — and be able to defend it.

Read the API's log. Does it say `database ... is ready`?

### Step 5 — The web front end

A Deployment (2 replicas) and a Service for `hangar-web`, with probes on `/healthz`.

> nginx in `hangar-web` forwards to the host name `hangar-api` — it is written inside the image. What must exist, with exactly which name, before nginx can start?

### Step 6 — Open it to the world

An Ingress for the host `hangar.local` that sends everything to `hangar-web`, using the `traefik` class.

On **your own machine** (not the VM), add `<VM-IP> hangar.local` to the hosts file, and open `http://hangar.local:30080`. Change a few aircraft.

### Step 7 — Prove it's really load-balanced

The footer of the UI shows which API container answered. Show from the VM — with a short loop of `curl` requests through the Ingress — that more than one `hangar-api` Pod answers. Save the output in `answers.md`.

### Step 8 — Declarative check

Make sure the cluster matches your files exactly:

```bash
kubectl apply -f k8s/
kubectl diff -f k8s/
./verify.sh
```

### Bonus — Automatic scaling

Add a HorizontalPodAutoscaler for `hangar-api` (1–5 replicas, 50% CPU), as a manifest in `k8s/`. What else must the `hangar-api` Deployment have for it to work? What happens to the `replicas: 3` in your file?

## Finish

When `verify.sh` passes and your answers are complete, clean up — twice:

```bash
./cleanup.sh
./cleanup.sh
```

Remove `hangar.local` from your hosts file.

## Deliverables

| File | Contents |
|---|---|
| `k8s/*.yaml` | Every manifest — the cluster is built only from these |
| `answers.md` | All answers, each backed by command output |

## Hints

Try without them first.

<details>
<summary>Hint 1 — Compose service names are host names</summary>

In Compose, every service name is a DNS name on its network. In Kubernetes, the name of a **Service** is the DNS name (chapter 07). The app already expects certain names — `DB_HOST` is yours to set, but the name inside the nginx config is not.

</details>

<details>
<summary>Hint 2 — environment variables</summary>

A container's environment goes under `env:` in the container spec, as a list of `name:` / `value:` pairs. Numbers must be quoted strings: `value: "8080"`.

</details>

<details>
<summary>Hint 3 — readiness or liveness?</summary>

Ask: *"If the database is down, should Kubernetes restart the API?"* Restarting doesn't bring the database back. One probe takes a Pod out of the Service; the other restarts the container (chapter 10).

</details>

<details>
<summary>Hint 4 — a probe that runs a command</summary>

Besides `httpGet`, a probe can run a command in the container: `exec: { command: ["pg_isready", "-h", "127.0.0.1", "-U", "hangar"] }`. Exit code 0 = success.

</details>

<details>
<summary>Hint 5 — hangar-web is in CrashLoopBackOff</summary>

Read its log: `kubectl logs -n hangar deploy/hangar-web`. nginx looks up its upstream host names once, at startup. If the name does not resolve, it refuses to start.

</details>

<details>
<summary>Hint 6 — the Ingress returns 404</summary>

Check `ingressClassName`, the host, and the backend Service name and port (chapter 09). Test from the VM with `curl -H "Host: hangar.local" http://127.0.0.1:30080/`.

</details>
