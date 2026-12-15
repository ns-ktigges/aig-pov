# LM Studio CLI (`lms`) Cheat Sheet

A quick-reference guide for managing LM Studio headless over SSH on macOS, tailored for local inference testing behind **Netskope AI Gateway (AIG)**.

## 1. First-Time SSH Setup

If `lms` is not in your `$PATH` when connecting over SSH, run the bootstrap command once and reload your shell profile:

```bash
~/.lmstudio/bin/lms bootstrap
source ~/.zshrc
lms --version
```

## 2. Headless Service & API Server Management

> **Network Binding Note:** Always pass `--bind 0.0.0.0` when starting the server over SSH so your Netskope AI Gateway appliance can reach the Mac over your LAN. Without `--bind`, LM Studio defaults to `127.0.0.1` (localhost only).

| Task | Command | Notes |
| :--- | :--- | :--- |
| **Start headless service** | `lms daemon up` | Required when the macOS GUI app is not running. |
| **Check service status** | `lms daemon status` | Confirms the background engine is active. |
| **Start API server (LAN)** | `lms server start --bind 0.0.0.0 --port 1234` | Listens on all LAN interfaces on port `1234`. |
| **Start with CORS enabled** | `lms server start --bind 0.0.0.0 --port 1234 --cors` | Allows browser-based apps to call the API directly. |
| **Check server status** | `lms server status` | Displays listening port, bind status, and state. |
| **Stop API server** | `lms server stop` | Stops the HTTP server while leaving the daemon running. |
| **Stream live API logs** | `lms log stream` | Tails real-time requests, headers, and completions in SSH. |

* **Authentication:** Token enforcement and API keys configured in the GUI (**Developer > Server Settings > Require Authentication**) are saved to disk and automatically enforced when starting the server via `lms server start`.

## 3. Model Listing, Downloading & Memory Management

| Task | Command | Notes |
| :--- | :--- | :--- |
| **List downloaded models** | `lms ls` | Displays all models on disk with their exact `model_key` and size. |
| **List loaded models** | `lms ps` | Displays models currently in memory, their API `id`, and RAM usage. |
| **Search & download model** | `lms get <query>` | Interactive search and download (e.g., `lms get gemma-4`). |
| **Load model (default)** | `lms load <model_key>` | Loads a model into Apple Silicon unified memory. |
| **Load with custom API ID** | `lms load <model_key> --identifier "aig-demo-model"` | Exposes a fixed `"id"` via `/v1/models` so you can swap underlying models without editing client scripts. |
| **Load with GPU & context** | `lms load <model_key> --gpu max --context-length 8192` | Forces full Metal/GPU offload and sets the context window. |
| **Load with idle timeout** | `lms load <model_key> --ttl 3600` | Auto-unloads the model after `3600` seconds of inactivity. |
| **Estimate memory usage** | `lms load --estimate-only <model_key>` | Calculates memory footprint without loading weights into RAM. |
| **Unload specific model** | `lms unload <model_key>` | Frees unified memory for a single loaded model. |
| **Unload all models** | `lms unload --all` | Unloads every active model from memory. |
| **Import local GGUF file** | `lms import /path/to/model.gguf` | Imports an external `.gguf` file into LM Studio's library. |

## 4. Runtime & Interactive Testing

| Task | Command | Notes |
| :--- | :--- | :--- |
| **Interactive CLI chat** | `lms chat` | Starts an interactive terminal chat session (or `lms chat <model_key>`). |
| **List inference engines** | `lms runtime ls` | Shows installed `mlx` and `llama.cpp` runtime versions. |
| **Update inference engines** | `lms runtime update` | Updates MLX and llama.cpp runtimes from the CLI. |

## 5. Quick SSH Lab Startup & Live Monitoring

### Start the Server and Load a Model

