#!/usr/bin/env bash
# uplus-decode.sh -- the test of ../lib/uplus-decode.awk. Each case gives sample lines to uplus_decode.
# Output: "ok N - CASE" or "not ok N - CASE" for each case, then "# uplus-decode.sh, not ok: none" or the number.
# Exit status: 0 all ok / 1 a case is not ok
set -uo pipefail
. "${0%/*}/../lib/place.sh"
lib=$(place lib)
n=0
bad=0
# uplus_decode of each line of the bytes given (printf %b), and the exit status.
run() { printf '%b' "$1" | LC_ALL=C awk -v BINMODE=3 -f "$lib/uplus-decode.awk" --source '{ print uplus_decode($0) }'; echo "exit $?"; }
check() {
    n=$((n + 1))
    if [ "$2" = 0 ]; then echo "ok $n - $1"; else echo "not ok $n - $1"; bad=$((bad + 1)); fi
}
same() { [ "$(run "$1")" = "$(printf '%b' "$2")" ]; }

check "every (U+XXXX) becomes its character" "$(same 'a (U+6C7A) (U+0028)U+1) b\n' 'a \346\261\272 (U+1) b\nexit 0'; echo $?)"
check "a CR LF line end stays CR LF" "$(same '(U+6C7A)\r\n' '\346\261\272\r\nexit 0'; echo $?)"
check "5 hex digits become a character of 4 bytes" "$(same '(U+1F600) 4 bytes\n' '\360\237\230\200 4 bytes\nexit 0'; echo $?)"
check "UTF-8 text passes unchanged" "$(same 'a \346\261\272 b\n' 'a \346\261\272 b\nexit 0'; echo $?)"
check "small letters, 3 digits, (U+0000) and a code point above 10FFFF pass unchanged" "$(same '(U+6c7a) (U+123) (U+0000) (U+110000)\n' '(U+6c7a) (U+123) (U+0000) (U+110000)\nexit 0'; echo $?)"

echo "# uplus-decode.sh, not ok: ${bad/#0/none}"
[ "$bad" = 0 ]
