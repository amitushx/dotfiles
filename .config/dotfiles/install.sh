#!/usr/bin/env bash
# Sets up Amit's dotfiles on CachyOS (or Arch) with end-4's dotfiles.
# Shows a plan, asks once, and is safe to run again.
#
#   install.sh            show the plan, ask, install
#   install.sh --dry-run  show the plan and change nothing

set -euo pipefail

REPO=${DOTFILES_REPO:-https://github.com/amitushx/dotfiles.git}
BRANCH=${DOTFILES_BRANCH:-main}
PUSH_URL=git@github.com:amitushx/dotfiles.git

GIT_DIR_PATH=$HOME/.dotfiles
OMZ=$HOME/.oh-my-zsh
PLUGINS_DIR=$HOME/.config/zsh/plugins
BACKUP=$HOME/.dotfiles-backup/$(date +%F-%H%M%S)

# name, address, commit. zsh-autocomplete: newer commits break.
PLUGINS=(
	"zsh-autocomplete https://github.com/marlonrichert/zsh-autocomplete.git 20f6c34f20270084b21211428afb6d2534aae8e9"
	"zsh-autosuggestions https://github.com/zsh-users/zsh-autosuggestions.git 85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5"
	"zsh-syntax-highlighting https://github.com/zsh-users/zsh-syntax-highlighting.git e6683f20e5c38d3e5447f45845d04ddda75d0f23"
)

# About the repository rather than the laptop, so they stay out of the home folder.
PROJECT_FILES=(.github CHANGELOG.md CLAUDE.md LICENSE)

# The main branch is the Qt6 version. Its own install.sh picked Qt5 by mistake.
PIXIE_URL=https://github.com/xCaptaiN09/pixie-sddm.git
PIXIE_COMMIT=1e1a863761f742e8d509d569382b17c112e29fdc
PIXIE_DIR=/usr/share/sddm/themes/pixie
SDDM_CONF=/etc/sddm.conf.d/theme.conf

tmp=
current_step=

say() { printf '%s\n' "$@"; }
row() { printf '  %-10s %s\n' "$1" "$2"; }

die() {
	say "$@" >&2
	exit 1
}

finish() {
	local status=$?
	if [[ $status -ne 0 && -n $current_step ]]; then
		printf '\r  ✗ %s\n\n' "$current_step" >&2
		tail -n 15 "$tmp/log" >&2
		printf '\nStopped. Fix this and run it again; finished steps are skipped.\n' >&2
	fi
	[[ -z $tmp ]] || rm -rf "$tmp"
}

# Runs one step quietly. Its output is shown only if it fails.
step() {
	current_step=$1
	shift
	printf '  … %s' "$current_step"
	"$@" >"$tmp/log" 2>&1 </dev/null
	printf '\r  ✓ %s\n' "$current_step"
	current_step=
}

# The script itself may arrive on stdin (curl | bash), so ask the terminal.
ask() {
	local answer
	{ : </dev/tty; } 2>/dev/null || die "This needs a terminal to ask you first."
	printf '%s [y/N] ' "$1" >/dev/tty
	read -r answer </dev/tty || return 1
	[[ $answer == [yY] || $answer == [yY][eE][sS] ]]
}

plural() {
	if [[ $1 -eq 1 ]]; then echo "1 $2"; else echo "$1 $2s"; fi
}

join() {
	local out
	out=$(printf ', %s' "$@")
	echo "${out:2}"
}

dot() { git -C "$HOME" --git-dir="$git_dir" --work-tree="$HOME" "$@"; }

commit_of() { git -C "$1" rev-parse -q --verify HEAD 2>/dev/null || true; }

# --- What needs doing ---

check_system() {
	[[ $EUID -ne 0 ]] || die "Run this as yourself, not as root. It asks for your password when needed."
	command -v pacman >/dev/null || die "This needs CachyOS or Arch: pacman wasn't found."
	command -v git >/dev/null || die "Install git first: sudo pacman -S git"
	[[ -d $HOME/.config/quickshell/ii && -f $HOME/.config/hypr/hyprland.lua ]] ||
		die "Install end-4's dotfiles first: https://github.com/end-4/dots-hyprland"
}

get_dotfiles() {
	if [[ -e $GIT_DIR_PATH ]]; then
		git_dir=$GIT_DIR_PATH
		have_dotfiles=1
		dot rev-parse -q --verify HEAD >/dev/null 2>&1 || die "$GIT_DIR_PATH exists but isn't a working dotfiles repository."
		local changes
		changes=$(dot status --short --untracked-files=no)
		[[ -z $changes ]] || die "Your dotfiles have uncommitted changes. Commit or undo them first:" "$changes"
		return
	fi

	# Into a temporary folder until you agree. Old file versions, such as the
	# wallpapers, are left out and fetched only if asked for.
	have_dotfiles=
	git_dir=$tmp/dotfiles
	git clone --quiet --bare --single-branch --branch "$BRANCH" --filter=blob:none "$REPO" "$git_dir" ||
		die "Couldn't download the dotfiles from $REPO"
	mkdir -p "$git_dir/info"
	{ echo '/*' && printf '!/%s\n' "${PROJECT_FILES[@]}"; } >"$git_dir/info/sparse-checkout"
	dot config core.sparseCheckout true
	# Your own files with these names are left alone.
	dot config sparse.expectFilesOutsideOfPatterns true
	dot read-tree HEAD
	dot ls-files -z -- "${PROJECT_FILES[@]/#/:/}" | dot update-index -z --skip-worktree --stdin
}

# The files for the home folder, with any options for git ls-files.
home_files() { dot ls-files "$@" -- . "${PROJECT_FILES[@]/#/:!/}"; }

find_conflicts() {
	local meta path parent
	conflicts=()
	[[ -z $have_dotfiles ]] || return 0
	while IFS=$'\t' read -r -d '' meta path; do
		parent=$(dirname "$path")
		while [[ $parent != . ]]; do
			[[ ! -L $HOME/$parent ]] || die "$parent, in your home folder, is a link to another folder. Replace it with a real folder first."
			[[ ! -e $HOME/$parent || -d $HOME/$parent ]] || die "$parent, in your home folder, is a file, but a folder is needed there. Move it first."
			parent=$(dirname "$parent")
		done
		if [[ -L $HOME/$path || -d $HOME/$path ]]; then
			conflicts+=("$path")
		elif [[ -e $HOME/$path && $(git hash-object --no-filters "$HOME/$path") != "$(cut -d' ' -f2 <<<"$meta")" ]]; then
			conflicts+=("$path")
		fi
	done < <(home_files -sz)
}

find_missing() {
	local wanted entry name commit
	mapfile -t wanted < <(dot show HEAD:.config/dotfiles/packages.txt 2>/dev/null | grep -Ev '^[[:space:]]*(#|$)')
	[[ ${#wanted[@]} -gt 0 ]] || die "Couldn't read the package list. If your dotfiles are an older copy, update them first: dot pull"
	# pacman -T lists what isn't installed, and exits with an error if there is any.
	mapfile -t packages < <(pacman -T "${wanted[@]}" || true)

	plugins_todo=()
	for entry in "${PLUGINS[@]}"; do
		read -r name _ commit <<<"$entry"
		[[ $(commit_of "$PLUGINS_DIR/$name") == "$commit" ]] || plugins_todo+=("$entry")
	done

	user=$(id -un)
	login_shell=$(getent passwd "$user" | cut -d: -f7)

	todo=
	if [[ ${#packages[@]} -gt 0 || -z $have_dotfiles || ! -d $OMZ ||
		${#plugins_todo[@]} -gt 0 || $login_shell != */zsh ]]; then
		todo=1
	fi
}

show_plan() {
	local path names=() entry
	if [[ -z $todo ]]; then
		say "Everything is already set up."
		return
	fi
	say "This will:"
	if [[ ${#packages[@]} -gt 0 ]]; then
		row Install "$(plural ${#packages[@]} package): $(join "${packages[@]}")"
	fi
	if [[ -z $have_dotfiles ]]; then
		row Add "$(plural "$(home_files | wc -l)" dotfile)"
	fi
	if [[ ${#conflicts[@]} -gt 0 ]]; then
		row "Back up" "$(plural ${#conflicts[@]} file) to ~${BACKUP#"$HOME"}"
		for path in "${conflicts[@]}"; do row "" "$path"; done
	fi
	if [[ ! -d $OMZ ]]; then
		row Add "Oh My ZSH"
	fi
	if [[ ${#plugins_todo[@]} -gt 0 ]]; then
		for entry in "${plugins_todo[@]}"; do names+=("${entry%% *}"); done
		row Set "$(plural ${#names[@]} "zsh plugin"): $(join "${names[@]}")"
	fi
	if [[ $login_shell != */zsh ]]; then
		row Set "zsh as your default shell"
	fi
	say ""
}

# --- Doing it ---

install_packages() { sudo pacman -S --needed --noconfirm "${packages[@]}"; }

install_dotfiles() {
	local path
	for path in "${conflicts[@]}"; do
		mkdir -p "$BACKUP/$(dirname "$path")"
		mv "$HOME/$path" "$BACKUP/$path"
	done
	dot checkout -- .
	dot config status.showUntrackedFiles no
	dot config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
	dot config "branch.$BRANCH.remote" origin
	dot config "branch.$BRANCH.merge" "refs/heads/$BRANCH"
	dot update-ref "refs/remotes/origin/$BRANCH" HEAD
	dot remote set-url --push origin "$PUSH_URL"
	mv "$git_dir" "$GIT_DIR_PATH"
	git_dir=$GIT_DIR_PATH
}

install_omz() { git clone --quiet --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$OMZ"; }

install_plugins() {
	local entry name url commit dir
	for entry in "${plugins_todo[@]}"; do
		read -r name url commit <<<"$entry"
		dir=$PLUGINS_DIR/$name
		[[ -d $dir/.git ]] || git clone --quiet "$url" "$dir"
		git -C "$dir" cat-file -e "$commit^{commit}" 2>/dev/null || git -C "$dir" fetch --quiet origin
		git -C "$dir" checkout --quiet --detach "$commit"
	done
}

set_shell() { sudo usermod --shell "$(command -v zsh)" "$user"; }

# The theme SDDM ends up with: later files win, and /etc/sddm.conf wins over all.
sddm_theme() {
	local file
	for file in /etc/sddm.conf.d/* /etc/sddm.conf; do
		[[ -f $file ]] && sed -n 's/^[[:space:]]*Current[[:space:]]*=[[:space:]]*//p' "$file"
	done | tail -n 1
}

install_pixie() {
	sudo pacman -S --needed --noconfirm qt6-declarative qt6-svg
	git clone --quiet --branch main "$PIXIE_URL" "$tmp/pixie"
	git -C "$tmp/pixie" checkout --quiet --detach "$PIXIE_COMMIT"
	sudo mkdir -p "$PIXIE_DIR" "$(dirname "$SDDM_CONF")"
	(cd "$tmp/pixie" && sudo cp -r assets components LICENSE Main.qml metadata.desktop theme.conf "$PIXIE_DIR/")
	if [[ -f $SDDM_CONF ]]; then
		mkdir -p "$BACKUP"
		cp "$SDDM_CONF" "$BACKUP/sddm-theme.conf"
	fi
	printf '[Theme]\nCurrent=pixie\n' | sudo tee "$SDDM_CONF"
}

offer_pixie() {
	command -v sddm >/dev/null || return 0
	[[ $(sddm_theme) != pixie || ! -d $PIXIE_DIR ]] || return 0
	say ""
	ask "Install the pixie login theme too? It writes $SDDM_CONF." || return 0
	sudo -v
	step "Login theme" install_pixie
	[[ $(sddm_theme) == pixie ]] || say "    Another file in /etc/sddm.conf.d or /etc/sddm.conf still sets a different theme."
}

main() {
	local dry_run=
	case ${1:-} in
	"") ;;
	--dry-run) dry_run=1 ;;
	*) die "Usage: install.sh [--dry-run]" ;;
	esac

	say "Amit's dotfiles" ""
	check_system
	tmp=$(mktemp -d)
	trap finish EXIT
	trap 'exit 130' INT TERM

	get_dotfiles
	find_conflicts
	find_missing
	show_plan

	if [[ -n $dry_run ]]; then
		say "Dry run: nothing was changed."
		return
	fi

	if [[ -n $todo ]]; then
		ask "Nothing is deleted. Continue?" || die "Nothing was changed."
		say ""
		if [[ ${#packages[@]} -gt 0 || $login_shell != */zsh ]]; then sudo -v; fi
		[[ ${#packages[@]} -eq 0 ]] || step "Packages" install_packages
		[[ -n $have_dotfiles ]] || step "Dotfiles" install_dotfiles
		[[ -d $OMZ ]] || step "Oh My ZSH" install_omz
		[[ ${#plugins_todo[@]} -eq 0 ]] || step "zsh plugins" install_plugins
		[[ $login_shell == */zsh ]] || step "Default shell" set_shell
	fi

	offer_pixie

	[[ -n $todo ]] || return 0
	say ""
	if [[ $login_shell != */zsh ]]; then
		say "Done. Log out and back in to use zsh."
	else
		say "Done."
	fi
}

# On the last line, so a download cut short runs nothing.
main "$@"
