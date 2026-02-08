#!/usr/bin/env bash
set -euo pipefail

cat > /app/reverse.c <<'EOF'
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static int write_all(FILE *out, const unsigned char *buf, size_t n) {
  while (n > 0) {
    size_t w = fwrite(buf, 1, n, out);
    if (w == 0) {
      return -1;
    }
    buf += w;
    n -= w;
  }
  return 0;
}

int main(void) {
  unsigned char *buf = NULL;
  size_t len = 0;
  size_t cap = 0;

  unsigned char tmp[1 << 15];
  while (1) {
    size_t r = fread(tmp, 1, sizeof(tmp), stdin);
    if (r > 0) {
      if (len + r < len) {
        free(buf);
        return 1;
      }
      if (len + r > cap) {
        size_t new_cap = cap ? cap : 4096;
        while (new_cap < len + r) {
          size_t prev = new_cap;
          new_cap *= 2;
          if (new_cap < prev) {
            free(buf);
            return 1;
          }
        }
        unsigned char *new_buf = realloc(buf, new_cap);
        if (!new_buf) {
          free(buf);
          return 1;
        }
        buf = new_buf;
        cap = new_cap;
      }
      for (size_t i = 0; i < r; i++) {
        buf[len + i] = tmp[i];
      }
      len += r;
    }
    if (r < sizeof(tmp)) {
      if (ferror(stdin)) {
        free(buf);
        return 1;
      }
      break; // EOF
    }
  }

  for (size_t i = 0; i < len / 2; i++) {
    unsigned char t = buf[i];
    buf[i] = buf[len - 1 - i];
    buf[len - 1 - i] = t;
  }

  int rc = 0;
  if (write_all(stdout, buf, len) != 0) {
    rc = 1;
  }
  free(buf);
  return rc;
}
EOF

gcc -O2 -std=c11 -Wall -Wextra /app/reverse.c -o /app/reverse

