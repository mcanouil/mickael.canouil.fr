$1-tokens.typ()$

$2-header-footer.typ()$

$3-headings.typ()$

#show: doc => article(
  title: [$title$],
  lang: "$if(lang)$$lang$$else$en$endif$",
$if(region)$  region: "$region$",
$endif$  sectionnumbering: $if(section-numbering)$"$section-numbering$"$else$none$endif$,
  doc,
)
