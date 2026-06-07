from __future__ import annotations

import time

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from .llm_client import AIProviderError, generate_explanation
from .schemas import ExplainRequest, ExplainResponse
from .settings import get_settings

settings = get_settings()

app = FastAPI(
    title="Grax AI Tutor API",
    description="ИИ-разбор ошибок для детского обучающего приложения Grax.",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=list(settings.cors_origins),
    allow_credentials="*" not in settings.cors_origins,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
def health() -> dict[str, str]:
    return {
        "status": "ok",
        "provider": settings.provider,
        "model": settings.openai_model if settings.provider == "openai" else "rule-based-demo",
    }


@app.post("/explain", response_model=ExplainResponse)
def explain(request: ExplainRequest) -> ExplainResponse:
    started = time.perf_counter()
    try:
        response = generate_explanation(request, settings=settings)
    except AIProviderError as exc:
        raise HTTPException(status_code=502, detail=str(exc)) from exc

    response.latency_ms = round((time.perf_counter() - started) * 1000)
    return response
