# Tool Management Integration

## Integration Patterns

### Shell Integration (Zsh Example)

#### Setup in `.zshrc`

```zsh
# Activate mise
eval "$(mise activate zsh)"

# Optional: Enable completions
eval "$(mise completion zsh)"

# Optional: Set mise home
export MISE_DATA_DIR="${HOME}/.local/share/mise"
export MISE_CONFIG_DIR="${HOME}/.config/mise"
```

#### Benefits

- Automatic PATH management
- Tool shimming (fake binaries that route to mise-managed versions)
- Directory-based version switching

### Neovim Integration

#### Ensure tools are available

```toml
[tools]
# Language servers and formatters Neovim needs
"npm:typescript-language-server" = "5.1.3"
"npm:vscode-langservers-extracted" = "4.10.0"  # HTML/CSS/JSON LSP
"npm:@fsouza/prettierd" = "0.26.2"
"npm:neovim" = "5.3.0"                         # Node.js client

"pipx:python-lsp-server" = "1.14.0"
"pipx:black" = "26.1.1"
```

#### Neovim Lua Config

```lua
-- ~/.config/nvim/lua/config/mise.lua

-- Ensure mise-managed tools are in PATH
vim.env.PATH = vim.fn.expand("~/.local/share/mise/shims") .. ":" .. vim.env.PATH

-- Verify tool availability
local function check_tool(name)
  return vim.fn.executable(name) == 1
end

-- Example usage in LSP config
if check_tool("typescript-language-server") then
  require("lspconfig").ts_ls.setup({})
end
```

### CI/CD Integration

#### GitHub Actions Example

```yaml
name: CI

on: [push, pull_request]

jobs:
  build:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@v4

      - name: Install mise
        uses: jdx/mise-action@v2
        with:
          version: <verified-version> # Pin version for reproducibility

      - name: Install tools
        run: mise install

      - name: Verify installation
        run: mise ls

      - name: Run tests
        run: |
          # Tools installed by mise are now in PATH
          npm test
          python -m pytest
```

#### GitLab CI Example

```yaml
default:
  image: ubuntu:24.04
  before_script:
    - curl https://mise.run | sh
    - export PATH="${HOME}/.local/bin:${PATH}"
    - mise install

test:
  script:
    - mise exec -- npm test
```

## Troubleshooting

### Common Issues

#### Issue 1: Tool Not Found After Installation

##### Symptoms

```bash
$ mise install
...installation succeeds...
$ which prettier
prettier not found
```

##### Solutions

```bash
# 1. Verify installation
mise ls | grep prettier

# 2. Check shim exists
ls -la ~/.local/share/mise/shims/prettier

# 3. Verify PATH contains mise shims
echo $PATH | grep mise

# 4. Reload shell or reactivate mise
eval "$(mise activate zsh)"

# 5. Use mise exec explicitly
mise exec -- prettier --version
```

#### Issue 2: Version Conflict with System Tools

##### Symptoms

```bash
$ which node
/usr/bin/node  # System version, not mise version

$ node --version
v14.0.0  # Old system version

$ mise current node
<verified-version>  # mise thinks it's using a different version
```

##### Solutions

```bash
# 1. Check PATH order
echo $PATH
# mise shims should come FIRST

# 2. Fix PATH in shell config (.zshrc)
# Ensure mise activation is AFTER any other PATH modifications
export PATH="/usr/local/bin:$PATH"  # System paths
eval "$(mise activate zsh)"         # mise shims (should be last)

# 3. Reload shell
exec zsh

# 4. Verify
which node  # Should now point to ~/.local/share/mise/...
```

#### Issue 3: NPM Package Command Not Found

##### Symptoms

```bash
$ mise install "npm:prettier"
...succeeds...
$ prettier --version
prettier: command not found
```

##### Solutions

```bash
# 1. Check if binary name differs from package name
npm view prettier bin
# Output: { prettier: 'bin/prettier.cjs' }

# 2. Verify mise created shim
ls -la ~/.local/share/mise/shims/ | grep prettier

# 3. Try mise exec
mise exec -- prettier --version

# 4. Reinstall with correct package name
mise uninstall "npm:prettier"
mise install "npm:prettier@3.8.4"

# 5. For scoped packages, ensure @ is included
mise install "npm:@angular/cli"
```

#### Issue 4: `github:` backend の macOS `.app` が「壊れているため開けません」（Gatekeeper）

