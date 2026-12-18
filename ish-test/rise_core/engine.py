"""Игровая механика Rise — порт RiseCore на Python.

Модуль повторяет поведение Swift-файлов:
    LifeResetRU/Engine/GameEngine.swift
    LifeResetRU/Engine/LevelSystem.swift
    LifeResetRU/Engine/AttributeSystem.swift
    LifeResetRU/Engine/HardMode.swift

Логика чистая: ни UI, ни сети, ни файловой системы.
"""

from __future__ import annotations

from dataclasses import dataclass, field, replace
from typing import Dict, List, Optional

# --- Интенсивность и категории привычек (LifeResetRU/Models/Habit.swift) ---

EASY = "easy"
MEDIUM = "medium"
HARD = "hard"

CATEGORY_SLEEP = "sleep"
CATEGORY_WATER = "water"
CATEGORY_SPORT = "sport"
CATEGORY_NUTRITION = "nutrition"
CATEGORY_STUDY = "study"
CATEGORY_SCREEN_TIME = "screenTime"
CATEGORY_MEDITATION = "meditation"
CATEGORY_FINANCE = "finance"
CATEGORY_SOCIAL = "social"
CATEGORY_OTHER = "other"

ATTRIBUTE_WISDOM = "wisdom"
ATTRIBUTE_CONFIDENCE = "confidence"
ATTRIBUTE_STRENGTH = "strength"
ATTRIBUTE_DISCIPLINE = "discipline"
ATTRIBUTE_FOCUS = "focus"
ATTRIBUTE_RECOVERY = "recovery"

ATTRIBUTE_TITLES = {
    ATTRIBUTE_WISDOM: "Мудрость",
    ATTRIBUTE_CONFIDENCE: "Уверенность",
    ATTRIBUTE_STRENGTH: "Сила",
    ATTRIBUTE_DISCIPLINE: "Дисциплина",
    ATTRIBUTE_FOCUS: "Фокус",
    ATTRIBUTE_RECOVERY: "Восстановление",
}

#: Неделя программы и её длительность (LifeResetRU/Models/Program.swift).
WEEK_COUNT = 10
DAYS_PER_WEEK = 7
TOTAL_PROGRAM_DAYS = 66


def swift_round(value: float) -> float:
    """Округление как в Swift: половинные значения away from zero."""
    if value >= 0:
        import math

        return math.floor(value + 0.5)
    import math

    return math.ceil(value - 0.5)


@dataclass
class GameAttributes:
    wisdom: int = 10
    confidence: int = 10
    strength: int = 10
    discipline: int = 10
    focus: int = 10
    recovery: int = 10

    def as_dict(self) -> Dict[str, int]:
        return {
            "wisdom": self.wisdom,
            "confidence": self.confidence,
            "strength": self.strength,
            "discipline": self.discipline,
            "focus": self.focus,
            "recovery": self.recovery,
        }


@dataclass
class GameState:
    xp: int = 0
    level: int = 1
    rank_name: str = "Новичок"
    streak: int = 0
    best_streak: int = 0
    missed_days: List[int] = field(default_factory=list)
    attributes: GameAttributes = field(default_factory=GameAttributes)
    journal: List[dict] = field(default_factory=list)
    completed_days: List[int] = field(default_factory=list)
    current_day: int = 1
    program_completed: bool = False
    awarded_weeks: List[int] = field(default_factory=list)


@dataclass
class Habit:
    """Привычка — базовая единица программы."""

    id: str = ""
    title: str = ""
    category: str = CATEGORY_OTHER
    kind: str = "boolean"
    intensity: str = MEDIUM
    times_per_week: int = 7
    is_daily: bool = True
    scope: str = "allWeeks"
    target_value: float = 1
    is_active: bool = True
    health_metric: Optional[str] = None


# --- LevelSystem ------------------------------------------------------------


def xp_for_level(level: int) -> int:
    """XP_для_уровня(n) = 50 + 25·(n−1) + 10·(n−1)²."""
    if level <= 1:
        return 0
    n = level - 1
    return 50 + 25 * n + 10 * n * n


def level_for_xp(xp: int) -> int:
    if xp <= 0:
        return 1
    level = 1
    while level < 200 and xp >= xp_for_level(level + 1):
        level += 1
    return level


