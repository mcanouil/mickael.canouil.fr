#import "@preview/gribouille:0.11.0": *
#import "@preview/keisen:0.3.0" as keisen

// Prepended before every {typst} block by typst-render.
// Keisen is imported as a module, because a star import clashes with
// Gribouille: theme-minimal, format-number and format-percent exist in both.
// Gribouille reads the light and dark colours from the typst-render inputs by
// itself; Keisen draws in the text colour, so the text takes the same ink.
#let ink = rgb(sys.inputs.at("typst-render-foreground", default: "#111827"))
#let paper = rgb(sys.inputs.at("typst-render-background", default: "#fafafa"))
#set text(fill: ink, size: 10pt)

// validate_palette.js (dataviz): #4a8fd0 and #d0860f pass every check on
// #fafafa (light) and #161616 (dark).
#let blue = rgb("#4a8fd0")
#let orange = rgb("#d0860f")

#let fig = json("/assets/data/figures.json")
