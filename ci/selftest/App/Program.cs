using Dapr.Workflow;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddDaprWorkflow(options =>
{
    options.RegisterWorkflow<HelloWorkflow>();
    options.RegisterActivity<SayHelloActivity>();
});

var app = builder.Build();
app.MapGet("/healthz", () => "ok");
app.Run();

public class HelloWorkflow : Workflow<string, string>
{
    public override async Task<string> RunAsync(WorkflowContext context, string name)
        => await context.CallActivityAsync<string>(nameof(SayHelloActivity), name);
}

public class SayHelloActivity : WorkflowActivity<string, string>
{
    public override Task<string> RunAsync(WorkflowActivityContext context, string name)
        => Task.FromResult($"Hello, {name}!");
}
