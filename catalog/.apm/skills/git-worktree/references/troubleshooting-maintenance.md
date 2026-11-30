# Git Worktree Troubleshooting: Maintenance

## Performance Issues

### Issue: Slow Worktree Creation

#### Causes

- Large repository
- Slow disk I/O
- `wt.hook` running heavy operations

#### Diagnosis

```bash
# Time the operation
time git wt test

# Check configured hooks
git config --get-all wt.hook
```

#### Solutions

##### Optimize hooks

```bash
# Make hooks faster
# - Run npm install in background
# - Skip unnecessary operations
# - Cache dependencies

git config --unset-all wt.hook
git config --add wt.hook "npm install --prefer-offline"
```

### Issue: Excessive Disk Usage

#### Solutions

##### Share node_modules

```bash
# Create shared node_modules
mkdir -p .cache/node_modules
cd .cache
npm install

# Symlink in each worktree
cd /path/to/repo/.worktrees/feature-a
trash node_modules
ln -s ../../.cache/node_modules node_modules
```

## Git Internal Issues

### Issue: Corrupted Worktree Metadata

#### Symptom

```
fatal: not a git repository: '/path/to/repo/.git/worktrees/broken'
```

#### Solution

Manual cleanup is destructive and can discard uncommitted work in .worktrees/broken. Confirm the exact paths and get explicit user approval before running it.

```bash
# Repair worktree
git worktree repair .worktrees/broken

# If repair fails, manual cleanup
trash .git/worktrees/broken
trash .worktrees/broken

# Recreate if needed
git wt existing-branch
```

### Issue: Detached HEAD in Worktree

#### Diagnosis

```bash
cd .worktrees/feature-a
git status
# → HEAD detached at abc123
```

#### Solution

```bash
# Checkout branch
git checkout feature/feature-a

# Or create new branch from current state
git checkout -b feature/feature-a-recovered
```

### Issue: Upstream Tracking Lost

#### Solution

```bash
cd .worktrees/feature-a

# Set upstream
git branch --set-upstream-to=origin/feature/feature-a

# Or push with -u
git push -u origin feature/feature-a
```

#### Prevention

```bash
git config worktree.guessRemote true
```

## Diagnostic Tools

### Check Configuration

```bash
# Run diagnostic script
scripts/check-worktree-config.sh

# Manual checks
git config --list | grep ^wt\.
git config --show-origin wt.basedir
```

### List All Worktrees

```bash
# Simple list
git wt

# Detailed list
git worktree list -v

# Show hidden details
cat .git/worktrees/*/gitdir
```

### Verify Worktree Integrity

```bash
# Check all worktrees
for wt in .git/worktrees/*; do
  name=$(basename "$wt")
  echo "Checking $name..."

  # Check if directory exists
  gitdir=$(cat "$wt/gitdir")
  if [ ! -d "$gitdir" ]; then
    echo "  ERROR: Directory not found"
  else
    echo "  OK"
  fi
done
```

### Clean Up Stale Worktrees

```bash
# Prune stale metadata
git worktree prune -v

# Remove orphaned directories
find .worktrees -maxdepth 1 -type d | while read dir; do
  name=$(basename "$dir")
  if ! git wt | grep -q "$name"; then
    echo "Orphaned directory: $dir"
    # trash "$dir"  # Uncomment to remove
  fi
done
```

## Prevention Best Practices

### Always Use git wt Commands

```bash
# ✅ Correct
git wt feature/test
git wt -d feature/test

# ❌ Incorrect
mkdir .worktrees/test
trash .worktrees/test
```

### Regular Maintenance

```bash
# Weekly cleanup script
#!/bin/bash
# cleanup-worktrees.sh

echo "Pruning stale worktrees..."
git worktree prune -v

echo "Listing remaining worktrees..."
git wt

echo "Cleanup completed"
```

### Document worktree conventions

1. Always use `.worktrees/` as base directory
2. Use `git wt` commands only
3. Clean up worktrees after PR merge
4. Run `git worktree prune` regularly
5. Don't manually edit `.git/worktrees/`
