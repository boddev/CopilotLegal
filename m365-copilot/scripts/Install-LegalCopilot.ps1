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
    Write-Host " ║                        Legal Copilot for Microsoft 365                         ║" -ForegroundColor Cyan
    Write-Host " ║                                                                                ║" -ForegroundColor Cyan
    Write-Host " ╚════════════════════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
}

Show-WelcomeBanner

. (Join-Path -Path $PSScriptRoot -ChildPath 'Internal\LegalCopilot.Common.ps1')

$solutionRoot = Split-Path -Path $PSScriptRoot -Parent
$context = New-LegalCopilotBuildContext -RootPath $solutionRoot -SettingsPath $SettingsPath -OutputPath $OutputPath -AllowModuleInstall (-not $SkipModuleInstall)

Write-Host "Building legal Copilot packages into $($context.OutputPath)..."
$state = New-LegalCopilotPackages -Context $context
[void](Test-LegalCopilotPackages -Context $context -State $state -ThrowOnFailure $true)

if ($BuildOnly) {
    Write-Host "Build completed. Packages were generated without provisioning or publishing."
    return
}

if (-not $SkipSharePointProvisioning) {
    Write-Host 'Provisioning SharePoint information architecture and seed content...'
    Ensure-LegalCopilotSharePointArtifacts -Context $context -State $state
}

if (-not $SkipCatalogPublish -and [bool]$context.Settings.Deployment.PublishToCatalog) {
    Write-Host 'Publishing app packages to the Teams app catalog...'
    $state = Publish-LegalCopilotPackages -Context $context -State $state

    if (-not $SkipAppInstall) {
        Write-Host 'Installing published apps to configured user, team, and chat targets...'
        $state = Install-LegalCopilotTargets -Context $context -State $state
    }
}
elseif (-not $SkipAppInstall -and (
        (Get-LegalCopilotCollectionCount -Value $context.Settings.Deployment.InstallForUsers) -gt 0 -or
        (Get-LegalCopilotCollectionCount -Value $context.Settings.Deployment.InstallForTeams) -gt 0 -or
        (Get-LegalCopilotCollectionCount -Value $context.Settings.Deployment.InstallForChats) -gt 0
    )) {
    Write-Warning 'Installation targets were configured, but PublishToCatalog is disabled or catalog publishing was skipped. No personal, team, or chat installs were performed.'
}

Write-Host "Completed. Review $($context.StatePath) and $($context.ValidationPath) for generated package and validation details."
