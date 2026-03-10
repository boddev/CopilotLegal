Set-StrictMode -Version Latest

function New-LegalCopilotTestResult {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [bool]$Passed,

        [Parameter(Mandatory)]
        [string]$Details
    )

    return [ordered]@{
        name = $Name
        passed = $Passed
        details = $Details
    }
}

function Get-LegalCopilotTestCatalog {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    return Read-LegalCopilotJson -Path $Path
}

function Get-LegalCopilotAgentByKey {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [string]$AgentKey
    )

    if (-not $Context.AgentIndex.ContainsKey($AgentKey)) {
        throw "Agent key '$AgentKey' was not found in the agent catalog."
    }

    return $Context.AgentIndex[$AgentKey]
}

function Get-LegalCopilotGeneratedManifest {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Package
    )

    return Read-LegalCopilotJson -Path $Package.declarativeManifestPath
}

function Get-LegalCopilotGeneratedAppManifest {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Package
    )

    return Read-LegalCopilotJson -Path $Package.manifestPath
}

function Test-LegalCopilotCommunicationMatrix {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$State,

        [Parameter(Mandatory)]
        [hashtable]$TestCatalog
    )

    $packageIndex = Get-LegalCopilotPackageStateIndex -State $State
    $results = New-Object System.Collections.Generic.List[object]

    foreach ($entry in $TestCatalog.communicationMatrix.GetEnumerator()) {
        $agentKey = [string]$entry.Key
        $expectedWorkerKeys = @($entry.Value)
        $agent = Get-LegalCopilotAgentByKey -Context $Context -AgentKey $agentKey
        $actualWorkerKeys = @($agent.workerAgentKeys)

        $missing = @($expectedWorkerKeys | Where-Object { $_ -notin $actualWorkerKeys })
        $unexpected = @($actualWorkerKeys | Where-Object { $_ -notin $expectedWorkerKeys })
        $passedCatalog = $missing.Count -eq 0 -and $unexpected.Count -eq 0

        $details = if ($passedCatalog) {
            'Agent catalog worker keys match the expected communication matrix.'
        }
        else {
            "Missing worker keys: $($missing -join ', '); unexpected worker keys: $($unexpected -join ', ')."
        }
        [void]$results.Add((New-LegalCopilotTestResult -Name "communication.catalog.$agentKey" -Passed $passedCatalog -Details $details))

        if (-not $packageIndex.ContainsKey($agentKey)) {
            [void]$results.Add((New-LegalCopilotTestResult -Name "communication.manifest.$agentKey" -Passed $false -Details 'Generated package not found for this agent.'))
            continue
        }

        $package = $packageIndex[$agentKey]
        $manifest = Get-LegalCopilotGeneratedManifest -Package $package
        $expectedWorkerIds = foreach ($workerKey in $expectedWorkerKeys) {
            $worker = Get-LegalCopilotAgentByKey -Context $Context -AgentKey $workerKey
            $workerRef = Get-LegalCopilotAgentRef -Context $Context -Agent $worker
            if ([string]$Context.Settings.Solution.ConnectedAgentReferenceMode -eq 'PublishedTitleId') {
                [string]$workerRef.PublishedTitleId
            }
            else {
                [string]$workerRef.DeclarativeAgentId
            }
        }
        $expectedWorkerIds = @($expectedWorkerIds | Where-Object { Test-LegalCopilotHasText -Value $_ })
        $actualWorkerIds = if ($manifest.Contains('worker_agents')) { @($manifest.worker_agents | ForEach-Object { [string]$_.id }) } else { @() }

        $missingIds = @($expectedWorkerIds | Where-Object { $_ -notin $actualWorkerIds })
        $unexpectedIds = @($actualWorkerIds | Where-Object { $_ -notin $expectedWorkerIds })
        $passedManifest = $missingIds.Count -eq 0 -and $unexpectedIds.Count -eq 0
        $manifestDetails = if ($passedManifest) {
            'Generated manifest worker agent ids match the expected communication matrix.'
        }
        else {
            "Missing worker ids: $($missingIds -join ', '); unexpected worker ids: $($unexpectedIds -join ', ')."
        }
        [void]$results.Add((New-LegalCopilotTestResult -Name "communication.manifest.$agentKey" -Passed $passedManifest -Details $manifestDetails))
    }

    return @($results.ToArray())
}

