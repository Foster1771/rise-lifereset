#!/usr/bin/env python3
"""Генератор симлинков Swift Package RiseCore.

Пакет RiseCore (RiseCore/Package.swift) собирает ту же чистую логику, что и
приложение, но без SwiftUI/UIKit/HealthKit/Security/Observation, поэтому её
можно гонять в CI на Linux: `swift test --package-path RiseCore`.

Чтобы код не расходился, в RiseCore/Sources/RiseCore НЕТ копий файлов —
там симлинки на реальные файлы проекта LifeResetRU. Скрипт создаёт/обновляет
дерево симлинков:

    python Tools/make_rise_core.py

Режимы:
    (по умолчанию)  — симлинки на файлы проекта;
    --copy          — вместо симлинков копировать файлы (запасной вариант,
                      если окружение не умеет отдавать симлинки в архиве).

Список файлов фиксирован вручную: в пакет попадает только логика без
UIKit/SwiftUI/HealthKit/Security/Observation.
"""

from __future__ import annotations

import argparse
import os
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PKG = ROOT / "RiseCore"
SRC = PKG / "Sources" / "RiseCore"
TESTS = PKG / "Tests" / "RiseCoreTests"

# (путь внутри пакета, путь внутри проекта)
SOURCES: list[tuple[str, str]] = [
    # Engine
    ("Engine/LevelSystem.swift", "LifeResetRU/Engine/LevelSystem.swift"),
    ("Engine/AttributeSystem.swift", "LifeResetRU/Engine/AttributeSystem.swift"),
    ("Engine/GameEngine.swift", "LifeResetRU/Engine/GameEngine.swift"),
    ("Engine/HardMode.swift", "LifeResetRU/Engine/HardMode.swift"),
    # Health
    ("Health/HealthModels.swift", "LifeResetRU/Health/HealthModels.swift"),
    ("Health/HealthKitFeature.swift", "LifeResetRU/Health/HealthKitFeature.swift"),
    ("Health/CalorieCalculator.swift", "LifeResetRU/Health/CalorieCalculator.swift"),
    ("Health/SleepQualityScorer.swift", "LifeResetRU/Health/SleepQualityScorer.swift"),
    ("Health/AlarmyReportParser.swift", "LifeResetRU/Health/AlarmyReportParser.swift"),
    # Store (чистая часть)
    ("Store/ProgramGenerator.swift", "LifeResetRU/Store/ProgramGenerator.swift"),
    ("Store/ProgramBuilder.swift", "LifeResetRU/Store/ProgramBuilder.swift"),
    ("Store/SeedData.swift", "LifeResetRU/Store/SeedData.swift"),
    ("Store/Persistence.swift", "LifeResetRU/Store/Persistence.swift"),
    ("Store/BookInsightCache.swift", "LifeResetRU/Store/BookInsightCache.swift"),
    # Models
    ("Models/UserProfile.swift", "LifeResetRU/Models/UserProfile.swift"),
    ("Models/Habit.swift", "LifeResetRU/Models/Habit.swift"),
    ("Models/Quest.swift", "LifeResetRU/Models/Quest.swift"),
    ("Models/JournalEntry.swift", "LifeResetRU/Models/JournalEntry.swift"),
    ("Models/GameState.swift", "LifeResetRU/Models/GameState.swift"),
    ("Models/MotivationalCard.swift", "LifeResetRU/Models/MotivationalCard.swift"),
    ("Models/Program.swift", "LifeResetRU/Models/Program.swift"),
    ("Models/ToolState.swift", "LifeResetRU/Models/ToolState.swift"),
    ("Models/SaveData.swift", "LifeResetRU/Models/SaveData.swift"),
    ("Models/ExerciseSession.swift", "LifeResetRU/Models/ExerciseSession.swift"),
    ("Models/HealthQuestMetric.swift", "LifeResetRU/Models/HealthQuestMetric.swift"),
    ("Models/BookCatalog.swift", "LifeResetRU/Models/BookCatalog.swift"),
    ("Models/QuoteOfDay.swift", "LifeResetRU/Models/QuoteOfDay.swift"),
    # Книги по разделам
    ("Models/Books/PhilosophyBooks.swift", "LifeResetRU/Models/Books/PhilosophyBooks.swift"),
    ("Models/Books/EconomyBooks.swift", "LifeResetRU/Models/Books/EconomyBooks.swift"),
    ("Models/Books/PsychologyBooks.swift", "LifeResetRU/Models/Books/PsychologyBooks.swift"),
    ("Models/Books/ProductivityBooks.swift", "LifeResetRU/Models/Books/ProductivityBooks.swift"),
    ("Models/Books/ClassicsBooks.swift", "LifeResetRU/Models/Books/ClassicsBooks.swift"),
    ("Models/Books/SelfDevelopmentBooks.swift", "LifeResetRU/Models/Books/SelfDevelopmentBooks.swift"),
    ("Models/Books/PhilosophyExtra.swift", "LifeResetRU/Models/Books/PhilosophyExtra.swift"),
    ("Models/Books/EconomyExtra.swift", "LifeResetRU/Models/Books/EconomyExtra.swift"),
    ("Models/Books/PsychologyExtra.swift", "LifeResetRU/Models/Books/PsychologyExtra.swift"),
    ("Models/Books/ProductivityExtra.swift", "LifeResetRU/Models/Books/ProductivityExtra.swift"),
    ("Models/Books/ClassicsExtra.swift", "LifeResetRU/Models/Books/ClassicsExtra.swift"),
    # AI
    ("AI/MetCalculator.swift", "LifeResetRU/AI/MetCalculator.swift"),
    ("AI/DeepSeekCalorieService.swift", "LifeResetRU/AI/DeepSeekCalorieService.swift"),
    ("AI/DeepSeekBookService.swift", "LifeResetRU/AI/DeepSeekBookService.swift"),
    ("AI/SpruConsultService.swift", "LifeResetRU/AI/SpruConsultService.swift"),
]

