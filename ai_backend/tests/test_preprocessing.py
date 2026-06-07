from app.preprocessing import clean_text, deduplicate_mistakes
from app.schemas import Mistake


def test_clean_text_trims_whitespace_and_limits_length() -> None:
    text = "  hello\n\nworld  " + "!" * 100
    cleaned = clean_text(text, limit=20)
    assert cleaned.startswith("hello world")
    assert len(cleaned) <= 20


def test_deduplicate_mistakes_keeps_unique_items() -> None:
    mistake = Mistake(
        question="Что такое факт?",
        task_type="multiChoice",
        selected_answer="Мнение",
        correct_answer="Факт",
    )
    result = deduplicate_mistakes([mistake, mistake], max_items=10)
    assert len(result) == 1
    assert result[0].correct_answer == "Факт"
