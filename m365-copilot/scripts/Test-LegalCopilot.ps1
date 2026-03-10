[CmdletBinding()]
param(
    [string]$ManifestSettingsPath = 'tests\fixtures\LegalCopilot.Settings.manifestid.psd1',
    [string]$PublishedTitleSettingsPath = 'tests\fixtures\LegalCopilot.Settings.publishedtitleid.psd1',
    [string]$TestCatalogPath = 'tests\fixtures\TestCatalog.json',
    [string]$OutputBasePath = 'build\tests',
    [int]$RetestCount = 2,
    [switch]$SkipScriptSmokeTests,
    [switch]$SkipModuleInstall
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

. (Join-Path -Path $PSScriptRoot -ChildPath 'Internal\LegalCopilot.Common.ps1')
. (Join-Path -Path $PSScriptRoot -ChildPath 'Internal\LegalCopilot.Testing.ps1')

if ($RetestCount -lt 1) {
    throw 'RetestCount must be at least 1.'
}

$solutionRoot = Split-Path -Path $PSScriptRoot -Parent
$testCatalogFullPath = Join-Path -Path $solutionRoot -ChildPath $TestCatalogPath
$testCatalog = Get-LegalCopilotTestCatalog -Path $testCatalogFullPath
$outputBaseFullPath = Join-Path -Path $solutionRoot -ChildPath $OutputBasePath
New-LegalCopilotDirectory -Path $outputBaseFullPath

$variants = @(
    [ordered]@{
        name = 'manifestid'
        settingsPath = (Join-Path -Path $solutionRoot -ChildPath $ManifestSettingsPath)
    },
    [ordered]@{
        name = 'publishedtitleid'
        settingsPath = (Join-Path -Path $solutionRoot -ChildPath $PublishedTitleSettingsPath)
    }
)

$variantReports = New-Object System.Collections.Generic.List[object]

foreach ($variant in $variants) {
    $variantName = [string]$variant.name
    $settingsPath = [string]$variant.settingsPath
    $variantOutputPath = Join-Path -Path $outputBaseFullPath -ChildPath $variantName
    $cycleReports = New-Object System.Collections.Generic.List[object]
    $hashHistory = New-Object System.Collections.Generic.List[object]

    for ($cycle = 1; $cycle -le $RetestCount; $cycle++) {
        if (Test-Path -LiteralPath $variantOutputPath) {
            Remove-Item -LiteralPath $variantOutputPath -Recurse -Force
        }
        New-LegalCopilotDirectory -Path $variantOutputPath

        if (-not $SkipScriptSmokeTests) {
            & (Join-Path -Path $PSScriptRoot -ChildPath 'Install-LegalCopilot.ps1') -SettingsPath $settingsPath -OutputPath $variantOutputPath -BuildOnly -SkipModuleInstall:$SkipModuleInstall
        }

        $context = New-LegalCopilotBuildContext -RootPath $solutionRoot -SettingsPath $settingsPath -OutputPath $variantOutputPath -AllowModuleInstall (-not $SkipModuleInstall)
        $state = Get-LegalCopilotExistingState -Path $context.StatePath
        $cycleResults = New-Object System.Collections.Generic.List[object]

        $packageValidation = Test-LegalCopilotPackages -Context $context -State $state -ThrowOnFailure $false
        foreach ($packageResult in @($packageValidation.results)) {
            $details = if ([bool]$packageResult.valid) {
                'Generated package validation succeeded.'
            }
            else {
                ($packageResult.errors -join '; ')
            }
            [void]$cycleResults.Add((New-LegalCopilotTestResult -Name "packages.$($packageResult.agentKey)" -Passed ([bool]$packageResult.valid) -Details $details))
        }

        foreach ($result in (Test-LegalCopilotCommunicationMatrix -Context $context -State $state -TestCatalog $testCatalog)) {
            [void]$cycleResults.Add($result)
        }
        foreach ($result in (Test-LegalCopilotSourceAuthority -Context $context -State $state -TestCatalog $testCatalog)) {
            [void]$cycleResults.Add($result)
        }
        foreach ($result in (Test-LegalCopilotInstructionContracts -Context $context -TestCatalog $testCatalog)) {
            [void]$cycleResults.Add($result)
        }
        foreach ($result in (Test-LegalCopilotRoutingCases -Context $context -TestCatalog $testCatalog)) {
            [void]$cycleResults.Add($result)
        }

        $manifestHashes = Get-LegalCopilotManifestHashes -State $state
        [void]$hashHistory.Add($manifestHashes)

        if (-not $SkipScriptSmokeTests) {
            & (Join-Path -Path $PSScriptRoot -ChildPath 'Uninstall-LegalCopilot.ps1') -SettingsPath $settingsPath -OutputPath $variantOutputPath -SkipModuleInstall:$SkipModuleInstall
            [void]$cycleResults.Add((New-LegalCopilotTestResult -Name "smoke.uninstall.$variantName.cycle$cycle" -Passed $true -Details 'Uninstall smoke test completed without remote operations.'))
        }

        [void]$cycleReports.Add([ordered]@{
            cycle = $cycle
            results = @($cycleResults.ToArray())
            manifestHashes = $manifestHashes
        })
    }

    if ($hashHistory.Count -gt 1) {
        $baseline = $hashHistory[0]
        for ($index = 1; $index -lt $hashHistory.Count; $index++) {
            $determinismResults = Compare-LegalCopilotManifestHashes -Baseline $baseline -Candidate $hashHistory[$index] -VariantName $variantName
            $cycleReports[$index].results += $determinismResults
        }
    }

    $allResults = @($cycleReports | ForEach-Object { $_.results } | ForEach-Object { $_ })
    $failedResults = @($allResults | Where-Object { -not $_.passed })
    [void]$variantReports.Add([ordered]@{
        variant = $variantName
        settingsPath = $settingsPath
        cycles = @($cycleReports.ToArray())
        failedCount = $failedResults.Count
    })
}

$report = [ordered]@{
    generatedOn = (Get-Date).ToString('o')
    retestCount = $RetestCount
    variants = @($variantReports.ToArray())
}

$reportPath = Join-Path -Path $outputBaseFullPath -ChildPath 'test-report.json'
Write-LegalCopilotJson -InputObject $report -Path $reportPath

$failed = @($variantReports | Where-Object { $_.failedCount -gt 0 })
if ($failed.Count -gt 0) {
    throw "Legal Copilot test harness detected failures. Review $reportPath for details."
}

Write-Host "Legal Copilot test harness completed successfully. Report: $reportPath"
