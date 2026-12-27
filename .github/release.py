#!/usr/bin/env python3
"""Tags the versions in CHANGELOG.md, and releases the newest when people would notice a change.

    release.py               tag and release; safe to run again
    release.py --dry-run     only say what it would do
    release.py --check BASE  fail unless the version is higher than the one on BASE
"""

import re
import subprocess
import sys

NAME = "Dotfiles"
REPO = "https://github.com/amitushx/dotfiles"


def run(*command):
    return subprocess.run(command, check=True, stdout=subprocess.PIPE, text=True).stdout.strip()


def versions(log):
    """The versions, newest first, with what people would notice in each. Developers' notes are left out."""
    entries = []
    for entry in re.split(r"^## ", log, flags=re.M)[1:]:
        heading, _, text = entry.partition("\n")
        if not re.fullmatch(r"\d+\.\d+\.\d+ - \d{4}-\d\d-\d\d", heading):
            sys.exit(f'Write the heading "{heading}" as "1.2.3 - 2027-01-31".')
        entries.append((heading.split()[0], re.split(r"^### For developers", text, flags=re.M)[0].strip()))
    numbers = [number(version) for version, _ in entries]
    if not numbers or numbers != sorted(set(numbers), reverse=True):
        sys.exit("The change log needs its versions newest first, each one once.")
    return entries


def number(version):
    return tuple(map(int, version.split(".")))


def log_at(commit):
    """The change log at a commit, or nothing from before there was one."""
    if not run("git", "ls-tree", commit, "--", "CHANGELOG.md"):
        return ""
    return run("git", "show", f"{commit}:CHANGELOG.md")


def check(base):
    with open("CHANGELOG.md") as file:
        newest = versions(file.read())[0][0]
    if run("git", "rev-parse", base) == run("git", "rev-parse", "HEAD"):
        return
    before = log_at(base)
    if before and number(newest) <= number(versions(before)[0][0]):
        sys.exit(f"Add a version to CHANGELOG.md: {newest} is already on main.")


def release(dry_run):
    def change(*command):
        if dry_run:
            print("Would run:", *command)
        else:
            run(*command)

    entries = versions(log_at("HEAD"))
    tagged = set(re.findall(r"refs/tags/v([\d.]+)$", run("git", "ls-remote", "--tags", "origin"), flags=re.M))
    missing = {version for version, _ in entries} - tagged
    # Each goes on the merge that brought it to main.
    commits = run("git", "rev-list", "--reverse", "--first-parent", "HEAD", "--", "CHANGELOG.md").split() if missing else []
    for commit in commits:
        for version in [version for version, _ in versions(log_at(commit)) if version in missing]:
            missing.remove(version)
            change("git", "tag", "--force", "-a", f"v{version}", "-m", f"{NAME} {version}", commit)
            change("git", "push", "origin", f"refs/tags/v{version}")

    released = run("gh", "release", "list", "--repo", REPO, "--exclude-drafts", "--limit", "1", "--json", "tagName", "--jq", ".[].tagName")
    last = number(released.removeprefix("v")) if released else (0, 0, 0)
    news = [(version, text) for version, text in entries if number(version) > last and text]
    if not news:
        print("No release: people would notice nothing new.")
        return
    newest = entries[0][0]
    notes = news[0][1] if len(news) == 1 else "\n\n".join(f"### {version}\n\n{text}" for version, text in news)
    notes += f"\n\n[Install]({REPO}#install) · [Change log]({REPO}/blob/v{newest}/CHANGELOG.md)\n"
    change("gh", "release", "create", f"v{newest}", "--repo", REPO, "--verify-tag", "--latest", "--title", f"{NAME} {newest}", "--notes", notes)


if sys.argv[1:2] == ["--check"] and len(sys.argv) == 3:
    check(sys.argv[2])
elif sys.argv[1:] in ([], ["--dry-run"]):
    release(dry_run=bool(sys.argv[1:]))
else:
    sys.exit(__doc__)
