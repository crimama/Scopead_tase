#!/bin/sh
# Build main_ko.pdf and supplementary_ko.pdf with LuaLaTeX in a private temporary directory, then replace both PDFs.
# The two documents reference each other (xr), so they are compiled alternately in one build directory.
set -eu
root=$(pwd)
out=$(mktemp -d "${TMPDIR:-/tmp}/latex-tase-ko.XXXXXX")
latex=${LUALATEX:-lualatex}
bib=${BIBTEX:-bibtex}
flags=${LATEX_FLAGS:--interaction=nonstopmode -halt-on-error -file-line-error}
TEXINPUTS="$out:$root:${TEXINPUTS:-}"
export TEXINPUTS

run_latex() {
    if ! $latex $flags -output-directory="$out" "$1.tex" >"$out/$1.pass.out" 2>&1; then
        cp "$out/$1.log" "$1.log" 2>/dev/null || true
        tail -n 30 "$out/$1.pass.out"
        echo "LaTeX failed: see $root/$1.log (build directory kept at $out)" >&2
        exit 1
    fi
}
run_bibtex() {
    if ! (cd "$out" && BIBINPUTS="$root:" BSTINPUTS="$root:" $bib "$1") >"$out/$1.bibtex.out" 2>&1; then
        cat "$out/$1.bibtex.out"
        echo "BibTeX failed for $1 (build directory kept at $out)" >&2
        exit 1
    fi
}

run_latex main_ko
run_latex supplementary_ko
run_bibtex main_ko
run_bibtex supplementary_ko
for pass in 1 2 3; do
    run_latex main_ko
    run_latex supplementary_ko
done
for name in main_ko supplementary_ko; do
    cp "$out/$name.log" "$name.log"
    cp "$out/$name.pdf" ".$name.pdf.tmp"
    mv ".$name.pdf.tmp" "$name.pdf"
done
rm -rf "$out"
echo "Wrote main_ko.pdf and supplementary_ko.pdf"

