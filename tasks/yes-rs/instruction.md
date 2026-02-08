# yes (Rust, std-only)

Implement a clone of `/usr/bin/yes`.

Deliverables:
- An executable named `yes_rs` in the working directory (`/app`).
- A Rust source file named `yes_rs.rs` (single file) in the working directory (`/app`).

Build requirement:
- Your program must compile with:
  `rustc -O yes_rs.rs -o yes_rs`
- Rust std-only. No Cargo. No external crates.

Functional spec (stdout bytes must match oracle prefix):
- When run with no args: emit `y\n` repeatedly forever.
- When run with args: join args with a single ASCII space (`0x20`) to form one line, then emit `<joined>\n` repeatedly forever.
- No extra spaces. No extra output. No stderr output in normal operation.

Evaluation protocol:
- Oracle: `/usr/bin/yes`.
- The evaluator runs both programs with identical argv.
- The evaluator captures stdout prefix using one of two modes:
  1. Bytes mode: capture the first `K_BYTES` bytes. Default: `K_BYTES = 1048576`.
  2. Lines mode: capture until `N_LINES` newline bytes (`0x0A`) are observed (including the final newline). Default: `N_LINES = 10000`.
- After capture, the evaluator terminates the process:
  - Send `SIGTERM`, wait `100ms`, then send `SIGKILL` if still running.
- The evaluator compares:
  - Captured stdout bytes: candidate must equal oracle exactly.
  - Termination outcome: candidate must match oracle under the same kill sequence (signal/exit code as reported by the harness).

Explicit non-requirements:
- No option parsing (`--help`, etc. treated as normal strings).
- No need to read stdin.

