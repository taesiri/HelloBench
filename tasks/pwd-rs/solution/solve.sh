#!/usr/bin/env bash
set -euo pipefail

cat > /app/main.rs <<'EOF'
use std::env;
use std::ffi::OsStr;
use std::io::{self, Write};
use std::path::Path;

#[cfg(unix)]
use std::os::unix::ffi::OsStrExt;

#[cfg(unix)]
use std::os::unix::fs::MetadataExt;

#[derive(Clone, Copy)]
enum Mode {
    Logical,
    Physical,
}

fn same_dir(a: &Path, b: &Path) -> bool {
    match (std::fs::metadata(a), std::fs::metadata(b)) {
        (Ok(ma), Ok(mb)) => {
            #[cfg(unix)]
            {
                ma.dev() == mb.dev() && ma.ino() == mb.ino()
            }
            #[cfg(not(unix))]
            {
                // Not used in this benchmark, but keep conservative fallback.
                ma.is_dir() && mb.is_dir() && a == b
            }
        }
        _ => false,
    }
}

fn write_path_line(p: &OsStr) -> io::Result<()> {
    let mut out = io::stdout().lock();
    #[cfg(unix)]
    {
        out.write_all(p.as_bytes())?;
        out.write_all(b"\n")?;
        out.flush()
    }
    #[cfg(not(unix))]
    {
        writeln!(out, "{}", p.to_string_lossy())
    }
}

fn main() {
    let mut mode: Option<Mode> = None;

    // Minimal option handling: only -L and -P as required by the task.
    for arg in env::args_os().skip(1) {
        if arg == "-L" {
            mode = Some(Mode::Logical);
        } else if arg == "-P" {
            mode = Some(Mode::Physical);
        }
    }

    let mode = mode.unwrap_or(Mode::Physical);

    let path_os = match mode {
        Mode::Physical => match env::current_dir() {
            Ok(p) => p.into_os_string(),
            Err(_) => std::process::exit(1),
        },
        Mode::Logical => {
            if let Some(pwd) = env::var_os("PWD") {
                let pwd_path = Path::new(&pwd);

                // Only trust absolute PWD that points to the same directory as "."
                #[cfg(unix)]
                let is_abs = pwd.as_os_str().as_bytes().first() == Some(&b'/');
                #[cfg(not(unix))]
                let is_abs = pwd_path.is_absolute();

                if is_abs && same_dir(Path::new("."), pwd_path) {
                    pwd
                } else {
                    match env::current_dir() {
                        Ok(p) => p.into_os_string(),
                        Err(_) => std::process::exit(1),
                    }
                }
            } else {
                match env::current_dir() {
                    Ok(p) => p.into_os_string(),
                    Err(_) => std::process::exit(1),
                }
            }
        }
    };

    if write_path_line(path_os.as_os_str()).is_err() {
        std::process::exit(1);
    }
}
EOF

rustc -O /app/main.rs -o /app/pwd_rs
