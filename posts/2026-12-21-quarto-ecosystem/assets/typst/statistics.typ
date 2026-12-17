// The statistics figure of the post. The preamble (_preamble.typ) imports
// Gribouille and sets `fig`, the figures that ecosystem.py writes, with the
// palette and the ink. Every printed number has an assert, so the figure
// fails to build if the snapshot changes.

#let growth = fig.growth
#let last = growth.last()
#assert.eq(fig.total, 413)
#assert.eq(fig.active, 256)
#assert.eq(last.total_creators, 171)
#assert.eq(last.new, 119)
#assert.eq(calc.max(..growth.map(g => g.new)), last.new, message: "2026 is no longer the record year")
#assert.eq(growth.map(g => g.year), (2022, 2023, 2024, 2025, 2026))
#assert.eq(growth.map(g => g.total), (83, 165, 241, 294, 413))
#assert.eq(growth.map(g => g.total_creators), (44, 79, 106, 126, 171))

#let look = theme-minimal(
  plot-title: element-text(size: 11.5pt, weight: "bold"),
  plot-subtitle: element-text(size: 9pt),
  axis-text: element-text(size: 9pt),
  panel-grid-minor-x: element-blank(),
)

#let long = (
  growth.map(g => (year: g.year, n: g.total, what: "Extensions"))
    + growth.map(g => (year: g.year, n: g.total_creators, what: "Creators"))
)
#let ends = (
  (year: 2026, n: last.total, what: "Extensions", label: [*#last.total* extensions]),
  (year: 2026, n: last.total_creators, what: "Creators", label: [*#last.total_creators* creators]),
)
#let what = scale-manual(values: (blue, orange), limits: ("Extensions", "Creators"))

#let growth-panel = defer(plot,
  data: long,
  mapping: aes(x: "year", y: "n", colour: "what", fill: "what"),
  layers: (
    geom-line(linewidth: 1.5pt),
    geom-point(size: 2.5pt, stroke: 1pt, colour: paper),
    geom-text(
      data: ends,
      mapping: aes(x: "year", y: "n", label: "label"),
      inherit-aes: false,
      anchor: "west",
      nudge-x: 0.12,
      size: 10pt,
      colour: ink,
    ),
    annotate(
      "text",
      x: 2026.12,
      y: 292,
      label: [+#last.new new in 2026, \ a record year],
      size: 9pt,
      anchor: "west",
      colour: ink.transparentize(30%),
    ),
  ),
  scales: scales(
    x: scale-continuous(breaks: growth.map(g => g.year), limits: (2022, 2027.5)),
    y: scale-continuous(limits: (0, last.total), breaks: (0, 100, 200, 300, 400)),
    colour: what,
    fill: what,
  ),
  guides: guides(default: none),
  labels: labels(title: "Growth by repository creation year", x: none, y: none),
  theme: look,
)

#let types = fig.types.pairs().map(((k, v)) => (type: k, n: v))
#let other = types.slice(4)
#let type-rows = (
  types.slice(0, 4) + ((type: str(other.len()) + " other types", n: other.map(t => t.n).sum()),)
)
#let type-sum = types.map(t => t.n).sum()
#assert.eq(type-rows.map(t => t.n), (201, 135, 72, 55, 20))
#assert.eq(type-sum, 483)

#let types-panel = defer(plot,
  data: type-rows,
  mapping: aes(x: "type", y: "n"),
  layers: (
    geom-col(fill: blue, width: 0.7),
    geom-text(mapping: aes(label: "n"), anchor: "west", nudge-y: 5, size: 9pt),
  ),
  scales: scales(
    x: scale-discrete(limits: type-rows.map(t => t.type)),
    y: scale-continuous(limits: (0, 240), breaks: ()),
  ),
  coord: coord-flip(),
  labels: labels(title: "What they contribute", x: none, y: none),
  theme: look + theme(panel-grid-major-x: element-blank()),
)

#let creators = fig.creators.map(c => (..c, label: [#c.active of #c.total]))
#assert.eq(
  creators.map(c => (c.name, c.active, c.total)),
  (("Mickaël Canouil", 43, 43), ("Emil Hvitfeldt", 34, 37), ("James J Balamuta", 20, 22)),
)
#let creators-panel = defer(plot,
  data: creators,
  mapping: aes(x: "name", y: "total"),
  layers: (
    geom-col(fill: blue.transparentize(70%), width: 0.6),
    geom-col(mapping: aes(y: "active"), fill: blue, width: 0.6),
    geom-text(mapping: aes(label: "label"), anchor: "west", nudge-y: 1.5, size: 9pt),
  ),
  scales: scales(
    x: scale-discrete(limits: creators.map(c => c.name)),
    y: scale-continuous(limits: (0, 60), breaks: ()),
  ),
  coord: coord-flip(),
  labels: labels(title: "Top active creators", subtitle: "Active extensions, of all their extensions", x: none, y: none),
  theme: look + theme(panel-grid-major-x: element-blank()),
)

#compose(
  growth-panel,
  defer(compose, types-panel, creators-panel, columns: 1, heights: (1, 1), theme: look),
  columns: 2,
  widths: (3, 2),
  height: 10cm,
  labels: labels(
    title: "Quarto Extensions Keep Growing",
    subtitle: [#fig.total extensions from #last.total_creators creators in the Quarto Extensions directory, #fig.active of them active.],
    caption: [An extension with several types counts once per type, so the types add up to #type-sum. Source: Quarto Extensions directory, snapshot of 17 December 2026.],
  ),
  theme: look + theme(
    plot-title: element-text(size: 17pt, weight: "bold"),
    plot-subtitle: element-text(size: 10pt),
  ),
)