function Test-LegalCopilotSourceAuthority {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$State,

        [Parameter(Mandatory)]
        [hashtable]$TestCatalog
    )

    $packageIndex = Get-LegalCopilotPackageStateIndex -State $State
    $results = New-Object System.Collections.Generic.List[object]

    foreach ($entry in $TestCatalog.sourceAuthority.GetEnumerator()) {
        $agentKey = [string]$entry.Key
        $expected = $entry.Value
        $agent = Get-LegalCopilotAgentByKey -Context $Context -AgentKey $agentKey
        $profile = $agent.capabilityProfile
        $package = $packageIndex[$agentKey]
        $manifest = Get-LegalCopilotGeneratedManifest -Package $package
        $capabilityNames = if ($manifest.Contains('capabilities')) { @($manifest.capabilities | ForEach-Object { [string]$_.name }) } else { @() }

        $requiredCapabilitiesMissing = @(@($expected.requiredCapabilities) | Where-Object { $_ -notin $capabilityNames })
        $forbiddenCapabilitiesPresent = @(@($expected.forbiddenCapabilities) | Where-Object { $_ -in $capabilityNames })
        $requiredLibrariesMissing = @(@($expected.requiredLibraries) | Where-Object { $_ -notin @($profile.sharePointLibraries) })
        $requiredListsMissing = @(@($expected.requiredLists) | Where-Object { $_ -notin @($profile.sharePointLists) })
        $requiredWorkersMissing = @(@($expected.requiredWorkers) | Where-Object { $_ -notin @($agent.workerAgentKeys) })

        $passed = $requiredCapabilitiesMissing.Count -eq 0 -and
            $forbiddenCapabilitiesPresent.Count -eq 0 -and
            $requiredLibrariesMissing.Count -eq 0 -and
            $requiredListsMissing.Count -eq 0 -and
            $requiredWorkersMissing.Count -eq 0

        $details = if ($passed) {
            'Required capabilities, source scopes, and worker relationships are present.'
        }
        else {
            "Missing capabilities: $($requiredCapabilitiesMissing -join ', '); forbidden capabilities present: $($forbiddenCapabilitiesPresent -join ', '); missing libraries: $($requiredLibrariesMissing -join ', '); missing lists: $($requiredListsMissing -join ', '); missing workers: $($requiredWorkersMissing -join ', ')."
        }

        [void]$results.Add((New-LegalCopilotTestResult -Name "authority.$agentKey" -Passed $passed -Details $details))
    }

    return @($results.ToArray())
}

function Test-LegalCopilotInstructionContracts {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$TestCatalog
    )

    $results = New-Object System.Collections.Generic.List[object]

    foreach ($entry in $TestCatalog.sourceAuthority.GetEnumerator()) {
        $agentKey = [string]$entry.Key
        $expected = $entry.Value
        $agent = Get-LegalCopilotAgentByKey -Context $Context -AgentKey $agentKey
        $instructionPath = Join-Path -Path $Context.RootPath -ChildPath $agent.instructionsFile
        $instructionText = (Get-Content -LiteralPath $instructionPath -Raw -Encoding UTF8).ToLowerInvariant()

        $missingPhrases = @(@($expected.requiredPhrases) | Where-Object { $instructionText.IndexOf(([string]$_).ToLowerInvariant()) -lt 0 })
        $passed = $missingPhrases.Count -eq 0
        $details = if ($passed) {
            'Instruction contract phrases are present.'
        }
        else {
            "Missing required phrases: $($missingPhrases -join ', ')."
        }

        [void]$results.Add((New-LegalCopilotTestResult -Name "instructions.$agentKey" -Passed $passed -Details $details))
    }

    return @($results.ToArray())
}

function Get-LegalCopilotRoutePrediction {
    param(
        [Parameter(Mandatory)]
        [hashtable]$TestCatalog,

        [Parameter(Mandatory)]
        [string]$Prompt
    )

    $normalizedPrompt = $Prompt.ToLowerInvariant()
    $commandCenterRule = $TestCatalog.routingSignals.'legal-command-center'
    foreach ($pattern in @($commandCenterRule.strongSignals)) {
        if ($normalizedPrompt -match [string]$pattern) {
            return [ordered]@{
                agentKey = 'legal-command-center'
                score = 1000
            }
        }
    }

    $bestAgent = 'legal-command-center'
    $bestScore = [double]::NegativeInfinity
    $bestPriority = [int]::MinValue

    foreach ($entry in $TestCatalog.routingSignals.GetEnumerator()) {
        $agentKey = [string]$entry.Key
        $rule = $entry.Value
        $score = 0.0

        foreach ($pattern in @($rule.strongSignals)) {
            if ($normalizedPrompt -match [string]$pattern) {
                $score += 3.0
            }
        }

        foreach ($pattern in @($rule.signals)) {
            if ($normalizedPrompt -match [string]$pattern) {
                $score += 1.0
            }
        }

        foreach ($pattern in @($rule.exclusions)) {
            if ($normalizedPrompt -match [string]$pattern) {
                $score -= 4.0
            }
        }

        $priority = [int]$rule.priority
        if ($score -gt $bestScore -or ($score -eq $bestScore -and $priority -gt $bestPriority)) {
            $bestAgent = $agentKey
            $bestScore = $score
            $bestPriority = $priority
        }
    }

    if ($bestScore -le 0) {
        $bestAgent = 'legal-command-center'
        $bestScore = 0
    }

    return [ordered]@{
        agentKey = $bestAgent
        score = $bestScore
    }
}

