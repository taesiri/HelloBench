# echo (Rust clone)

Deliver:
- A Rust source file named `echo_rs.rs` in the working directory (`/app`).
- A Linux ELF executable named `echo_rs` in the working directory (`/app`).

Constraints:
- Rust std-only, zero dependencies (no Cargo).
- Your program must compile with:

```bash
rustc -O echo_rs.rs -o echo_rs
```

Behavior (match the oracle):
- Oracle is `/bin/echo` (exact path).
- Print arguments separated by a single ASCII space byte (`0x20`).
- By default, print a trailing newline byte (`0x0A`).
- Support `-n` (newline suppression):
  - Consume any number of leading arguments matching `-n+` (examples: `-n`, `-nn`, `-n -n`).
  - Stop option parsing at the first non-matching argument.
- Do not implement `-e` / escape interpretation.

Evaluation:
- The evaluator will run `./echo_rs` and `/bin/echo` with the same argv over a test matrix.
- It compares exit code, stdout bytes, and stderr bytes.