def level_progress(xp: int) -> float:
    level = level_for_xp(xp)
    floor = xp_for_level(level)
    ceiling = xp_for_level(level + 1)
    if ceiling <= floor:
        return 1.0
    return (xp - floor) / (ceiling - floor)


def xp_to_next_level(xp: int) -> int:
    level = level_for_xp(xp)
    return max(0, xp_for_level(level + 1) - xp)


def rank_name_for_level(level: int) -> str:
    if level < 5:
        return "Новичок"
    if level < 10:
        return "Ученик"
    if level < 20:
        return "Боец"
    if level < 30:
        return "Мастер"
    if level < 40:
        return "Легенда"
    return "Титан"


RANKS = [
    ("Новичок", 1),
    ("Ученик", 5),
    ("Боец", 10),
    ("Мастер", 20),
    ("Легенда", 30),
    ("Титан", 40),
]


# --- AttributeSystem --------------------------------------------------------

_CATEGORY_TO_ATTRIBUTE = {
    CATEGORY_SLEEP: ATTRIBUTE_RECOVERY,
    CATEGORY_WATER: ATTRIBUTE_DISCIPLINE,
    CATEGORY_SPORT: ATTRIBUTE_STRENGTH,
    CATEGORY_NUTRITION: ATTRIBUTE_CONFIDENCE,
    CATEGORY_STUDY: ATTRIBUTE_WISDOM,
    CATEGORY_SCREEN_TIME: ATTRIBUTE_FOCUS,
    CATEGORY_MEDITATION: ATTRIBUTE_FOCUS,
    CATEGORY_FINANCE: ATTRIBUTE_WISDOM,
    CATEGORY_SOCIAL: ATTRIBUTE_CONFIDENCE,
    CATEGORY_OTHER: ATTRIBUTE_DISCIPLINE,
}

_INTENSITY_GAIN_MULTIPLIER = {EASY: 0.8, MEDIUM: 1.0, HARD: 1.4}


def attribute_for(category: str) -> str:
    return _CATEGORY_TO_ATTRIBUTE.get(category, ATTRIBUTE_DISCIPLINE)


def attribute_gain(category: str, intensity: str) -> int:
    base = 2
    multiplier = _INTENSITY_GAIN_MULTIPLIER.get(intensity, 1.0)
    return max(1, int(swift_round(base * multiplier)))


def apply_attribute_gain(gain: int, attributes: GameAttributes, kind: str) -> GameAttributes:
    result = replace(attributes)
    current = getattr(result, kind, 10)
    setattr(result, kind, min(100, max(0, current + gain)))
    return result


# --- GameEngine -------------------------------------------------------------

BASE_XP = 10
WEEK_BONUS_XP = 20
PROGRAM_BONUS_XP = 100
PROGRAM_DAYS = 66


def base_xp(intensity: str) -> int:
    if intensity == EASY:
        return int(swift_round(BASE_XP * 0.8))
    if intensity == HARD:
        return int(swift_round(BASE_XP * 1.5))
    return BASE_XP


def streak_multiplier(streak: int) -> float:
    """×2 на каждый 7-й день подряд."""
    if streak > 0 and streak % 7 == 0:
        return 2.0
    return 1.0


def xp_for_quest(habit: Habit, streak: int) -> int:
    value = base_xp(habit.intensity) * streak_multiplier(streak)
    return int(swift_round(value))


