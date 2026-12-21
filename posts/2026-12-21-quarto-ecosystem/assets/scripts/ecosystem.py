"""Compute the figures of the Quarto ecosystem post from the data snapshot."""

import json
from collections import Counter
from datetime import date
from pathlib import Path
from typing import NamedTuple

REFERENCE_DATE = date(2026, 12, 17)
ACTIVE_SINCE = "2025-12-17"
OWNER_MERGE = {"coatless-quarto": "coatless"}
QUARTO_TEAM = {"quarto-ext"}

SUMMARY_FIELDS = (
    "nameWithOwner",
    "owner",
    "name",
    "title",
    "description",
    "url",
    "openGraphImageUrl",
    "stargazerCount",
    "createdAt",
    "pushedAt",
    "contributes",
)


class Creator(NamedTuple):
    """An extension owner with their active and total extension counts."""

    login: str
    name: str
    active: int
    total: int


class Year(NamedTuple):
    """New and cumulative extensions and creators for one creation year."""

    year: int
    new: int
    total: int
    new_creators: int
    total_creators: int


def owner_key(ext: dict) -> str:
    """Return the lower-cased owner of an extension, with merged owners folded in."""
    owner = ext["owner"].lower()
    return OWNER_MERGE.get(owner, owner)


def load(path: Path) -> list[dict]:
    """Read the snapshot and return its extensions, with merged owners applied.

    Args:
        path: The extensions JSON file, an object keyed by `owner/name`.

    Returns:
        The extension entries, each with `owner` replaced by its merged owner.
    """
    data = json.loads(path.read_text(encoding="utf-8"))
    exts = []
    for entry in data.values():
        owner = entry["owner"]
        merged = OWNER_MERGE.get(owner.lower(), owner)
        exts.append({**entry, "owner": merged})
    return exts


def is_active(ext: dict) -> bool:
    """Tell whether the extension had a push on or after `ACTIVE_SINCE`."""
    return ext["pushedAt"][:10] >= ACTIVE_SINCE


def counts_by_type(exts: list[dict]) -> dict[str, int]:
    """Count extensions by contributed type, most frequent first.

    An extension with several types counts once for each type.
    An extension with a missing or empty `contributes` list counts as `"other"`.
    """
    counts = Counter()
    for ext in exts:
        counts.update(ext.get("contributes") or ["other"])
    return dict(counts.most_common())


def active_count(exts: list[dict]) -> int:
    """Count the active extensions."""
    return sum(is_active(ext) for ext in exts)


def top_creators(exts: list[dict], names: dict[str, str], n: int = 3) -> list[Creator]:
    """Rank creators by active extensions, then by total extensions.

    Args:
        exts: Extension entries from `load`.
        names: Display names keyed by lower-cased login.
        n: Number of creators to return.

    Returns:
        The top `n` creators; ties on both counts sort by login.
    """
    totals = Counter(owner_key(ext) for ext in exts)
    actives = Counter(owner_key(ext) for ext in exts if is_active(ext))
    ranked = sorted(totals, key=lambda login: (-actives[login], -totals[login], login))
    return [
        Creator(login, names.get(login, login), actives[login], totals[login])
        for login in ranked[:n]
    ]


def by_stars(exts: list[dict]) -> list[dict]:
    """Sort extensions by stars, most first, then by full name."""
    return sorted(exts, key=lambda ext: (-ext["stargazerCount"], ext["nameWithOwner"]))


def summary(ext: dict) -> dict:
    """Keep the fields that the post, the landscape and the clip show."""
    return {field: ext[field] for field in SUMMARY_FIELDS if field in ext}


def top_extensions(exts: list[dict], n: int = 10) -> list[dict]:
    """Return the `n` active extensions with the most stars.

    Each entry has `maintained_by_quarto_team` set to `True` for a `QUARTO_TEAM` owner.
    """
    active = [ext for ext in exts if is_active(ext)]
    return [
        {**summary(ext), "maintained_by_quarto_team": owner_key(ext) in QUARTO_TEAM}
        for ext in by_stars(active)[:n]
    ]


def growth(exts: list[dict]) -> list[Year]:
    """Count new and cumulative extensions and creators by `createdAt` year."""
    first_year: dict[str, int] = {}
    for ext in exts:
        year = int(ext["createdAt"][:4])
        login = owner_key(ext)
        first_year[login] = min(year, first_year.get(login, year))
    new_exts = Counter(int(ext["createdAt"][:4]) for ext in exts)
    new_creators = Counter(first_year.values())
    years = []
    total = total_creators = 0
    for year in sorted(new_exts):
        total += new_exts[year]
        total_creators += new_creators[year]
        years.append(
            Year(year, new_exts[year], total, new_creators[year], total_creators)
        )
    return years


def showcase(exts: list[dict], per_year: int = 3) -> dict[str, list[dict]]:
    """Pick the most starred active extensions of each creation year.

    Each year holds at most `per_year` extensions, from distinct owners.
    """
    picks: dict[str, list[dict]] = {}
    for ext in by_stars([ext for ext in exts if is_active(ext)]):
        year = picks.setdefault(ext["createdAt"][:4], [])
        if len(year) < per_year and owner_key(ext) not in {owner_key(e) for e in year}:
            year.append(summary(ext))
    return dict(sorted(picks.items()))


def write_figures(exts: list[dict], names: dict[str, str], out: Path) -> None:
    """Write every figure of the post to a JSON file.

    Args:
        exts: Extension entries from `load`.
        names: Display names keyed by lower-cased login.
        out: Path of the `figures.json` file to write.
    """
    figures = {
        "reference_date": REFERENCE_DATE.isoformat(),
        "total": len(exts),
        "active": active_count(exts),
        "types": counts_by_type(exts),
        "creators": [c._asdict() for c in top_creators(exts, names)],
        "top_extensions": top_extensions(exts),
        "growth": [y._asdict() for y in growth(exts)],
        "showcase": showcase(exts),
        "stars_total": sum(ext["stargazerCount"] for ext in exts),
    }
    out.write_text(
        json.dumps(figures, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
