# Netskope AI Gateway demo: setup guide

**Last updated:** 2026-12-07 12:51:55 MST (UTC-0700)

A step-by-step guide to configure the Netskope AI Gateway (AIG), run the demo, and make the gateway the only approved way to use AI. It is split into short documents. Read them in order the first time.

| # | Document | What's in it |
|---|---|---|
| 1 | [Overview and use cases](docs/01-overview-and-use-cases.md) | What AIG is, who uses it and how, the six demo scenarios |
| 2 | [Architecture reference](docs/02-architecture-reference.md) | Configuration objects, request flow, AI Schema, actions |
| 3 | [Gateway setup](docs/03-gateway-setup.md) | Worksheet, LM Studio, providers (local, Claude, Gemini), token groups, provider keys |
| 4 | [Policies](docs/04-policies.md) | DLP profiles and policies, guardrails, rate limit, events |
| 4a | [Dry run with the script](docs/04a-dry-run-script.md) | What `aig_demo.py` sends, checks and expects in each of the six scenarios |
| 4b | [Dry run by hand](docs/04b-dry-run-manual.md) | Set up and test the local LLM, Claude and Gemini without the script |
| 4c | [Dry run on Windows](docs/04c-windows.md) | Running the script and the curl commands on Windows, and loading `.env` |
| 5 | [Block all other AI](docs/05-block-all-other-ai.md) | Netskope real-time policies and firewall rules so the gateway is the only path |
| 6 | [Connect clients and tools](docs/06-connect-clients-and-tools.md) | Which clients can use the gateway, how to configure them, what "authorized" means |
| 7 | [Troubleshooting and talk track](docs/07-troubleshooting-and-talk-track.md) | Symptom table, customer talk track, sources |

Companion files:
- [CURL_CHEATSHEET.md](CURL_CHEATSHEET.md): curl calls for every scenario and provider
- [lm_studio_cli_cheat_sheet.md](lm_studio_cli_cheat_sheet.md): LM Studio CLI and API reference
- [WHY_AI_GATEWAY.md](WHY_AI_GATEWAY.md): the business case
- [.env.example](.env.example): settings for `aig_demo.py` and the curls
