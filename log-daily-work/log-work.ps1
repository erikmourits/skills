<#
.SYNOPSIS
  Adds or replaces the work-log line of one ticket in a day's Logseq journal.

.DESCRIPTION
  Builds the line:  - [[<Product>]] <Ticket> <Description>: <Status>[, PR [<PrNumber>](<PrUrl>)]
  and writes it with ..\logseq\logseq-block.ps1 -Match <Ticket> -KeepChildren:
  the top-level line that contains the ticket is replaced (its child lines stay), or the line is added at the end.

.EXAMPLE
  pwsh -NoProfile -File log-work.ps1 -Graph "D:\Notes\Logseq" -Product Webshop -Ticket 1234 -Description "Checkout cleanup shop-api" -Status "in progress" -PrNumber 42 -PrUrl "https://git.example.com/shop/pull/42"
#>
param(
    [Parameter(Mandatory)] [string] $Product,
    [Parameter(Mandatory)] [string] $Ticket,
    [Parameter(Mandatory)] [string] $Description,
    [Parameter(Mandatory)] [string] $Status,
    [string] $PrNumber,
    [string] $PrUrl,
    [string] $Graph,
    [string] $Date,
    [switch] $DryRun
)
$ErrorActionPreference = 'Stop'

if ($Ticket -match '\s') { throw 'Ticket must be one word (a work item number or a short project word).' }
if ([bool]$PrNumber -ne [bool]$PrUrl) { throw 'Give both -PrNumber and -PrUrl, or neither.' }
foreach ($v in $Product, $Description, $Status, $PrUrl) { if ($v -match "[`r`n]") { throw 'Values must be single-line.' } }

$line = "- [[$Product]] $Ticket $($Description.Trim()): $Status"
if ($PrNumber) { $line += ", PR [$PrNumber]($PrUrl)" }

$block = Join-Path $PSScriptRoot '..\logseq\logseq-block.ps1'
$p = @{ Block = $line; Match = $Ticket; KeepChildren = $true }
if ($Graph) { $p.Graph = $Graph }
if ($Date) { $p.Date = $Date }
if ($DryRun) { $p.DryRun = $true }
& $block @p
