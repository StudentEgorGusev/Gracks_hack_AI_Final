from __future__ import annotations

import json
import re
from typing import Any

import httpx

from .preprocessing import build_model_payload, clean_text
from .prompting import build_input, build_instructions
from .schemas import ExplainRequest, ExplainResponse, MiniQuiz
from .settings import Settings


class AIProviderError(RuntimeError):
    pass


def generate_explanation(request: ExplainRequest, settings: Settings) -> ExplainResponse:
    payload = build_model_payload(request, max_mistakes=settings.max_mistakes)

    if settings.provider == "mock":
        raw = _mock_response(payload)
        return _to_response(raw, provider="mock", model="rule-based-demo")

    if settings.provider == "openai":
        raw = _openai_response(payload, settings)
        return _to_response(raw, provider="openai", model=settings.openai_model)

    raise AIProviderError(
        f"Unknown AI_PROVIDER={settings.provider!r}. Use 'openai' or 'mock'."
    )


def _openai_response(payload: dict[str, Any], settings: Settings) -> dict[str, Any]:
    if not settings.openai_api_key:
        raise AIProviderError("OPENAI_API_KEY is required when AI_PROVIDER=openai.")

    request_body = {
        "model": settings.openai_model,
        "instructions": build_instructions(),
        "input": build_input(payload),
        "max_output_tokens": settings.max_output_tokens,
    }

    try:
        response = httpx.post(
            "https://api.openai.com/v1/responses",
            headers={
                "Authorization": f"Bearer {settings.openai_api_key}",
                "Content-Type": "application/json",
            },
            json=request_body,
            timeout=settings.openai_timeout_s,
        )
    except httpx.HTTPError as exc:
        raise AIProviderError(f"OpenAI request failed: {exc}") from exc

    if response.status_code >= 400:
        try:
            detail = response.json()
        except json.JSONDecodeError:
            detail = response.text[:500]
        raise AIProviderError(f"OpenAI API returned {response.status_code}: {detail}")

    data = response.json()
    output_text = _extract_output_text(data)
    if not output_text:
        raise AIProviderError("OpenAI response did not contain output text.")
    return _parse_json_output(output_text)


def _extract_output_text(data: dict[str, Any]) -> str:
    if isinstance(data.get("output_text"), str):
        return data["output_text"]

    chunks: list[str] = []
    for item in data.get("output", []) or []:
        for content in item.get("content", []) or []:
            if isinstance(content, dict):
                text = content.get("text") or content.get("output_text")
                if isinstance(text, str):
                    chunks.append(text)
    return "\n".join(chunks).strip()


def _parse_json_output(text: str) -> dict[str, Any]:
    cleaned = text.strip()
    cleaned = re.sub(r"^```(?:json)?\s*", "", cleaned, flags=re.IGNORECASE)
    cleaned = re.sub(r"\s*```$", "", cleaned)

    try:
        parsed = json.loads(cleaned)
    except json.JSONDecodeError:
        match = re.search(r"\{.*\}", cleaned, flags=re.DOTALL)
        if not match:
            raise AIProviderError("Model output is not valid JSON.")
        parsed = json.loads(match.group(0))

    if not isinstance(parsed, dict):
        raise AIProviderError("Model output JSON must be an object.")
    return parsed


def _mock_response(payload: dict[str, Any]) -> dict[str, Any]:
    planet_name = payload["planet"]["name"]
    task_title = payload["task"]["title"]
    mistakes = payload.get("mistakes", [])

    if not mistakes:
        return {
            "title": "Космический повтор",
            "summary": f"Ты прошёл задание «{task_title}» на планете {planet_name}. Ошибок не найдено, поэтому Grax просто закрепит главную мысль.",
            "theory_blocks": [
                "Когда отвечаешь, сначала остановись и проверь: что именно спрашивают? Так мозг не летит на автопилоте.",
                "Если видишь факт, мнение, рекламу или просьбу о данных, ищи подсказки в словах: кто говорит, зачем говорит и можно ли это проверить.",
            ],
            "practice_tips": [
                "Читай вопрос до конца.",
                "Ищи слова-подсказки.",
                "Перед ответом спроси себя: это можно проверить?",
            ],
            "mini_quiz": {
                "question": "Что лучше сделать перед ответом?",
                "options": ["Угадать", "Проверить подсказки", "Закрыть глаза"],
                "correct_answer": "Проверить подсказки",
            },
        }

    first = mistakes[0]
    selected = first.get("selected_answer", "другой ответ")
    correct = first.get("correct_answer", "правильный ответ")
    question = first.get("question", "вопрос")

    theory_blocks = []
    for index, mistake in enumerate(mistakes[:3], start=1):
        base = mistake.get("base_explanation") or "Смотри на смысл вопроса и сравни его с вариантами ответа."
        theory_blocks.append(
            f"Ошибка {index}: в вопросе «{clean_text(mistake.get('question'), 160)}» ты выбрал «{clean_text(mistake.get('selected_answer'), 80)}». Верный ориентир: «{clean_text(mistake.get('correct_answer'), 80)}». {clean_text(base, 220)}"
        )

    return {
        "title": "Разбор с Grax",
        "summary": f"Я нашёл {len(mistakes)} ошибк{'у' if len(mistakes) == 1 else 'и'} в задании «{task_title}». Это не страшно: ошибки показывают, где нужно включить космический фонарик внимания.",
        "theory_blocks": theory_blocks,
        "practice_tips": [
            "Сначала найди главное слово в вопросе.",
            "Сравни свой ответ с правильным и спроси: чем они отличаются?",
            "Не спеши: один спокойный вдох часто спасает от случайной ошибки.",
        ],
        "mini_quiz": {
            "question": f"В похожем вопросе «{clean_text(question, 90)}» какой ответ был верным?",
            "options": [clean_text(selected, 60), clean_text(correct, 60), "Нужно угадать"],
            "correct_answer": clean_text(correct, 60),
        },
    }


def _to_response(raw: dict[str, Any], provider: str, model: str) -> ExplainResponse:
    theory_blocks = _as_string_list(raw.get("theory_blocks"), max_items=4)
    practice_tips = _as_string_list(raw.get("practice_tips"), max_items=5)

    if not theory_blocks:
        theory_blocks = ["Давай повторим тему маленькими шагами и попробуем ещё раз."]
    if not practice_tips:
        practice_tips = ["Читай вопрос медленно и ищи подсказки."]

    mini_quiz_raw = raw.get("mini_quiz") if isinstance(raw.get("mini_quiz"), dict) else {}
    options = _as_string_list(mini_quiz_raw.get("options"), max_items=4)
    if len(options) < 2:
        options = ["Проверить подсказки", "Угадать"]

    correct_answer = clean_text(mini_quiz_raw.get("correct_answer"), 160) or options[0]
    if correct_answer not in options:
        options = (options + [correct_answer])[:4]

    return ExplainResponse(
        title=clean_text(raw.get("title"), 120) or "Разбор с Grax",
        summary=clean_text(raw.get("summary"), 900)
        or "Grax подготовил короткое объяснение по заданию.",
        theory_blocks=theory_blocks,
        practice_tips=practice_tips,
        mini_quiz=MiniQuiz(
            question=clean_text(mini_quiz_raw.get("question"), 260)
            or "Что поможет ответить правильно?",
            options=options,
            correct_answer=correct_answer,
        ),
        provider=provider,
        model=model,
    )


def _as_string_list(value: Any, max_items: int) -> list[str]:
    if not isinstance(value, list):
        return []
    result: list[str] = []
    for item in value[:max_items]:
        text = clean_text(str(item), 700)
        if text:
            result.append(text)
    return result
