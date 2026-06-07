# Метрики качества и производительности

## Что оцениваем

AI Tutor - LLM-система, поэтому точность нельзя мерить обычной accuracy по одному правильному классу. В MVP используется рубрика качества, которая проверяет, подходит ли ответ для детского обучающего приложения.

## Датасет

Файл: `ai_backend/data/eval_dataset.jsonl`.

В датасете 3 тестовых кейса:

1. Ошибка в различении факта и мнения.
2. Ошибка в задании с пропуском.
3. Задание без ошибок.

Каждый кейс содержит:

- входной `ExplainRequest`;
- ожидаемые ключевые слова, которые должны появиться в объяснении;
- контекст планеты и задания.

## Метрики

| Метрика | Смысл |
|---|---|
| `success_rate` | Доля кейсов, где endpoint вернул HTTP 200. |
| `keyword_coverage` | Доля ожидаемых ключевых слов, найденных в ответе. |
| `structure_ok` | Ответ содержит обязательные поля: title, summary, theory_blocks, practice_tips, mini_quiz. |
| `length_ok` | Ответ не слишком короткий и не слишком длинный для ребенка. |
| `safe_tone` | В ответе нет слов, которые звучат обвиняюще или грубо. |
| `has_quiz` | Есть мини-вопрос для закрепления. |
| `avg_rubric_score` | Среднее по пяти quality-метрикам. |
| `latency_ms_avg`, `latency_ms_p95` | Средняя и p95 задержка на eval-наборе. |

## Команда запуска

```bash
cd ai_backend
PYTHONPATH=. python scripts/evaluate.py
```

## Текущий результат mock-provider

Файл результата: `ai_backend/metrics/results.json`.

```json
{
  "case_count": 3,
  "success_rate": 1.0,
  "avg_rubric_score": 0.978,
  "latency_ms_avg": 19.34,
  "latency_ms_p95": 48.0
}
```

Интерпретация:

- `success_rate = 1.0`: все тестовые запросы обработаны без ошибок.
- `avg_rubric_score = 0.978`: структура, тон, длина и мини-вопрос проходят проверку; один кейс не набрал все ключевые слова, что нормально для маленького demo-датасета.
- Latency mock-provider очень низкая, потому что модель не вызывается. Для реального OpenAI provider latency будет зависеть от сети и текущей нагрузки API.

## Замер latency endpoint вручную

```bash
curl -s http://127.0.0.1:8000/health
curl -s -X POST http://127.0.0.1:8000/explain \
  -H "Content-Type: application/json" \
  --data @data/example_request.json
```

## Базовый нагрузочный тест

Сначала запустить backend:

```bash
AI_PROVIDER=mock uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Затем:

```bash
python scripts/load_test.py --url http://127.0.0.1:8000/explain --requests 50 --concurrency 10
```

Ожидаемо mock-provider выдерживает такой тест без внешних API-вызовов. Для OpenAI provider узкое место - лимиты и latency внешней LLM.

Текущий результат mock-нагрузки сохранен в `ai_backend/metrics/load_test_mock.json`:

```json
{
  "requests": 20,
  "concurrency": 5,
  "success_rate": 1.0,
  "rps": 38.8,
  "latency_ms_avg": 127.06,
  "latency_ms_p50": 85.91,
  "latency_ms_p95": 257.31,
  "status_codes": {
    "200": 20
  }
}
```

Интерпретация: при 5 параллельных клиентах demo-provider обработал все 20 запросов без ошибок. В реальном `openai` режиме производительность будет ограничена внешним API, сетью и rate limits.

## Оценка стоимости OpenAI provider

Модель по умолчанию: `gpt-5.4-nano`.

Примерная длина одного запроса:

- input: около 2 000 tokens;
- output: около 700 tokens.

По цене `$0.75 / 1M input tokens` и `$4.50 / 1M output tokens` оценка:

- input: 2 000 / 1 000 000 * 0.75 = `$0.0015`;
- output: 700 / 1 000 000 * 4.50 = `$0.00315`;
- всего: около `$0.00465` за один разбор, то есть около `$4.65` за 1 000 разборов.

Реальная стоимость зависит от фактического числа tokens и выбранной модели.

## Поведение на длинных запросах

Backend защищается от длинных входов:

- Pydantic ограничивает длину полей.
- `MAX_MISTAKES` ограничивает количество ошибок, отправляемых модели.
- `clean_text()` удаляет лишние пробелы, `\x00` и обрезает длинный текст.
- `deduplicate_mistakes()` не отправляет повторяющиеся ошибки.
