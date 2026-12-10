# uplus-encode.awk -- turns UTF-8 text into ASCII text, the U+ form. Run with LC_ALL=C (1 byte is 1 character).
# A character outside ASCII becomes (U+XXXX), XXXX being its code point in 4 to 6 capital hex digits; a "(" that is
# followed by "U+" becomes (U+0028), so that uplus-decode.awk gives back the same bytes. ASCII characters, tabs and
# line ends (LF, CR LF) pass unchanged, and the number of lines does not change.
# A line that is not UTF-8 stops the run: "uplus-encode: line N: not UTF-8" on standard error, exit status 1.
# The test: ../test/uplus-encode.sh.

function bad_line() {
    printf "uplus-encode: line %d: not UTF-8\n", NR > "/dev/stderr"
    bad = 1
    exit 1
}

BEGIN { for (i = 1; i < 256; i++) ord[sprintf("%c", i)] = i }

{
    cr = sub(/\r$/, "")
    if ($0 !~ /[^\001-\177]/ && !index($0, "(U+")) { print $0 (cr ? "\r" : ""); next }
    s = $0; n = length(s); out = ""
    for (i = 1; i <= n; i += len) {
        c = substr(s, i, 1); b = ord[c]; len = 1
        if (b < 128) { out = out ((c == "(" && substr(s, i + 1, 2) == "U+") ? "(U+0028)" : c); continue }
        if (b >= 240 && b <= 244) { len = 4; cp = b - 240; low = 65536 }
        else if (b >= 224 && b <= 239) { len = 3; cp = b - 224; low = 2048 }
        else if (b >= 194 && b <= 223) { len = 2; cp = b - 192; low = 128 }
        else bad_line()
        for (k = 1; k < len; k++) {
            nb = ord[substr(s, i + k, 1)]
            if (nb < 128 || nb > 191) bad_line()
            cp = cp * 64 + nb - 128
        }
        if (cp < low || cp > 1114111 || (cp >= 55296 && cp <= 57343)) bad_line()
        out = out sprintf("(U+%04X)", cp)
    }
    print out (cr ? "\r" : "")
}

END { if (bad) exit 1 }
