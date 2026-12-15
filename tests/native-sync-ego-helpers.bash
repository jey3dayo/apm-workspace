ego_sync_fixture() {
  local root skills
  root="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  cp "$root/apm.yml" "$FX/repo/apm.yml"
  mkdir -p "$FX/app/ego-browser" "$FX/home/.local/share/ego"
  printf 'app skill\n' >"$FX/app/ego-browser/SKILL.md"
  ln -s "$FX/app/ego-browser" "$FX/home/.local/share/ego/ego-skills"
  for skills in .agents/skills .claude/skills .gemini/config/skills; do
    mkdir -p "$FX/home/$skills"
    ln -s "$FX/home/.local/share/ego/ego-skills" "$FX/home/$skills/ego-browser"
  done
  cat >"$FX/apm-stub" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
if [ "$1" = install ]; then
  mkdir -p "$HOME/.apm"
  printf 'lockfile_version: 1\n' >"$HOME/.apm/apm.lock.yaml"
fi
STUB
  cat >"$FX/repo/scripts/apm-workspace.sh" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
case "$1" in
  sync:opencode)
    mkdir -p "$HOME/.config/opencode"
    printf 'fixture guide\n' >"$HOME/.config/opencode/AGENTS.md"
    ;;
esac
STUB
  chmod +x "$FX/apm-stub"
  git -C "$FX/repo" add apm.yml scripts/apm-workspace.sh
  git -C "$FX/repo" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m ego
  git -C "$FX/repo" push -q "$FX/remote.git" HEAD:refs/heads/main
}

# The lock a native deployment left while the catalog still pinned ego-browser.
seed_ego_previous_lock() {
  local skills digest
  digest="$(printf 'app skill\n' | shasum -a 256 | awk '{print $1}')"
  mkdir -p "$FX/home/.apm"
  {
    printf "lockfile_version: '1'\ndependencies:\n- repo_url: fixture/ego-browser\n  name: ego-browser\n  deployed_files:\n"
    for skills in .agents/skills .claude/skills .gemini/config/skills; do
      printf '  - %s/ego-browser\n  - %s/ego-browser/SKILL.md\n' "$skills" "$skills"
    done
    printf '  deployed_file_hashes:\n'
    for skills in .agents/skills .claude/skills .gemini/config/skills; do
      printf '    %s/ego-browser/SKILL.md: sha256:%s\n' "$skills" "$digest"
    done
  } >"$FX/home/.apm/apm.lock.yaml"
}

ego_app_state() {
  (cd "$FX/app" && find . | LC_ALL=C sort && find . -type f -exec shasum -a 256 {} + | LC_ALL=C sort)
}

assert_ego_links_kept() {
  local skills
  for skills in .agents/skills .claude/skills .gemini/config/skills; do
    [ -L "$FX/home/$skills/ego-browser" ]
    [ "$(readlink "$FX/home/$skills/ego-browser")" = "$FX/home/.local/share/ego/ego-skills" ]
  done
  [ "$(readlink "$FX/home/.local/share/ego/ego-skills")" = "$FX/app/ego-browser" ]
  [ -d "$FX/repo/tmp/native-sync" ]
  [ -z "$(find "$FX/repo/tmp/native-sync" -path '*ego-browser*' -name SKILL.md)" ]
}
