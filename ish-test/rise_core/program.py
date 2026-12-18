"""Генератор 66-дневной программы Rise.

Порт LifeResetRU/Store/ProgramGenerator.swift и LifeResetRU/Models/Program.swift.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from datetime import date, timedelta
from typing import List, Optional

from .engine import (
    DAYS_PER_WEEK,
    EASY,
    HARD,
    MEDIUM,
    TOTAL_PROGRAM_DAYS,
    WEEK_COUNT,
    Habit,
    week_for_day,
)

FOCUSES = [
    "Запуск: настройка режима и базовые привычки",
    "Режим сна и вода — фундамент восстановления",
    "Движение: спорт, прогулки, активность",
    "Питание и регулярность",
    "Учёба и конспекты",
    "Фокус и экранное время",
    "Уверенность: сложные квесты",
    "Серия: 30+ дней подряд",
    "Итоги и рефлексия",
    "Финал: закрепление привычки",
]


@dataclass
class WeekPlan:
    week: int
    habits: List[Habit] = field(default_factory=list)
    intensity: str = MEDIUM
    focus: str = ""


@dataclass
class Program:
    weeks: List[WeekPlan] = field(default_factory=list)
    start_date: Optional[date] = None
    total_days: int = TOTAL_PROGRAM_DAYS

    def week(self, number: int) -> Optional[WeekPlan]:
        for plan in self.weeks:
            if plan.week == number:
                return plan
        return None

    def date_for_day(self, day: int) -> Optional[date]:
        if self.start_date is None:
            return None
        return self.start_date + timedelta(days=day - 1)

    def day_for_date(self, value: date) -> Optional[int]:
        if self.start_date is None:
            return None
        day = (value - self.start_date).days + 1
        if day < 1 or day > self.total_days:
            return None
        return day

    @property
    def end_date(self) -> Optional[date]:
        if self.start_date is None:
            return None
        return self.start_date + timedelta(days=self.total_days - 1)


def intensity_for_week(week: int, base: str, progression: bool = True) -> str:
    if not progression:
        return base
    if 1 <= week <= 2:
        return EASY
    if 3 <= week <= 6:
        return MEDIUM if base == HARD else base
    if 7 <= week <= 10:
        return HARD if base in (MEDIUM, HARD) else MEDIUM
    return base


def habits_for_week(week: int, base: List[Habit], intensity: str) -> List[Habit]:
    result: List[Habit] = []
    for habit in base:
        if habit.scope == "currentWeek" and week != 1:
            continue
        copy = Habit(**{**habit.__dict__})
        copy.intensity = intensity
        result.append(copy)
    return result


def focus_for_week(week: int) -> str:
    index = min(len(FOCUSES) - 1, max(0, week - 1))
    return FOCUSES[index]


def generate(habits: List[Habit], start_date: Optional[date] = None, base_intensity: str = MEDIUM) -> Program:
    active = [habit for habit in habits if habit.is_active]
    weeks: List[WeekPlan] = []
    for week_number in range(1, WEEK_COUNT + 1):
        intensity = intensity_for_week(week_number, base_intensity, True)
        weeks.append(
            WeekPlan(
                week=week_number,
                habits=habits_for_week(week_number, active, intensity),
                intensity=intensity,
                focus=focus_for_week(week_number),
            )
        )
    program = Program(weeks=weeks)
    program.start_date = start_date
    program.total_days = TOTAL_PROGRAM_DAYS
    return program


@dataclass
class Quest:
    habit_id: str
    day: int
    week: int
    target_value: float = 1.0
    is_boolean: bool = True
    completed: bool = False
    xp: int = 0
    metric: Optional[str] = None
    progress: float = 0.0


def make_quests(program: Program, habits: List[Habit]) -> List[Quest]:
    quests: List[Quest] = []
    for day in range(1, TOTAL_PROGRAM_DAYS + 1):
        week = week_for_day(day)
        plan = program.week(week)
        if plan is None:
            continue
        for habit in plan.habits:
            if not habit.is_active:
                continue
            if not includes_on_day(habit, day):
                continue
            quests.append(
                Quest(
                    habit_id=habit.id,
                    day=day,
                    week=week,
                    target_value=habit.target_value,
                    is_boolean=habit.kind == "boolean",
                    metric=habit.health_metric,
                )
            )
    return quests


def includes_on_day(habit: Habit, day: int) -> bool:
    """Попадает ли привычка с частотой times_per_week в заданный день."""
    if habit.is_daily:
        return True
    per_week = max(1, min(DAYS_PER_WEEK, habit.times_per_week))
    if per_week >= DAYS_PER_WEEK:
        return True
    index = (day - 1) % DAYS_PER_WEEK
    step = DAYS_PER_WEEK / per_week
    current = math.floor(index / step)
    previous = -1.0 if index == 0 else math.floor((index - 1) / step)
    return current != previous


def quests_for_day(day: int, quests: List[Quest]) -> List[Quest]:
    return [q for q in quests if q.day == day]


def quests_for_week(week: int, quests: List[Quest]) -> List[Quest]:
    return [q for q in quests if q.week == week]