def week_for_day(day: int) -> int:
    return min(WEEK_COUNT, max(1, (day - 1) // DAYS_PER_WEEK + 1))


def compute_streak(completed_days: List[int], up_to: int) -> int:
    done = set(completed_days)
    streak = 0
    cursor = up_to
    while cursor >= 1 and cursor in done:
        streak += 1
        cursor -= 1
    return streak


def streak_after_completion(completed_days: List[int], day: int) -> int:
    """Серия после выполнения квеста (множитель ×2 считается по ней).

    Серия считается по дням, идущим подряд до дня выполнения включительно:
    если предыдущий день не выполнен, серия равна 1 (новый день).
    """
    if day <= 1:
        return 1
    previous = compute_streak(completed_days, day - 1)
    if previous == 0:
        return 0
    return previous + 1


def is_week_completed(week: int, completed_days: List[int]) -> bool:
    if week < 1 or week > WEEK_COUNT:
        return False
    start = (week - 1) * DAYS_PER_WEEK + 1
    end = min(week * DAYS_PER_WEEK, TOTAL_PROGRAM_DAYS)
    if end < start:
        return False
    done = set(completed_days)
    return all(day in done for day in range(start, end + 1))


def refresh_level(state: GameState) -> GameState:
    state.level = level_for_xp(state.xp)
    state.rank_name = rank_name_for_level(state.level)
    return state


def complete_quest(habit: Habit, day: int, state: GameState) -> int:
    """Выполнение квеста. Возвращает начисленный XP (без бонусов)."""
    multiplier = streak_multiplier(streak_after_completion(state.completed_days, day))
    xp = int(swift_round(base_xp(habit.intensity) * multiplier))

    kind = attribute_for(habit.category)
    gain = attribute_gain(habit.category, habit.intensity)
    state.attributes = apply_attribute_gain(gain, state.attributes, kind)

    state.xp += xp

    if day not in state.completed_days:
        state.completed_days.append(day)
        state.completed_days.sort()
        state.streak = compute_streak(state.completed_days, day)
        state.best_streak = max(state.best_streak, state.streak)

    week = week_for_day(day)
    if week not in state.awarded_weeks and is_week_completed(week, state.completed_days):
        state.awarded_weeks.append(week)
        state.xp += WEEK_BONUS_XP

    if day >= PROGRAM_DAYS and not state.program_completed:
        state.program_completed = True
        state.xp += PROGRAM_BONUS_XP

    state.current_day = max(state.current_day, day)
    refresh_level(state)
    return xp


def undo_quest(habit: Habit, day: int, gained_xp: int, state: GameState) -> GameState:
    """Отмена выполнения квеста: XP, бонусы и атрибуты возвращаются.

    Порт `Store.undoQuest(at:)`.
    """
    state.xp = max(0, state.xp - gained_xp)
    state.completed_days = [d for d in state.completed_days if d != day]
    state.streak = compute_streak(state.completed_days, day)
    state.best_streak = max(state.best_streak, state.streak)

    week = week_for_day(day)
    if week in state.awarded_weeks and not is_week_completed(week, state.completed_days):
        state.awarded_weeks.remove(week)
        state.xp = max(0, state.xp - WEEK_BONUS_XP)

    if day >= PROGRAM_DAYS:
        state.program_completed = False
        state.xp = max(0, state.xp - PROGRAM_BONUS_XP)

    kind = attribute_for(habit.category)
    gain = attribute_gain(habit.category, habit.intensity)
    state.attributes = apply_attribute_gain(-gain, state.attributes, kind)
    refresh_level(state)
    return state


def miss_day(day: int, state: GameState) -> GameState:
    if day not in state.missed_days:
        state.missed_days.append(day)
        state.missed_days.sort()
    state.streak = 0
    refresh_level(state)
    return state


def is_program_finished(state: GameState) -> bool:
    return len(state.completed_days) >= PROGRAM_DAYS


def program_progress(state: GameState) -> float:
    return min(1.0, len(state.completed_days) / PROGRAM_DAYS)


# --- HardMode ---------------------------------------------------------------


def should_reset(missed_day: int, hard_mode_enabled: bool) -> bool:
    return hard_mode_enabled and missed_day > 0


def reset_program(state: GameState) -> GameState:
    """Сброс прогресса программы; лучшая серия и атрибуты сохраняются."""
    result = replace(state)
    result.xp = 0
    result.level = 1
    result.rank_name = rank_name_for_level(1)
    result.streak = 0
    result.current_day = 1
    result.completed_days = []
    result.missed_days = []
    result.awarded_weeks = []
    result.program_completed = False
    result.attributes = replace(state.attributes)
    result.journal = list(state.journal)
    return result


HARD_MODE_RULES = [
    "Пропущенный день обнуляет прогресс программы — возвращаешься на День 1.",
    "Серия начинается заново, но лучшая серия остаётся в профиле навсегда.",
    "Очки опыта и уровень сбрасываются, атрибуты и дневник сохраняются.",
    "Отключить жёсткий режим можно в любой момент в настройках.",
]


def streak_goal_text(days: int) -> str:
    if days == 7:
        return "7 дней — неделя без единого пропуска."
    if days == 21:
        return "21 день — три недели подряд, формируется устойчивый ритм."
    if days == 30:
        return "30 дней — месяц без пропусков, привычка начинает закрепляться."
    if days == 66:
        return "66 дней — полная программа, новая личность."
    return f"Цель: {days} дней подряд."
