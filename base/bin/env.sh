#!/usr/bin/env bash
# env.sh -- judges that each thing outside sw that base/ needs is at hand on this PC, so that it is not an external
# introduction (def.v0.27 of the definition). It reads the file of the things outside sw (env of the table of the
# places, lib/place.sh) and runs each probe of each entry of the state required: a line of bash, run with bash -c,
# without standard input, which uses no network and ends with the exit status 0 when the thing is at hand. An entry
# of another state is not judged.
# Usage: env.sh
# Output: "PASS NAME" on standard output for each entry of the state required whose probes all end with 0; else the
# line "FAIL NAME: the probe fails: PROBE", or "FAIL NAME: no probe", on standard error.
# Exit status: 0 all pass / 1 an entry fails / 2 wrong usage, or the file is not there
# The test: ../test/env.sh.
set -euo pipefail
. "${0%/*}/../lib/place.sh"
file=$(place env)
[ $# -eq 0 ] || { echo "Usage: env.sh" >&2; exit 2; }
[ -f "$file" ] || { echo "FAIL ${file##*/}: the file is not there" >&2; exit 2; }

tab=$'\t'
names=()
declare -A state=() probes=()
while IFS= read -r line; do
    case $line in '#'* | '') continue ;; esac
    e=${line%%"$tab"*}
    rest=${line#*"$tab"}
    k=${rest%%"$tab"*}
    v=${rest#*"$tab"}
    if [ -z "${state[$e]+x}" ]; then names+=("$e"); state[$e]=""; probes[$e]=""; fi
    case $k in
        state) state[$e]=$v ;;
        probe) [ -z "$v" ] || probes[$e]+=$v$'\n' ;;
    esac
done <"$file"

bad=0
for e in "${names[@]}"; do
    [ "${state[$e]}" = required ] || continue
    ok=1
    if [ -z "${probes[$e]}" ]; then
        echo "FAIL $e: no probe" >&2
        ok=0
    fi
    while IFS= read -r p; do
        [ -n "$p" ] || continue
        if ! bash -c "$p" >/dev/null 2>&1 </dev/null; then
            echo "FAIL $e: the probe fails: $p" >&2
            ok=0
        fi
    done <<<"${probes[$e]}"
    if [ "$ok" = 1 ]; then echo "PASS $e"; else bad=1; fi
done
exit "$bad"
