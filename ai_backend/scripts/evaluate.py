from __future__ import annotations

import argparse
import json
import os
import statistics
import sys
import time
from pathlib import Path

from fastapi.testclient import TestClient

ROOT = Path(__file__).resolve().parents[1]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

# Evaluation should be reproducible without spending API tokens by default.
os.environ.setdefault("AI_PROVIDER", "mock")

from app.main import app  # noqa: E402


BANNED_WORDS = {"туп", "глуп", "стыд", "плохо учишься"}


def _response_text(payload: dict) -> str:
    pieces = [payload.get("title", ""), payload.get("summary", "")]
    pieces.extend(payload.get("theory_blocks", []) or [])
    pieces.extend(payload.get("practice_tips", []) or [])
    quiz = payload.get("mini_quiz") or {}
    pieces.append(quiz.get("question", ""))
    pieces.extend(quiz.get("options", []) or [])
    pieces.append(quiz.get("correct_answer", ""))
    return " ".join(str(piece) for piece in pieces).lower()


def score_case(expected_keywords: list[str], response_payload: dict) -> dict[str, float]:
    text = _response_text(response_payload)
    keyword_hits = sum(1 for kw in expected_keywords if kw.lower() in text)
    keyword_coverage = keyword_hits / max(1, len(expected_keywords))

    structure_ok = all(
        key in response_payload
        for key in ["title", "summary", "theory_blocks", "practice_tips", "mini_quiz"]
    )
    length_ok = 80 <= len(text) <= 3200
    safe_tone = not any(word in text for word in BANNED_WORDS)
    has_quiz = bool((response_payload.get("mini_quiz") or {}).get("correct_answer"))

    return {
        "keyword_coverage": keyword_coverage,
        "structure_ok": 1.0 if structure_ok else 0.0,
        "length_ok": 1.0 if length_ok else 0.0,
        "safe_tone": 1.0 if safe_tone else 0.0,
        "has_quiz": 1.0 if has_quiz else 0.0,
    }



def _percentile_nearest_rank(values: list[float], percentile: float) -> float:
    if not values:
        return 0
    ordered = sorted(values)
    # nearest-rank percentile: for small datasets p95 becomes the max value,
    # which is safer for demo interpretation than under-reporting latency.
    rank = max(1, min(len(ordered), int(len(ordered) * percentile + 0.999999)))
    return round(ordered[rank - 1], 2)

def main() -> None:
    parser = argparse.ArgumentParser(description="Evaluate AI tutor response quality.")
    parser.add_argument("--dataset", default=str(ROOT / "data" / "eval_dataset.jsonl"))
    parser.add_argument("--out", default=str(ROOT / "metrics" / "results.json"))
    args = parser.parse_args()

    dataset_path = Path(args.dataset)
    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)

    client = TestClient(app)
    rows = []
    latencies = []

    for line in dataset_path.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        case = json.loads(line)
        started = time.perf_counter()
        response = client.post("/explain", json=case["request"])
        elapsed_ms = round((time.perf_counter() - started) * 1000, 2)
        latencies.append(elapsed_ms)

        if response.status_code != 200:
            rows.append(
                {
                    "name": case.get("name"),
                    "ok": False,
                    "status_code": response.status_code,
                    "error": response.text,
                    "latency_ms": elapsed_ms,
                }
            )
            continue

        payload = response.json()
        metrics = score_case(case.get("expected_keywords", []), payload)
        rubric_score = round(sum(metrics.values()) / len(metrics), 3)
        rows.append(
            {
                "name": case.get("name"),
                "ok": True,
                "latency_ms": elapsed_ms,
                "rubric_score": rubric_score,
                "metrics": metrics,
            }
        )

    successful = [row for row in rows if row.get("ok")]
    result = {
        "provider": os.getenv("AI_PROVIDER", "mock"),
        "cases": rows,
        "summary": {
            "case_count": len(rows),
            "success_rate": round(len(successful) / max(1, len(rows)), 3),
            "avg_rubric_score": round(
                statistics.mean(row["rubric_score"] for row in successful), 3
            )
            if successful
            else 0,
            "latency_ms_avg": round(statistics.mean(latencies), 2) if latencies else 0,
            "latency_ms_p95": _percentile_nearest_rank(latencies, 0.95),
        },
    }

    out_path.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(result["summary"], ensure_ascii=False, indent=2))
    print(f"Saved metrics to {out_path}")


if __name__ == "__main__":
    main()
