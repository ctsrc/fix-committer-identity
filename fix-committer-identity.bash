#!/usr/bin/env bash
set -euo pipefail

NEW_NAME="Bob Doe"
NEW_EMAIL="bob@example.net"
OLD_COMMITTER_EMAIL="bob@blueberry"

# Refuse to run with uncommitted changes
if [ -n "$(git status --porcelain)" ]; then
  echo "Working tree is not clean. Commit or stash your changes first." >&2
  exit 1
fi

# Safety net: a branch pointing at the original history
git branch -f backup-before-committer-rewrite HEAD

# Rewrite committer only when:
#   - the author email is NOT bob@example.net, AND
#   - the current committer email IS bob@blueberry
# filter-branch preserves GIT_AUTHOR_DATE and GIT_COMMITTER_DATE by default.
git filter-branch -f --env-filter '
if [ "$GIT_AUTHOR_EMAIL" != "bob@example.net" ] && [ "$GIT_COMMITTER_EMAIL" = "bob@blueberry" ]; then
  export GIT_COMMITTER_NAME="Bob Doe"
  export GIT_COMMITTER_EMAIL="bob@example.net"
fi
' -- HEAD

# Remove the refs/original backup that filter-branch creates
git for-each-ref --format='%(refname)' refs/original/ | while read -r ref; do
  git update-ref -d "$ref"
done

echo "Done. Verify with: git log --format='%h | author: %an <%ae> | %ad | committer: %cn <%ce> | %cd'"
