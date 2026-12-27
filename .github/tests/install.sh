#!/usr/bin/env bash
# Tests the install script in clean Arch containers, side by side.
#
#   install.sh        the last commit here
#   install.sh live   the public command in the README, from GitHub

set -euo pipefail
cd "$(dirname "$0")/../.."

RAW=https://raw.githubusercontent.com/amitushx/dotfiles/main/.config/dotfiles/install.sh

cases=(full decline failure stops)
if [[ ${1:-} == live ]]; then
	cases=(live)
	# GitHub serves the old script for a few minutes after a merge. Compare with
	# main as it is now, since another merge may have landed in the meantime.
	for _ in {1..30}; do
		git fetch --quiet origin main
		if [[ $(curl -fsSL "$RAW" | git hash-object --stdin) == $(git rev-parse FETCH_HEAD:.config/dotfiles/install.sh) ]]; then
			fresh=1
			break
		fi
		sleep 15
	done
	[[ -n ${fresh:-} ]] || { echo "GitHub still serves an older install script than the one on main."; exit 1; }
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

git clone --quiet --bare --depth 1 "file://$PWD" "$tmp/repo.git"
# A commit of its own, since the clone above has its history cut off.
commit=$(git -C "$tmp/repo.git" -c user.name=test -c user.email=test@localhost commit-tree -m test "HEAD^{tree}")
git -C "$tmp/repo.git" update-ref refs/heads/main "$commit"
git -C "$tmp/repo.git" symbolic-ref HEAD refs/heads/main
git -C "$tmp/repo.git" config uploadpack.allowFilter true
git -C "$tmp/repo.git" config uploadpack.allowAnySHA1InWant true
chmod -R a+rX "$tmp"

echo "Preparing a clean Arch system"
docker build --quiet --pull --no-cache --tag dotfiles-test - <<'DOCKERFILE'
FROM archlinux:latest
RUN pacman -Syu --noconfirm --needed git sudo sddm diffutils \
 && useradd -m -s /bin/bash tester \
 && echo 'tester ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/tester \
 && git config --system safe.directory '*'
DOCKERFILE

pids=()
for name in "${cases[@]}"; do
	docker run --rm -v "$tmp/repo.git:/repo.git:ro" -v "$PWD/.github/tests:/tests:ro" \
		dotfiles-test su - tester -c "bash /tests/install-cases.sh $name" >"$tmp/$name.log" 2>&1 &
	pids+=($!)
done

failed=0
for i in "${!cases[@]}"; do
	if wait "${pids[$i]}"; then
		echo "✓ ${cases[$i]}"
		grep '^  ok' "$tmp/${cases[$i]}.log" || true
	else
		echo "✗ ${cases[$i]}"
		tr -d '\r' <"$tmp/${cases[$i]}.log"
		failed=1
	fi
done
exit "$failed"
