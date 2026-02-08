#!/usr/bin/env bash
set -euo pipefail

mkdir -p /logs/verifier
echo 0 > /logs/verifier/reward.txt

cd /app

fail() {
  echo "$1"
  exit 0
}

if [[ ! -f "sleep_rs.rs" ]]; then
  fail "sleep_rs.rs not found"
fi

if ! rustc -O -C debuginfo=0 sleep_rs.rs -o sleep_rs; then
  fail "Compilation failed"
fi

if [[ ! -f "./sleep_rs" ]]; then
  fail "sleep_rs not found after compilation"
fi

if [[ ! -x "./sleep_rs" ]]; then
  fail "sleep_rs is not executable"
fi

magic="$(head -c 4 ./sleep_rs | od -An -tx1 | tr -d ' \n')"
if [[ "${magic}" != "7f454c46" ]]; then
  fail "sleep_rs is not an ELF binary (magic=${magic})"
fi

run_and_capture() {
  local cmd="$1"
  local n="$2"

  local out_file err_file
  out_file="$(mktemp)"
  err_file="$(mktemp)"

  local start_ns end_ns
  start_ns="$(date +%s%N)"

  set +e
  ${cmd} "${n}" >"${out_file}" 2>"${err_file}"
  local ec=$?
  set -e

  end_ns="$(date +%s%N)"

  if [[ ! "${start_ns}" =~ ^[0-9]+$ ]] || [[ ! "${end_ns}" =~ ^[0-9]+$ ]]; then
    rm -f "${out_file}" "${err_file}"
    fail "date +%s%N did not return numeric timestamps"
  fi

  local elapsed_ns=$((end_ns - start_ns))
  local elapsed_ms=$((elapsed_ns / 1000000))

  printf '%s\n' "${ec}"
  printf '%s\n' "${elapsed_ms}"
  printf '%s\n' "${out_file}"
  printf '%s\n' "${err_file}"
}

check_case() {
  local n="$1"

  local rs_ec rs_ms rs_out rs_err
  local or_ec or_ms or_out or_err

  mapfile -t rs_res < <(run_and_capture "./sleep_rs" "${n}")
  rs_ec="${rs_res[0]}"
  rs_ms="${rs_res[1]}"
  rs_out="${rs_res[2]}"
  rs_err="${rs_res[3]}"

  mapfile -t or_res < <(run_and_capture "/usr/bin/sleep" "${n}")
  or_ec="${or_res[0]}"
  or_ms="${or_res[1]}"
  or_out="${or_res[2]}"
  or_err="${or_res[3]}"

  if [[ "${rs_ec}" != "${or_ec}" ]]; then
    echo "Case N=${n}: exit code mismatch (got=${rs_ec}, expected=${or_ec})"
    rm -f "${rs_out}" "${rs_err}" "${or_out}" "${or_err}"
    exit 0
  fi

  if ! cmp -s "${rs_out}" "${or_out}"; then
    echo "Case N=${n}: stdout mismatch"
    echo "---- got (cat -A) ----"
    cat -A "${rs_out}" || true
    echo "---- expected (cat -A) ----"
    cat -A "${or_out}" || true
    rm -f "${rs_out}" "${rs_err}" "${or_out}" "${or_err}"
    exit 0
  fi

  if ! cmp -s "${rs_err}" "${or_err}"; then
    echo "Case N=${n}: stderr mismatch"
    echo "---- got (cat -A) ----"
    cat -A "${rs_err}" || true
    echo "---- expected (cat -A) ----"
    cat -A "${or_err}" || true
    rm -f "${rs_out}" "${rs_err}" "${or_out}" "${or_err}"
    exit 0
  fi

  local diff_ms=$((rs_ms - or_ms))
  if (( diff_ms < 0 )); then
    diff_ms=$(( -diff_ms ))
  fi

  local tol_ms=150
  if (( diff_ms > tol_ms )); then
    echo "Case N=${n}: elapsed time mismatch (sleep_rs=${rs_ms}ms, oracle=${or_ms}ms, diff=${diff_ms}ms, tol=${tol_ms}ms)"
    rm -f "${rs_out}" "${rs_err}" "${or_out}" "${or_err}"
    exit 0
  fi

  rm -f "${rs_out}" "${rs_err}" "${or_out}" "${or_err}"
}

check_case 0
check_case 1

echo 1 > /logs/verifier/reward.txt
exit 0

