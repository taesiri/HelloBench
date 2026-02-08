#!/usr/bin/env bash
set -euo pipefail

mkdir -p /logs/verifier
echo 0 > /logs/verifier/reward.txt

cd /app

fail() {
  echo "$1"
  exit 0
}

if [[ ! -x "/bin/echo" ]]; then
  fail "/bin/echo not found or not executable"
fi

if [[ ! -f "echo_rs.rs" ]]; then
  fail "echo_rs.rs not found"
fi

if [[ ! -f "./echo_rs" ]]; then
  fail "echo_rs not found"
fi

if [[ ! -x "./echo_rs" ]]; then
  fail "echo_rs is not executable"
fi

is_elf() {
  local path="$1"
  local magic
  magic="$(head -c 4 "$path" | od -An -tx1 | tr -d ' \n')"
  [[ "$magic" == "7f454c46" ]]
}

if ! is_elf "./echo_rs"; then
  fail "echo_rs is not an ELF binary"
fi

if ! rustc -O /app/echo_rs.rs -o /tmp/echo_rs_from_src; then
  fail "Compilation failed (rustc)"
fi

if [[ ! -x "/tmp/echo_rs_from_src" ]]; then
  fail "Compiled binary is not executable"
fi

if ! is_elf "/tmp/echo_rs_from_src"; then
  fail "Compiled binary is not an ELF binary"
fi

run_cmd() {
  local prog="$1"
  local out_file="$2"
  local err_file="$3"
  shift 3

  local rc=0
  set +e
  "$prog" "$@" >"$out_file" 2>"$err_file"
  rc=$?
  set -e
  printf '%s' "$rc"
}

show_bytes() {
  local label="$1"
  local path="$2"
  echo "---- ${label} (cat -A) ----"
  cat -A "$path" || true
}

run_case() {
  local name="$1"
  local candidate="$2"
  shift 2
  local -a argv=("$@")

  local cand_out cand_err ora_out ora_err
  cand_out="$(mktemp)"
  cand_err="$(mktemp)"
  ora_out="$(mktemp)"
  ora_err="$(mktemp)"

  local cand_rc ora_rc
  cand_rc="$(run_cmd "$candidate" "$cand_out" "$cand_err" "${argv[@]}")"
  ora_rc="$(run_cmd "/bin/echo" "$ora_out" "$ora_err" "${argv[@]}")"

  if [[ "$cand_rc" != "$ora_rc" ]]; then
    echo "Case ${name}: exit code mismatch (candidate=${cand_rc}, oracle=${ora_rc})"
    show_bytes "candidate stdout" "$cand_out"
    show_bytes "oracle stdout" "$ora_out"
    show_bytes "candidate stderr" "$cand_err"
    show_bytes "oracle stderr" "$ora_err"
    rm -f "$cand_out" "$cand_err" "$ora_out" "$ora_err"
    exit 0
  fi

  if ! cmp -s "$cand_out" "$ora_out"; then
    echo "Case ${name}: stdout mismatch"
    show_bytes "candidate stdout" "$cand_out"
    show_bytes "oracle stdout" "$ora_out"
    rm -f "$cand_out" "$cand_err" "$ora_out" "$ora_err"
    exit 0
  fi

  if ! cmp -s "$cand_err" "$ora_err"; then
    echo "Case ${name}: stderr mismatch"
    show_bytes "candidate stderr" "$cand_err"
    show_bytes "oracle stderr" "$ora_err"
    rm -f "$cand_out" "$cand_err" "$ora_out" "$ora_err"
    exit 0
  fi

  rm -f "$cand_out" "$cand_err" "$ora_out" "$ora_err"
}

run_matrix_for() {
  local candidate="$1"

  run_case "no_args" "$candidate"
  run_case "one" "$candidate" "hello"
  run_case "two" "$candidate" "hello" "world"
  run_case "empty_empty" "$candidate" "" ""
  run_case "a_empty_b" "$candidate" "a" "" "b"

  run_case "n_only" "$candidate" "-n"
  run_case "n_hello" "$candidate" "-n" "hello"
  run_case "n_hello_world" "$candidate" "-n" "hello" "world"
  run_case "n_n_hello" "$candidate" "-n" "-n" "hello"
  run_case "nnn_hello" "$candidate" "-nnn" "hello"

  run_case "hello_dashn_world" "$candidate" "hello" "-n" "world"
}

run_matrix_for "/app/echo_rs"
run_matrix_for "/tmp/echo_rs_from_src"

echo 1 > /logs/verifier/reward.txt
exit 0

