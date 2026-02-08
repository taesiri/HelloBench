# Sleep (Rust)

Implement a `sleep` clone that supports **integer seconds**.

## Requirements
- Use **Rust std only** (no Cargo, no external crates).
- Deliver:
  - `sleep_rs.rs` (Rust source) in the working directory (`/app`)
  - `sleep_rs` (Linux ELF executable) in the working directory (`/app`)
- Supported usage:
  - `./sleep_rs N` where `N` is a non-negative integer number of seconds (e.g., `0`, `1`)
- Output must be empty:
  - stdout: empty
  - stderr: empty

## Suggested build command
```bash
rustc -O -C debuginfo=0 sleep_rs.rs -o sleep_rs
```

## Suggested approach
- Parse `N` as `u64`
- `std::thread::sleep(std::time::Duration::from_secs(N))`
- Exit `0` on success

