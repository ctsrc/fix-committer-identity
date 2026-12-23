# fix-committer-identity

`fix-committer-identity.bash` rewrites the committer identity on commits in the current branch's history. It targets commits that were committed as `bob@blueberry` and were not authored by `bob@example.net`, and sets the committer to a new name and email. Author dates and commit dates are preserved.

The script uses `git filter-branch` and rewrites history, so read the warnings below before running it.

## Requirements

- Bash
- Git
- A clean working tree (no uncommitted changes)

## Configuration

The script reads three environment variables:

| Variable | Purpose | Default |
| --- | --- | --- |
| `NEW_NAME` | Committer name to set | `Bob Doe` |
| `NEW_EMAIL` | Committer email to set | `bob@example.net` |
| `OLD_COMMITTER_EMAIL` | Committer email to match | `bob@blueberry` |

If any variable is unset or empty, the script lists the values it will use and asks whether to continue with the defaults. Answering anything other than `y` or `Y` aborts with exit status 1.

## Usage

Run the script from inside the repository you want to fix:

```bash
./fix-committer-identity.bash
```

To override the defaults, set the variables first:

```bash
NEW_NAME="Jane Doe" NEW_EMAIL="jane@example.org" OLD_COMMITTER_EMAIL="jane@laptop" ./fix-committer-identity.bash
```

## What the script does

1. Checks that the working tree is clean and exits if it is not.
2. Creates a backup branch named `backup-before-committer-rewrite` at `HEAD`.
3. Runs `git filter-branch` on `HEAD`. A commit is rewritten only if its author email differs from `NEW_EMAIL` and its committer email equals `OLD_COMMITTER_EMAIL`.
4. Removes the `refs/original/` backup refs that `filter-branch` creates.

## Warnings

- **History is rewritten.** Every rewritten commit gets a new hash. Anyone who has the old history will need to reset or rebase onto the new history.
- **Force push is required** to update a remote. Coordinate with collaborators first.
- **Recovery:** if something goes wrong, restore the original state with `git reset --hard backup-before-committer-rewrite`.
- **The backup branch is not deleted.** Remove it yourself once you have verified the result with `git branch -D backup-before-committer-rewrite`.
- **Running the script twice** may not be harmless. After the first run, the matching commits already have the new committer, so a second run should change nothing. Check the result before running it again.

## Verifying the result

List committers and authors for the commits you expect to change:

```bash
git log --format='%h author=%ae committer=%ce'
```

Compare the author and commit dates against the backup branch to confirm they were not changed:

```bash
git log --format='%h %ad %cd' HEAD
git log --format='%h %ad %cd' backup-before-committer-rewrite
```

The hashes will differ, but the dates should match commit for commit.

## Limitations

- `git filter-branch` is deprecated in favor of `git filter-repo`. It still works, but it is slow on large repositories.
- The script only processes the current branch (`HEAD`).

## License

CC0 1.0 Universal.

<https://creativecommons.org/publicdomain/zero/1.0/>
