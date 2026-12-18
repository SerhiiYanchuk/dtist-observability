# dtist-observability

Навчальний проєкт з дисципліни «Тенденції розвитку інформаційних систем і технологій»:

- **КП3** – централізоване логування: ASP.NET Core API → Fluentd → Elasticsearch → Kibana (EFK);
- **КП4** – моніторинг: API (`/metrics`) ← Prometheus → Grafana.

## Структура

| Шлях | Призначення |
|---|---|
| `docker-compose.yml` | EFK-стек: Elasticsearch 8.19, Fluentd, Kibana 8.19 |
| `fluentd/Dockerfile` | образ Fluentd з плагіном `fluent-plugin-elasticsearch` |
| `fluentd/conf/fluent.conf` | джерело HTTP :8080, фільтри, вивід в Elasticsearch |
| `monitoring/docker-compose.yml` | стек моніторингу: Prometheus 3.17, Grafana 13.3 |
| `monitoring/prometheus/prometheus.yml` | що і як часто збирає Prometheus |
| `monitoring/grafana/` | provisioning: джерело даних Prometheus і дашборд `DtistApi` |
| `src/DtistApi/` | Web API на .NET 10: Serilog (логи) + prometheus-net (метрики на :9091) |
| `scripts/generate-traffic.ps1` | генерує запити: успішні, 400, 404, 500 |
| `src/DtistApi/Dockerfile`, `docker-compose.app.yml` | API в контейнері (для сервера AWS) |
| `scripts/deploy.sh` | на сервері запускає обидва стеки й API |
| `scripts/update.sh` | на сервері щохвилини: якщо в `main` новий коміт – `git reset` + `deploy.sh` |
| `terraform/` | EC2 + Security Group в AWS і деплой проєкту на сервер |
| `.github/workflows/terraform.yml` | пайплайн Terraform: plan / apply / destroy (вручну) |
| `.github/workflows/traffic.yml` | генерація трафіку на сервер з GitHub (вручну) |
| `requests.http` | ручні запити для VS Code / Rider |

## Запуск застосунку

```powershell
dotnet run --project src/DtistApi     # API: http://localhost:5080, метрики: http://localhost:9091/metrics
.\scripts\generate-traffic.ps1        # в іншому терміналі; для графіків: -Rounds 120 -DelayMs 1000
```

Замість `dotnet run` можна відкрити `dtist-observability.slnx` у Visual Studio і запустити F5 (профіль `DtistApi`, ті самі порти).

Стеки логування і моніторингу незалежні: можна запускати будь-який з них або обидва.

## Логування (КП3)

```powershell
docker compose up -d --build          # перший запуск 2–5 хв
docker compose ps                     # elasticsearch: healthy
```

Kibana: http://localhost:5601 → Stack Management → Data Views → `dtist-logs-*` (поле часу `@timestamp`) → Discover.

Приклади фільтрів (KQL):

```
Level : "Error"
Properties.StatusCode >= 400
Properties.TaskId : 1
```

Зупинка: `docker compose down` (дані Elasticsearch зберігаються) або `docker compose down -v` (з видаленням даних).

Як це працює:

1. Serilog накопичує події і кожні ~2 с відправляє їх JSON-масивом на `http://localhost:8080/dtist.api`.
2. Fluentd (`in_http`) приймає пакет; шлях URL стає тегом `dtist.api`, поле `Timestamp` – часом події.
3. Фільтр `grep` відкидає записи про `/health`, `record_transformer` додає поля `service`, `environment`, `fluentd_host`.
4. `out_elasticsearch` пише в щоденні індекси `dtist-logs-YYYY.MM.DD`.
5. Kibana показує та фільтрує записи.

## Моніторинг (КП4)

```powershell
docker compose -f monitoring/docker-compose.yml up -d
```

| Сервіс | Адреса |
|---|---|
| Метрики застосунку | http://localhost:9091/metrics |
| Prometheus | http://localhost:9090 (Status → Targets: `dtist-api` UP) |
| Grafana | http://localhost:3000 (admin / admin) → Dashboards → DTIST → DtistApi |

Метрики застосунку:

