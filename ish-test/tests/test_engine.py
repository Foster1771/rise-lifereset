"""Тесты игровой механики Rise (порт LifeResetRUTests/GameEngineTests.swift).

Тесты написаны на чистом Python: работают и под pytest, и через
собственный раннер run_tests.py (pytest не нужен).
"""

from __future__ import annotations

from rise_core.engine import (
    EASY,
    HARD,
    MEDIUM,
    CATEGORY_SPORT,
    CATEGORY_STUDY,
    GameAttributes,
    GameState,
    Habit,
    attribute_gain,
    attribute_for,
    apply_attribute_gain,
    base_xp,
    complete_quest,
    compute_streak,
    is_week_completed,
    level_for_xp,
    rank_name_for_level,
    reset_program,
    should_reset,
    streak_after_completion,
    streak_multiplier,
    undo_quest,
    xp_for_level,
    xp_to_next_level,
)

HABIT_MEDIUM = Habit(id="h1", title="Прогулка", category=CATEGORY_SPORT, intensity=MEDIUM)


def test_base_xp_by_intensity():
    assert base_xp(EASY) == 8
    assert base_xp(MEDIUM) == 10
    assert base_xp(HARD) == 15


def test_streak_multiplier_only_on_seventh_day():
    assert streak_multiplier(0) == 1.0
    assert streak_multiplier(6) == 1.0
    assert streak_multiplier(7) == 2.0
    assert streak_multiplier(14) == 2.0


def test_streak_after_completion_counts_current_day():
    assert streak_after_completion([], 1) == 1
    assert streak_after_completion([1, 2], 3) == 3
    assert streak_after_completion([1, 2], 4) == 0
    assert streak_after_completion([1, 2, 3, 4, 5, 6], 7) == 7
    assert streak_after_completion([1, 2, 3, 4, 5, 6], 8) == 0


def test_complete_quest_awards_xp_and_level():
    state = GameState()
    xp = complete_quest(HABIT_MEDIUM, day=1, state=state)
    assert xp == 10
    assert state.xp == 10
    assert state.attributes.strength == 12
    assert state.completed_days == [1]
    assert state.streak == 1
    assert state.level == 1


def test_seventh_day_doubles_xp():
    state = GameState(completed_days=[1, 2, 3, 4, 5, 6])
    xp = complete_quest(HABIT_MEDIUM, day=7, state=state)
    assert xp == 20
    assert state.streak == 7


def test_week_bonus_awarded_only_when_week_fully_completed():
    state = GameState(completed_days=[1, 2, 3, 4, 5, 6])
    complete_quest(HABIT_MEDIUM, day=7, state=state)
    # 7 дней закрыты — бонус 20 XP начислен.
    assert 1 in state.awarded_weeks
    assert state.xp == 40


def test_week_bonus_not_awarded_early():
    state = GameState()
    complete_quest(HABIT_MEDIUM, day=1, state=state)
    assert state.awarded_weeks == []
    assert state.xp == 10


def test_week_bonus_is_one_time():
    state = GameState(completed_days=[1, 2, 3, 4, 5, 6])
    complete_quest(HABIT_MEDIUM, day=7, state=state)
    before = state.xp
    # Повторное выполнение в тот же день — без второго бонуса за неделю.
    complete_quest(HABIT_MEDIUM, day=7, state=state)
    assert state.awarded_weeks.count(1) == 1
    assert state.xp == before + 20


def test_program_bonus_on_last_day():
    state = GameState(completed_days=list(range(1, 66)))
    complete_quest(HABIT_MEDIUM, day=66, state=state)
    assert state.program_completed is True
    assert state.xp >= 100


def test_is_week_completed():
    assert is_week_completed(1, [1, 2, 3, 4, 5, 6, 7]) is True
    assert is_week_completed(1, [1, 2, 3]) is False
    # Десятая неделя заканчивается на 66-м дне.
    assert is_week_completed(10, list(range(64, 67))) is True


def test_level_thresholds():
    assert xp_for_level(1) == 0
    assert xp_for_level(2) == 85
    assert xp_for_level(3) == 140
    assert level_for_xp(0) == 1
    assert level_for_xp(84) == 1
    assert level_for_xp(85) == 2
    assert level_for_xp(139) == 2
    assert level_for_xp(140) == 3


def test_xp_to_next_level():
    assert xp_to_next_level(0) == 85
    assert xp_to_next_level(85) == 55


def test_rank_names():
    assert rank_name_for_level(1) == "Новичок"
    assert rank_name_for_level(5) == "Ученик"
    assert rank_name_for_level(10) == "Боец"
    assert rank_name_for_level(20) == "Мастер"
    assert rank_name_for_level(30) == "Легенда"
    assert rank_name_for_level(40) == "Титан"


def test_attribute_mapping():
    assert attribute_for(CATEGORY_SPORT) == "strength"
    assert attribute_for(CATEGORY_STUDY) == "wisdom"
    assert attribute_for("sleep") == "recovery"
    assert attribute_for("other") == "discipline"


def test_attribute_gain_by_intensity():
    assert attribute_gain(CATEGORY_SPORT, EASY) == 2
    assert attribute_gain(CATEGORY_SPORT, MEDIUM) == 2
    assert attribute_gain(CATEGORY_SPORT, HARD) == 3


def test_attribute_values_are_clamped_to_hundred():
    attributes = GameAttributes(
        wisdom=99, confidence=99, strength=99, discipline=99, focus=99, recovery=99
    )
    result = apply_attribute_gain(10, attributes, "wisdom")
    assert result.wisdom == 100


def test_hard_mode_resets_program_but_keeps_best_streak():
    state = GameState(xp=500, level=4, streak=3, best_streak=9, completed_days=[1, 2, 3])
    state.attributes = GameAttributes(wisdom=50)
    result = reset_program(state)
    assert result.xp == 0
    assert result.level == 1
    assert result.streak == 0
    assert result.current_day == 1
    assert result.completed_days == []
    assert result.best_streak == 9
    assert result.attributes.wisdom == 50


def test_undo_quest_returns_xp_and_attributes():
    state = GameState()
    gained = complete_quest(HABIT_MEDIUM, day=1, state=state)
    assert gained == 10
    assert state.attributes.strength == 12
    undo_quest(HABIT_MEDIUM, 1, gained, state)
    assert state.xp == 0
    assert state.completed_days == []
    assert state.attributes.strength == 10


def test_undo_quest_removes_week_bonus():
    state = GameState(completed_days=[1, 2, 3, 4, 5, 6])
    gained = complete_quest(HABIT_MEDIUM, day=7, state=state)
    assert 1 in state.awarded_weeks
    undo_quest(HABIT_MEDIUM, 7, gained, state)
    assert state.awarded_weeks == []
    assert state.xp == 0


def test_should_reset():
    assert should_reset(1, True) is True
    assert should_reset(0, True) is False
    assert should_reset(1, False) is False
