#!/usr/bin/env bash
set -euo pipefail

cat > /app/main.c <<'EOF'
#include <stdio.h>

int main(void) {
  puts("Hello, World!");
  return 0;
}
EOF