```bash
lms daemon up
lms server start --bind 0.0.0.0 --port 1234
lms ls
lms load <your-model-key> --gpu max --context-length 8192 --identifier "aig-demo-model"
lms ps
```

### Watch Incoming Netskope AI Gateway Traffic Live

Open a second SSH session to your Mac and run:

```bash
lms log stream
```

## 6. Web API `curl` Commands (`LOCAL_LLM_API_KEY`)

Export your environment variables once in your shell session (using single quotes so `zsh` treats special characters like `!`, `;`, or `$` literally):

```bash
export LOCAL_LLM_HOST='http://192.168.100.78:1234'
export LOCAL_LLM_API_KEY='your-lmstudio-token-here'
export LOCAL_LLM_MODEL='aig-demo-model'
```

### List Available Models (`/v1/models`)

```bash
curl -s "$LOCAL_LLM_HOST/v1/models" \
  -H "Authorization: Bearer $LOCAL_LLM_API_KEY"
```

### Basic Chat Completion (`/v1/chat/completions`)

```bash
curl -s "$LOCAL_LLM_HOST/v1/chat/completions" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $LOCAL_LLM_API_KEY" \
  -d "{
    \"model\": \"$LOCAL_LLM_MODEL\",
    \"messages\": [
      {\"role\": \"user\", \"content\": \"Confirm you are online and reply with one sentence.\"}
    ],
    \"temperature\": 0.7
  }"
```

### Chat Completion with System Prompt & Token Limit

```bash
curl -s "$LOCAL_LLM_HOST/v1/chat/completions" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $LOCAL_LLM_API_KEY" \
  -d "{
    \"model\": \"$LOCAL_LLM_MODEL\",
    \"messages\": [
      {\"role\": \"system\", \"content\": \"You are a concise network security assistant.\"},
      {\"role\": \"user\", \"content\": \"Explain what a reverse proxy does in two bullet points.\"}
    ],
    \"max_tokens\": 150,
    \"temperature\": 0.3
  }"
```

### Streaming Response (`stream: true`)

Use `-N` (`--no-buffer`) with `curl` so Server-Sent Events (SSE) tokens print to your terminal in real time:

```bash
curl -s -N "$LOCAL_LLM_HOST/v1/chat/completions" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $LOCAL_LLM_API_KEY" \
  -d "{
    \"model\": \"$LOCAL_LLM_MODEL\",
    \"messages\": [
      {\"role\": \"user\", \"content\": \"Write a short haiku about packet inspection.\"}
    ],
    \"stream\": true
  }"
```

### Generate Embeddings (`/v1/embeddings`)

Useful if you also load an embedding model for RAG demos:

```bash
curl -s "$LOCAL_LLM_HOST/v1/embeddings" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $LOCAL_LLM_API_KEY" \
  -d "{
    \"model\": \"$LOCAL_LLM_MODEL\",
    \"input\": \"Netskope AI Gateway inspects application-to-model API traffic.\"
  }"
```

### Calling LM Studio Through Netskope AI Gateway

Once LM Studio is registered as a custom provider in Netskope AI Gateway (with `LOCAL_LLM_API_KEY` stored in the Netskope provider key vault), clients authenticate using the Netskope gateway token instead of the local LM Studio token:

```bash
export AIG_BASE_URL='https://<aig-fqdn>'   # no trailing slash
export AIG_API_KEY='your-netskope-gateway-token'
export AIG_PROVIDER_SLUG='cust-local-lmstudio'

curl -k -s "$AIG_BASE_URL/v1/chat/completions" \
  -H "Content-Type: application/json" \
  -H "x-ns-aig-apikey: $AIG_API_KEY" \
  -H "x-ns-aig-slug: $AIG_PROVIDER_SLUG" \
  -d "{
    \"model\": \"$LOCAL_LLM_MODEL\",
    \"messages\": [
      {\"role\": \"user\", \"content\": \"Verify end-to-end routing through Netskope AI Gateway.\"}
    ]
  }"
```