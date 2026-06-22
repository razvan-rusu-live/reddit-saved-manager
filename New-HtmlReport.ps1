# scripts/New-HtmlReport.ps1
# Reads saved_categorized.json and generates a self-contained HTML report.

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. "$PSScriptRoot\..\config\settings.ps1"

$inputPath  = Join-Path $settings.OutputDir $settings.CategorizedFile
$outputPath = Join-Path $settings.OutputDir $settings.ReportFile

if (-not (Test-Path $inputPath)) {
    Write-Error "Categorized data not found at $inputPath. Run Invoke-Categorize.ps1 first."
    exit 1
}

$items = Get-Content $inputPath -Encoding UTF8 | ConvertFrom-Json

# Group by category
$grouped = $items | Group-Object -Property Category | Sort-Object Name

$generatedAt = Get-Date -Format "yyyy-MM-dd HH:mm"
$totalItems  = $items.Count

# Build category nav links
$navLinks = ($grouped | ForEach-Object {
    $anchor = $_.Name -replace '[^a-zA-Z0-9]', '-'
    "      <a href='#$anchor'>$([System.Web.HttpUtility]::HtmlEncode($_.Name)) <span class='badge'>$($_.Count)</span></a>"
}) -join "`n"

# Build category sections
$sections = ($grouped | ForEach-Object {
    $cat    = $_.Name ?? "Uncategorized"
    $anchor = $cat -replace '[^a-zA-Z0-9]', '-'

    $cards = ($_.Group | Sort-Object -Property Score -Descending | ForEach-Object {
        $title     = [System.Web.HttpUtility]::HtmlEncode($_.Title)
        $subreddit = [System.Web.HttpUtility]::HtmlEncode($_.Subreddit)
        $url       = [System.Web.HttpUtility]::HtmlEncode($_.Url)
        $body      = if ($_.Body) { [System.Web.HttpUtility]::HtmlEncode($_.Body.Substring(0, [Math]::Min(180, $_.Body.Length))) + "..." } else { "" }
        $kind      = if ($_.Kind -eq "t1") { "comment" } else { "post" }
        $score     = $_.Score

        @"
        <div class="card">
          <div class="card-meta">
            <span class="subreddit">r/$subreddit</span>
            <span class="kind $kind">$kind</span>
            <span class="score">↑ $score</span>
          </div>
          <a class="card-title" href="$url" target="_blank" rel="noopener">$title</a>
          $(if ($body) { "<p class='card-body'>$body</p>" })
        </div>
"@
    }) -join ""

    @"
    <section id="$anchor">
      <h2>$([System.Web.HttpUtility]::HtmlEncode($cat)) <span class="section-count">$($_.Count) items</span></h2>
      <div class="cards">
$cards
      </div>
    </section>
"@
}) -join "`n"

# ── Full HTML ─────────────────────────────────────────────────────────────────

$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Reddit Saved Items — $generatedAt</title>
<style>
  *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; background: #f6f7f8; color: #1c1c1c; }

  header { background: #ff4500; color: white; padding: 1.2rem 2rem; display: flex; justify-content: space-between; align-items: center; position: sticky; top: 0; z-index: 100; box-shadow: 0 2px 8px rgba(0,0,0,.2); }
  header h1 { font-size: 1.2rem; font-weight: 700; }
  header .meta { font-size: .8rem; opacity: .85; }

  .search-bar { padding: .6rem 2rem; background: #fff; border-bottom: 1px solid #e0e0e0; position: sticky; top: 56px; z-index: 99; }
  .search-bar input { width: 100%; max-width: 600px; padding: .5rem .8rem; border: 1px solid #ccc; border-radius: 6px; font-size: .95rem; }

  .layout { display: flex; min-height: calc(100vh - 110px); }

  nav { width: 220px; flex-shrink: 0; background: #fff; border-right: 1px solid #e0e0e0; padding: 1.2rem 0; position: sticky; top: 110px; height: calc(100vh - 110px); overflow-y: auto; }
  nav a { display: flex; justify-content: space-between; align-items: center; padding: .5rem 1.2rem; color: #333; text-decoration: none; font-size: .88rem; border-left: 3px solid transparent; transition: all .15s; }
  nav a:hover, nav a.active { background: #fff5f2; border-left-color: #ff4500; color: #ff4500; }
  .badge { background: #eee; border-radius: 10px; padding: .1rem .45rem; font-size: .75rem; color: #666; }

  main { flex: 1; padding: 1.5rem 2rem; max-width: 960px; }
  section { margin-bottom: 2.5rem; }
  h2 { font-size: 1.1rem; color: #333; margin-bottom: 1rem; padding-bottom: .4rem; border-bottom: 2px solid #ff4500; display: flex; align-items: center; gap: .8rem; }
  .section-count { font-size: .8rem; color: #888; font-weight: 400; }

  .cards { display: flex; flex-direction: column; gap: .7rem; }
  .card { background: #fff; border: 1px solid #e0e0e0; border-radius: 8px; padding: .9rem 1.1rem; transition: box-shadow .15s; }
  .card:hover { box-shadow: 0 2px 12px rgba(0,0,0,.08); }
  .card-meta { display: flex; gap: .6rem; align-items: center; margin-bottom: .35rem; font-size: .78rem; flex-wrap: wrap; }
  .subreddit { color: #ff4500; font-weight: 600; }
  .kind { padding: .15rem .4rem; border-radius: 4px; font-size: .72rem; text-transform: uppercase; letter-spacing: .04em; }
  .kind.post { background: #e8f4fd; color: #1a73e8; }
  .kind.comment { background: #e8fdf0; color: #137333; }
  .score { color: #888; margin-left: auto; }
  .card-title { color: #1c1c1c; font-size: .95rem; font-weight: 500; text-decoration: none; display: block; line-height: 1.4; }
  .card-title:hover { color: #ff4500; text-decoration: underline; }
  .card-body { font-size: .82rem; color: #666; margin-top: .35rem; line-height: 1.5; }

  .hidden { display: none !important; }
</style>
</head>
<body>

<header>
  <h1>Reddit Saved Items</h1>
  <div class="meta">$totalItems items &nbsp;·&nbsp; Generated $generatedAt</div>
</header>

<div class="search-bar">
  <input type="text" id="search" placeholder="Search titles, subreddits..." oninput="filterItems(this.value)">
</div>

<div class="layout">
  <nav id="nav">
$navLinks
  </nav>
  <main id="main">
$sections
  </main>
</div>

<script>
function filterItems(query) {
  query = query.toLowerCase().trim();
  document.querySelectorAll('.card').forEach(card => {
    const text = card.innerText.toLowerCase();
    card.classList.toggle('hidden', query && !text.includes(query));
  });
  document.querySelectorAll('section').forEach(section => {
    const visible = section.querySelectorAll('.card:not(.hidden)').length;
    section.classList.toggle('hidden', query && visible === 0);
  });
}

// Highlight active nav link on scroll
const sections = document.querySelectorAll('section[id]');
const navLinks  = document.querySelectorAll('nav a');
const observer  = new IntersectionObserver(entries => {
  entries.forEach(e => {
    if (e.isIntersecting) {
      navLinks.forEach(a => a.classList.toggle('active', a.getAttribute('href') === '#' + e.target.id));
    }
  });
}, { rootMargin: '-30% 0px -60% 0px' });
sections.forEach(s => observer.observe(s));
</script>
</body>
</html>
"@

$html | Set-Content -Path $outputPath -Encoding UTF8

Write-Host "Report written to: $outputPath" -ForegroundColor Green
Write-Host "Open with: Start-Process '$outputPath'" -ForegroundColor Yellow
