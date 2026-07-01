#!/usr/bin/env bash
set -euo pipefail

echo "== Apply namespace with PodSecurity restricted =="
kubectl apply -f ../01-create-namespace.yaml

echo
echo "== Check namespace labels =="
kubectl get ns audit-zone --show-labels

echo
echo "== Try insecure manifests. They should be blocked =="
for file in ../insecure-manifests/*.yaml; do
  echo
  echo "Testing $file"
  if kubectl apply -f "$file"; then
    echo "ERROR: $file was allowed, but should be blocked"
    exit 1
  else
    echo "OK: $file was blocked"
  fi
done

echo
echo "== Try secure manifests. They should be allowed =="
for file in ../secure-manifests/*.yaml; do
  echo
  echo "Testing $file"
  kubectl apply -f "$file"
done

echo
echo "== Result pods =="
kubectl get pods -n audit-zone