# 4b. Dry run by hand

Set up and test each path yourself, without the script: the local on-network LLM first, then Claude and Gemini. Use this to prove each provider works, to test the Claude and Gemini formats the script doesn't send, and to try a real client. Finish [Policies](04-policies.md) first.

On Windows, use Git Bash, or the PowerShell versions in [4c. Dry run on Windows](04c-windows.md).

Load your values before you start:

```sh
set -a; source .env; set +a
```

## 1. The local on-network LLM

1. **LM Studio itself.** From the appliance's network, list the models ([Step 1](03-gateway-setup.md#step-1-prepare-lm-studio-and-the-network)):

   ```sh
   curl -s "$LOCAL_LLM_HOST/v1/models" -H "Authorization: Bearer $LOCAL_LLM_API_KEY"
   ```

   Pass: your model `id` is listed.

2. **Through the gateway.** The baseline call, with no `Authorization` header:

   ```sh
   curl -sk "$AIG_BASE_URL/v1/chat/completions" \
     -H 'Content-Type: application/json' \
     -H "x-ns-aig-apikey: $AIG_API_KEY" \
     -H "x-ns-aig-slug: $AIG_PROVIDER_SLUG" \
     -d '{"model":"'"$MODEL_ID"'","max_tokens":120,"messages":[{"role":"user","content":"Say hello."}]}' \
     -w '\nHTTP %{http_code}\n'
   ```

   Pass: HTTP 200 and a model reply.

3. **Confirm the event.** Open **SkopeIT > AI Gateway Events**. Pass: the call shows the provider `cust-local-lmstudio`, the token group `demo-main`, and action Allow.

4. **Negative checks.** Each of these should fail in a specific way:

   | Change | Expect |
   |---|---|
   | A made-up token in `x-ns-aig-apikey` | 401 or 403 |
   | `x-ns-aig-slug: cust-does-not-exist` | 404 |
   | The right token, with the LM Studio host's firewall rule removed | 5xx or timeout |

5. **A real client.** Point the OpenAI SDK or a chat front end at the gateway, as in [Connect clients and tools](06-connect-clients-and-tools.md).

## 2. Claude

1. Check the Claude provider is enabled with the **Anthropic Claude** schema, and that its API key is stored and bound to `demo-main` ([Step 3](03-gateway-setup.md#step-3-create-the-token-groups-tokens-and-provider-keys)).
2. Send the Claude baseline call from [CURL_CHEATSHEET.md](../CURL_CHEATSHEET.md), section 1b. Pass: HTTP 200 and an Anthropic-format reply (the text is in `content[0].text`).
3. Send the Claude card-number test from the same section. Pass: it is stopped by DLP and never reaches Claude.
4. Open **AI Gateway Events**. Pass: the provider is your Claude slug, with the same token group as the local call.
5. Try a real client. Claude Code and Claude Desktop setup is in [Connect clients and tools](06-connect-clients-and-tools.md).

## 3. Gemini

1. Check the Gemini provider is enabled with the **Google Gemini** schema, and that its API key is stored and bound to `demo-main`.
2. Send the Gemini baseline call from [CURL_CHEATSHEET.md](../CURL_CHEATSHEET.md), section 1b. Pass: HTTP 200 and a Gemini-format reply (text under `candidates`).
3. Send the Gemini card-number test from the same section. Pass: stopped by DLP.
4. Open **AI Gateway Events**. Pass: the provider is your Gemini slug.
5. Try Gemini CLI as described in [Connect clients and tools](06-connect-clients-and-tools.md).

A 404 or a format error on Claude or Gemini usually means the provider's schema doesn't match the path you called ([AI Schema](02-architecture-reference.md#the-ai-schema-setting-is-critical)).

## 4. The controls, by hand

The policies match on token group, not provider, so they apply to every provider once its schema is right. Run each control against the local model with the cheat sheet, then repeat the DLP and guardrail tests against Claude and Gemini.

| Control | Cheat sheet | Pass |
|---|---|---|
| Baseline | Section 1 | 200, event logged |
| DLP block on the request | Section 2 | Blocked; the model is never called |
| Replace | Section 3 | 200 with masked values, or your message |
| Guardrails | Section 4 | Both attacks blocked |
| DLP on the response | Section 5 | Answer stopped or replaced |
| Rate limit | Section 6, with `AIG_API_KEY_BURST` | 429 after the limit |

For Claude and Gemini, take the prompt text from sections 2 to 5 and put it in the request body shown in section 1b.

Tick off what you've proven:

| Provider | Baseline | DLP block | Guardrails | Response DLP |
|---|---|---|---|---|
| Local LM Studio | ☐ | ☐ | ☐ | ☐ |
| Claude | ☐ | ☐ | ☐ | ☐ |
| Gemini | ☐ | ☐ | ☐ | ☐ |

Run the rate-limit test once, on one provider, because the counter lasts for the whole window.

## 5. Read the events

For every test above, open **SkopeIT > AI Gateway Events** and confirm:
- the **provider** column matches the slug you sent
- the **token group** is the one you expect
- the **action**, direction and DLP profile or guardrail category match the control you triggered
- blocked calls show no upstream call

Next: [Block all other AI](05-block-all-other-ai.md)
