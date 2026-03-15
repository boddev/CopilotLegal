#Requires -Version 7.0
[CmdletBinding()]
param(
    [string]$Environment = "prod",
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path $PSScriptRoot -Parent
$ConfigPath  = Join-Path $PSScriptRoot "config"
$manifestPath = Join-Path $ConfigPath "agent-manifest.json"
$manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json -Depth 10

Write-Host "`n  Legal Copilot — Uninstaller" -ForegroundColor Cyan
Write-Host ("═" * 50)
Write-Host ""

# Reverse order: orchestrator first, then workers, then utility
$sortedAgents = @($manifest.agents | Sort-Object { $_.tier } -Descending)

foreach ($agent in $sortedAgents) {
    $agentPath = Join-Path $ProjectRoot $agent.path
    $envPath = Join-Path $agentPath $agent.envFile

    if (-not (Test-Path $envPath)) {
        Write-Host "  ⏭️  $($agent.name) — not provisioned (no env file)" -ForegroundColor DarkGray
        continue
    }

    $envContent = Get-Content $envPath -Raw
    $hasTeamsAppId = $envContent -match 'TEAMS_APP_ID=(.+)'

    if (-not $hasTeamsAppId -or [string]::IsNullOrWhiteSpace($Matches[1])) {
        Write-Host "  ⏭️  $($agent.name) — no TEAMS_APP_ID found" -ForegroundColor DarkGray
        continue
    }

    Write-Host "  Removing $($agent.name)..." -ForegroundColor Yellow

    if (-not $DryRun) {
        Push-Location $agentPath
        try {
            & atk teamsapp remove --env $Environment --interactive false 2>$null
            # Clear env file back to defaults
            Set-Content -Path $envPath -Value "TEAMSFX_ENV=$Environment`nSP_SITE_URL=https://contoso.sharepoint.com/sites/legal-copilot-hub" -NoNewline
            Write-Host "  ✅ $($agent.name) removed" -ForegroundColor Green
        } catch {
            Write-Host "  ⚠️  $($agent.name) removal warning: $_" -ForegroundColor Yellow
        } finally {
            Pop-Location
        }
    } else {
        Write-Host "  [DRY RUN] Would remove $($agent.name)" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "  ✅ Uninstall complete" -ForegroundColor Green
Write-Host ""
