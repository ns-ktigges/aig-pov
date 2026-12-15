#!/usr/bin/env bash
# Send one prompt to Claude through the AI Gateway and show the full response.
# Author: Kevin Tigges
#
# Usage:
#   ./claude_test.sh "Say hello in five words."
#   ./claude_test.sh "TEST00000"
#
# Reads AIG_BASE_URL, AIG_API_KEY and AIG_CLAUDE_SLUG from .env.
# AIG_CLAUDE_MODEL is optional (defaults to claude-opus-4-6).

set -euo pipefail
cd "$(dirname "$0")"

# Load .env into this script only
set -a
# shellcheck disable=SC1091
source .env
set +a

PROMPT="${1:-Say hello in five words.}"
MODEL="${AIG_CLAUDE_MODEL:-claude-opus-4-6}"

: "${AIG_BASE_URL:?AIG_BASE_URL is not set in .env}"
: "${AIG_API_KEY:?AIG_API_KEY is not set in .env}"
: "${AIG_CLAUDE_SLUG:?AIG_CLAUDE_SLUG is not set in .env (use the slug of your Anthropic provider)}"

# Let python build the JSON so quotes in the prompt can't break it
BODY="$(python3 -c 'import json,sys; print(json.dumps({"model": sys.argv[1], "max_tokens": 50, "messages": [{"role": "user", "content": sys.argv[2]}]}))' "$MODEL" "$PROMPT")"

echo "Slug:   $AIG_CLAUDE_SLUG"
echo "Model:  $MODEL"
echo "Prompt: $PROMPT"
echo "-----"

curl -sk -i "$AIG_BASE_URL/v1/messages" \
  -H "Content-Type: application/json" \
  -H "anthropic-version: 2023-06-01" \
  -H "x-ns-aig-apikey: $AIG_API_KEY" \
  -H "x-ns-aig-slug: $AIG_CLAUDE_SLUG" \
  -d "$BODY"
echo
