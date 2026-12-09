# Hangar — Handover from the Application Team

Hangar is a small fleet status board. Five aircraft, three possible states (`ready`, `maintenance`, `grounded`), one screen to change them.

It runs today on one Docker host with [docker-compose.yml](docker-compose.yml).

```text
browser ──► hangar-web ──/api/──► hangar-api ──► hangar-db
            nginx + UI            Python          PostgreSQL
            port 80               port 8080       port 5432
```

## The services

| Service | Image | Listens on | Talks to | Notes |
|---|---|---|---|---|
| `hangar-web` | see `docker-compose.yml` | 80 | `hangar-api:8080` | nginx. Serves the UI and forwards every `/api/...` request to `http://hangar-api:8080/...`. The host name `hangar-api` is written inside its nginx config. |
| `hangar-api` | see `docker-compose.yml` | 8080 | `$DB_HOST:5432` | Reads its settings from environment variables. Creates its table and the first five aircraft on its own. |
| `hangar-db` | `postgres:16-alpine` | 5432 | — | The official PostgreSQL image. `POSTGRES_DB`, `POSTGRES_USER` and `POSTGRES_PASSWORD` create the database on first start. |

## hangar-api endpoints

| Endpoint | Answers |
|---|---|
| `GET /healthz` | `200` while the process is alive. Never touches the database. |
| `GET /ready` | `200` when the database answers, `503` when it doesn't. |
| `GET /aircraft` | The fleet, as JSON. |
| `POST /aircraft/<id>/status` | Body `{"status": "maintenance"}` — changes one aircraft. |

Every JSON answer has a `served_by` field: the host name of the container that answered.

## hangar-api settings

| Variable | Default | Meaning |
|---|---|---|
| `DB_HOST` | — (required) | Host name of the database |
| `DB_PORT` | `5432` | |
| `DB_NAME` | `hangar` | |
| `DB_USER` | `hangar` | |
| `DB_PASSWORD` | — (required) | |
| `API_PORT` | `8080` | |

If the database can't be reached, `hangar-api` keeps running and writes a line like this to its log every 3 seconds:

```text
waiting for database hangar-db:5432 — <the reason>
```

## hangar-web

| Endpoint | Answers |
|---|---|
| `GET /healthz` | `200` — nginx is up |
| `GET /` | The UI |
| `/api/...` | Forwarded to `hangar-api` |

The source of both images is in `hangar-api/` and `hangar-web/`. You don't need to build them — they are already in the registry.
