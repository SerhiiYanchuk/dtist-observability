using System.Collections.Concurrent;

namespace DtistApi;

public record TaskItem(int Id, string Title, DateTimeOffset CreatedAt);

public record CreateTaskRequest(string? Title);

// In-memory storage
public class TaskStore
{
    private readonly ConcurrentDictionary<int, TaskItem> _tasks = new();
    private int _lastId;

    public IReadOnlyCollection<TaskItem> All => _tasks.Values.OrderBy(t => t.Id).ToList();

    public TaskItem Add(string title)
    {
        var task = new TaskItem(Interlocked.Increment(ref _lastId), title, DateTimeOffset.UtcNow);
        _tasks[task.Id] = task;
        return task;
    }

    public TaskItem? Get(int id) => _tasks.GetValueOrDefault(id);

    public bool Remove(int id) => _tasks.TryRemove(id, out _);
}

public static class TaskEndpoints
{
    public static void MapTaskEndpoints(this WebApplication app)
    {
        var group = app.MapGroup("/api/tasks");

        group.MapGet("/", (TaskStore store, ILogger<TaskStore> log) =>
        {
            var tasks = store.All;
            log.LogInformation("Listed {Count} tasks", tasks.Count);
            return Results.Ok(tasks);
        });

        group.MapGet("/{id:int}", (int id, TaskStore store, ILogger<TaskStore> log) =>
        {
            var task = store.Get(id);
            if (task is null)
            {
                log.LogWarning("Task {TaskId} not found", id);
                return Results.NotFound();
            }
            return Results.Ok(task);
        });

        group.MapPost("/", (CreateTaskRequest request, TaskStore store, ILogger<TaskStore> log) =>
        {
            if (string.IsNullOrWhiteSpace(request.Title))
            {
                log.LogWarning("Validation failed: {Reason}", "Title is required");
                return Results.BadRequest(new { error = "Title is required" });
            }

            var task = store.Add(request.Title.Trim());
            log.LogInformation("Task {TaskId} created: {Title}", task.Id, task.Title);
            return Results.Created($"/api/tasks/{task.Id}", task);
        });

        group.MapDelete("/{id:int}", (int id, TaskStore store, ILogger<TaskStore> log) =>
        {
            if (!store.Remove(id))
            {
                log.LogWarning("Task {TaskId} not found", id);
                return Results.NotFound();
            }
            log.LogInformation("Task {TaskId} deleted", id);
            return Results.NoContent();
        });
    }
}
