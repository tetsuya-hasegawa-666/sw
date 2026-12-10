# place.sh -- the places of base/ by their names: the start point of each script of base/. It holds functions only:
# read it with . (bash) from the place of the script, before any other place is used. It names 1 place, the table of
# the places, places.tsv in the folder share/ beside its own folder; every other place is a row of the table, seen
# from the folder of the table (the table of the forms gives the form of the table).
#   place NAME   prints the place of NAME as an absolute place, without a / at its end; when the table has no row of
#                NAME, the line "FAIL places.tsv: no place for the name: NAME" on standard error, and exit status 1
#   PLACES       the place of the table of the places
# The test: ../test/place.sh.
PLACES=$(cd "${BASH_SOURCE[0]%/*}/../share" && pwd)/places.tsv
place() {
    local name p
    while IFS=$'\t' read -r name p; do
        case $name in '#'*) continue ;; esac
        if [ "$name" = "$1" ]; then realpath -ms -- "${PLACES%/*}/$p"; return; fi
    done <"$PLACES"
    echo "FAIL ${PLACES##*/}: no place for the name: $1" >&2
    return 1
}
