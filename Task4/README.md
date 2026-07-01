# Инструкция по тестированию RBAC-скриптов в Minikube

## 1. Подготовить Minikube

Проверьте, что установлены `kubectl` и `minikube`:

```bash
kubectl version --client
minikube version
```

Запустите пустой Minikube:

```bash
minikube start --driver=docker --kubernetes-version=v1.34.0
```

Проверьте, что кластер доступен:

```bash
kubectl cluster-info
kubectl get nodes
```

Ожидаемый результат: должен отображаться один node Minikube в статусе `Ready`.

---

## 2. Подготовить файлы скриптов

Выдайте скриптам права на выполнение:

```bash
chmod +x create_users.sh
chmod +x create_roles.sh
chmod +x bind_users_to_roles.sh
```

---

## 3. Создать пользователей

Запустите скрипт создания пользователей:

```bash
./create_users.sh
```

Скрипт должен создать пользователей и добавить для них контексты в `kubectl`.

Проверьте, что контексты появились:

```bash
kubectl config get-contexts
```

Ожидаемые контексты:

```text
manager-viewer@minikube
developer-user@minikube
devops-user@minikube
security-user@minikube
bi-user@minikube
```

---

## 4. Создать роли и namespace

Запустите скрипт создания ролей:

```bash
./create_roles.sh
```

Проверьте, что namespace созданы:

```bash
kubectl get namespaces
```

Ожидаемые namespace:

```text
client-services
tenant-services
finance-services
data-services
platform-services
```

Проверьте, что роли созданы:

```bash
kubectl get clusterroles | grep propdev
kubectl get roles -A | grep propdev
```

Ожидаемые роли:

```text
propdev-viewer
propdev-app-editor
propdev-cluster-operator
propdev-security-auditor
propdev-data-viewer
```

---

## 5. Связать пользователей с ролями

Запустите скрипт создания `RoleBinding` и `ClusterRoleBinding`:

```bash
./bind_users_to_roles.sh
```

Проверьте, что bindings созданы:

```bash
kubectl get clusterrolebindings | grep propdev
kubectl get rolebindings -A | grep propdev
```

Ожидаемые bindings:

```text
propdev-readers-binding
propdev-developers-binding
propdev-ops-binding
propdev-security-binding
propdev-data-readers-binding
```

---

## 6. Проверить права через `kubectl auth can-i`

### 6.1. Проверка роли `propdev-viewer`

Пользователь `manager-viewer` должен иметь право просматривать ресурсы:

```bash
kubectl --context=manager-viewer@minikube auth can-i list pods
```

Ожидаемый результат:

```text
yes
```

Пользователь `manager-viewer` не должен иметь доступ к секретам:

```bash
kubectl --context=manager-viewer@minikube auth can-i get secrets
```

Ожидаемый результат:

```text
no
```

Пользователь `manager-viewer` не должен создавать deployment:

```bash
kubectl --context=manager-viewer@minikube auth can-i create deployments -n tenant-services
```

Ожидаемый результат:

```text
no
```

---

### 6.2. Проверка роли `propdev-app-editor`

Пользователь `developer-user` должен управлять прикладными ресурсами в разрешённых namespace:

```bash
kubectl --context=developer-user@minikube auth can-i create deployments -n tenant-services
```

Ожидаемый результат:

```text
yes
```

```bash
kubectl --context=developer-user@minikube auth can-i update deployments -n client-services
```

Ожидаемый результат:

```text
yes
```

Пользователь `developer-user` не должен иметь доступ к секретам:

```bash
kubectl --context=developer-user@minikube auth can-i get secrets -n tenant-services
```

Ожидаемый результат:

```text
no
```

Пользователь `developer-user` не должен управлять ресурсами в чужом namespace:

```bash
kubectl --context=developer-user@minikube auth can-i create deployments -n finance-services
```

Ожидаемый результат:

```text
no
```

---

### 6.3. Проверка роли `propdev-cluster-operator`

Пользователь `devops-user` должен уметь настраивать кластер:

