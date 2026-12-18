"""Тесты здоровья: калории, сон, Alarmy (порт LifeResetRUTests/HealthTests.swift)."""

from __future__ import annotations

from rise_core.health import (
    FEMALE,
    MALE,
    STAGE_AWAKE,
    STAGE_CORE,
    STAGE_DEEP,
    STAGE_REM,
    bmr,
    duration_minutes,
    parse_alarmy_report,
    sleep_efficiency,
    sleep_score,
    tdee,
)

from rise_core.health import activity_multiplier


def test_bmr_male():
    # 80 кг, 180 см, 30 лет: 10*80 + 6.25*180 - 5*30 + 5 = 1780
    assert bmr(80, 180, 30, MALE) == 1780


def test_bmr_female():
    # 60 кг, 165 см, 30 лет: 10*60 + 6.25*165 - 5*30 - 161 = 1320.25
    assert bmr(60, 165, 30, FEMALE) == 1320.25


def test_bmr_respects_minimum_age():
    assert bmr(80, 180, 5, MALE) == bmr(80, 180, 14, MALE)


def test_tdee_uses_activity_multiplier():
    assert activity_multiplier(1) == 1.2
    assert activity_multiplier(2) == 1.375
    assert activity_multiplier(3) == 1.55
    assert activity_multiplier(4) == 1.725
    assert activity_multiplier(5) == 1.9
    assert tdee(80, 180, 30, MALE, 1) == 1780 * 1.2


def test_sleep_efficiency():
    stages = {STAGE_AWAKE: 30.0, STAGE_CORE: 240.0, STAGE_DEEP: 90.0, STAGE_REM: 60.0}
    # 390 минут сна из 420 минут в постели.
    assert round(sleep_efficiency(stages) * 100) == 93


def test_sleep_score_is_bounded():
    stages = {STAGE_AWAKE: 30.0, STAGE_CORE: 240.0, STAGE_DEEP: 90.0, STAGE_REM: 60.0}
    score = sleep_score(stages)
    assert 0 <= score <= 100
    assert score >= 0


def test_duration_minutes_formats():
    assert duration_minutes("1h 30m") == 90
    assert duration_minutes("45m") == 45
    assert duration_minutes("30s") == 0.5


def test_alarmy_parser_reads_english_stages():
    report = "\n".join(
        [
            "Sleep Quality Score: 85",
            "Deep Sleep: 1h 30m",
            "REM Sleep: 45m",
            "Light Sleep: 3h 30m",
            "Awake: 30m",
        ]
    )
    result = parse_alarmy_report(report)
    assert result.quality_score == 85
    assert result.stages[STAGE_DEEP] == 90
    assert result.stages[STAGE_REM] == 45
    assert result.stages[STAGE_CORE] == 210
    assert result.stages[STAGE_AWAKE] == 30
    assert result.has_data is True


def test_alarmy_parser_ignores_unknown_lines():
    report = "\n".join(
        [
            "Deep Sleep: 40m",
            "Weather was cloudy",
            "Caffeine: 2 cups",
            "Mood: good",
        ]
    )
    result = parse_alarmy_report(report)
    assert result.stages[STAGE_DEEP] == 40
    assert len(result.unrecognized_lines) == 3
    assert result.unsupported_language_lines == []


def test_alarmy_parser_rejects_cyrillic_lines():
    report = "\n".join(
        [
            "Сон так себе",
            "Deep sleep: 1h 30m",
            "Score: 90",
        ]
    )
    result = parse_alarmy_report(report)
    assert result.unsupported_language_lines == ["Сон так себе"]
    assert result.quality_score == 90
    assert result.stages[STAGE_DEEP] == 90
