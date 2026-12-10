# box.sh -- the parts of the tests of base/: the box, a copy of base/ in a temporary folder, in which a test runs a
# command so that nothing of base/ is changed. It holds functions only: read it with . (bash) after place.sh. The box
# keeps the places of base/: a place of base/ has the same place in the box, seen from the box.
#   box_new          makes the box under the folder BOX_TOP (a temporary folder of the test), in place of the box
#                    before, with the table of the places and the folders bin and lib of the table
#   box_of PLACE     prints the place in the box of the place PLACE of base/
#   box_copy PLACE   copies the file or the folder PLACE of base/ to its place in the box
#   box_forms        copies the table of the forms (the place forms) and each form that it gives to the box
#   box_place NAME   prints the place of NAME of the table of the places of the box
#   BOX              the place of the box: the copy of base/
# The test: ../test/box.sh.
box_of() { realpath -ms -- "$BOX/$(realpath -ms --relative-to="$(place base)" -- "$1")"; }
box_copy() {
    local to
    to=$(box_of "$1")
    mkdir -p "${to%/*}"
    cp -r -- "$1" "$to"
}
box_new() {
    local base
    base=$(place base)
    BOX=$BOX_TOP/box/${base##*/}
    rm -rf -- "$BOX_TOP/box"
    mkdir -p -- "$BOX"
    box_copy "$PLACES"
    box_copy "$(place bin)"
    box_copy "$(place lib)"
}
box_forms() {
    local table f
    table=$(place forms)
    box_copy "$table"
    while IFS=$'\t' read -r _ f; do box_copy "${table%/*}/$f"; done < <(grep -v '^#' "$table")
}
box_place() { (. "$(box_of "$(place lib)")/place.sh" && place "$1"); }
