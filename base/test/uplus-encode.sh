#!/usr/bin/env bash
# uplus-encode.sh -- the test of ../lib/uplus-encode.awk. Each case gives sample lines to uplus_encode.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# uplus-encode.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
lib=$(place lib)
n=0
bad=0
# uplus_encode of each line of the bytes given (printf %b): the text, or "error UPLUS_ERR".
run() { printf '%b' "$1" | LC_ALL=C awk -v BINMODE=3 -f "$lib/uplus-encode.awk" --source '{ e = uplus_encode($0); print (UPLUS_ERR == "" ? e : "error " UPLUS_ERR) }'; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
same() { [ "$(run "$1")" = "$(printf '%b' "$2")" ]; }
utf8() { same "$1" 'error not UTF-8'; }

check "a character outside ASCII becomes (U+XXXX), and ( before U+ becomes (U+0028)" "$(same 'a \346\261\272 (U+1) b\nplain\n' 'a (U+6C7A) (U+0028)U+1) b\nplain'; echo $?)"
check "ASCII characters, tabs and other ( pass unchanged" "$(same 'a\tb (c) U+1\n' 'a\tb (c) U+1'; echo $?)"
check "a CR at the end stays" "$(same 'a \346\261\272\r\n' 'a (U+6C7A)\r'; echo $?)"
check "a character of 4 bytes is 5 hex digits" "$(same '\360\237\230\200 4 bytes\n' '(U+1F600) 4 bytes'; echo $?)"
check "a text that is not UTF-8 gives no text and UPLUS_ERR, which the next text clears" "$(same 'first\n\377\nlast\n' 'first\nerror not UTF-8\nlast'; echo $?)"
check "a byte that cannot start a character is not UTF-8: 80 to C1, and F5 to FF" "$(utf8 '\300\200\n' && utf8 '\200\n' && utf8 '\365\200\200\n' && utf8 '\370\200\200\200\n'; echo $?)"
check "a code point written with more bytes than it needs is not UTF-8" "$(utf8 '\340\200\200\n'; echo $?)"
check "a code point of a surrogate is not UTF-8" "$(utf8 '\355\240\200\n'; echo $?)"
check "a character that is cut off is not UTF-8" "$(utf8 'a \346\261\n'; echo $?)"

echo "# uplus-encode.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]
