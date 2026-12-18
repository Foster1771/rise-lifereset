"""Цитата дня Rise (офлайн-набор).

Порт LifeResetRU/Models/QuoteOfDay.swift.
"""

from __future__ import annotations

from dataclasses import dataclass
from datetime import date
from typing import List, Optional

from .quotes_data import QUOTES


@dataclass(frozen=True)
class DailyQuote:
    text: str
    author: str
    is_generated: bool = False


QUOTE_LIST: List[DailyQuote] = [DailyQuote(text=q["text"], author=q["author"]) for q in QUOTES]


def quotes() -> List[DailyQuote]:
    return list(QUOTE_LIST)


def quote_by_index(index: int) -> Optional[DailyQuote]:
    if not QUOTE_LIST:
        return None
    safe = index % len(QUOTE_LIST)
    return QUOTE_LIST[safe]


def quote_for(day: date) -> DailyQuote:
    """Цитата дня: выбор стабилен в течение суток.

    Индекс считается по порядковому номеру дня в эре (как в Swift:
    `calendar.ordinality(of: .day, in: .era, for: date)`).
    """
    if not QUOTE_LIST:
        return DailyQuote(text="", author="")
    ordinal = day.toordinal()
    index = abs(ordinal - 1) % len(QUOTE_LIST)
    return QUOTE_LIST[index]
