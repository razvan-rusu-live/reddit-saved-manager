# scripts/Invoke-Pipeline.ps1
# Runs the full pipeline: Fetch → Categorize → Report

[CmdletBinding()]
param(
    [switch]$SkipFetch,       # Skip fetching (use existing saved_raw.json)
    [switch]$SkipCategorize,  # Skip categorization (use existing saved_categorized.json)
    [switch]$OpenReport       # Auto-open the HTML report when done
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptDir = $PSScriptRoot

function Step($label, $script) {
    Write-Host ""
    Write-Host "━━━ $label ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    & $script
}

if (-not $SkipFetch) {
    Step "Step 1/3 — Fetch saved items" { & "$scriptDir\Get-RedditSaved.ps1" }
}

if (-not $SkipCategorize) {
    Step "Step 2/3 — Categorize with Claude" { & "$scriptDir\Invoke-Categorize.ps1" }
}

Step "Step 3/3 — Generate HTML report" { & "$scriptDir\New-HtmlReport.ps1" }

Write-Host ""
Write-Host "━━━ All done! ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Green

. "$PSScriptRoot\..\config\settings.ps1"
$reportPath = Join-Path $settings.OutputDir $settings.ReportFile

if ($OpenReport) {
    Start-Process $reportPath
}
else {
    Write-Host "Open your report: Start-Process '$reportPath'" -ForegroundColor Yellow
}
