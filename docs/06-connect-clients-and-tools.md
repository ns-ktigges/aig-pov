# 6. Connect clients and tools

How apps and tools plug into the gateway, which ones can't, and what makes the gateway the **authorized** path.

## Two different questions

| Question | Answer |
|---|---|
| Does **blocking** work with the Netskope Client? | Yes. It covers any traffic the Client steers: web chat, desktop apps, SDK and curl calls. See [Block all other AI](05-block-all-other-ai.md). |
| Does **routing through the gateway** work with client apps? | Only if the app can be pointed at the gateway. The gateway is an API proxy, so it governs API calls, not vendor websites or vendor desktop apps. |

## Can the gateway be the front end for the Claude and Gemini clients?

Yes for the command-line tools and for Claude Desktop in its third-party mode. No for the vendors' websites and consumer apps. The gateway has no user interface of its own: it sits behind the client and forwards each request.

| Client | Through the gateway? | Notes |
|---|---|---|
| **Claude Code** (CLI) | Yes | Base URL and custom headers; see the recipe |
| **Claude Desktop**, third-party (3P) gateway mode | Yes | Inference goes through the gateway instead of a claude.ai account. Check which account-based features your version keeps |
| **claude.ai** (web) | No | Talks to Anthropic with the user's account. Controlled by RTP policy |
| **Gemini CLI** | Yes | Base URL, API key and custom headers; see the recipe |
| **Gemini app and gemini.google.com** | No | Talks to Google with the user's account. Controlled by RTP policy |
| **A chat window for people** | Yes, with a front end you host | Run Open WebUI or similar and point it at the gateway. Its users get one approved chat page that is governed like any other app |

## Can this tool use the gateway?

A tool works if it lets you set three things:

1. a **base URL** (the gateway, `$AIG_BASE_URL`)
2. a **custom header** or key carrying the gateway token (`x-ns-aig-apikey`)
3. the **provider slug** (`x-ns-aig-slug`), as a header

| Tier | Examples | Works? | How |
|---|---|---|---|
| **A. Your own apps, scripts and agents** | Anything using the OpenAI, Anthropic or Gemini SDK, or plain REST | Yes | Recipes below |
| **B. Developer tools with a gateway or base-URL setting** | Claude Code, Claude Desktop (3P mode), Gemini CLI, IDE plugins and CLIs with custom base URL and headers | Yes, if the tool can send custom headers | Recipes below |
| **C. A chat front end you host** | Open WebUI or similar, with the gateway as its backend | Yes: it is an app calling the API | Point it at `$AIG_BASE_URL` |
| **D. Vendor consumer apps and websites** | chatgpt.com, claude.ai, Gemini app, Copilot | **No** | They talk to the vendor's own backend with the user's account. Block them, or sanction one with inline DLP ([Block all other AI](05-block-all-other-ai.md)) |
| **E. Tools with a fixed vendor backend** | Some IDE assistants | **No**, unless they offer a base-URL override | Block, or sanction |

If a tool can send only **one** header, use the per-provider base URL from the console's **Gateway Setup** page (the provider is in the path) and send only the token. If a tool can only send `Authorization: Bearer`, test whether the gateway accepts the gateway token there ([Other notes](02-architecture-reference.md#other-things-that-affect-the-demo)). Without a provider key bound to the token group, `Authorization` is treated as the provider's own credential.

## Recipes

Load your values first: `set -a; source .env; set +a`.

**curl.** See [CURL_CHEATSHEET.md](../CURL_CHEATSHEET.md).

**OpenAI SDK (Python)**, for the OpenAI-compatible LM Studio provider:

```python
import os
from openai import OpenAI

client = OpenAI(
    base_url=os.environ["AIG_BASE_URL"] + "/v1",
    api_key="unused",  # the gateway holds the real key
    default_headers={
        "x-ns-aig-apikey": os.environ["AIG_API_KEY"],
        "x-ns-aig-slug": os.environ["AIG_PROVIDER_SLUG"],
    },
)
print(client.chat.completions.create(
    model=os.environ["MODEL_ID"],
    messages=[{"role": "user", "content": "Say hello."}],
).choices[0].message.content)
```

**Anthropic SDK (Python)**, for the Claude provider:

```python
import os
from anthropic import Anthropic

client = Anthropic(
    base_url=os.environ["AIG_BASE_URL"],
    api_key="unused",  # the gateway holds the real key
    default_headers={
        "x-ns-aig-apikey": os.environ["AIG_API_KEY"],
        "x-ns-aig-slug": os.environ["AIG_CLAUDE_SLUG"],
    },
)
print(client.messages.create(
    model=os.environ["AIG_CLAUDE_MODEL"],
    max_tokens=120,
    messages=[{"role": "user", "content": "Say hello."}],
).content[0].text)
```

**Claude Code:**

