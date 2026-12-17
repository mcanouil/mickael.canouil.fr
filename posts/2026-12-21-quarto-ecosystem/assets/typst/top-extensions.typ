// The ten most starred active extensions, as a Keisen table. The preamble
// (_preamble.typ) imports Keisen and sets `fig`, with the palette and the ink.

#let names = json("/assets/data/creators-2026-12-17.json")
#let rows = fig.top_extensions.map(e => (
  extension: e.name,
  creator: names.at(lower(e.owner), default: e.owner)
    + if e.maintained_by_quarto_team { " (Quarto team)" } else { "" },
  stars: e.stargazerCount,
))
#assert.eq(rows.len(), 10)
#assert.eq(rows.first(), (extension: "quarto-webr", creator: "James J Balamuta", stars: 451))
#assert.eq(rows.map(r => r.stars), (451, 422, 293, 273, 272, 242, 209, 176, 173, 166))

#keisen.display-table(
  rows,
  keisen.columns-label(extension: "Extension", creator: "Creator", stars: "Stars"),
  keisen.format-nanoplot("stars", plot: keisen.nanoplot-value-bar(fill: blue), width: 10em),
)
