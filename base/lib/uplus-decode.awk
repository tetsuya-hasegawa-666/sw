# uplus-decode.awk -- turn ASCII text in the U+ form back into UTF-8 text. Run with LC_ALL=C (one byte is one character).
# Every (U+XXXX), XXXX being 4 to 6 hex digits (capital letters) of a code point up to 10FFFF, becomes that character.
# Everything else passes unchanged. decode of the output of uplus-encode.awk is the same bytes as the input of uplus-encode.awk.
#
# The cases (lib/uplus-decode-vrf.sh runs them; the form is in ../vrf/README.md, section 5):
# case: every (U+XXXX) becomes its character
#   stdin: a (U+6C7A) (U+0028)U+1) b
#   exit: 0
#   stdout: a \346\261\272 (U+1) b
# case: a CR LF line end stays CR LF
#   stdin: (U+6C7A)\r
#   exit: 0
#   stdout: \346\261\272\r
# case: 5 hex digits become a character of 4 bytes
#   stdin: (U+1F600) 4 bytes
#   exit: 0
#   stdout: \360\237\230\200 4 bytes
# case: UTF-8 text passes unchanged
#   stdin: a \346\261\272 b
#   exit: 0
#   stdout: a \346\261\272 b
# case: small letters, 3 digits, (U+0000) and a code point above 10FFFF pass unchanged
#   stdin: (U+6c7a) (U+123) (U+0000) (U+110000)
#   exit: 0
#   stdout: (U+6c7a) (U+123) (U+0000) (U+110000)

function hex(h,    i, v) {
    v = 0
    for (i = 1; i <= length(h); i++) v = v * 16 + index("0123456789ABCDEF", substr(h, i, 1)) - 1
    return v
}

function utf8(cp) {
    if (cp < 128) return sprintf("%c", cp)
    if (cp < 2048) return sprintf("%c%c", 192 + int(cp / 64), 128 + cp % 64)
    if (cp < 65536) return sprintf("%c%c%c", 224 + int(cp / 4096), 128 + int(cp / 64) % 64, 128 + cp % 64)
    return sprintf("%c%c%c%c", 240 + int(cp / 262144), 128 + int(cp / 4096) % 64, 128 + int(cp / 64) % 64, 128 + cp % 64)
}

{
    cr = sub(/\r$/, "")
    s = $0; out = ""
    while (match(s, /\(U\+[0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F]?[0-9A-F]?\)/)) {
        cp = hex(substr(s, RSTART + 3, RLENGTH - 4))
        if (cp > 1114111 || cp == 0) { out = out substr(s, 1, RSTART + 2); s = substr(s, RSTART + 3); continue }
        out = out substr(s, 1, RSTART - 1) utf8(cp)
        s = substr(s, RSTART + RLENGTH)
    }
    print out s (cr ? "\r" : "")
}