function Test-LegalCopilotRoutingCases {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$TestCatalog
    )

    $results = New-Object System.Collections.Generic.List[object]

    foreach ($case in @($TestCatalog.routingCases)) {
        $prediction = Get-LegalCopilotRoutePrediction -TestCatalog $TestCatalog -Prompt ([string]$case.prompt)
        $passedRoute = [string]$prediction.agentKey -eq [string]$case.expectedAgent
        $routeDetails = if ($passedRoute) {
            "Prompt routed to the expected agent '$($case.expectedAgent)'."
        }
        else {
            "Prompt routed to '$($prediction.agentKey)' instead of '$($case.expectedAgent)'."
        }
        [void]$results.Add((New-LegalCopilotTestResult -Name "routing.$($case.id)" -Passed $passedRoute -Details $routeDetails))

        $expectedWorker = if ($case.Contains('expectedWorker')) { [string]$case.expectedWorker } else { '' }
        if (Test-LegalCopilotHasText -Value $expectedWorker) {
            $agent = Get-LegalCopilotAgentByKey -Context $Context -AgentKey ([string]$case.expectedAgent)
            $passedWorker = $expectedWorker -in @($agent.workerAgentKeys)
            $workerDetails = if ($passedWorker) {
                "Agent '$($case.expectedAgent)' can call worker '$expectedWorker'."
            }
            else {
                "Agent '$($case.expectedAgent)' cannot call expected worker '$expectedWorker'."
            }
            [void]$results.Add((New-LegalCopilotTestResult -Name "routing.worker.$($case.id)" -Passed $passedWorker -Details $workerDetails))
        }

        $expectedDelegatedAgent = if ($case.Contains('expectedDelegatedAgent')) { [string]$case.expectedDelegatedAgent } else { '' }
        if (Test-LegalCopilotHasText -Value $expectedDelegatedAgent) {
            $commandCenter = Get-LegalCopilotAgentByKey -Context $Context -AgentKey 'legal-command-center'
            $passedDelegate = $expectedDelegatedAgent -in @($commandCenter.workerAgentKeys)
            $delegateDetails = if ($passedDelegate) {
                "Command Center can delegate to '$expectedDelegatedAgent'."
            }
            else {
                "Command Center cannot delegate to expected agent '$expectedDelegatedAgent'."
            }
            [void]$results.Add((New-LegalCopilotTestResult -Name "routing.delegate.$($case.id)" -Passed $passedDelegate -Details $delegateDetails))
        }
    }

    return @($results.ToArray())
}

function Get-LegalCopilotManifestHashes {
    param(
        [Parameter(Mandatory)]
        [hashtable]$State
    )

    $hashes = [ordered]@{}
    foreach ($package in $State.packages) {
        $hashes[$package.agentKey] = [ordered]@{
            appManifest = (Get-FileHash -LiteralPath $package.manifestPath -Algorithm SHA256).Hash
            declarativeManifest = (Get-FileHash -LiteralPath $package.declarativeManifestPath -Algorithm SHA256).Hash
        }
    }

    return $hashes
}

function Compare-LegalCopilotManifestHashes {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Baseline,

        [Parameter(Mandatory)]
        [hashtable]$Candidate,

        [Parameter(Mandatory)]
        [string]$VariantName
    )

    $results = New-Object System.Collections.Generic.List[object]

    foreach ($agentKey in $Baseline.Keys) {
        $baselineEntry = $Baseline[$agentKey]
        $candidateEntry = $Candidate[$agentKey]
        if ($null -eq $candidateEntry) {
            [void]$results.Add((New-LegalCopilotTestResult -Name "determinism.$VariantName.$agentKey" -Passed $false -Details 'Candidate hash set is missing this agent.'))
            continue
        }

        $passed = $baselineEntry.appManifest -eq $candidateEntry.appManifest -and
            $baselineEntry.declarativeManifest -eq $candidateEntry.declarativeManifest

        $details = if ($passed) {
            'Manifest hashes are stable across retest cycles.'
        }
        else {
            'Manifest hashes changed between retest cycles.'
        }

        [void]$results.Add((New-LegalCopilotTestResult -Name "determinism.$VariantName.$agentKey" -Passed $passed -Details $details))
    }

    return @($results.ToArray())
}
