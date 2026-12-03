# Diagrid Labs

Workshops, sample applications and demos from Diagrid.

[Diagrid](https://www.diagrid.io/platform) is a durable execution platform, built on open-source [Dapr](https://dapr.io/), a CNCF graduated project. It gives agents, workflows, MCP servers and apps:

- **Durable execution**: they recover automatically from failures and resume where they stopped.
- **Verifiable execution**: you can prove what ran.
- **Security**: every workload has a cryptographic identity, and access is policy-based.

Diagrid works with any agent framework. Your code runs wherever you choose and calls Diagrid over the Dapr APIs. The samples below use the Dapr APIs and SDKs, and the **Runs on** column says whether a sample runs on Dapr OSS, on Diagrid, or on both.

## Durable workflows

### Dapr University tracks

Free, self-paced, interactive tracks that run in your browser.

| Track | What you'll learn |
| --- | --- |
| [Dapr Workflow 101](https://www.diagrid.io/university/dapr-workflow) | Watch a workflow survive a crash, and run the task chaining, fan-out/fan-in and monitor patterns. |
| [Dapr Workflows with Aspire](https://www.diagrid.io/university/dapr-workflows-dotnet-aspire) | Create an Aspire solution from an empty folder and write a fan-out/fan-in workflow in .NET. |
| [Diagrid 101](https://www.diagrid.io/university/catalyst-101) | Run Dapr applications on Diagrid with the Diagrid CLI, managed pub/sub, KV store and the workflow engine. |

### Repos

| Repo | Description | Language | Runs on |
| --- | --- | --- | --- |
| [dapr-workflow-demos](https://github.com/diagrid-labs/dapr-workflow-demos) | The workflow patterns: chaining, fan-out/fan-in, monitor, external events and a complete checkout service. | C# | Dapr OSS |
| [dapr-workflow-aspire-diagrid](https://github.com/diagrid-labs/dapr-workflow-aspire-diagrid) | Five short durable execution demos with Dapr Workflow and Aspire. | C#, Python | Dapr OSS, Diagrid |
| [dapr-resiliency-and-durable-execution](https://github.com/diagrid-labs/dapr-resiliency-and-durable-execution) | Resiliency policies and durable execution with Dapr Workflow. | C# | Dapr OSS |
| [dapr-workflow-versioning](https://github.com/diagrid-labs/dapr-workflow-versioning) | Change a workflow while instances of the old version are still running. | C# | Dapr OSS |
| [catalyst-order-workflow-dotnet](https://github.com/diagrid-labs/catalyst-order-workflow-dotnet) | An e-commerce Aspire demo that processes orders with Dapr Workflow, pub/sub, service invocation and state. | C# | Dapr OSS, Diagrid |
| [workflow-patterns-spring-boot](https://github.com/diagrid-labs/workflow-patterns-spring-boot) | Dapr Workflow patterns in Spring Boot applications. | Java | Dapr OSS, Diagrid |
| [diagrid-workflow-saga](https://github.com/diagrid-labs/diagrid-workflow-saga) | Saga orchestration with Dapr Workflow. | Python | Diagrid |
| [diagrid-order-workflow](https://github.com/diagrid-labs/diagrid-order-workflow) | An order processing workflow built for Diagrid. | TypeScript, Python | Diagrid |
| [dapr-workflow-stripe](https://github.com/diagrid-labs/dapr-workflow-stripe) | Stripe usage-based billing orchestrated by Dapr Workflow, including metered LLM calls. | C# | Dapr OSS |

More Dapr Workflow libraries, samples and resources are in [awesome-dapr-workflow](https://github.com/diagrid-labs/awesome-dapr-workflow).

## Durable agents

### Dapr University tracks

| Track | What you'll learn |
| --- | --- |
| [Dapr Agents](https://www.diagrid.io/university/dapr-agents) | Build agents with Dapr Agents: tool calls, MCP integration and agentic workflows. |
| [Reliable MAF Agents](https://www.diagrid.io/university/ai-agents-maf) | Make Microsoft Agent Framework agents durable with Dapr Workflow: crash a .NET Aspire multi-agent app mid-run and watch it resume. |
| [Reliable LangGraph Agents](https://www.diagrid.io/university/ai-agents-langgraph-supply-chain-attack) | Make a LangGraph agent durable with Dapr Workflow while it audits a Dependabot pull request for a supply-chain attack. |
| [LangGraph Schedule Planner](https://www.diagrid.io/university/ai-agents-langgraph-schedule-planner) | Run a LangGraph graph as a durable Dapr Workflow and inspect its checkpoints. |
| [Reliable DeepAgents](https://www.diagrid.io/university/ai-agents-deepagents) | Make a DeepAgents agent durable with Dapr Workflow while it investigates a GitHub issue. |
| [Fix Outdated Agent Answers](https://www.diagrid.io/university/dapr-agents-web-context) | Give an expert agent web search results so it doesn't return stale answers. |

### Repos

| Repo | Description | Language | Runs on |
| --- | --- | --- | --- |
| [agent-durability-demo](https://github.com/diagrid-labs/agent-durability-demo) | 100 Dapr Agents drain 10 accounts to $200 each while chaos is injected, with no account credited twice. | Python | Diagrid |
| [durable-maf-agents-payments](https://github.com/diagrid-labs/durable-maf-agents-payments) | A durable invoice payment run with Microsoft Agent Framework and Dapr Workflow. It resumes after a crash without repeating LLM calls or paying twice. | C# | Dapr OSS, Diagrid |
| [diagrid-aspire-maf](https://github.com/diagrid-labs/diagrid-aspire-maf) | Reliable agent applications with Aspire and Microsoft Agent Framework. | C# | Dapr OSS, Diagrid |
| [diagrid-agent-factory](https://github.com/diagrid-labs/diagrid-agent-factory) | Issue-to-PR coding agents and a PR review bot, built on Dapr Workflow. | Python | Diagrid |
| [diagrid-holmesgpt](https://github.com/diagrid-labs/diagrid-holmesgpt) | A durable SRE agent built with HolmesGPT. | Python | Diagrid |
| [dapr-agents-diagrid-samples](https://github.com/diagrid-labs/dapr-agents-diagrid-samples) | Durable agents built with Dapr Agents. | Python | Diagrid |
| [dapr-reliable-agentic-systems](https://github.com/diagrid-labs/dapr-reliable-agentic-systems) | Agentic AI applications with Dapr Workflow and the Dapr Conversation API. | C# | Dapr OSS |
| [secure-mcp-demo](https://github.com/diagrid-labs/secure-mcp-demo) | Per-operation MCP access control with Diagrid ACLs, plus Keycloak OIDC checks for destructive operations. | Python | Diagrid |
| [diagrid-mcp-access](https://github.com/diagrid-labs/diagrid-mcp-access) | Govern which agents can access which MCP servers. | Python | Diagrid |

## Dapr APIs

### Dapr University tracks

| Track | What you'll learn |
| --- | --- |
| [Dapr 101](https://www.diagrid.io/university/dapr-101) | State management, service invocation and pub/sub in .NET, Python, Java or JavaScript. |
| [Dapr Pub/Sub](https://www.diagrid.io/university/dapr-pubsub) | Declarative, programmatic and streaming subscriptions, CloudEvents and raw payloads. |
| [Dapr Bindings](https://www.diagrid.io/university/dapr-bindings) | Trigger an app on a schedule with a cron input binding and run SQL through the PostgreSQL output binding. |
| [Dapr Secrets](https://www.diagrid.io/university/dapr-secrets) | Read secrets from a secret store and scope them so only the right app can read them. |
| [Dapr Actors](https://www.diagrid.io/university/dapr-actors) | Virtual actor activation and deactivation, and turn-based concurrency. |

### Repos

| Repo | Description | Language | Runs on |
| --- | --- | --- | --- |
| [dapr-workshop](https://github.com/diagrid-labs/dapr-workshop) | Hands-on challenges that introduce the most popular Dapr APIs. | C#, Python | Dapr OSS |
| [dapr-building-block-apis](https://github.com/diagrid-labs/dapr-building-block-apis) | Applications that demonstrate the Dapr building block APIs and resiliency. | C# | Dapr OSS |
| [dapr-pub-sub-deep-dive](https://github.com/diagrid-labs/dapr-pub-sub-deep-dive) | Demo applications for the Dapr Pub/Sub deep dive. | C# | Dapr OSS |
| [dapr-aspire-pub-sub-demo](https://github.com/diagrid-labs/dapr-aspire-pub-sub-demo) | Dapr pub/sub bridging an MQTT broker (Mosquitto) to an AMQP broker (RabbitMQ), in .NET Aspire. | C# | Dapr OSS |
| [dapr-dotnet-actors](https://github.com/diagrid-labs/dapr-dotnet-actors) | Dapr virtual actors in .NET with a multi-app setup. | C# | Dapr OSS |

## Tools and services

| Name | What it is |
| --- | --- |
| [Dapr Dev Dashboard](https://github.com/diagridio/dev-dashboard) | A free, open-source, local-only tool for inspecting Dapr apps and workflows during development. |
| [dapr-skills](https://github.com/diagrid-labs/dapr-skills) | AI skills that scaffold and review Dapr applications that use Workflow, Pub/Sub or Agents, in Claude Code and GitHub Copilot CLI. |
| [Dapr Ops Dashboard](https://docs.diagrid.io/dapr-open-source/dapr-ops-dashboard/) | A SaaS tool that automates the operational management of Dapr on Kubernetes: installation, upgrades, mTLS certificate rotation and visualization of Dapr across clusters. |
| [Diagrid](https://www.diagrid.io/platform) | The durable execution platform for agents, workflows, MCP servers and apps, built on Dapr. |
| [Dapr support](https://www.diagrid.io/dapr-support) | 24/7 Dapr support with a guaranteed one-hour response time for critical production issues, plus CVE patching and architectural design reviews. |

## Find us

[Diagrid.io](https://www.diagrid.io/) · [Blog](https://www.diagrid.io/blogs) · [Webinars](https://www.diagrid.io/webinars) · [YouTube](https://www.youtube.com/@diagridio) · [LinkedIn](https://www.linkedin.com/company/diagrid-inc) · [X](https://x.com/diagridio) · [Bluesky](https://bsky.app/profile/diagrid.bsky.social)
