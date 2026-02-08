#!/usr/bin/env bash
set -euo pipefail

cat > /app/sleep_rs.rs <<'EOF'
use std::process;
use std::thread;
use std::time::Duration;

fn main() {
    let mut args = std::env::args();
    let _prog = args.next();

    let n_str = match args.next() {
        Some(v) => v,
        None => process::exit(1),
    };

    // Support integer seconds only.
    let secs: u64 = match n_str.parse() {
        Ok(v) => v,
        Err(_) => process::exit(1),
    };

    thread::sleep(Duration::from_secs(secs));
    process::exit(0);
}
EOF

rustc -O -C debuginfo=0 /app/sleep_rs.rs -o /app/sleep_rs

