# uplus-decode.awk -- turns ASCII text in the U+ form back into UTF-8 text. It holds functions only: read it with -f
# before the program that uses it. Run with LC_ALL=C (1 byte is 1 character).
#   uplus_decode(TEXT)   TEXT with each (U+XXXX), XXXX being 4 to 6 capital hex digits of a code point from 1 to
#                        10FFFF, as that character; everything else stays as it is, a CR too. The text that
#                        uplus_encode of uplus-encode.awk gives becomes the same bytes as the text before it
# The test: ../test/uplus-decode.sh.

function uplus_hex(h,    i, v) {
    v = 0
    for (i = 1; i <= length(h); i++) v = v * 16 + index("0123456789ABCDEF", substr(h, i, 1)) - 1
    return v
}

function uplus_utf8(cp) {
    if (cp < 128) return sprintf("%c", cp)
    if (cp < 2048) return sprintf("%c%c", 192 + int(cp / 64), 128 + cp % 64)
    if (cp < 65536) return sprintf("%c%c%c", 224 + int(cp / 4096), 128 + int(cp / 64) % 64, 128 + cp % 64)
    return sprintf("%c%c%c%c", 240 + int(cp / 262144), 128 + int(cp / 4096) % 64, 128 + int(cp / 64) % 64, 128 + cp % 64)
}

function uplus_decode(s,    out, cp) {
    out = ""
    while (match(s, /\(U\+[0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F]?[0-9A-F]?\)/)) {
        cp = uplus_hex(substr(s, RSTART + 3, RLENGTH - 4))
        if (cp > 1114111 || cp == 0) { out = out substr(s, 1, RSTART + 2); s = substr(s, RSTART + 3); continue }
        out = out substr(s, 1, RSTART - 1) uplus_utf8(cp)
        s = substr(s, RSTART + RLENGTH)
    }
    return out s
}
