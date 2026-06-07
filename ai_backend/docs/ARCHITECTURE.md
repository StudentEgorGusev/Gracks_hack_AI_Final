# Архитектура Grax AI Tutor

## Назначение

AI Tutor добавляет в мобильную игру персональный разбор ошибок после завершения задания. Мобильное приложение не хранит API-ключ и не обращается к LLM напрямую. Оно отправляет только учебный контекст и список ошибок в небольшой backend-сервис, а backend уже вызывает ML-модель и возвращает готовый текст для ребенка.

## C4 / Component diagram

```mermaid
flowchart TD
    Child[Ребенок] --> Flutter[Flutter app: education_game]
    Flutter --> MistakeCapture[Capture mistakes in task widgets]
    MistakeCapture --> LocalStorage[SharedPreferences: task_mistakes]
    Flutter --> AiScreen[AI Tutor screen]
    AiScreen --> AiService[Dart AiTutorService]
    AiService -->|POST /explain| Api[FastAPI backend]

    subgraph Backend[ai_backend]
      Api --> Validation[Pydantic validation]
      Validation --> Preprocess[Preprocessing: clean, truncate, deduplicate]
      Preprocess --> Prompt[Prompt builder]
      Prompt --> Provider{AI_PROVIDER}
      Provider -->|openai| OpenAI[OpenAI Responses API]
      Provider -->|mock| Mock[Rule-based demo provider]
      OpenAI --> Postprocess[JSON parse + postprocess]
      Mock --> Postprocess
      Postprocess --> Api
    end

    Api -->|ExplainResponse JSON| AiService
    AiService --> AiScreen
```

## Слои и ответственность

| Слой | Файлы | Ответственность |
|---|---|---|
| Mobile UI | `lib/screens/ai_tutor_screen.dart`, `lib/widgets/planet_tasks_bottom_sheet.dart` | Показывает кнопку `ИИ-разбор`, экран загрузки, ошибки, карточки объяснения, мини-вопрос. |
| Mobile domain | `lib/models/learning_mistake.dart`, `lib/models/ai_tutor_response.dart` | Описывает ошибку пользователя и ответ ИИ. |
| Mobile integration | `lib/services/ai_tutor_service.dart`, `lib/config/ai_config.dart` | Формирует API-запрос, отправляет его в backend, обрабатывает timeout и ошибки сети. |
| Backend API | `ai_backend/app/main.py`, `ai_backend/app/schemas.py` | REST API, валидация входа/выхода, HTTP-ошибки, CORS. |
| Backend business logic | `ai_backend/app/preprocessing.py` | Очистка текста, дедупликация ошибок, ограничение длины и количества ошибок. |
| Backend ML layer | `ai_backend/app/prompting.py`, `ai_backend/app/llm_client.py` | Prompt, выбор провайдера, вызов LLM, fallback mock-provider, парсинг JSON. |
| Quality / evaluation | `ai_backend/scripts/evaluate.py`, `ai_backend/data/eval_dataset.jsonl`, `ai_backend/tests/` | Unit-тесты, измерение качества и latency, тестовый датасет. |
| Infrastructure | `ai_backend/Dockerfile`, `docker-compose.yml`, `.env.example` | Воспроизводимый запуск backend. |

## API contract

### `GET /health`

Проверяет, что backend запущен.

Response:

```json
{
  "status": "ok",
  "provider": "mock",
  "model": "rule-based-demo"
}
```

### `POST /explain`

Input содержит возраст ребенка, планету, задание, ошибки и контекст задания.

Output содержит заголовок, краткое объяснение, блоки теории, советы, мини-вопрос, модель и latency.

## Почему backend, а не локальная модель в Flutter

1. Простая интеграция: не нужно собирать локальную LLM под Android/iOS.
2. Безопасность: `OPENAI_API_KEY` остается на сервере, а не внутри APK.
3. Качество: LLM лучше адаптирует объяснение под конкретные ошибки, чем набор шаблонов.
4. Расширяемость: модель можно заменить через `AI_PROVIDER` и `OPENAI_MODEL` без переписывания Flutter UI.

## Заменяемость модели

Точка замены - `ai_backend/app/llm_client.py`:

- `AI_PROVIDER=mock` - детерминированный provider для тестов и демо без интернета.
- `AI_PROVIDER=openai` - реальный вызов OpenAI Responses API.

Чтобы подключить другую модель, достаточно добавить новый provider в `generate_explanation()` и сохранить тот же `ExplainResponse` contract.

## Узкие места

1. Внешний LLM API: latency и rate limits.
2. JSON-ответ модели: модель может вернуть невалидный JSON, поэтому реализован парсинг и postprocessing.
3. Сеть между мобильным приложением и backend: обработаны timeout и недоступность backend.
4. Стоимость: каждый реальный разбор через API стоит денег, поэтому для локального демо есть `mock`.

## Масштабирование

- Запуск нескольких backend-инстансов за reverse proxy/load balancer.
- Кэширование ответов по `task_id + mistakes_hash`, чтобы повторные разборы не вызывали LLM заново.
- Очередь задач для пиковых нагрузок, если ответы можно готовить асинхронно.
- Rate limiting по пользователю/устройству.
- Наблюдаемость: логировать latency, provider, model, HTTP status, но не личные данные ребенка.

## Риски и ограничения

- LLM может дать неточное или слишком длинное объяснение. Снижение риска: строгий prompt, JSON contract, postprocessing, eval-набор.
- Нельзя отправлять персональные данные ребенка. В текущем MVP отправляются только учебные ошибки и контекст задания.
- Для работы реального LLM нужен API-ключ и интернет.
- Mock-provider не является ML-моделью и нужен только для тестов; на защите реальный режим должен запускаться с `AI_PROVIDER=openai`.
