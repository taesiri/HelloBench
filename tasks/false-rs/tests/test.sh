#!/usr/bin/env bash
set -euo pipefail

mkdir -p /logs/verifier
echo 0 > /logs/verifier/reward.txt

cd /app

fail() {
  echo "$1"
  exit 0
}

if [[ ! -f "./false_rs" ]]; then
  fail "false_rs not found"
fi

if [[ ! -x "./false_rs" ]]; then
  fail "false_rs is not executable"
fi

run_prog() {
  local prog="$1"; shift
  local out_file="$1"; shift
  local err_file="$1"; shift

  timeout 2s "$prog" "$@" >"$out_file" 2>"$err_file"
}

run_case() {
  local name="$1"; shift

  local out_a err_a out_b err_b
  out_a="$(mktemp)"; err_a="$(mktemp)"
  out_b="$(mktemp)"; err_b="$(mktemp)"

  local code_a code_b

  set +e
  run_prog /usr/bin/false "$out_a" "$err_a" "$@"
  code_a="$?"
  run_prog ./false_rs "$out_b" "$err_b" "$@"
  code_b="$?"
  set -e

  if [[ "$code_a" -ne "$code_b" ]]; then
    echo "Case ${name}: exit code mismatch (oracle=${code_a}, got=${code_b})"
    rm -f "$out_a" "$err_a" "$out_b" "$err_b"
    exit 0
  fi

  if ! cmp -s "$out_a" "$out_b"; then
    echo "Case ${name}: stdout mismatch"
    rm -f "$out_a" "$err_a" "$out_b" "$err_b"
    exit 0
  fi

  if ! cmp -s "$err_a" "$err_b"; then
    echo "Case ${name}: stderr mismatch"
    rm -f "$out_a" "$err_a" "$out_b" "$err_b"
    exit 0
  fi

  rm -f "$out_a" "$err_a" "$out_b" "$err_b"
}

run_case "no_args"
run_case "one_arg" "x"
run_case "empty_arg" ""
run_case "dash" "-"
run_case "double_dash" "--"
run_case "helpish" "--help"
run_case "versionish" "--version"
run_case "many_args" "a" "b" "c" "d" "e"
run_case "spaces" "a b" "c  d"
run_case "symbols" "!@#$%^&*()" "[]{}" "<>?:"

for i in $(seq 1 50); do
  n="$((RANDOM % 7))"
  args=()
  for j in $(seq 1 "$n"); do
    arg="$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')"
    args+=("$arg")
  done
  run_case "random_${i}" "${args[@]}"
done

echo 1 > /logs/verifier/reward.txt
exit 0

