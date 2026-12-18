#!/usr/bin/env python3
"""Собственный раннер тестов Rise (без pytest).

Запуск:  python3 run_tests.py
Печатает PASS/FAIL по каждому кейсу и возвращает ненулевой код,
если есть падения. Работает только на стандартной библиотеке —
подходит для iSH (apk add python3), где pytest может быть недоступен.

Тесты совместимы и с pytest:  python3 -m pytest tests
"""

from __future__ import annotations

import importlib
import os
import sys
import traceback

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

TEST_MODULES = [
    "tests.test_engine",
    "tests.test_health",
    "tests.test_met",
    "tests.test_books",
    "tests.test_program_quotes_save",
]


def collect(module_names):
    cases = []
    for name in module_names:
        try:
            module = importlib.import_module(name)
        except Exception as error:  # noqa: BLE001
            cases.append((name, "<импорт модуля>", lambda e=error: (_ for _ in ()).throw(e)))
            continue
        for attribute in sorted(dir(module)):
            if attribute.startswith("test_"):
                function = getattr(module, attribute)
                if callable(function):
                    cases.append((name, attribute, function))
    return cases


def main() -> int:
    cases = collect(TEST_MODULES)
    passed = 0
    failed = []
    for module_name, case_name, function in cases:
        try:
            function()
        except Exception as error:  # noqa: BLE001
            failed.append((module_name, case_name, error, traceback.format_exc()))
            print(f"FAIL {module_name}.{case_name}: {error}")
        else:
            passed += 1
            print(f"PASS {module_name}.{case_name}")

    print("-" * 50)
    print(f"Всего: {len(cases)}, успешно: {passed}, провалено: {len(failed)}")
    if failed:
        print("\nПодробности падений:\n")
        for module_name, case_name, error, trace in failed:
            print(f"--- {module_name}.{case_name} ---")
            print(trace)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
