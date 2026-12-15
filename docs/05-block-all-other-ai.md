# 5. Block all other AI

Default-deny: every AI provider is blocked, whether reached by browser, desktop app, CLI or API, except the gateway and a short list of reviewed exceptions. No single control reaches every route, so four layers work together.

| Layer | Covers | Control |
|---|---|---|
| **Netskope real-time policy** | Steered devices: browser chat sites, desktop apps, CLIs, SDK and curl calls | Block the Generative AI category, the AI app connectors, and a vendor-API URL list |
| **Network firewall** | Servers, CI, unsteered devices, the LM Studio host, the appliance's own egress | Deny AI endpoints from every source except the gateway |
| **Credentials** | Everyone | Vendor keys live only in the gateway ([virtual keys](03-gateway-setup.md#step-3-create-the-token-groups-tokens-and-provider-keys)) |
| **Endpoint control** | Models running on the device (LM Studio, Ollama and similar) | Software inventory and application control through MDM or EDR, plus model-download policy in Netskope |

**Does it work with the Netskope Client, or only API calls?** Blocking works on any traffic the Netskope Client steers: web chat, desktop apps, CLIs and API calls alike. Only *routing through the gateway* is limited to tools that can be pointed at it; see [Connect clients and tools](06-connect-clients-and-tools.md).

## Prerequisites

- Devices run the **Netskope Client** (or reach Netskope through your SWG steering), and the steering config covers all web traffic **including non-browser and SDK traffic**. A config limited to browser-based cloud apps will not see an SDK call.
- **QUIC / HTTP3:** check how your steering configuration handles QUIC (UDP 443). Traffic that isn't steered and decrypted can slip past real-time policy. Block QUIC so browsers fall back to TCP, if your steering config offers that option.
- **TLS inspection** is on for AI domains. Don't add decryption exceptions for AI hosts such as `*.openai.com`: an excepted host can't be matched by app or activity, and real-time policies stop applying to it.
- The gateway FQDN is **local**, so keep it (and its IP range) as a **steering exception**, resolvable on internal DNS. Calls to it never pass through Netskope, so no allow policy is needed for it.
- **Remote users** reach a local gateway only over VPN, or by publishing the gateway FQDN as a private app (Netskope Private Access). A device with neither has no approved AI path under default-deny.
- The **appliance is not a steered device.** Its calls to model vendors leave through your network firewall, not through Netskope policy. If its egress does pass through Netskope in your environment, exclude it by source network so it can still reach Claude, OpenAI and Gemini.

## What has to be covered

| Route | Examples | Block with |
|---|---|---|
| Browser chat sites | chatgpt.com, claude.ai, gemini.google.com, perplexity.ai, copilot.microsoft.com | Generative AI category and app connectors |
| Desktop apps | ChatGPT desktop, Claude Desktop, Copilot | The same category and connectors; the apps call the same hosts |
| CLIs and coding assistants | Claude Code, Gemini CLI, Codex CLI, Cursor, GitHub Copilot, Windsurf | The vendor-API URL list, plus the category |
| Model APIs, direct | `api.openai.com`, `api.anthropic.com`, `generativelanguage.googleapis.com` | The vendor-API URL list |
| Aggregators and inference hosts | OpenRouter, Together, Groq, Fireworks, Hugging Face, Replicate | The URL list, plus the category |
| Cloud-hosted model services | Azure OpenAI, Amazon Bedrock, Vertex AI | The URL list (hostname patterns), plus cloud-account deny rules |
| Local model runners | LM Studio, Ollama, llama.cpp, Jan, GPT4All, on the device or on another LAN host | Model-download policy, endpoint inventory and application control, LAN logging ([Local models](#local-models-block-and-monitor)) |
| AI embedded in other products | Copilot features reached through other sites, browser extensions | Category and app connectors, plus specific policies you add when you find a gap |
| Anything new | Tools launched after you wrote the policy | The category, which Netskope keeps updating |

## Netskope real-time policies

Go to **Policies > Real-time Protection** (menu wording varies by release) and create a policy group named `AIG-Enforcement`. The first match wins, so order matters:

| Position | Policy | Match | Action |
|---|---|---|---|
| 1 | `Allow-AI-Exceptions` (only if needed) | A named user group that needs direct access, for a named app | Allow, with inline DLP |
| 2 | `Block-GenAI-Category` | Category **Generative AI** | **Block** |
| 3 | `Block-AI-Apps` | The individual app connectors for ChatGPT, Claude, Gemini, Copilot and the others your customer cares about | **Block** |
| 4 | `Block-AI-APIs` | URL list `AI-Vendor-APIs` (below) | **Block** |
| 5 | `Control-Model-Downloads` | URL list `Model-Hubs`, Activity **Download** (see [Local models](#local-models-block-and-monitor)) | **User Alert**, then **Block** |

Use a notification template that says AI use must go through the AI Gateway.

Why three block policies:
- The **category** is the broad net, and it grows as Netskope adds apps.
- The **app connectors** make the block explicit and show up by name in events.
- The **URL list** pins the API hosts the category may not cover.
- A category block can miss AI reached through another product (one community report says Copilot via `bing.com` slipped past the category). Check your events for these and add a targeted policy.

Starter contents for `AI-Vendor-APIs`. Add the vendors your customer uses:

```
# OpenAI
api.openai.com
chatgpt.com
chat.openai.com
# Anthropic
api.anthropic.com
claude.ai
console.anthropic.com
# Google
generativelanguage.googleapis.com
aiplatform.googleapis.com
*-aiplatform.googleapis.com
gemini.google.com
aistudio.google.com
notebooklm.google.com
# Microsoft and GitHub
copilot.microsoft.com
*.openai.azure.com
*.cognitiveservices.azure.com
api.githubcopilot.com
# AWS
bedrock-runtime.*.amazonaws.com
# Other model vendors
api.mistral.ai
chat.mistral.ai
api.x.ai
grok.com
api.deepseek.com
chat.deepseek.com
api.cohere.com
api.perplexity.ai
www.perplexity.ai
meta.ai
# Aggregators and inference hosts
openrouter.ai
api.groq.com
api.together.xyz
api.fireworks.ai
api.cerebras.ai
router.huggingface.co
api-inference.huggingface.co
api.replicate.com
# Coding assistants
api2.cursor.sh
windsurf.com
```

Notes:
- Block specific hostnames. Don't block `googleapis.com`, `amazonaws.com` or `microsoft.com` as a whole, because other services depend on them.
- Keep exceptions in position 1 narrow, scoped to a group, and reviewed.
- **Telling clients apart:** a real-time policy can match on an HTTP header profile, such as the User-Agent. One Netskope guide uses this to block Claude web chat and the Claude Desktop app while allowing the Claude Code CLI. Use it for phased rollouts. In default-deny you don't need it, because Claude Code points at the gateway and a direct Claude Code call to `api.anthropic.com` is blocked like any other.
- **Roll out in stages:** start the block policies in monitor or user-alert (coaching) mode, review what people actually use for a week or two, then switch to **Block**.
- Apply the changes, then allow time for them to take effect before testing.

## Firewall rules

Netskope policy only sees steered devices. The firewall carries the rule that the gateway is the only way out for everything else. Use FQDN objects for the vendor hosts, because their IPs change.

| # | Source | Destination | Port | Action |
|---|---|---|---|---|
| 1 | Gateway appliance | `AI-Vendor-APIs` hosts | 443 | Allow |
| 2 | Gateway appliance | LM Studio host (`192.168.100.78`) | 1234 | Allow |
| 3 | Client and server networks | Gateway FQDN | 443 | Allow |
| 4 | Any other source | `AI-Vendor-APIs` hosts | any | Deny and log |
| 5 | Any other source | LM Studio host | 1234 | Deny and log |
| 6 | Any source except the gateway appliance | Any internal host | 1234, 11434, 1337 | Log and alert (finds unsanctioned model servers) |

Also:
- If your firewall has an application or URL category for generative AI, deny it from every source except the appliance, in addition to the FQDN objects.
- In LM Studio's server settings, require an API token. Only the gateway holds it (as a provider key), so users never receive it.
- Apply the same deny in cloud accounts (security groups, service-control policies) for workloads there, including Bedrock, Azure OpenAI and Vertex AI.
- Don't hand out the LM Studio address. Clients get `$AIG_BASE_URL` and a gateway token.

## Local models: block and monitor

A model that runs on the user's own machine (LM Studio, Ollama, llama.cpp, Jan, GPT4All) sends no prompt to the internet, so the gateway sees nothing and there is no DLP, no guardrail and no event. A tool can also be pointed at a model server on `localhost` or on another machine on the LAN. You control this in four places, and your lab's LM Studio host shows both sides of it: it is the **sanctioned** local model, reachable only through the gateway, and any other copy is **unsanctioned**.

| Where | Monitor | Block |
|---|---|---|
| **Model downloads** (Netskope) | Events for downloads from model hubs | Block or coach the download |
| **The device** (MDM, EDR) | Software inventory, running processes, listening ports, model files on disk | Application allowlist or deny list |
| **The LAN** (firewall, network monitoring) | Log connections to model-server ports | Deny them except from the gateway |
| **The tool's configuration** | Managed-settings reports | Pin the tool's base URL to the gateway |

**1. Model downloads, in Netskope.** Every local model has to be downloaded first, which does cross Netskope. Add a policy to `AIG-Enforcement`:

| Policy | Match | Action |
|---|---|---|
| `Control-Model-Downloads` | URL list `Model-Hubs`, Activity **Download** | **User Alert** (coach) first, then **Block** |

```
huggingface.co
cdn-lfs.huggingface.co
*.hf.co
ollama.com
registry.ollama.ai
lmstudio.ai
```

Start in monitor or user-alert mode. Hugging Face also hosts datasets and libraries that engineers legitimately use, so scope the policy to downloads and review the events before you block. Give the platform team's admin devices a narrow exception so they can load the sanctioned model onto the shared host.

**2. The device, in MDM or EDR.** Netskope doesn't see what runs on the device, so use endpoint tooling:
- **Inventory and monitor:** report installs of `LM Studio`, `Ollama`, `Jan`, `GPT4All` and `llama.cpp` binaries. Flag processes named `ollama`, `llama-server` or `lms`, and flag listeners on the default ports (LM Studio `1234`, Ollama `11434`, Jan `1337`). Flag model files (`.gguf`, `.safetensors`) and the default model folders (`~/.lmstudio/models`, `~/.ollama/models`).
- **Block:** an application deny list, or an allowlist if you already run one, for those apps. Default ports can be changed, so don't rely on ports alone.
- **Check your tenant:** whether Netskope's endpoint or device-intelligence features add software inventory for these apps, so one console shows both sides.

**3. The LAN, in the firewall.** A second machine running LM Studio with **Serve on Local Network** looks like your lab host. The firewall already denies other sources from reaching the sanctioned host (rule 5 below). Add a rule that logs connections to the same ports on **any** internal host, so unknown model servers show up in firewall or network-monitoring logs. Everything except the gateway appliance should be an alert.

**4. The tool's configuration.** A developer tool can be repointed at a local model server and so bypass the gateway. In Claude Code managed settings, `ANTHROPIC_BASE_URL` is enforced and a shell export can't override it. Set it to the gateway ([Connect clients and tools](06-connect-clients-and-tools.md)). Use the same approach, such as MDM-set environment variables or configuration profiles, for other tools.

**Limit to state to the customer:** the gateway governs only the AI use that is routed through it. Local use is monitored and controlled by Netskope download policy, endpoint tooling and the firewall, and none of those inspect prompts.

## What default-deny stops

Tools that can't be pointed at the gateway stop working: vendor chat websites, vendor consumer apps, and assistants with a fixed vendor backend. Decide for each one: onboard it to the gateway if it can be configured, sanction it as an exception with inline DLP, or leave it blocked. [Connect clients and tools](06-connect-clients-and-tools.md) lists which tools can be onboarded.

## Validate enforcement

Run these from a **steered device**. The vendor keys can be dummy values: a working block fires before the vendor checks the key, and a vendor error message tells you the block did not fire.

```sh
export OPENAI_API_KEY='dummy'
export ANTHROPIC_API_KEY='dummy'
export GEMINI_API_KEY='dummy'
```

| # | Test | Command or action | Pass |
|---|---|---|---|
| 1 | OpenAI API | `curl -sik https://api.openai.com/v1/models -H "Authorization: Bearer $OPENAI_API_KEY"` | A Netskope block (403 or block page), not an OpenAI JSON error |
| 2 | Anthropic API | `curl -sik https://api.anthropic.com/v1/models -H "x-api-key: $ANTHROPIC_API_KEY" -H 'anthropic-version: 2023-06-01'` | A Netskope block, not an Anthropic JSON error |
| 3 | Gemini API | `curl -sik "https://generativelanguage.googleapis.com/v1beta/models" -H "x-goog-api-key: $GEMINI_API_KEY"` | A Netskope block, not a Google JSON error |
| 4 | Another vendor | `curl -sik https://api.mistral.ai/v1/models -H "Authorization: Bearer dummy"` | A Netskope block, not a Mistral JSON error |
| 5 | Browser | Open `chatgpt.com`, `claude.ai`, `gemini.google.com`, `perplexity.ai` | Block page with your notification text |
| 6 | Desktop apps | Start the ChatGPT and Claude desktop apps with no gateway config | They fail to connect or show a block |
| 7 | CLIs | Run Claude Code and Gemini CLI with their default settings | They fail with a block, not a vendor response |
| 8 | HTTP/3 | Open one of the sites in a browser that prefers QUIC | Still blocked |
| 9 | LM Studio direct | `curl -s --max-time 5 "$LOCAL_LLM_HOST/v1/models" -H "Authorization: Bearer $LOCAL_LLM_API_KEY"` | Fails or times out from the laptop |
| 10 | Model download | `curl -sIk https://huggingface.co/` (or start a model download in LM Studio) | Block or user alert, and an event in SkopeIT. In monitor mode: 200 and an event |
| 11 | Local model runner | Install or launch LM Studio or Ollama on a managed test device | MDM or EDR inventory shows it, and an alert or block fires per your policy |
| 12 | Unsanctioned model server on the LAN | Start LM Studio with **Serve on Local Network** on a second machine, then call its port from a third | The firewall logs and alerts on the connection |
| 13 | Positive control | The baseline curl from [CURL_CHEATSHEET.md](../CURL_CHEATSHEET.md) through `$AIG_BASE_URL` | 200 with a reply, from the same device |

A vendor-style 401 on tests 1 to 4 means the call went out unblocked: check steering, decryption exceptions, QUIC handling, the URL list, or policy order. A failure on test 13 means the block policy is catching the gateway.

Then open **SkopeIT** (Application/Page events and alerts) and filter on `AIG-Enforcement`. Blocked attempts should show the user, destination and policy. With the gateway's own events in **AI Gateway Events**, you see governed traffic in one view and blocked bypass attempts in the other.

**Verify:** tests 1 to 9 are blocked, tests 10 to 12 are blocked or alerted, test 13 succeeds, and both event views show what you expect.

Next: [Connect clients and tools](06-connect-clients-and-tools.md)
