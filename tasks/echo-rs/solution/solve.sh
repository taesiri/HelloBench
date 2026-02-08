#!/usr/bin/env bash
set -euo pipefail

cat > /app/echo_rs.rs <<'EOF'
use std::io::{self, Write};
use std::os::unix::ffi::OsStrExt;

fn is_n_flag(arg: &[u8]) -> bool {
    if arg.len() < 2 {
        return false;
    }
    if arg[0] != b'-' {
        return false;
    }
    for &b in &arg[1..] {
        if b != b'n' {
            return false;
        }
    }
    true
}

fn main() {
    let mut args = std::env::args_os();
    let _ = args.next(); // argv[0]

    let mut no_newline = false;
    let mut remaining: Vec<Vec<u8>> = Vec::new();

    let mut parsing_flags = true;
    for os in args {
        let bytes = os.as_bytes().to_vec();
        if parsing_flags && is_n_flag(&bytes) {
            no_newline = true;
            continue;
        }
        parsing_flags = false;
        remaining.push(bytes);
    }

    let mut out = io::stdout().lock();
    for (i, s) in remaining.iter().enumerate() {
        if i > 0 {
            let _ = out.write_all(b" ");
        }
        let _ = out.write_all(s);
    }
    if !no_newline {
        let _ = out.write_all(b"\n");
    }
}
EOF

rustc -O /app/echo_rs.rs -o /app/echo_rs

