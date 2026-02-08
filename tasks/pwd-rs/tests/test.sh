#!/usr/bin/env bash
set -euo pipefail

mkdir -p /logs/verifier
echo 0 > /logs/verifier/reward.txt

cd /app

fail() {
  echo "$1"
  exit 0
}

[[ -f ./main.rs ]] || fail "main.rs not found"

# Compile (enforce Rust solution).
if ! rustc -O ./main.rs -o ./pwd_rs; then
  fail "Compilation failed"
fi

[[ -x ./pwd_rs ]] || fail "pwd_rs not executable"

run_one() {
  local prog="$1"
  local cwd="$2"
  local pwd_env="$3"
  shift 3
  local -a args=("$@")

  local out err code
  out="$(mktemp)"
  err="$(mktemp)"
  code="$(mktemp)"

  (
    cd "$cwd"
    if [[ -n "$pwd_env" ]]; then
      PWD="$pwd_env" "$prog" "${args[@]}" >"$out" 2>"$err"
    else
      env -u PWD "$prog" "${args[@]}" >"$out" 2>"$err"
    fi
    echo $? >"$code"
  )

  echo "$out|$err|$code"
}

cmp_case() {
  local name="$1"
  local cwd="$2"
  local pwd_env="$3"
  shift 3
  local -a args=("$@")

  local got exp
  got="$(run_one /app/pwd_rs "$cwd" "$pwd_env" "${args[@]}")"
  exp="$(run_one /bin/pwd   "$cwd" "$pwd_env" "${args[@]}")"

  local got_out got_err got_code
  local exp_out exp_err exp_code
  got_out="${got%%|*}"; got="${got#*|}"; got_err="${got%%|*}"; got_code="${got##*|}"
  exp_out="${exp%%|*}"; exp="${exp#*|}"; exp_err="${exp%%|*}"; exp_code="${exp##*|}"

  local got_rc exp_rc
  got_rc="$(cat "$got_code")"
  exp_rc="$(cat "$exp_code")"

  if [[ "$got_rc" != "$exp_rc" ]] || ! cmp -s "$got_out" "$exp_out" || ! cmp -s "$got_err" "$exp_err"; then
    echo "Case ${name}: mismatch"
    echo "args: ${args[*]-<none>}"
    echo "cwd:  $cwd"
    echo "PWD:  ${pwd_env:-<unset>}"
    echo "exit: got=$got_rc expected=$exp_rc"
    echo "---- got stdout (cat -A) ----"; cat -A "$got_out" || true
    echo "---- exp stdout (cat -A) ----"; cat -A "$exp_out" || true
    echo "---- got stderr (cat -A) ----"; cat -A "$got_err" || true
    echo "---- exp stderr (cat -A) ----"; cat -A "$exp_err" || true
    exit 0
  fi
}

root="$(mktemp -d)"
mkdir -p "$root/real"
ln -s "$root/real" "$root/link"

# 1) No args (default behavior)
cmp_case "default_real" "$root/real" ""
cmp_case "default_link_pwd_set" "$root/link" "$root/link"

# 2) Explicit -P and -L
cmp_case "P_real" "$root/real" "" -P
cmp_case "P_link_pwd_set" "$root/link" "$root/link" -P

cmp_case "L_link_pwd_set" "$root/link" "$root/link" -L
cmp_case "L_link_pwd_bad" "$root/link" "/does/not/exist" -L
cmp_case "L_link_pwd_rel" "$root/link" "relative/path" -L

echo 1 > /logs/verifier/reward.txt
exit 0

