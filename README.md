# skills

Agent skills live in top-level folders. A loader finds each skill at `<name>/SKILL.md`.

| Skill | Notes |
| --- | --- |
| [`technical-writing`](technical-writing/SKILL.md) | Vendored from pstack. Layered writing standard. Applies `unslop`. |
| [`unslop`](unslop/SKILL.md) | Vendored from pstack. Cuts AI tells from writing. |
| [`code-review`](code-review/SKILL.md) | Vendored from mattpocock/skills. Reviews a diff on standards and spec. |
| [`implement`](implement/SKILL.md) | One plan step, a report-only review loop, and a human-review diff UI. |
| [`engineering-rules`](engineering-rules/SKILL.md) | Inner layer first, caller-defined interfaces, hand-written fakes. |
| [`human-review`](human-review/SKILL.md) | Mobile-first local web UI ranking changed files by risk and impact. |
| [`android-ui-automation`](android-ui-automation/SKILL.md) | Reliable Android UI automation via Phone MCP (`phone_state`/`phone_tap` loop, dialog handling, and app playbooks). |

Vendored skills, upstream commits, and licenses are recorded in [VENDORED.md](VENDORED.md). Do not edit those folders here. Re-sync them with [`scripts/sync-vendor.sh`](scripts/sync-vendor.sh). Optional `--pstack-ref` and `--mattpocock-ref` (or `PSTACK_REF` and `MATTPOCOCK_REF`) select upstream refs. Both default to `main`.
