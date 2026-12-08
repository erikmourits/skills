---
name: logseq
description: Use when writing, adding, updating or fixing content in the user's Logseq graph - journal entries, meeting notes, actions, decisions, pages or documentation - or when content must be formatted as a Logseq outline, with links, tags, properties, TODO markers or queries.
---

# Logseq

## Overview

The user's graph is a Logseq **file graph** in Markdown. Every piece of content is a **block**: a line that starts with `- `. Hierarchy comes only from tabs. Write through `logseq-block.ps1`: it finds the file, places the block, and keeps encoding and line endings.

## The graph

| Item | Value |
|---|---|
| Graph folder | From the user's instructions (CLAUDE.md), else the `LOGSEQ_GRAPH` environment variable. Pass it with `-Graph`. When neither gives it, ask the user. |
| Journal day | `journals\yyyy_MM_dd.md`, for example `journals\2026_12_08.md` |
| Page | `pages\<title>.md`. With `:file/name-format :triple-lowbar` in `logseq\config.edn`, namespace `/` becomes `___`: `Project/Architecture` -> `Project___Architecture.md`. The characters `<>:"\|?*#%` become `%XX`. |
| Files | UTF-8 without BOM, LF, tabs for indentation |
| Language | The language that the graph already uses, unless the user asks otherwise |

## Outline syntax

```
- Top-level block
	- Child block (one tab per level)
		- Grandchild block
	- Block with extra lines
	  key:: value
	  more text of the same block
```

- Every block line is `<tabs>- text`. An extra line of the same block is `<same tabs>` plus two spaces.
- No Markdown headings (`#`), bold for structure, `---` rules or tables. Use levels and words like `Decided:` or `Open point:`.
- One idea per block. Keep 2 to 4 levels.
- External link: `[label](url)`.

## Links, tags and dates

| What | Syntax | Rule |
|---|---|---|
| Page link | `[[Webshop]]` | Reuse an existing page title: check `pages\` first. A link to a new title creates that page. |
| Person | `[[Jane Doe]]` | Follow the graph's convention for person pages (some graphs use a prefix, such as `[[@Jane Doe]]`). Do not link the user (the graph owner). |
| Tag | `#one-on-one` | A tag is a page link without brackets. Use for a kind of entry. |
| Date | `[[Dec 12th, 2026]]` | The default journal title format is `MMM do, yyyy`. `:journal/page-title-format` in `config.edn` can change it. |
| Block reference | `((uuid))` | Only when the block has an `id::` property. Do not invent ids. |

## Tasks

```
- TODO Send the architecture document to [[Jane Doe]]
  DEADLINE: <2026-12-15 Tue>
- DONE Plan the review meeting
```

- Markers: `TODO`, `DOING`, `DONE`, `LATER`, `NOW`, `WAITING`, `CANCELED`. Use the markers that the graph already uses.
- Priority after the marker: `TODO [#A] ...` (`A` is the highest).
- `SCHEDULED: <yyyy-MM-dd EEE>` or `DEADLINE: <yyyy-MM-dd EEE>` goes on an extra line. The day name is English and must match the date.
- "by <date>" means a deadline on that date. When it is a weekend day, use it and tell the user.

## Properties

- Block property: an extra line `key:: value` directly after the first line of the block.
- Page property: `key:: value` lines at the top of a page file, before the first `- `. For a new page, put them on stdin before the first block line. The script skips them for an existing page.
- Names are lowercase; `_` becomes `-`. A value is one line. Quote a value to stop links: `source:: "[[x]]"`.
- Reuse property names that the graph already uses (search `pages\` and `journals\` for `:: `). Common ones: `tags::`, `alias::`, `icon::`, `date::`, `project::`, `people::`.

## Queries

- Simple: `{{query (and (task TODO DOING) [[Webshop]])}}`
- Advanced: `#+BEGIN_QUERY` ... `#+END_QUERY` as one block, with its lines as extra lines.
- Do not use DB-graph syntax (`#Task` classes, `Status` properties).

## Common patterns

Meeting notes, decisions and actions go in the journal of that day. Make a page only when the user asks for one.

```
- Meeting with [[Jane Doe]] about [[Webshop]]
	- Decided
		- Pilot with [[Acme]] in January
	- Actions
		- TODO Send the architecture document to [[Jane Doe]]
		  DEADLINE: <2026-12-15 Tue>
- #one-on-one with [[John Smith]]
	- Going well
- [[Webshop]] user story created: copy forms
  ticket:: 1234
```

Before writing, look at a few recent journal days. Copy their language, person-page style, tags and properties.

## How to write

Give the block on stdin. Do not pass it as an argument: `pwsh -File` reads an argument that starts with `-` as a parameter name.

```powershell
@'
- Meeting with [[Jane Doe]] about [[Webshop]]
	- Decided: pilot with [[Acme]] in January
'@ | pwsh -NoProfile -File "$env:USERPROFILE\.claude\skills\logseq\logseq-block.ps1" -Graph "<graph folder>"
```

| Goal | Parameters |
|---|---|
| Add to today's journal | none |
| Another day | `-Date 2026-12-09` (only when the user names that day) |
| A page (new or existing) | `-Page "Webshop/Architecture"` |
| Child of an existing top-level block | `-Under "<text in its first line>"` |
| Replace a block and its children | `-Match "<text in its first line>"` |
| Replace only the first line, keep the children | `-Match "<text>" -KeepChildren` |
| Preview, write nothing | `-DryRun` |
| Graph folder | `-Graph <folder>` (default: `$env:LOGSEQ_GRAPH`) |

New page with page properties:

```powershell
@'
tags:: [[Webshop]]
- The models run on-premise
- Open point: logging
'@ | pwsh -NoProfile -File "$env:USERPROFILE\.claude\skills\logseq\logseq-block.ps1" -Graph "<graph folder>" -Page "Webshop/Architecture"
```

- Before a new page: when the user names the title, use that title. Otherwise look in `pages\` for a page on the same subject and use it when it fits. Otherwise make the new page and give it `tags::` with its parent subject.
- In the block, the first line has no tabs. The script adds the tabs for `-Under`.
- 4 spaces per level also work; the script turns them into tabs.
- With `-Match` and no hit, the script adds the block.
- More than one hit for `-Under` or `-Match`: the script writes nothing. Use more unique text, or show the lines to the user.
- To change text inside a deep child block, or to delete a block, edit the file with an exact string replacement. Keep tabs, LF and UTF-8 without BOM.

## Common mistakes

| Mistake | Correct |
|---|---|
| Lines without `- ` or Markdown headings | Every line is a block or an extra line of a block. |
| Spaces mixed with tabs, or a level skipped | One tab per level, from the parent. |
| Property as a child block (`\t- key:: value`) | Extra line: `<tabs>  key:: value`. |
| New page title when a page exists with other case or spelling | Use the existing title from `pages\`. |
| Page file name with `/` or `%2F` | `___`; the script does this. |
| `Set-Content`, `Out-File`, or a write tool for a new block | The script. |
| Content under a block that is about something else | Ask, or make a new top-level block. |
| Long prose in one block | Split into child blocks. |

Base material: [logseq-skills](https://github.com/Weilong-Qin/logseq-skills) (`logseq-file-graph-knowledge`, `logseq-outline`), MIT License, Copyright (c) 2026 vlooong.
