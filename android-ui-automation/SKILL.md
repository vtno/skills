---
name: android-ui-automation
description: Drive Android UI through the phone MCP tools (phone_state, phone_tap, phone_type, phone_key, phone_swipe, phone_launch_app, phone_screenshot) without stale-index or cross-window mis-taps. Use when filling native app forms, handling dialogs or pickers, editing Google Calendar events, sending invites, or reading Android screens.
---

# Android UI automation via Phone MCP

Use the `phone` MCP server tools (invoked directly or via your client's MCP namespace, e.g. `tools.phone.<name>`).

| Tool | Purpose |
| --- | --- |
| `phone_state({raw?})` | Flattened, indexed accessibility tree plus `Foreground`, `Keyboard`, `Focused`, and `Screen(max bounds)` |
| `phone_tap({index})` or `{x, y}` | Tap a target; `index` resolves against the **most recent** `phone_state` dump |
| `phone_type({text, clear?, submit?})` | Type UTF-8 into the focused field; `clear: true` replaces existing text |
| `phone_key({key})` | System keys: `back`, `home`, `recents`, `enter`, `backspace`, `tab`, `notifications`, `lock` |
| `phone_swipe({direction \| startX..endX, durationMs?})` | Scroll by direction (uses cached screen size) or explicit coordinates |
| `phone_launch_app({package \| query, stopBeforeLaunch?})` | Bring an app to foreground (async; inspect state in a following call) |
| `phone_screenshot({savePath, includeImage: true})` | Visual capture; requires a vision-capable model |
| `phone_packages({filter?})` | List installed packages |
| `phone_open_url({url, package?})` | Open a URL |

## Core rule

**One action -> fresh `phone_state` -> verify the exact expected change -> next action.**

Never batch taps on different widgets. Never reuse an index or coordinate from an earlier dump or another window.

## How `phone_state` behaves

- **Ephemeral index cache:** Indices are renumbered `0..N` on every `phone_state` call, and `phone_tap({index})` looks up the cache from that last dump. Dump first whenever the screen may have changed.
- **Window frames vary:** `Screen(max bounds)` reflects the active window's extent, not a fixed device resolution. Full-screen activities, modal dialogs, pickers, and IME-shrunk windows occupy different regions and have separate node trees. Coordinates or indices from one window do not map onto another—this causes wrong rows or accounts to be tapped. Always take a fresh `phone_state` of the visible dialog and tap by `index`; avoid raw `{x, y}` coordinates inside dialogs.
- **Async UI updates:** The first `phone_state` immediately after a tap can still return the pre-update tree (for example, a date-picker header showing the previous day right after tapping a new day). If the expected change is missing, re-dump once in a separate call before assuming the tap failed. Never double-tap—a second tap can hit the newly rendered screen or toggle a control back off.
- **Stale `Foreground:` line:** `Foreground:` can lag or show a sub-activity name. Trust the node tree's resource IDs and text to identify the current screen.
- **On-screen keyboard:** `Keyboard: visible` shrinks and shifts scrollable lists and dialogs. Dismiss it with `phone_key({key: "back"})` or take a fresh `phone_state` after it opens; never tap list rows using indices from before the keyboard appeared.
- **Focused text field:** `Focused: EditText text="..."` shows what `phone_type` will modify. Tap the target `EditText`, verify `Focused` points to that field in the next dump, call `phone_type({text, clear: true})`, and verify the resulting text.

## Standard loop

1. Call `phone_state()` and read `Foreground`, `Keyboard`, `Focused`, `Screen`, and the relevant nodes (filter output when the tree is large).
2. Match the target by `resourceId` first, then exact text or content description; note its `index`.
3. Call `phone_tap({index})` alone.
4. In a new call, run `phone_state()` and confirm the expected screen, dialog, or field value. Stop here if the state does not match.
5. Plan the next action only after verification succeeds.

### Recovery

- **Unexpected window:** Call `phone_key({key: "back"})`, re-dump `phone_state()`, and resume from the real tree. System `back` is more reliable than in-app back icons.
- **App backgrounded:** Call `phone_launch_app({package})`, then call `phone_state()` in a following call.
- **Flaky discard/cancel dialogs:** Some confirm-discard dialogs dismiss themselves without discarding the draft. After one retry, stop fighting the dialog—edit the existing draft into the desired state and verify every field instead.

## Safety and privacy

- **Lock screen:** Phone MCP tools cannot unlock a device. If the device is locked or on the keyguard, ask the user to unlock it directly on the phone and keep the screen awake. Never ask the user for their PIN, pattern, or password.
- **Irreversible or external actions:** Before sending invites or messages, deleting data, or submitting forms with external side effects, confirm the user requested that action and verify the exact button label and target fields from a fresh `phone_state` dump (do not assume `android:id/button1` vs `button2` without reading its text).
- **Respect capture limits:** Prefer accessibility nodes over screenshots. If the user forbids screen capture, rely strictly on `phone_state`. When screenshots are needed, save to a temporary path (e.g. `$TMPDIR` or `/tmp`) and avoid keeping captures with sensitive data.

## Accessibility vs screenshots

- Use `phone_state` by default; native forms, pickers, and dialogs expose everything needed in the accessibility tree.
- Use `phone_screenshot({savePath, includeImage: true})` only when the accessibility tree omits content (for example, apps that render chat messages inside an opaque `ViewGroup`).
- Visual reading requires a model configured with image input support. If image input fails, check the client or model configuration rather than retrying screenshots.

## Verified playbooks

Prefer Android `resourceId` values over localized labels; labels below note common English text (match the device locale when needed).

### Google Calendar (`com.google.android.calendar`) — edit event and send invites

1. **Draft vs new:** If a draft is already open, edit it field-by-field. Tap the title field (`com.google.android.calendar:id/title`), verify focus, call `phone_type({text: "<title>", clear: true})`, and verify.
2. **Date picker:** Tap the date row from a fresh editor dump. In the picker dialog (`mtrl_picker_header_selection_text`), tap the target day number by index, re-dump until the header reflects the target date, then tap confirm (`com.google.android.calendar:id/confirm_button`) by index from that dialog's dump. Verify the updated date on the editor screen.
3. **Time picker:** Tap the start or end time row. In the time dialog, tap the keyboard/text-input mode toggle (`com.google.android.calendar:id/materialtimepicker_mode_button`) instead of dragging the clock dial. The hour `EditText` auto-focuses—type the hour with `clear: true`; tap the minute field, verify `Focused` is the minute `EditText`, type the minute with `clear: true`; verify both values; tap OK (`material_timepicker_ok_button`) by index. End time often auto-shifts when start time changes—verify both start and end times in the editor.
4. **Owning calendar/account:** Tap the calendar/account row inside the editor to open the inline picker, tap the exact target `<account@example.com>` row by index from that picker's dump, and verify the editor row updated. Avoid the top account-avatar switcher dialog, where rows are prone to mis-selection.
5. **Guests:** Tap the guest row to open the full-screen guest editor.
   - **Remove:** Tap the remove `ImageButton` (`com.google.android.calendar:id/remove_button`, content description matching remove `<email>`).
   - **Add:** Tap the search `EditText` (`com.google.android.calendar:id/search_text`), call `phone_type({text: "<guest@example.com>", clear: true})`, re-dump until a single result row appears, tap that result row by index, and verify the guest appears in the added list. The search box clears and refocuses after each add.
   - **Finish:** Tap Done (`com.google.android.calendar:id/right_button`) by index and verify all guests appear on the editor row.
6. **Save and send:** Take a fresh editor dump and verify every field (title, owning calendar, start/end date and time, timezone, recurrence, guests, conferencing). Tap Save (`com.google.android.calendar:id/save`). In the send-invites dialog (`android:id/button1` / `android:id/button2`), verify the exact label ("Send" vs "Don't send" or locale equivalent) and tap the intended choice by index. Verify the confirmation snackbar and open the saved event from the calendar list to confirm guests, organizer, conferencing link, and calendar.

### Generic date and time dialogs

Tap value by index -> re-dump to verify the dialog header -> tap the dialog's own confirm button by index. Never confirm a dialog using an index from the underlying screen.

### Opaque chat screens (e.g. Messenger `com.facebook.orca`)

When `phone_state` exposes only the toolbar and input bar because message bubbles live in an opaque `ViewGroup`, scroll to the bottom and capture with `phone_screenshot`. If timestamps conflict with an earlier capture, jump or fling to the true bottom and re-capture before ordering messages.

## Pre-save checklist

- [ ] Fresh editor `phone_state` dump matches every intended field value (no text typed into the wrong field).
- [ ] Intended account, calendar, or profile is selected.
- [ ] Confirmation or destructive button label verified from the latest dump.
- [ ] Explicit choice made in follow-up prompts (e.g. send vs don't send invites).
- [ ] Post-action state verified (snackbar, list entry, or reopened detail view).
