#!/usr/bin/env bash
set -euo pipefail

# 05-bind-users-to-roles.sh
# Связывает группы пользователей с ролями.
# Перед запуском:
#   chmod +x 05-bind-users-to-roles.sh
#   ./05-bind-users-to-roles.sh

kubectl apply -f - <<'YAML'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: propdev-readers-binding
subjects:
  - kind: Group
    name: propdev:readers
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: propdev-viewer
  apiGroup: rbac.authorization.k8s.io
YAML

kubectl apply -f - <<'YAML'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: propdev-developers-binding
  namespace: client-services
subjects:
  - kind: Group
    name: propdev:developers
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: propdev-app-editor
  apiGroup: rbac.authorization.k8s.io
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: propdev-developers-binding
  namespace: tenant-services
subjects:
  - kind: Group
    name: propdev:developers
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: propdev-app-editor
  apiGroup: rbac.authorization.k8s.io
YAML

kubectl apply -f - <<'YAML'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: propdev-ops-binding
subjects:
  - kind: Group
    name: propdev:ops
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: propdev-cluster-operator
  apiGroup: rbac.authorization.k8s.io
YAML

kubectl apply -f - <<'YAML'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: propdev-security-binding
subjects:
  - kind: Group
    name: propdev:security
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: propdev-security-auditor
  apiGroup: rbac.authorization.k8s.io
YAML

kubectl apply -f - <<'YAML'
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: propdev-data-readers-binding
  namespace: data-services
subjects:
  - kind: Group
    name: propdev:data-readers
    apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: propdev-data-viewer
  apiGroup: rbac.authorization.k8s.io
YAML

echo "Пользователи и группы связаны с ролями."
echo
echo "Проверка примеров:"
echo "kubectl auth can-i list pods --as=manager-viewer --as-group=propdev:readers"
echo "kubectl auth can-i get secrets --as=manager-viewer --as-group=propdev:readers"
echo "kubectl auth can-i get secrets --as=security-user --as-group=propdev:security"
echo "kubectl auth can-i create deployments -n tenant-services --as=developer-user --as-group=propdev:developers"
echo "kubectl auth can-i create clusterrolebindings --as=devops-user --as-group=propdev:ops"