```bash
kubectl --context=devops-user@minikube auth can-i create namespaces
```

Ожидаемый результат:

```text
yes
```

```bash
kubectl --context=devops-user@minikube auth can-i create rolebindings -n tenant-services
```

Ожидаемый результат:

```text
yes
```

По выбранной модели `devops-user` не должен читать секреты:

```bash
kubectl --context=devops-user@minikube auth can-i get secrets -n tenant-services
```

Ожидаемый результат:

```text
no
```

---

### 6.4. Проверка роли `propdev-security-auditor`

Пользователь `security-user` должен иметь привилегированный доступ на чтение, включая secrets:

```bash
kubectl --context=security-user@minikube auth can-i get secrets -n tenant-services
```

Ожидаемый результат:

```text
yes
```

Пользователь `security-user` должен видеть RBAC-настройки:

```bash
kubectl --context=security-user@minikube auth can-i list clusterroles
```

Ожидаемый результат:

```text
yes
```

Пользователь `security-user` не должен изменять ресурсы:

```bash
kubectl --context=security-user@minikube auth can-i delete deployments -n tenant-services
```

Ожидаемый результат:

```text
no
```

---

### 6.5. Проверка роли `propdev-data-viewer`

Пользователь `bi-user` должен смотреть ресурсы в `data-services`:

```bash
kubectl --context=bi-user@minikube auth can-i list pods -n data-services
```

Ожидаемый результат:

```text
yes
```

Пользователь `bi-user` не должен смотреть ресурсы в других namespace:

```bash
kubectl --context=bi-user@minikube auth can-i list pods -n tenant-services
```

Ожидаемый результат:

```text
no
```

Пользователь `bi-user` не должен иметь доступ к secrets:

```bash
kubectl --context=bi-user@minikube auth can-i get secrets -n data-services
```

Ожидаемый результат:

```text
no
```

---

## 7. Проверить права через реальные команды

### Проверка viewer

Пользователь `manager-viewer` может смотреть pods:

```bash
kubectl --context=manager-viewer@minikube get pods -A
```

Но не может смотреть secrets:

```bash
kubectl --context=manager-viewer@minikube get secrets -A
```

Ожидаемый результат: ошибка доступа `Forbidden`.

---

### Проверка security auditor

Пользователь `security-user` может смотреть secrets:

```bash
kubectl --context=security-user@minikube get secrets -A
```

---

### Проверка developer

Пользователь `developer-user` может создать тестовый deployment в разрешённом namespace:

```bash
kubectl --context=developer-user@minikube create deployment test-nginx \
  --image=nginx \
  -n tenant-services
```

Проверить deployment:

```bash
kubectl --context=developer-user@minikube get deployments -n tenant-services
```

Удалить тестовый deployment:

```bash
kubectl --context=developer-user@minikube delete deployment test-nginx -n tenant-services
```

---

## 8. Что должно подтвердиться после тестирования

После выполнения проверок должно быть видно, что:

1. `propdev:readers` могут только просматривать ресурсы.
2. `propdev:developers` могут управлять приложениями только в разрешённых namespace.
3. `propdev:ops` могут настраивать кластер, но не имеют доступа к secrets.
4. `propdev:security` имеет привилегированный read-only доступ, включая secrets.
5. `propdev:data-readers` имеет доступ только к namespace `data-services`.
6. Доступ разграничен по организационной структуре PropDevelopment.

---

## 9. Очистка после тестирования

Удалить созданные namespace:

```bash
kubectl delete ns client-services tenant-services finance-services data-services platform-services
```

Удалить cluster roles:

```bash
kubectl delete clusterrole propdev-viewer
kubectl delete clusterrole propdev-cluster-operator
kubectl delete clusterrole propdev-security-auditor
```

Удалить cluster role bindings:

```bash
kubectl delete clusterrolebinding propdev-readers-binding
kubectl delete clusterrolebinding propdev-ops-binding
kubectl delete clusterrolebinding propdev-security-binding
```

Удалить Minikube полностью:

```bash
minikube delete
```
