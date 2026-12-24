#!/bin/bash
#
# Builds the tree the Claude plugin directory serves and checks it: nothing the
# directory refuses, nothing the plugin needs left behind. Then checks --commit in
# a throwaway clone, since that is what the release workflow pushes.

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

failures=0
check() {
  local message="$1"
  shift
  if "$@"; then
    echo "PASS: $message"
  else
    echo "FAIL: $message" >&2
    failures=$((failures + 1))
  fi
}

tree="$work/tree"
if ! bash "$REPO_ROOT/scripts/build-claude-directory.sh" "$tree" >/dev/null; then
  echo "FAIL: build-claude-directory.sh did not build the tree" >&2
  exit 1
fi

# The top level is spelled out, so shipping something new is a decision.
expected=".claude-plugin .mcp.json LICENSE QUICKSTART.md README.md agents commands hooks references skills"
actual="$(cd "$tree" && find . -mindepth 1 -maxdepth 1 | sed 's|^\./||' | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
check "the tree holds only what the plugin needs at run time" [ "$actual" = "$expected" ]

for dir in agents commands references skills; do
  check "$dir/ ships unchanged" diff -r -x .DS_Store "$REPO_ROOT/$dir" "$tree/$dir"
done
check "hooks.json ships unchanged" cmp -s "$REPO_ROOT/hooks/hooks.json" "$tree/hooks/hooks.json"
check ".mcp.json ships unchanged" cmp -s "$REPO_ROOT/.mcp.json" "$tree/.mcp.json"

for guard in deny-destructive deny-destructive-api; do
  check "$guard.sh ships executable" [ -x "$tree/hooks/$guard.sh" ]
  check "$guard.ps1 ships" [ -f "$tree/hooks/$guard.ps1" ]
done

no_images() {
  [ -z "$(find "$tree" -type f | grep -iE '\.(png|jpe?g|gif|svg|webp|ico|woff2?|ttf|otf)$')" ]
}
check "the tree holds no image or font" no_images

check "the manifest differs from main only by its icon" /usr/bin/python3 - "$REPO_ROOT" "$tree" <<'PY'
import json, sys
main, built = (json.load(open(f"{root}/.claude-plugin/plugin.json")) for root in sys.argv[1:])
main.pop("icon", None)
sys.exit(main != built)
PY

check "every relative link in the README and the quickstart resolves" /usr/bin/python3 - "$tree" <<'PY'
import os, re, sys
broken = [(name, link) for name in ("README.md", "QUICKSTART.md")
          for link in re.findall(r"\]\(([^)#\s]+)", open(f"{sys.argv[1]}/{name}", encoding="utf-8").read())
          if not re.match(r"[a-z]+:", link) and not os.path.exists(os.path.join(sys.argv[1], link))]
print(*broken, sep="\n", end="\n" if broken else "", file=sys.stderr)
sys.exit(bool(broken))
PY

refuses_non_empty() {
  ! bash "$REPO_ROOT/scripts/build-claude-directory.sh" "$tree" >/dev/null 2>&1 &&
    [ -f "$tree/LICENSE" ]
}
check "a folder that is not empty is refused and left alone" refuses_non_empty

# --commit, in a repository made from the working tree so uncommitted edits to the
# script are what gets tested.
repo="$work/repo"
mkdir "$repo"
(cd "$REPO_ROOT" && git ls-files -co --exclude-standard | while IFS= read -r f; do [ ! -f "$f" ] || printf '%s\n' "$f"; done | tar -cf - -T -) | tar -xf - -C "$repo"
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
cd "$repo" || exit 1
git init -q . && git add -A && git -c commit.gpgsign=false commit -qm main
main_commit="$(git rev-parse HEAD)"

check "--commit creates the branch" bash scripts/build-claude-directory.sh --commit
first="$(git rev-parse -q --verify refs/heads/claude-directory)"
check "the checkout is untouched" [ -z "$(git status --porcelain)" ]
check "the current branch did not move" [ "$(git rev-parse HEAD)" = "$main_commit" ]
check "the guards are committed executable" \
  [ "$(git ls-tree claude-directory hooks/ | grep -c '^100755 .*\.sh$')" = 2 ]

bash scripts/build-claude-directory.sh --commit >/dev/null
check "an unchanged tree adds no commit" [ "$(git rev-parse claude-directory)" = "$first" ]

echo "Extra line." >> references/qql.md
refuses_dirty() { ! bash scripts/build-claude-directory.sh --commit >/dev/null 2>&1; }
check "uncommitted changes are refused" refuses_dirty

