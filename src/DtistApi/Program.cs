using DtistApi;
using Prometheus;
using Serilog;

var builder = WebApplication.CreateBuilder(args);

// Serilog: console for local viewing + HTTP sink that sends batches to Fluentd
builder.Services.AddSerilog((services, logger) => logger
    .ReadFrom.Configuration(builder.Configuration)
    .Enrich.FromLogContext()
    .Enrich.WithProperty("Application", "dtist-api")
    .WriteTo.Console()
    .WriteTo.Http(
        requestUri: builder.Configuration["Fluentd:Url"]!,
        queueLimitBytes: 50_000_000));   // bounded queue: app keeps working without EFK

// Prometheus: separate HTTP server for /metrics on its own port (9091)
builder.Services.AddMetricServer(options =>
    options.Port = builder.Configuration.GetValue("Metrics:Port", (ushort)9091));

builder.Services.AddSingleton<TaskStore>();
builder.Services.AddProblemDetails();

var app = builder.Build();

// HTTP metrics: request count, duration histogram, requests in progress.
// Registered before the exception handler so that failed requests are counted as 500.
app.UseRouting();
app.UseHttpMetrics();

// Unhandled exceptions -> 500 + one Error log entry with the stack trace
app.UseExceptionHandler();

// One summary log entry per request: method, path, status code, elapsed time
app.UseSerilogRequestLogging();

app.MapGet("/health", () => Results.Ok("healthy"));
app.MapTaskEndpoints();

// Test endpoint to produce an Error with an exception
app.MapGet("/api/fail", () =>
{
    throw new InvalidOperationException("Simulated failure for the logging lab");
});

app.Logger.LogInformation("dtist-api started");
app.Run();
