#Requires -Version 7.0
<#
.SYNOPSIS
    Deploys the Legal Copilot agent suite to a Microsoft 365 tenant.
.DESCRIPTION
    Interactive installer that provisions 8 declarative agents for legal services
    using the M365 Agents Toolkit (ATK). Supports agent selection and 3-tier
    dependency-ordered provisioning.
.PARAMETER DryRun
    Simulates the installation without provisioning any agents.
.PARAMETER Environment
    The atk environment name to use (default: "prod").
.PARAMETER SkipPrerequisites
    Skip prerequisite checks.
.PARAMETER AutoInstallPrereqs
    Automatically install missing prerequisites.
.EXAMPLE
    .\Install-LegalCopilot.ps1
    .\Install-LegalCopilot.ps1 -DryRun
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [string]$Environment = "prod",
    [switch]$SkipPrerequisites,
    [bool]$AutoInstallPrereqs = $true
)

# ─────────────────────────────────────────────────────────────────────
# 1. Setup
# ─────────────────────────────────────────────────────────────────────
$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path $PSScriptRoot -Parent
$ConfigPath  = Join-Path $PSScriptRoot "config"
$LibPath     = Join-Path $PSScriptRoot "lib"

# Dot-source lib modules
. "$LibPath\Test-Prerequisites.ps1"
. "$LibPath\Resolve-TitleIds.ps1"
. "$LibPath\Invoke-AgentProvisioning.ps1"
. "$LibPath\Open-PrimaryAgent.ps1"

$InstallerVersion = "2.0"
$startTime = Get-Date

# ─────────────────────────────────────────────────────────────────────
# Welcome Banner
# ─────────────────────────────────────────────────────────────────────
function Show-WelcomeBanner {
    Write-Host ""
    Write-Host " ╔════════════════════════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host " ║                                                                                ║" -ForegroundColor Cyan
    Write-Host " ║                   ██╗     ███████╗ ██████╗  █████╗ ██╗                         ║" -ForegroundColor Cyan
    Write-Host " ║                   ██║     ██╔════╝██╔════╝ ██╔══██╗██║                         ║" -ForegroundColor Cyan
    Write-Host " ║                   ██║     █████╗  ██║  ███╗███████║██║                         ║" -ForegroundColor Cyan
    Write-Host " ║                   ██║     ██╔══╝  ██║   ██║██╔══██║██║                         ║" -ForegroundColor Cyan
    Write-Host " ║                   ███████╗███████╗╚██████╔╝██║  ██║███████╗                    ║" -ForegroundColor Cyan
    Write-Host " ║                   ╚══════╝╚══════╝ ╚═════╝ ╚═╝  ╚═╝╚══════╝                    ║" -ForegroundColor Cyan
    Write-Host " ║                                                                                ║" -ForegroundColor Cyan
    Write-Host " ║          ███████╗███████╗██████╗ ██╗   ██╗██╗ ██████╗███████╗███████╗          ║" -ForegroundColor Cyan
    Write-Host " ║          ██╔════╝██╔════╝██╔══██╗██║   ██║██║██╔════╝██╔════╝██╔════╝          ║" -ForegroundColor Cyan
    Write-Host " ║          ███████╗█████╗  ██████╔╝╚██╗ ██╔╝██║██║     █████╗  ███████╗          ║" -ForegroundColor Cyan
    Write-Host " ║          ╚════██║██╔══╝  ██╔══██╗ ╚████╔╝ ██║██║     ██╔══╝  ╚════██║          ║" -ForegroundColor Cyan
    Write-Host " ║          ███████║███████╗██║  ██║  ╚██╔╝  ██║╚██████╗███████╗███████║          ║" -ForegroundColor Cyan
    Write-Host " ║          ╚══════╝╚══════╝╚═╝  ╚═╝   ╚═╝   ╚═╝ ╚═════╝╚══════╝╚══════╝          ║" -ForegroundColor Cyan
    Write-Host " ║                                                                                ║" -ForegroundColor Cyan
    Write-Host " ║              ██████╗ ██████╗ ██████╗ ██╗██╗      ██████╗ ████████╗             ║" -ForegroundColor Cyan
    Write-Host " ║             ██╔════╝██╔═══██╗██╔══██╗██║██║     ██╔═══██╗╚══██╔══╝             ║" -ForegroundColor Cyan
    Write-Host " ║             ██║     ██║   ██║██████╔╝██║██║     ██║   ██║   ██║                ║" -ForegroundColor Cyan
    Write-Host " ║             ██║     ██║   ██║██╔═══╝ ██║██║     ██║   ██║   ██║                ║" -ForegroundColor Cyan
    Write-Host " ║             ╚██████╗╚██████╔╝██║     ██║███████╗╚██████╔╝   ██║                ║" -ForegroundColor Cyan
    Write-Host " ║              ╚═════╝ ╚═════╝ ╚═╝     ╚═╝╚══════╝ ╚═════╝    ╚═╝                ║" -ForegroundColor Cyan
    Write-Host " ║                                                                                ║" -ForegroundColor Cyan
    $titleText = "Legal Copilot for Microsoft 365"
    $versionText = "Installer v$InstallerVersion"
    $combinedText = "$titleText  —  $versionText"
    $cPadTotal = 80 - $combinedText.Length
    $cPadLeft = [math]::Floor($cPadTotal / 2)
    $cPadRight = $cPadTotal - $cPadLeft
    Write-Host (" ║" + (" " * $cPadLeft) + $combinedText + (" " * $cPadRight) + "║") -ForegroundColor Cyan
    Write-Host " ║                                                                                ║" -ForegroundColor Cyan
    Write-Host " ╚════════════════════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""

    if ($DryRun) {
        Write-Host "  ⚠️  DRY RUN MODE — no changes will be made" -ForegroundColor Yellow
        Write-Host ""
    }
}

