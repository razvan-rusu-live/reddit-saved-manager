# reddit-saved-manager

A personal PowerShell tool to fetch, categorize, and browse your Reddit saved items using the Reddit Data API and an LLM (Claude) for inference-based classification.

> **Personal use only.** This tool operates exclusively on the authenticated user's own account data via OAuth2. No content is scraped, redistributed, or used to train any AI model.

---

## What it does

Reddit's native saved list is a flat, reverse-chronological feed with no search, filtering, or grouping. If you've saved hundreds of items over the years, they're effectively lost.

This tool:
1. Fetches all your saved posts and comments via the Reddit API (`/user/{username}/saved`)
2. Sends titles + snippets to Claude (inference only) for topic categorization
3. Outputs a structured JSON file and a browsable local HTML report grouped by category

---

## Prerequisites

- PowerShell 7+ (cross-platform; tested on Windows)
- A Reddit API approved application (script type) — see [docs/reddit-api-setup.md](docs/reddit-api-setup.md)
- An Anthropic API key — see [docs/llm-setup.md](docs/llm-setup.md)
- No external PowerShell modules required (uses built-in `Invoke-RestMethod`)

---

## Quick start

```powershell
# 1. Copy and fill in your credentials
Copy-Item config\secrets.example.ps1 config\secrets.ps1
# Edit config\secrets.ps1 with your Reddit + Anthropic credentials

# 2. Fetch your saved items
.\scripts\Get-RedditSaved.ps1

# 3. Categorize them
.\scripts\Invoke-Categorize.ps1

# 4. Generate HTML report
.\scripts\New-HtmlReport.ps1

# 5. Open report in browser
Start-Process output\report.html
```

Or run the full pipeline in one step:

```powershell
.\scripts\Invoke-Pipeline.ps1
```

---

## Project structure

```
reddit-saved-manager/
├── config/
│   ├── secrets.example.ps1   # Template — copy to secrets.ps1 and fill in
│   ├── secrets.ps1           # Your credentials (gitignored)
│   └── settings.ps1          # Tunable settings (batch size, categories, etc.)
├── scripts/
│   ├── Get-RedditSaved.ps1   # Fetch saved items from Reddit API
│   ├── Invoke-Categorize.ps1 # Send items to Claude for categorization
│   ├── New-HtmlReport.ps1    # Generate browsable HTML output
│   └── Invoke-Pipeline.ps1   # Run full pipeline end-to-end
├── output/                   # Generated files (gitignored)
│   ├── saved_raw.json        # Raw API response
│   ├── saved_categorized.json
│   └── report.html
├── docs/
│   ├── reddit-api-setup.md   # How to apply for Reddit API access
│   └── llm-setup.md          # How to get an Anthropic API key
└── README.md
```

---

## Rate limits

The Reddit API free tier allows up to 100 requests/minute per OAuth ID. This tool defaults to 1 request per second with a configurable delay (`$settings.RequestDelayMs`). A typical account with 500 saved items completes in under 2 minutes.

---

## Privacy

- `config/secrets.ps1` and the entire `output/` folder are gitignored
- No data leaves your machine except the minimal snippets sent to the Claude API for categorization (title + 200 chars of body, no author, no URLs)
- Reddit content is not stored persistently by Anthropic beyond the API call — see [Anthropic's privacy policy](https://www.anthropic.com/privacy)

---

## License

MIT
