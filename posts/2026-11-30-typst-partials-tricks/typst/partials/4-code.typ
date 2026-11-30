// 4. Code: 9.5 pt, no ligatures, no page break inside a block, light background.
#show raw: set text(size: 9.5pt, ligatures: false, features: ("calt": 0))
#show raw.where(block: true): set block(
  width: 100%, fill: tint, inset: 0.8em, radius: 4pt, breakable: false,
)
