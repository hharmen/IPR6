# telegram-support-infra

Тут лежит только база данных PostgreSQL для проекта. Приложения (backend, frontend) тут нет,
они в отдельной папке telegram-support-app. Так делают чтобы база и приложение жили отдельно
друг от друга.

## Что внутри

```text
k8s/
  helm/postgres-infra/        база через Helm (есть values-dev и values-prod)
  kustomization/
    base/                     StatefulSet и Headless Service
    overlays/dev/             namespace telegram-demo, тестовый пароль
    overlays/prod/            namespace telegram-demo, пароль из CI, больше места
```

## Как приложение подключается к базе

Приложение собирает строку DATABASE_URL из этих данных:

- хост (dev): postgres-0.postgres (если приложение в том же namespace)
- хост (prod): postgres-0.postgres.telegram-demo.svc.cluster.local (если в другом namespace)
- порт: 5432
- база: support_bot
- пользователь: support_bot
- пароль: лежит в Secret postgres-credentials

Пример строки для dev:

```
postgresql://support_bot:dev-secret-password@postgres-0.postgres:5432/support_bot
```

Почему имя такое: StatefulSet называется postgres, у него serviceName postgres, и есть
Headless Service postgres. Из-за этого у пода получается постоянное имя
postgres-0.postgres.<namespace>.svc.cluster.local

## Как запустить

Сначала проверить что есть StorageClass:

```bash
kubectl get storageclass
```

Способ 1, через Helm:

```bash
helm upgrade --install telegram-support-db ./k8s/helm/postgres-infra \
  --namespace telegram-demo --create-namespace \
  -f ./k8s/helm/postgres-infra/values-dev.yaml
```

Способ 2, через Kustomize:

```bash
kubectl create namespace telegram-demo
kubectl apply -k k8s/kustomization/overlays/dev
```

## Проверка

```bash
kubectl get pods,pvc,svc -n telegram-demo -l app=postgres
kubectl exec -n telegram-demo postgres-0 -- pg_isready -U support_bot -d support_bot
```

Под postgres-0 должен быть Running, PVC data-postgres-0 в статусе Bound, а pg_isready
должен ответить accepting connections.

## Важный момент про PVC

Если удалить StatefulSet, то PVC не удаляется сам, данные остаются. Чтобы удалить базу
полностью, PVC надо удалить руками:

```bash
kubectl delete pvc data-postgres-0 -n telegram-demo
```
