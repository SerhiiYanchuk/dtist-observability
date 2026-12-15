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
