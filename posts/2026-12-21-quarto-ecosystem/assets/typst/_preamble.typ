#import "@preview/gribouille:0.11.0": *

// Prepended before every {typst} block by typst-render.
// Gribouille reads the light and dark colours from the typst-render inputs by
// itself; the text takes the same ink.
#let ink = rgb(sys.inputs.at("typst-render-foreground", default: "#111827"))
#let paper = rgb(sys.inputs.at("typst-render-background", default: "#fafafa"))
#set text(fill: ink, size: 10pt)

// validate_palette.js (dataviz): #4a8fd0 and #d0860f pass every check on
// #fafafa (light) and #161616 (dark).
#let blue = rgb("#4a8fd0")
#let orange = rgb("#d0860f")

#let fig = json("/assets/data/figures.json")
#let names = json("/assets/data/creators-2026-12-17.json")
#let creator(login) = link("https://github.com/" + login, names.at(lower(login), default: login))

// The prose of index.qmd prints these numbers as plain text.
#assert.eq((fig.total, fig.active, calc.round(100 * fig.active / fig.total)), (413, 256, 62))
#assert.eq((fig.types.filter, fig.types.format), (201, 135))
#assert.eq((fig.creators.first().login, fig.creators.first().total, fig.creators.first().active), ("mcanouil", 43, 43))
#let iconify-stars = json("/assets/data/extensions-2026-12-17.json").at("mcanouil/quarto-iconify").stargazerCount
#assert.eq((fig.top_extensions.len(), fig.top_extensions.last().stargazerCount - iconify-stars), (10, 3))
#assert(fig.top_extensions.all(e => e.owner != "mcanouil"))
