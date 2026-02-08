#!/usr/bin/env bash
set -euo pipefail

mkdir -p /logs/verifier
echo 0 > /logs/verifier/reward.txt

cd /app

fail() {
  echo "$1"
  exit 0
}

if [[ ! -f "./reverse" ]]; then
  fail "reverse not found"
fi

if [[ ! -x "./reverse" ]]; then
  fail "reverse is not executable"
fi

magic="$(head -c 4 ./reverse | od -An -tx1 | tr -d ' \n')"
if [[ "${magic}" != "7f454c46" ]]; then
  fail "reverse is not an ELF binary (magic=${magic})"
fi

run_case() {
  local name="$1"
  local input="$2"
  local expected="$3"

  local out_file exp_file
  out_file="$(mktemp)"
  exp_file="$(mktemp)"

  # Use printf with %b so inputs like \n are interpreted.
  if ! printf '%b' "${input}" | ./reverse >"${out_file}"; then
    echo "Case ${name}: program exited non-zero"
    rm -f "${out_file}" "${exp_file}"
    exit 0
  fi

  printf '%b' "${expected}" >"${exp_file}"

  if ! cmp -s "${out_file}" "${exp_file}"; then
    echo "Case ${name}: wrong output (visible newlines with cat -A):"
    echo "---- got ----"
    cat -A "${out_file}" || true
    echo "---- expected ----"
    cat -A "${exp_file}" || true
    rm -f "${out_file}" "${exp_file}"
    exit 0
  fi

  rm -f "${out_file}" "${exp_file}"
}

run_case "empty" "" ""
run_case "single" "a" "a"
run_case "two" "ab" "ba"
run_case "hello" "hello" "olleh"
run_case "hello_nl" "hello\n" "\nolleh"
run_case "two_lines" "hello\nworld\n" "\ndlrow\nolleh"
run_case "spaces" "a b\n" "\nb a"
run_case "numbers" "12345\n678\n" "\n876\n54321"

echo 1 > /logs/verifier/reward.txt
exit 0

