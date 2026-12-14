using DtistApi;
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
        queueLimitBytes: null));

builder.Services.AddSingleton<TaskStore>();
builder.Services.AddProblemDetails();

var app = builder.Build();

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
