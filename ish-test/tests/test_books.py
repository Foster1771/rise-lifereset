"""Тесты каталога книг, разбора ответа DeepSeek и кэша инсайтов.

Порт LifeResetRUTests/BookLibraryTests.swift и BookInsightCacheTests.swift.
"""

from __future__ import annotations

from rise_core.books import (
    BookAIError,
    BookInsight,
    BookInsightCache,
    BOOKS,
    SECTIONS,
    book,
    parse_book_response,
    parse_content,
    parse_quote_content,
    parse_quote_response,
    parse_response,
    search,
    section_counts,
)

RESPONSE_TEXT = """КРАТКИЙ ПЕРЕСКАЗ
Книга о том, как менять привычки.
Вторая строка пересказа.

КЛЮЧЕВЫЕ ИДЕИ
- Первая идея
- Вторая идея

ПРАКТИЧЕСКОЕ ДЕЙСТВИЕ
Начните с малого.

ИСТОЧНИКИ
https://example.com/book
"""


def test_catalog_has_at_least_100_books():
    assert len(BOOKS) >= 100


def test_catalog_has_six_sections():
    assert len(SECTIONS) == 6
    counts = section_counts()
    assert all(count >= 10 for count in counts.values())
    assert sum(counts.values()) == len(BOOKS)


def test_book_ids_are_unique():
    ids = [b.id for b in BOOKS]
    assert len(ids) == len(set(ids))


def test_book_titles_are_unique():
    titles = [b.title.lower() for b in BOOKS]
    assert len(titles) == len(set(titles))


def test_book_fields_are_complete():
    for item in BOOKS:
        assert item.id
        assert item.title
        assert item.author
        assert item.summary
        assert 1 <= len(item.summary.split("\n\n")) <= 3
        assert 3 <= len(item.key_ideas) <= 5
        assert all(idea for idea in item.key_ideas)
        assert item.action


def test_search_by_title_and_author():
    assert search("Капитал")
    assert search("Адам Смит")
    assert search("нет такой книги") == []


def test_search_filters_by_section():
    philosophy = search("", section="philosophy")
    assert philosophy
    assert all(b.section == "philosophy" for b in philosophy)


def test_book_lookup_by_id():
    first = BOOKS[0]
    assert book(first.id).title == first.title
    assert book("несуществующий-id") is None


def test_parse_content_splits_sections():
    summary, ideas, action, sources = parse_content(RESPONSE_TEXT)
    assert "Книга о том" in summary
    assert len(ideas) == 2
    assert ideas[0] == "Первая идея"
    assert action == "Начните с малого."
    assert sources == ["https://example.com/book"]


def test_parse_book_response_builds_insight():
    insight = parse_book_response(RESPONSE_TEXT, "Моя книга")
    assert insight.title == "Моя книга"
    assert insight.summary
    assert len(insight.key_ideas) == 2
    assert insight.action == "Начните с малого."


def test_parse_response_collects_annotation_sources():
    root = {
        "choices": [
            {
                "message": {
                    "content": "КРАТКИЙ ПЕРЕСКАЗ\nКратко.\n\nИСТОЧНИКИ\nhttps://example.com/ann",
                    "annotations": [{"type": "url_citation", "url": "https://example.com/book"}],
                }
            }
        ]
    }
    insight = parse_response(root, "Книга")
    assert "https://example.com/ann" in insight.sources
    assert "https://example.com/book" in insight.sources


def test_parse_response_with_empty_content_raises():
    root = {"choices": [{"message": {"content": "   "}}]}
    try:
        parse_response(root)
    except BookAIError:
        return
    raise AssertionError("Ожидалась ошибка BookAIError")


def test_parse_quote_content():
    insight = parse_quote_content("ЦИТАТА: Знание — сила\nАВТОР: Фрэнсис Бэкон")
    assert insight.summary == "Знание — сила"
    assert insight.author == "Фрэнсис Бэкон"


def test_parse_quote_response():
    root = {"choices": [{"message": {"content": "ЦИТАТА: Не сдавайся\nАВТОР: Кто-то"}}]}
    insight = parse_quote_response(root)
    assert insight.summary == "Не сдавайся"
    assert insight.author == "Кто-то"


def test_insight_cache_normalizes_title():
    cache = BookInsightCache()
    cache.insert(BookInsight(title="  Капитал ", summary="s"))
    assert cache.insight_for("капитал") is not None
    assert cache.insight_for("КАПИТАЛ") is not None


def test_insight_cache_replaces_same_title():
    cache = BookInsightCache()
    cache.insert(BookInsight(title="Капитал", summary="первый"))
    cache.insert(BookInsight(title="капитал", summary="второй"))
    assert len(cache.entries) == 1
    assert cache.insight_for("Капитал").summary == "второй"


def test_insight_cache_limit_is_50():
    cache = BookInsightCache()
    for index in range(60):
        cache.insert(BookInsight(title=f"Книга {index}", summary="s"))
    assert len(cache.entries) == 50
    assert cache.insight_for("Книга 59") is not None
    assert cache.insight_for("Книга 0") is None
