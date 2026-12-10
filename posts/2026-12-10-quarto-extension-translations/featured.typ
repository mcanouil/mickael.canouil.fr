// Source for featured.png, the social card of the post.
// The English and French postcards of the demo, next to the title.
// Run `assets/render.sh` first, then from the post directory:
//   quarto typst compile featured.typ featured.png --ppi 300

#let ink = rgb("#111827")
#let paper = rgb("#fafafa")
#let muted = rgb("#4b5563")

#set page(width: 8in, height: 4.2in, margin: 0pt, fill: paper)
#set text(font: ("Source Sans 3", "Inter"), fill: ink)

#let card(lang, dx, dy, angle) = place(
  top + left,
  dx: dx,
  dy: dy,
  rotate(angle, origin: top + left, box(
    fill: white,
    stroke: 0.6pt + rgb("#d1d5db"),
    image("assets/output/postcard-" + lang + ".pdf", width: 2.9in, alt: ""),
  )),
)

#place(horizon + left, dx: 0.5in, block(width: 3.1in)[
  #text(font: ("Source Serif 4", "Charter"), size: 27pt, weight: "bold")[One Format, Several Languages]
  #v(1.5em)
  #text(size: 11pt, fill: muted)[Translations inside a Quarto extension, with `lang: fr`.]
])

#card("en", 4.3in, 0.4in, -4deg)
#card("fr", 4.75in, 1.8in, 3deg)
