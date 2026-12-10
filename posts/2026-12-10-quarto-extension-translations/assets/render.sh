#!/usr/bin/env bash
# Render the English and French postcards from one source.
# The PDFs go to output/ and the PNG previews stay next to this script.
# Needs Quarto 1.12.1 or later.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${here}"
mkdir -p output
quarto --version
for lang in en fr; do
	quarto render _postcard.qmd \
		--metadata "lang:${lang}" \
		--metadata keep-typ:true \
		--output "postcard-${lang}.pdf"
	# `--output` takes a file name, not a path, so move the PDF afterwards.
	mv "postcard-${lang}.pdf" "output/postcard-${lang}.pdf"
	# `keep-typ` names the Typst file after the source, not after `--output`.
	quarto typst compile _postcard.typ "postcard-${lang}.png" --ppi 150
	rm _postcard.typ
done
rm -rf .quarto
