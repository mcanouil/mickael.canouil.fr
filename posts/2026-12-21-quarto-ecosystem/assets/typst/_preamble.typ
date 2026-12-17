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
