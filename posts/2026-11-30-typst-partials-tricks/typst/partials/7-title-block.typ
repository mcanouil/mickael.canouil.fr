// 7. Title block: title, subtitle, category and date, then a hairline.
#let title-block(title: none, category: none, subtitle: none, date: none) = {
  text(font: font-heading, size: 2em, weight: "bold", title)
  if subtitle != none { v(0.4em); text(size: 1.15em, fill: muted, subtitle); v(0.2em) }
  let meta = (category, date).filter(item => item != none)
  if meta.len() > 0 { text(size: 0.85em, fill: muted, meta.join([ · ])) }
  v(0.8em)
  pdf.artifact(line(length: 100%, stroke: 0.5pt + muted.lighten(60%)))
  v(1em)
}
