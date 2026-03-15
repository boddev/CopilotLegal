#Requires -Version 7.0
[CmdletBinding()]
param(
    [string]$SettingsPath = 'config\LegalCopilot.Settings.example.psd1',
    [string]$OutputPath = 'build',
    [switch]$BuildOnly,
    [switch]$SkipSharePointProvisioning,
    [switch]$SkipCatalogPublish,
    [switch]$SkipAppInstall,
    [switch]$SkipModuleInstall
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$InstallerVersion = '1.1'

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
    Write-Host " ║                        Legal Copilot for Microsoft 365                    v$InstallerVersion ║" -ForegroundColor Cyan
    Write-Host " ║                                                                                ║" -ForegroundColor Cyan
    Write-Host " ╚════════════════════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
}

Show-WelcomeBanner

# ─────────────────────────────────────────────────────────────────────
# Step 1: Load Modules & Prerequisites
# ─────────────────────────────────────────────────────────────────────
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host "  Step 1 : Prerequisites" -ForegroundColor Cyan
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan

. (Join-Path -Path $PSScriptRoot -ChildPath 'Internal\LegalCopilot.Common.ps1')

$prereqsPassed = $true

# PowerShell version
if ($PSVersionTable.PSVersion.Major -ge 7) {
    Write-Host "  ✅ PowerShell $($PSVersionTable.PSVersion)" -ForegroundColor Green
}
else {
    Write-Host "  ⚠️  PowerShell $($PSVersionTable.PSVersion) — PowerShell 7+ recommended" -ForegroundColor Yellow
}

# Check required modules (only when deploying, not for BuildOnly)
if ($BuildOnly) {
    Write-Host "  ℹ️  BuildOnly mode — skipping module checks" -ForegroundColor DarkGray
}
else {
    $requiredModules = @('PnP.PowerShell')
    if (-not $SkipAppInstall) {
        $requiredModules += 'Microsoft.Graph.Authentication'
    }
    foreach ($mod in $requiredModules) {
        $installed = Get-Module -ListAvailable -Name $mod -ErrorAction SilentlyContinue
        if ($installed) {
            Write-Host "  ✅ $mod" -ForegroundColor Green
        }
        elseif (-not $SkipModuleInstall) {
            Write-Host "  📦 $mod — not found, will install during deployment" -ForegroundColor Yellow
        }
        else {
            Write-Host "  ❌ $mod — not installed (use -SkipModuleInstall:`$false to auto-install)" -ForegroundColor Red
            $prereqsPassed = $false
        }
    }
}

# Verify settings file exists
$solutionRoot = Split-Path -Path $PSScriptRoot -Parent
$resolvedSettings = $SettingsPath
if (-not [System.IO.Path]::IsPathRooted($resolvedSettings)) {
    $resolvedSettings = Join-Path -Path $solutionRoot -ChildPath $resolvedSettings
}
if (Test-Path -LiteralPath $resolvedSettings) {
    Write-Host "  ✅ Settings: $(Split-Path $resolvedSettings -Leaf)" -ForegroundColor Green
}
else {
    Write-Host "  ❌ Settings file not found: $resolvedSettings" -ForegroundColor Red
    Write-Host "     Copy LegalCopilot.Settings.example.psd1 → LegalCopilot.Settings.psd1 and configure for your tenant." -ForegroundColor DarkGray
    $prereqsPassed = $false
}

if (-not $prereqsPassed) {
    Write-Host ""
    Write-Host "  ❌ Prerequisites not met. Please resolve the issues above and try again." -ForegroundColor Red
    exit 1
}

Write-Host ""

# ─────────────────────────────────────────────────────────────────────
# Step 2 : Build Context
# ─────────────────────────────────────────────────────────────────────
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host "  Step 2 : Loading Configuration" -ForegroundColor Cyan
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan

$context = New-LegalCopilotBuildContext -RootPath $solutionRoot -SettingsPath $SettingsPath -OutputPath $OutputPath -AllowModuleInstall (-not $SkipModuleInstall)

$allAgents = @($context.AgentCatalog.agents)
Write-Host "  ✅ Loaded $($allAgents.Count) agents from AgentCatalog.json" -ForegroundColor Green
Write-Host "  ✅ Output path: $($context.OutputPath)" -ForegroundColor Green
Write-Host ""

