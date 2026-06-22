# config/secrets.example.ps1
# Copy this file to secrets.ps1 and fill in your values.
# secrets.ps1 is gitignored and should never be committed.

$secrets = @{
    # Reddit OAuth2 credentials
    # Obtained after Reddit API approval — see docs/reddit-api-setup.md
    RedditClientId     = "YOUR_CLIENT_ID_HERE"        # 14-char string under "personal use script"
    RedditClientSecret = "YOUR_CLIENT_SECRET_HERE"    # 27-char string next to "secret"
    RedditUsername     = "YOUR_REDDIT_USERNAME"
    RedditPassword     = "YOUR_REDDIT_PASSWORD"       # Note: disable 2FA or use app password

    # Anthropic API key
    # Obtained from https://console.anthropic.com — see docs/llm-setup.md
    AnthropicApiKey    = "sk-ant-YOUR_KEY_HERE"
}
