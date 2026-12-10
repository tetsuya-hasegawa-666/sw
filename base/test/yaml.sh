#!/usr/bin/env bash
# yaml.sh -- the test of ../lib/yaml.awk. Each case makes a value with tree.awk and prints the YAML text that
# yaml_write makes from it.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# yaml.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
lib=$(place lib)
n=0
bad=0
# The parts of the values: a text, a list, a map, and put, which gives the map or the list P back.
parts='function s(v) { return tree_new("s", v) }
function a() { return tree_new("a") }
function o() { return tree_new("o") }
function put(p, k, c) { tree_put(p, k, c); return p }'
# The YAML of the value made by the statements given, which leave it in v.
run() { LC_ALL=C awk -f "$lib/tree.awk" -f "$lib/yaml.awk" --source "$parts BEGIN { $1; printf \"%s\", yaml_write(v) }"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
# The output is the lines given.
is() { [ "$out" = "$(printf '%s\n' "$@")" ]; }

out=$(run 'v = put(o(), "format", s("x.v0.01")); l = tree_put(v, "files", a()); put(l, "", put(put(put(o(), "name", s("b.sh")), "capability", s("Does b: a test.")), "reads", put(put(a(), "", s("c.awk")), "", s("d.awk")))); put(l, "", put(put(o(), "name", s("c.awk")), "reads", a()))')
check "keys, a list of maps, a list of texts and an empty list" "$(is "format: x.v0.01" "files:" "- name: b.sh" "  capability: 'Does b: a test.'" "  reads:" "  - c.awk" "  - d.awk" "- name: c.awk" "  reads: []"; echo $?)"

out=$(run 'v = put(put(o(), "name", put(put(o(), "en", s("price")), "ja", s("x"))), "items", put(a(), "", put(put(o(), "name", put(o(), "en", s("p"))), "kind", s("q"))))')
check "a map under a key, and a map in a list" "$(is "name:" "  en: price" "  ja: x" "items:" "- name:" "    en: p" "  kind: q"; echo $?)"

out=$(run 'v = o(); n = split("20|yes|%Y%m%d|it'"'"'s|it'"'"'s: x||note # not a comment|(U+6C7A) plain|a:|.5|No", t, "|"); for (i = 1; i <= n; i++) put(v, "k" i, s(t[i]))')
check "a text that YAML would not read as text stands between ', with '' for a '" "$(is "k1: '20'" "k2: 'yes'" "k3: '%Y%m%d'" "k4: it's" "k5: 'it''s: x'" "k6: ''" "k7: 'note # not a comment'" "k8: (U+6C7A) plain" "k9: 'a:'" "k10: '.5'" "k11: 'No'"; echo $?)"

echo "# yaml.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]
