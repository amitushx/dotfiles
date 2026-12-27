# Amit's dotfiles

My zsh, Hyprland, kitty, micro, fastfetch and git settings, on top of [CachyOS](https://cachyos.org) with Hyprland and [end-4's dotfiles](https://github.com/end-4/dots-hyprland). Install those two first.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/amitushx/dotfiles/main/.config/dotfiles/install.sh | bash
```

It shows what it will do and asks before changing anything. Files it replaces are moved to `~/.dotfiles-backup`, and running it again skips what's done. The [pixie](https://github.com/xCaptaiN09/pixie-sddm) login theme is asked about separately.

To see the plan and change nothing, end the command with `| bash -s -- --dry-run`.

> [!NOTE]
> `.config/git/config` has my name and email, and `.config/hypr/monitors.lua` my monitors. Change them if you're not me.

## Everyday use

The files live in their normal places in the home folder, tracked by a bare repository in `~/.dotfiles`. `dot` is `git` for it:

```bash
dot switch -c bigger-font
dot add ~/.config/kitty/kitty.conf
dot commit -m "Bigger font"
dot push -u origin bigger-font
```

`main` is protected, so changes reach it through a pull request.

Pushing needs an [SSH key on GitHub](https://github.com/settings/keys):

```bash
ssh-keygen -t ed25519
cat ~/.ssh/id_ed25519.pub
```
