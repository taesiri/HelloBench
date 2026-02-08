"""
Custom Harbor agent that runs the Codex CLI using an existing auth.json file
mounted into the container, instead of requiring OPENAI_API_KEY.
"""

from __future__ import annotations

import shlex

from harbor.agents.installed.base import ExecInput
from harbor.agents.installed.codex import Codex
from harbor.models.agent.name import AgentName
from harbor.models.trial.paths import EnvironmentPaths


class CodexAuthAgent(Codex):
    """
    Like Harbor's built-in Codex agent, but it expects the host's Codex home
    (typically ~/.codex) to be mounted read-only at /host-codex.

    It symlinks /host-codex/auth.json into $CODEX_HOME/auth.json for the duration
    of the codex run, then removes the symlink on exit so job logs don't retain it.
    """

    @staticmethod
    def name() -> str:
        # Must not collide with built-in AgentName values; this class is used via
        # --agent-import-path.
        return "codex-auth-json"

    def create_run_agent_commands(self, instruction: str) -> list[ExecInput]:
        escaped_instruction = shlex.quote(instruction)

        if not self.model_name:
            raise ValueError("Model name is required")

        model = self.model_name.split("/")[-1]

        # Harbor mounts self.logs_dir to /logs/agent inside the container. Keep
        # CODEX_HOME there so sessions are written where Harbor expects them.
        env = {
            "CODEX_HOME": (EnvironmentPaths.agent_dir).as_posix(),
        }

        reasoning_effort = self._reasoning_effort
        reasoning_flag = (
            f"-c model_reasoning_effort={reasoning_effort} " if reasoning_effort else ""
        )

        return [
            ExecInput(
                command=r"""
set -euo pipefail

if [[ ! -f /host-codex/auth.json ]]; then
  echo "Missing /host-codex/auth.json inside container." >&2
  echo "This agent expects your host ~/.codex to be mounted to /host-codex (read-only)." >&2
  echo "See README for the docker-compose.yaml volume mount used by this benchmark." >&2
  exit 2
fi
                """.strip()
            ),
            ExecInput(
                command=(
                    "set -euo pipefail; "
                    "mkdir -p \"$CODEX_HOME\"; "
                    "trap 'rm -f \"$CODEX_HOME/auth.json\"' EXIT TERM INT; "
                    "ln -sf /host-codex/auth.json \"$CODEX_HOME/auth.json\"; "
                    "codex exec "
                    "--dangerously-bypass-approvals-and-sandbox "
                    "--skip-git-repo-check "
                    f"--model {model} "
                    "--json "
                    "--enable unified_exec "
                    f"{reasoning_flag}"
                    "-- "  # end of flags
                    f"{escaped_instruction} "
                    f"2>&1 </dev/null | tee {EnvironmentPaths.agent_dir / self._OUTPUT_FILENAME}"
                ),
                env=env,
            ),
        ]

