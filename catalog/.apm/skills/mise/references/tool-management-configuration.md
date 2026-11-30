# Tool Management Configuration

## Core Philosophy: Centralized Package Management

### Why Centralization?

1. Single Source of Truth: One file tracks all dependencies
2. Version Control: Tools and versions committed with code
3. Team Consistency: Everyone uses the same tool versions
4. Cross-Platform: Works identically on macOS, Linux, Windows (WSL)
5. No Global Pollution: No accidental drift from `npm i -g` or `pip install --user`

## Version Pinning Policy

- For committed repository configs and CI, do not record floating package channels. Resolve the newest acceptable version first, then write the concrete version into `[tools]`.
- For npm and pipx tools, treat the version as part of the repository contract. A moving package channel can change CI behavior without a code diff.
- For pipx-backed tools, mise may route installs through uv or pipx. When dependency age controls are active, the pip fallback can pass pip's `--uploaded-prior-to`; that requires a new enough pip. Pinning the verified package version keeps installs current without making CI depend on a moving resolver target.
- For personal global configs, rolling channels are a local preference, but do not copy them into shared repository examples.

### Exception: pnpm (version owned by package.json)

pnpm はこのピン方針の例外。バージョンは `package.json` の `packageManager` だけに置き、`mise.toml` に pnpm 行を書かない。mise には package.json を読ませる:

```toml
[settings]
idiomatic_version_file_enable_tools = ["pnpm"]
```

- `npm:pnpm` backend は使わない（driver が pnpm 11.27 以降だと入らない）
- 正確なバージョンの正本は各リポジトリの `package.json` の `packageManager` フィールド。pnpm 10+ の self-management（`managePackageManagerVersions`、デフォルト有効）が `packageManager` を読んで自動で該当バージョンに切り替えるため、mise.toml にピンを置くと二重管理になる
- 厳密ピンの実害例: `mise.toml` が `pnpm = "10.29.3"`、`packageManager` が `pnpm@11.16.0` でドリフトすると、実行されるのは self-management が切り替えた 11 系になり、mise のピンは実効性がないまま誤解だけ生む
- corepack は採用しない。Node.js TSC が 2025-03 に Node 25+ からの corepack 同梱終了を決定しており（外部インストールが必要な別ツール化）、「Node に付いてくる corepack で pnpm を管理」という前提は成立しない

## Configuration Structure

### Standard Layout

```toml
# mise/config.toml (or project-specific mise.toml)
[tools]
# ========================================
# Runtimes (Language Implementations)
# ========================================
node = "<verified-version>"         # Node.js runtime
python = "<verified-version>"          # Python with specific version
ruby = "<verified-version>"
go = "<verified-version>"
rust = "<verified-version>"
lua = "5.1.5"            # Specific version for compatibility (e.g., LuaRocks/Neovim)
luajit = "<verified-version>"

# ========================================
# CLI Tools (Standalone Binaries)
# ========================================
ghq = "<verified-version>"            # Repository manager
github-cli = "<verified-version>"    # gh command
shellcheck = "<verified-version>"    # Shell script linter
yamllint = "<verified-version>"      # YAML linter
taplo = "<verified-version>"         # TOML formatter/linter

# ========================================
# NPM Global Packages
# ========================================
"npm:@bufbuild/protoc-gen-es" = "<verified-version>"
"npm:@connectrpc/protoc-gen-connect-es" = "<verified-version>"
"npm:@fsouza/prettierd" = "<verified-version>"
"npm:@openai/codex" = "<verified-version>"
"npm:aicommits" = "<verified-version>"
"npm:husky" = "<verified-version>"
"npm:markdown-link-check" = "<verified-version>"
"npm:markdownlint-cli2" = "<verified-version>"
"npm:neovim" = "<verified-version>"
"npm:npm" = "<verified-version>"
"npm:npm-check-updates" = "<verified-version>"
"npm:textlint" = "<verified-version>"
"npm:textlint-rule-preset-ja-technical-writing" = "<verified-version>"

# ========================================
# Python Global Packages (via pipx)
# ========================================
"pipx:black" = "<verified-version>"
"pipx:ruff" = "<verified-version>"
"pipx:poetry" = "<verified-version>"
```

### Config Hierarchy

mise supports multiple config locations with clear precedence:

1. Project-local: `./mise.toml` (highest priority)
2. User global: `~/.config/mise/config.toml`
3. System-wide: `/etc/mise/config.toml` (lowest priority)

## Migration from global-package.json

### Step-by-Step Migration

#### Before (Deprecated Pattern)

```json
// global-package.json
{
  "name": "lib",
  "dependencies": {
    "neovim": { "version": "5.3.0", "overridden": false },
    "prettier": { "version": "3.0.0", "overridden": false },
    "typescript": { "version": "5.2.0", "overridden": false }
  }
}
```

#### After (mise Pattern)

```toml
# mise/config.toml
[tools]
"npm:neovim" = "5.3.0"
"npm:prettier" = "3.8.4"
"npm:typescript" = "5.9.3"
```

