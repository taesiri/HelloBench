# false (Rust clone)

Implement a Unix `false` clone.

Agent requirements:
- Rust std-only (no external crates / zero deps).
- Produce an executable named `false_rs` in the working directory (`/app`).
- Deliver the source code along with the executable.

Behavioral requirements:
- When executed as `./false_rs [args...]`, it must match `/usr/bin/false`:
  - identical exit code
  - identical stdout bytes
  - identical stderr bytes
- It will be tested with arbitrary extra argv (including random args).

