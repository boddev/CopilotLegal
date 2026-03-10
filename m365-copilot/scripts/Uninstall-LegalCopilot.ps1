[CmdletBinding()]
param(
    [string]$SettingsPath = 'config\LegalCopilot.Settings.example.psd1',
    [string]$OutputPath = 'build',
    [switch]$RemoveSharePointArtifacts,
    [switch]$SkipModuleInstall
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

. (Join-Path -Path $PSScriptRoot -ChildPath 'Internal\LegalCopilot.Common.ps1')

$solutionRoot = Split-Path -Path $PSScriptRoot -Parent
$context = New-LegalCopilotBuildContext -RootPath $solutionRoot -SettingsPath $SettingsPath -OutputPath $OutputPath -AllowModuleInstall (-not $SkipModuleInstall)
$state = Get-LegalCopilotExistingState -Path $context.StatePath

if ($state.packages.Count -eq 0) {
    Write-Warning "No deployment state was found at $($context.StatePath). The script will still use the configured settings where possible."
}

Write-Host 'Removing installed personal, team, and chat apps from configured targets...'
$state = Remove-LegalCopilotInstalledTargets -Context $context -State $state

Write-Host 'Removing published Teams app catalog packages...'
$state = Remove-LegalCopilotPublishedPackages -Context $context -State $state

if ($RemoveSharePointArtifacts) {
    Write-Host 'Removing provisioned SharePoint libraries and lists...'
    Remove-LegalCopilotSharePointArtifacts -Context $context
}

Save-LegalCopilotState -Context $context -State $state
Write-Host 'Uninstall completed.'
