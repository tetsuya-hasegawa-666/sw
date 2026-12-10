# uplus-encode.awk -- turns UTF-8 text into ASCII text, the U+ form. It holds functions only: read it with -f before
# the program that uses it. Run with LC_ALL=C (1 byte is 1 character).
#   uplus_encode(TEXT)   TEXT in the U+ form: each character outside ASCII as (U+XXXX), XXXX being its code point in 4
#                        to 6 capital hex digits, and each "(" that is followed by "U+" as (U+0028), so that
#                        uplus_decode of uplus-decode.awk gives back the same bytes; ASCII characters, tabs and a CR
#                        stay. When TEXT is not UTF-8, the result is empty and UPLUS_ERR is "not UTF-8"; else UPLUS_ERR
#                        is empty
# The test: ../test/uplus-encode.sh.

function uplus_bad() { UPLUS_ERR = "not UTF-8"; return "" }

function uplus_encode(s,    n, out, i, c, b, len, cp, low, k, nb) {
    UPLUS_ERR = ""
    if (!UPLUS_N) for (UPLUS_N = 1; UPLUS_N < 256; UPLUS_N++) UPLUS_ORD[sprintf("%c", UPLUS_N)] = UPLUS_N
    if (s !~ /[^\001-\177]/ && !index(s, "(U+")) return s
    n = length(s)
    out = ""
    for (i = 1; i <= n; i += len) {
        c = substr(s, i, 1); b = UPLUS_ORD[c]; len = 1
        if (b < 128) { out = out ((c == "(" && substr(s, i + 1, 2) == "U+") ? "(U+0028)" : c); continue }
        if (b >= 240 && b <= 244) { len = 4; cp = b - 240; low = 65536 }
        else if (b >= 224 && b <= 239) { len = 3; cp = b - 224; low = 2048 }
        else if (b >= 194 && b <= 223) { len = 2; cp = b - 192; low = 128 }
        else return uplus_bad()
        for (k = 1; k < len; k++) {
            nb = UPLUS_ORD[substr(s, i + k, 1)]
            if (nb < 128 || nb > 191) return uplus_bad()
            cp = cp * 64 + nb - 128
        }
        if (cp < low || cp > 1114111 || (cp >= 55296 && cp <= 57343)) return uplus_bad()
        out = out sprintf("(U+%04X)", cp)
    }
    return out
}