| Метрика | Тип | Джерело |
|---|---|---|
| `http_requests_received_total{code,method,endpoint}` | counter | `UseHttpMetrics()` |
| `http_request_duration_seconds` | histogram | `UseHttpMetrics()` |
| `process_cpu_seconds_total`, `process_working_set_bytes`, `dotnet_collection_count_total` | counter / gauge | prometheus-net (стандартні) |
| `dtist_tasks_created_total`, `dtist_tasks_deleted_total` | counter | `AppMetrics.cs` |
| `dtist_validation_errors_total{reason}` | counter | `AppMetrics.cs` |
| `dtist_tasks_current` | gauge | `AppMetrics.cs` |
| `dtist_task_title_length` | histogram | `AppMetrics.cs` |

Зупинка: `docker compose -f monitoring/docker-compose.yml down` (або `down -v` з видаленням даних).


## Розгортання в AWS (Terraform + GitHub Actions)

На одному EC2 (`m7i-flex.large`, 2 vCPU, 8 ГБ RAM, Free Tier eligible, Ubuntu) запускаються обидва стеки й API.
API працює в контейнері з `network_mode: host`, тому для нього все виглядає так само, як локально:
логи йдуть на `localhost:8080`, Prometheus збирає `host.docker.internal:9091`.

Pull-модель, як у КП2 (там образ оновлював watchtower):

1. GitHub Actions запускає Terraform: Security Group (порти 22, 5080, 9091, 9090, 3000, 5601 – лише з `allowed_cidrs`) та EC2 з диском 30 ГБ.
2. При першому завантаженні сервер виконує `user-data.sh.tftpl`: ставить Docker і git, `vm.max_map_count`
   для Elasticsearch, swap, клонує цей репозиторій у `/opt/dtist-observability` і запускає `scripts/deploy.sh`:
   `docker compose up` для EFK і моніторингу, потім `docker compose -f docker-compose.app.yml up --build` –
   Docker на сервері збирає API з `src/DtistApi/Dockerfile` (образ .NET SDK) і запускає його.
3. systemd-таймер `dtist-update` щохвилини запускає `scripts/update.sh`: новий коміт у `main` → `git reset` + `deploy.sh`.
   Сервер не перестворюється, дані Elasticsearch / Prometheus / Grafana зберігаються.

### Пайплайн

Налаштування репозиторію (Settings → Secrets and variables → Actions):

| Назва | Тип | Значення |
|---|---|---|
| `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` | secret | ключі IAM-користувача |
| `ALLOWED_CIDRS` | variable | `["x.x.x.x/32"]` – ваші IP (можна кілька) |

Пайплайн запускається лише вручну: Actions → Terraform → Run workflow → `plan` / `apply` / `destroy`.
Зміни застосунку після push у `main` сервер підтягує сам (~1 хв), пайплайн для цього не потрібен.

Адреси сторінок – у Summary запуску (`terraform output`). Перший деплой на сервері триває ще 5–10 хв після
завершення пайплайну. Якщо змінилась IP-адреса, оновити змінну `ALLOWED_CIDRS` і запустити `apply` вручну
(зміниться лише Security Group).

Хід деплою на сервері (SSH: `terraform output ssh_command`):

```bash
sudo tail -f /var/log/cloud-init-output.log   # перший запуск
journalctl -u dtist-update -f                 # оновлення після нових комітів
```

Генерація трафіку – вручну з GitHub: Actions → Generate traffic → Run workflow (`rounds`, `delay_ms`).
Пайплайн знаходить сервер за тегом `Name`, тимчасово відкриває порт 5080 для IP раннера, запускає
`scripts/generate-traffic.ps1` і закриває порт. Або з власного комп'ютера (з кореня репозиторію):

```powershell
.\scripts\generate-traffic.ps1 -BaseUrl http://<public_ip>:5080 -Rounds 120 -DelayMs 1000
```

Те саме можна запустити локально: `cd terraform`, `terraform.tfvars` з `terraform.tfvars.example`,
`terraform init '-backend-config=backend.hcl'`, `terraform apply` (стан спільний – у S3).
Сервер клонує репозиторій з GitHub, тому зміни мають бути запушені.

Після здачі: Run workflow → `destroy`, щоб сервер не витрачав кредити Free Tier.
