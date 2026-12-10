#!/usr/bin/env bash
# Render the English and French postcards from one source into output/.
# Needs Quarto 1.12.1 or later.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${here}"
mkdir -p output
quarto --version
quarto render _postcard.qmd --output postcard-en.pdf
quarto render _postcard.qmd --metadata lang:fr --output postcard-fr.pdf
for lang in en fr; do
	mv "postcard-${lang}.pdf" "output/postcard-${lang}.pdf"
	pdftoppm -png -r 150 -singlefile "output/postcard-${lang}.pdf" "postcard-${lang}"
done
rm -rf .quarto
