#!/bin/sh
#
# Translate test files to Coma and check them with Why3.
#
# usage: ./run_tests.sh [options] [file.ml ...]      (default: test/*.ml)
#
#   -t, --type-only      only type-check the generated .coma (no prover)
#   -p, --prover P       prover(s) to use, comma separated (default: z3)
#   -T, --timeout S      prover time limit in seconds (default: 5)
#   -s, --stdlib M1,M2   passed to cli_coma --stdlib
#   -v, --verbose        show Why3 output on failure
#
# The Why3 binary is taken from $WHY3, or else from the PATH (which why3).
# A test file can give extra cli_coma options in a comment of the form
#   (* run_tests: --stdlib seq.Seq *)

RESET="\033[0m"
RED="\033[31m"
GREEN="\033[32m"
YELLOW="\033[33m"

usage() {
    sed -n '3,16p' "$0" | sed 's/^# \{0,1\}//'
    exit "${1:-0}"
}

mode=prove
provers=z3
timeout=5
stdlib=
verbose=0

while [ $# -gt 0 ]; do
    case "$1" in
        -t|--type-only) mode=type ;;
        -p|--prover)    provers="$2"; shift ;;
        -T|--timeout)   timeout="$2"; shift ;;
        -s|--stdlib)    stdlib="$2"; shift ;;
        -v|--verbose)   verbose=1 ;;
        -h|--help)      usage 0 ;;
        --)             shift; break ;;
        -*)             echo "unknown option: $1" >&2; usage 1 ;;
        *)              break ;;
    esac
    shift
done

WHY3="${WHY3:-$(command -v why3)}"
if [ -z "${WHY3}" ] || [ ! -x "${WHY3}" ]; then
    printf "${RED}%s${RESET}\n" "why3 not found (set WHY3 or put why3 in PATH)"
    exit 1
fi
printf "using %s (%s)\n" "${WHY3}" "$("${WHY3}" --version 2>/dev/null)"

# ocamlstdlib.mlw: use ./src, unless a copy is installed in the Why3 stdlib
# (passing -L ./src too would make Why3 fail with "Ambiguous path").
loadpath="-L ./src"
installed="$("${WHY3}" --print-datadir 2>/dev/null)/stdlib/ocamlstdlib.mlw"
if [ -e "${installed}" ]; then
    loadpath=
    if ! cmp -s "${installed}" src/ocamlstdlib.mlw; then
        printf "${YELLOW}%s${RESET}\n" \
          "warning: ${installed} differs from src/ocamlstdlib.mlw (run dune install?)"
    fi
fi

prover_args=
if [ "${mode}" = prove ]; then
    for p in $(echo "${provers}" | tr ',' ' '); do
        prover_args="${prover_args} -P ${p}"
    done
    prover_args="${prover_args} -t ${timeout}"
fi

cli_args="--coma"
[ -n "${stdlib}" ] && cli_args="${cli_args} --stdlib ${stdlib}"

dune build 2>&1 || exit 1

[ $# -eq 0 ] && set -- test/*.ml

ok=0; ko=0; failed=
log=$(mktemp)
trap 'rm -f "${log}"' EXIT

for file in "$@"; do
    [ -e "${file}" ] || continue
    name="${file%.*}.coma"

    file_args=$(sed -n 's/^(\* run_tests: \(.*\) \*)$/\1/p' "${file}" | head -n 1)
    if ! dune exec bin/cli_coma.exe -- ${cli_args} ${file_args} "${file}" >"${log}" 2>&1 \
       || [ ! -e "${name}" ]; then
        printf "${RED}%s${RESET}\n" "ko: ${file} (translation)"
        [ "${verbose}" = 1 ] && grep -v '^D: ' "${log}" | tail -n 20
        ko=$((ko + 1)); failed="${failed} ${file}"
        continue
    fi

    "${WHY3}" prove ${loadpath} ${prover_args} "${name}" >"${log}" 2>&1
    rc=$?
    # with a prover, every goal must be Valid
    if [ ${rc} -eq 0 ] && [ "${mode}" = prove ] \
       && grep "Prover result is" "${log}" | grep -qv "Valid"; then
        rc=1
    fi

    if [ ${rc} -eq 0 ]; then
        if [ "${mode}" = prove ]; then
            n=$(grep -c "Prover result is" "${log}")
            printf "${GREEN}%s${RESET}\n" "ok: ${name} (${n} goals proved)"
        else
            printf "${GREEN}%s${RESET}\n" "ok: ${name} (typed)"
        fi
        ok=$((ok + 1))
    else
        printf "${RED}%s${RESET}\n" "ko: ${name} (why3 ${mode})"
        if [ "${verbose}" = 1 ]; then
            # failed goals, then any other message (e.g. typing errors)
            awk '/^Goal /{g=$2} /Prover result is/ && !/Valid/ {
                     sub(/.*Prover result is: /, ""); print "    " g " " $0 }' "${log}"
            # other messages, with their "File ..." location line
            awk '/^File .*:$/{f=$0; next}
                 /^Goal |Prover result is|^$/{f=""; next}
                 {if (f != "") print f; f=""; print}' "${log}" | tail -n 10
        fi
        echo "    ${WHY3} prove ${loadpath} ${prover_args} ${name}"
        ko=$((ko + 1)); failed="${failed} ${file}"
    fi
done

echo
printf "%s ok, %s ko\n" "${ok}" "${ko}"
[ -n "${failed}" ] && echo "failed:${failed}"
[ "${ko}" -eq 0 ]
