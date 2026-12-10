# uplus-decode.awk -- turns ASCII text in the U+ form back into UTF-8 text. Run with LC_ALL=C (1 byte is 1
# character). Each (U+XXXX), XXXX being 4 to 6 capital hex digits of a code point from 1 to 10FFFF, becomes that
# character; everything else passes unchanged, a CR LF line end too. The output of uplus-encode.awk becomes the same
# bytes as its input.
# The test: ../test/uplus-decode.sh.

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
