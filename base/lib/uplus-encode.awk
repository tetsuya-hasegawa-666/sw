# uplus-encode.awk -- turn UTF-8 text into ASCII text (the U+ form). Run with LC_ALL=C (one byte is one character).
# Rule: a character outside ASCII becomes (U+XXXX), XXXX being its code point in 4 to 6 hex digits.
#       A "(" that is followed by "U+" becomes (U+0028), so that uplus-decode.awk gives back the same bytes.
# With -v JS=1, the form of JavaScript: a character outside ASCII becomes \uXXXX in 4 capital hex digits, and a
#       character above U+FFFF the 2 of its surrogate pair, \uD83D\uDE00 for U+1F600. A control character but the
#       tab, which the rule of the text of a file does not allow either, becomes \u00XX. In a string, a template
#       and a regular expression of JavaScript it means the same character. "(U+" passes unchanged, and there is
#       no way back: uplus-decode.awk leaves \uXXXX as it is. 2 things stop the run, with exit status 1:
#       - such a character right after an odd number of \, where \u would mean something else ("uplus-encode:
#         line N: a character to write as \uXXXX right after a backslash");
#       - VT, FF and a CR that is not at the end of the line, which JavaScript reads as code where \u00XX is not
#         ("uplus-encode: line N: a control character that JavaScript reads as white space or a line end").
# ASCII characters, tabs and line ends (LF, CR LF) pass unchanged. The number of lines does not change.
# A line that is not UTF-8 stops the run: "uplus-encode: line N: not UTF-8" on standard error, exit status 1.
#
# The cases (lib/uplus-encode-vrf.sh runs them; the form is in ../vrf/README.md, section 5):
# case: a character outside ASCII becomes (U+XXXX), and ( before U+ becomes (U+0028)
#   stdin: a \346\261\272 (U+1) b
#   stdin: plain
#   exit: 0
#   stdout: a (U+6C7A) (U+0028)U+1) b
#   stdout: plain
# case: ASCII characters, tabs and other ( pass unchanged
#   stdin: a\tb (c) U+1
#   exit: 0
#   stdout: a\tb (c) U+1
# case: a CR LF line end stays CR LF
#   stdin: a \346\261\272\r
#   exit: 0
#   stdout: a (U+6C7A)\r
# case: a character of 4 bytes is 5 hex digits
#   stdin: \360\237\230\200 4 bytes
#   exit: 0
#   stdout: (U+1F600) 4 bytes
# case: a line that is not UTF-8 stops the run with its number
#   stdin: first
#   stdin: \377
#   stdin: last
#   exit: 1
#   stdout: first
#   no-stdout: last
#   stderr: uplus-encode: line 2: not UTF-8
# case: a byte that cannot start a character is not UTF-8
#   stdin: \300\200
#   exit: 1
#   stderr: uplus-encode: line 1: not UTF-8
# case: a code point written with more bytes than it needs is not UTF-8
#   stdin: \340\200\200
#   exit: 1
#   stderr: uplus-encode: line 1: not UTF-8
# case: a code point of a surrogate is not UTF-8
#   stdin: \355\240\200
#   exit: 1
#   stderr: uplus-encode: line 1: not UTF-8
# case: a character that is cut off is not UTF-8
#   stdin: a \346\261
#   exit: 1
#   stderr: uplus-encode: line 1: not UTF-8
# case: with JS=1 a character outside ASCII becomes \uXXXX, and ( before U+ passes unchanged
#   arg: -v
#   arg: JS=1
#   stdin: a \346\261\272 (U+1) \303\251
#   stdin: plain (U+1)
#   exit: 0
#   stdout: a \\u6C7A (U+1) \\u00E9
#   stdout: plain (U+1)
# case: with JS=1 a character above U+FFFF becomes its surrogate pair, and a CR LF line end stays
#   arg: -v
#   arg: JS=1
#   stdin: \360\237\230\200 x\r
#   exit: 0
#   stdout: \\uD83D\\uDE00 x\r
# case: with JS=1 a character right after an odd number of backslashes stops the run, after an even number it does not
#   arg: -v
#   arg: JS=1
#   stdin: '\\\\\303\251'
#   stdin: '\\\303\251'
#   stdin: last
#   exit: 1
#   stdout: '\\\\\\u00E9'
#   no-stdout: last
#   stderr: uplus-encode: line 2: a character to write as \\uXXXX right after a backslash
# case: with JS=1 a line that is not UTF-8 still stops the run
#   arg: -v
#   arg: JS=1
#   stdin: \377
#   exit: 1
#   stderr: uplus-encode: line 1: not UTF-8
# case: with JS=1 a control character becomes \u00XX, but the tab, and the same after a backslash stops the run
#   arg: -v
#   arg: JS=1
#   stdin: a="\001"\tb="\177"
#   stdin: c="\\\001"
#   exit: 1
#   stdout: a="\\u0001"\tb="\\u007F"
#   stderr: uplus-encode: line 2: a character to write as \\uXXXX right after a backslash
# case: with JS=1 a VT stops the run, as JavaScript reads it as white space
#   arg: -v
#   arg: JS=1
#   stdin: a\013b
#   exit: 1
#   stderr: uplus-encode: line 1: a control character that JavaScript reads as white space or a line end
# case: with JS=1 a CR that is not at the end of the line stops the run
#   arg: -v
#   arg: JS=1
#   stdin: a\rb
#   exit: 1
#   stderr: uplus-encode: line 1: a control character that JavaScript reads as white space or a line end

