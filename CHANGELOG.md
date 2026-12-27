# Change log

What changed for anyone using these dotfiles. Internal changes are under "For developers".

## 1.0.1 - 2026-12-27

### For developers

- The live check no longer fails when another merge lands while it waits.

## 1.0.0 - 2026-12-27

- One command installs everything: packages, dotfiles, Oh My ZSH and its plugins. It shows a plan, asks once, and backs up the files it replaces.
- The pixie login theme is optional, and asked about separately.
- The Hyprland keyboard, shortcuts and monitors, kitty and micro are included now, beside zsh, fastfetch and git.
- zsh is tidier: no unused theme or plugins, and nothing set up twice.
- The home folder gets only the configs. The README, license and other project files stay on GitHub.

### For developers

- Pull requests are checked, and the install is tested in clean Arch containers, also every Monday.
- Every change gets a version here. After a merge, it's tagged, and released when people would notice it.
- MIT license, with the borrowed files listed in `.github/licenses/`.
