# Аудит и соответствие политике безопасности контейнеров

## Цель задания

В рамках задания настраивается контроль безопасной конфигурации pod в Kubernetes.

Необходимо проверить, что в namespace `audit-zone` запрещены небезопасные конфигурации:

- запуск privileged-контейнеров;
- использование `hostPath`;
- запуск контейнера от root;
- отсутствие `runAsNonRoot: true`;
- отсутствие `readOnlyRootFilesystem: true`.

Для контроля используются:

- PodSecurity Admission с уровнем `restricted`;
- OPA Gatekeeper;
- audit policy для фиксации событий, связанных с pod и политиками безопасности.

---

## Структура файлов

```text
Task7/
├── 01-create-namespace.yaml
├── insecure-manifests/
│   ├── 01-privileged-pod.yaml
│   ├── 02-hostpath-pod.yaml
│   └── 03-root-user-pod.yaml
├── secure-manifests/
│   ├── 01-secure.yaml
│   ├── 02-secure.yaml
│   └── 03-secure.yaml
├── gatekeeper/
│   ├── constraint-templates/
│   │   ├── privileged.yaml
│   │   ├── hostpath.yaml
│   │   └── runasnonroot.yaml
│   └── constraints/
│       ├── privileged.yaml
│       ├── hostpath.yaml
│       └── runasnonroot.yaml
├── verify/
│   ├── verify-admission.sh
│   └── validate-security.sh
├── audit-policy.yaml
└── README_FOR_REVIEWER.md
````

---

## 1. Создание namespace с PodSecurity restricted

Создайте namespace:

```bash
kubectl apply -f 01-create-namespace.yaml
```

Проверьте labels namespace:

```bash
kubectl get ns audit-zone --show-labels
```

Ожидаемый результат: namespace `audit-zone` должен иметь labels:

```text
pod-security.kubernetes.io/enforce=restricted
pod-security.kubernetes.io/audit=restricted
pod-security.kubernetes.io/warn=restricted
```

---

## 2. Проверка небезопасных манифестов

Примените небезопасные манифесты:

```bash
kubectl apply -f insecure-manifests/
```

Ожидаемый результат: pod должны быть отклонены admission controller.

Проверяются три нарушения:

| Файл                     | Нарушение                                  |
| ------------------------ | ------------------------------------------ |
| `01-privileged-pod.yaml` | Контейнер запускается с `privileged: true` |
| `02-hostpath-pod.yaml`   | Pod использует `hostPath`                  |
| `03-root-user-pod.yaml`  | Контейнер запускается от root user / UID 0 |

---

## 3. Проверка безопасных манифестов

Примените исправленные манифесты:

```bash
kubectl apply -f secure-manifests/
```

Ожидаемый результат: pod должны пройти admission validation.

Проверить созданные pod:

```bash
kubectl get pods -n audit-zone
```

---

## 4. Установка OPA Gatekeeper

Если Gatekeeper ещё не установлен в кластере, установите его:

```bash
kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.17/deploy/gatekeeper.yaml
```

Проверьте, что Gatekeeper запущен:

```bash
kubectl get pods -n gatekeeper-system
```

Ожидаемый результат: pod Gatekeeper должны быть в статусе `Running`.

---

## 5. Применение Gatekeeper ConstraintTemplates и Constraints

Сначала примените шаблоны ограничений:

```bash
kubectl apply -f gatekeeper/constraint-templates/
```

Затем примените сами ограничения:

```bash
kubectl apply -f gatekeeper/constraints/
```

Проверьте, что объекты созданы:

```bash
kubectl get constrainttemplates
kubectl get constraints
```

---

## 6. Что проверяют политики Gatekeeper

| Политика                           | Что запрещает или требует                                                               |
| ---------------------------------- | --------------------------------------------------------------------------------------- |
| `disallow-privileged-containers`   | Запрещает `privileged: true`                                                            |
| `disallow-hostpath-volumes`        | Запрещает использование `hostPath`                                                      |
| `require-secure-container-context` | Требует `runAsNonRoot: true`, `readOnlyRootFilesystem: true` и запрещает `runAsUser: 0` |

---

## 7. Запуск проверочных скриптов

Перейдите в директорию `verify`:

```bash
cd verify
```

Выдайте права на выполнение:

```bash
chmod +x verify-admission.sh validate-security.sh
```

Запустите проверку PodSecurity Admission:

```bash
./verify-admission.sh
```

Запустите проверку Gatekeeper-политик:

```bash
./validate-security.sh
```

Ожидаемый результат:

* insecure-манифесты отклоняются;
* secure-манифесты проходят проверку;
* Gatekeeper constraints активны;
* namespace `audit-zone` имеет уровень PodSecurity `restricted`.

---

## 8. Проверка вручную

Проверить namespace:

```bash
kubectl get ns audit-zone --show-labels
```

Проверить pod:

```bash
kubectl get pods -n audit-zone
```

Проверить Gatekeeper:

```bash
kubectl get pods -n gatekeeper-system
kubectl get constrainttemplates
kubectl get constraints
```

Проверить, что privileged pod запрещается:

```bash
kubectl apply -f insecure-manifests/01-privileged-pod.yaml
```

Проверить, что hostPath pod запрещается:

```bash
kubectl apply -f insecure-manifests/02-hostpath-pod.yaml
```

Проверить, что root user pod запрещается:

```bash
kubectl apply -f insecure-manifests/03-root-user-pod.yaml
```

---

## 9. Audit policy

Файл `audit-policy.yaml` содержит правила аудита для событий, связанных с:

* созданием, изменением и удалением pod;
* созданием и изменением namespace;
* созданием и изменением Gatekeeper `ConstraintTemplate`;
* созданием и изменением Gatekeeper `Constraint`.

Эти события помогают отслеживать попытки создания небезопасных pod и изменения политик безопасности.

---

## 10. Очистка

Удалить namespace с тестовыми pod:

```bash
kubectl delete ns audit-zone
```

Удалить Gatekeeper constraints:

```bash
kubectl delete -f gatekeeper/constraints/
```

Удалить Gatekeeper constraint templates:

```bash
kubectl delete -f gatekeeper/constraint-templates/
```

Если нужно полностью удалить Gatekeeper:

```bash
kubectl delete -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.17/deploy/gatekeeper.yaml
```