# ─────────────────────────────────────────────────────────────────────
# Step 3 : Agent Selection
# ─────────────────────────────────────────────────────────────────────
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host "  Step 3 : Agent Selection" -ForegroundColor Cyan
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host ""
Write-Host "  How would you like to install the Legal Copilot agents?" -ForegroundColor White
Write-Host ""
Write-Host "    [1] Default        — Install all $($allAgents.Count) agents (recommended)" -ForegroundColor White
Write-Host "    [2] Customized     — Select which agents to install" -ForegroundColor White
Write-Host ""

$installMode = Read-Host "  Select an option (1 or 2)"

$selectedAgentKeys = @()

if ($installMode -eq '2') {
    # Customized: let user pick agents
    Write-Host ""
    Write-Host "  Select agents to install (enter numbers separated by commas):" -ForegroundColor White
    Write-Host ""

    # Always-required agents
    $requiredKeys = @('legal-command-center', 'risk-escalation')

    $selectableAgents = @()
    $index = 1
    foreach ($agent in $allAgents) {
        $isRequired = $agent.key -in $requiredKeys
        $label = "    [$index] $($agent.shortName)"
        if ($isRequired) {
            $label += " (required)"
        }

        # Show worker dependencies
        $workerNames = @()
        if ($agent.workerAgentKeys -and @($agent.workerAgentKeys).Count -gt 0) {
            foreach ($wk in $agent.workerAgentKeys) {
                $dep = $allAgents | Where-Object { $_.key -eq $wk } | Select-Object -First 1
                if ($dep) { $workerNames += $dep.shortName }
            }
        }

        if ($workerNames.Count -gt 0) {
            $label += "  (delegates to: $($workerNames -join ', '))"
        }

        if ($isRequired) {
            Write-Host $label -ForegroundColor DarkGray
        }
        else {
            Write-Host $label -ForegroundColor White
        }

        $selectableAgents += @{ Index = $index; Agent = $agent; Required = $isRequired }
        $index++
    }

    Write-Host ""
    Write-Host "  Required agents (auto-included): Legal Command Center, Risk & Escalation" -ForegroundColor DarkGray
    $selection = Read-Host "  Enter agent numbers (e.g. 1,3,5 or 'all')"

    if ($selection -eq 'all') {
        $selectedAgentKeys = @($allAgents | ForEach-Object { $_.key })
    }
    else {
        # Parse comma-separated numbers
        $selectedIndices = $selection -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ }
        $selectedAgentKeys = @($requiredKeys)

        foreach ($idx in $selectedIndices) {
            $match = $selectableAgents | Where-Object { $_.Index -eq $idx }
            if ($match -and $match.Agent.key -notin $selectedAgentKeys) {
                $selectedAgentKeys += $match.Agent.key
            }
        }

        # Auto-include worker dependencies
        $resolvedKeys = @($selectedAgentKeys)
        foreach ($key in $selectedAgentKeys) {
            $agent = $allAgents | Where-Object { $_.key -eq $key } | Select-Object -First 1
            if ($agent.workerAgentKeys) {
                foreach ($wk in $agent.workerAgentKeys) {
                    if ($wk -notin $resolvedKeys) {
                        $resolvedKeys += $wk
                        $depAgent = $allAgents | Where-Object { $_.key -eq $wk } | Select-Object -First 1
                        if ($depAgent) {
                            Write-Host "  ℹ️  Auto-including $($depAgent.shortName) (dependency)" -ForegroundColor Yellow
                        }
                    }
                }
            }
        }
        $selectedAgentKeys = $resolvedKeys
    }
}
else {
    # Default: all agents
    $selectedAgentKeys = @($allAgents | ForEach-Object { $_.key })
}

# Filter the catalog to selected agents
$filteredAgents = @($allAgents | Where-Object { $_.key -in $selectedAgentKeys })
$context.AgentCatalog.agents = $filteredAgents

Write-Host ""
Write-Host "  Selected $($filteredAgents.Count) agent(s):" -ForegroundColor Green
foreach ($agent in $filteredAgents) {
    Write-Host "    ✅ $($agent.shortName)" -ForegroundColor Green
}
Write-Host ""

# ─────────────────────────────────────────────────────────────────────
# Step 4 : Build Packages
# ─────────────────────────────────────────────────────────────────────
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host "  Step 4 : Building Packages" -ForegroundColor Cyan
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan

Write-Host "  Building $($filteredAgents.Count) agent package(s) into $($context.OutputPath)..."

$state = New-LegalCopilotPackages -Context $context

Write-Host "  Validating packages..."
[void](Test-LegalCopilotPackages -Context $context -State $state -ThrowOnFailure $true)

