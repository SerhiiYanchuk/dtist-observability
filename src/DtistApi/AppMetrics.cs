using Prometheus;

namespace DtistApi;

// Business metrics exposed on /metrics (port 9091).
// HTTP, process and .NET runtime metrics are collected by prometheus-net automatically.
public static class AppMetrics
{
    // Counter: only goes up (Prometheus handles restarts in rate()/increase())
    public static readonly Counter TasksCreated = Metrics.CreateCounter(
        "dtist_tasks_created_total", "Number of created tasks");

    public static readonly Counter TasksDeleted = Metrics.CreateCounter(
        "dtist_tasks_deleted_total", "Number of deleted tasks");

    public static readonly Counter ValidationErrors = Metrics.CreateCounter(
        "dtist_validation_errors_total", "Number of rejected requests", "reason");

    // Gauge: current value that can go up and down
    public static readonly Gauge TasksCurrent = Metrics.CreateGauge(
        "dtist_tasks_current", "Number of tasks currently stored");

    // Histogram: distribution of values in buckets
    public static readonly Histogram TaskTitleLength = Metrics.CreateHistogram(
        "dtist_task_title_length", "Length of task titles in characters",
        new HistogramConfiguration { Buckets = [5, 10, 20, 40, 80] });
}
