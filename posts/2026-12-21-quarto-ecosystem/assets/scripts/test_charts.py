"""Tests for the inline SVG charts of the Quarto ecosystem post."""

import re

import charts
import ecosystem

TYPES = {"filter": 201, "format": 135, "shortcode": 72, "revealjs-plugin": 55}
GROWTH = [
    ecosystem.Year(2022, 100, 100, 40, 40),
    ecosystem.Year(2023, 120, 220, 30, 70),
    ecosystem.Year(2024, 193, 413, 50, 120),
]


def test_growth_one_point_per_year() -> None:
    """Draw one point for each year."""
    svg = charts.growth_chart(GROWTH)
    assert svg.count("<circle") == len(GROWTH)


def test_growth_axis_from_zero_to_maximum() -> None:
    """Label the ticks 0 and the final total, and name the chart."""
    svg = charts.growth_chart(GROWTH)
    labels = re.findall(r'class="tick"[^>]*>([^<]*)<', svg)
    assert "0" in labels
    assert "413" in labels
    assert re.search(r"<title[^>]*>[^<]*extensions[^<]*</title>", svg)
    assert 'role="img"' in svg
    assert "aria-labelledby" in svg


def test_types_one_bar_per_type_descending_with_counts() -> None:
    """Draw one bar per type, in descending order, each with its count."""
    svg = charts.types_chart(TYPES)
    assert svg.count('class="bar"') == len(TYPES)
    positions = [svg.index(f">{name}<") for name in TYPES]
    assert positions == sorted(positions)
    for count in TYPES.values():
        assert f">{count}<" in svg
    assert 'role="img"' in svg
    assert "aria-labelledby" in svg


def test_types_bar_lengths_follow_counts() -> None:
    """Scale bars from zero so lengths keep the ratio of the counts."""
    svg = charts.types_chart({"a": 100, "b": 50})
    widths = [float(w) for w in re.findall(r'class="bar"[^>]*width="([\d.]+)"', svg)]
    assert widths[0] == 2 * widths[1]


def test_text_is_escaped() -> None:
    """Escape type names that carry markup."""
    svg = charts.types_chart({"<b>": 1})
    assert "<b>" not in svg
    assert "&lt;b&gt;" in svg


def test_growth_points_clear_of_y_tick_labels() -> None:
    """Keep the first point and its label away from the y tick labels."""
    svg = charts.growth_chart(GROWTH)
    tick_x = max(float(x) for x in re.findall(r'class="tick" x="([\d.]+)"', svg))
    first_x = float(re.search(r'<circle cx="([\d.]+)"', svg).group(1))
    assert first_x > tick_x + 20
    last_x = float(re.findall(r'<circle cx="([\d.]+)"', svg)[-1])
    assert last_x < charts.WIDTH - 20
