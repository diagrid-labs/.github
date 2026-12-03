package selftest;

import static org.junit.jupiter.api.Assertions.assertEquals;

import io.dapr.client.DaprClient;
import io.dapr.client.DaprClientBuilder;
import io.dapr.config.Properties;
import io.dapr.config.Property;
import io.dapr.testcontainers.Component;
import io.dapr.testcontainers.DaprContainer;
import java.util.Map;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.testcontainers.utility.DockerImageName;

/**
 * Starts daprd in a container with the in-memory state store, saves a value and reads it back.
 * The daprd, placement and scheduler tags come from DAPR_IMAGE_TAG (default 1.19.2). SELFTEST_BREAK=true makes the
 * test expect a wrong value, so the build must fail.
 */
class DaprStateTest {

  private static final String TAG = System.getenv().getOrDefault("DAPR_IMAGE_TAG", "1.19.2");

  static final DaprContainer DAPR = new DaprContainer(
      DockerImageName.parse("daprio/daprd:" + TAG).asCompatibleSubstituteFor("daprio/daprd:1.19.1"))
      .withPlacementImage(DockerImageName.parse("daprio/placement:" + TAG)
          .asCompatibleSubstituteFor("daprio/placement:1.19.1"))
      .withSchedulerImage(DockerImageName.parse("daprio/scheduler:" + TAG)
          .asCompatibleSubstituteFor("daprio/scheduler:1.19.1"))
      .withAppName("selftest")
      .withComponent(new Component("kvstore", "state.in-memory", "v1", Map.of()));

  @BeforeAll
  static void start() {
    DAPR.start();
  }

  @AfterAll
  static void stop() {
    DAPR.stop();
  }

  @Test
  void savesAndReadsState() throws Exception {
    Map<Property<?>, String> overrides = Map.of(
        Properties.HTTP_ENDPOINT, DAPR.getHttpEndpoint(),
        Properties.GRPC_ENDPOINT, DAPR.getGrpcEndpoint());
    try (DaprClient client = new DaprClientBuilder().withPropertyOverrides(overrides).build()) {
      client.saveState("kvstore", "greeting", "hello").block();
      String value = client.getState("kvstore", "greeting", String.class).block().getValue();

      boolean broken = Boolean.parseBoolean(
          System.getProperty("SELFTEST_BREAK", System.getenv().getOrDefault("SELFTEST_BREAK", "false")));
      assertEquals(broken ? "wrong value" : "hello", value);
    }
  }
}
