# 2. Architecture reference

Background for the setup steps. Skim it once; come back when a step says "see" something here.

## Configuration objects and where they live

```
 SETTINGS > Security Cloud Platform > AI Gateway
 ┌──────────────────────────┐      ┌─────────────────────────────┐
 │ AI PROVIDER              │      │ AUTHENTICATION TOKEN & GROUP │
 │  name  = slug            │      │  Token Group ─┬─ token       │
 │  AI Schema (OpenAI…)     │      │               └─ token       │
 │  host / protocol / port  │      └──────────────┬──────────────┘
 └────────────┬─────────────┘                     │ used as match criteria
              │ used as match criteria            │
              ▼                                   ▼
 ┌─────────────────────────────────────────────────────────────────┐
 │ POLICIES > AI Gateway   (tabs = evaluation sections)            │
 │  Access Control → Threat Protection → DLP → AI Guardrails       │
 │   each section holds Policy Groups, each group holds Policies:  │
 │   Policy = match criteria + Profile + Action                    │
 │            (token group, provider/model, activity)              │
 │            Profile = a DLP Profile  or  the AI Guardrails       │
 └─────────────────────────────────────────────────────────────────┘
 ┌──────────────────────────┐
 │ RATE LIMIT OVERRIDES     │  Settings > …> AI Gateway > Rate Limit
 │  match: provider/model/  │  (a separate mechanism, not a policy)
 │  token group; type; limit│
 └──────────────────────────┘
```

| Object | Where | What it is | How it links |
|---|---|---|---|
| **AI Provider** | Settings > Security Cloud Platform > AI Gateway > AI Providers | An upstream endpoint: name, **AI Schema**, host, protocol/port, certificate | Its name **is** the slug that clients send in `x-ns-aig-slug`. Custom provider names carry a `cust-` prefix |
| **Token Group / Token** | AI Gateway > Authentication Token & Group | Tokens authenticate the app; a group bundles tokens so policies and limits apply to all of them | Clients send a token in `x-ns-aig-apikey`. Created after a provider exists. Check whether a group can be restricted to specific providers. |
| **DLP Profile** | Netskope DLP profiles (the normal Netskope DLP area) | What counts as sensitive (identifiers/patterns) | Selected under **Profile** in a DLP policy. Created in the standard Netskope DLP profile area. |
| **DLP policy** | Policies > AI Gateway > **DLP** tab | Match + DLP Profile + Action | Matches on token group, provider/model, and **Activity** (Prompt, Response, Upload, Download); supports exclusion criteria |
| **AI Guardrails policy** | Policies > AI Gateway > **AI Guardrails** tab | Match + the AI Guardrails profile + Action | Same match criteria but Activity is **Prompt and Response** only |
| **Policy Group** | Inside each tab ("New Policy Group") | A named, positionable container ("before/after" another group). A default group exists | Policies live inside a group and have a position within it |
| **Rate Limit Override** | Settings > Security Cloud Platform > AI Gateway > **Rate Limit** > New Override | A cap on API calls or tokens | Match on provider, model name, token groups (several allowed); **empty = tenant-wide** |
| **Provider key (virtual key)** | Settings > Security Cloud Platform > AI Gateway > Provider > Add Key | The real upstream credential for a provider, stored in the gateway and not shown again | Bound to a token group on its **Bind AI Provider API Key** tab. Clients send only their gateway token; the gateway substitutes the provider key |
| **Custom metadata tags** | "Manage Custom Metadata" on the policies page | Up to 3 tags sent as `x-ns-aig-custom-<tag>` request headers, usable as policy criteria | Optional; not used in this demo |

## How a request is processed

1. App sends `POST /v1/chat/completions` to the gateway with `x-ns-aig-apikey` (token) and `x-ns-aig-slug` (provider).
2. The token resolves to a **Token Group**; the slug resolves to a **Provider**.
3. The gateway evaluates policy **sections in this fixed order**: **Access Control → Threat Protection → DLP → AI Security Guardrails**.
4. **Within a section**, policies run **top to bottom**; the **first match with a terminating action (Block or Replace) stops evaluation** and that action applies.
5. **If nothing matches, the default is Allow.** (So the demo needs no "allow" rule.)
6. The rate-limit override is checked separately; when the cap is hit, the gateway returns **HTTP 429** with your custom response message.
7. Allowed traffic is forwarded to the provider; the response is inspected by policies whose Activity is **Response**; the exchange is logged. (The exact point where the rate-limit check happens relative to the policy sections can vary; it doesn't affect the demo.)

What this means for the demo:
- DLP (section 3) is evaluated **before** Guardrails (section 4). A prompt-injection attempt with no sensitive data passes DLP and is stopped by Guardrails. That's what makes scenario 4 a different control from scenario 2.
- Because the first terminating match wins, **order inside the DLP tab matters** (step 5 in [Policies](04-policies.md)).
- If your tenant already has **Access Control** or **Threat Protection** policies that match your demo token group, they run first and can pre-empt everything below. Check for these before you start.

## The AI Schema setting is critical

When you create a provider you choose an **AI Schema**: "the API format your application calls, not the cloud platform that hosts the model." If it doesn't match, traffic is labelled **Other** and **DLP and guardrails don't inspect it**. "Other" still gets access logs, token authentication and provider-level rate limiting.

For LM Studio set the schema to **OpenAI (Compatible)**. Picking Other would make scenarios 2 to 5 silently do nothing.

## Actions: what each one really does

| Action | Behavior |
|---|---|
| **Monitor** | Logs the activity and lets the request continue **to the next policy**. |
| **Block** | "Immediately terminates the connection and drops the traffic." |
| **Replace** | "Intercepts the response and replaces the content with a custom, administrator-defined message." |

**There is no documented "redact / mask matched text" action.** Replace swaps in an admin-defined message. Whether Replace on a *Prompt* rewrites just the matched values and forwards the rest, or substitutes a whole message, decides what **scenario 3** can show:

- **If Replace masks matched text and the request proceeds**, scenario 3 works as built.
- **If Replace substitutes a custom message**, scenario 3 becomes "Replace with a custom message" (a softer outcome than Block, with its own message), not masking. The honest talk track is then about *Replace vs Block vs Monitor*.

Test it in step 5 and decide then. Don't promise "masking" to a customer until you've seen it.

## Other things that affect the demo

- **Rate limit units are per hour or per day** (not per minute), type **API calls** or **Tokens**, and the type **cannot be changed after creation**. Token limits aren't available for "Other"-schema providers.
- **Rate limit counts persist for the whole window.** After you trigger it once, you'll see 429s until the hour rolls over. Plan the dry run around that (step 7).
- **Which auth header?** This kit sends the token in `x-ns-aig-apikey`. If you get 401s with a valid token, try `Authorization: Bearer <token>` instead.
- **Virtual-key substitution:** the real provider key is stored in the gateway and bound to a token group. If a token group has no key bound, the gateway forwards whatever credential the client supplied, so bind keys before you tell a customer that apps never hold a provider key.
- **Events:** use SkopeIT > AI Gateway Events as the main view, and confirm which columns it offers (step 8). The AI Gateway analytics dashboard and the Rate Limit usage page (by tenant, provider, model and token group) are useful secondary views.

Next: [Gateway setup](03-gateway-setup.md)
