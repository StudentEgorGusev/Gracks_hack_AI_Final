from __future__ import annotations

import argparse
import json
import statistics
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

import httpx

ROOT = Path(__file__).resolve().parents[1]


def send_one(url: str, payload: dict, timeout: float) -> tuple[bool, float, int]:
    started = time.perf_counter()
    try:
        response = httpx.post(url, json=payload, timeout=timeout)
        elapsed_ms = (time.perf_counter() - started) * 1000
        return 200 <= response.status_code < 300, elapsed_ms, response.status_code
    except httpx.HTTPError:
        elapsed_ms = (time.perf_counter() - started) * 1000
        return False, elapsed_ms, 0


def _percentile_nearest_rank(values: list[float], percentile: float) -> float:
    if not values:
        return 0
    ordered = sorted(values)
    rank = max(1, min(len(ordered), int(len(ordered) * percentile + 0.999999)))
    return round(ordered[rank - 1], 2)


def main() -> None:
    parser = argparse.ArgumentParser(description="Simple concurrent load test for /explain.")
    parser.add_argument("--url", default="http://127.0.0.1:8000/explain")
    parser.add_argument("--input", default=str(ROOT / "data" / "example_request.json"))
    parser.add_argument("--requests", type=int, default=20)
    parser.add_argument("--concurrency", type=int, default=5)
    parser.add_argument("--timeout", type=float, default=60)
    parser.add_argument("--out", default="", help="Optional path to save JSON summary.")
    args = parser.parse_args()

    payload = json.loads(Path(args.input).read_text(encoding="utf-8"))
    results: list[tuple[bool, float, int]] = []

    started = time.perf_counter()
    with ThreadPoolExecutor(max_workers=args.concurrency) as pool:
        futures = [pool.submit(send_one, args.url, payload, args.timeout) for _ in range(args.requests)]
        for future in as_completed(futures):
            results.append(future.result())
    total_s = time.perf_counter() - started

    latencies = [item[1] for item in results]
    ok_count = sum(1 for ok, _, _ in results if ok)
    summary = {
        "requests": args.requests,
        "concurrency": args.concurrency,
        "success_rate": round(ok_count / max(1, len(results)), 3),
        "rps": round(args.requests / total_s, 2) if total_s else 0,
        "latency_ms_avg": round(statistics.mean(latencies), 2) if latencies else 0,
        "latency_ms_p50": round(statistics.median(latencies), 2) if latencies else 0,
        "latency_ms_p95": _percentile_nearest_rank(latencies, 0.95),
        "status_codes": {str(code): sum(1 for _, _, c in results if c == code) for code in sorted({c for _, _, c in results})},
    }
    if args.out:
        out_path = Path(args.out)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
