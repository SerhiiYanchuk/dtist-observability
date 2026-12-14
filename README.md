# dtist-observability

Навчальний проєкт з дисципліни «Тенденції розвитку інформаційних систем і технологій»:

- **КП3** – централізоване логування: ASP.NET Core API → Fluentd → Elasticsearch → Kibana (EFK);
- **КП4** – моніторинг: Prometheus + Grafana (буде додано).

## Структура

| Шлях | Призначення |
|---|---|
| `docker-compose.yml` | EFK-стек: Elasticsearch 8.19, Fluentd, Kibana 8.19 |
| `fluentd/Dockerfile` | образ Fluentd з плагіном `fluent-plugin-elasticsearch` |
| `fluentd/conf/fluent.conf` | джерело HTTP :8080, фільтри, вивід в Elasticsearch |
| `src/DtistApi/` | Web API на .NET 10 з Serilog (Console + HTTP → Fluentd) |
| `scripts/generate-traffic.ps1` | генерує запити: успішні, 400, 404, 500 |
| `requests.http` | ручні запити для VS Code / Rider |

## Запуск

```powershell
docker compose up -d --build          # стек; перший запуск 2–5 хв
docker compose ps                     # elasticsearch: healthy
dotnet run --project src/DtistApi     # API на http://localhost:5080
.\scripts\generate-traffic.ps1        # в іншому терміналі
```

Замість `dotnet run` можна відкрити `dtist-observability.slnx` у Visual Studio і запустити F5 (профіль `DtistApi`, той самий порт 5080).

Kibana: http://localhost:5601 → Stack Management → Data Views → `dtist-logs-*` (поле часу `@timestamp`) → Discover.

Приклади фільтрів (KQL):

```
Level : "Error"
Properties.StatusCode >= 400
Properties.TaskId : 1
```

Зупинка: `docker compose down` (дані Elasticsearch зберігаються) або `docker compose down -v` (з видаленням даних).

## Як це працює

1. Serilog накопичує події і кожні ~2 с відправляє їх JSON-масивом на `http://localhost:8080/dtist.api`.
2. Fluentd (`in_http`) приймає пакет; шлях URL стає тегом `dtist.api`, поле `Timestamp` – часом події.
3. Фільтр `grep` відкидає записи про `/health`, `record_transformer` додає поля `service`, `environment`, `fluentd_host`.
4. `out_elasticsearch` пише в щоденні індекси `dtist-logs-YYYY.MM.DD`.
5. Kibana показує та фільтрує записи.
