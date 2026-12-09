---
name: human-review
description: Serve a mobile-first local web UI so a human can review code changes ranked by highest risk and impact first. Copies a bundled static HTML viewer and writes only JSON metadata plus raw git diff files, with no Python or build step. Use when the user asks for a local review UI, a risk-ranked review page, or a Tailnet review link.
---

# How to open a human review UI

Serve a local web page that ranks changed files by risk and impact first and summarizes why each file is required.

Never write or edit HTML. Copy the bundled viewer at `assets/index.html` verbatim, export raw diffs with `git`, and write one `review.json` manifest.

## Prepare the review directory

Create a scratch directory outside the target repository so the repository stays clean.

```sh
OUT="/tmp/human-review-<repo-name>"
rm -rf "$OUT"
mkdir -p "$OUT/diffs"
cp "<skill-dir>/assets/index.html" "$OUT/index.html"
```

Replace `<skill-dir>` with the folder that contains this `SKILL.md`.

## Export each changed file

Rank every changed file from highest combined risk and impact to lowest. Put security boundaries, state machines, and public interfaces first. Put tests and documentation last.

For each ranked file, export its unified diff to `$OUT/diffs/<rank>.diff`.

For tracked changes compared against a base ref (such as `main`):

```sh
git diff main...HEAD -- path/to/file > "$OUT/diffs/1.diff"
```

For an untracked new file, write the whole file instead and reference it with `content_file`:

```sh
mkdir -p "$OUT/files"
cp path/to/new_file "$OUT/files/1.txt"
```

Do not copy source code into JSON. Let `index.html` fetch the raw diff or file directly.

## Write `review.json`

Write `$OUT/review.json` using the fields in [the manifest schema](references/schema.md).

Every file entry needs:

- `rank`, `path`, `risk` (`Critical`, `High`, `Medium`, or `Low`), and `impact` (`High`, `Medium`, or `Low`).
- `why`: one or two plain sentences explaining why the file is required.
- `risk_rationale`: what breaks if this file has a bug.
- `focus`: two to five concrete items the reviewer should check.
- `diff_file` (relative path such as `"diffs/1.diff"`) or `content_file` (relative path such as `"files/1.txt"`).

For multi-file changes, include an `overview` object (`layers`, `edges`, and optional `flows`) in `review.json` so the reviewer starts on an interactive architecture and file-relationship diagram where tapping any node toggles its flow highlight and tapping its `view diff →` link jumps straight to its diff (and tapping the Overview/Diff button or pressing `o` swaps back).

## Serve the UI

Run `scripts/serve.sh` in the background. It binds `127.0.0.1` by default and prefers `busybox httpd` with no Python dependency.

For local browser review:

```sh
sh "<skill-dir>/scripts/serve.sh" --port 8765 "$OUT"
```

If the user reviews from a phone or another device on Tailscale, pass `--tailnet`. The script binds the Tailscale IPv4 address only and never binds `0.0.0.0`.

```sh
sh "<skill-dir>/scripts/serve.sh" --tailnet --port 8765 "$OUT"
```

Verify that the page responds with HTTP 200, then reply to the user with:

- The review URL (and the Tailscale MagicDNS URL when `--tailnet` is used).
- The risk-ranked file list with a one-sentence summary of why each file is required.

## Refresh after fixes

To update the review UI after new commits, re-export the changed diffs and overwrite `$OUT/review.json`. Keep the same server running. The viewer fetches JSON and diffs with `cache: "no-store"`, so the user only refreshes the browser.
