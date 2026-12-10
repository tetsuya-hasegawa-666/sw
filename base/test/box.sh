#!/usr/bin/env bash
# box.sh -- the test of ../lib/box.sh. Each case makes a box from base/ in a temporary folder; nothing of base/ is
# changed.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# box.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
. "$(place lib)/box.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
BOX_TOP=$tmp
n=0
bad=0
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}

box_new
check "box_new makes the box with the table of the places and the folders bin and lib, at their places" "$(cmp -s "$PLACES" "$(box_of "$PLACES")" && diff -rq "$(place bin)" "$(box_of "$(place bin)")" >/dev/null && diff -rq "$(place lib)" "$(box_of "$(place lib)")" >/dev/null; echo $?)"
check "the box is under BOX_TOP, and box_of gives the place of base/ in it" "$(case $BOX in "$BOX_TOP"/*) [ "$(box_of "$(place base)")" = "$BOX" ] && [ "$(box_of "$(place base)/a/b")" = "$BOX/a/b" ] ;; *) false ;; esac; echo $?)"
view=$(box_of "$(place view)")
check "a place outside base/ is outside the box of base/, and under BOX_TOP" "$(case $view in "$BOX"/*) false ;; "$BOX_TOP"/*) true ;; *) false ;; esac; echo $?)"
check "box_place gives the places of the table of the places of the box" "$([ "$(box_place lib)" = "$(box_of "$(place lib)")" ] && [ "$(box_place forms)" = "$(box_of "$(place forms)")" ]; echo $?)"
box_forms
table=$(place forms)
ok=0
cmp -s "$table" "$(box_of "$table")" || ok=1
while IFS=$'\t' read -r _ f; do cmp -s "${table%/*}/$f" "$(box_of "${table%/*}/$f")" || ok=1; done < <(grep -v '^#' "$table")
check "box_forms copies the table of the forms and each form that it gives" "$ok"
: >"$BOX/new.tsv"
box_new
check "box_new again makes a new box, without what the box before held" "$([ ! -e "$BOX/new.tsv" ] && [ ! -e "$(box_of "$table")" ]; echo $?)"

echo "# box.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]
