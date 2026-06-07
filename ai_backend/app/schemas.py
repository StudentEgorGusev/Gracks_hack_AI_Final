from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field


TaskType = Literal["swipe", "multiChoice", "fillInBlank", "theory", "unknown"]


class PlanetInfo(BaseModel):
    id: str = Field(..., min_length=1, max_length=80)
    name: str = Field(..., min_length=1, max_length=80)
    description: str = Field(default="", max_length=400)


class TaskInfo(BaseModel):
    id: str = Field(..., min_length=1, max_length=120)
    number: int = Field(..., ge=1, le=100)
    title: str = Field(..., min_length=1, max_length=120)


class Mistake(BaseModel):
    question: str = Field(..., min_length=3, max_length=700)
    task_type: TaskType = "unknown"
    selected_answer: str = Field(..., min_length=1, max_length=260)
    correct_answer: str = Field(..., min_length=1, max_length=260)
    base_explanation: str | None = Field(default=None, max_length=700)


class TaskContextItem(BaseModel):
    question: str = Field(..., min_length=3, max_length=700)
    task_type: TaskType = "unknown"
    correct_answer: str | None = Field(default=None, max_length=260)
    base_explanation: str | None = Field(default=None, max_length=700)


class ExplainRequest(BaseModel):
    child_age: int = Field(default=8, ge=6, le=12)
    planet: PlanetInfo
    task: TaskInfo
    mistakes: list[Mistake] = Field(default_factory=list, max_length=10)
    task_context: list[TaskContextItem] = Field(default_factory=list, max_length=20)


class MiniQuiz(BaseModel):
    question: str = Field(..., min_length=5, max_length=260)
    options: list[str] = Field(..., min_length=2, max_length=4)
    correct_answer: str = Field(..., min_length=1, max_length=160)


class ExplainResponse(BaseModel):
    title: str = Field(..., min_length=3, max_length=120)
    summary: str = Field(..., min_length=10, max_length=900)
    theory_blocks: list[str] = Field(..., min_length=1, max_length=4)
    practice_tips: list[str] = Field(..., min_length=1, max_length=5)
    mini_quiz: MiniQuiz
    provider: str = Field(..., min_length=2, max_length=40)
    model: str = Field(..., min_length=2, max_length=80)
    latency_ms: int = Field(default=0, ge=0)
