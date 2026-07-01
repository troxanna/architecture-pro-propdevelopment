# Разграничение сетевого трафика в Kubernetes с помощью NetworkPolicy

## Цель

Развернуть 4 сервиса в одном namespace и настроить сетевые политики так, чтобы трафик был разрешён только между связанными парами:

| Источник | Назначение | Доступ |
| --- | --- | --- |
| `front-end` | `back-end-api` | Разрешён |
| `back-end-api` | `front-end` | Разрешён |
| `admin-front-end` | `admin-back-end-api` | Разрешён |
| `admin-back-end-api` | `admin-front-end` | Разрешён |
| `front-end` | `admin-back-end-api` | Запрещён |
| `admin-front-end` | `back-end-api` | Запрещён |
| pod без роли | любой API-сервис | Запрещён |


## Подготовка namespace

```bash
kubectl create namespace task5
kubectl config set-context --current --namespace=task5
```

## Создание сервисов

```bash
kubectl run front-end-app \
  --image=nginx \
  --labels role=front-end \
  --expose \
  --port 80

kubectl run back-end-api-app \
  --image=nginx \
  --labels role=back-end-api \
  --expose \
  --port 80

kubectl run admin-front-end-app \
  --image=nginx \
  --labels role=admin-front-end \
  --expose \
  --port 80

kubectl run admin-back-end-api-app \
  --image=nginx \
  --labels role=admin-back-end-api \
  --expose \
  --port 80
```

Проверить:

```bash
kubectl get pods --show-labels
kubectl get svc
```

## Применение сетевых политик

```bash
kubectl apply -f network_policy.yaml
```

Проверить:

```bash
kubectl get networkpolicy
```

## Проверка разрешённого трафика

### `front-end` → `back-end-api`

```bash
kubectl run test-front-end \
  --rm -i -t \
  --image=alpine \
  --labels role=front-end \
  -- sh
```

Внутри pod:

```sh
wget -qO- --timeout=2 http://back-end-api-app
```

Ожидаемый результат: HTML-страница Nginx.

### `admin-front-end` → `admin-back-end-api`

```bash
kubectl run test-admin-front-end \
  --rm -i -t \
  --image=alpine \
  --labels role=admin-front-end \
  -- sh
```

Внутри pod:

```sh
wget -qO- --timeout=2 http://admin-back-end-api-app
```

Ожидаемый результат: HTML-страница Nginx.

## Проверка запрещённого трафика

### `front-end` → `admin-back-end-api`

```bash
kubectl run test-front-end \
  --rm -i -t \
  --image=alpine \
  --labels role=front-end \
  -- sh
```

Внутри pod:

```sh
wget -qO- --timeout=2 http://admin-back-end-api-app
```

Ожидаемый результат: timeout или ошибка.

### `admin-front-end` → `back-end-api`

```bash
kubectl run test-admin-front-end \
  --rm -i -t \
  --image=alpine \
  --labels role=admin-front-end \
  -- sh
```

Внутри pod:

```sh
wget -qO- --timeout=2 http://back-end-api-app
```

Ожидаемый результат: timeout или ошибка.

## Важно

NetworkPolicy работает только если CNI-плагин поддерживает сетевые политики.

Если запрещённый трафик всё равно проходит, нужно пересоздать Minikube с Calico:

```bash
minikube delete
minikube start --driver=docker --cni=calico
```

## Очистка

```bash
kubectl delete namespace task5
```


