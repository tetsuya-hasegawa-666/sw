#!/usr/bin/env bash
# words.sh -- writes the words of base/ to the settings of bash. In an interactive bash, each word of the table of the
# words (the place words of the table of the places, lib/place.sh), typed first on the line and then Tab, becomes the
# full path of its command, which Enter runs. The command writes 1 block, from the line "# >>> sw words >>>" to the
# line "# <<< sw words <<<", at the end of ~/.bashrc, in place of the block before. The Tab of the first word that a
# line before the block gives with complete -I, such as that of another block, is kept: the block calls it for each
# other line, with the options that it had. A new bash, or ". ~/.bashrc", reads the block. On another PC, run this
# command in the sw of that PC: the block gives the places of that PC.
# Outside sw: bash 5.0 or later, which has complete -I, the Tab of the first word of the line; ~/.bashrc, the file that
# bash reads at the start of each interactive shell (it is given by bash, so it is no place of the table of the
# places). Without bash 5.0, the block does nothing. The block is not needed when the commands are run by their places.
# A word comes before the block of another command that sets complete -I after it: run this command after that one.
# Usage: words.sh            writes the block
#        words.sh --remove   takes the block out
# Output: "PASS ~/.bashrc: WORD becomes COMMAND" for each word, "PASS ~/.bashrc: the block is taken out", or "PASS
# ~/.bashrc: no block". A change that cannot be made gives "FAIL WHERE: WHY" on standard error, and ~/.bashrc stays
# as it was.
# Exit status: 0 done / 1 not done: a command is not there, the table has no word, or a line of the block has no pair
# / 2 wrong usage
# The test: ../test/words.sh.
set -euo pipefail
. "${0%/*}/../lib/place.sh"
table=$(place words)
rc=$HOME/.bashrc
shown='~/.bashrc'
begin='# >>> sw words >>>'
end='# <<< sw words <<<'

usage() {
    echo "Usage: words.sh [--remove]" >&2
    exit 2
}
fail() { echo "FAIL $1: $2" >&2; exit 1; }
remove=0
case $# in
    0) ;;
    1) [ "$1" = --remove ] || usage; remove=1 ;;
    *) usage ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# The lines of ~/.bashrc without the block, each with a line end, the last line too.
: >"$tmp/rest"
had=0
if [ -e "$rc" ]; then
    LC_ALL=C awk -v b="$begin" -v e="$end" '
        $0 == b { if (inb) bad = 1; inb = 1; had = 1; next }
        $0 == e { if (!inb) bad = 1; inb = 0; next }
        !inb { print }
        END { if (bad || inb) exit 1; exit had ? 3 : 0 }' "$rc" >"$tmp/rest" || {
        r=$?
        [ "$r" = 3 ] || fail "$shown" "a line of the block has no pair: $begin, $end"
        had=1
    }
fi
if [ "$remove" = 1 ]; then
    if [ "$had" = 0 ]; then echo "PASS $shown: no block"; exit 0; fi
    cat "$tmp/rest" >"$rc"
    echo "PASS $shown: the block is taken out"
    exit 0
fi

words=()
commands=()
while IFS=$'\t' read -r word p; do
    case $word in '#'* | '') continue ;; esac
    command=$(realpath -ms -- "${table%/*}/$p")
    [ -f "$command" ] && [ -x "$command" ] || fail "${table##*/}" "the command of the word $word is not a file that runs: $p"
    words+=("$word")
    commands+=("$command")
done <"$table"
[ "${#words[@]}" -gt 0 ] || fail "${table##*/}" "the table has no word"

self=$(realpath -- "$0")
{
    cat "$tmp/rest"
    echo "$begin"
    echo "# The words of sw: each word, typed first on the line, then Tab, becomes the full path of its command."
    echo "# The table: $table"
    echo "# $self wrote this block: run it again after a change of the table, or with --remove to take the block out."
    echo 'if [[ $- == *i* ]] && (( BASH_VERSINFO[0] >= 5 )); then'
    printf '  declare -gA _SW_WORDS=('
    for i in "${!words[@]}"; do printf ' [%q]=%q' "${words[$i]}" "$(printf %q "${commands[$i]}")"; done
    echo ' )'
    cat <<'BLOCK'
  _sw_words_spec=$(complete -p -I 2>/dev/null || true)
  if [[ $_sw_words_spec != *' -F _sw_words_complete '* ]]; then
    _SW_WORDS_BEFORE=
    if [[ $_sw_words_spec =~ \ -F\ ([^ ]+)\  ]]; then
      _SW_WORDS_BEFORE=${BASH_REMATCH[1]}
      eval "${_sw_words_spec/ -F "$_SW_WORDS_BEFORE" / -F _sw_words_complete }"
    elif [[ -n $_sw_words_spec ]]; then
      eval "${_sw_words_spec% -I} -F _sw_words_complete -I"
    else
      complete -o bashdefault -F _sw_words_complete -I
    fi
  fi
  unset _sw_words_spec
  _sw_words_complete() {
    if (( COMP_CWORD == 0 )) && [[ -n ${2-} && -n ${_SW_WORDS[$2]+set} ]]; then
      COMPREPLY=("${_SW_WORDS[$2]}")
      return 0
    fi
    if [[ -n $_SW_WORDS_BEFORE ]]; then "$_SW_WORDS_BEFORE" "$@"; fi
  }
fi
BLOCK
    echo "$end"
} >"$tmp/new"
cat "$tmp/new" >"$rc"
for i in "${!words[@]}"; do echo "PASS $shown: ${words[$i]} becomes ${commands[$i]}"; done
