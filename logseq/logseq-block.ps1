<#
.SYNOPSIS
  Adds or replaces one block (with its child blocks) in a Logseq journal day or page.

.DESCRIPTION
  Target file:
    -Date yyyy-MM-dd  -> <Graph>\journals\yyyy_MM_dd.md   (default: today)
    -Page <title>     -> <Graph>\pages\<file name>.md      (existing file by title, else a new file)
  The file is created when it is missing. Page properties ("key:: value" lines before the first "- " line
  on stdin) go to the top of a NEW page only; for an existing page they are skipped with a warning.

  The block comes on stdin (pwsh -File reads an argument that starts with '-' as a parameter name).
  It is in Logseq outline form, relative to its own level:
    first line "- text"; child blocks "\t- text" (one tab per level);
    extra lines of a block (properties "key:: value", more text) use the block's tabs plus two spaces.

  Where the block goes:
    -Under <text>  the block becomes the last child of the top-level block whose first line contains <text>.
    -Match <text>  the block (at that level) whose first line contains <text> is replaced; else the block is added.
    -KeepChildren  with -Match: replace only the first line and its extra lines; the old child blocks stay.
  Text matching is literal; <text> must not touch a letter, digit, '_' or '-' on either side.
  More than one hit is an error; nothing is written.

  All other lines stay the same. Output: UTF-8 without BOM, the file's own line endings, trailing newline.

.EXAMPLE
  @'
  - Meeting with [[Jane Doe]] about [[Webshop]]
  	- Decided: pilot with [[Acme]]
  '@ | pwsh -NoProfile -File logseq-block.ps1 -Graph "D:\Notes\Logseq"
.EXAMPLE
  @'
  tags:: [[Webshop]]
  - The models run on-premise
  '@ | pwsh -NoProfile -File logseq-block.ps1 -Graph "D:\Notes\Logseq" -Page "Webshop/Architecture"
#>
param(
    [string] $Block,
    [string] $Page,
    [string] $Date,
    [string] $Under,
    [string] $Match,
    [switch] $KeepChildren,
    [string] $Graph = $env:LOGSEQ_GRAPH,
    [switch] $DryRun
)
$ErrorActionPreference = 'Stop'

# ---------- target file ----------
if ($Page -and $Date) { throw 'Give -Page or -Date, not both.' }
if ($KeepChildren -and -not $Match) { throw '-KeepChildren needs -Match.' }
if (-not $Graph) { throw 'No graph folder: give -Graph <folder> or set LOGSEQ_GRAPH.' }
if (-not (Test-Path $Graph)) { throw "Graph folder '$Graph' does not exist." }

function ConvertTo-PageFileName([string] $title) {
    # Logseq :file/name-format :triple-lowbar ; '/' = namespace separator.
    $sb = [Text.StringBuilder]::new()
    foreach ($ch in $title.ToCharArray()) {
        if ($ch -eq '/') { [void]$sb.Append('___') }
        elseif ('<>:"\|?*#%'.Contains($ch)) { [void]$sb.Append('%' + ([int]$ch).ToString('X2')) }
        else { [void]$sb.Append($ch) }
    }
    $sb.ToString() + '.md'
}

