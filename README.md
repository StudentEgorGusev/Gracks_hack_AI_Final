# Grax / education_game с AI Tutor

Развивающая Flutter-игра для детей c ML функцией: персональный `ИИ-разбор ошибок` после прохождения задания на планете.

## Что делает ИИ

После завершения задания приложение сохраняет ошибки ребенка: вопрос, выбранный ответ, правильный ответ и базовое объяснение. На экране завершенного задания появляется кнопка `ИИ-разбор`. При нажатии приложение отправляет ошибки в backend, а backend генерирует короткое объяснение детским языком:

- что было непонятно;
- почему правильный ответ отличается от выбранного;
- мини-теорию по теме;
- 2-3 совета;
- маленький вопрос для закрепления.

## Почему проект соответствует заданию

| Требование | Где реализовано |
|---|---|
| Рабочий сервис / приложение с ML | Flutter app + FastAPI AI backend, `POST /explain` |
| Использование ML-модели | `AI_PROVIDER=openai`, OpenAI Responses API, модель по умолчанию `gpt-5.4-nano` |
| Обоснование выбора модели | `ai_backend/docs/MVP_AND_REQUIREMENTS.md` |
| Метрики качества и интерпретация | `ai_backend/docs/METRICS.md`, `ai_backend/scripts/evaluate.py` |
| Архитектурная схема | `ai_backend/docs/ARCHITECTURE.md` |
| Формализованные требования и MVP | `ai_backend/docs/MVP_AND_REQUIREMENTS.md` |
| Демонстрация работы | `ai_backend/docs/DEMO_SCRIPT.md` |
| Тесты | `ai_backend/tests/`, `test/widget_test.dart` |
| Воспроизводимый запуск | `requirements.txt`, `ai_backend/.env.example`, `ai_backend/Dockerfile`, `docker-compose.yml` |

## Структура проекта

```text
.
├── lib/                         # Flutter-приложение
│   ├── config/ai_config.dart     # адрес AI backend через --dart-define
│   ├── models/learning_mistake.dart
│   ├── models/ai_tutor_response.dart
│   ├── screens/ai_tutor_screen.dart
│   ├── services/ai_tutor_service.dart
│   ├── services/storage_service.dart
│   └── widgets/*task_widget.dart # сбор ошибок в заданиях
├── ai_backend/                   # FastAPI backend для ИИ
│   ├── app/                      # API, schemas, preprocessing, prompt, LLM provider
│   ├── data/                     # example_request + eval dataset
│   ├── docs/                     # architecture, MVP, metrics, demo script
│   ├── scripts/                  # evaluate.py, load_test.py
│   ├── tests/                    # pytest tests
│   ├── Dockerfile
│   ├── .env.example
│   └── requirements.txt
├── docker-compose.yml
├── requirements.txt              # прокидывает зависимости backend
└── pubspec.yaml                  # Flutter dependencies, добавлен http
```

## Быстрый запуск backend без API-ключа

Этот режим нужен для проверки интерфейса, тестов и демо без затрат. Он не вызывает внешнюю модель, но использует тот же API contract.

```bash
cd ai_backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
AI_PROVIDER=mock uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Проверка:

```bash
curl -s http://127.0.0.1:8000/health
curl -s -X POST http://127.0.0.1:8000/explain \
  -H "Content-Type: application/json" \
  --data @data/example_request.json
```

## Запуск backend с реальной ML-моделью

```bash
cd ai_backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

Заполнить `.env`:

```env
AI_PROVIDER=openai
OPENAI_API_KEY=YOUR_OPENAI_API_KEY
OPENAI_MODEL=gpt-5.4-nano
OPENAI_TIMEOUT_S=30
MAX_OUTPUT_TOKENS=900
MAX_MISTAKES=10
```

Запуск:

```bash
set -a
source .env
set +a
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

## Запуск через Docker

```bash
cd ai_backend
cp .env.example .env
# для mock-режима можно оставить AI_PROVIDER=mock
cd ..
docker compose up --build
```

## Запуск Flutter-приложения

Android emulator использует `10.0.2.2`, чтобы обратиться к backend на компьютере:

```bash
flutter pub get
flutter run --dart-define=AI_TUTOR_BASE_URL=http://10.0.2.2:8000
```

iOS simulator или desktop:

```bash
flutter run --dart-define=AI_TUTOR_BASE_URL=http://127.0.0.1:8000
```

Для физического телефона нужно указать IP компьютера в локальной сети:

```bash
flutter run --dart-define=AI_TUTOR_BASE_URL=http://192.168.1.10:8000
```

## Основной пользовательский флоу

1. Запустить backend.
2. Запустить Flutter app.
3. Выбрать планету.
4. Пройти задание и сделать хотя бы одну ошибку.
5. Завершить задание.
6. В списке заданий нажать `ИИ-разбор`.
7. Посмотреть персональное объяснение, советы и мини-вопрос.

## Переменные окружения backend

| Переменная | Значение по умолчанию | Описание |
|---|---|---|
| `AI_PROVIDER` | `mock` | `mock` для локального demo, `openai` для реальной модели. |
| `OPENAI_API_KEY` | пусто | API-ключ. Нужен только для `AI_PROVIDER=openai`. |
| `OPENAI_MODEL` | `gpt-5.4-nano` | Модель OpenAI. |
| `OPENAI_TIMEOUT_S` | `30` | Timeout запроса к OpenAI. |
| `MAX_OUTPUT_TOKENS` | `900` | Ограничение длины ответа модели. |
| `MAX_MISTAKES` | `10` | Сколько ошибок максимум отправлять модели. |
| `CORS_ORIGINS` | `*` | Разрешенные origins для web-клиента. |

## Тесты

Backend:

```bash
cd ai_backend
PYTHONPATH=. pytest -q
```

Ожидаемый результат в текущей версии:

```text
7 passed
```

Flutter unit tests:

```bash
flutter test
```

## Метрики качества

```bash
cd ai_backend
PYTHONPATH=. python scripts/evaluate.py
```

Текущий результат mock-provider сохранен в `ai_backend/metrics/results.json`:

```json
{
  "case_count": 3,
  "success_rate": 1.0,
  "avg_rubric_score": 0.978,
  "latency_ms_avg": 19.34,
  "latency_ms_p95": 48.0
}
```

Подробная интерпретация: `ai_backend/docs/METRICS.md`.

## Нагрузочный тест

Сначала запустить backend, затем:

```bash
cd ai_backend
python scripts/load_test.py --url http://127.0.0.1:8000/explain --requests 50 --concurrency 10
```

В текущей проверке mock-provider на 20 запросах / concurrency 5: `success_rate=1.0`, `rps=38.8`, `p95=257.31 ms`. Полный результат: `ai_backend/metrics/load_test_mock.json`.