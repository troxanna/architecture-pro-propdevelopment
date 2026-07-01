#!/usr/bin/env bash
set -euo pipefail

# 03-create-users.sh
# Создаёт пользователей Kubernetes через client certificates для Minikube.
# Перед запуском:
#   minikube start
#   chmod +x 03-create-users.sh
#   ./03-create-users.sh

MINIKUBE_CA="${HOME}/.minikube/ca.crt"
MINIKUBE_CA_KEY="${HOME}/.minikube/ca.key"
USERS_DIR="./k8s-users"

mkdir -p "${USERS_DIR}"

if [[ ! -f "${MINIKUBE_CA}" || ! -f "${MINIKUBE_CA_KEY}" ]]; then
  echo "Не найдены CA-файлы Minikube: ${MINIKUBE_CA} или ${MINIKUBE_CA_KEY}"
  echo "Сначала запустите: minikube start"
  exit 1
fi

create_user() {
  local username="$1"
  local group="$2"

  echo "Создаю пользователя: ${username}, группа: ${group}"

  openssl genrsa -out "${USERS_DIR}/${username}.key" 2048

  openssl req -new \
    -key "${USERS_DIR}/${username}.key" \
    -out "${USERS_DIR}/${username}.csr" \
    -subj "/CN=${username}/O=${group}"

  openssl x509 -req \
    -in "${USERS_DIR}/${username}.csr" \
    -CA "${MINIKUBE_CA}" \
    -CAkey "${MINIKUBE_CA_KEY}" \
    -CAcreateserial \
    -out "${USERS_DIR}/${username}.crt" \
    -days 365

  kubectl config set-credentials "${username}" \
    --client-certificate="${USERS_DIR}/${username}.crt" \
    --client-key="${USERS_DIR}/${username}.key"

  kubectl config set-context "${username}@minikube" \
    --cluster=minikube \
    --user="${username}"

  echo "Готово: context ${username}@minikube"
  echo
}

create_user "manager-viewer" "propdev:readers"
create_user "developer-user" "propdev:developers"
create_user "devops-user" "propdev:ops"
create_user "security-user" "propdev:security"
create_user "bi-user" "propdev:data-readers"

echo "Пользователи созданы."
echo "Проверить контексты можно командой:"
echo "kubectl config get-contexts"