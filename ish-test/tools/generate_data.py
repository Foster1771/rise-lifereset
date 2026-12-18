#!/usr/bin/env python3
"""Генератор Python-данных каталога книг, цитат и таблицы MET из Swift-исходников.

Запуск:
    python3 tools/generate_data.py

Скрипт парсит файлы проекта Rise (LifeResetRU) и собирает:
    rise_core/books_data.py   — 108 книг каталога (id, название, автор, раздел,
                                пересказ, ключевые идеи, практическое действие);
    rise_core/quotes_data.py  — встроенный набор цитат;
    rise_core/met_data.py     — таблица MET и синонимы упражнений.

Ничего не выдумывается: тексты берутся из Swift-файлов как есть.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
APP = ROOT / "LifeResetRU"
OUT = Path(__file__).resolve().parents[1] / "rise_core"

SECTION_NAMES = {
    "philosophy": "Философия",
    "economics": "Экономика",
    "psychology": "Психология",
    "productivity": "Продуктивность",
    "classics": "Классика",
    "selfDevelopment": "Саморазвитие",
}


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def swift_multiline(raw: str) -> str:
    """Приводит тело Swift-многострочного литерала к строке Swift.

    Swift убирает общий отступ, склеивает строки с `\\` в конце и сохраняет
    пустые строки как разделитель абзацев (`\\n\\n`).
    """
    lines = raw.split("\n")
    # Убираем пустые строки по краям.
    while lines and not lines[0].strip():
        lines.pop(0)
    while lines and not lines[-1].strip():
        lines.pop()
    if not lines:
        return ""
    indent = min((len(l) - len(l.lstrip(" ")) for l in lines if l.strip()), default=0)
    stripped = [l[indent:] if l.strip() else "" for l in lines]
    # Склейка продолжений строки (`\\` в конце строки) и абзацев.
    paragraphs: list[str] = []
    current: list[str] = []
    for line in stripped:
        if not line.strip():
            if current:
                paragraphs.append("".join(current).strip())
                current = []
            continue
        if line.endswith("\\"):
            current.append(line[:-1])
        else:
            current.append(line)
    if current:
        paragraphs.append("".join(current).strip())
    return "\n\n".join(p for p in paragraphs if p)


def unquote_swift(literal: str) -> str:
    """Разбирает Swift-строковый литерал в обычную строку Python."""
    body = literal
    body = body.replace('\\"', '"').replace("\\'", "'")
    body = body.replace("\\n", "\n").replace("\\t", "\t")
    return body


def split_summaries(text: str) -> list[str]:
    """Вырезает содержимое каждого вызова BookSummary(...) по балансу скобок."""
    blocks: list[str] = []
    marker = "BookSummary("
    pos = 0
    while True:
        start = text.find(marker, pos)
        if start < 0:
            break
        i = start + len(marker)
        depth = 1
        in_string = False
        while i < len(text) and depth > 0:
            ch = text[i]
            if in_string:
                if ch == "\\":
                    i += 2
                    continue
                if ch == '"':
                    in_string = False
            elif ch == '"':
                in_string = True
            elif ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        blocks.append(text[start + len(marker):i])
        pos = i + 1
    return blocks


def parse_books() -> list[dict]:
    books: list[dict] = []
    files = sorted((APP / "Models" / "Books").glob("*.swift"))
    for path in files:
        text = read(path)
        for block in split_summaries(text):
            def grab(name: str) -> str | None:
                m = re.search(rf'{name}:\s*"((?:[^"\\]|\\.)*)"', block)
                return unquote_swift(m.group(1)) if m else None
            bid = grab("id")
            title = grab("title")
            author = grab("author")
            action = grab("action")
            if not (bid and title and author and action):
                continue
            sec = re.search(r"section:\s*\.(\w+)", block)
            section = sec.group(1) if sec else "philosophy"
            summ = re.search(r'summary:\s*"""(.*?)"""', block, re.S)
            summary = swift_multiline(summ.group(1)) if summ else ""
            ideas_block = re.search(r"keyIdeas:\s*\[(.*?)\n\s*\]", block, re.S)
            ideas: list[str] = []
            if ideas_block:
                for item in re.finditer(r'"((?:[^"\\]|\\.)*)"', ideas_block.group(1)):
                    ideas.append(unquote_swift(item.group(1)))
            books.append({
                "id": bid,
                "title": title,
                "author": author,
                "section": section,
                "summary": summary,
                "key_ideas": ideas,
                "action": action,
            })
    return books


def parse_quotes() -> list[dict]:
    text = read(APP / "Models" / "QuoteOfDay.swift")
    quotes: list[dict] = []
    pattern = r'DailyQuote\(text:\s*"((?:[^"\\]|\\.)*)",\s*author:\s*"((?:[^"\\]|\\.)*)"\)'
    for m in re.finditer(pattern, text):
        quotes.append({"text": unquote_swift(m.group(1)), "author": unquote_swift(m.group(2))})
    return quotes


def parse_met() -> tuple[list[dict], dict[str, str]]:
    text = read(APP / "AI" / "MetCalculator.swift")
    entries: list[dict] = []
    pattern = (
        r'Entry\(key:\s*"((?:[^"\\]|\\.)*)",\s*title:\s*"((?:[^"\\]|\\.)*)",\s*'
        r'met:\s*([\d.]+),\s*kind:\s*\.(\w+),\s*source:\s*"((?:[^"\\]|\\.)*)"\)'
    )
    for m in re.finditer(pattern, text):
        entries.append({
            "key": unquote_swift(m.group(1)),
            "title": unquote_swift(m.group(2)),
            "met": float(m.group(3)),
            "kind": m.group(4),
            "source": unquote_swift(m.group(5)),
        })
    syn_block = re.search(r"let synonyms:\s*\[String:\s*String\]\s*=\s*\[(.*?)\n\s*\]", text, re.S)
    synonyms: dict[str, str] = {}
    if syn_block:
        for m in re.finditer(r'"((?:[^"\\]|\\.)*)":\s*"((?:[^"\\]|\\.)*)"', syn_block.group(1)):
            synonyms[unquote_swift(m.group(1))] = unquote_swift(m.group(2))
    return entries, synonyms


def py_str(value: str) -> str:
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def write_books(books: list[dict]) -> None:
    lines = [
        '"""Каталог книг Rise.',
        "",
        "Сгенерировано скриптом tools/generate_data.py из Swift-исходников",
        "LifeResetRU/Models/Books/*.swift. Не редактировать вручную.",
        '"""',
        "",
        "BOOKS = [",
    ]
    for b in books:
        lines.append("    {")
        lines.append(f'        "id": {py_str(b["id"])},')
        lines.append(f'        "title": {py_str(b["title"])},')
        lines.append(f'        "author": {py_str(b["author"])},')
        lines.append(f'        "section": {py_str(b["section"])},')
        lines.append(f'        "summary": {py_str(b["summary"])},')
        lines.append('        "key_ideas": [')
        for idea in b["key_ideas"]:
            lines.append(f"            {py_str(idea)},")
        lines.append("        ],")
        lines.append(f'        "action": {py_str(b["action"])},')
        lines.append("    },")
    lines.append("]")
    lines.append("")
    (OUT / "books_data.py").write_text("\n".join(lines), encoding="utf-8")


