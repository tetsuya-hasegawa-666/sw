# ascii.awk -- the check of the characters of a text: each line holds printable ASCII characters (from the space to
# ~) and tabs only. It holds functions only: read it with -f before the program that uses it. Run with LC_ALL=C, so
# that 1 byte is 1 character, and, on Windows, BINMODE=3, so that a CR is seen (the entry gawk of var/env.tsv).
#   ascii_text(TEXT)   1 when TEXT holds printable ASCII characters and tabs only; else 0
#   ascii_file(FILE)   the number of the lines of FILE that hold another character, their numbers in ASCII_AT[1..N];
#                      -1 when FILE cannot be read
# The test: ../test/ascii.sh.

function ascii_text(s) { return s !~ /[^\t -~]/ }

function ascii_file(file,    line, r, no, n) {
    split("", ASCII_AT)
    no = 0
    n = 0
    while ((r = (getline line < file)) > 0) { no++; if (!ascii_text(line)) ASCII_AT[++n] = no }
    close(file)
    return r < 0 ? -1 : n
}