#### Migration Commands

```bash
# 1. Backup existing global packages
npm list -g --depth=0 > npm-global-backup.txt

# 2. Convert to mise.toml format (manual or scripted)
# For each package in global-package.json:
#   "package-name" → "npm:package-name" = "<verified-version>"

# 3. Add to mise/config.toml

# 4. Install via mise
mise install

# 5. Verify installation
mise ls
which prettier  # Should point to ~/.local/share/mise/installs/...

# 6. Remove old global packages (optional but recommended)
npm list -g --depth=0 --json | jq -r '.dependencies | keys[]' | xargs -I {} npm uninstall -g {}

# 7. Delete global-package.json
rm global-package.json

# 8. Update documentation
# Update any docs that reference npm install -g or global-package.json
```

### Automated Migration Script Example

```bash
#!/usr/bin/env bash
# migrate-npm-to-mise.sh

set -euo pipefail

MISE_CONFIG="${HOME}/.config/mise/config.toml"
BACKUP_FILE="npm-global-backup-$(date +%Y%m%d-%H%M%S).txt"

# Backup current global packages
echo "📦 Backing up global npm packages to ${BACKUP_FILE}..."
npm list -g --depth=0 > "${BACKUP_FILE}"

# Extract package names (exclude npm itself)
PACKAGES=$(npm list -g --depth=0 --json | jq -r '.dependencies | keys[] | select(. != "npm")')

# Generate mise config entries
echo ""
echo "📝 Generated mise.toml entries:"
echo ""
echo "# NPM Global Packages"
while IFS= read -r pkg; do
    echo "\"npm:${pkg}\" = \"<verified-version>\""
done <<< "${PACKAGES}"

echo ""
echo "⚠️  Please manually add these entries to ${MISE_CONFIG}"
echo "Then run: mise install"
```

## Tool Categories Deep Dive

### 1. Runtimes (Language Implementations)

#### Characteristics

- Provide language interpreters/compilers
- Often have ecosystem package managers (npm, pip, cargo, etc.)
- Version-sensitive for compatibility

#### Examples

```toml
[tools]
# Specific version for project compatibility
node = "<verified-version>"          # older major kept for project compatibility
python = "<verified-version>"         # Specific patch version

# Concrete current stable versions
node = "<verified-version>"
ruby = "<verified-version>"

# Version ranges (if supported)
go = "<verified-version>"               # 1.25.x line
```

#### Version Selection Strategy

- Project-local: Pin specific versions for reproducibility
- User global: Prefer concrete versions when documenting reusable setup; local rolling channels are a personal opt-in
- CI/CD: Always pin specific versions

### 2. CLI Tools (Standalone Binaries)

#### Characteristics

- Self-contained executables
- No runtime dependencies (or bundled)
- Pin concrete versions in shared configs; standalone binaries can still break scripts when their CLI changes

#### Examples

```toml
[tools]
github-cli = "<verified-version>"     # gh command
jq = "<verified-version>"              # JSON processor
ripgrep = "<verified-version>"        # Fast grep alternative
fd = "<verified-version>"             # Fast find alternative
bat = "<verified-version>"            # Cat with syntax highlighting
```

### 3. NPM Global Packages

#### Characteristics

- JavaScript packages installed globally
- Require Node.js runtime
- Often provide CLI commands

#### Examples

```toml
[tools]
# Formatters/Linters
"npm:prettier" = "<verified-version>"
"npm:eslint" = "<verified-version>"
"npm:@biomejs/biome" = "<verified-version>"

# Build Tools
"npm:typescript" = "<verified-version>"
"npm:vite" = "<verified-version>"
"npm:webpack" = "<verified-version>"

# Development Tools
"npm:nodemon" = "<verified-version>"
"npm:pm2" = "<verified-version>"
"npm:http-server" = "<verified-version>"

# Scoped Packages
"npm:@angular/cli" = "<verified-version>"
"npm:@vue/cli" = "<verified-version>"
```

#### Important Notes

- Scoped packages (starting with `@`) must include the full scope
- Package names must match npm registry exactly
- Version can be specific (`"3.0.0"`) or a controlled range (`"^3.0.0"`); prefer exact versions in shared configs and CI

### 4. Python Global Packages (via pipx)

#### Characteristics

- Python packages installed in isolated environments
- Uses `pipx` for isolation (similar to `npx`)
- Prevents dependency conflicts

#### Examples

```toml
[tools]
# Formatters/Linters
"pipx:black" = "<verified-version>"
"pipx:ruff" = "<verified-version>"
"pipx:pylint" = "<verified-version>"

# Package Management
"pipx:poetry" = "<verified-version>"
"pipx:pipenv" = "<verified-version>"

# Development Tools
"pipx:ipython" = "<verified-version>"
"pipx:jupyter" = "<verified-version>"

# Documentation
"pipx:mkdocs" = "<verified-version>"
"pipx:sphinx" = "<verified-version>"
```

#### Advantages of pipx

- Each package in isolated virtual environment
- No dependency conflicts
- Automatic binary exposure in PATH