Show-WelcomeBanner

# ─────────────────────────────────────────────────────────────────────
# Step 1: Prerequisites Check
# ─────────────────────────────────────────────────────────────────────
Write-Host "`n📋 Step 1: Prerequisites Check" -ForegroundColor Cyan
Write-Host ("═" * 50)

if (-not $SkipPrerequisites) {
    try {
        $prereqs = Test-FSIPrerequisites -AutoInstall:$AutoInstallPrereqs
        if (-not $prereqs.AllPassed) {
            Write-Host "`n  ❌ Prerequisites check failed. Please resolve the issues above." -ForegroundColor Red
            exit 1
        }
        Write-Host "  ✅ All prerequisites passed" -ForegroundColor Green
    }
    catch {
        Write-Host "  ❌ Prerequisites check error: $_" -ForegroundColor Red
        exit 1
    }
}
else {
    Write-Host "  ⏭️  Skipped (--SkipPrerequisites)" -ForegroundColor Yellow
}

# ─────────────────────────────────────────────────────────────────────
# Step 2: M365 Tenant Authentication
# ─────────────────────────────────────────────────────────────────────
Write-Host "`n📋 Step 2: M365 Tenant Authentication" -ForegroundColor Cyan
Write-Host ("═" * 50)

try {
    $authCheck = & atk auth list 2>&1
    $authText = ($authCheck | Out-String).Trim()

    if ($authText -match "No account" -or $authText -match "not logged in") {
        Write-Host "  Launching M365 login..." -ForegroundColor Yellow
        if (-not $DryRun) {
            & atk auth login
            if ($LASTEXITCODE -ne 0) {
                Write-Host "  ❌ Authentication failed." -ForegroundColor Red
                exit 1
            }
        }
        else {
            Write-Host "  [DRY RUN] Would launch atk auth login" -ForegroundColor Yellow
        }
    }
    Write-Host "  ✅ Authenticated to M365 tenant" -ForegroundColor Green
}
catch {
    if ($DryRun) {
        Write-Host "  [DRY RUN] Would authenticate to M365 tenant (atk not available)" -ForegroundColor Yellow
    }
    else {
        Write-Host "  ❌ Authentication error: $_" -ForegroundColor Red
        Write-Host "  Please ensure the M365 Agents Toolkit CLI (atk) is installed." -ForegroundColor Yellow
        exit 1
    }
}

