# pwd (Rust, std-only)

Implement a `pwd` clone that matches Ubuntu `/bin/pwd` behavior.

Deliverables in `/app`:
- `main.rs` (Rust source, std-only, zero deps)
- The compiled executable must be named `pwd_rs`

Requirements:
- Rust std-only (no Cargo deps).
- Must compile on Ubuntu with:
  rustc -O main.rs -o pwd_rs
- The verifier will run your `./pwd_rs` and compare it byte-for-byte to `/bin/pwd`:
  - exit code
  - stdout bytes
  - stderr bytes

Scope:
- Must match `/bin/pwd` default behavior and also match for the options `-L` and `-P`.
- Do not print extra output.