tar 展開が AppleDouble `._*` を実体化し codesign の resource seal を壊す（Developer ID + hardened runtime で顕在化。例: terminal-browser 0.7.x）。install/upgrade 後に bundle 内の `._*` を `find <app> -name "._*" -delete` で除去し、`codesign --verify --deep --strict` と `spctl --assess --type execute` で検証する。quarantine xattr の問題ではない。ダイアログで「ゴミ箱に入れる」を押すと本体が Trash へ移動するので、消えたら Trash 確認 → `mise uninstall`/`install` で入れ直す。

#### Issue 5: Python pipx Package Issues

##### Symptoms

```bash
$ mise install "pipx:black"
Error: pipx backend not available
```

##### Solutions

```bash
# 1. Ensure pipx is installed
mise install pipx

# 2. Verify pipx works
pipx --version

# 3. Reinstall package
mise install "pipx:black"

# 4. Check pipx environment
pipx list
```

### Performance Issues

#### Slow Shell Startup

##### Diagnosis

```bash
# Benchmark shell startup
time zsh -i -c exit

# Profile mise activation
time eval "$(mise activate zsh)"
```

##### Optimization

```zsh
# ~/.zshrc

# Option 1: Lazy load mise
if command -v mise &>/dev/null; then
    eval "$(mise activate zsh --shims)"  # Faster, only adds shims to PATH
fi

# Option 2: Cache mise activation (advanced)
MISE_CACHE="${HOME}/.cache/mise-activation.zsh"
if [[ ! -f "${MISE_CACHE}" ]] || [[ ~/.config/mise/config.toml -nt "${MISE_CACHE}" ]]; then
    mise activate zsh > "${MISE_CACHE}"
fi
source "${MISE_CACHE}"
```

## Best Practices Checklist

### Configuration

- [ ] Use `~/.config/mise/config.toml` for personal global tools
- [ ] Use project `./mise.toml` for project-specific versions
- [ ] Pin versions in projects and document any personal rolling-channel exceptions outside shared repo examples
- [ ] Group tools by category with comments
- [ ] Alphabetize within categories for maintainability

### Package Management

- [ ] Declare ALL npm packages with `"npm:"` prefix
- [ ] Declare ALL Python packages with `"pipx:"` prefix
- [ ] Remove `global-package.json` and `requirements-global.txt`
- [ ] Never use `npm install -g` or `pip install --user`
- [ ] Document any exceptions with clear rationale

### Version Control

- [ ] Commit `mise.toml` or `mise/config.toml` to git
- [ ] Add `.mise.lock` if using experimental lockfile feature
- [ ] Update `.gitignore` to exclude `node_modules/`, `venv/`, etc.
- [ ] Document tool requirements in project README

### Team Collaboration

- [ ] Onboard team with `mise install` in setup docs
- [ ] Pin critical tool versions for consistency
- [ ] Document any platform-specific tool requirements
- [ ] Include mise version in CI/CD config

### Maintenance

- [ ] Run `mise upgrade` regularly (weekly/monthly)
- [ ] Review `mise outdated` for updates
- [ ] Test updates before committing version bumps
- [ ] Keep mise itself updated: `mise self-update`

## Advanced Patterns

### Task Aliases with Tool Management

Combine tool management with task automation:

```toml
# ~/.config/mise/config.toml

[tools]
node = "24"
"npm:prettier" = "3.8.4"
"npm:eslint" = "9.39.1"

[tasks.format]
description = "Format code"
run = "prettier --write ."

[tasks.lint]
description = "Lint code"
run = "eslint ."

[tasks.format-check]
description = "Check formatting"
run = "prettier --check ."

[tasks.ci]
description = "CI pipeline"
depends = ["format-check", "lint"]
```

### Usage

```bash
mise run format      # Uses mise-managed prettier
mise run lint        # Uses mise-managed eslint
mise run ci          # Runs both checks in parallel
```

### Directory-Specific Tool Overrides

Use project-local config to override user global settings:

```toml
# ~/projects/legacy-app/mise.toml
[tools]
node = "14.21.0"  # Override global node version
"npm:typescript" = "4.9.5"  # Specific old version

# Inherits all other tools from ~/.config/mise/config.toml
```

### Conditional Tool Installation

Use mise hooks for conditional tool loading:

```toml
# mise.toml
[tools]
node = "24.16.0"
"npm:aws-cdk" = "2.1034.0"  # Only needed for AWS projects

[hooks]
# Custom hook to warn if AWS tools missing
enter = "~/.config/mise/hooks/check-aws-tools.sh"
```

```bash
#!/usr/bin/env bash
# ~/.config/mise/hooks/check-aws-tools.sh

if [[ -f "cdk.json" ]] && ! mise current "npm:aws-cdk" &>/dev/null; then
    echo "⚠️  This project uses AWS CDK. Run: mise install"
fi
```
