# mise.toml Task Patterns and CI/CD Templates

## Common Task Patterns

### Documentation Management

```toml
[tasks."docs:build"]
description = "Build documentation"
run = "mkdocs build"

[tasks."docs:serve"]
description = "Serve documentation locally"
alias = ["docs"]
run = "mkdocs serve"

[tasks."docs:deploy"]
description = "Deploy documentation"
depends = ["docs:build"]
run = "mkdocs gh-deploy"

[tasks."docs:lint"]
description = "Lint markdown files"
run = "markdownlint-cli2 '**/*.md'"

[tasks."docs:links"]
description = "Check broken links"
run = "markdown-link-check docs/**/*.md"
```

### Database Tasks

```toml
[tasks."db:setup"]
description = "Setup database"
run = "createdb myapp_dev"

[tasks."db:migrate"]
description = "Run migrations"
depends = ["db:setup"]
run = "prisma migrate deploy"

[tasks."db:seed"]
description = "Seed database"
depends = ["db:migrate"]
run = "node scripts/seed.js"

[tasks."db:reset"]
description = "Reset database"
run = [
  "dropdb myapp_dev --if-exists",
  { task = "db:setup" },
  { task = "db:migrate" },
  { task = "db:seed" }
]

[tasks."db:studio"]
description = "Open database studio"
alias = ["db"]
run = "prisma studio"
```

### Docker Integration

```toml
[tasks."docker:build"]
description = "Build Docker image"
run = "docker build -t myapp:v1.0.0 ."

[tasks."docker:run"]
description = "Run Docker container"
depends = ["docker:build"]
run = "docker run -p 3000:3000 myapp:v1.0.0"

[tasks."docker:push"]
description = "Push to registry"
depends = ["docker:build"]
run = "docker push myapp:v1.0.0"

[tasks."compose:up"]
description = "Start services"
alias = ["up"]
run = "docker compose up -d"

[tasks."compose:down"]
description = "Stop services"
alias = ["down"]
run = "docker compose down"

[tasks."compose:logs"]
description = "View logs"
alias = ["logs"]
run = "docker compose logs -f"
```

### Release Tasks

```toml
[tasks."release:check"]
description = "Pre-release checks"
depends = ["ci", "docs:build"]

[tasks."release:version"]
description = "Bump version"
run = "npm version patch"

[tasks."release:build"]
description = "Build release artifacts"
depends = ["release:check"]
run = "npm run build"

[tasks."release:publish"]
description = "Publish release"
depends = ["release:build"]
run = "npm publish"

[tasks.release]
description = "Full release process"
run = [
  { task = "release:check" },
  { task = "release:version" },
  { task = "release:build" },
  { task = "release:publish" }
]
```

## CI/CD Templates

### GitHub Actions Integration

```toml
[tasks."ci"]
description = "Full CI pipeline"
depends = ["lint", "test", "build"]

[tasks."ci:fast"]
description = "Quick CI checks"
depends = ["lint", "test:unit"]

[tasks."ci:full"]
description = "Comprehensive CI"
depends = [
  "lint",
  "format:check",
  "type-check",
  "test",
  "build",
  "docs:build"
]
```

### Corresponding GitHub Actions

```yaml
# .github/workflows/ci.yml
name: CI
on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/checkout@v4
      - uses: jdx/mise-action@v2
        with:
          version: <verified-version>
      - name: Run CI
        run: mise run ci
        env:
          MISE_JOBS: 4
```

### Pre-commit Hooks

```toml
[tasks."pre-commit"]
description = "Pre-commit validation"
run = [{ task = "format" }, { task = "lint" }]

[tasks."pre-push"]
description = "Pre-push validation"
depends = ["test", "build"]
```

## Advanced Patterns

### Multi-Environment Tasks

```toml
[tasks."deploy:dev"]
description = "Deploy to development"
env = { ENVIRONMENT = "development" }
run = "terraform apply -var-file=dev.tfvars"

[tasks."deploy:staging"]
description = "Deploy to staging"
env = { ENVIRONMENT = "staging" }
run = "terraform apply -var-file=staging.tfvars"

[tasks."deploy:prod"]
description = "Deploy to production"
env = { ENVIRONMENT = "production" }
depends = ["ci"]
run = "terraform apply -var-file=prod.tfvars"
```

### Conditional Tasks

```toml
[tasks.setup]
description = "Project setup"
run = [
  "[ -f .env ] || cp .env.example .env",
  { task = "install" },
  { task = "db:setup" }
]
```

### Cleanup and Maintenance

```toml
[tasks.clean]
description = "Clean all artifacts"
run = [
  "rm -rf dist/ build/ .cache/",
  "rm -rf node_modules/.cache/",
  "find . -name '*.pyc' -delete"
]

[tasks."clean:deep"]
description = "Deep clean including dependencies"
run = [
  { task = "clean" },
  "rm -rf node_modules/",
  "rm -f package-lock.json"
]
```

## Best Practices Checklist

When creating mise.toml:

- ✅ Use `[settings]`, `[env]`, `[tools]`, `[tasks]` order
- ✅ Always include `description` for tasks
- ✅ Use `depends` for prerequisites and parallelism
- ✅ Use `run` for actual commands
- ✅ Create short aliases for frequent tasks
- ✅ Group related tasks with namespaces (`build:types`, `test:unit`)
- ✅ Prefix meta-tasks with `+` only when the repository already uses that convention
- ✅ Extract long scripts to separate files
- ✅ Use check/fix pairs for validation tasks

---
