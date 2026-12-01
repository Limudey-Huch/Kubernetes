# Appendix — NGINX vs Traefik

Both are **Ingress controllers**: they watch Ingress objects and route HTTP traffic to Services by host and path. The job is the same; the differences are in how they work and how you configure them.

| | **NGINX** (ingress-nginx) | **Traefik** |
|---|---|---|
| Built on | NGINX, a long-established web server | A proxy written for dynamic environments (Docker, Kubernetes) |
| How changes are applied | Rewrites `nginx.conf` and reloads NGINX (some changes without a reload) | Reads changes from the API and updates in memory — no reload |
| Advanced settings | Many **annotations** on the Ingress, plus raw NGINX snippets | **Middlewares** and its own CRDs (`IngressRoute`), plus annotations |
| Dashboard | None — logs and metrics only | Built-in dashboard of routers and services |
| Automatic TLS (Let's Encrypt) | Needs cert-manager | Built in (cert-manager also works) |
| Gateway API | Not supported | Supported |
| Status | **Retired in 2026** — no more updates or security fixes | Actively maintained |

## Good to know

- **The Ingress object itself is the same.** A standard `kind: Ingress` works with either controller — `ingressClassName` picks which one handles it. Only the advanced settings differ (annotations vs middlewares).
- **Two different NGINX controllers.** *ingress-nginx* (the community one, retired) is not the same as *NGINX Ingress Controller* by F5/NGINX Inc., which is still maintained. Check the exact name when you meet one.
- **You will still meet ingress-nginx.** Many existing clusters run it; plan a migration rather than new installs.
- **Why this course uses Traefik:** maintained, one small manifest to install, changes apply at once, and standard Ingress objects work as they are.
