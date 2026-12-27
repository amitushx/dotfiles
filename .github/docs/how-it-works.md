# How it works

The files live in their normal places in the home folder. A bare Git repository in `~/.dotfiles` tracks them, so there are no links and no extra tool. Only files that differ from end-4’s are here.

The README, license and other project files stay out of the home folder. To see them, clone the repository somewhere else, or add a full worktree:

```bash
dot worktree add ~/Projects/dotfiles -b my-change
git -C ~/Projects/dotfiles sparse-checkout disable
```

## Everyday use

`dot` is `git` for that repository:

```bash
dot switch -c bigger-font
dot add ~/.config/kitty/kitty.conf
dot commit -m "Bigger font"
dot push -u origin bigger-font
```

`main` is protected, so changes reach it through a pull request. `dot status` hides files that aren’t tracked, so a new file needs `dot add`.

Pushing needs an [SSH key on GitHub](https://github.com/settings/keys):

```bash
ssh-keygen -t ed25519
cat ~/.ssh/id_ed25519.pub
```

## The install script

[`install.sh`](../../.config/dotfiles/install.sh) shows its plan and asks once. To see the plan and change nothing:

```bash
curl -fsSL https://raw.githubusercontent.com/amitushx/dotfiles/main/.config/dotfiles/install.sh | bash -s -- --dry-run
```

- **Packages** come from [`packages.txt`](../../.config/dotfiles/packages.txt). Only missing ones are installed.
- **Backups** go to `~/.dotfiles-backup`, in a folder named after the date and time. To restore a file, copy it back.
- **zsh plugins** are pinned to exact commits, since newer versions of zsh-autocomplete break. Oh My ZSH updates itself.
- **The download is small.** Old file versions, such as wallpapers, stay on GitHub until something needs them.
- **Running it again** skips what’s done. It doesn’t update the dotfiles: use `dot pull` for that.

### The login theme

The script asks separately about [pixie](https://github.com/xCaptaiN09/pixie-sddm), only if SDDM is installed. It copies the Qt6 version, since pixie’s own installer picked Qt5 by mistake. To see it without logging out:

```bash
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/pixie
```

To go back, delete `/etc/sddm.conf.d/theme.conf`. If you had one before, it’s in the backup folder as `sddm-theme.conf`.

## Using a fork

Change `REPO` and `PUSH_URL` at the top of `install.sh`, and `RAW` in the two install tests, to your fork’s addresses. The change log’s releases use `REPO` in [`release.py`](../release.py). Then use your fork’s address in the install command.

## Checks

| Check | When | What it does |
| --- | --- | --- |
| [`files.sh`](../tests/files.sh) | Pull requests and merges | Lints scripts, checks the configs for mistakes, looks for secrets |
| [`install.sh`](../tests/install.sh) | Pull requests, merges and Mondays | Installs in clean Arch containers |
| `install.sh live` | After a merge | Runs the public install command |
| [`release.py`](../release.py) | After the live check | Tags the version, and releases it when people would notice a change |

Both scripts also run locally, with Docker. The install test uses the last commit. Hyprland and the login screen need a real session, so they aren’t tested.

## The banner

[`banner.py`](banner.py) draws it. Run it again after changing the words or colors.
