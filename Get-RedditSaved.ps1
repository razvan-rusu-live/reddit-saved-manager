# scripts/Get-RedditSaved.ps1
# Fetches all saved posts and comments for the authenticated user.
# Output: output/saved_raw.json

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# Load config
. "$PSScriptRoot\..\config\secrets.ps1"
. "$PSScriptRoot\..\config\settings.ps1"

# Ensure output dir exists
$outputDir = $settings.OutputDir
if (-not (Test-Path $outputDir)) { New-Item -ItemType Directory -Path $outputDir | Out-Null }

# ── Step 1: Get OAuth2 access token ──────────────────────────────────────────

Write-Host "Authenticating with Reddit..." -ForegroundColor Cyan

$authBytes  = [System.Text.Encoding]::UTF8.GetBytes("$($secrets.RedditClientId):$($secrets.RedditClientSecret)")
$authBase64 = [System.Convert]::ToBase64String($authBytes)

$tokenParams = @{
    Uri     = "https://www.reddit.com/api/v1/access_token"
    Method  = "POST"
    Headers = @{
        Authorization = "Basic $authBase64"
        "User-Agent"  = $settings.UserAgent
    }
    Body    = @{
        grant_type = "password"
        username   = $secrets.RedditUsername
        password   = $secrets.RedditPassword
    }
}

$tokenResponse = Invoke-RestMethod @tokenParams
$accessToken   = $tokenResponse.access_token

if (-not $accessToken) {
    Write-Error "Failed to obtain access token. Check your credentials in config/secrets.ps1."
    exit 1
}

Write-Host "  Authenticated as: $($secrets.RedditUsername)" -ForegroundColor Green

# ── Step 2: Paginate through saved items ─────────────────────────────────────

$headers = @{
    Authorization = "Bearer $accessToken"
    "User-Agent"  = $settings.UserAgent
}

$allItems = [System.Collections.Generic.List[object]]::new()
$after    = $null
$page     = 0

Write-Host "Fetching saved items..." -ForegroundColor Cyan

do {
    $page++
    $uri = "https://oauth.reddit.com/user/$($secrets.RedditUsername)/saved?limit=$($settings.PageLimit)&raw_json=1"
    if ($after) { $uri += "&after=$after" }

    Write-Host "  Page $page..." -NoNewline

    $response = Invoke-RestMethod -Uri $uri -Headers $headers -Method GET
    $children = $response.data.children

    if (-not $children -or $children.Count -eq 0) { break }

    foreach ($child in $children) {
        $kind = $child.kind  # "t3" = post, "t1" = comment
        $d    = $child.data

        $item = [PSCustomObject]@{
            Id        = $d.id
            Kind      = $kind
            Title     = if ($kind -eq "t3") { $d.title } else { "[Comment in: $($d.link_title)]" }
            Subreddit = $d.subreddit
            Url       = if ($kind -eq "t3") { $d.url } else { "https://reddit.com$($d.permalink)" }
            Body      = if ($kind -eq "t1") { ($d.body -replace '\s+', ' ').Substring(0, [Math]::Min(500, $d.body.Length)) } else { ($d.selftext -replace '\s+', ' ').Substring(0, [Math]::Min(500, ($d.selftext ?? "").Length)) }
            Score     = $d.score
            SavedAt   = $d.created_utc
            Category  = $null
        }
        $allItems.Add($item)
    }

    Write-Host " $($allItems.Count) items so far" -ForegroundColor Gray

    $after = $response.data.after
    Start-Sleep -Milliseconds $settings.RequestDelayMs

} while ($after -and $page -lt $settings.MaxPages)

# ── Step 3: Save raw output ───────────────────────────────────────────────────

$outputPath = Join-Path $outputDir $settings.RawOutputFile
$allItems | ConvertTo-Json -Depth 5 | Set-Content -Path $outputPath -Encoding UTF8

Write-Host ""
Write-Host "Done. $($allItems.Count) saved items written to: $outputPath" -ForegroundColor Green
Write-Host "Next step: run .\scripts\Invoke-Categorize.ps1" -ForegroundColor Yellow
