# Dotfiles

Amit's configs for CachyOS with end-4's Hyprland dotfiles, and a script that
installs them. `.github/docs/how-it-works.md` explains the parts.

# Working here

- `~/.dotfiles` is a bare repository whose files are live in the home folder.
  Work in the worktree, `~/Projects/dotfiles`, on a branch: switching branches
  in the home folder changes the running system.
- `.github/tests/files.sh` takes seconds. `.github/tests/install.sh` needs
  Docker, takes about three minutes and tests the last commit.
- Every change gets a version and an entry in `CHANGELOG.md`. CI checks it.
- Changes reach `main` through a pull request, with `files` and `install`
  green. Approval to commit doesn't cover merging: Amit merges.
- After a merge, update the home folder with `dot pull`, once `dot status` is
  clean. It changes live configs, so say what changes.
- Never put a `CLAUDE.md` in the home folder: it would load in every project
  under it. `PROJECT_FILES` in `install.sh` lists what stays out of there.

# Rules that must hold

- The install script asks before changing anything, never deletes, and backs up
  what it replaces. Running it again is safe.
- Only track files that differ from end-4's.
- No secrets, and no personal details beyond the name and GitHub's no-reply
  address in the git config.
- A file from another project is listed in `.github/licenses/README.md`.

# Decisions

- Bare repository: kept. Chosen over Stow and chezmoi, which add a tool without
  much gain for one laptop.
- Install script: the plan first, then one question. Chosen over asking at each
  step, and over no questions. The login theme asks separately.
- Checks: files, install, live and a weekly install. Chosen over leaving out the
  weekly run, and over checking only the files.
- Banner: the name in dots, in micro's colors. Chosen over keycaps with Hebrew
  letters, and over a terminal window.
- License: MIT, with the borrowed files under their own. Chosen over GPL-3.0 for
  everything.
- Releases: every version gets a tag, and a release only when people would
  notice. As in Overlap.
- The commented-out Pokémon line in `.zshrc` stays: it's the only thing that uses
  `config-pokemon.jsonc`.
- Old commits have big wallpapers. Rewriting the history was offered in December
  2026 and not taken up: the install script skips them instead. Never force-push.
