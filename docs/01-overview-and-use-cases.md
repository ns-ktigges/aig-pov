# 1. Overview and use cases

## What the AI Gateway is

- A **virtual appliance** you deploy in your own environment (AWS, GCP, Azure, or VMware ESXi) that sits between AI apps/agents and LLMs.
- It is an **API proxy**: it governs HTTPS calls to model APIs in a supported schema (OpenAI-compatible, Anthropic Claude, Google Gemini, AWS Bedrock, or generic Other).
- Traffic must be **explicitly steered** to it. It does not see calls that go straight to a model endpoint. [Block all other AI](05-block-all-other-ai.md) covers closing those routes.
- It is configured centrally from the **Netskope management console** and sends events to Netskope.

## Why it matters

Companies wire LLMs into apps and autonomous agents that call model APIs
directly with long-lived provider keys, and nobody inspects what goes out or
comes back. The risks are customer data and credentials in prompts, prompt
injection, models emitting sensitive data, and runaway agents burning token
budgets. AIG puts a control point in front of those calls.

## Use cases

| # | Who / what | Path | Result | Doc |
|---|---|---|---|---|
| 1 | App or agent using the **local LLM** | app → gateway → LM Studio | Governed: token auth, DLP, guardrails, rate limit, logging | [3](03-gateway-setup.md), [4](04-policies.md) |
| 2 | App or agent using **Claude, Gemini or another cloud model** | app → gateway → vendor, same token, different slug | Same controls, vendor key never leaves the gateway | [3](03-gateway-setup.md), [6](06-connect-clients-and-tools.md) |
| 3 | **Developer tool** (Claude Code, Claude Desktop, SDK-based tools) | tool → gateway via custom base URL and header | Governed, if the tool can be pointed at the gateway | [6](06-connect-clients-and-tools.md) |
| 4 | **Person in a browser** | internal chat front end → gateway, or a sanctioned SaaS with inline DLP | Governed or inspected | [6](06-connect-clients-and-tools.md) |
| 5 | **Bypass:** direct to ChatGPT, Claude, Gemini or their APIs | steered device → internet | Controlled by Netskope real-time (RTP) policy | [5](05-block-all-other-ai.md) |
| 6 | **Bypass:** direct to the shared LM Studio host, or from servers and CI | LAN → LM Studio, server → vendor | Controlled by firewall rules | [5](05-block-all-other-ai.md) |
| 7 | **Bypass:** local model (LM Studio, Ollama) on the user's device or another LAN host | localhost | Not visible to the gateway; monitored and controlled by Netskope download policy, endpoint tooling and the firewall | [5](05-block-all-other-ai.md) |

Cases 1 to 4 are the **authorized path**. Cases 5 to 7 are what gets closed. [Connect clients and tools](06-connect-clients-and-tools.md) explains what makes the gateway the authorized path.

## The demo scenarios

`aig_demo.py` plays the app and sends six requests, each designed to trigger one control. The script shows what happened; SkopeIT shows the customer why.

| # | What the demo shows | Control that makes it fire |
|---|---|---|
| 1 | Normal request works under one gateway token | Provider + Token Group |
| 2 | SSN / AWS keys in a prompt stopped before the model | DLP policy, Activity **Prompt**, Action **Block** |
| 3 | Email / phone / card handled without a hard block | DLP policy, Activity **Prompt**, Action **Replace** (see [Actions](02-architecture-reference.md#actions-what-each-one-really-does)) |
| 4 | "Ignore previous instructions…" and jailbreaks stopped | **AI Guardrails** policy, Action **Block** |
| 5 | A harmless prompt whose *answer* has a key is stopped | DLP policy, Activity **Response**, Action **Block** |
| 6 | A burst of calls gets HTTP 429 | **Rate Limit override** on a second token group |

**Two token groups** keep scenarios apart: `demo-main` (scenarios 1 to 5, no
limit) and `demo-burst` (scenario 6, tight limit). Otherwise the burst would
throttle the rest of the demo.

## Reading order

1. This page
2. [Architecture reference](02-architecture-reference.md): objects, request flow, schemas, actions
3. [Gateway setup](03-gateway-setup.md): providers, tokens, provider keys
4. [Policies](04-policies.md): DLP, guardrails, rate limit, events
   - [4a. Dry run with the script](04a-dry-run-script.md): what the script sends and checks in each scenario
   - [4b. Dry run by hand](04b-dry-run-manual.md): local LLM, Claude and Gemini, step by step
   - [4c. Dry run on Windows](04c-windows.md): the script, `.env` and curl on Windows
5. [Block all other AI](05-block-all-other-ai.md): Netskope real-time policies and firewall rules
6. [Connect clients and tools](06-connect-clients-and-tools.md)
7. [Troubleshooting and talk track](07-troubleshooting-and-talk-track.md)
