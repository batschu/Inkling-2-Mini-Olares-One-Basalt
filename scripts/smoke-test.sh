#!/usr/bin/env bash
set -euo pipefail

HOST="${1:-http://127.0.0.1:8080}"
KEY="$(tr -d '\r\n' < /etc/llama/api-key)"

echo "== 1. Models & context metadata =="
curl -sf -H "Authorization: Bearer $KEY" "$HOST/v1/models" | jq '.data[0] | {id, n_ctx: .meta.n_ctx, modalities: .architecture.input_modalities}'

echo "== 2. Quick decode test =="
curl -sf -H "Authorization: Bearer $KEY" -H "Content-Type: application/json" \
  "$HOST/v1/chat/completions" \
  -d '{
    "model": "inkling-2-mini",
    "temperature": 0.0,
    "max_tokens": 128,
    "messages": [{"role": "user", "content": "Write a 5-line Python function to compute Fibonacci numbers iteratively."}]
  }' | jq '{model, usage, content: .choices[0].message.content}'
