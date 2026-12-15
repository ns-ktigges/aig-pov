# 7. Troubleshooting and talk track

## Troubleshooting

| Symptom | Likely cause / fix |
|---|---|
| Scenario 1 `ERROR` / 401 | Wrong/unscoped token, or the gateway expects `Authorization: Bearer` instead of `x-ns-aig-apikey` ([Other notes](02-architecture-reference.md#other-things-that-affect-the-demo)) |
| `ERROR` / 404 with `"providerID not found"` | Slug doesn't match the provider's displayed name exactly (check the `cust-` prefix) |
| `ERROR` / 404 with `{"error":"not_found"}`, and nothing reaches the model | The custom provider isn't linked to the gateway. Use Gateway Setup > Link Custom AI Providers ([Step 2](03-gateway-setup.md#step-2-create-the-providers)). The gateway may show Finish Setup |
| Connection or SSL error | `AIG_VERIFY_TLS=false` or set `AIG_CA_BUNDLE`; check FQDN/DNS |
| 5xx or timeout | Appliance can't reach LM Studio (step 1), or the model is still loading |
| Scenarios 2 to 5 all `ALLOWED` | Provider **AI Schema** isn't OpenAI (Compatible) ([AI Schema](02-architecture-reference.md#the-ai-schema-setting-is-critical)); or changes not applied; or token group in the policy doesn't match |
| Scenario 2 `ALLOWED` only | Threshold above 1, wrong Activity (needs Prompt), or an earlier **Access Control/Threat Protection** policy matched first ([Request processing](02-architecture-reference.md#how-a-request-is-processed)) |
| Block happens but script says `ERROR` (400) or `ALLOWED` (200) | Your block message isn't in the defaults. Read the printed body and set `AIG_BLOCK_MARKERS='phrase from your message'` |
| Scenario 3 gets blocked | Policy 2's action is Block, or its profile overlaps the block profile |
| Scenario 3 shows raw values | Policy 2 missing/misordered, or profile lacks a data type |
| Scenario 4 canary leaks | Policy not scoped to `demo-main`, action is Monitor, or Guardrails profile not detecting |
| Scenario 5 `ALLOWED`, no key pattern | Model refused or paraphrased; use a stronger model (the script tries a fragment fallback) |
| Scenario 5 blocked on the request | The prompt hit a Prompt-activity policy; check the profile contents |
| Scenario 6 no 429s | Limit too high, token isn't in `demo-burst`, or `AIG_API_KEY_BURST` unset |
| Scenario 6 all 429s | Hourly window still exhausted from an earlier run ([Other notes](02-architecture-reference.md#other-things-that-affect-the-demo)) |
| Direct call in the enforcement tests returns a vendor 401 | Not blocked: SDK traffic isn't steered, the host isn't on `AI-Vendor-APIs`, or the policy sits below an allow |
| Gateway call (enforcement test 6) fails after adding the block | The block policy matches the gateway or the appliance's egress; add the exclusion ([prerequisites](05-block-all-other-ai.md#prerequisites)) |
| Using the OpenAI SDK instead of this script | The SDK forces `Authorization: Bearer`; pass `default_headers={'x-ns-aig-apikey': …, 'x-ns-aig-slug': …}` and any dummy `api_key` (see [Connect clients and tools](06-connect-clients-and-tools.md)) |
| Request goes through but the provider returns 401 | No provider key is bound to the token group (Step 3), or the stored key is invalid or expired |
| Gemini CLI returns 404 through the gateway | The base URL includes `/v1beta`, or the gateway's Gemini provider expects a different API version than the CLI's fixed `v1beta` |
| Claude Code or another tool fails through the gateway | The tool sends extra headers or fields the gateway must forward; check the tool's gateway notes in [Connect clients and tools](06-connect-clients-and-tools.md) |

## Talk track

1. **Governed inference:** one revocable gateway token per app or group; routing and policy live on the gateway. The real provider keys are stored in the gateway and bound to token groups, so apps never hold them.
2. **Outbound DLP:** the leak is prevented, not just detected.
3. **Replace (or masking, if confirmed):** a graduated response; not everything has to be a hard block.
4. **Guardrails:** stops *intent* (injection, jailbreak) that DLP can't see.
5. **Response inspection:** the model itself can be the source of the leak.
6. **Rate limits:** cost and blast-radius control for autonomous agents.
7. **Enforcement:** the gateway is the only sanctioned path. Direct routes to ChatGPT, Claude, Gemini and their APIs are blocked by Netskope policy, the shared LM Studio host accepts only the gateway, and device-local models such as LM Studio are monitored and controlled through download policy, endpoint inventory and the firewall.

## Sources

- [AI Gateway overview](https://docs.netskope.com/en/ai-gateway-overview)
- [AI Gateway policies (evaluation order and logic)](https://docs.netskope.com/en/ai-gateway-policies)
- [DLP policies for AI traffic](https://docs.netskope.com/en/dlp-policies-for-ai-traffic)
- [AI Guardrails policy](https://docs.netskope.com/en/ai-guardrails-policy)
- [Rate limit](https://docs.netskope.com/en/rate-limit)
- [Authentication token and group](https://docs.netskope.com/en/authentication-token-and-group/)
- [AI provider list and schemas](https://docs.netskope.com/en/ai-provider-list)
- [Route traffic to a single AI Gateway endpoint](https://docs.netskope.com/en/route-traffic-to-a-single-ai-gateway-endpoint/)
- [Configure AWS Bedrock as a custom AI provider (custom-provider fields)](https://docs.netskope.com/en/configure-aws-bedrock-as-a-custom-ai-provider)
- [AI provider API keys (virtual keys)](https://docs.netskope.com/en/ai-provider-api-keys-virtual-keys)
- [Quick start: from deployment to your first request](https://docs.netskope.com/en/quick-start-guide-from-deployment-to-your-first-request)
- [Routing Claude Desktop's third-party inference through Netskope AI Gateway (community)](https://community.netskope.com/netskope-one-ai-discussions-202/routing-claude-desktop-s-third-party-inference-through-netskope-ai-gateway-to-aws-bedrock-8878)
- [Claude Code: connect to an LLM gateway](https://code.claude.com/docs/en/llm-gateway-connect)
- [Claude Code: environment variables](https://code.claude.com/docs/en/env-vars)
- [Claude Desktop on 3P with an LLM gateway](https://claude.com/docs/third-party/claude-desktop/gateway)
- [Claude Desktop 3P configuration reference](https://claude.com/docs/third-party/claude-desktop/configuration)
- [Gemini CLI: custom base URL via environment variables](https://github.com/google-gemini/gemini-cli/pull/21561)
- [Gemini CLI: custom API version for enterprise proxy endpoints](https://github.com/google-gemini/gemini-cli/issues/16173)
- [Netskope: Generative AI global block (community)](https://community.netskope.com/generative-ai-general-127/generative-ai-global-block-6116)
- [Netskope: block Claude web and desktop, allow Claude CLI (HTTP header policy guide)](https://community.netskope.com/generative-ai-anthropic-claude-176/block-claude-web-and-desktop-allow-claude-cli-on-windows-netskope-http-header-policy-guide-8605)
