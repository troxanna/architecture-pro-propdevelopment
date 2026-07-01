#!/usr/bin/env bash
set -euo pipefail

echo "== Gatekeeper constraints =="
kubectl get constrainttemplates
kubectl get constraints

echo
echo "== Check PodSecurity labels =="
kubectl get ns audit-zone --show-labels

echo
echo "== Check that secure pods are running or created =="
kubectl get pods -n audit-zone

echo
echo "== Try to create privileged pod again. It should be denied =="
kubectl apply -f ../insecure-manifests/01-privileged-pod.yaml && {
  echo "ERROR: privileged pod was allowed"
  exit 1
} || {
  echo "OK: privileged pod was denied"
}

echo
echo "== Try to create hostPath pod again. It should be denied =="
kubectl apply -f ../insecure-manifests/02-hostpath-pod.yaml && {
  echo "ERROR: hostPath pod was allowed"
  exit 1
} || {
  echo "OK: hostPath pod was denied"
}

echo
echo "== Try to create root user pod again. It should be denied =="
kubectl apply -f ../insecure-manifests/03-root-user-pod.yaml && {
  echo "ERROR: root user pod was allowed"
  exit 1
} || {
  echo "OK: root user pod was denied"
}