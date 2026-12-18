"""Здоровье: калории, качество сна, разбор отчёта Alarmy.

Порт LifeResetRU/Health/CalorieCalculator.swift,
SleepQualityScorer.swift и AlarmyReportParser.swift.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Dict, List, Optional

from .engine import swift_round

MALE = "male"
FEMALE = "female"
OTHER = "other"
PREFER_NOT_TO_SAY = "preferNotToSay"

STAGE_AWAKE = "awake"
STAGE_CORE = "core"
STAGE_DEEP = "deep"
STAGE_REM = "rem"

ACTIVITY_MULTIPLIERS = [1.2, 1.375, 1.55, 1.725, 1.9]

ACTIVITY_TITLES = [
    "Минимальная (сидячий образ жизни)",
    "Низкая (1–2 тренировки в неделю)",
    "Средняя (3–4 тренировки в неделю)",
    "Высокая (5–6 тренировок в неделю)",
    "Очень высокая (7+ тренировок в неделю)",
]


def bmr(weight_kg: float, height_cm: float, age: int, gender: str) -> float:
    """Базовый метаболизм по Миффлину — Сан Жеору."""
    safe_age = float(max(14, age))
    base = 10 * weight_kg + 6.25 * height_cm - 5 * safe_age
    if gender == MALE:
        return base + 5
    if gender == FEMALE:
        return base - 161
    return base - 78


def activity_multiplier(level: int) -> float:
    index = min(len(ACTIVITY_MULTIPLIERS) - 1, max(0, level - 1))
    return ACTIVITY_MULTIPLIERS[index]


def tdee(weight_kg: float, height_cm: float, age: int, gender: str, activity_level: int) -> float:
    return bmr(weight_kg, height_cm, age, gender) * activity_multiplier(activity_level)


def total_burn(tdee_value: float, active_energy: float) -> float:
    return max(0.0, tdee_value + active_energy)


def active_energy_from_total(total: float, tdee_value: float) -> float:
    return max(0.0, total - tdee_value)


def remaining(goal: int, burned: float) -> int:
    return max(0, goal - int(swift_round(burned)))


def remaining_intake(goal: int, burned: float) -> int:
    return max(0, goal - int(swift_round(burned)))


# --- Качество сна -----------------------------------------------------------


def _sum_asleep(stages: Dict[str, float]) -> float:
    return stages.get(STAGE_REM, 0.0) + stages.get(STAGE_CORE, 0.0) + stages.get(STAGE_DEEP, 0.0)


def sleep_efficiency(stages: Dict[str, float]) -> float:
    total = sum(stages.values())
    if total <= 0:
        return 0.0
    return min(1.0, max(0.0, _sum_asleep(stages) / total))


def deep_share(stages: Dict[str, float]) -> float:
    asleep = _sum_asleep(stages)
    if asleep <= 0:
        return 0.0
    return min(1.0, max(0.0, stages.get(STAGE_DEEP, 0.0) / asleep))


def rem_share(stages: Dict[str, float]) -> float:
    asleep = _sum_asleep(stages)
    if asleep <= 0:
        return 0.0
    return min(1.0, max(0.0, stages.get(STAGE_REM, 0.0) / asleep))


IDEAL_DEEP_SHARE = 0.20
IDEAL_REM_SHARE = 0.25
IDEAL_TOTAL_HOURS = 8.0


def sleep_score(stages: Dict[str, float], latency_minutes: float = 0.0) -> float:
    total = sum(stages.values())
    if total <= 0:
        return 0.0
    efficiency_score = sleep_efficiency(stages)
    deep_score = min(1.0, deep_share(stages) / IDEAL_DEEP_SHARE)
    rem_score = min(1.0, rem_share(stages) / IDEAL_REM_SHARE)
    asleep_minutes = _sum_asleep(stages)
    duration_score = min(1.0, (asleep_minutes / 60) / IDEAL_TOTAL_HOURS)
    latency_penalty = min(0.1, (latency_minutes - 20) / 600) if latency_minutes > 20 else 0.0
    raw = efficiency_score * 0.40 + deep_score * 0.25 + rem_score * 0.20 + duration_score * 0.15
    result = max(0.0, min(1.0, raw - latency_penalty))
    return swift_round(result * 100)


def sleep_comment(score: float) -> str:
    if score >= 85:
        return "Отличный сон"
    if score >= 70:
        return "Хороший сон"
    if score >= 55:
        return "Средний сон"
    if score >= 35:
        return "Сон так себе"
    return "Сон нужно чинить"


# --- Разбор отчёта Alarmy ---------------------------------------------------


@dataclass
class AlarmyParseResult:
    stages: Dict[str, float] = field(default_factory=dict)
    quality_score: Optional[int] = None
    total_sleep_minutes: Optional[float] = None
    recognized_lines: List[str] = field(default_factory=list)
    unrecognized_lines: List[str] = field(default_factory=list)
    unsupported_language_lines: List[str] = field(default_factory=list)

    @property
    def has_unsupported_language(self) -> bool:
        return bool(self.unsupported_language_lines)

    @property
    def has_data(self) -> bool:
        return bool(self.stages) or self.quality_score is not None or self.total_sleep_minutes is not None

    @property
    def sleep_hours(self) -> float:
        asleep = _sum_asleep(self.stages)
        if asleep > 0:
            return asleep / 60
        return (self.total_sleep_minutes or 0.0) / 60


STAGE_NONE = "none"
STAGE_TOTAL = "total"


def alarmy_stage_for(lower_line: str) -> str:
    """Определяет стадию сна по строке отчёта."""
    if "awake" in lower_line:
        return STAGE_AWAKE
    if "deep" in lower_line:
        return STAGE_DEEP
    if "rem" in lower_line:
        return STAGE_REM
    if "light" in lower_line or "core" in lower_line:
        return STAGE_CORE
    if "sleep" in lower_line or "asleep" in lower_line:
        return STAGE_TOTAL
    return STAGE_NONE


def duration_minutes(text: str) -> float:
    """Разбирает длительность вида «1h 20m» в минуты."""
    minutes = 0.0
    number = ""
    for character in text.lower():
        if character.isdigit():
            number += character
            continue
        if number == "":
            continue
        try:
            value = float(number)
        except ValueError:
            number = ""
            continue
        if character == "h":
            minutes += value * 60
        elif character == "m":
            minutes += value
        elif character == "s":
            minutes += value / 60
        number = ""
    return minutes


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


def _has_cyrillic(line: str) -> bool:
    return any(0x0400 <= ord(ch) <= 0x04FF for ch in line)


def parse_alarmy_report(text: str) -> AlarmyParseResult:
    """Разбирает многострочный текстовый отчёт Alarmy.

    Отчёт англоязычный: русские строки отбрасываются в
    `unsupported_language_lines`, остальные нераспознанные — в
    `unrecognized_lines`.
    """
    result = AlarmyParseResult()
    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line:
            continue
        lower = line.lower()

        if _has_cyrillic(line):
            result.unsupported_language_lines.append(line)
            continue

        if "score" in lower or "quality" in lower:
            number = first_number(line)
            if number is not None:
                result.quality_score = int(swift_round(number))
                result.recognized_lines.append(line)
                continue
            result.unrecognized_lines.append(line)
            continue

        stage = alarmy_stage_for(lower)
        minutes = duration_minutes(line)

        if stage == STAGE_NONE:
            result.unrecognized_lines.append(line)
        elif stage == STAGE_TOTAL:
            if minutes > 0:
                result.total_sleep_minutes = minutes
                result.recognized_lines.append(line)
            else:
                result.unrecognized_lines.append(line)
        else:
            if minutes > 0:
                result.stages[stage] = result.stages.get(stage, 0.0) + minutes
                result.recognized_lines.append(line)
            else:
                result.unrecognized_lines.append(line)
    return result
