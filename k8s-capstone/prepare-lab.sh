#!/usr/bin/env bash
# Final capstone — checks that the cluster is ready for Hangar. Creates nothing. Safe to run more than once.
NS=${NS:-hangar}
fail=0
ok()   { echo "  OK    $1"; }
bad()  { echo "  ERROR $1"; fail=1; }
warn() { echo "  NOTE  $1"; }

echo "Checking the cluster..."
kubectl get nodes >/dev/null 2>&1 || { echo "  ERROR kubectl cannot reach the cluster."; exit 1; }
kubectl get nodes --no-headers | awk '{print $2}' | grep -qx Ready && ok "a node is Ready" || bad "no node is Ready"

if kubectl get ingressclass traefik >/dev/null 2>&1 && \
   kubectl get pods -n traefik --no-headers 2>/dev/null | grep -q " Running "; then
  ok "Traefik is installed and running"
else
  bad "Traefik is not installed. Install it as in chapter 09, exercise 001:
          kubectl apply -f <mount-point>/09-ingress/manifests/traefik.yaml"
fi
if curl -s -o /dev/null -m 3 http://127.0.0.1:30080/; then
  ok "something answers on NodePort 30080"
else
  bad "nothing answers on http://127.0.0.1:30080 — is Traefik's NodePort 30080?"
fi

if kubectl get apiservice v1beta1.metrics.k8s.io >/dev/null 2>&1; then
  ok "metrics-server is installed (needed only for the bonus)"
else
  warn "metrics-server is not installed — needed only for the bonus (chapter 11, exercise 004)"
fi

if kubectl get namespace "$NS" >/dev/null 2>&1; then
  warn "the namespace $NS already exists — run ./cleanup.sh to start from zero"
else
  ok "the namespace $NS does not exist yet"
fi

echo
if [ $fail = 0 ]; then echo "prepare-lab.sh: ready — start with step 1 in README.md"; else echo "prepare-lab.sh: fix the errors above first"; fi
exit $fail
