"""Tests for the figures of the Quarto ecosystem post.

The expected values come from the 2026-12-17 snapshot.
To recompute one with `jq`, run it on `assets/data/extensions-2026-12-17.json`:

- Total: `jq length`.
- Types: `jq '[.[] | (.contributes // [] | if length == 0 then ["other"] else . end)[]]
  | group_by(.) | map({(.[0]): length}) | add'`.
- Active: `jq '[.[] | select(.pushedAt >= "2025-12-17")] | length'`.
- Growth: `jq '[.[] | .createdAt[0:4]] | group_by(.) | map({(.[0]): length}) | add'`.
- Top extension: `jq '[.[] | select(.pushedAt >= "2025-12-17")]
  | max_by(.stargazerCount) | .nameWithOwner, .stargazerCount'`.
"""

import json
from pathlib import Path

import pytest

import ecosystem

DATA = Path(__file__).resolve().parent.parent / "data"
EXTENSIONS = DATA / "extensions-2026-12-17.json"
CREATORS = DATA / "creators-2026-12-17.json"


@pytest.fixture(scope="module")
def exts() -> list[dict]:
    """Load the committed snapshot once for all tests."""
    return ecosystem.load(EXTENSIONS)


@pytest.fixture(scope="module")
def names() -> dict[str, str]:
    """Load the committed creator display names."""
    return json.loads(CREATORS.read_text(encoding="utf-8"))


def ext(owner: str = "a", pushed: str = "2026-01-01T00:00:00Z", **fields) -> dict:
    """Build a synthetic extension entry."""
    entry = {
        "owner": owner,
        "name": "x",
        "nameWithOwner": f"{owner}/x",
        "createdAt": "2026-01-01T00:00:00Z",
        "pushedAt": pushed,
        "stargazerCount": 0,
    }
    entry.update(fields)
    return entry


def test_total(exts):
    assert len(exts) == 413


def test_counts_by_type(exts):
    counts = ecosystem.counts_by_type(exts)
    assert counts["filter"] == 201
    assert counts["format"] == 135
    assert counts["shortcode"] == 72
    assert counts["revealjs-plugin"] == 55
    assert sum(counts.values()) == 483


def test_active(exts):
    assert ecosystem.active_count(exts) == 256


def test_top_creators(exts, names):
    creators = ecosystem.top_creators(exts, names)
    assert [tuple(c) for c in creators] == [
        ("mcanouil", "Mickaël Canouil", 43, 43),
        ("emilhvitfeldt", "Emil Hvitfeldt", 34, 37),
        ("coatless", "James J Balamuta", 20, 22),
    ]


def test_growth_totals(exts):
    years = ecosystem.growth(exts)
    assert [y.year for y in years] == [2022, 2023, 2024, 2025, 2026]
    assert [y.total for y in years] == [83, 165, 241, 294, 413]
    assert [y.total_creators for y in years] == [44, 79, 106, 126, 171]
    assert sum(y.new for y in years) == 413
    assert sum(y.new_creators for y in years) == 171


def test_top_extension_first(exts):
    top = ecosystem.top_extensions(exts)
    assert len(top) == 10
    assert top[0]["nameWithOwner"] == "coatless/quarto-webr"
    assert top[0]["stargazerCount"] == 451
    assert top[0]["maintained_by_quarto_team"] is False


def test_showcase_distinct_owners(exts):
    showcase = ecosystem.showcase(exts)
    assert list(showcase) == ["2022", "2023", "2024", "2025", "2026"]
    for entries in showcase.values():
        assert len(entries) == 3
        assert len({e["owner"].lower() for e in entries}) == 3
        assert all(ecosystem.is_active(e) for e in entries)


def test_owner_merge_applied(exts):
    assert not any(e["owner"].lower() == "coatless-quarto" for e in exts)


def test_empty_contributes_counts_as_other():
    exts = [
        ext(contributes=[]),
        ext(),
        ext(contributes=["filter", "shortcode"]),
    ]
    assert ecosystem.counts_by_type(exts) == {"other": 2, "filter": 1, "shortcode": 1}


def test_boundary_is_active():
    assert ecosystem.is_active(ext(pushed="2025-12-17T00:00:00Z"))
    assert not ecosystem.is_active(ext(pushed="2025-12-16T23:59:59Z"))


def test_quarto_team_flag():
    exts = [ext(owner="quarto-ext", stargazerCount=5), ext(owner="b")]
    top = ecosystem.top_extensions(exts)
    assert [e["maintained_by_quarto_team"] for e in top] == [True, False]


def test_write_figures(exts, names, tmp_path):
    out = tmp_path / "figures.json"
    ecosystem.write_figures(exts, names, out)
    figures = json.loads(out.read_text(encoding="utf-8"))
    assert set(figures) == {
        "reference_date",
        "total",
        "active",
        "types",
        "creators",
        "top_extensions",
        "growth",
        "showcase",
        "stars_total",
    }
    assert figures["reference_date"] == "2026-12-17"
    assert figures["total"] == 413
    assert figures["active"] == 256
    assert figures["creators"][0]["name"] == "Mickaël Canouil"
    assert figures["growth"][-1]["total_creators"] == 171
    assert figures["stars_total"] == sum(e["stargazerCount"] for e in exts)
