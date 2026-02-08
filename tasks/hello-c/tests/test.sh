#!/usr/bin/env bash
set -euo pipefail

mkdir -p /logs/verifier
echo 0 > /logs/verifier/reward.txt

cd /app

if [[ ! -f "main.c" ]]; then
  echo "main.c not found"
  exit 0
fi

if ! gcc -O2 -std=c11 -Wall -Wextra main.c -o main; then
  echo "Compilation failed"
  exit 0
fi

OUT_FILE="$(mktemp)"
if ! ./main >"$OUT_FILE"; then
  echo "Program exited non-zero"
  exit 0
fi

EXP_FILE="$(mktemp)"
printf 'Hello, World!\n' >"$EXP_FILE"

if cmp -s "$OUT_FILE" "$EXP_FILE"; then
  echo 1 > /logs/verifier/reward.txt
else
  echo "Wrong output (visible newlines with cat -A):"
  echo "---- got ----"
  cat -A "$OUT_FILE" || true
  echo "---- expected ----"
  cat -A "$EXP_FILE" || true
fi

exit 0