function bad_line() {
    printf "uplus-encode: line %d: not UTF-8\n", NR > "/dev/stderr"
    bad = 1
    exit 1
}

function after_backslash() {
    printf "uplus-encode: line %d: a character to write as \\uXXXX right after a backslash\n", NR > "/dev/stderr"
    bad = 1
    exit 1
}

function bad_space() {
    printf "uplus-encode: line %d: a control character that JavaScript reads as white space or a line end\n", NR \
        > "/dev/stderr"
    bad = 1
    exit 1
}

# Write the code point cp as \uXXXX after out; it stops the run when out ends with an odd number of backslashes.
function js_char(cp) {
    if (match(out, /\\+$/) && RLENGTH % 2) after_backslash()
    out = out sprintf("\\u%04X", cp)
}

BEGIN { for (i = 1; i < 256; i++) ord[sprintf("%c", i)] = i }

{
    cr = sub(/\r$/, "")
    if (JS ? $0 !~ /[^\t\040-\176]/ : $0 !~ /[^\001-\177]/ && !index($0, "(U+")) { print $0 (cr ? "\r" : ""); next }
    s = $0; n = length(s); out = ""
    for (i = 1; i <= n; i += len) {
        c = substr(s, i, 1); b = ord[c]; len = 1
        if (b < 128 && JS && (b < 32 && b != 9 || b == 127)) {
            if (b == 11 || b == 12 || b == 13) bad_space()
            js_char(b)
            continue
        }
        if (b < 128) { out = out ((!JS && c == "(" && substr(s, i + 1, 2) == "U+") ? "(U+0028)" : c); continue }
        if (b >= 240 && b <= 244) { len = 4; cp = b - 240; low = 65536 }
        else if (b >= 224) { len = 3; cp = b - 224; low = 2048 }
        else if (b >= 194) { len = 2; cp = b - 192; low = 128 }
        else bad_line()
        for (k = 1; k < len; k++) {
            nb = ord[substr(s, i + k, 1)]
            if (nb < 128 || nb > 191) bad_line()
            cp = cp * 64 + nb - 128
        }
        if (cp < low || cp > 1114111 || (cp >= 55296 && cp <= 57343)) bad_line()
        if (!JS) { out = out sprintf("(U+%04X)", cp); continue }
        if (cp <= 65535) { js_char(cp); continue }
        cp -= 65536
        js_char(55296 + int(cp / 1024))
        out = out sprintf("\\u%04X", 56320 + cp % 1024)
    }
    print out (cr ? "\r" : "")
}

END { if (bad) exit 1 }
