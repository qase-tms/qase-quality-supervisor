#!/bin/bash
#
# Builds the tree the Claude plugin directory serves, from the full repository.
#
# The directory reviews every file it fetches. It refuses an update that adds an
# image the live version does not have, and it flags or refuses developer files
# such as the eval runner. So it tracks the claude-directory branch, which holds
# only what the plugin needs at run time. That branch is build output: nobody
# edits it by hand or merges it into main, and main keeps every file.
#
# Usage: build-claude-directory.sh [out-dir]   (defaults to dist/claude-directory)
#          Writes the tree and prints its path.
#        build-claude-directory.sh --commit [branch]   (defaults to claude-directory)
#          Commits the tree to that local branch, on top of what it already holds,
#          without touching the checkout. Pushes nothing.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

# An allowlist, so a new developer file stays out unless someone adds it here.
SHIPPED=(
  .claude-plugin/plugin.json
  .claude-plugin/marketplace.json
  .mcp.json
  LICENSE
  README.md
  QUICKSTART.md
  agents
  commands
  hooks
  ':!hooks/hooks.*.json' # the Codex and Cursor hook files
  references
  skills
)

build() {
  local out="$1" file images
  while IFS= read -r file; do
    mkdir -p "$out/$(dirname "$file")"
    cp -p "$file" "$out/$file"
  done < <(git ls-files -- "${SHIPPED[@]}")

  # A guard whose file is missing does not block the call it guards. So a hook that
  # names the plugin root in a way this cannot read fails the build as well.
  python3 - "$out" <<'PY'
import json, os, re, sys

out = sys.argv[1]
ROOT = "CLAUDE_PLUGIN_ROOT"
# $ROOT/path, ${ROOT}/path or ${ROOT:-default}/path, with the quotes taken out.
PATH = re.compile(r"\$(?:%s|\{%s[^}]*\})/([^\s;|&()<>]+)" % (ROOT, ROOT))

def strings(node):
    if isinstance(node, str):
        yield node
    elif isinstance(node, (list, dict)):
        for child in node.values() if isinstance(node, dict) else node:
            yield from strings(child)

with open(os.path.join(out, "hooks/hooks.json"), encoding="utf-8") as f:
    hooks = json.load(f)["hooks"]

problems = []
for text in strings(hooks):
    files = PATH.findall(re.sub(r"[\"']", "", text))
    if len(files) != text.count(ROOT):
        problems.append(f"cannot tell which file this runs: {text}")
    problems += [f"would not ship: {file}" for file in files
                 if not os.path.isfile(os.path.join(out, file))]
if problems:
    sys.exit("\n".join(["FAIL: hooks/hooks.json runs files that are not in the build:",
                        *sorted(set(problems))]))
PY

  python3 - "$out" <<'PY'
import os, re, sys

out = sys.argv[1]
MAIN = "https://github.com/qase-tms/qase-quality-supervisor/blob/main/"

def rewrite(path, change):
    path = os.path.join(out, path)
    with open(path, encoding="utf-8") as f:
        text = f.read()
    with open(path, "w", encoding="utf-8") as f:
        f.write(change(text))

# The icon file does not ship, so the manifest must not point at it. The listing
# keeps the icon it has: the directory reads this field only on first submission.
rewrite(".claude-plugin/plugin.json",
        lambda text: re.sub(r'^\s*"icon":.*\n', "", text, flags=re.M))

# Links to files that stay on main have to leave this tree.
def absolute_links(text):
    def link(match):
        target, anchor = match.group(1), match.group(2) or ""
        if re.match(r"[a-z]+:", target) or os.path.exists(os.path.join(out, target)):
            return match.group(0)
        return f"]({MAIN}{target}{anchor})"
    return re.sub(r"\]\(([^)#\s]+)(#[^)\s]*)?\)", link, text)

SOURCE = """## Source

This is the build the Claude plugin directory serves: only what the plugin needs
at run time. Development happens on the
[`main` branch](https://github.com/qase-tms/qase-quality-supervisor), which also holds
the tests, the changelog, the security review and the Codex, Cursor and OpenAI packaging.
"""

def readme(text):
    text, found = re.subn(r"## Repository layout\n\n```\n.*?\n```\n",
                          lambda _: SOURCE, text, flags=re.S)
    if found != 1:
        sys.exit('FAIL: README.md has no "## Repository layout" block to replace.')
    return absolute_links(text)

rewrite("README.md", readme)
rewrite("QUICKSTART.md", absolute_links)
PY

  images="$(cd "$out" && find . -type f | grep -iE '\.(png|jpe?g|gif|svg|webp|ico|bmp|avif|woff2?|ttf|otf|eot)$' || true)"
  if [ -n "$images" ]; then
    echo "FAIL: the Claude plugin directory refuses an update that adds images or fonts:" >&2
    echo "$images" >&2
    exit 1
  fi
}

if [ "${1:-}" != "--commit" ]; then
  # Start clean, so a file dropped from the plugin does not linger. Only the
  # default folder is ever emptied; a folder the caller names must be new.
  if [ $# -eq 0 ]; then
    out="dist/claude-directory"
    rm -rf "$out"
  else
    out="$1"
    if [ -e "$out" ] && [ -n "$(ls -A "$out")" ]; then
      echo "FAIL: $out is not empty." >&2
      exit 1
    fi
  fi
  mkdir -p "$out"
  build "$out"
  (cd "$out" && pwd)
  exit 0
fi

branch="${2:-claude-directory}"
if [ "$(git symbolic-ref -q HEAD || true)" = "refs/heads/$branch" ]; then
  echo "FAIL: $branch is checked out. Run this from main or from a release tag." >&2
  exit 1
fi
if ! git diff --quiet HEAD --; then
  echo "FAIL: uncommitted changes. The branch names the commit it was built from." >&2
  exit 1
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/tree"
build "$work/tree"

export GIT_INDEX_FILE="$work/index"
git --work-tree="$work/tree" add --all --force .
tree="$(git write-tree)"
unset GIT_INDEX_FILE

parent="$(git rev-parse -q --verify "refs/heads/$branch^{commit}" || true)"
if [ -n "$parent" ] && [ "$(git rev-parse "$parent^{tree}")" = "$tree" ]; then
  echo "$branch is already up to date"
  exit 0
fi

version_of() {
  git show "$1:.claude-plugin/plugin.json" |
    python3 -c 'import json, sys; print(json.load(sys.stdin)["version"])'
}
version="$(version_of HEAD)"

# Re-running an old release job, or tagging an old line late, must not take the
# listing back to an older version.
if [ -n "$parent" ]; then
  current="$(version_of "$parent")"
  python3 - "$version" "$current" <<'PY' || exit 1
import sys

def order(version):
    core, _, pre = version.partition("-")
    return ([int(n) for n in core.split(".")], not pre,
            [(0, int(p), "") if p.isdigit() else (1, 0, p) for p in pre.split(".")])

new, current = sys.argv[1:]
if order(new) < order(current):
    sys.exit(f"FAIL: the branch already holds {current}, which is newer than {new}.")
PY
fi

commit="$(git commit-tree "$tree" ${parent:+-p "$parent"} \
  -m "build: Quality Supervisor $version for the Claude plugin directory" \
  -m "Built by scripts/build-claude-directory.sh from $(git rev-parse HEAD).")"
git update-ref "refs/heads/$branch" "$commit" "$parent"
echo "$branch is now $(git rev-parse --short "$commit"), version $version"