if ($Page) {
    $dir = Join-Path $Graph 'pages'
    $name = ConvertTo-PageFileName $Page
    $existing = Get-ChildItem -LiteralPath $dir -Filter '*.md' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -ieq $name } | Select-Object -First 1
    $file = if ($existing) { $existing.FullName } else { Join-Path $dir $name }
}
else {
    if (-not $Date) { $Date = Get-Date -Format 'yyyy-MM-dd' }
    $day = [datetime]::ParseExact($Date, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
    $dir = Join-Path $Graph 'journals'
    $file = Join-Path $dir ($day.ToString('yyyy_MM_dd') + '.md')
}
if (-not (Test-Path $dir)) { throw "Folder '$dir' does not exist." }
$isNew = -not (Test-Path -LiteralPath $file)

# ---------- block to write ----------
# pwsh -File reads an argument that starts with '-' as a parameter name. So the block normally comes from stdin.
if (-not $Block -and [Console]::IsInputRedirected) { $Block = [Console]::In.ReadToEnd() }
if (-not $Block -or -not $Block.Trim()) { throw 'Give the block on stdin (or with -Block:"...").' }
$new = [string[]](($Block -replace "`r`n", "`n").Trim("`n") -split "`n")
# Leading spaces are allowed instead of tabs: 4 spaces = 1 level, 2 more spaces = extra line of a block.
for ($i = 0; $i -lt $new.Count; $i++) {
    if ($new[$i] -match '^( +)(.*)$') {
        $n = $Matches[1].Length; $rest = $Matches[2]
        if ($n % 4 -eq 0) { $new[$i] = ("`t" * ($n / 4)) + $rest }
        elseif ($n % 4 -eq 2) { $new[$i] = ("`t" * [math]::Floor($n / 4)) + '  ' + $rest }
        else { throw "Block line $($i + 1) has $n leading spaces. Use tabs, or 4 spaces per level." }
    }
}
# Lines "key:: value" before the first block line are page properties (as at the top of a page file).
$PageProperties = @($new | ForEach-Object -Begin { $on = $true } -Process { if ($on -and $_ -match '^[\w-]+:: ?') { $_ } else { $on = $false } })
if ($PageProperties.Count) {
    if (-not $Page) { throw 'Page properties (key:: value lines before the first block) are only for -Page.' }
    $new = [string[]]($new | Select-Object -Skip $PageProperties.Count | Where-Object { $_ -ne '' })
    if (-not $isNew) { Write-Warning "Page exists: page properties not written ($($PageProperties -join '; '))." ; $PageProperties = @() }
}
if (-not $new -or ($new[0] -notmatch '^- ' -and $new[0] -ne '-')) { throw "The block must start with '- ' (a top-level line of the block)." }
$prevDepth = 0
for ($i = 0; $i -lt $new.Count; $i++) {
    $l = $new[$i]
    if ($l -match '^(\t*)-( |$)') {
        $d = $Matches[1].Length
        if ($d -gt $prevDepth + 1) { throw "Block line $($i + 1) is indented more than one level below its parent: '$l'" }
        $prevDepth = $d
    }
    elseif ($l -match '^(\t*)  \S') {
        if ($Matches[1].Length -ne $prevDepth) { throw "Block line $($i + 1) is an extra line but its tabs do not match its block: '$l'" }
    }
    else { throw "Block line $($i + 1) is not a block line ('<tabs>- ') or an extra line ('<tabs>  '): '$l'" }
}
if ($KeepChildren -and ($new | Select-Object -Skip 1 | Where-Object { $_ -match '^\t*-( |$)' })) {
    throw '-KeepChildren replaces only the first line of a block: give -Block without child blocks.'
}

# ---------- read file ----------
$text = if ($isNew) { '' } else { [IO.File]::ReadAllText($file, [Text.UTF8Encoding]::new($false)) }
$text = $text.TrimStart([char]0xFEFF)
$nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = [Collections.Generic.List[string]]::new()
if ($text.TrimEnd("`r", "`n").Length -gt 0) { $lines.AddRange([string[]]($text.TrimEnd("`r", "`n") -split "`r?`n")) }

if ($PageProperties.Count) {
    $lines.AddRange([string[]]$PageProperties)
    $lines.Add('')
}

function Get-Depth([string] $l) { if ($l -match '^(\t*)-( |$)') { $Matches[1].Length } else { -1 } }
function Get-End([int] $start) {
    # index after the last line of the block that starts at $start
    $d = Get-Depth $lines[$start]
    $j = $start + 1
    while ($j -lt $lines.Count) { $dj = Get-Depth $lines[$j]; if ($dj -ge 0 -and $dj -le $d) { break }; $j++ }
    $j
}
function Find-Blocks([int] $from, [int] $to, [int] $depth, [string] $needle) {
    $rx = '(?<![\w-])' + [regex]::Escape($needle) + '(?![\w-])'
    @(for ($k = $from; $k -lt $to; $k++) { if ((Get-Depth $lines[$k]) -eq $depth -and $lines[$k] -match $rx) { $k } })
}
function Assert-One($hits, [string] $what) {
    if ($hits.Count -gt 1) {
        throw "More than one block contains '$what':`n" + (($hits | ForEach-Object { "  line $($_ + 1): $($lines[$_])" }) -join "`n")
    }
}

# ---------- place ----------
$from = 0; $to = $lines.Count; $depth = 0
if ($Under) {
    $p = Find-Blocks 0 $lines.Count 0 $Under
    Assert-One $p $Under
    if ($p.Count -eq 0) { throw "No top-level block contains '$Under'." }
    $from = $p[0] + 1; $to = Get-End $p[0]; $depth = 1
}
$indented = [string[]]($new | ForEach-Object { ("`t" * $depth) + $_ })

$hit = @()
if ($Match) { $hit = Find-Blocks $from $to $depth $Match; Assert-One $hit $Match }

if ($hit.Count -eq 1) {
    $s = $hit[0]
    if ($KeepChildren) {
        $e = $s + 1
        while ($e -lt $lines.Count -and (Get-Depth $lines[$e]) -lt 0 -and $lines[$e] -match ('^' + ("`t" * $depth) + '  ')) { $e++ }
    }
    else { $e = Get-End $s }
    $lines.RemoveRange($s, $e - $s)
    $lines.InsertRange($s, $indented)
    $action = "replaced with $($indented.Count) line(s) at line $($s + 1)"
}
else {
    $lines.InsertRange($to, $indented)
    $action = "added $($indented.Count) line(s) at line $($to + 1)"
}

$out = ($lines -join $nl) + $nl
if ($DryRun) { "DRY RUN: $action in $file"; $out; return }
[IO.File]::WriteAllText($file, $out, [Text.UTF8Encoding]::new($false))
"$action in $file"
$indented