def write_quotes(quotes: list[dict]) -> None:
    lines = [
        '"""Встроенный набор цитат Rise.',
        "",
        "Сгенерировано скриптом tools/generate_data.py из",
        "LifeResetRU/Models/QuoteOfDay.swift.",
        '"""',
        "",
        "QUOTES = [",
    ]
    for q in quotes:
        lines.append(f"    {{'text': {py_str(q['text'])}, 'author': {py_str(q['author'])}}},")
    lines.append("]")
    lines.append("")
    (OUT / "quotes_data.py").write_text("\n".join(lines), encoding="utf-8")


def write_met(entries: list[dict], synonyms: dict[str, str]) -> None:
    lines = [
        '"""Таблица MET Rise.',
        "",
        "Сгенерировано скриптом tools/generate_data.py из",
        "LifeResetRU/AI/MetCalculator.swift.",
        '"""',
        "",
        "MET_TABLE = [",
    ]
    for e in entries:
        lines.append(
            f"    {{'key': {py_str(e['key'])}, 'title': {py_str(e['title'])}, "
            f"'met': {e['met']!r}, 'kind': {py_str(e['kind'])}, 'source': {py_str(e['source'])}}},"
        )
    lines.append("]")
    lines.append("")
    lines.append("SYNONYMS = {")
    for k, v in synonyms.items():
        lines.append(f"    {py_str(k)}: {py_str(v)},")
    lines.append("}")
    lines.append("")
    (OUT / "met_data.py").write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    if not APP.exists():
        print(
            "Не найден каталог Swift-исходников: " + str(APP) + "\n"
            "Скрипт предназначен для запуска внутри проекта Rise. "
            "Готовые данные уже лежат в rise_core/*.py.",
            file=sys.stderr,
        )
        return 1
    books = parse_books()
    quotes = parse_quotes()
    entries, synonyms = parse_met()
    if not books:
        print("ОШИБКА: не найдено ни одной книги", file=sys.stderr)
        return 1
    counts: dict[str, int] = {}
    for b in books:
        counts[b["section"]] = counts.get(b["section"], 0) + 1
    ids = [b["id"] for b in books]
    titles = [b["title"].lower() for b in books]
    assert len(set(ids)) == len(ids), "повторяющиеся id"
    assert len(set(titles)) == len(titles), "повторяющиеся названия"
    write_books(books)
    write_quotes(quotes)
    write_met(entries, synonyms)
    print(f"книг: {len(books)}")
    for name in SECTION_NAMES:
        print(f"  {SECTION_NAMES[name]}: {counts.get(name, 0)}")
    print(f"цитат: {len(quotes)}")
    print(f"записей MET: {len(entries)}, синонимов: {len(synonyms)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
