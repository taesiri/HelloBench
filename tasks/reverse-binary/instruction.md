# Reverse Stdin (Linux Binary)

Deliver an executable file named `reverse` in the working directory (`/app`).

Requirements:
- `reverse` must be a Linux ELF binary.
- When executed as `./reverse`, it must read **all bytes** from stdin until EOF and write the entire byte stream reversed to stdout.
- Do not add extra bytes (no extra newline).
- Exit code must be `0` on success.

Examples (byte-level):
- input: `ab` -> output: `ba`
- input: `hello\n` -> output: `\nolleh`
- input: `hello\nworld\n` -> output: `\ndlrow\nolleh`

Hint: You can compile a C program with something like:

```bash
gcc -O2 -std=c11 -Wall -Wextra reverse.c -o reverse
```

