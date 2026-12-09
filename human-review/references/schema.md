# Review manifest schema (`review.json`)

`assets/index.html` fetches `./review.json` from the same directory on load.

## Top-level fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `title` | string | yes | Short heading shown in the navigation drawer. |
| `repo` | string | no | Repository name, such as `vtno/agentruntime`. |
| `branch` | string | no | Branch and short commit SHA. Also scopes `localStorage` review state. |
| `summary` | string | no | One-sentence overview of the change. |
| `checks` | array | no | Verification checks shown in the drawer and Overview page. Each item has `label` and `status` (`pass`, `fail`, or custom text such as `0 issues`). |
| `overview` | object | no | Optional architecture and relationship overview rendered on the Overview page (`layers`, `edges`, `flows`, and optional `summary`). When `overview.layers` is present, the viewer opens on Overview first and lets the reviewer swap between Overview and Diff (`o` key, topbar toggle, sidebar, or clicking any file node). |
| `files` | array | yes | Ordered list of changed files, highest risk and impact first. |

## Overview fields (`overview`)

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `summary` | string | no | Extended architectural summary (falls back to top-level `summary`). |
| `layers` | array | no | Ordered top-to-bottom bands of nodes (`{ "name": "...", "nodes": [...] }`). |
| `edges` | array | no | Directed relationships drawn as SVG arrows (`{ "from": "node-id", "to": "node-id", "label": "..." }`). |
| `flows` | array | no | Key runtime call flows (`{ "title": "...", "steps": ["..."] }`). |

Each node in `layers[].nodes` supports:

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | string | yes | Unique identifier referenced by `edges[].from` and `edges[].to`. |
| `label` | string | no | Display name (defaults to `file` or `id`). |
| `role` | string | no | Short one-line description of what the file or actor does. |
| `file` | string | no | Matching `files[].path`. Makes the node clickable to jump straight to that file's diff and applies its risk color. |
| `kind` | string | no | Tag shown on non-diff nodes (defaults to `"external"`, e.g. `"existing"` or `"caller"`). |

## File entry fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `rank` | number | yes | 1-based review order. |
| `path` | string | yes | Repository-relative file path. Used for syntax detection. |
| `risk` | string | yes | `Critical`, `High`, `Medium`, or `Low`. |
| `impact` | string | yes | `High`, `Medium`, or `Low`. |
| `score` | string | no | Optional priority label, such as `9.5/10`. |
| `status` | string | no | `added`, `modified`, or `deleted`. |
| `why` | string | yes | Plain explanation of why this file is required. |
| `risk_rationale` | string | no | What breaks if this file has a bug. |
| `focus` | array of strings | no | Specific checks for the human reviewer. |
| `diff_file` | string | conditional | Relative path to a unified diff file (preferred for tracked git changes). |
| `content_file` | string | conditional | Relative path to a raw source file (for untracked files or whole-file reading). |

Provide either `diff_file` or `content_file` on each file entry.

## Minimal example

```json
{
	"title": "pkg/auth.Store — Persistence layer",
	"repo": "vtno/agentruntime",
	"branch": "feat/auth-store (4c96766)",
	"summary": "File-backed auth store with atomic writes and live reload.",
	"checks": [
		{ "label": "golangci-lint", "status": "0 issues" },
		{ "label": "go test -race", "status": "pass" }
	],
	"files": [
		{
			"rank": 1,
			"path": "pkg/auth/store.go",
			"risk": "Critical",
			"impact": "High",
			"score": "9.5/10",
			"status": "added",
			"why": "Adds atomic 0600 persistence, cross-process flock, and live reload over Registry.",
			"risk_rationale": "Locking or reload bugs can lose updates or serve revoked tokens.",
			"focus": [
				"Verify temp-file cleanup on every error path.",
				"Verify reloadLocked fails closed on corrupt or missing files."
			],
			"diff_file": "diffs/1.diff"
		}
	]
}
```
