"""Тесты MET-калькулятора и разбора ответов провайдеров.

Порт LifeResetRUTests/CalorieProviderTests.swift.
"""

from __future__ import annotations

from rise_core.consult import (
    SpruConsultError,
    base64url,
    deep_link_payload,
    deep_link_url,
    extract_calories,
    parse_answer,
)
from rise_core.met import (
    LIGHT,
    MODERATE,
    TABLE,
    VIGOROUS,
    calories,
    find,
    formula_text,
    met_value,
    suggestions,
)


def test_table_is_not_empty_and_has_sources():
    assert TABLE
    assert all(entry.source.startswith("http") for entry in TABLE)
    assert all(entry.met > 0 for entry in TABLE)


def test_find_by_russian_synonym():
    assert find("бег").key == "running 8.1 mph"
    assert find("Ходьба").key == "walking 3 mph"
    assert find("йога").key == "yoga"


def test_find_is_case_insensitive_and_trims():
    assert find("  YOGA  ") is not None
    assert find("   ") is None
    assert find("несуществующее упражнение") is None


def test_intensity_changes_met_value():
    light = met_value("бег", LIGHT)
    moderate = met_value("бег", MODERATE)
    vigorous = met_value("бег", VIGOROUS)
    assert light < moderate < vigorous


def test_calorie_formula():
    # MET 3,5 × 3,5 × 80 ÷ 200 × 60 = 294 ккал.
    value = calories(met_value("ходьба", MODERATE), 80, 60, "cardio")
    assert value is not None
    assert abs(value - 294) < 1


def test_calories_return_none_for_invalid_input():
    assert calories(met_value("бег", MODERATE), 0, 60, "cardio") is None
    assert calories(met_value("бег", MODERATE), 80, 0, "cardio") is None
    assert find("что-то неизвестное") is None


def test_formula_text_mentions_method():
    text = formula_text(3.5, 80, 60)
    assert "MET" in text
    assert "80" in text


def test_suggestions_are_available():
    assert suggestions()


def test_deepseek_extracts_calories():
    assert extract_calories("Примерно 320 ккал за 40 минут бега. MET около 9.") == 320


def test_deepseek_extracts_calories_by_keyword():
    assert extract_calories("калорий: 250") == 250
    assert extract_calories("kcal: 180") == 180


def test_deepseek_returns_none_without_numbers():
    assert extract_calories("нет чисел") is None


def test_spru_answer_parsing():
    answer = parse_answer("калорий: 320\nисточник: https://example.com/met")
    assert answer.calories == 320
    assert answer.sources == ["https://example.com/met"]


def test_spru_answer_without_source():
    answer = parse_answer("калорий: 210")
    assert answer.calories == 210
    assert answer.sources == []


def test_spru_answer_without_calories_raises():
    try:
        parse_answer("не знаю")
    except SpruConsultError:
        return
    raise AssertionError("Ожидалась ошибка разбора ответа")


def test_spru_deep_link_payload_fits_limit():
    payload = deep_link_payload("Бег на улице 45 минут вес 82 кг")
    assert len(payload) <= 64
    assert "=" not in payload
    assert "+" not in payload


def test_spru_deep_link_url():
    url = deep_link_url(deep_link_payload("тест"))
    assert url.startswith("tg://resolve")


def test_base64url_has_no_padding():
    assert not base64url("тест").endswith("=")
