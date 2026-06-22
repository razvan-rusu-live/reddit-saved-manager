# scripts/Invoke-Categorize.ps1
# Reads saved_raw.json, sends items to Claude in batches for categorization,
# writes saved_categorized.json.

[CmdletBinding()]
param(
    [switch]$Force  # Re-categorize items that already have a category
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. "$PSScriptRoot\..\config\secrets.ps1"
. "$PSScriptRoot\..\config\settings.ps1"

$inputPath  = Join-Path $settings.OutputDir $settings.RawOutputFile
$outputPath = Join-Path $settings.OutputDir $settings.CategorizedFile

if (-not (Test-Path $inputPath)) {
    Write-Error "Raw data not found at $inputPath. Run Get-RedditSaved.ps1 first."
    exit 1
}

$items = Get-Content $inputPath -Encoding UTF8 | ConvertFrom-Json

# Skip already-categorized items unless -Force
$toProcess = if ($Force) { $items } else { $items | Where-Object { -not $_.Category } }

Write-Host "Items to categorize: $($toProcess.Count) (of $($items.Count) total)" -ForegroundColor Cyan

if ($toProcess.Count -eq 0) {
    Write-Host "Nothing to do. Use -Force to re-categorize all items." -ForegroundColor Yellow
    exit 0
}

$categoriesList = $settings.Categories -join ", "

# ── Batch processing ──────────────────────────────────────────────────────────

$batches    = [Math]::Ceiling($toProcess.Count / $settings.BatchSize)
$processed  = 0

for ($b = 0; $b -lt $batches; $b++) {
    $batch = $toProcess | Select-Object -Skip ($b * $settings.BatchSize) -First $settings.BatchSize

    Write-Host "Batch $($b+1)/$batches ($($batch.Count) items)..." -NoNewline

    # Build prompt
    $itemLines = ($batch | ForEach-Object {
        $idx = $b * $settings.BatchSize + ($batch.IndexOf($_))
        "[$($_.Id)] Subreddit: r/$($_.Subreddit) | Title: $($_.Title) | Body: $($_.Body.Substring(0, [Math]::Min(200, $_.Body.Length)))"
    }) -join "`n"

    $prompt = @"
You are a personal bookmark categorizer. Assign each Reddit saved item below to exactly one category from this list:
$categoriesList

Return ONLY a JSON array in this exact format, no other text:
[{"id":"ITEM_ID","category":"CATEGORY_NAME"},...]

Items:
$itemLines
"@

    $body = @{
        model      = $settings.ClaudeModel
        max_tokens = 1000
        messages   = @(@{ role = "user"; content = $prompt })
    } | ConvertTo-Json -Depth 5

    $response = Invoke-RestMethod `
        -Uri "https://api.anthropic.com/v1/messages" `
        -Method POST `
        -Headers @{
            "x-api-key"         = $secrets.AnthropicApiKey
            "anthropic-version" = "2023-06-01"
            "Content-Type"      = "application/json"
        } `
        -Body $body

    $rawText = $response.content[0].text.Trim()

    # Strip markdown fences if present
    $rawText = $rawText -replace '```json', '' -replace '```', ''

    try {
        $assignments = $rawText | ConvertFrom-Json

        foreach ($assignment in $assignments) {
            $match = $items | Where-Object { $_.Id -eq $assignment.id }
            if ($match) {
                $match.Category = $assignment.category
                $processed++
            }
        }
        Write-Host " OK" -ForegroundColor Green
    }
    catch {
        Write-Host " PARSE ERROR — skipping batch" -ForegroundColor Red
        Write-Verbose "Raw response: $rawText"
    }

    Start-Sleep -Milliseconds 500
}

# ── Save output ───────────────────────────────────────────────────────────────

$items | ConvertTo-Json -Depth 5 | Set-Content -Path $outputPath -Encoding UTF8

$uncategorized = ($items | Where-Object { -not $_.Category }).Count
Write-Host ""
Write-Host "Done. $processed items categorized. $uncategorized uncategorized." -ForegroundColor Green
Write-Host "Output: $outputPath" -ForegroundColor Gray
Write-Host "Next step: run .\scripts\New-HtmlReport.ps1" -ForegroundColor Yellow
