# config/settings.ps1
# Tunable settings. Safe to commit.

$settings = @{
    # Reddit API
    UserAgent        = "personal-use-script:reddit-saved-manager:v0.1 (by /u/YOUR_USERNAME)"
    RequestDelayMs   = 1000        # Delay between Reddit API calls (ms). Keep >= 600 to stay under rate limits.
    PageLimit        = 100         # Items per API page (max 100)
    MaxPages         = 50          # Safety cap — 50 pages x 100 = 5000 items max

    # Categorization
    BatchSize        = 10          # Items sent to Claude per API call (keeps prompt size manageable)
    ClaudeModel      = "claude-sonnet-4-6"

    # Categories Claude will assign. Edit to match your interests.
    Categories       = @(
        "Technology & Programming"
        "Geopolitics & International Affairs"
        "Science & Research"
        "Finance & Economics"
        "History"
        "Humor & Entertainment"
        "DIY & How-To"
        "Health & Fitness"
        "Food & Cooking"
        "Other"
    )

    # Output
    OutputDir        = "$PSScriptRoot\..\output"
    RawOutputFile    = "saved_raw.json"
    CategorizedFile  = "saved_categorized.json"
    ReportFile       = "report.html"
}
