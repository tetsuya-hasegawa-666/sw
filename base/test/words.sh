#!/usr/bin/env bash
# words.sh -- the test of ../bin/words.sh. Each case runs the command in a box (lib/box.sh) with a sample table of
# the words, and with HOME a temporary folder, so that nothing of base/ and of the settings of bash is changed. The
# block is tried in a bash -i of that HOME, which reads its ~/.bashrc, by calling the function of the Tab.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# words.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
. "$(place lib)/box.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
BOX_TOP=$tmp
n=0
bad=0
t=$'\t'
h=$tmp/home
rc=$h/.bashrc
begin='# >>> sw words >>>'
end='# <<< sw words <<<'

# A box with the table of the words of the rows given as arguments, and a HOME with the lines of ~/.bashrc of the
# file $tmp/before, when it is there.
fresh() {
    box_new
    table=$(box_place words)
    command=$(box_place bin)/words.sh
    mkdir -p "${table%/*}"
    printf '%s\n' "# format: words.v0.01" "# columns: word, command" "$@" >"$table"
    rm -rf "$h"
    mkdir -p "$h"
    if [ -e "$tmp/before" ]; then cp "$tmp/before" "$rc"; fi
}
cmd() { HOME=$h "$command" "$@" >"$tmp/out" 2>"$tmp/err"; echo $? >"$tmp/exit"; }
# The output of the commands in an interactive bash of the HOME, after it reads ~/.bashrc. The commands write it to
# a file of the test, so that the lines that a file of the settings of the PC prints at the start of an interactive
# bash, as /etc/bash.bashrc of Ubuntu does, are not taken as their output.
probe() {
    rm -f "$tmp/probe"
    HOME=$h bash --rcfile "$rc" -i -c "{ $1; } >\"$tmp/probe\"" >/dev/null 2>&1
    cat "$tmp/probe" 2>/dev/null
}
# The Tab of the first word: the values that the function gives for the word, as the place COMP_CWORD of the line.
tab() { probe "COMP_CWORD=$2; _sw_words_complete $1 $1 ''; printf '%s\n' \"\${COMPREPLY[@]}\""; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
code() { [ "$(cat "$tmp/exit")" = "$1" ]; }
rows=("swa${t}../bin/view.sh" "swb${t}../bin/check.sh")

printf '%s\n' "# a line before" "x=1" >"$tmp/before"
fresh "${rows[@]}"
cmd
check "the block is written at the end of ~/.bashrc, and the lines before stay" "$(code 0 && [ "$(head -n 2 "$rc")" = "$(cat "$tmp/before")" ] && [ "$(sed -n 3p "$rc")" = "$begin" ] && [ "$(tail -n 1 "$rc")" = "$end" ]; echo $?)"
check "each word is named with the full path of its command" "$([ "$(cat "$tmp/out")" = "$(printf '%s\n' "PASS ~/.bashrc: swa becomes $BOX/bin/view.sh" "PASS ~/.bashrc: swb becomes $BOX/bin/check.sh")" ]; echo $?)"
cp "$rc" "$tmp/first"
cmd
check "run again, the block is written in place of the block before: 1 block, the same lines" "$(code 0 && cmp -s "$tmp/first" "$rc" && [ "$(grep -cxF "$begin" "$rc")" = 1 ]; echo $?)"
check "a word, first on the line, gives the full path of its command" "$([ "$(tab swa 0)" = "$BOX/bin/view.sh" ] && [ "$(tab swb 0)" = "$BOX/bin/check.sh" ]; echo $?)"
check "a word that is not first, and another first word, give nothing" "$([ -z "$(tab swa 1)" ] && [ -z "$(tab other 0)" ]; echo $?)"
check "without complete -I before, the Tab of the first word is the function, with -o bashdefault" "$([ "$(probe 'complete -p -I')" = "complete -o bashdefault -F _sw_words_complete -I" ]; echo $?)"
check "a bash that is not interactive reads the block and sets nothing" "$([ "$(HOME=$h bash -c '. ~/.bashrc; complete -p -I 2>/dev/null; declare -p _SW_WORDS 2>/dev/null; echo end')" = end ]; echo $?)"
cmd --remove
check "--remove takes the block out: ~/.bashrc is as before the first write" "$(code 0 && [ "$(cat "$tmp/out")" = "PASS ~/.bashrc: the block is taken out" ] && cmp -s "$tmp/before" "$rc"; echo $?)"
cmd --remove
check "--remove without a block changes nothing" "$(code 0 && [ "$(cat "$tmp/out")" = "PASS ~/.bashrc: no block" ] && cmp -s "$tmp/before" "$rc"; echo $?)"

printf '%s\n' "_t_before() { COMPREPLY=(\"before:\$2\"); }" '[[ -n ${_t_done-} ]] || { _t_done=1; complete -o default -F _t_before -I; }' >"$tmp/before"
fresh "${rows[@]}"
cmd
check "the Tab of complete -I before is kept: its options stay, and other lines get its values" "$(code 0 && [ "$(probe 'complete -p -I')" = "complete -o default -F _sw_words_complete -I" ] && [ "$(tab other 0)" = "before:other" ] && [ "$(tab swa 0)" = "$BOX/bin/view.sh" ]; echo $?)"
check "~/.bashrc read again keeps the Tab before, and the function does not call itself" "$([ "$(probe '. ~/.bashrc; COMP_CWORD=0; _sw_words_complete other other ""; printf "%s\n" "${COMPREPLY[@]}"')" = "before:other" ]; echo $?)"

rm -f "$tmp/before"
fresh "swc${t}../bin/a b.sh"
printf '#!/bin/sh\n' >"$BOX/bin/a b.sh"
chmod +x "$BOX/bin/a b.sh"
cmd
check "without ~/.bashrc, it is made with the block only" "$(code 0 && [ "$(head -n 1 "$rc")" = "$begin" ]; echo $?)"
check "a place with a space is given quoted, as a word of bash" "$([ "$(tab swc 0)" = "$(printf %q "$BOX/bin/a b.sh")" ]; echo $?)"

printf 'x=1' >"$tmp/before"
fresh "${rows[@]}"
cmd
check "a last line without a line end gets one, before the block" "$(code 0 && [ "$(head -n 1 "$rc")" = "x=1" ] && [ "$(sed -n 2p "$rc")" = "$begin" ]; echo $?)"

for e in "$begin" "$end"; do
    printf '%s\n' "x=1" "$e" >"$tmp/before"
    fresh "${rows[@]}"
    cmd
    r1=$(code 1 && grep -qxF "FAIL ~/.bashrc: a line of the block has no pair: $begin, $end" "$tmp/err" && cmp -s "$tmp/before" "$rc"; echo $?)
    cmd --remove
    check "a line ${e:2:3} of the block without its pair is named, and ~/.bashrc is not changed, nor by --remove" "$([ "$r1" = 0 ] && code 1 && cmp -s "$tmp/before" "$rc"; echo $?)"
done

printf '%s\n' "x=1" >"$tmp/before"
fresh "${rows[0]}" "swd${t}../bin/none.sh"
cmd
check "a command that is not there is named, and ~/.bashrc is not changed" "$(code 1 && [ "$(cat "$tmp/err")" = "FAIL words.tsv: the command of the word swd is not a file that runs: ../bin/none.sh" ] && cmp -s "$tmp/before" "$rc"; echo $?)"
fresh "swe${t}../bin/plain.sh"
printf 'x\n' >"$BOX/bin/plain.sh"
chmod -x "$BOX/bin/plain.sh"
cmd
check "a file that does not run is named, and ~/.bashrc is not changed" "$(code 1 && grep -qxF "FAIL words.tsv: the command of the word swe is not a file that runs: ../bin/plain.sh" "$tmp/err" && cmp -s "$tmp/before" "$rc"; echo $?)"
fresh
cmd
check "a table without a word is named, and ~/.bashrc is not changed" "$(code 1 && grep -qxF "FAIL words.tsv: the table has no word" "$tmp/err" && cmp -s "$tmp/before" "$rc"; echo $?)"

fresh "${rows[@]}"
cmd --other
check "an option that is not known is wrong usage" "$(code 2 && [ "$(cat "$tmp/err")" = "Usage: words.sh [--remove]" ] && cmp -s "$tmp/before" "$rc"; echo $?)"
cmd --remove x
check "--remove with more is wrong usage" "$(code 2; echo $?)"

echo "# words.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]
