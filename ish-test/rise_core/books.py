"""Каталог книг Rise: поиск, разделы, разбор ответа DeepSeek, кэш инсайтов.

Порт LifeResetRU/Models/BookCatalog.swift,
LifeResetRU/AI/DeepSeekBookService.swift и LifeResetRU/Store/BookInsightCache.swift.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from datetime import datetime
from typing import Dict, List, Optional

from .books_data import BOOKS as BOOKS_RAW

PHILOSOPHY = "philosophy"
ECONOMICS = "economics"
PSYCHOLOGY = "psychology"
PRODUCTIVITY = "productivity"
CLASSICS = "classics"
SELF_DEVELOPMENT = "selfDevelopment"

SECTIONS = [
    (PHILOSOPHY, "Философия"),
    (ECONOMICS, "Экономика"),
    (PSYCHOLOGY, "Психология"),
    (PRODUCTIVITY, "Продуктивность"),
    (CLASSICS, "Классика"),
    (SELF_DEVELOPMENT, "Саморазвитие"),
]

SECTION_TITLES = dict(SECTIONS)


@dataclass(frozen=True)
class BookSummary:
    id: str
    title: str
    author: str
    section: str
    summary: str
    key_ideas: List[str]
    action: str

    @property
    def author_initials(self) -> str:
        parts = [p for p in self.author.split(" ") if p][:2]
        initials = [p[0].upper() for p in parts]
        return "".join(initials) if initials else "?"


BOOKS: List[BookSummary] = [
    BookSummary(
        id=b["id"],
        title=b["title"],
        author=b["author"],
        section=b["section"],
        summary=b["summary"],
        key_ideas=list(b["key_ideas"]),
        action=b["action"],
    )
    for b in BOOKS_RAW
]


BOOK_LIST = BOOKS


def books() -> List[BookSummary]:
    return list(BOOK_LIST)


def book(book_id: str) -> Optional[BookSummary]:
    for item in BOOK_LIST:
        if item.id == book_id:
            return item
    return None


def search(query: str, section: Optional[str] = None) -> List[BookSummary]:
    trimmed = query.strip().lower()
    result = []
    for item in BOOK_LIST:
        if section is not None and item.section != section:
            continue
        if not trimmed:
            result.append(item)
            continue
        if trimmed in item.title.lower() or trimmed in item.author.lower():
            result.append(item)
    return result


def section_counts() -> Dict[str, int]:
    counts = {key: 0 for key, _ in SECTIONS}
    for item in BOOK_LIST:
        counts[item.section] = counts.get(item.section, 0) + 1
    return counts


# --- Разбор ответа DeepSeek -------------------------------------------------


class BookAIError(Exception):
    """Ошибки разбора ответа DeepSeek (порт BookAIError)."""

    NO_KEY = "no_key"
    NETWORK = "network"
    BAD_RESPONSE = "bad_response"
    RATE_LIMIT = "rate_limit"
    UNAUTHORIZED = "unauthorized"
    EMPTY_ANSWER = "empty_answer"


@dataclass
class BookInsight:
    title: str
    summary: str
    key_ideas: List[str] = field(default_factory=list)
    action: str = ""
    author: str = ""
    sources: List[str] = field(default_factory=list)
    created_at: datetime = field(default_factory=datetime.now)


_URL_RE = re.compile(r"https?://\S+")


def extract_urls(text: str) -> List[str]:
    """Извлекает ссылки из текста (порт NSRegularExpression)."""
    urls: List[str] = []
    for match in _URL_RE.finditer(text):
        url = match.group(0)
        if url not in urls:
            urls.append(url)
    return urls


def _strip_bullet(line: str) -> str:
    stripped = line.strip()
    for prefix in ("- ", "• ", "– ", "* "):
        if stripped.startswith(prefix):
            return stripped[len(prefix):].strip()
    return stripped


def parse_content(text: str) -> tuple[str, List[str], str, List[str]]:
    """Разбирает структурированный ответ: пересказ, идеи, действие, источники."""
    summary_lines: List[str] = []
    idea_lines: List[str] = []
    action_lines: List[str] = []
    source_lines: List[str] = []

    section = "summary"
    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line:
            continue
        upper = line.upper()
        if upper.startswith("КРАТКИЙ ПЕРЕСКАЗ") or upper.startswith("ПЕРЕСКАЗ"):
            section = "summary"
            continue
        if upper.startswith("КЛЮЧЕВЫЕ ИДЕИ"):
            section = "ideas"
            continue
        if upper.startswith("ПРАКТИЧЕСКОЕ ДЕЙСТВИЕ") or upper.startswith("ДЕЙСТВИЕ"):
            section = "action"
            continue
        if upper.startswith("ИСТОЧНИКИ") or upper.startswith("ИСТОЧНИК"):
            section = "sources"
            continue
        if section == "summary":
            summary_lines.append(_strip_bullet(line))
        elif section == "ideas":
            idea_lines.append(_strip_bullet(line))
        elif section == "action":
            action_lines.append(_strip_bullet(line))
        else:
            source_lines.append(line)

    summary = "\n".join(summary_lines).strip()
    key_ideas = [idea for idea in idea_lines if idea]
    action = " ".join(action_lines).strip()
    sources = extract_urls("\n".join(source_lines))
    return summary, key_ideas, action, sources


def parse_book_response(text: str, fallback_title: str = "") -> BookInsight:
    """Разбирает ответ DeepSeek по книге. Бросает BookAIError при пустом ответе."""
    if not text.strip():
        raise BookAIError(BookAIError.EMPTY_ANSWER)
    summary, key_ideas, action, sources = parse_content(text)
    if not summary and not key_ideas:
        raise BookAIError(BookAIError.BAD_RESPONSE)
    return BookInsight(
        title=fallback_title,
        summary=summary,
        key_ideas=key_ideas,
        action=action,
        sources=sources,
    )


def parse_response(root: dict, fallback_title: str = "") -> BookInsight:
    """Разбирает JSON-ответ DeepSeek (choices[0].message)."""
    choices = root.get("choices")
    if not isinstance(choices, list) or not choices:
        raise BookAIError(BookAIError.BAD_RESPONSE)
    message = choices[0].get("message")
    if not isinstance(message, dict):
        raise BookAIError(BookAIError.BAD_RESPONSE)
    content = message.get("content")
    if isinstance(content, list):
        content = "\n".join(
            part.get("text", "") for part in content if isinstance(part, dict)
        )
    if not isinstance(content, str) or not content.strip():
        raise BookAIError(BookAIError.EMPTY_ANSWER)

    insight = parse_book_response(content, fallback_title)
    urls = list(insight.sources)
    for annotation in message.get("annotations") or []:
        if isinstance(annotation, dict):
            url = annotation.get("url")
            if url and url not in urls:
                urls.append(url)
    for call in message.get("server_tool_calls") or []:
        action = call.get("action") if isinstance(call, dict) else None
        if not isinstance(action, dict):
            continue
        for item in action.get("sources") or []:
            if isinstance(item, dict):
                url = item.get("url")
                if url and url not in urls:
                    urls.append(url)
    insight.sources = urls
    return insight


def parse_quote_content(text: str) -> BookInsight:
    """Разбирает ответ с цитатой: «ЦИТАТА: …» и «АВТОР: …»."""
    quote_text = ""
    author = ""
    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line:
            continue
        upper = line.upper()
        if upper.startswith("ЦИТАТА"):
            value = line[len("ЦИТАТА"):].lstrip(" :").strip()
            if value:
                quote_text = value
        elif upper.startswith("АВТОР"):
            value = line[len("АВТОР"):].lstrip(" :").strip()
            if value:
                author = value
        elif not quote_text:
            quote_text = line
    if not author:
        author = "неизвестен"
    return BookInsight(title="", summary=quote_text, author=author)


def parse_quote_response(root: dict) -> BookInsight:
    choices = root.get("choices")
    if not isinstance(choices, list) or not choices:
        raise BookAIError(BookAIError.BAD_RESPONSE)
    message = choices[0].get("message")
    if not isinstance(message, dict):
        raise BookAIError(BookAIError.BAD_RESPONSE)
    content = message.get("content")
    if not isinstance(content, str) or not content.strip():
        raise BookAIError(BookAIError.EMPTY_ANSWER)
    parsed = parse_quote_content(content)
    return BookInsight(title="", summary=parsed.summary, author=parsed.author)


# --- Кэш разборов книг ------------------------------------------------------


class BookInsightCache:
    """Чистый кэш разборов книг (порт BookInsightCache)."""

    LIMIT = 50

    def __init__(self, entries: Optional[List[BookInsight]] = None) -> None:
        self.entries: List[BookInsight] = list(entries or [])

    @staticmethod
    def key(title: str) -> str:
        return title.strip().lower()

    def insight_for(self, title: str) -> Optional[BookInsight]:
        key = self.key(title)
        for entry in self.entries:
            if self.key(entry.title) == key:
                return entry
        return None

    def insert(self, insight: BookInsight) -> None:
        key = self.key(insight.title)
        self.entries = [e for e in self.entries if self.key(e.title) != key]
        self.entries.append(insight)
        if len(self.entries) > self.LIMIT:
            self.entries = self.entries[len(self.entries) - self.LIMIT:]
