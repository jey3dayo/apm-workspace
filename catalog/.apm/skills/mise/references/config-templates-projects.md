# mise.toml Project and User-Global Templates

## Minimal Template

A basic mise.toml to get started quickly.

```toml
# mise.toml
[tools]
node = "24"

[tasks.build]
description = "Build the project"
alias = ["b"]
run = "npm run build"

[tasks.test]
description = "Run tests"
alias = ["t"]
depends = ["build"]
run = "npm test"

[tasks.lint]
description = "Lint code"
alias = ["l"]
run = "npm run lint"
```

## Full-Featured Template

Comprehensive template with all common sections and features.

```toml
# mise.toml - Project Task Runner Configuration

# === Settings ===
[settings]
jobs = 8                 # Parallel job limit
paranoid = true          # Extra validation

# === Environment ===
[env]
_.path = ['./node_modules/.bin', './bin']
NODE_ENV = "development"
LOG_LEVEL = "info"

# === Tools ===
[tools]
node = "24"              # Current LTS major
rust = "<verified-version>"
python = "<verified-version>"
go = "<verified-version>"

# === Development Tasks ===
[tasks.dev]
description = "Start development server"
alias = ["d"]
run = "npm run dev"

[tasks.build]
description = "Build for production"
alias = ["b"]
depends = ["lint", "test"]
run = "npm run build"

[tasks.clean]
description = "Clean build artifacts"
run = "rm -rf dist/ build/ .cache/"

# === Testing ===
[tasks."test:unit"]
description = "Run unit tests"
run = "npm run test:unit"

[tasks."test:integration"]
description = "Run integration tests"
depends = ["build"]
run = "npm run test:integration"

[tasks.test]
description = "Run all tests"
alias = ["t"]
depends = ["test:unit", "test:integration"]

# === Quality Checks ===
[tasks."lint:code"]
description = "Lint source code"
run = "eslint src/"

[tasks."lint:types"]
description = "Check TypeScript types"
run = "tsc --noEmit"

[tasks.lint]
description = "Run all linters"
alias = ["l"]
depends = ["lint:code", "lint:types"]

[tasks."format:check"]
description = "Check code formatting"
run = "prettier --check ."

[tasks.format]
description = "Format code"
alias = ["f"]
run = "prettier --write ."

# === Meta Tasks ===
[tasks."ci"]
description = "Full CI pipeline"
depends = ["lint", "test", "build"]

[tasks."check"]
description = "Quick validation (no build)"
depends = ["lint", "format:check"]

[tasks."fix"]
description = "Auto-fix all issues"
run = [{ task = "format" }, { task = "lint" }]
```

## User-Global Dotfiles Template

Use this for `~/.config/mise` style personal setups with entry files, `MISE_ENV`
tool overlays, and repository-local task includes. Add auto-loaded global tasks
only as an explicit opt-in.

```toml
# ~/.config/mise/config.toml
[settings]
experimental = true

[settings.npm]
package_manager = "pnpm"
```

```toml
# ~/.config/mise/config.shared.toml
[tools]
node = "lts"
```

```toml
# ~/.config/mise/config.workstation.toml
[tools]
python = "3.12"
shellcheck = "<verified-version>"
shfmt = "<verified-version>"
taplo = "<verified-version>"
"npm:prettier" = "<verified-version>"
"npm:tsx" = "<verified-version>"
```

```toml
# ~/.config/mise/entry.workstation-unix.toml
[settings]
jobs = 8
```

Select the entry file with `MISE_CONFIG_FILE` and load overlays by including
their environment names in `MISE_ENV`, such as `shared,workstation`.

```toml
# ~/.config/.mise.toml
[task_config]
includes = [
  ".config/mise/local-tasks/format.toml",
  ".config/mise/local-tasks/lint.toml",
  ".config/mise/local-tasks/ci.toml",
]
```

Notes:

- Prefer this split layout only for personal global environments
- Keep dotfiles and PC-maintenance tasks in `local-tasks/` by default, including machine-wide backup or restore families
- Use `~/.config/mise/tasks/` only when cross-directory visibility is explicitly useful; machine-wide data scope alone is not a reason
- In project repos, keep a single `mise.toml` unless there is a strong reason to split
- If you add tools like `shellcheck` or `shfmt`, wire them into `lint:*` / `format:*` tasks

