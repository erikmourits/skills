# Skills

Skills for [Claude Code](https://claude.com/claude-code). A skill is a folder with a `SKILL.md` file: Claude reads it when a task matches its description.

| Skill | What it does |
|---|---|
| [`logseq`](logseq/SKILL.md) | Teaches Claude the Logseq file graph format (blocks, links, tags, tasks, properties, queries) and writes to journals and pages with a script that keeps the file format intact. |
| [`log-daily-work`](log-daily-work/SKILL.md) | Keeps a work log in the Logseq journal: one line per ticket per day, with status and pull request link. Uses the `logseq` script. |

## Requirements

- Claude Code
- [PowerShell 7](https://learn.microsoft.com/powershell/scripting/install/installing-powershell) (`pwsh`)
- A Logseq graph in Markdown (file graph, not DB graph)

The skills and scripts are tested on Windows only.

## Install

Clone the repo, then link each skill folder into your Claude Code skills folder. With a link, a `git pull` updates the skills that Claude uses.

```powershell
git clone https://github.com/erikmourits/skills.git D:\git\skills
```

A junction needs no administrator rights:

```powershell
foreach ($s in 'logseq', 'log-daily-work') { New-Item -ItemType Junction -Path "$env:USERPROFILE\.claude\skills\$s" -Target "D:\git\skills\$s" }
```

`log-daily-work` needs `logseq` next to it in the same skills folder.

## Configure

Tell Claude where your graph is. Use one of these:

- A line in your `CLAUDE.md`, for example: `My Logseq graph is in D:\Notes\Logseq`.
- The environment variable `LOGSEQ_GRAPH` with the graph folder.

To use the work log, add the rule to your `CLAUDE.md`, for example:

```markdown
## Log daily work
* Log all work (starting, working on and finished) to the daily journal in Logseq.
* Write one short line about the product and the ticket.
* Log when a PR is made and include the link.
```

The default status words are `started`, `in progress` and `done`. To use other words, name them in your `CLAUDE.md`, for example in your own language.

## Scripts

Claude calls the scripts. You can also run them yourself.

```powershell
# Add a block to today's journal (the block comes on stdin)
@'
- Meeting with [[Jane Doe]] about [[Webshop]]
	- Decided: pilot with [[Acme]] in January
'@ | pwsh -NoProfile -File logseq/logseq-block.ps1 -Graph D:\Notes\Logseq

# Add or update the work-log line of ticket 1234
pwsh -NoProfile -File log-daily-work/log-work.ps1 -Graph D:\Notes\Logseq -Product Webshop -Ticket 1234 -Description "Checkout cleanup" -Status "in progress" -PrNumber 42 -PrUrl https://git.example.com/shop/pull/42
```

Both scripts take `-DryRun` to show the result without writing. See the comment block at the top of each script for all parameters.

## License

[MIT](LICENSE)

## Credits

The `logseq` skill is based on [logseq-skills](https://github.com/Weilong-Qin/logseq-skills) (`logseq-file-graph-knowledge`, `logseq-outline`) by vlooong, MIT License. Its notice is in [LICENSE](LICENSE).
