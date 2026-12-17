# dotfiles

Personal configuration for my macOS development environment, managed with a **bare git repository** whose work tree is `$HOME`.

No symlinks, no extra tooling (Stow, chezmoi, ...). Files live at their real locations (`~/.zshrc`, `~/.config/starship/...`) and git tracks them in place.

## How it works

| Piece | Location | Role |
|---|---|---|
| Git dir (bare repo) | `~/.dotfiles` | Stores history and index only. Contains no working files. |
| Work tree | `~` (`$HOME`) | The real files used by each tool. |
| Entry point | `cnf` (shell function) | `git` pre-wired with the two paths above. |

Because the work tree is the whole home directory, two settings keep it safe:

- `status.showUntrackedFiles no` (set locally on the bare repo) so `cnf status` does not list everything in `$HOME`.
- A **whitelist** `~/.gitignore`: ignore everything, then explicitly allow what is tracked. A new tool's files are never added by accident.

## Install on a new machine

```zsh
# 1. Clone as a bare repo
git clone --bare <REPO_URL> "$HOME/.dotfiles"

# 2. Define the helper (also lives in ~/.zshrc after checkout)
cnf() { /usr/bin/git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" "$@"; }

# 3. Repo-local settings
cnf config --local status.showUntrackedFiles no
# A bare clone has no fetch refspec; without this, `cnf fetch` will not create origin/* branches
cnf config --local remote.origin.fetch "+refs/heads/*:refs/remotes/origin/*"
cnf fetch origin

# 4. Check out the files into $HOME
cnf checkout
```

If `checkout` stops with `The following untracked working tree files would be overwritten by checkout`, existing files collide with tracked ones. Git changes nothing in that case. Back them up and retry:

```zsh
mkdir -p ~/.dotfiles-backup
cnf checkout 2>&1 | grep -E '^\s+\S' | awk '{print $1}' | while read -r f; do
  mkdir -p "$HOME/.dotfiles-backup/$(dirname "$f")"
  mv "$HOME/$f" "$HOME/.dotfiles-backup/$f"
done
cnf checkout
```

Files that exist locally under a tracked directory but are **not** in the repo are left alone. Git tracks files, not directories.

> Never use `cnf checkout -f` or `cnf reset --hard` here: the work tree is `$HOME`, and both overwrite local files without asking.

## Daily usage

```zsh
cnf status                       # tracked changes only
cnf diff
cnf add ~/.config/<app>/config   # add file by file
cnf commit -m "feat(<app>): ..."
cnf push
```

### Update from the remote safely

```zsh
cnf fetch origin
cnf diff --name-status HEAD origin/main     # what will change

# untracked local files that the remote would overwrite
cnf ls-tree -r --name-only origin/main | while read -r f; do
  [ -e "$HOME/$f" ] && ! cnf ls-files --error-unmatch -- "$f" >/dev/null 2>&1 && echo "CONFLICT: $f"
done

cnf merge origin/main     # or: cnf pull
```

### Track a new tool

1. Add an allow rule to `~/.gitignore`, for example `!/.config/<app>/`. Parent directories must be un-ignored first, because git cannot re-include a file whose parent directory is ignored.
2. Dry run: `cnf add -n ~/.config/<app>`
3. Check for secrets (see below), then `cnf add` and commit.

## `.gitignore` strategy

Whitelist mode. In short:

- `/*` ignores everything in `$HOME`; `!/.config/`, `!/.claude/`, `!/neovim-distro/` and a few dotfiles are opened.
- Inside `~/.config` only named app directories are opened.
- Runtime data is excluded even inside tracked directories (`tmux/plugins`, lazygit state, Claude Code session data, ...).
- Safety net patterns apply at every depth: `.DS_Store`, `.env*`, `*.pem`, `*.key`, `auth.json`, `credentials*`, `*token*`, `hosts.yml`.

Debug rules with:

```zsh
cnf check-ignore -v <path>
cnf status --ignored
```

## Secrets

Nothing sensitive belongs in this repo. Before pushing:

```zsh
cnf grep -nIiE '(api[_-]?key|secret|token|bearer|password|sk-[A-Za-z0-9]{10,})' HEAD
```

If a secret was ever committed, rotating it is mandatory; removing the file does not remove it from history. Machine-specific ignores that should not be shared go in `~/.dotfiles/info/exclude`.

## Neovim distros

`~/neovim-distro/` keeps several independent configurations side by side, selected with `NVIM_APPNAME`:

| Distro | Notes |
|---|---|
| `lazyvim` | LazyVim-based, with custom plugin specs under `lua/plugins/` |
| `NvChad` | NvChad with `chadrc.lua` customisations |
| `simple-nvim` | Minimal single-file `init.lua` |

Plugins are installed under `~/.local/share/<appname>` and are **not** tracked; `lazy-lock.json` pins versions so a fresh machine reproduces the same set.

<!-- TODO: describe how NVIM_APPNAME maps to ~/neovim-distro (alias/function/symlink) -->

Example aliases:

```zsh
alias lv='NVIM_APPNAME=lazyvim nvim'
alias nc='NVIM_APPNAME=NvChad nvim'
```

## Notes

- Targeted at **macOS** (`.DS_Store` rules, Homebrew paths). Linux is untested.
- Folder-scanning git GUIs (for example Fork) cannot discover a bare repo with a separate work tree. Use the CLI or lazygit with the flags above.

## License
