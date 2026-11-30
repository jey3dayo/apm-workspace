# Git Worktree Troubleshooting: Common Issues

## Common Issues

### Issue: Branch Already Checked Out

#### Symptom

```
fatal: 'feature/user-auth' is already checked out at '/path/to/repo/.worktrees/user-auth'
```

#### Solutions

##### Option 1: Switch to existing worktree

```bash
# List worktrees to find the existing one
git wt

# Switch to existing worktree
git wt feature/user-auth
# or
cd .worktrees/user-auth
```

##### Option 2: Remove existing worktree

```bash
# Remove the existing worktree
git wt -d feature/user-auth

# Create new worktree
git wt feature/user-auth
```

##### Option 3: Use different branch name

```bash
# Create with a different branch name
git wt feature/user-auth-v2
```

### Issue: Worktree Directory Deleted Manually

#### Symptom

```
# git wt shows worktree, but directory doesn't exist
fatal: '/path/to/repo/.worktrees/deleted' does not exist
```

#### Solution

```bash
# Prune stale worktree metadata
git worktree prune -v

# Verify cleanup
git wt
```

#### If prune doesn't work

Manual metadata deletion is destructive. Confirm the exact path and get explicit user approval before running it.

```bash
# Manual cleanup
trash .git/worktrees/deleted

# Verify
git wt
```

### Issue: Locked Worktree Cannot Be Removed

#### Symptom

```
fatal: 'feature/locked' is locked; reason: Long-running build
```

#### Solution

```bash
# Unlock worktree
git worktree unlock .worktrees/locked

# Remove worktree
git wt -d feature/locked
```

#### Force removal

Manual lock deletion is destructive. Confirm the exact path and get explicit user approval before running it.

```bash
# Remove lock file manually
trash .git/worktrees/locked/locked

# Remove worktree
git wt -d feature/locked
```

### Issue: Uncommitted Changes Prevent Removal

#### Symptom

```
error: Worktree contains uncommitted changes
fatal: Cannot remove worktree 'feature/work-in-progress'
```

#### Solutions

##### Option 1: Commit changes

```bash
cd .worktrees/work-in-progress
git add <対象ファイル>
git commit -m "save work in progress"
cd /path/to/repo
git wt -d work-in-progress
```

##### Option 2: Stash changes

stash は repo 共通で、`git wt -d` はブランチも削除する。`git stash pop` した変更は元のブランチではなく、そのとき居る checkout に入る。元のブランチへ戻したいときは Option 1 を使う。

```bash
cd .worktrees/work-in-progress
git stash push -m "WIP changes"
cd /path/to/repo
git wt -d work-in-progress

# Later, restore stash in the checkout that should receive the changes
git stash pop
```

##### Option 3: Force removal

```bash
git wt -D work-in-progress
```

#### Warning

`-D` はブランチも強制削除し、未マージのコミットを失う。対象ブランチと worktree パスを確認し、ユーザーの明示承認を得てから実行する。

### Issue: Configuration Not Recognized

#### Symptom

```
# Configuration set but not applied
git config wt.basedir
# → .worktrees

# But worktrees created in current directory
```

#### Diagnosis

```bash
# Check configuration origin
git config --show-origin wt.basedir

# Check all wt.* configurations
git config --list | grep ^wt\.

# Verify syntax
cat .git/config
```

#### Solutions

##### Fix scope

```bash
# Remove global config
git config --global --unset wt.basedir

# Set local config
git config --local wt.basedir ".worktrees"
```

##### Validate configuration

```bash
# Use diagnostic script
scripts/check-worktree-config.sh
```

### Issue: Shell Integration Not Working

#### Symptom

```bash
# Command not found
git wt
# → bash: git-wt: command not found

# Or git wt <branch> doesn't change directory
# → (no directory change)
```

#### Diagnosis

```bash
# Check if git-wt is installed
which git-wt

# Check if the git() wrapper is loaded
type git
```

#### Solutions

##### For git-wt command

```bash
# Check installation
mise list | grep git-wt

# Reinstall if needed
mise install go:github.com/k1LoW/git-wt@latest

# Verify PATH
echo $PATH | grep -o '[^:]*mise[^:]*'
```

##### For Zsh functions

Shell integration が無効なら `eval "$(git-wt --init zsh)"` が shell 設定に入っているか確認する。

##### Reload shell

```bash
exec zsh
```

### Issue: File Copying Not Working

#### Symptom

```bash
git wt feature/test --copy .env
# → .env file not copied to worktree
```

#### Diagnosis

```bash
# Check if source file exists
ls -la .env

# Check current directory
pwd

# Verify git-wt version
git wt --version
```

#### Solutions

##### Fix file path

```bash
# Use absolute path
git wt feature/test --copy /path/to/repo/.env

# Or use relative path from main repo
cd /path/to/repo
git wt feature/test --copy .env
```

##### Use configuration

```bash
# Set permanent copy files
git config --add wt.copy ".env"
git config --add wt.copy ".env.local"

# Create worktree (files copied automatically)
git wt feature/test
```

##### Manual copy as fallback

```bash
# Create worktree
git wt feature/test

# Copy files manually
cp .env .worktrees/test/.env
```

### Issue: Hooks Not Executing

#### Symptom

```bash
git config --get-all wt.hook
# expected setup command is missing
```

#### Diagnosis

```bash
git config --get-all wt.hook
git config --get-all wt.deletehook
```

#### Solutions

##### Add the hook command

```bash
git config --add wt.hook "npm install"
```

##### Verify hook execution

```bash
git config --add wt.hook "printf hook-ran > .git-wt-hook-check"
git wt test
rg -n "hook-ran" .git-wt-hook-check
```

### Issue: Worktree Path Conflicts

#### Symptom

```
fatal: '/path/to/repo/.worktrees/feature' already exists
```

#### Solutions

##### Option 1: Remove existing directory

```bash
# Check if directory is a worktree
git wt | grep feature

# If not a worktree: confirm the exact path and get explicit user approval before removing
trash .worktrees/feature

# Create worktree
git wt feature/new-feature
```

##### Option 2: Use a different worktree name

```bash
# Keep the branch name but choose a different worktree directory name
git wt -b feature/new-feature feature-v2
```

##### Option 3: Use a different base directory

```bash
git wt -b feature/new-feature feature-v2 --basedir .worktrees
```

#### Warning

worktree の実体を消す操作は、exact path を確認し、ユーザーの明示承認を得てから `trash` で行う。
