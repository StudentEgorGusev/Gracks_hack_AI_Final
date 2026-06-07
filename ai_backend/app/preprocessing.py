from __future__ import annotations

import re
from typing import Any

from .schemas import ExplainRequest, Mistake, TaskContextItem

_WS = re.compile(r"\s+")


def clean_text(value: str | None, limit: int = 700) -> str:
    """Normalize user/content text before it is sent to the model."""
    if not value:
        return ""
    cleaned = _WS.sub(" ", value.replace("\x00", " ")).strip()
    if len(cleaned) <= limit:
        return cleaned
    return cleaned[: limit - 1].rstrip() + "…"


def deduplicate_mistakes(mistakes: list[Mistake], max_items: int) -> list[Mistake]:
    seen: set[tuple[str, str, str]] = set()
    result: list[Mistake] = []
    for mistake in mistakes:
        key = (
            clean_text(mistake.question, 120).lower(),
            clean_text(mistake.selected_answer, 80).lower(),
            clean_text(mistake.correct_answer, 80).lower(),
        )
        if key in seen:
            continue
        seen.add(key)
        result.append(
            Mistake(
                question=clean_text(mistake.question),
                task_type=mistake.task_type,
                selected_answer=clean_text(mistake.selected_answer, 260),
                correct_answer=clean_text(mistake.correct_answer, 260),
                base_explanation=clean_text(mistake.base_explanation, 700) or None,
            )
        )
        if len(result) >= max_items:
            break
    return result


def normalize_context(context: list[TaskContextItem]) -> list[TaskContextItem]:
    normalized: list[TaskContextItem] = []
    for item in context[:20]:
        normalized.append(
            TaskContextItem(
                question=clean_text(item.question),
                task_type=item.task_type,
                correct_answer=clean_text(item.correct_answer, 260) or None,
                base_explanation=clean_text(item.base_explanation, 700) or None,
            )
        )
    return normalized


def build_model_payload(request: ExplainRequest, max_mistakes: int) -> dict[str, Any]:
    mistakes = deduplicate_mistakes(request.mistakes, max_items=max_mistakes)
    context = normalize_context(request.task_context)
    return {
        "child_age": request.child_age,
        "planet": {
            "id": clean_text(request.planet.id, 80),
            "name": clean_text(request.planet.name, 80),
            "description": clean_text(request.planet.description, 400),
        },
        "task": {
            "id": clean_text(request.task.id, 120),
            "number": request.task.number,
            "title": clean_text(request.task.title, 120),
        },
        "mistakes": [m.model_dump() for m in mistakes],
        "task_context": [item.model_dump() for item in context],
    }
