#!/usr/bin/env bash
# One test case, run by install.sh as a normal user in a clean container.
# The checks are called by name, which ShellCheck can't follow:
# shellcheck disable=SC2329

set -uo pipefail

export DOTFILES_REPO=file:///repo.git
RAW=https://raw.githubusercontent.com/amitushx/dotfiles/main/.config/dotfiles/install.sh
PIPED="cat ~/install.sh | bash"
OUT=/tmp/out

git --git-dir=/repo.git show main:.config/dotfiles/install.sh >~/install.sh

fail() {
	echo "  FAILED: $1"
	echo "--- last output"
	cat "$OUT"
	exit 1
}

# expect "what it proves" command...
expect() {
	local what=$1
	shift
	"$@" >/tmp/expect 2>&1 || { cat /tmp/expect; fail "$what"; }
	echo "  ok  $what"
}

says() { grep -qF -- "$1" "$OUT"; }
lacks() { ! says "$1"; }
exits() { [[ $status -eq $1 ]]; }
dot() { git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" "$@"; }
snapshot() { find ~ \( -type f -o -type l \) -print0 | sort -z | xargs -0 sha1sum; }
unchanged() { diff /tmp/before <(snapshot); }

run() { bash ~/install.sh "$@" >"$OUT" 2>&1; status=$?; }

# Types the answers in a real terminal, the way curl | bash is used.
answer() {
	local answers=$1
	shift
	printf '%b' "$answers" | script -qec "$1" /dev/null >"$OUT"
	status=$?
}

# Stand-ins for end-4's dotfiles. general.lua and kitty.conf differ from ours.
add_end4() {
	mkdir -p ~/.config/quickshell/ii ~/.config/hypr/custom ~/.config/kitty
	echo "-- end-4" >~/.config/hypr/hyprland.lua
	echo >~/.config/hypr/custom/general.lua
	echo "# end-4" >~/.config/kitty/kitty.conf
}

files_match() { [[ -z $(dot status --short --untracked-files=no) ]]; }
home_is_clean() {
	local file
	for file in .github CHANGELOG.md CLAUDE.md LICENSE; do [[ ! -e ~/$file ]] || { echo "$file"; return 1; }; done
	[[ -f ~/.zshenv && -f ~/.config/dotfiles/install.sh ]]
}
backed_up() { [[ $(cat ~/.dotfiles-backup/*/.config/kitty/kitty.conf) == "# end-4" && $(find ~/.dotfiles-backup -type f | wc -l) -eq 2 ]]; }
uses_zsh() { [[ $(getent passwd tester) == */zsh ]]; }
zsh_starts() {
	script -qec "zsh -ic 'whence -w _zsh_highlight _zsh_autosuggest_start .autocomplete__main prompt_starship_precmd; alias dot; whence micro bat'" /dev/null >/tmp/zsh
	cat /tmp/zsh
	[[ $(grep -c ': function' /tmp/zsh) -ge 4 ]] && grep -q '^dot=' /tmp/zsh && grep -q '/micro' /tmp/zsh
}
fastfetch_loads() {
	local file
	for file in ~/.config/fastfetch/*.jsonc; do fastfetch --config "$file" --pipe || return 1; done
}
kitty_loads() {
	kitty +runpy 'import sys
from kitty.config import load_config
bad = []
load_config(sys.argv[-1], accumulate_bad_lines=bad)
print(bad)
sys.exit(1 if bad else 0)' ~/.config/kitty/kitty.conf
}

case_full() {
	add_end4
	answer 'y\ny\n' "$PIPED"
	expect "installs" exits 0
	expect "every file is in place" files_match
	expect "project files stay out of the home folder" home_is_clean
	expect "replaced files are backed up" backed_up
	expect "zsh is the default shell" uses_zsh
	expect "zsh starts with its plugins and prompt" zsh_starts
	expect "fastfetch loads its configs" fastfetch_loads
	expect "kitty loads its config" kitty_loads
	expect "the login theme is set" grep -qx "Current=pixie" /etc/sddm.conf.d/theme.conf
	expect "the login theme's files are there" test -f /usr/share/sddm/themes/pixie/Main.qml

	snapshot >/tmp/before
	run
	expect "a second run has nothing to do" says "Everything is already set up."
	expect "a second run changes nothing" unchanged

	echo "# mine" >>~/.zshenv
	run
	expect "uncommitted changes stop it" exits 1
	expect "and are listed" says "M .zshenv"
}

case_decline() {
	add_end4
	echo "# mine" >~/CLAUDE.md
	snapshot >/tmp/before
	run --dry-run
	expect "a dry run works" exits 0
	expect "it lists what it would back up" says ".config/kitty/kitty.conf"
	expect "your own CLAUDE.md isn't in the plan" lacks "CLAUDE.md"
	expect "a dry run changes nothing" unchanged
	answer 'n\n' "$PIPED"
	expect "saying no stops it" exits 1
	expect "saying no changes nothing" unchanged
	setsid -w bash ~/install.sh </dev/null >"$OUT" 2>&1
	expect "without a terminal it doesn't go ahead" says "This needs a terminal"
	expect "and changes nothing" unchanged
}

case_failure() {
	add_end4
	echo "# mine" >~/CLAUDE.md
	git config --global url.file:///nowhere/.insteadOf https://github.com/ohmyzsh/
	answer 'y\n' "$PIPED"
	expect "a failed step is reported" says "✗ Oh My ZSH"
	expect "and fails the script" test "$status" -ne 0
	rm ~/.gitconfig
	answer 'y\nn\n' "$PIPED"
	expect "running it again finishes" exits 0
	expect "every file is in place" files_match
	expect "the backup is kept" backed_up
	expect "your own CLAUDE.md is left alone" grep -qx "# mine" ~/CLAUDE.md
	expect "saying no skips the login theme" test ! -e /etc/sddm.conf.d/theme.conf
}

case_stops() {
	run
	expect "stops without end-4's dotfiles" says "Install end-4's dotfiles first"
	add_end4
	sudo bash ~/install.sh 2>&1 | cat >"$OUT"
	expect "stops as root" says "not as root"
	mv ~/.config/kitty ~/elsewhere
	ln -s ~/elsewhere ~/.config/kitty
	snapshot >/tmp/before
	run --dry-run
	expect "stops at a linked folder" says "is a link to another folder"
	expect "and changes nothing" unchanged
}

case_live() {
	unset DOTFILES_REPO
	add_end4
	answer 'y\nn\n' "curl -fsSL $RAW | bash"
	expect "the public command installs" exits 0
	expect "every file is in place" files_match
	expect "zsh starts with its plugins and prompt" zsh_starts
}

"case_$1"
