"""hangar-api — the Hangar fleet API.

Endpoints
  GET  /healthz                 the process is alive (never touches the database)
  GET  /ready                   the API can serve: database reachable, schema in place
  GET  /aircraft                list the fleet
  POST /aircraft/<id>/status    body {"status": "ready" | "maintenance" | "grounded"}

Every JSON answer carries "served_by": the host name of the container that answered.

Configuration (environment variables)
  DB_HOST       required — host name of the PostgreSQL server
  DB_PORT       default 5432
  DB_NAME       default hangar
  DB_USER       default hangar
  DB_PASSWORD   required
  API_PORT      default 8080
"""
import json
import os
import socket
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import psycopg

VERSION = "1.0"
HOSTNAME = socket.gethostname()
STATUSES = ("ready", "maintenance", "grounded")

SCHEMA = """
CREATE TABLE IF NOT EXISTS aircraft (
    id      SERIAL PRIMARY KEY,
    tail    TEXT NOT NULL UNIQUE,
    model   TEXT NOT NULL,
    status  TEXT NOT NULL DEFAULT 'ready'
);
"""
SEED = [
    ("HX-101", "Trainer T-6"),
    ("HX-102", "Trainer T-6"),
    ("HX-201", "Transport C-27"),
    ("HX-301", "Helicopter UH-60"),
    ("HX-302", "Helicopter UH-60"),
]


def log(msg):
    print(f"{time.strftime('%H:%M:%S')} hangar-api {msg}", flush=True)


def env(name, default=None):
    value = os.environ.get(name, default)
    if value is None or value == "":
        log(f"ERROR: environment variable {name} is not set")
        sys.exit(1)
    return value


DB = dict(
    host=env("DB_HOST"),
    port=int(env("DB_PORT", "5432")),
    dbname=env("DB_NAME", "hangar"),
    user=env("DB_USER", "hangar"),
    password=env("DB_PASSWORD"),
    connect_timeout=3,
)
PORT = int(env("API_PORT", "8080"))

schema_ready = threading.Event()


def connect():
    return psycopg.connect(**DB, autocommit=True)


def ensure_schema(conn):
    """Create the table and the first five aircraft, if they are missing."""
    conn.execute(SCHEMA)
    for tail, model in SEED:
        conn.execute(
            "INSERT INTO aircraft (tail, model) VALUES (%s, %s) ON CONFLICT (tail) DO NOTHING",
            (tail, model),
        )


def wait_for_database():
    """At startup: retry until the database answers, and log why it doesn't."""
    while True:
        try:
            with connect() as conn:
                ensure_schema(conn)
            log(f"database {DB['host']}:{DB['port']}/{DB['dbname']} is ready")
            schema_ready.set()
            return
        except Exception as e:  # database not up yet, wrong name, wrong password ...
            log(f"waiting for database {DB['host']}:{DB['port']} — {str(e).strip().splitlines()[0]}")
            time.sleep(3)


def database_ok():
    if not schema_ready.is_set():
        return False
    try:
        with connect() as conn:
            ensure_schema(conn)  # a database that restarted empty gets its table back
        return True
    except Exception:
        return False


class Handler(BaseHTTPRequestHandler):
    server_version = f"hangar-api/{VERSION}"

    def log_message(self, fmt, *args):  # one short line per request, probes excluded
        if not self.path.startswith(("/healthz", "/ready")):
            log(f"{self.command} {self.path} -> {args[1] if len(args) > 1 else ''}")

    def send(self, code, body):
        body = dict(body, served_by=HOSTNAME, version=VERSION)
        data = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/healthz":
            return self.send(200, {"status": "alive"})
        if self.path == "/ready":
            if database_ok():
                return self.send(200, {"status": "ready"})
            return self.send(503, {"status": "not ready", "reason": f"database {DB['host']} not reachable"})
        if self.path == "/aircraft":
            try:
                with connect() as conn:
                    rows = conn.execute("SELECT id, tail, model, status FROM aircraft ORDER BY id").fetchall()
            except Exception as e:
                return self.send(503, {"error": f"database error: {str(e).strip().splitlines()[0]}"})
            items = [dict(id=r[0], tail=r[1], model=r[2], status=r[3]) for r in rows]
            return self.send(200, {"aircraft": items})
        return self.send(404, {"error": "not found"})

    def do_POST(self):
        parts = self.path.strip("/").split("/")
        if len(parts) != 3 or parts[0] != "aircraft" or parts[2] != "status" or not parts[1].isdigit():
            return self.send(404, {"error": "not found"})
        try:
            length = int(self.headers.get("Content-Length", 0))
            status = json.loads(self.rfile.read(length) or b"{}").get("status")
        except (ValueError, AttributeError):
            return self.send(400, {"error": "body must be JSON"})
        if status not in STATUSES:
            return self.send(400, {"error": f"status must be one of {', '.join(STATUSES)}"})
        try:
            with connect() as conn:
                row = conn.execute(
                    "UPDATE aircraft SET status = %s WHERE id = %s RETURNING id, tail, model, status",
                    (status, int(parts[1])),
                ).fetchone()
        except Exception as e:
            return self.send(503, {"error": f"database error: {str(e).strip().splitlines()[0]}"})
        if row is None:
            return self.send(404, {"error": "no such aircraft"})
        return self.send(200, {"aircraft": dict(id=row[0], tail=row[1], model=row[2], status=row[3])})


def main():
    log(f"version {VERSION} starting on port {PORT}, database host {DB['host']}")
    threading.Thread(target=wait_for_database, daemon=True).start()
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    import signal

    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    main()
