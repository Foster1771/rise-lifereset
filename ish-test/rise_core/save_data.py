"""Сохранение: версия схемы и миграции.

Порт LifeResetRU/Models/SaveData.swift (только логика схемы и миграций).
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Any, Dict, List, Optional

CURRENT_SCHEMA_VERSION = 6


def recommended_budget(weight_kg: float, height_cm: float, age: int, gender: str) -> int:
    """Бюджет калорий: BMR × 1,4 (порт ToolState.recommendedBudget)."""
    from .health import bmr

    return int(round(bmr(weight_kg, height_cm, age, gender) * 1.4))


@dataclass
class SaveData:
    schema_version: int = CURRENT_SCHEMA_VERSION
    profile: Dict[str, Any] = field(default_factory=dict)
    game_state: Dict[str, Any] = field(default_factory=dict)
    program: Dict[str, Any] = field(default_factory=dict)
    habits: List[Dict[str, Any]] = field(default_factory=list)
    quests: List[Dict[str, Any]] = field(default_factory=list)
    tool_state: Dict[str, Any] = field(default_factory=dict)
    settings: Dict[str, Any] = field(default_factory=dict)
    shown_card_ids: List[str] = field(default_factory=list)
    last_evaluated_day: int = 0
    health_metrics: Dict[str, Any] = field(default_factory=dict)
    health_settings: Dict[str, Any] = field(default_factory=dict)
    exercise_sessions: List[Dict[str, Any]] = field(default_factory=list)
    calorie_cache: List[Dict[str, Any]] = field(default_factory=list)
    ai_settings: Dict[str, Any] = field(default_factory=dict)
    book_insight_cache: Optional[List[Dict[str, Any]]] = None
    daily_quote: Optional[Dict[str, Any]] = None

    def migrate(self) -> "SaveData":
        """Миграция данных с предыдущих версий схемы (порт SaveData.migrate)."""
        if self.schema_version >= CURRENT_SCHEMA_VERSION:
            return self
        if self.schema_version < 2:
            # v1 → v2: добавлены настройки уведомлений.
            self.settings = {}
        if self.schema_version < 3:
            # v2 → v3: добавлены параметры калорий и блокировщика экрана.
            profile = self.profile or {}
            self.tool_state = dict(self.tool_state or {})
            self.tool_state["daily_calorie_budget"] = recommended_budget(
                float(profile.get("weight_kg", 70)),
                float(profile.get("height_cm", 175)),
                int(profile.get("age", 30)),
                str(profile.get("gender", "preferNotToSay")),
            )
        if self.schema_version < 4:
            # v3 → v4: добавлены здоровье, тренировки и настройки провайдеров.
            self.health_metrics = {}
            self.health_settings = {}
            self.exercise_sessions = []
            self.calorie_cache = []
            self.ai_settings = {}
        if self.schema_version < 5:
            # v4 → v5: добавлены библиотека книг, кэш разборов и цитата дня.
            self.book_insight_cache = None
            self.daily_quote = None
        if self.schema_version < 6:
            # v5 → v6: добавлен экономичный режим оформления.
            settings = dict(self.settings or {})
            settings["economy_mode"] = False
            self.settings = settings
        self.schema_version = CURRENT_SCHEMA_VERSION
        return self

    def to_dict(self) -> Dict[str, Any]:
        return {
            "schema_version": self.schema_version,
            "profile": self.profile,
            "game_state": self.game_state,
            "program": self.program,
            "habits": self.habits,
            "quests": self.quests,
            "tool_state": self.tool_state,
            "settings": self.settings,
            "shown_card_ids": self.shown_card_ids,
            "last_evaluated_day": self.last_evaluated_day,
            "health_metrics": self.health_metrics,
            "health_settings": self.health_settings,
            "exercise_sessions": self.exercise_sessions,
            "calorie_cache": self.calorie_cache,
            "ai_settings": self.ai_settings,
            "book_insight_cache": self.book_insight_cache,
            "daily_quote": self.daily_quote,
        }

    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "SaveData":
        """Разбирает сохранение и применяет миграции.

        Отсутствующие поля берутся по умолчанию — так же, как `decodeIfPresent`
        в Swift-коде.
        """
        save = cls(
            schema_version=int(data.get("schema_version", CURRENT_SCHEMA_VERSION)),
            profile=data.get("profile") or {},
            game_state=data.get("game_state") or {},
            program=data.get("program") or {},
            habits=list(data.get("habits") or []),
            quests=list(data.get("quests") or []),
            tool_state=data.get("tool_state") or {},
            settings=dict(data.get("settings") or {}),
            shown_card_ids=list(data.get("shown_card_ids") or []),
            last_evaluated_day=int(data.get("last_evaluated_day", 0)),
            health_metrics=data.get("health_metrics") or {},
            health_settings=data.get("health_settings") or {},
            exercise_sessions=list(data.get("exercise_sessions") or []),
            calorie_cache=list(data.get("calorie_cache") or []),
            ai_settings=data.get("ai_settings") or {},
            book_insight_cache=data.get("book_insight_cache"),
            daily_quote=data.get("daily_quote"),
        )
        return save.migrate()
