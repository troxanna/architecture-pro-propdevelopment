# Аудит активности пользователей и обнаружение инцидентов

Для выполнения задания используется kind вместо Minikube.

Причина: в Minikube на локальной машине возникли проблемы с подключением audit-policy.yaml к kube-apiserver. В kind audit policy и audit log можно стабильно примонтировать при создании кластера через kind-config.yaml

## Запуск кластера

Создать кластер:

```bash
kind create cluster --config kind-config.yaml
```

Проверить, что кластер работает:

```bash
kubectl get nodes
kubectl get pods -A
```

Проверить, что audit-параметры подключились к `kube-apiserver`:

```bash
kubectl -n kube-system get pod -l component=kube-apiserver -o yaml | grep audit
```

Проверить, что `audit.log` заполняется:

```bash
kubectl get pods -A
tail -n 10 audit.log
```

## 4. Запуск симуляции инцидента

Сделать скрипт исполняемым:

```bash
chmod +x simulate-incident.sh
```

Запустить симуляцию:

```bash
./simulate-incident.sh
```

Скрипт выполняет подозрительные действия:

* обращение к `secrets` от имени service account;
* создание privileged pod;
* выполнение `kubectl exec` в pod из `kube-system`;
* попытку удаления audit policy;
* создание `RoleBinding` с ролью `cluster-admin`.

## 5. Извлечение подозрительных событий

Сделать скрипт фильтрации исполняемым:

```bash
chmod +x extract-audit-events.py
```

Запустить анализ audit log:

```bash
./extract-audit-events.py
```

После запуска должен появиться файл:

```text
audit-extract.json
```

Он содержит выжимку подозрительных событий из `audit.log`.

## 6. Ручная проверка событий

Проверка доступа к secrets:

```bash
jq 'select(.objectRef.resource=="secrets" and .verb=="get")' audit.log
```

Проверка `kubectl exec`:

```bash
jq 'select(.verb=="create" and .objectRef.subresource=="exec")' audit.log
```

Проверка privileged pod:

```bash
jq 'select(.objectRef.resource=="pods" and .requestObject.spec.containers[].securityContext.privileged==true)' audit.log
```

Проверка событий, связанных с audit policy:

```bash
grep -i 'audit-policy' audit.log
```

Проверка создания `RoleBinding`:

```bash
jq 'select(.objectRef.resource=="rolebindings" and .verb=="create")' audit.log
```

## 7. Отчёт

Файл `analysis.md` содержит краткий отчёт по найденным событиям:

* кто инициировал действие;
* где произошло событие;
* почему событие подозрительное;
* какие действия можно считать компрометацией кластера;
* какие ошибки есть в RBAC-политике.

## 8. Очистка

Удалить kind-кластер:

```bash
kind delete cluster --name audit-cluster
```

