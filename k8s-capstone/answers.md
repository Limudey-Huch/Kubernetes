# Final Capstone — Answers

Answer in your own words. Where a question asks for evidence, paste the command and the relevant lines of its output (not full dumps).
Replace every `TODO`.

## Part A — From Compose to Kubernetes (before you write YAML)

**A1.** For each Compose item, write what does the same job on Kubernetes — or "nothing yet":

| Compose | Kubernetes |
|---|---|
| a service (`hangar-api:`) | TODO |
| `image:` | TODO |
| `build:` | TODO |
| `environment:` | TODO |
| `ports: "8081:80"` | TODO |
| `healthcheck:` | TODO |
| `depends_on: condition: service_healthy` | TODO |
| `restart: unless-stopped` | TODO |
| the service name as a host name (`hangar-db`) | TODO |
| `networks: frontend / backend` | TODO |
| `volumes: hangar_db_data` | TODO |

**A2.** Which Service names are forced on you by the application, and why? Which one could you change, and what else would you have to change with it?

TODO

**A3.** Which of the three services needs to be reachable from outside the cluster? What type are the other Services, and why?

TODO

## Part B — Running

**B1.** Paste `kubectl get deploy,pods,svc,ingress -n hangar` with everything Ready.

TODO

**B2.** Evidence from step 7: which `hangar-api` Pods answered? Who chooses the Pod for each request?

TODO

**B3.** Why does `hangar-api` run 3 replicas, but `hangar-db` only 1?

TODO

**B4.** Which probe did you put on `/ready` and which on `/healthz` in `hangar-api`? Why that way round?

TODO

## Part C — Wrap-up

**C1.** What does an empty `kubectl diff -f k8s/` prove? What would it show if someone had run `kubectl scale` by hand?

TODO

**C2.** Name one thing Compose gave the team that this Kubernetes deployment does not give yet, and the Kubernetes feature that would.

TODO

**C3. (Bonus — write "skipped" if you did not do it)** Your HPA: what did you have to add to the `hangar-api` Deployment? What happens to `replicas: 3` in your file now?

TODO
