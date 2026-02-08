# HelloBench

HelloBench is a minimal, Harbor-compatible benchmark dataset implemented as a local directory of Harbor tasks.

## Prerequisites

- Docker installed and running (Harbor's default local environment uses Docker).
- Harbor installed:

```bash
uv tool install harbor
# or: pip install harbor
```

Note: Harbor currently requires Python 3.12+.

## Run

From the repo root:

```bash
harbor run -p ./tasks -a oracle
```

To run with the `codex` agent, set `OPENAI_API_KEY` (Harbor passes it into the
container) and ensure the task allows internet access:

```bash
OPENAI_API_KEY=... harbor run -p ./tasks -e docker -a codex -m gpt-5.3-codex
```

If you cannot use an API key env var, you can run a custom agent that uses your
existing Codex `auth.json` from `~/.codex` by mounting it into the container:

```bash
harbor run -p ./tasks -e docker --agent-import-path codex_auth_agent:CodexAuthAgent -m gpt-5.3-codex
```

## Add A Task

Create a new task scaffold:

```bash
harbor tasks init "<task-name>"
```

Then move the created folder under `tasks/` (for example: `mv <task-name> tasks/<task-name>`).
