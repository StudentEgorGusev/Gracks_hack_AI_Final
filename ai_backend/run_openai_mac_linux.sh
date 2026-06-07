#!/usr/bin/env bash
set -euo pipefail

if [ ! -f ".env" ]; then
  cp .env.example .env
  echo "Создан файл .env. Откройте его, вставьте OPENAI_API_KEY и запустите скрипт еще раз."
  exit 1
fi

set -a
. ./.env
set +a

if [ -z "${OPENAI_API_KEY:-}" ] || [ "${OPENAI_API_KEY:-}" = "YOUR_OPENAI_API_KEY" ]; then
  echo "В файле .env не указан настоящий OPENAI_API_KEY. Откройте .env и замените YOUR_OPENAI_API_KEY на ваш ключ."
  exit 1
fi

if [ ! -d ".venv" ]; then
  python3 -m venv .venv
fi
. .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
