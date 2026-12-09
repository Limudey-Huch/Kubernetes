#!/usr/bin/env bash
# Final capstone — removes everything Hangar created, then checks it is gone.
# Your k8s/ folder and answers.md are kept. Safe to run more than once.
NS=${NS:-hangar}
kubectl delete namespace "$NS" --ignore-not-found --wait=true

if kubectl get namespace "$NS" >/dev/null 2>&1; then
  echo "cleanup.sh: FAILED — the namespace $NS is still there"; exit 1
fi
echo "cleanup.sh: clean"
