# Лабораторная работа №6. Kustomize и Helm

## Оганнисян Айк Арменович М8О-101БВ-25

## Что нужно было сделать

Разделить приложение и базу данных на две части (как делают в реальной разработке).
Базу данных (PostgreSQL) вынести отдельно, а приложение (backend и frontend) описать
без базы. И то и другое надо было сделать двумя способами: через Kustomize и через Helm,
для двух окружений dev и prod.

## Структура проекта

```text
telegram-support-infra/        тут только база данных PostgreSQL
  k8s/helm/postgres-infra/     Helm чарт базы (values-dev и values-prod)
  k8s/kustomization/           Kustomize: base и overlays/dev, overlays/prod
  README.md                    как подключаться к базе и как деплоить

telegram-support-app/          тут только приложение, базы нет
  k8s/kustomization/           Kustomize: base и overlays/dev, overlays/prod
  k8s/helm/telegram-support-app/   Helm чарт приложения
  README.md
```

В папках приложения нет ни одного файла с базой данных. Приложение узнаёт про базу
только через строку подключения DATABASE_URL, которая лежит в Secret.

## Как я это сделал

База данных сделана через StatefulSet, чтобы у пода было постоянное имя postgres-0.
К нему подключен Headless Service (clusterIP: None), он даёт постоянное DNS имя.
Данные хранятся в PVC через volumeClaimTemplates.

Имя для подключения получается такое: postgres-0.postgres внутри одного namespace,
либо полное postgres-0.postgres.telegram-demo.svc.cluster.local если приложение в
другом namespace.

В dev приложение и база лежат в одном namespace telegram-demo, поэтому в DATABASE_URL
короткое имя. В prod приложение в telegram-prod, а база в telegram-demo, поэтому там
полное имя (FQDN). Это и есть пример контракта между приложением и базой.

Пароли в git я не клал, в dev стоит тестовый пароль, в prod заглушка которую надо
подставить из CI.

Вместо своих образов backend и frontend я взял публичный образ traefik/whoami.
Он сам качается из интернета и отвечает 200 на проверку здоровья. Это нужно потому что
лаба №4 у меня пропала (умер гитлаб универа), а собственных образов нет. На структуру
Kustomize и Helm это никак не влияет, всё работает так же.

## Как запускал

Сначала база, потом приложение.

```bash
kubectl get storageclass

# база (Kustomize)
kubectl create namespace telegram-demo
kubectl apply -k telegram-support-infra/k8s/kustomization/overlays/dev
kubectl get pods,pvc -n telegram-demo -l app=postgres

# приложение (Kustomize)
kubectl apply -k telegram-support-app/k8s/kustomization/overlays/dev
kubectl get pods -n telegram-demo
```

Helm вариант работает так же:

```bash
helm upgrade --install telegram-support-db ./telegram-support-infra/k8s/helm/postgres-infra \
  -n telegram-demo --create-namespace -f .../values-dev.yaml
helm upgrade --install telegram-app ./telegram-support-app/k8s/helm/telegram-support-app \
  -n telegram-demo --create-namespace -f .../values-dev.yaml
```

## Проверка

```bash
kubectl get pods,pvc -n telegram-demo

kubectl port-forward -n telegram-demo svc/backend 8080:8080
# открыть http://localhost:8080 , приходит ответ 200

kubectl port-forward -n telegram-demo svc/frontend 8000:80
# открыть http://localhost:8000 , frontend открывается
```

## Результаты (скриншоты)

1. Все поды запущены, база и приложение работают. Поды postgres-0, backend, frontend
в статусе Running 1/1. PVC data-postgres-0 в статусе Bound.

![поды и pvc](screenshots/01-get-pods-pvc.png)

2. Backend отвечает. Зашёл на localhost:8080, пришёл ответ от пода backend.

![backend](screenshots/02-backend-health.png)

3. Frontend открывается. Зашёл на localhost:8000, пришёл ответ от пода frontend.

![frontend](screenshots/03-frontend.png)

## Разница между Kustomize и Helm

Kustomize: есть одна общая папка base, а окружения dev и prod это надстройки сверху
с патчами. Своего языка шаблонов нет, просто меняем кусочки YAML. Секреты делаются
через secretGenerator.

Helm: есть шаблоны, а окружения это разные файлы values. Установка идёт как релиз,
можно делать helm upgrade, helm rollback, helm uninstall. Параметры можно передавать
через --set.

В итоге оба способа дают одинаковый результат, просто по-разному. В лабе надо было
попробовать оба, что я и сделал.

## Вывод

Научился разделять приложение и базу данных. Понял зачем нужен StatefulSet и Headless
Service для базы. Попробовал описать одно и то же приложение через Kustomize и через Helm
для двух окружений. Самое полезное это сам подход когда база живёт отдельно от приложения,
а приложение подключается к ней по простому контракту через DATABASE_URL.
