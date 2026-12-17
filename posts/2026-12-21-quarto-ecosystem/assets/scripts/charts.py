"""Draw the inline SVG charts of the Quarto ecosystem post."""

from html import escape

import ecosystem

WIDTH = 640
FONT = "font-family: inherit; font-size: 14px;"
INK = "var(--mc-ink)"
MUTED = "var(--mc-muted)"
LINE = "var(--mc-line)"
FILL = "var(--mc-gold)"


def num(value: float) -> str:
    """Format a coordinate with at most two decimals."""
    return f"{value:.2f}".rstrip("0").rstrip(".")


def open_svg(height: int, title: str, desc: str, uid: str) -> list[str]:
    """Start an accessible SVG with a title and a description."""
    return [
        (
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {height}"'
            f' role="img" aria-labelledby="{uid}-title {uid}-desc"'
            f' style="width: 100%; height: auto; {FONT}">'
        ),
        f'<title id="{uid}-title">{escape(title)}</title>',
        f'<desc id="{uid}-desc">{escape(desc)}</desc>',
    ]


def types_chart(types: dict[str, int]) -> str:
    """Draw one horizontal bar for each extension type, longest first.

    Args:
        types: Counts by type, as in `figures.json`.

    Returns:
        An inline `<svg>` with bars scaled from zero and a count at each bar end.
    """
    items = sorted(types.items(), key=lambda item: -item[1])
    left, right, top, row, bar = 130, 50, 8, 40, 24
    height = top * 2 + row * len(items)
    biggest = max(count for _, count in items)
    span = WIDTH - left - right
    desc = ", ".join(f"{name} {count}" for name, count in items)
    parts = open_svg(
        height,
        "Extensions by type",
        f"Horizontal bars of extension counts by type: {desc}.",
        "types",
    )
    for index, (name, count) in enumerate(items):
        y = top + index * row
        width = span * count / biggest
        mid = y + bar / 2 + 5
        parts.append(
            f'<text x="{left - 10}" y="{num(mid)}" text-anchor="end" fill="{INK}">'
            f"{escape(name)}</text>"
        )
        parts.append(
            f'<rect class="bar" x="{left}" y="{y}" width="{num(width)}"'
            f' height="{bar}" rx="3" fill="{FILL}"/>'
        )
        parts.append(
            f'<text x="{num(left + width + 8)}" y="{num(mid)}" fill="{INK}">'
            f"{count}</text>"
        )
    parts.append("</svg>")
    return "\n".join(parts)


def y_ticks(maximum: int) -> list[int]:
    """Return 0, round steps and the maximum, without crowding the maximum."""
    step = 100 if maximum >= 300 else 50 if maximum >= 100 else 10
    ticks = [0, *range(step, maximum, step)]
    return [t for t in ticks if maximum - t >= 0.08 * maximum] + [maximum]


def growth_chart(growth: list[ecosystem.Year]) -> str:
    """Draw the cumulative number of extensions for each year.

    Args:
        growth: Yearly figures from `ecosystem.growth`.

    Returns:
        An inline `<svg>` with a y axis from 0 to the last total, one point
        for each year and the total printed above each point.
    """
    left, right, top, bottom, height = 50, 30, 30, 36, 320
    maximum = max(year.total for year in growth)
    plot_h = height - top - bottom
    plot_w = WIDTH - left - right
    step = plot_w / max(len(growth) - 1, 1)

    def x(index: int) -> float:
        return left + index * step

    def y(value: int) -> float:
        return top + plot_h * (1 - value / maximum)

    desc = ", ".join(f"{year.year} {year.total}" for year in growth)
    parts = open_svg(
        height,
        "Cumulative extensions in the directory by year",
        f"Line chart of the cumulative number of extensions by creation year: {desc}.",
        "growth",
    )
    for tick in y_ticks(maximum):
        parts.append(
            f'<line x1="{left}" x2="{WIDTH - right}" y1="{num(y(tick))}"'
            f' y2="{num(y(tick))}" stroke="{LINE}"/>'
        )
        parts.append(
            f'<text class="tick" x="{left - 8}" y="{num(y(tick) + 5)}"'
            f' text-anchor="end" fill="{MUTED}">{tick}</text>'
        )
    points = " ".join(
        f"{num(x(i))},{num(y(year.total))}" for i, year in enumerate(growth)
    )
    parts.append(
        f'<polyline points="{points}" fill="none" stroke="{FILL}"'
        ' stroke-width="3" stroke-linejoin="round"/>'
    )
    for i, year in enumerate(growth):
        parts.append(
            f'<circle cx="{num(x(i))}" cy="{num(y(year.total))}" r="5" fill="{FILL}"/>'
        )
        parts.append(
            f'<text x="{num(x(i))}" y="{num(y(year.total) - 12)}"'
            f' text-anchor="middle" fill="{INK}">{year.total}</text>'
        )
        parts.append(
            f'<text x="{num(x(i))}" y="{height - 10}" text-anchor="middle"'
            f' fill="{MUTED}">{year.year}</text>'
        )
    parts.append("</svg>")
    return "\n".join(parts)
