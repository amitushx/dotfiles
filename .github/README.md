<p align="center"><img src="docs/banner.png" width="1280" alt="dotfiles, drawn in colored dots. One command, and a new laptop feels like mine. Hyprland, zsh and kitty, in English and Hebrew."></p>

<p align="center"><b><a href="#install">Install</a></b> · <a href="#whats-inside">What’s inside</a> · <a href="#make-it-yours">Make it yours</a> · <a href="docs/how-it-works.md">How it works</a> · <a href="../CHANGELOG.md">What’s new</a></p>

My settings, on top of [CachyOS](https://cachyos.org) and [end-4’s Hyprland dotfiles](https://github.com/end-4/dots-hyprland).

## Install

With those two in place:

```bash
curl -fsSL https://raw.githubusercontent.com/amitushx/dotfiles/main/.config/dotfiles/install.sh | bash
```

It shows a plan and asks before changing anything. Files it replaces are backed up, and running it again is safe.

## What’s inside

| For | What you get |
| --- | --- |
| **Hyprland** | English and Hebrew with `Alt+Shift`, moving windows with `Super+Shift+1–9`, two monitors |
| **zsh** | Oh My ZSH, the Starship prompt, suggestions, completion and highlighting as you type |
| **kitty** | end-4’s look, opening zsh |
| **micro** | The Catppuccin Macchiato colors |
| **fastfetch** | Two layouts, one with room for a Pokémon |

## Make it yours

Fork it, then change the name in [`.config/git/config`](../.config/git/config) and the screens in [`.config/hypr/monitors.lua`](../.config/hypr/monitors.lua). To install from your fork, see [How it works](docs/how-it-works.md#using-a-fork).

## License

[MIT](../LICENSE). The kitty and fastfetch configs and the micro theme come from other projects, [listed with their licenses](licenses/README.md).
