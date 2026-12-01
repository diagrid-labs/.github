using CommunityToolkit.Aspire.Hosting.Dapr;

var builder = DistributedApplication.CreateBuilder(args);

builder.AddDapr();

builder.AddProject<Projects.App>("app")
    .WithHttpHealthCheck("/healthz")
    .WithDaprSidecar(new DaprSidecarOptions
    {
        AppId = "selftest-aspire",
        ResourcesPaths = [Path.GetFullPath("../components", builder.AppHostDirectory)]
    });

builder.Build().Run();