# Тесты: те же файлы, что и в Xcode-таргете LifeResetRUTests.
# Внутри файла импорт модуля выбирается условной компиляцией:
#   #if canImport(RiseCore)  -> @testable import RiseCore   (swift test)
#   #else                    -> @testable import LifeResetRU (Xcode)
TEST_FILES = [
    "GameEngineTests.swift",
    "ProgramGeneratorTests.swift",
    "HealthTests.swift",
    "CalorieProviderTests.swift",
    "SaveDataTests.swift",
    "BookLibraryTests.swift",
    "BookInsightCacheTests.swift",
]


def rel_link(link: Path, target: Path) -> str:
    return os.path.relpath(target, link.parent)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--copy", action="store_true", help="копировать файлы вместо симлинков")
    args = parser.parse_args()

    SRC.mkdir(parents=True, exist_ok=True)
    TESTS.mkdir(parents=True, exist_ok=True)

    missing: list[str] = []
    for rel_pkg, rel_project in SOURCES:
        src = ROOT / rel_project
        link = SRC / rel_pkg
        if not src.is_file():
            missing.append(rel_project)
            continue
        link.parent.mkdir(parents=True, exist_ok=True)
        if link.exists() or link.is_symlink():
            link.unlink()
        if args.copy:
            shutil.copyfile(src, link)
        else:
            os.symlink(rel_link(link, src), link)

    for name in TEST_FILES:
        src = ROOT / "LifeResetRUTests" / name
        link = TESTS / name
        if not src.is_file():
            missing.append(f"LifeResetRUTests/{name}")
            continue
        if link.exists() or link.is_symlink():
            link.unlink()
        if args.copy:
            shutil.copyfile(src, link)
        else:
            os.symlink(rel_link(link, src), link)

    # Удаляем устаревшие файлы, которых больше нет в списке.
    expected = {SRC / rel for rel, _ in SOURCES} | {TESTS / name for name in TEST_FILES}
    for path in list(SRC.rglob("*.swift")) + list(TESTS.rglob("*.swift")):
        if path not in expected:
            path.unlink()
            print(f"Удалён устаревший файл пакета: {path.relative_to(PKG)}")

    if missing:
        print("Нет исходников: " + ", ".join(missing), file=sys.stderr)
        return 1
    print(f"RiseCore: {len(SOURCES)} исходников и {len(TEST_FILES)} тестов — "
          f"{'скопировано' if args.copy else 'симлинки'}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
