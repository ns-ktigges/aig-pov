# 3. Gateway setup

Providers, token groups, tokens, and provider keys. Do the steps in order; each depends on the one before.

## Names and values worksheet

| Item | Value | Ends up in |
|---|---|---|
| Provider name / slug | `cust-local-lmstudio` (confirm the final displayed name) | `AIG_PROVIDER_SLUG` |
| Upstream host | `192.168.100.78`, port `1234` | provider config |
| AI Schema | **OpenAI (Compatible)** | provider config |
| Model id | `________` (from LM Studio `/v1/models`) | `MODEL_ID` |
| Claude provider slug / model | `________` / `________` | `AIG_CLAUDE_SLUG` / `AIG_CLAUDE_MODEL` |
| Gemini provider slug / model | `________` / `________` | `AIG_GEMINI_SLUG` / `AIG_GEMINI_MODEL` |
| Token Group A | `demo-main` | n/a |
| Token A | `________` | `AIG_API_KEY` |
| LM Studio token (upstream) | `________` | provider key (Step 3); `LOCAL_LLM_API_KEY` for curl |
| Claude API key (upstream) | `________` | provider key (Step 3) |
| Gemini / AI Studio API key (upstream) | `________` | provider key (Step 3) |
| Token Group B | `demo-burst` | n/a |
| Token B | `________` | `AIG_API_KEY_BURST` |
| AIG address | `https://________` | `AIG_BASE_URL` |
| DLP profile 1 | `AIG-Block-Secrets-PII` | n/a |
| DLP profile 2 | `AIG-Contact-PCI` | n/a |

## Step 1. Prepare LM Studio and the network

*Why: the appliance forwards to LM Studio, not your laptop. If it can't reach it, everything fails.*

1. Load an instruction-tuned model (7B or larger preferred; scenario 5 needs the model to reproduce AWS's example key).
2. In LM Studio's local-server settings, start the server and enable **Serve on Local Network** so it listens on `192.168.100.78:1234`.
3. From the **appliance's network**, list the models and copy the model `id` into the worksheet:
   ```sh
   export LOCAL_LLM_HOST='http://192.168.100.78:1234'
   export LOCAL_LLM_API_KEY='<lm studio token>'
   curl -s "$LOCAL_LLM_HOST/v1/models" -H "Authorization: Bearer $LOCAL_LLM_API_KEY"
   ```
4. From your laptop: `curl -sk "$AIG_BASE_URL/"` should respond, not time out.

**Verify:** step 3 lists your model.

## Step 2. Create the providers

*Why: this defines the slug and the endpoint. The schema decides whether DLP and guardrails run at all ([AI Schema](02-architecture-reference.md#the-ai-schema-setting-is-critical)).*

**LM Studio (custom provider)**

1. Go to **Settings > Security Cloud Platform > AI Gateway > AI Providers** and choose **Add Custom Provider**.
2. Fill in the fields (Name, AI Schema, Host, Protocol & Port, Certificate):
   - **Name:** `local-lmstudio`. The UI adds the `cust-` prefix, so the result should read `cust-local-lmstudio`. If it shows something else, use that exact value as your slug.
   - **AI Schema:** **OpenAI (Compatible)**. *Not* Other.
   - **Host:** `192.168.100.78`
   - **Protocol & Port:** LM Studio speaks plain **HTTP on 1234**. If the form offers HTTP and a custom port, use them. If it only allows HTTPS (443), put a TLS reverse proxy in front of LM Studio. Check which the form allows.
   - **Certificate:** leave at the default (System).
   - **Credential:** if the form has a credential field, leave it for now. The LM Studio token is stored as a provider key in Step 3.
3. **Link the provider to your gateway.** Go to **Settings > Security Cloud Platform > AI Gateway > Gateway Setup**, select your gateway, choose **Link Custom AI Providers**, pick the provider, and **Save**. A custom provider that isn't linked is found by name but never routed, and calls return `404 {"error":"not_found"}` with nothing sent to the model. If the gateway shows **Finish Setup**, complete it here.

**Claude and Gemini (built-in providers)**

4. Enable the built-in **Anthropic** provider and the **Google Gemini** provider (AI Studio). Check that each shows the matching AI Schema: Anthropic Claude and Google Gemini.
5. Record each provider's displayed name. These are your slugs. Custom providers need the link step above; built-in providers appear in the list once enabled.

*Optional:* enable OpenAI the same way and set `AIG_CLOUD_SLUG` so scenario 1 shows the same gateway token reaching a cloud model.

**Verify:** all providers are listed, the custom provider is linked to the gateway, and the displayed names are in the worksheet.

## Step 3. Create the token groups, tokens and provider keys

*Why: the token is what the app presents. The group decides which policies and limits apply. The provider key is the real upstream credential, and it stays inside the gateway.*

**Token groups and tokens**

1. Go to **Settings > Security Cloud Platform > AI Gateway > Authentication Token & Group** (exact menu location may vary by release; do this after the providers exist).
2. Create group **`demo-main`**, then generate a token. Copy it to the worksheet (Token A). Assume you can only see it once.
3. Create group **`demo-burst`**, generate a token (Token B).
4. If the UI lets you restrict groups to providers, allow all three providers for both.

**Provider keys (virtual keys)**

5. Go to **Settings > Security Cloud Platform > AI Gateway > Provider** and choose **Add Key** once per provider: the LM Studio token, your Claude API key, your Gemini API key. Give each a name that is unique within its provider. The gateway validates a key with the provider before it stores it, and does not show it again.
6. Go to **Token Group**, open `demo-main`, open the **Bind AI Provider API Key** tab, choose a provider and its stored key, repeat for each provider, and **Save**. Do the same for `demo-burst`.

Result: apps send only their gateway token, and the gateway substitutes the provider key when it forwards. If a group has no key bound, the gateway forwards whatever credential the client supplied, so bind keys before you rely on "no vendor key outside the gateway".

**Verify:** two groups with one token each. A baseline curl with **no** `Authorization` header returns 200 for each provider.

Next: [Policies](04-policies.md)
