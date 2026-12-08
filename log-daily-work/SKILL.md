---
name: log-daily-work
description: Use when work on a ticket, user story, task or project starts, makes progress, finishes, or gets a pull request, and the user's instructions ask to log daily work in Logseq; also when asked to write, update or fix a work-log line in the Logseq journal.
---

# Log daily work

## Overview

The work log answers one question: what was worked on, per day. Each ticket gets **one line per day** in the Logseq journal. Later events for the same ticket on the same day **replace** that line. Details belong in the work item and the pull request, not in the log.

For Logseq syntax, the graph folder and other journal content (meeting notes, pages), see the `logseq` skill. This skill uses its script.

## The line

The script builds this line. Do not write it by hand.

```
- [[<Product>]] <Ticket> <Description>: <Status>[, PR [<PrNumber>](<PrUrl>)]
```

| Parameter | Rule | Example |
|---|---|---|
| `-Product` | Product, customer or project page. Reuse a page name that the journal already uses. | `Webshop` |
| `-Ticket` | Work item number. The update finds the line by this value. Without a ticket: one short unique project word. | `1234` |
| `-Description` | 3 to 8 words, in the journal's language: what, and the repository if it helps. No details, no lists. | `Checkout cleanup shop-api` |
| `-Status` | One of the three status words (see below). | `in progress` |
| `-PrNumber`, `-PrUrl` | Only when a pull request exists. Both, with the full link. | `42`, `https://git.example.com/shop/pull/42` |
| `-Graph` | The graph folder (see the `logseq` skill). | `D:\Notes\Logseq` |

Result:

```
- [[Webshop]] 1234 Checkout cleanup shop-api: in progress, PR [42](https://git.example.com/shop/pull/42)
```

## Status words

| Meaning | Default word |
|---|---|
| Started | `started` |
| In progress | `in progress` |
| Finished | `done` |

When the user's instructions or the existing work-log lines use other words (for example in another language), use those words.

## When to write

| Event | Status | PR parameters |
|---|---|---|
| Work on a ticket starts | started | no |
| Work continues in a later session or after a break | in progress | keep them if a PR exists |
| A pull request is created | in progress | yes |
| Work is finished (PR merged or task complete) | finished | keep them if a PR exists |

Write at the moment of the event, not only at the end of the session. Every call gives all values again: the script replaces the whole line.

## How to write

```powershell
pwsh -NoProfile -File "$env:USERPROFILE\.claude\skills\log-daily-work\log-work.ps1" -Graph "<graph folder>" -Product Webshop -Ticket 1234 -Description "Checkout cleanup shop-api" -Status "in progress" -PrNumber 42 -PrUrl "https://git.example.com/shop/pull/42"
```

The script replaces the top-level journal line that contains the ticket, or adds the line at the end. Child lines under it stay.

Options:
- `-DryRun` prints the result and writes nothing. Use it when the user asks for a test or a preview.
- `-Date 2026-12-09` writes to another day. Use it only when the user names that day.

When the script reports more than one line with the ticket, show those lines to the user and ask which one to keep.

## Common mistakes

| Mistake | Correct |
|---|---|
| A block with child lines (changes, tests, open points) | One line from the script. Put details in the work item or the PR. |
| A second line for the same ticket on the same day | Call the script again with the same `-Ticket`. It replaces the line. |
| `Status:` as a child line | `-Status`; the script puts it at the end of the line. |
| PR number without link | `-PrNumber` and `-PrUrl` together. |
| Removing child lines that an older entry already has | Leave them. The script replaces only the top-level line. |
| Editing other tickets' lines or the user's own notes | Only the script's line changes. |
| Writing the line with `logseq-block.ps1`, `Set-Content` or an editor tool | Use `log-work.ps1`. |
| Updating the line of an earlier day because the ticket continues | Each day gets its own line. Change an earlier day only when the user asks. |
| Logging journal edits or meeting notes as work | Log ticket and project work only. |
