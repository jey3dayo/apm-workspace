# Core Workflow Patterns

## Core Workflows

### Feature Branch Development

Standard workflow for feature development with worktrees.

### Setup

```bash
# Main repository stays on default branch (main)
cd /path/to/repo
git status  # Should be clean

# Create worktree for new feature
git wt feature/user-authentication
cd .worktrees/user-authentication
```

### Development

```bash
# Work on feature
vim src/auth.ts
git add src/auth.ts
git commit -m "feat: add user authentication"

# Continue development
vim tests/auth.test.ts
git add tests/auth.test.ts
git commit -m "test: add authentication tests"
```

### Cleanup

After the PR is merged, plan and run the cleanup with the git-branch-cleanup skill.

### Parallel Feature Development

Working on multiple features simultaneously.

### Scenario

```bash
# Feature A: Primary work
git wt feature/api-endpoints
cd .worktrees/api-endpoints
# ... work on Feature A ...

# Feature B: Secondary work (while Feature A's tests run)
cd /path/to/repo
git wt feature/ui-components
cd .worktrees/ui-components
# ... work on Feature B ...

# Switch between features easily
cd /path/to/repo
git wt feature/api-endpoints
```

### Benefits

- No stashing required
- Each feature has its own `node_modules` (if needed)
- Independent test/build processes

### Hotfix Workflow

Quickly fix production issues without affecting current work.

### Scenario

```bash
# Current work (in progress, uncommitted changes)
cd .worktrees/feature-in-progress
git status  # Shows uncommitted changes

# Create hotfix worktree from production branch
cd /path/to/repo
git wt hotfix/critical-bug origin/production

# Work on hotfix
cd .worktrees/critical-bug
vim src/buggy-code.ts
git add src/buggy-code.ts
git commit -m "fix: resolve critical production bug"
git push origin hotfix/critical-bug

# Create PR, get it merged

# After the PR is merged, plan and run the cleanup with the git-branch-cleanup skill

# Resume original work (no stash/unstash needed)
cd .worktrees/feature-in-progress
# Continue working...
```

### PR Review Workflow

Review and test PRs without affecting your current work.

```bash
# Fetch PR branch
git fetch origin pull/123/head:pr-123

# Create worktree for PR review
git wt pr-123

# Test PR
cd .worktrees/pr-123
npm install
npm test
npm run build

# Leave review comments
```

Cleanup: `pull/<n>/head:pr-<n>` has no upstream, so git-branch-cleanup does not pick it up.

```bash
git worktree remove <absolute-worktree-path>
```

Deleting the branch is the user's call.
