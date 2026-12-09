#!/usr/bin/env bash
# Final capstone — checks the manifests, the running app and the answers.
cd "$(dirname "$0")"
NS=${NS:-hangar}
HOST=${HOST:-hangar.local}
URL=http://127.0.0.1:30080
fail=0
ok()  { echo "  PASS  $1"; }
bad() { echo "  FAIL  $1"; fail=1; }
k()   { kubectl -n "$NS" "$@"; }

echo "Manifests"
if [ -n "$(find k8s -maxdepth 1 \( -name '*.yaml' -o -name '*.yml' \) 2>/dev/null)" ]; then
  ok "k8s/ holds manifests"
  if kubectl diff -f k8s/ >/dev/null 2>&1; then
    ok "the cluster matches k8s/ (kubectl diff is empty)"
  else
    bad "the cluster matches k8s/ — run 'kubectl diff -f k8s/' to see what differs"
  fi
else
  bad "k8s/ holds manifests"
fi

echo "Namespace and labels"
kubectl get namespace "$NS" >/dev/null 2>&1 && ok "namespace $NS exists" || { bad "namespace $NS exists"; echo; echo "verify.sh: some checks FAILED"; exit 1; }
for kind in deployment service ingress; do
  missing=$(k get $kind -o jsonpath='{range .items[*]}{.metadata.name}={.metadata.labels.app\.kubernetes\.io/part-of}{"\n"}{end}' | grep -v "=hangar$" | grep -v "^$" | cut -d= -f1 | tr '\n' ' ')
  [ -z "$missing" ] && ok "every $kind has app.kubernetes.io/part-of=hangar" || bad "every $kind has app.kubernetes.io/part-of=hangar (missing: $missing)"
done

echo "Workloads"
hpa=$(k get hpa -o jsonpath='{range .items[*]}{.spec.scaleTargetRef.name}{"\n"}{end}' 2>/dev/null | grep -x hangar-api)
for d in hangar-db hangar-api hangar-web; do
  if ! k get deployment $d >/dev/null 2>&1; then bad "Deployment $d exists"; continue; fi
  want=$(k get deployment $d -o jsonpath='{.spec.replicas}')
  have=$(k get deployment $d -o jsonpath='{.status.readyReplicas}'); have=${have:-0}
  [ "$have" = "$want" ] && ok "$d: $have/$want Ready" || bad "$d: all replicas Ready (now $have/$want)"
  case $d in
    hangar-db)  [ "$want" = "1" ] && ok "hangar-db runs exactly 1 replica" || bad "hangar-db runs exactly 1 replica (now $want)" ;;
    hangar-web) [ "$want" -ge 2 ] && ok "hangar-web runs at least 2 replicas" || bad "hangar-web runs at least 2 replicas (now $want)" ;;
    hangar-api) if [ -n "$hpa" ]; then ok "hangar-api is scaled by an HPA (bonus)";
                else [ "$want" -ge 3 ] && ok "hangar-api runs 3 replicas" || bad "hangar-api runs 3 replicas (now $want)"; fi ;;
  esac
done

probe() { k get deployment "$1" -o jsonpath="{.spec.template.spec.containers[0].$2}" 2>/dev/null; }
[ -n "$(probe hangar-db readinessProbe)" ] && ok "hangar-db has a readiness probe" || bad "hangar-db has a readiness probe"
[ "$(probe hangar-api readinessProbe.httpGet.path)" = "/ready" ] && ok "hangar-api readiness probe checks /ready" || bad "hangar-api readiness probe checks /ready"
[ "$(probe hangar-api livenessProbe.httpGet.path)" = "/healthz" ] && ok "hangar-api liveness probe checks /healthz" || bad "hangar-api liveness probe checks /healthz"
[ -n "$(probe hangar-web readinessProbe)" ] && ok "hangar-web has a readiness probe" || bad "hangar-web has a readiness probe"

echo "Services and Ingress"
for s in hangar-db hangar-api hangar-web; do
  t=$(k get service $s -o jsonpath='{.spec.type}' 2>/dev/null)
  [ "$t" = "ClusterIP" ] && ok "Service $s exists (ClusterIP)" || bad "Service $s exists as ClusterIP (now: ${t:-missing})"
done
ing=$(k get ingress -o jsonpath='{range .items[*]}{.spec.ingressClassName} {.spec.rules[*].host}{"\n"}{end}' 2>/dev/null)
echo "$ing" | grep -q "^traefik .*$HOST" && ok "an Ingress of class traefik serves $HOST" || bad "an Ingress of class traefik serves $HOST"

echo "End to end (through Traefik)"
curl -s -m 5 -H "Host: $HOST" $URL/ | grep -q "<title>Hangar" && ok "$HOST serves the UI" || bad "$HOST serves the UI"
fleet=$(curl -s -m 5 -H "Host: $HOST" $URL/api/aircraft)
n=$(echo "$fleet" | grep -o '"tail"' | wc -l | tr -d ' ')
[ "$n" -ge 5 ] && ok "/api/aircraft returns the fleet ($n aircraft)" || bad "/api/aircraft returns the fleet"
spread() { for i in $(seq 1 20); do curl -s -m 5 -H "Host: $HOST" $URL/api/ready | grep -o '"served_by": "[^"]*"'; done | sort -u | wc -l | tr -d ' '; }
pods=$(spread); [ "$pods" -ge 2 ] || { sleep 5; pods=$(spread); }   # endpoints lag a moment after a rollout
[ "$pods" -ge 2 ] && ok "requests are spread over $pods API Pods" || bad "requests are spread over more than one API Pod (saw $pods)"
r=$(curl -s -m 5 -H "Host: $HOST" -H "Content-Type: application/json" -X POST -d '{"status":"maintenance"}' $URL/api/aircraft/5/status)
echo "$r" | grep -q '"status": "maintenance"' && ok "changing a status works" || bad "changing a status works"
curl -s -m 5 -o /dev/null -H "Host: $HOST" -H "Content-Type: application/json" -X POST -d '{"status":"ready"}' $URL/api/aircraft/5/status

echo "Answers"
if [ -f answers.md ] && ! grep -Eq '(^|\| )TODO( \||$)' answers.md; then
  ok "answers.md has no TODO left"
else
  bad "answers.md has no TODO left"
fi

echo
if [ $fail = 0 ]; then echo "verify.sh: ALL PASSED"; else echo "verify.sh: some checks FAILED"; fi
exit $fail
