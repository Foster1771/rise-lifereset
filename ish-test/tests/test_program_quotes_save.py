"""Тесты генератора программы, цитаты дня и сохранения данных.

Порт LifeResetRUTests/ProgramGeneratorTests.swift, SaveDataTests.swift и
части BookLibraryTests.swift (цитата дня).
"""

from __future__ import annotations

from datetime import date

from rise_core.engine import EASY, HARD, MEDIUM, CATEGORY_SPORT, CATEGORY_STUDY, Habit
from rise_core.program import (
    TOTAL_PROGRAM_DAYS,
    WEEK_COUNT,
    generate,
    includes_on_day,
    intensity_for_week,
    make_quests,
)
from rise_core.quotes import QUOTE_LIST, quote_by_index, quote_for
from rise_core.save_data import CURRENT_SCHEMA_VERSION, SaveData, recommended_budget


def test_program_has_ten_weeks_and_66_days():
    program = generate([], start_date=date(2026, 1, 1))
    assert len(program.weeks) == WEEK_COUNT
    assert program.total_days == TOTAL_PROGRAM_DAYS
    assert program.end_date == date(2026, 1, 1).replace() + __import__("datetime").timedelta(days=65)


def test_intensity_progression():
    assert intensity_for_week(1, MEDIUM) == EASY
    assert intensity_for_week(3, MEDIUM) == MEDIUM
    assert intensity_for_week(7, MEDIUM) == HARD
    assert intensity_for_week(3, HARD) == MEDIUM
    assert intensity_for_week(8, HARD) == HARD


def test_quests_generated_for_each_day():
    habits = [
        Habit(id="daily", title="Вода", category=CATEGORY_SPORT, is_daily=True),
        Habit(id="three", title="Тренировка", category=CATEGORY_SPORT, is_daily=False, times_per_week=3),
    ]
    program = generate(habits, start_date=date(2026, 1, 1))
    quests = make_quests(program, habits)
    days = {q.day for q in quests}
    assert days == set(range(1, TOTAL_PROGRAM_DAYS + 1))
    # Ежедневная привычка — каждый день, трёхдневная — три раза в неделю.
    daily = [q for q in quests if q.habit_id == "daily"]
    assert len(daily) == TOTAL_PROGRAM_DAYS
    three = [q for q in quests if q.habit_id == "three"]
    # 9 полных недель по 3 дня + 1 день десятой недели (её последний день 66-й).
    assert len(three) == 3 * 9 + 1
    per_day = [q for q in quests if q.day == 1]
    assert len(per_day) == 2


def test_non_daily_habit_is_scheduled_three_times_per_week():
    habit = Habit(id="h", title="Тренировка", category=CATEGORY_SPORT, is_daily=False, times_per_week=3)
    hits = [day for day in range(1, 8) if includes_on_day(habit, day)]
    assert len(hits) == 3


def test_daily_habit_is_every_day():
    habit = Habit(id="h", title="Вода", category=CATEGORY_SPORT, is_daily=True)
    assert all(includes_on_day(habit, day) for day in range(1, 8))


def test_program_maps_days_to_dates():
    program = generate([], start_date=date(2026, 1, 1))
    assert program.date_for_day(1) == date(2026, 1, 1)
    assert program.day_for_date(date(2026, 1, 1)) == 1
    assert program.day_for_date(date(2026, 12, 31)) is None


def test_quote_set_is_large_enough():
    assert len(QUOTE_LIST) >= 40


def test_quote_of_day_is_stable():
    day = date(2026, 3, 15)
    assert quote_for(day).text == quote_for(day).text
    assert quote_for(day).author


def test_quote_by_index_wraps():
    assert quote_by_index(len(QUOTE_LIST)) is not None
    assert quote_by_index(-1) is not None


def test_schema_version_is_six():
    assert CURRENT_SCHEMA_VERSION == 6
    assert SaveData().schema_version == 6


def test_migration_from_v1_clears_settings():
    save = SaveData(schema_version=1, settings={"notifications": True})
    save.migrate()
    assert save.schema_version == 6
    assert save.settings.get("economy_mode") is False


def test_migration_from_v2_recalculates_calorie_budget():
    save = SaveData(schema_version=2)
    save.migrate()
    assert save.tool_state.get("daily_calorie_budget", 0) > 0


def test_migration_from_v3_clears_health_data():
    save = SaveData(schema_version=3, health_metrics={"2026-01-01": {}})
    save.migrate()
    assert save.health_metrics == {}
    assert save.exercise_sessions == []


def test_migration_from_v4_clears_book_cache():
    save = SaveData(schema_version=4, book_insight_cache=[{"title": "x"}])
    save.migrate()
    assert save.book_insight_cache is None
    assert save.daily_quote is None


def test_save_data_round_trip():
    save = SaveData()
    save.profile = {"name": "Foster"}
    data = save.to_dict()
    restored = SaveData.from_dict(data)
    assert restored.schema_version == 6
    assert restored.profile["name"] == "Foster"


def test_old_save_without_new_keys_decodes():
    data = {"schema_version": 4, "profile": {"name": "F"}}
    restored = SaveData.from_dict(data)
    assert restored.schema_version == 6
    assert restored.book_insight_cache is None


def test_recommended_budget_is_bmr_times_1_4():
    # BMR мужчины 80 кг / 180 см / 30 лет = 1780; × 1,4 = 2492.
    assert recommended_budget(80, 180, 30, "male") == 2492

def test_migration_adds_economy_mode():
    save = SaveData(schema_version=5, settings={"notifications_enabled": True})
    save.migrate()
    assert save.settings.get("economy_mode") is False
    assert save.schema_version == 6


def test_settings_without_economy_mode_key_are_read():
    save = SaveData.from_dict({"schema_version": 5, "settings": {"notifications_enabled": True}})
    assert save.settings.get("economy_mode") is False
    assert save.settings.get("notifications_enabled") is True
