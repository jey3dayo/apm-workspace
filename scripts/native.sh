#!/usr/bin/env bash
# Native APM distribution: a consumer manifest pins this repository's packages by commit SHA, and `apm install -g`
# followed by `apm compile -g --clean` deploy them. What APM does not deploy is listed in docs/native-distribution.md
# and stays with the existing manual helpers. distribute and sync are the operator entrypoints: distribute
# fast-forwards clean primary main from origin/main and runs sync, which orchestrates the internal plan, backup,
# rehearsal and migration stages. render prints the rendered consumer manifest for --source-ref. migrate-rollback
# remains an internal recovery command because sync prints it after a failed migration. retention-reclaim is the
# other operator command: it lists, and with --apply removes, the old run directories that stopped before migrate and
# so left nothing in the HOME. All native operations share a persistent lock in .cache/apm-native-operation.lock,
# outside the caches migrate moves aside.
set -euo pipefail

SCRIPT_PATH="${BASH_SOURCE[0]}"
while [ -L "$SCRIPT_PATH" ]; do
  SCRIPT_DIR=$(CDPATH='' cd -P -- "$(dirname -- "$SCRIPT_PATH")" && pwd)
  LINK_TARGET=$(readlink "$SCRIPT_PATH")
  case "$LINK_TARGET" in
    /*) SCRIPT_PATH="$LINK_TARGET" ;;
    *) SCRIPT_PATH="$SCRIPT_DIR/$LINK_TARGET" ;;
  esac
done
SCRIPT_DIR=$(CDPATH='' cd -P -- "$(dirname -- "$SCRIPT_PATH")" && pwd)
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
APM_LIB_DIR="$SCRIPT_DIR/lib"
unset LINK_TARGET SCRIPT_PATH
ROOT_MANIFEST="$REPO_ROOT/apm.yml"
SOURCE_URL="${APM_NATIVE_SOURCE_URL:-https://github.com/jey3dayo/apm-workspace.git}"
APM_BIN_OVERRIDE_SET=0
if [ "${APM_BIN+x}" = x ]; then APM_BIN_OVERRIDE_SET=1; APM_BIN_OVERRIDE="$APM_BIN"; fi
APM_BIN="${APM_BIN:-apm}"
# Roots `apm compile -g` may write. An edited copy that kept APM's marker would be overwritten without notice.
COMPILED_ROOTS=".claude/CLAUDE.md .codex/AGENTS.md .cursor/AGENTS.md .gemini/config/AGENTS.md"
PROTECTED_SURFACES=".apm .claude .codex .cursor .agents .gemini .config .cache .local Library"
# Skills and agents roots the old writer filled. migrate moves them aside (never deletes) before apm install, then
# reinstate_entries puts back whatever apm did not deploy.
MIGRATE_ROOTS=".agents/skills .claude/skills .claude/agents .cursor/agents .gemini/config/skills"
# What apm writes in the real HOME: the migrated roots, rules, the compiled roots, its own state and caches. migrate
# scans only these for links that leave the HOME.
REAL_HOME_WRITE_PATHS=".agents/skills .claude/skills .claude/agents .cursor/agents .claude/rules .claude/commands .codex/rules .cursor/rules
.claude/CLAUDE.md .codex/AGENTS.md .cursor/AGENTS.md .gemini/config/skills .gemini/config/AGENTS.md .apm .cache/apm Library/Caches/apm"
REAL_HOME_TOOL_DIRS=".agents .claude .codex .cursor .gemini .cache Library Library/Caches"
# ego lite re-creates <root>/ego-browser on every launch with no setting to stop it, so only this link is let through
# and left as it is (docs/package-decisions-packages-and-mcp.md).
EGO_LINK_ROOTS=".agents/skills .claude/skills .gemini/config/skills"
EGO_LINK_NAME="ego-browser"
EGO_STATE_DIR=".local/share/ego"
EGO_APP_BUNDLE="/Applications/ego lite.app"
# Files whose content a migrate must leave byte for byte alone.
MIGRATE_UNTOUCHED_FILES=".codex/config.toml .claude/settings.json"
# Non-secret paths migration can change; backup copies them and rehearsal reproduces them in a scratch HOME. Tool configs
# that may hold credentials (~/.codex/config.toml, MCP configs) are not in BACKUP_PATHS. Migrate uses --only apm;
# MCP distribution runs as a separate stage after migrate with its own backups.
BACKUP_PATHS=".apm/apm.yml .apm/config.json .apm/apm.lock.yaml .apm/deployment-receipts .claude/skills .claude/agents .claude/rules .claude/commands .claude/CLAUDE.md
.codex/AGENTS.md .codex/rules .cursor/agents .cursor/rules .cursor/AGENTS.md .agents/skills AGENTS.md .config/opencode/AGENTS.md
.gemini/config/skills .gemini/config/AGENTS.md"

. "$APM_LIB_DIR/shell-common.sh"
. "$APM_LIB_DIR/native-core.sh"
. "$APM_LIB_DIR/native-manifest.sh"
. "$APM_LIB_DIR/native-backup.sh"
. "$APM_LIB_DIR/native-roots.sh"
. "$APM_LIB_DIR/native-reinstate.sh"
. "$APM_LIB_DIR/native-rehearsal.sh"
. "$APM_LIB_DIR/native-migrate.sh"
. "$APM_LIB_DIR/native-retention.sh"

main() {
  local command="${1:-}"
  if [ $# -gt 0 ]; then shift; fi
  case "$command" in
    sync)
      # shellcheck source=scripts/native-sync.sh
      . "$SCRIPT_DIR/native-sync.sh"
      cmd_sync "$@"
      ;;
    distribute)
      . "$SCRIPT_DIR/native-sync.sh"
      cmd_distribute "$@"
      ;;
    plan) cmd_plan "$@" ;;
    render) cmd_render "$@" ;;
    backup) cmd_backup "$@" ;;
    rehearse) cmd_rehearse "$@" ;;
    migrate) cmd_migrate "$@" ;;
    migrate-rollback) cmd_migrate_rollback "$@" ;;
    retention-reclaim) cmd_retention_reclaim "$@" ;;
    *) printf 'error: unknown native command: %s\n' "$command" >&2; exit 2 ;;
  esac
}

if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then main "$@"; fi
