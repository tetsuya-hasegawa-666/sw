#!/usr/bin/env bash
# entry-set.sh -- writes the keys of an entry of a flat text file of entries of base/, such as the definition or the
# file of the things outside sw: the command with which an item is added, changed and retired (def.v0.05 of the
# definition). It takes no entry out and gives no entry another name, so that every name of an entry stays; an item
# is retired by its state. The new text is made beside the file, judged by bin/check.sh as the file at its place,
# with the file as the file before (check.sh --candidate), and takes the place of the file only when it passes.
# Usage: entry-set.sh FILE ENTRY CHANGE...
#   KEY=VALUE    the key gets VALUE. For a key of kind list each KEY=VALUE gives 1 value, in their order, and they
#                take the place of the values that were there; KEY= alone gives the empty list
#   KEY+=VALUE   the list KEY gets 1 value more, after the values that are there
#   -KEY         the key is taken out
# An entry that is not there is added at the end. The comments and the other lines stay as they are; a key that is
# there keeps its place, and a key that is new comes at its place by the order of the keys in the form.
# Each value is 1 line without a tab.
# Output: nothing. A change that cannot be made gives the line "FAIL FILE: WHY", or the lines of bin/check.sh, on
# standard error, and FILE stays as it was.
# Exit status: 0 written / 1 not written: the change or its result breaks a rule / 2 wrong usage
# The test: ../test/entry-set.sh.
set -euo pipefail
. "${0%/*}/../lib/place.sh"
lib=$(place lib)
bin=$(place bin)
table=$(place forms)

usage() {
    echo "Usage: entry-set.sh FILE ENTRY CHANGE..." >&2
    echo "       CHANGE: KEY=VALUE | KEY+=VALUE | -KEY" >&2
    exit 2
}
[ $# -ge 3 ] || usage
file=$1
entry=$2
shift 2
fail() { echo "FAIL $file: $1" >&2; exit 1; }
nl=$'\n'
tab=$'\t'
case $file in -*) usage ;; esac
case $entry in '' | '#'* | *"$tab"* | *"$nl"*) usage ;; esac
changes=""
for c; do
    case $c in *"$tab"* | *"$nl"*) usage ;; esac
    case $c in
        -*) op=del key=${c#-} value="" ;;
        *=*)
            key=${c%%=*} value=${c#*=} op=set
            case $key in *+) op=add key=${key%+} ;; esac
            ;;
        *) usage ;;
    esac
    case $key in '' | *[!a-z0-9-]*) usage ;; esac
    changes+="$op$tab$key$tab$value$nl"
done
[ -f "$file" ] || fail "the file is not there"

tmp=$(mktemp -d)
new=$file.new
trap 'rm -rf "$tmp"; rm -f "$new"' EXIT

prog='
function stop(why) { print "FAIL " SHOWN ": " why > "/dev/stderr"; BAD = 1; exit 1 }

# The place of the key k in the order of the keys of the form.
function rank(k,    i) { for (i = 1; i <= FORM_NKEYS[F]; i++) if (FORM_KEY[F, i] == k) return i; return 0 }

BEGIN {
    FILE = ENVIRON["SET_FILE"]; SHOWN = ENVIRON["SET_SHOWN"]; E = ENVIRON["SET_ENTRY"]
    while ((getline line < FILE) > 0) L[++n] = line
    close(FILE)
    if (L[1] !~ /^# format: ./) stop("the first line does not give a format")
    F = substr(L[1], 11)
    if (!form_load(ENVIRON["SET_TABLE"], F)) stop(FORM_ERR)
    if (FORM_KIND[F] != "entries") stop("the file is not a file of entries")

    # The changes, by their keys in the order given: MODE set, add or del, and the values V.
    m = split(ENVIRON["SET_CHANGES"], c, "\n")
    for (i = 1; i < m; i++) {
        split(c[i], p, "\t")
        op = p[1]; k = p[2]; v = substr(c[i], length(op) + length(k) + 3)
        if (!rank(k) || FORM_OF[F, k] != "entry") stop("the form of " F " gives no key of an entry " k)
        if (op == "add" && !FORM_MANY[F, k]) stop("the key " k " is not a list")
        if (!(k in MODE)) { KEYS[++nk] = k; MODE[k] = op }
        else if (MODE[k] == "del" || op == "del") stop("the key " k " is given and taken out")
        NV[k]++
        V[k, NV[k]] = v
    }

    # The lines of the entry: from first to last.
    first = 0
    for (i = 1; i <= n; i++) {
        if (L[i] ~ /^#/) continue
        e = substr(L[i], 1, index(L[i], "\t") - 1)
        if (e != E) { if (first && !last) last = i - 1; continue }
        if (last) stop("the lines of " E " do not stand together")
        if (!first) first = i
    }
    if (first && !last) last = n
    for (i = first; first && i <= last; i++) {
        rest = substr(L[i], length(E) + 2)
        K[i] = substr(rest, 1, index(rest, "\t") - 1)
        HAS[K[i]] = 1
    }
    for (j = 1; j <= nk; j++) if (MODE[KEYS[j]] == "del" && !(KEYS[j] in HAS)) stop(E " has no key " KEYS[j])

    # The new lines of the entry: the lines of a key that is there, at their place; then each new key at its place.
    no = 0
    for (i = first; first && i <= last; i++) {
        k = K[i]
        if (!(k in MODE)) { O[++no] = L[i]; OK[no] = k; continue }
        if (MODE[k] == "del") continue
        if (MODE[k] == "add") { O[++no] = L[i]; OK[no] = k }
        if ((MODE[k] == "add" && (i == last || K[i + 1] != k)) || (MODE[k] == "set" && !(k in PUT))) {
            for (j = 1; j <= NV[k]; j++) { O[++no] = E "\t" k "\t" V[k, j]; OK[no] = k }
            PUT[k] = 1
        }
    }
    for (j = 1; j <= nk; j++) {
        k = KEYS[j]
        if (MODE[k] == "del" || (k in PUT)) continue
        at = no + 1
        for (i = 1; i <= no; i++) if (rank(OK[i]) > rank(k)) { at = i; break }
        for (i = no; i >= at; i--) { O[i + NV[k]] = O[i]; OK[i + NV[k]] = OK[i] }
        for (i = 1; i <= NV[k]; i++) { O[at + i - 1] = E "\t" k "\t" V[k, i]; OK[at + i - 1] = k }
        no += NV[k]
    }

    if (!first) { first = n + 1; last = n }
    for (i = 1; i < first; i++) print L[i]
    for (i = 1; i <= no; i++) print O[i]
    for (i = last + 1; i <= n; i++) print L[i]
}
'
SET_FILE=$file SET_SHOWN=$file SET_ENTRY=$entry SET_TABLE=$table SET_CHANGES=$changes \
    LC_ALL=C awk -v BINMODE=3 -f "$lib/tree.awk" -f "$lib/form.awk" --source "$prog" >"$tmp/new" || exit 1
"$bin/check.sh" --candidate "$tmp/new" "$file" >/dev/null || exit 1
cp -- "$tmp/new" "$new"
mv -f -- "$new" "$file"