## Language-Specific Templates

### Node.js / TypeScript

```toml
[env]
_.path = ['./node_modules/.bin']
NODE_ENV = "development"

[tools]
node = "24"

[tasks.install]
description = "Install dependencies"
run = "pnpm install"

[tasks."build:types"]
description = "Build TypeScript declarations"
run = "tsc --emitDeclarationOnly"

[tasks."build:js"]
description = "Build JavaScript"
depends = ["build:types"]
run = "esbuild src/index.ts --bundle --outfile=dist/index.js"

[tasks.build]
description = "Full build"
alias = ["b"]
depends = ["build:types", "build:js"]

[tasks.dev]
description = "Development mode with watch"
alias = ["d"]
run = "tsx watch src/index.ts"

[tasks."test:watch"]
description = "Tests in watch mode"
run = "vitest"

[tasks.test]
description = "Run all tests"
alias = ["t"]
run = "vitest run"

[tasks."type-check"]
description = "Check types without emitting"
run = "tsc --noEmit"

[tasks.lint]
description = "Lint with ESLint"
alias = ["l"]
run = "eslint ."

[tasks.format]
description = "Format with Prettier"
alias = ["f"]
run = "prettier --write ."
```

### Rust

```toml
[env]
RUST_BACKTRACE = "1"

[tools]
rust = "stable"

[tasks.build]
description = "Build project"
alias = ["b"]
run = "cargo build"

[tasks."build:release"]
description = "Build optimized release"
run = "cargo build --release"

[tasks.test]
description = "Run tests"
alias = ["t"]
run = "cargo test"

[tasks.check]
description = "Check compilation"
alias = ["c"]
run = "cargo check"

[tasks.clippy]
description = "Run Clippy linter"
alias = ["l"]
run = "cargo clippy -- -D warnings"

[tasks.fmt]
description = "Format code"
alias = ["f"]
run = "cargo fmt"

[tasks."fmt:check"]
description = "Check formatting"
run = "cargo fmt --check"

[tasks.doc]
description = "Generate documentation"
run = "cargo doc --no-deps --open"

[tasks."ci"]
description = "Full CI checks"
depends = ["fmt:check", "clippy", "test", "build"]
```

### Python

```toml
[env]
PYTHONPATH = "src"

[tools]
python = "3.12"

[tasks.install]
description = "Install dependencies"
run = "pip install -r requirements.txt"

[tasks."install:dev"]
description = "Install dev dependencies"
run = "pip install -r requirements-dev.txt"

[tasks.test]
description = "Run pytest"
alias = ["t"]
run = "pytest tests/"

[tasks."test:cov"]
description = "Run tests with coverage"
run = "pytest --cov=src tests/"

[tasks.lint]
description = "Lint with ruff"
alias = ["l"]
run = "ruff check src/"

[tasks.format]
description = "Format with black"
alias = ["f"]
run = "black src/ tests/"

[tasks."format:check"]
description = "Check formatting"
run = "black --check src/ tests/"

[tasks."type-check"]
description = "Type check with mypy"
run = "mypy src/"

[tasks."ci"]
description = "Full CI checks"
depends = ["format:check", "lint", "type-check", "test"]
```

### Go

```toml
[tools]
go = "<verified-version>"

[tasks.build]
description = "Build binary"
alias = ["b"]
run = "go build -o bin/app ./cmd/app"

[tasks.test]
description = "Run tests"
alias = ["t"]
run = "go test ./..."

[tasks."test:verbose"]
description = "Run tests with verbose output"
run = "go test -v ./..."

[tasks."test:coverage"]
description = "Run tests with coverage"
run = "go test -coverprofile=coverage.out ./..."

[tasks.lint]
description = "Run golangci-lint"
alias = ["l"]
run = "golangci-lint run"

[tasks.fmt]
description = "Format code"
alias = ["f"]
run = "go fmt ./..."

[tasks.vet]
description = "Vet code"
run = "go vet ./..."

[tasks."ci"]
description = "Full CI checks"
depends = ["fmt", "vet", "lint", "test"]
```
