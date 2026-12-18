# Rise: офлайн-тесты на iPhone (iSH)

Набор — Python-порт чистой логики приложения Rise (проект `/workspace/life-reset-ru`).
Он нужен, чтобы прогнать проверки игровой механики, калькулятора калорий,
разбора отчёта Alarmy, MET-расчёта, генератора программы, каталога книг,
цитаты дня и разборов ответов DeepSeek/Spru **прямо на iPhone** — в iSH,
эмуляторе Linux на iOS.

Сеть не используется нигде: все вычисления офлайн, тяжёлые зависимости не нужны.
Требуется только стандартная библиотека Python 3.

## Что внутри

```
ish-test/
├── rise_core/            # чистая логика (порт RiseCore)
│   ├── engine.py         # XP, уровни, серии, атрибуты, жёсткий режим
│   ├── health.py         # BMR/TDEE, качество сна, разбор отчёта Alarmy
│   ├── met.py            # локальный MET-калькулятор (таблица + формула)
│   ├── program.py        # генератор 66-дневной программы
│   ├── books.py          # каталог книг, разбор ответа DeepSeek, кэш инсайтов
│   ├── quotes.py         # цитата дня (офлайн-набор)
│   ├── consult.py        # разбор ответа Spru/Telegram, deep-link, калории
│   ├── save_data.py      # версия схемы и миграции сохранений
│   ├── books_data.py     # данные каталога (сгенерированы из Swift)
│   ├── quotes_data.py    # набор цитат (сгенерирован из Swift)
│   └── met_data.py       # таблица MET (сгенерирована из Swift)
├── tests/                # 83 тест-кейса (совместимы с pytest)
├── tools/generate_data.py# пересборка данных из Swift-исходников
└── run_tests.py          # собственный раннер, без pytest
```

## Установка в iSH

1. Установите iSH из App Store и откройте его.
2. Поставьте Python:
   ```
   apk add python3
   ```
3. Скопируйте папку `ish-test` на телефон. Варианты:
   - через «Файлы» / Onmyode: положите архив в «Мои файлы», распакуйте в iSH;
   - через `curl` с любого хостинга файлов (gist, GitHub Raw и т. п.):
     ```
     cd ~
     curl -L -o ish-test.zip <ссылка>
     unzip ish-test.zip
     ```
   - через iCloud/облако и `wget`.
4. Перейдите в папку и запустите тесты.

## Запуск

Без pytest (рекомендуется — ничего ставить не нужно):

```
cd ~/ish-test
python3 run_tests.py
```

С pytest:

```
apk add python3
pip install pytest
python3 -m pytest tests -q
```

Ожидаемый итог: `Всего: 83, успешно: 83, провалено: 0` (раннер)
или `83 passed` (pytest). Ненулевой код возврата означает падения.

## Что проверяется

| Модуль | Кейсы | Совпадает с |
|---|---|---|
| `tests/test_engine.py` | XP 8/10/15, уровни 85/140, серия и ×2 на 7-м дне, бонус недели 20 XP при полной неделе, бонус программы 100 XP, атрибуты 2/2/3 и кламп 0…100, жёсткий режим | `LifeResetRUTests/GameEngineTests.swift` |
| `tests/test_health.py` | BMR 1780 / 1320,25, TDEE ×1,2, эффективность сна 390/420, разбор Alarmy («1h 30m», «45m», «30s»), отказ от русских строк | `LifeResetRUTests/HealthTests.swift` |
| `tests/test_met.py` | MET 3,5 × 80 кг × 60 мин = 294 ккал, синонимы «бег»/«ходьба»/«йога», разбор ответов DeepSeek и Spru, deep-link ≤ 64 символов | `LifeResetRUTests/CalorieProviderTests.swift` |
| `tests/test_books.py` | 108 книг, 6 разделов, уникальные id и названия, 1–3 абзаца, 3–5 идей, разбор блоков DeepSeek, кэш из 50 записей | `LifeResetRUTests/BookLibraryTests.swift`, `BookInsightCacheTests.swift` |
| `tests/test_program_quotes_save.py` | 10 недель и 66 дней, интенсивность по неделям, недельное расписание привычки, цитата дня, схема версии 5 и миграции 1→5 | `LifeResetRUTests/ProgramGeneratorTests.swift`, `SaveDataTests.swift` |

## Пересборка данных каталога

Данные каталога не выдуманы: скрипт `tools/generate_data.py` разбирает
`LifeResetRU/Models/BookCatalog.swift` и `LifeResetRU/Models/Books/*.swift`
и формирует `books_data.py`, `quotes_data.py`, `met_data.py`.

```
python3 tools/generate_data.py
```

Ожидаемый вывод:

```
книг: 108
  Философия: 20
  Экономика: 19
  Психология: 19
  Продуктивность: 15
  Классика: 15
  Саморазвитие: 20
цитат: 42
записей MET: 37, синонимов: 12
```

Скрипт нужно запускать из корня набора (`ish-test/tools/generate_data.py`),
пути к Swift-исходникам в нём указаны относительно каталога проекта.

## Ограничения

- Тесты проверяют чистую логику, а не SwiftUI-интерфейс и не сборку приложения.
- В iSH нет Swift-тулчейна, поэтому XCTest на iPhone не запускается — это
  компенсирующий, а не заменяющий инструмент.
- Сетевых вызовов нет намеренно: DeepSeek и Telegram в тестах не участвуют,
  проверяется только разбор их ответов.