$builtCount = ($state.packages | Measure-Object).Count
Write-Host "  ✅ $builtCount package(s) built and validated" -ForegroundColor Green
Write-Host ""

if ($BuildOnly) {
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    Write-Host "  Build Complete (BuildOnly mode)" -ForegroundColor Cyan
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    Write-Host "  ✅ $builtCount package(s) generated without provisioning or publishing." -ForegroundColor Green
    Write-Host "  📁 Packages: $($context.PackagesPath)" -ForegroundColor DarkGray
    Write-Host "  📋 State:    $($context.StatePath)" -ForegroundColor DarkGray
    Write-Host "  📋 Report:   $($context.ValidationPath)" -ForegroundColor DarkGray
    Write-Host ""
    return
}

# ─────────────────────────────────────────────────────────────────────
# Step 5 : SharePoint Provisioning
# ─────────────────────────────────────────────────────────────────────
if (-not $SkipSharePointProvisioning) {
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    Write-Host "  Step 5 : SharePoint Provisioning" -ForegroundColor Cyan
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan

    Write-Host "  Provisioning SharePoint libraries, lists, and seed content..."
    Ensure-LegalCopilotSharePointArtifacts -Context $context -State $state
    Write-Host "  ✅ SharePoint artifacts provisioned" -ForegroundColor Green
    Write-Host ""
}
else {
    Write-Host "  ⏭️  Skipping SharePoint provisioning (--SkipSharePointProvisioning)" -ForegroundColor DarkGray
    Write-Host ""
}

# ─────────────────────────────────────────────────────────────────────
# Step 6 : Publish to Teams App Catalog
# ─────────────────────────────────────────────────────────────────────
$publishStep = 6
if (-not $SkipCatalogPublish -and [bool]$context.Settings.Deployment.PublishToCatalog) {
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
    Write-Host "  Step $publishStep : Publishing to Teams App Catalog" -ForegroundColor Cyan
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan

    Write-Host "  Publishing $builtCount app package(s) to Teams app catalog..."
    $state = Publish-LegalCopilotPackages -Context $context -State $state

    $publishedCount = ($state.packages | Where-Object { $_.publishStatus -eq 'Published' } | Measure-Object).Count
    Write-Host "  ✅ $publishedCount package(s) published" -ForegroundColor Green
    Write-Host ""

    # ─────────────────────────────────────────────────────────────────
    # Step 7 : Install to Targets
    # ─────────────────────────────────────────────────────────────────
    if (-not $SkipAppInstall) {
        Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
        Write-Host "  Step 7 : Installing to Users, Teams, and Chats" -ForegroundColor Cyan
        Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan

        Write-Host "  Installing published apps to configured targets..."
        $state = Install-LegalCopilotTargets -Context $context -State $state
        Write-Host "  ✅ App installation complete" -ForegroundColor Green
        Write-Host ""
    }
}
elseif (-not $SkipAppInstall -and (
        (Get-LegalCopilotCollectionCount -Value $context.Settings.Deployment.InstallForUsers) -gt 0 -or
        (Get-LegalCopilotCollectionCount -Value $context.Settings.Deployment.InstallForTeams) -gt 0 -or
        (Get-LegalCopilotCollectionCount -Value $context.Settings.Deployment.InstallForChats) -gt 0
    )) {
    Write-Warning 'Installation targets were configured, but PublishToCatalog is disabled or catalog publishing was skipped. No personal, team, or chat installs were performed.'
}

# ─────────────────────────────────────────────────────────────────────
# Summary
# ─────────────────────────────────────────────────────────────────────
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host "  Deployment Summary" -ForegroundColor Cyan
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan

Write-Host "  ✅ Agents built:    $builtCount" -ForegroundColor Green

$publishedCount = ($state.packages | Where-Object { $_.publishStatus -in @('Published', 'Installed') } | Measure-Object).Count
if ($publishedCount -gt 0) {
    Write-Host "  ✅ Agents published: $publishedCount" -ForegroundColor Green
}

Write-Host ""
Write-Host "  📋 Deployment state: $($context.StatePath)" -ForegroundColor DarkGray
Write-Host "  📋 Validation report: $($context.ValidationPath)" -ForegroundColor DarkGray

foreach ($pkg in $state.packages) {
    $statusIcon = switch ($pkg.publishStatus) {
        'Published'  { '🟢' }
        'Installed'  { '🟢' }
        'Built'      { '🟡' }
        default      { '⚪' }
    }
    Write-Host "  $statusIcon $($pkg.displayName) — $($pkg.publishStatus)" -ForegroundColor DarkGray
}

Write-Host ""
