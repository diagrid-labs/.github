using Xunit;

public class SayHelloActivityTests
{
    [Fact]
    public async Task Greets_by_name()
    {
        var activity = new SayHelloActivity();

        var result = await activity.RunAsync(null!, "Dapr");

        Assert.Equal("Hello, Dapr!", result);
    }
}
