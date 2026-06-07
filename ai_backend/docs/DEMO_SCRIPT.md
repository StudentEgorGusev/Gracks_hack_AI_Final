# Сценарий демонстрации

## Подготовка backend

Режим без API-ключа:

```bash
cd ai_backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
AI_PROVIDER=mock uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Реальный ML-режим:

```bash
cd ai_backend
cp .env.example .env
# заполнить OPENAI_API_KEY в .env
export AI_PROVIDER=openai
export OPENAI_API_KEY="..."
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

## Подготовка Flutter

Android emulator:

```bash
flutter pub get
flutter run --dart-define=AI_TUTOR_BASE_URL=http://10.0.2.2:8000
```

iOS simulator / desktop:

```bash
flutter run --dart-define=AI_TUTOR_BASE_URL=http://127.0.0.1:8000
```

