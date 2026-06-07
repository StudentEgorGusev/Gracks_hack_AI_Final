#!/usr/bin/env bash
set -euo pipefail

export AI_PROVIDER=mock
export OPENAI_MODEL=rule-based-demo
export MAX_OUTPUT_TOKENS=700
export MAX_MISTAKES=10
export CORS_ORIGINS="*"

if [ ! -d ".venv" ]; then
  python3 -m venv .venv
fi
. .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
