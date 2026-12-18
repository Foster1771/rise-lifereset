"""Локальный MET-калькулятор Rise (офлайн).

Порт LifeResetRU/AI/MetCalculator.swift. Таблица MET и синонимы импортируются
из met_data.py, который генерируется скриптом tools/generate_data.py.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, List, Optional

from .met_data import MET_TABLE, SYNONYMS

LIGHT = "light"
MODERATE = "moderate"
VIGOROUS = "vigorous"

CARDIO = "cardio"
STRENGTH = "strength"
FLEXIBILITY = "flexibility"

MET_FACTORS = {LIGHT: 0.85, MODERATE: 1.0, VIGOROUS: 1.2}

CORRECTION_FACTORS = {CARDIO: 1.0, STRENGTH: 0.9, FLEXIBILITY: 0.9}

MET_SOURCE = "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"


@dataclass(frozen=True)
class MetEntry:
    key: str
    title: str
    met: float
    kind: str
    source: str


TABLE: List[MetEntry] = [MetEntry(**entry) for entry in MET_TABLE]


def suggestions() -> List[str]:
    return [entry.title for entry in TABLE]


def find(exercise: str) -> Optional[MetEntry]:
    """Ищет упражнение по названию, включая русские синонимы."""
    text = exercise.strip().lower()
    if not text:
        return None
    for entry in TABLE:
        if entry.key == text or entry.title.lower() == text:
            return entry
    for synonym, key in SYNONYMS.items():
        if synonym in text:
            for entry in TABLE:
                if entry.key == key:
                    return entry
    for entry in TABLE:
        if entry.title.lower() in text or entry.key in text:
            return entry
    return None


def met_value(exercise: str, intensity: str) -> Optional[float]:
    entry = find(exercise)
    if entry is None:
        return None
    return entry.met * MET_FACTORS.get(intensity, 1.0)


def kind_for(exercise: str) -> str:
    entry = find(exercise)
    return entry.kind if entry else CARDIO


def calories(met: float, weight_kg: float, minutes: float, kind: str) -> Optional[float]:
    """ккал = MET × 3,5 × вес(кг) / 200 × минуты × поправка."""
    if weight_kg <= 0 or minutes <= 0 or met <= 0:
        return None
    value = met * 3.5 * weight_kg / 200 * minutes * CORRECTION_FACTORS.get(kind, 1.0)
    if value != value or value in (float("inf"), float("-inf")) or value <= 0:
        return None
    return value


def calories_for(exercise: str, weight_kg: float, minutes: float, intensity: str) -> Optional[float]:
    met = met_value(exercise, intensity)
    if met is None:
        return None
    return calories(met, weight_kg, minutes, kind_for(exercise))


def formula_text(met: float, weight_kg: float, minutes: float) -> str:
    met_text = f"{met:.1f}".replace(".", ",")
    weight_text = f"{weight_kg:.1f}".replace(".", ",")
    minutes_text = f"{round(minutes):d}"
    return f"MET {met_text} × 3,5 × {weight_text} кг ÷ 200 × {minutes_text} мин"


def source_link() -> str:
    return MET_SOURCE
