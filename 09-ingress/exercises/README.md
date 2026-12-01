# Exercises — 09 Ingress

Short, in-class exercises: install an Ingress controller (Traefik), route by host and path, add HTTPS, and debug a `404`. Do them in order.

**Before you start:** chapter [09-ingress](../09-ingress.md) read. NodePorts **30080** and **30443** must be free (delete the chapter 08 lab). You need a terminal in the **VM** and one on your **host**.

| # | Exercise | Time |
|---|---|---|
| 001 | [Install the controller](001-install-the-controller.md) | 15 min |
| 002 | [Route by host](002-route-by-host.md) | 15 min |
| 003 | [Route by path](003-route-by-path.md) | 10 min |
| 004 | [HTTPS with TLS](004-https-with-tls.md) | 15 min |
| 005 | [Debug a 404](005-debug-a-404.md) | 15 min |

**Tip:** Traefik needs 2–3 seconds to load a new or changed Ingress. That is why the tasks wait with `sleep 3` after `kubectl apply`. If you get an unexpected `404` right after a change, wait a moment and retry.

The controller manifest is [manifests/traefik.yaml](../manifests/traefik.yaml). All lab files go in `~/labs/09`.

Each exercise has: a goal, tasks, questions to answer, a hidden solution, and a cleanup step.
Try to answer the questions **before** opening the solution.
