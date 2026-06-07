from __future__ import annotations

import json
from typing import Any


RESPONSE_JSON_CONTRACT = {
    "title": "short friendly title in Russian",
    "summary": "2-4 child-friendly sentences about the main idea",
    "theory_blocks": [
        "one short theory block based on the child's mistakes",
        "optional second block",
    ],
    "practice_tips": ["short tip 1", "short tip 2", "short tip 3"],
    "mini_quiz": {
        "question": "one simple check question",
        "options": ["option A", "option B", "option C"],
        "correct_answer": "exact correct option text",
    },
}


def build_instructions() -> str:
    return """
Ты ИИ-наставник Grax в детском обучающем приложении про медиаграмотность и безопасность.
Твоя задача - объяснить ребенку 6-12 лет ошибки после задания.

Правила:
- Пиши только на русском языке.
- Тон: добрый, короткий, поддерживающий, без стыда и оценивания ребенка.
- Используй простые слова, космические метафоры можно, но без длинных сказок.
- Объясняй именно те ошибки, которые пришли во входных данных.
- Не проси личные данные и не давай советов уходить из приложения.
- Не придумывай фактов вне контекста задания.
- Если ошибок нет, похвали и дай короткое повторение темы.
- Верни строго валидный JSON без markdown и без ```.
- JSON должен соответствовать такому контракту: {contract}
""".strip().format(contract=json.dumps(RESPONSE_JSON_CONTRACT, ensure_ascii=False))


def build_input(payload: dict[str, Any]) -> str:
    return json.dumps(
        {
            "role": "teacher_request",
            "goal": "Сгенерировать персональный разбор ошибок после задания.",
            "data": payload,
        },
        ensure_ascii=False,
        indent=2,
    )
