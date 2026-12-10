#let ink = rgb("#3b2f2f")
#let red = rgb("#8c2f39")
#let grey = rgb("#8c7b6b")

#set page(
  width: 148mm,
  height: 105mm,
  margin: 8mm,
  numbering: none,
  fill: rgb("#f7f1e3"),
)
$if(lang)$
#set text(lang: "$lang$")
$endif$
#set text(font: "Source Serif 4", size: 10pt, fill: ink)

#let greeting = text(size: 17pt, style: "italic", fill: red)[
  #`$quarto.language.postcard-greeting$`.text.replace(
    "{place}",
    `$place$`.text,
  )
]

#let stamp = box(
  stroke: (paint: red, thickness: 1.2pt, dash: "densely-dotted"),
  inset: 5pt,
  width: 22mm,
  height: 26mm,
  fill: white,
  align(center + horizon, text(size: 7pt, style: "italic")[
    #`$quarto.language.postcard-stamp$`.text
  ]),
)

#let postmark = circle(radius: 9mm, stroke: 1pt + red)[
  #set align(center + horizon)
  #text(size: 6pt, fill: red, tracking: 1pt)[
    #upper(`$place$`.text)
  ]
]

#let address-line(body) = block(
  width: 100%,
  stroke: (bottom: 0.4pt + grey),
  inset: (bottom: 3pt),
  above: 7pt,
  body,
)

#show: doc => grid(
  columns: (1fr, 1fr),
  column-gutter: 7mm,
  text(font: "Dancing Script", size: 13pt)[
    #block(below: 8pt, greeting)
    #doc
  ],
  grid.cell(stroke: (left: 0.6pt + grey), inset: (left: 6mm))[
    #align(right, stamp)
    #place(top + right, dx: -16mm, dy: 18mm, postmark)
    #v(1fr)
    #text(size: 8pt, tracking: 1pt, fill: grey)[
      #upper(`$quarto.language.postcard-to$`.text)
    ]
$for(address)$
    #address-line[$address$]
$endfor$
    #v(1fr)
  ],
)
