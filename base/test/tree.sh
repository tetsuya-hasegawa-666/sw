#!/usr/bin/env bash
# tree.sh -- the test of ../lib/tree.awk. Each case runs a program with tree.awk that makes values and prints them.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# tree.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
lib=$(place lib)
n=0
bad=0
# The value ID in 1 line: KIND:TEXT, a[...] for a list and o{KEY=...} for a map.
dump='function dump(id,    i, s) {
    if (TREE_T[id] == "a") { for (i = 1; i <= TREE_N[id]; i++) s = s (i > 1 ? "," : "") dump(TREE_C[id, i]); return "a[" s "]" }
    if (TREE_T[id] == "o") { for (i = 1; i <= TREE_N[id]; i++) s = s (i > 1 ? "," : "") TREE_K[id, i] "=" dump(TREE_C[id, i]); return "o{" s "}" }
    return TREE_T[id] ":" TREE_V[id]
}'
# The output of the statements given, run with tree.awk.
run() { LC_ALL=C awk -f "$lib/tree.awk" --source "$dump BEGIN { $1 }"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}

check "a map keeps the order of its keys, and a key that is set again keeps its place" "$([ "$(run 'm = tree_new("o"); tree_put(m, "a", tree_new("s", "x")); tree_put(m, "b", tree_new("s", "y")); tree_put(m, "a", tree_new("s", "z")); print dump(m)')" = "o{a=s:z,b=s:y}" ]; echo $?)"
check "a list keeps its values in the order they are added, and the key is not used" "$([ "$(run 'l = tree_new("a"); tree_put(l, "k", tree_new("s", "one")); tree_put(l, "", tree_new("s", "two")); print dump(l)')" = "a[s:one,s:two]" ]; echo $?)"
check "a list and a map hold lists and maps" "$([ "$(run 'm = tree_new("o"); l = tree_put(m, "items", tree_new("a")); e = tree_put(l, "", tree_new("o")); tree_put(e, "id", tree_new("s", "1")); tree_put(m, "none", tree_new("a")); print dump(m)')" = "o{items=a[o{id=s:1}],none=a[]}" ]; echo $?)"
check "tree_put gives the value that it puts, and the ids start from 1" "$([ "$(run 'm = tree_new("o"); c = tree_new("s", "x"); print m, c, tree_put(m, "a", c)')" = "1 2 2" ]; echo $?)"
check "tree_value gives the text of a text with its bytes as they are, and empty for a list and a map" "$([ "$(run 'print tree_value(tree_new("s", "abc \343\201\202")); print "[" tree_value(tree_new("a")) tree_value(tree_new("o")) "]"')" = "$(printf 'abc \343\201\202\n[]')" ]; echo $?)"
check "after tree_reset no value is left, and the ids start again from 1" "$([ "$(run 'm = tree_new("o"); tree_put(m, "k", tree_new("s", "x")); tree_reset(); print tree_new("s", "y"); print dump(1); print ((1, "k") in TREE_X), TREE_N[2] + 0')" = "$(printf '1\ns:y\n0 0')" ]; echo $?)"

echo "# tree.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]
