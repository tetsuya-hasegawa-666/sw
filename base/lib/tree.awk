# tree.awk -- the store of values: a text, or a list or a map of other values. It holds functions only: read it with
# -f before the libraries and the program that use it. Run with LC_ALL=C: 1 byte is 1 character, and a text keeps
# its bytes as they are. form.awk puts the values of a flat text file in it, and yaml.awk writes them as YAML.
# A value is a number, its id, from 1. Its kind is a letter: s (a text), a (a list) or o (a map).
#   TREE_T[ID]        the kind
#   TREE_V[ID]        the text of a text (for a list and a map, empty)
#   TREE_N[ID]        the number of the values that a list or a map holds
#   TREE_C[ID, I]     the value number I (from 1) of a list or a map
#   TREE_K[ID, I]     the key of the value number I of a map
#   tree_new(KIND, TEXT)   a new value
#   tree_put(P, KEY, C)    adds the value C at the end of the list P (KEY is not used), or sets the key KEY of the map
#                          P to C (a key that is there keeps its place); gives C
#   tree_value(ID)         the text of a text; empty for a list and a map
#   tree_reset()           forgets every value: the next id is 1 again
# The test: ../test/tree.sh.

function tree_new(t, v) { TREE_NN++; TREE_T[TREE_NN] = t; TREE_V[TREE_NN] = v; TREE_N[TREE_NN] = 0; return TREE_NN }

function tree_put(p, k, c,    i) {
    if (TREE_T[p] == "o") {
        if ((p, k) in TREE_X) { i = TREE_XI[p, k]; TREE_C[p, i] = c; TREE_X[p, k] = c; return c }
        i = ++TREE_N[p]; TREE_C[p, i] = c; TREE_K[p, i] = k; TREE_X[p, k] = c; TREE_XI[p, k] = i
        return c
    }
    i = ++TREE_N[p]; TREE_C[p, i] = c
    return c
}

function tree_value(id) { return (TREE_T[id] == "a" || TREE_T[id] == "o") ? "" : TREE_V[id] }

function tree_reset() {
    split("", TREE_T); split("", TREE_V); split("", TREE_N); split("", TREE_C); split("", TREE_K)
    split("", TREE_X); split("", TREE_XI)
    TREE_NN = 0
}
