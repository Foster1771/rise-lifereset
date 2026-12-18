"""Разбор ответа Spru через Telegram и расчёт калорий по числу.

Порт LifeResetRU/AI/SpruConsultService.swift и
LifeResetRU/AI/DeepSeekCalorieService.swift (разбор, без сети).
"""

from __future__ import annotations

import base64
import re
from dataclasses import dataclass, field
from typing import List, Optional

_URL_RE = re.compile(r"https?://\S+")


class SpruConsultError(Exception):
    """Ошибки разбора ответа бота."""

    NETWORK = "network"
    BAD_ANSWER = "bad_answer"
    WEBHOOK_CONFLICT = "webhook_conflict"


@dataclass
class SpruConsultAnswer:
    calories: float
    explanation: str = ""
    sources: List[str] = field(default_factory=list)
    raw: str = ""


def first_number(text: str) -> Optional[float]:
    number = ""
    found = None
    for character in text:
        if character.isdigit():
            number += character
        elif number:
            found = float(number)
            break
    if found is None and number:
        found = float(number)
    return found


def first_url(text: str) -> Optional[str]:
    match = _URL_RE.search(text)
    return match.group(0) if match else None


def parse_answer(text: str) -> SpruConsultAnswer:
    """Разбирает ответ бота: «калорий: 320» и «источник: https://…»."""
    lowered = text.lower()
    index = lowered.find("калорий")
    if index < 0:
        raise SpruConsultError(SpruConsultError.BAD_ANSWER)
    tail = text[index + len("калорий"):]
    number = first_number(tail)
    if number is None:
        raise SpruConsultError(SpruConsultError.BAD_ANSWER)

    sources: List[str] = []
    for line in text.splitlines():
        line_lower = line.lower()
        if "источник" in line_lower or "source" in line_lower:
            url = first_url(line)
            if url:
                sources.append(url)

    return SpruConsultAnswer(calories=number, explanation=text, sources=sources, raw=text)


def base64url(payload: str) -> str:
    """base64url без padding — как в Swift-версии."""
    encoded = base64.urlsafe_b64encode(payload.encode("utf-8")).decode("ascii")
    return encoded.rstrip("=")


def deep_link_payload(question: str, limit: int = 64) -> str:
    """Полезная нагрузка deep-link Telegram: не длиннее limit символов."""
    payload = base64url(question)
    if len(payload) <= limit:
        return payload
    return payload[:limit]


def deep_link_url(payload: str) -> str:
    return f"tg://resolve?domain=spru&start={payload}"


def question_text(exercise: str, minutes: int, intensity: str) -> str:
    """Тот же текст вопроса, что и в приложении."""
    return (
        "Привет! Посчитай, сколько калорий сожжёт человек за "
        f"{exercise}, {minutes} минут, интенсивность {intensity}. "
        "Ответь в формате: калорий: <число> и (если есть) источник: <url>"
    )


# --- Разбор ответа DeepSeek по калориям ------------------------------------


def extract_number(text: str) -> Optional[float]:
    digits = ""
    found = None
    for character in text:
        if character.isdigit():
            digits += character
        elif digits:
            found = float(digits)
            break
    if found is None and digits:
        found = float(digits)
    return found


def extract_calories(text: str) -> Optional[float]:
    """Ищет «калорий: 123», «kcal» или первое число в тексте."""
    lowered = text.lower()
    for marker in ("калорий", "kcal"):
        index = lowered.find(marker)
        if index >= 0:
            number = extract_number(text[index + len(marker):])
            if number is not None:
                return number
    return extract_number(text)
