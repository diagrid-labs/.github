using CommunityToolkit.Aspire.Hosting.Dapr;

var builder = DistributedApplication.CreateBuilder(args);

// SELFTEST_BROKEN_COMPONENT=true points the sidecar at a broken component, so the
// self-test can check that aspire-run-check.sh fails when daprd can't start.
var componentsFolder = Environment.GetEnvironmentVariable("SELFTEST_BROKEN_COMPONENT") == "true"
    ? "../components-broken"
    : "../components";

builder.AddDapr();

builder.AddProject<Projects.App>("app")
    .WithHttpHealthCheck("/healthz")
    .WithDaprSidecar(new DaprSidecarOptions
    {
        AppId = "selftest-aspire",
        ResourcesPaths = [Path.GetFullPath(componentsFolder, builder.AppHostDirectory)]
    });

// One-shot resources that exit 0, like a database migration or seed step. An
// executable ends as Finished, a container as Exited.
builder.AddExecutable("init-once", "sh", builder.AppHostDirectory, "-c", "echo init done");
builder.AddContainer("init-container", "busybox", "1.37.0")
    .WithEntrypoint("sh")
    .WithArgs("-c", "echo init done");

// A resource that only starts when someone clicks Start in the dashboard.
builder.AddExecutable("manual-task", "sh", builder.AppHostDirectory, "-c", "echo manual task; sleep 300")
    .WithExplicitStart();

builder.Build().Run();