git -c commit.gpgsign=false commit -qam change
bash scripts/build-claude-directory.sh --commit >/dev/null
check "a changed tree is added on top of the last build" \
  [ "$(git rev-parse claude-directory^)" = "$first" ]

set_version() {
  sed -i.bak -E "s/(\"version\": \")[^\"]+/\\1$1/" .claude-plugin/plugin.json && rm .claude-plugin/plugin.json.bak
  git -c commit.gpgsign=false commit -qam "$1"
}
set_version 9.10.0
check "a newer version is added" bash scripts/build-claude-directory.sh --commit
newest="$(git rev-parse claude-directory)"
# 9.9.0 sorts after 9.10.0 as text, so this also catches a string comparison.
set_version 9.9.0
refuses_older() {
  ! bash scripts/build-claude-directory.sh --commit >/dev/null 2>&1 &&
    [ "$(git rev-parse claude-directory)" = "$newest" ]
}
check "an older version is refused and the branch does not move" refuses_older

mkdir hooks/lib && echo 'exit 0' > hooks/lib/helper.py && git add hooks/lib
bash scripts/build-claude-directory.sh "$work/with-hook" >/dev/null
check "a new hook file ships, whatever its type or folder" [ -f "$work/with-hook/hooks/lib/helper.py" ]
check "the Codex and Cursor hook files stay out" \
  [ -z "$(find "$work/with-hook/hooks" -name 'hooks.*.json')" ]

# Every way a shell can spell the plugin root, and one the build cannot read: a
# hook it does not understand has to fail too, not pass unchecked.
refuses_hook() {
  rm -rf "$work/bad-hook"
  /usr/bin/python3 - "$1" <<'PY' || return 1
import json, sys
hooks = json.load(open("hooks/hooks.json"))
hooks["hooks"]["PreToolUse"][0]["hooks"][0]["command"] = sys.argv[1]
json.dump(hooks, open("hooks/hooks.json", "w"))
PY
  bash scripts/build-claude-directory.sh "$work/bad-hook" >/dev/null 2>"$work/bad-hook.err"
  local status=$?
  git checkout -q hooks/hooks.json
  [ "$status" -ne 0 ] && grep -q '^FAIL: hooks/hooks.json' "$work/bad-hook.err"
}
for command in \
  '"${CLAUDE_PLUGIN_ROOT}/scripts/guard.sh"' \
  '"${CLAUDE_PLUGIN_ROOT}"/scripts/guard.sh' \
  '${CLAUDE_PLUGIN_ROOT:-.}/scripts/guard.sh' \
  '$CLAUDE_PLUGIN_ROOT/scripts/guard.sh' \
  'cd "$CLAUDE_PLUGIN_ROOT" && scripts/guard.sh'; do
  check "a hook that runs a file that does not ship fails the build: $command" refuses_hook "$command"
done

cp "$REPO_ROOT/assets/logo.png" skills/logo.png && git add skills/logo.png
refuses_image() { ! bash scripts/build-claude-directory.sh "$work/with-image" >/dev/null 2>&1; }
check "an image inside a shipped folder fails the build" refuses_image

# The release job's own shell step, taken from the workflow so the two cannot
# drift, run in a shallow checkout of a tag against a local remote.
git reset -q --hard "$main_commit" && git branch -q -D claude-directory && git tag v1
sed -n '/name: Rebuild and push the claude-directory branch/,$p' "$REPO_ROOT/.github/workflows/release.yml" |
  sed '1,/run: |/d' | sed 's/^          //' > "$work/step.sh"
check "the release step was found in the workflow" grep -q '^git push origin claude-directory$' "$work/step.sh"
git clone -q --bare "$repo" "$work/remote.git"
run_step() {
  rm -rf "$work/job"
  git -c advice.detachedHead=false clone -q --depth=1 --branch v1 "file://$work/remote.git" "$work/job" &&
    (cd "$work/job" && bash -e "$work/step.sh") >/dev/null 2>&1
}
remote_branch() { git -C "$work/remote.git" rev-parse -q --verify refs/heads/claude-directory; }

# ls-remote matches a bare name against the end of every ref.
git -C "$work/remote.git" branch someone/claude-directory "$main_commit"
check "the release step creates the branch, whatever other branches are called" run_step
published="$(remote_branch)"
check "the created branch reaches the remote" [ -n "$published" ]
check "running the release step again succeeds" run_step
check "running it again adds no commit" [ "$(remote_branch)" = "$published" ]

if [ "$failures" -gt 0 ]; then
  echo "$failures Claude directory check(s) failed." >&2
  exit 1
fi
echo "All Claude directory tests passed."
