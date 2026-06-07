import os

os.environ["AI_PROVIDER"] = "mock"

from fastapi.testclient import TestClient

from app.main import app


client = TestClient(app)


VALID_REQUEST = {
    "child_age": 8,
    "planet": {"id": "planet_faktonium", "name": "Фактониум", "description": "Факты и мнения"},
    "task": {"id": "task_1", "number": 1, "title": "1 ЗАДАНИЕ"},
    "mistakes": [
        {
            "question": "Лучший альбом — Thriller.",
            "task_type": "swipe",
            "selected_answer": "Факт",
            "correct_answer": "Мнение",
            "base_explanation": "Слово лучший выражает личную оценку.",
        }
    ],
    "task_context": [],
}


def test_health_returns_provider() -> None:
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_explain_returns_child_friendly_structure() -> None:
    response = client.post("/explain", json=VALID_REQUEST)
    assert response.status_code == 200
    payload = response.json()
    assert payload["title"]
    assert payload["theory_blocks"]
    assert payload["practice_tips"]
    assert payload["mini_quiz"]["correct_answer"] == "Мнение"


def test_explain_supports_empty_mistakes() -> None:
    request = {**VALID_REQUEST, "mistakes": []}
    response = client.post("/explain", json=request)
    assert response.status_code == 200
    assert response.json()["theory_blocks"]


def test_invalid_age_rejected() -> None:
    request = {**VALID_REQUEST, "child_age": 3}
    response = client.post("/explain", json=request)
    assert response.status_code == 422


def test_missing_task_rejected() -> None:
    request = dict(VALID_REQUEST)
    request.pop("task")
    response = client.post("/explain", json=request)
    assert response.status_code == 422