```sh
export ANTHROPIC_BASE_URL="$AIG_BASE_URL"
export ANTHROPIC_AUTH_TOKEN='unused'   # sent as Authorization; the gateway holds the real key
export ANTHROPIC_CUSTOM_HEADERS=$'x-ns-aig-apikey: '"$AIG_API_KEY"$'\nx-ns-aig-slug: '"$AIG_CLAUDE_SLUG"
claude
```

- `ANTHROPIC_CUSTOM_HEADERS` takes `Name: Value` lines separated by newlines. Check that your Claude Code version supports it.
- Setting only the base URL leaves a saved claude.ai login as the active credential. `ANTHROPIC_AUTH_TOKEN` takes over.
- Claude Code sends extra headers and body fields (for example `anthropic-beta`). The gateway must forward them. If requests fail, check forwarding, or set `CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS`.
- In managed settings, `ANTHROPIC_BASE_URL` is enforced and a developer can't override it with a shell export. Use that to roll the gateway out to everyone.

**Gemini CLI**, for the Gemini provider:

```sh
unset GOOGLE_API_KEY GOOGLE_GENAI_USE_VERTEXAI
export GOOGLE_GEMINI_BASE_URL="$AIG_BASE_URL"          # origin only, no /v1beta
export GEMINI_API_KEY='unused'                          # sent as x-goog-api-key; the gateway holds the real key
export GEMINI_CLI_CUSTOM_HEADERS="x-ns-aig-apikey: $AIG_API_KEY"
gemini
```

- The slug also has to reach the gateway. If your version accepts several headers in `GEMINI_CLI_CUSTOM_HEADERS`, add `x-ns-aig-slug: $AIG_GEMINI_SLUG`. If not, use the per-provider base URL from **Gateway Setup**, which carries the provider in the path.
- The CLI appends `/v1beta/...` itself, and the API version can't be changed. The Gemini provider's schema should expect that path.
- The base URL must be HTTPS, with localhost as the exception. If the gateway uses a lab certificate, the machine has to trust it.
- If the base variable isn't exported in the shell you launch from, the CLI talks to Google directly. That path is controlled by RTP policy, which also makes a misconfiguration obvious.

**Claude Desktop (third-party gateway mode).** Anthropic's 3P mode points the app at a gateway. Set these keys through the Admin Console, MDM, or a bootstrap server:

| Key | Value |
|---|---|
| `inferenceProvider` | `gateway` |
| `inferenceGatewayBaseUrl` | The gateway address, `https://`, no `/v1` at the end |
| `inferenceGatewayApiKey` | Required, can't be empty. Any placeholder works when a provider key is bound in the gateway |
| `inferenceCustomHeaders` | `{"x-ns-aig-slug": "<claude provider slug>"}` |

- Don't put the gateway token in `inferenceCustomHeaders`. That value is stored and distributed as plain configuration. Have an `inferenceCredentialHelper` print JSON with a `headers` field such as `{"headers": {"x-ns-aig-apikey": "<token>"}}`, so the token comes from a script or vault.
- The base URL must be HTTPS and trusted by the device.
- The gateway has to accept the Anthropic Messages format, so the Claude provider's schema must be Anthropic Claude.
- The Netskope community post in [Sources](07-troubleshooting-and-talk-track.md#sources) shows a worked example.

## What makes the gateway the authorized path

Three locks make it the only approved route. Each covers a gap the others leave.

| Lock | What it does | Where |
|---|---|---|
| **Credential** | Real vendor keys are stored in the gateway and bound to token groups. Apps and developers hold only a gateway token, so there is no vendor key to use for a bypass. | [Step 3](03-gateway-setup.md#step-3-create-the-token-groups-tokens-and-provider-keys) |
| **Network** | Only the gateway may reach AI endpoints: the firewall allows the appliance and denies everyone else, and Netskope policy blocks the rest. | [Block all other AI](05-block-all-other-ai.md) |
| **Access** | Token groups decide who may call the gateway, and which DLP, guardrail and rate-limit policies apply. Tokens can be revoked, and can carry an optional expiry. | Steps 3 and 5 to 7 |

Also:
- **Push the setting to users.** Use managed settings, MDM-set environment variables, or CI templates so the gateway URL and header are not something each person configures.
- **Tokens identify apps and groups, not people.** For per-person attribution, issue one token per person, or use custom metadata tags (`x-ns-aig-custom-<tag>`), then confirm what your tenant shows in events.
- **Bind provider keys before enforcing.** If a token group has no key bound, the gateway forwards whatever credential the client supplied, so the client would still hold a vendor key.

**Rollout order:** build the gateway, bind the keys, onboard the tools, run the block policies in monitor mode, review the usage, then switch to Block.

Next: [Troubleshooting and talk track](07-troubleshooting-and-talk-track.md)
