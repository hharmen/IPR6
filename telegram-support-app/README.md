# telegram-support-app

Тут лежит только приложение: backend и frontend. Базы данных тут нет, она в отдельной папке
telegram-support-infra. Приложение узнаёт про базу только через строку DATABASE_URL, которая
лежит в Secret.

## Что внутри

```text
k8s/
  kustomization/
    base/                 Deployment и Service для backend и frontend, ConfigMap
    overlays/dev/         namespace telegram-demo, короткое имя базы, 1 реплика
    overlays/prod/        namespace telegram-prod, полное имя базы, 2 реплики
  helm/telegram-support-app/
    values.yaml, values-dev.yaml, values-prod.yaml
    templates/            те же объекты но в виде шаблонов Helm
```

В папках kustomization и helm нет файлов с базой данных, это специально, так требует лаба.

## Про подключение к базе

DATABASE_URL берётся из данных инфраструктуры:

- dev (тот же namespace): postgresql://support_bot:...@postgres-0.postgres:5432/support_bot
- prod (другой namespace): postgresql://support_bot:...@postgres-0.postgres.telegram-demo.svc.cluster.local:5432/support_bot

## Про образы

Backend и frontend используют публичный образ traefik/whoami. Он сам качается из интернета
и отвечает 200 на проверку здоровья. Это заглушка, потому что свои образы из лабы №4 пропали.
Если нужен реальный сервис, достаточно поменять image в values или в манифесте, остальное
останется как есть.

## Как посмотреть что получится (без установки)

```bash
kubectl kustomize k8s/kustomization/overlays/dev

helm template telegram-app ./k8s/helm/telegram-support-app \
  --namespace telegram-demo \
  -f ./k8s/helm/telegram-support-app/values-dev.yaml
```

## Как запустить

Через Kustomize:

```bash
kubectl apply -k k8s/kustomization/overlays/dev
```

Через Helm:

```bash
helm upgrade --install telegram-app ./k8s/helm/telegram-support-app \
  --namespace telegram-demo --create-namespace \
  -f ./k8s/helm/telegram-support-app/values-dev.yaml
```

## Проверка

```bash
kubectl get pods -n telegram-demo

kubectl port-forward -n telegram-demo svc/backend 8080:8080
# открыть http://localhost:8080 , приходит ответ 200

kubectl port-forward -n telegram-demo svc/frontend 8000:80
# открыть http://localhost:8000 , frontend открывается
```