# ─────────────────────────────────────────────────────────────────────
# Step 3: SharePoint Configuration
# ─────────────────────────────────────────────────────────────────────
Write-Host "`n📋 Step 3: SharePoint Configuration" -ForegroundColor Cyan
Write-Host ("═" * 50)

$manifestPath = Join-Path $ConfigPath "agent-manifest.json"
$manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json -Depth 10

# Read current SP_SITE_URL from first agent's env file
$firstAgent = $manifest.agents[0]
$firstEnvPath = Join-Path $ProjectRoot $firstAgent.path $firstAgent.envFile
$currentUrl = ""
if (Test-Path $firstEnvPath) {
    $envContent = Get-Content $firstEnvPath -Raw
    if ($envContent -match 'SP_SITE_URL=(.+)') {
        $currentUrl = $Matches[1].Trim()
    }
}

if ($currentUrl -and $currentUrl -ne 'https://contoso.sharepoint.com/sites/legal-copilot-hub') {
    Write-Host "  Current SharePoint URL: $currentUrl" -ForegroundColor DarkGray
    $useExisting = Read-Host "  Use this URL? (Y/n)"
    if ($useExisting -eq '' -or $useExisting -match '^[Yy]') {
        $spSiteUrl = $currentUrl
    }
}

if (-not $spSiteUrl) {
    $spSiteUrl = Read-Host "  Enter your SharePoint site URL (e.g. https://contoso.sharepoint.com/sites/legal-copilot)"
    if (-not $spSiteUrl) {
        Write-Host "  ❌ SharePoint URL is required." -ForegroundColor Red
        exit 1
    }
}

# Update all agent .env.prod files
foreach ($agent in $manifest.agents) {
    $envPath = Join-Path $ProjectRoot $agent.path $agent.envFile
    if (Test-Path $envPath) {
        $content = Get-Content $envPath -Raw
        $content = $content -replace 'SP_SITE_URL=.+', "SP_SITE_URL=$spSiteUrl"
        Set-Content -Path $envPath -Value $content -NoNewline
    }
}
Write-Host "  ✅ SharePoint URL configured: $spSiteUrl" -ForegroundColor Green

# ─────────────────────────────────────────────────────────────────────
# Step 4: Agent Selection
# ─────────────────────────────────────────────────────────────────────
Write-Host "`n📋 Step 4: Agent Selection" -ForegroundColor Cyan
Write-Host ("═" * 50)

Write-Host ""
Write-Host "  How would you like to install the Legal Copilot agents?" -ForegroundColor White
Write-Host ""
Write-Host "    [1] Default        — Install all $($manifest.agents.Count) agents (recommended)" -ForegroundColor White
Write-Host "    [2] Customized     — Select which agents to install" -ForegroundColor White
Write-Host ""
$installMode = Read-Host "  Select an option (1 or 2)"

$selectedAgentIds = @()

