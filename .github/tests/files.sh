#!/usr/bin/env bash
# Lints the scripts, checks the configs for mistakes and looks for secrets.
# Needs Docker, zsh, Lua, Python and jq. Runs every check, then says which failed.
# The checks are called by name, which ShellCheck can't follow:
# shellcheck disable=SC2329

set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1

SHELLCHECK=koalaman/shellcheck@sha256:58f379f5dc85dd049c9795f66706745f7cf9c8638f5149f4a5b87c0d42de4149  # v0.12.0
ACTIONLINT=rhysd/actionlint@sha256:b1934ee5f1c509618f2508e6eb47ee0d3520686341fec936f3b79331f9315667     # 1.7.12
GITLEAKS=ghcr.io/gitleaks/gitleaks@sha256:c00b6bd0aeb3071cbcb79009cb16a60dd9e0a7c60e2be9ab65d25e6bc8abbb7f # v8.30.1

failed=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

check() {
	local name=$1
	shift
	if "$@" >"$tmp/log" 2>&1 </dev/null; then
		echo "✓ $name"
	else
		echo "✗ $name"
		sed 's/^/    /' "$tmp/log"
		failed=1
	fi
}

# The main branch, on GitHub or here.
base() { git rev-parse -q --verify origin/main || git rev-parse -q --verify main; }

# Runs a command on each tracked file that matches, and fails if none does.
each() {
	local pattern=$1 file files status=0
	shift
	mapfile -t files < <(git ls-files "$pattern")
	[[ ${#files[@]} -gt 0 ]] || { echo "No files match $pattern"; return 1; }
	for file in "${files[@]}"; do "$@" "$file" || status=1; done
	return "$status"
}

shell_scripts() {
	local files
	mapfile -t files < <(git ls-files '*.sh')
	docker run --rm -v "$PWD:/repo:ro" -w /repo "$SHELLCHECK" "${files[@]}"
}

workflows() {
	local files
	mapfile -t files < <(git ls-files '.github/workflows/*.yml')
	docker run --rm -v "$PWD:/repo:ro" -w /repo "$ACTIONLINT" -no-color "${files[@]}"
}

python_syntax() { python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$1"; }

# Links in the docs to files that aren't here.
links() {
	local file link status=0
	while IFS= read -r file; do
		while IFS= read -r link; do
			[[ -e $(dirname "$file")/$link ]] || { echo "$file: $link"; status=1; }
		done < <(grep -oP '(\]\(|href="|src=")\K[^)"#]+' "$file" | grep -v '^https:')
	done < <(git ls-files '*.md')
	return "$status"
}

change_log() { python3 .github/release.py --check "$(base)"; }

packages() {
	local list=.config/dotfiles/packages.txt
	diff <(grep -v '^#' "$list") <(grep -v '^#' "$list" | sort -u) && ! grep -v '^#' "$list" | grep -vE '^[a-z0-9@._+-]+$'
}

secrets_in_files() {
	mkdir "$tmp/files"
	git ls-files -z | xargs -0 cp --parents -t "$tmp/files"
	docker run --rm -v "$tmp/files:/repo:ro" "$GITLEAKS" dir /repo --redact --no-banner --no-color --verbose
}

# Also catches a secret that one commit adds and a later one removes.
secrets_in_commits() {
	git log -p "$(base)..HEAD" >"$tmp/commits" || return 1
	docker run --rm -i "$GITLEAKS" stdin --redact --no-banner --no-color --verbose <"$tmp/commits"
}

check "Shell scripts" shell_scripts
check "Workflows" workflows
check "zsh" each '*.zsh*' zsh -n
check "Lua" each '*.lua' luac -p
check "Python" each '*.py' python_syntax
check "Links" links
check "Change log" change_log
check "JSON" each '*.json' jq empty
check "git config" git config --file .config/git/config --list
check "Package list" packages
check "Secrets in files" secrets_in_files
check "Secrets in new commits" secrets_in_commits

exit "$failed"