if ($installMode -eq '2') {
    Write-Host ""
    Write-Host "  Select agents to install (enter numbers separated by commas):" -ForegroundColor White
    Write-Host ""

    $requiredIds = @('risk-escalation', 'legal-command-center')
    $index = 1
    foreach ($agent in $manifest.agents) {
        $isRequired = $agent.id -in $requiredIds
        $tierLabel = $manifest.tiers."$($agent.tier)".name
        $label = "    [$index] $($agent.name)"
        if ($isRequired) { $label += " (required)" }
        $label += "  [$tierLabel]"

        if ($isRequired) {
            Write-Host $label -ForegroundColor DarkGray
        } else {
            Write-Host $label -ForegroundColor White
        }
        $index++
    }

    Write-Host ""
    Write-Host "  Required agents (auto-included): Risk Escalation, Legal Command Center" -ForegroundColor DarkGray
    $selection = Read-Host "  Enter agent numbers (e.g. 1,3,5 or 'all')"

    if ($selection -eq 'all') {
        $selectedAgentIds = @($manifest.agents | ForEach-Object { $_.id })
    } else {
        $selectedIndices = @($selection -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
        $selectedAgentIds = @($requiredIds)

        foreach ($idx in $selectedIndices) {
            if ($idx -ge 1 -and $idx -le $manifest.agents.Count) {
                $agentId = $manifest.agents[$idx - 1].id
                if ($agentId -notin $selectedAgentIds) {
                    $selectedAgentIds += $agentId
                }
            }
        }

        # Auto-include worker dependencies
        $resolvedIds = @($selectedAgentIds)
        foreach ($id in $selectedAgentIds) {
            $agent = $manifest.agents | Where-Object { $_.id -eq $id } | Select-Object -First 1
            if ($agent.workerAgentDeps) {
                foreach ($dep in @($agent.workerAgentDeps)) {
                    if ($dep -notin $resolvedIds) {
                        $resolvedIds += $dep
                        $depAgent = $manifest.agents | Where-Object { $_.id -eq $dep } | Select-Object -First 1
                        if ($depAgent) {
                            Write-Host "  ℹ️  Auto-including $($depAgent.name) (dependency)" -ForegroundColor Yellow
                        }
                    }
                }
            }
        }
        $selectedAgentIds = $resolvedIds
    }
} else {
    $selectedAgentIds = @($manifest.agents | ForEach-Object { $_.id })
}

# Filter manifest to selected agents
$selectedAgents = @($manifest.agents | Where-Object { $_.id -in $selectedAgentIds })
Write-Host ""
Write-Host "  Selected $($selectedAgents.Count) agent(s):" -ForegroundColor Green
foreach ($a in $selectedAgents) {
    Write-Host "    ✅ $($a.name)" -ForegroundColor Green
}

# ─────────────────────────────────────────────────────────────────────
# Step 5: Agent Provisioning
# ─────────────────────────────────────────────────────────────────────
Write-Host "`n📋 Step 5: Agent Provisioning" -ForegroundColor Cyan
Write-Host ("═" * 50)

try {
    # Reset placeholders before provisioning
    $placeholderResetCount = Restore-TitleIdPlaceholders `
        -ProjectRoot $ProjectRoot `
        -ConfigPath $manifestPath `
        -DryRun:$DryRun

    if ($placeholderResetCount -gt 0) {
        Write-Host "  ✅ Worker-agent placeholders reset ($placeholderResetCount file(s))" -ForegroundColor Green
    }

    $provisionResult = Invoke-AgentProvisioning `
        -ConfigPath $manifestPath `
        -ProjectRoot $ProjectRoot `
        -Environment $Environment `
        -SelectedAgentIds $selectedAgentIds `
        -DryRun:$DryRun

    $allTitleIds = $provisionResult.TitleIds

    if ($DryRun) {
        Write-Host "  [DRY RUN] Would provision agents across 3 tiers" -ForegroundColor Yellow
    } else {
        $succeededCount = @($provisionResult.Succeeded).Count
        $failedCount = @($provisionResult.Failed).Count
        if ($failedCount -gt 0) {
            Write-Host "  ⚠️  Agent provisioning: $succeededCount succeeded, $failedCount failed" -ForegroundColor Yellow
        } else {
            Write-Host "  ✅ Agent provisioning complete ($succeededCount agents)" -ForegroundColor Green
        }
    }
} catch {
    Write-Host "  ❌ Agent provisioning failed: $_" -ForegroundColor Red
    exit 1
}

# ─────────────────────────────────────────────────────────────────────
# Step 6: Installation Complete
# ─────────────────────────────────────────────────────────────────────
Write-Host "`n📋 Step 6: Installation Complete!" -ForegroundColor Cyan
Write-Host ("═" * 50)

$elapsed = (Get-Date) - $startTime
$elapsedFormatted = "{0:mm\:ss}" -f $elapsed

try {
    Open-PrimaryAgent -ProjectRoot $ProjectRoot `
        -Environment $Environment `
        -AllTitleIds $allTitleIds `
        -DryRun:$DryRun
} catch {
    Write-Host "  ⚠️  Could not launch primary agent: $_" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "  ⏱️  Total install time: $elapsedFormatted" -ForegroundColor DarkGray
Write-Host ""
