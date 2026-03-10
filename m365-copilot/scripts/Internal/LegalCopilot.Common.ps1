Set-StrictMode -Version Latest

function Test-LegalCopilotHasText {
    param(
        [AllowNull()]
        [string]$Value
    )

    return -not [string]::IsNullOrWhiteSpace($Value)
}

function ConvertTo-LegalCopilotHashtable {
    param(
        [AllowNull()]
        [object]$InputObject
    )

    if ($null -eq $InputObject) {
        return $null
    }

    if ($InputObject -is [System.Collections.IDictionary]) {
        $dictionary = [ordered]@{}
        foreach ($key in $InputObject.Keys) {
            $dictionary[$key] = ConvertTo-LegalCopilotHashtable -InputObject $InputObject[$key]
        }
        return $dictionary
    }

    if ($InputObject -is [pscustomobject]) {
        $dictionary = [ordered]@{}
        foreach ($property in $InputObject.PSObject.Properties) {
            $dictionary[$property.Name] = ConvertTo-LegalCopilotHashtable -InputObject $property.Value
        }
        return $dictionary
    }

    if ($InputObject -is [System.Collections.IEnumerable] -and $InputObject -isnot [string]) {
        $items = New-Object System.Collections.Generic.List[object]
        foreach ($item in $InputObject) {
            [void]$items.Add((ConvertTo-LegalCopilotHashtable -InputObject $item))
        }
        return @($items.ToArray())
    }

    return $InputObject
}

function Get-LegalCopilotCollection {
    param(
        [AllowNull()]
        [object]$Value
    )

    if ($null -eq $Value) {
        return @()
    }

    return @($Value)
}

function Get-LegalCopilotCollectionCount {
    param(
        [AllowNull()]
        [object]$Value
    )

    $count = 0
    foreach ($item in @($Value)) {
        if ($null -ne $item) {
            $count++
        }
    }

    return $count
}

function Read-LegalCopilotJson {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "JSON file not found: $Path"
    }

    $json = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
    return ConvertTo-LegalCopilotHashtable -InputObject ($json | ConvertFrom-Json -Depth 100)
}

function Write-LegalCopilotJson {
    param(
        [Parameter(Mandatory)]
        [object]$InputObject,

        [Parameter(Mandatory)]
        [string]$Path
    )

    $directory = Split-Path -Path $Path -Parent
    if (Test-LegalCopilotHasText -Value $directory -and -not (Test-Path -LiteralPath $directory)) {
        [void](New-Item -ItemType Directory -Path $directory -Force)
    }

    $json = $InputObject | ConvertTo-Json -Depth 100
    Set-Content -LiteralPath $Path -Value $json -Encoding UTF8
}

function New-LegalCopilotDirectory {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        [void](New-Item -ItemType Directory -Path $Path -Force)
    }
}

function Get-LegalCopilotAgentIndex {
    param(
        [Parameter(Mandatory)]
        [hashtable]$AgentCatalog
    )

    $index = @{}
    foreach ($agent in $AgentCatalog.agents) {
        $index[$agent.key] = $agent
    }

    return $index
}

function Get-LegalCopilotHashtableValue {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Hashtable,

        [Parameter(Mandatory)]
        [string]$Key,

        [AllowNull()]
        [object]$Default = $null
    )

    if ($Hashtable.Contains($Key)) {
        return $Hashtable[$Key]
    }

    return $Default
}

function Get-LegalCopilotExistingState {
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        return [ordered]@{
            appIds = @{}
            packages = @()
        }
    }

    return Read-LegalCopilotJson -Path $Path
}

function Get-LegalCopilotPackageStateIndex {
    param(
        [Parameter(Mandatory)]
        [hashtable]$State
    )

    $index = @{}
    foreach ($package in $State.packages) {
        $index[$package.agentKey] = $package
    }

    return $index
}

function New-LegalCopilotBuildContext {
    param(
        [Parameter(Mandatory)]
        [string]$RootPath,

        [Parameter(Mandatory)]
        [string]$SettingsPath,

        [Parameter(Mandatory)]
        [string]$OutputPath,

        [Parameter(Mandatory)]
        [bool]$AllowModuleInstall
    )

    $resolvedRoot = (Resolve-Path -LiteralPath $RootPath).Path

    $resolvedSettingsPath = $SettingsPath
    if (-not [System.IO.Path]::IsPathRooted($resolvedSettingsPath)) {
        $resolvedSettingsPath = Join-Path -Path $resolvedRoot -ChildPath $resolvedSettingsPath
    }
    $resolvedSettingsPath = (Resolve-Path -LiteralPath $resolvedSettingsPath).Path

    $resolvedOutputPath = $OutputPath
    if (-not [System.IO.Path]::IsPathRooted($resolvedOutputPath)) {
        $resolvedOutputPath = Join-Path -Path $resolvedRoot -ChildPath $resolvedOutputPath
    }

    New-LegalCopilotDirectory -Path $resolvedOutputPath
    $packagesPath = Join-Path -Path $resolvedOutputPath -ChildPath 'packages'
    New-LegalCopilotDirectory -Path $packagesPath

    $agentCatalogPath = Join-Path -Path $resolvedRoot -ChildPath 'config\AgentCatalog.json'
    $provisioningPath = Join-Path -Path $resolvedRoot -ChildPath 'config\SharePointProvisioning.json'
    $statePath = Join-Path -Path $resolvedOutputPath -ChildPath 'deployment-state.json'
    $validationPath = Join-Path -Path $resolvedOutputPath -ChildPath 'validation-report.json'

    $settings = Import-PowerShellDataFile -Path $resolvedSettingsPath
    $settingsHashtable = ConvertTo-LegalCopilotHashtable -InputObject $settings
    $agentCatalog = Read-LegalCopilotJson -Path $agentCatalogPath
    $provisioning = Read-LegalCopilotJson -Path $provisioningPath
    $existingState = Get-LegalCopilotExistingState -Path $statePath

    return [pscustomobject]@{
        RootPath = $resolvedRoot
        SettingsPath = $resolvedSettingsPath
        OutputPath = $resolvedOutputPath
        PackagesPath = $packagesPath
        AgentCatalogPath = $agentCatalogPath
        ProvisioningPath = $provisioningPath
        StatePath = $statePath
        ValidationPath = $validationPath
        AllowModuleInstall = $AllowModuleInstall
        Settings = $settingsHashtable
        AgentCatalog = $agentCatalog
        AgentIndex = (Get-LegalCopilotAgentIndex -AgentCatalog $agentCatalog)
        Provisioning = $provisioning
        ExistingState = $existingState
    }
}

function Save-LegalCopilotState {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$State
    )

    Write-LegalCopilotJson -InputObject $State -Path $Context.StatePath
}

function Get-LegalCopilotAgentRef {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$Agent
    )

    $settingsRef = $Agent.settingsRef
    if (-not $Context.Settings.AgentRefs.Contains($settingsRef)) {
        throw "Settings.AgentRefs.$settingsRef is missing."
    }

    return $Context.Settings.AgentRefs[$settingsRef]
}

function Get-LegalCopilotAppId {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$Agent,

        [Parameter(Mandatory)]
        [hashtable]$State
    )

    $agentRef = Get-LegalCopilotAgentRef -Context $Context -Agent $Agent
    $configuredAppId = $agentRef.AppId
    $discard = [Guid]::Empty

    if (Test-LegalCopilotHasText -Value $configuredAppId) {
        if (-not [Guid]::TryParse($configuredAppId, [ref]$discard)) {
            throw "The AppId configured for $($Agent.key) is not a valid GUID: $configuredAppId"
        }

        $State.appIds[$Agent.key] = $configuredAppId
        return $configuredAppId
    }

    if ($State.appIds.Contains($Agent.key)) {
        $existing = [string]$State.appIds[$Agent.key]
        if (-not [Guid]::TryParse($existing, [ref]$discard)) {
            throw "The existing state contains an invalid AppId for $($Agent.key): $existing"
        }

        return $existing
    }

    $generated = ([Guid]::NewGuid()).Guid
    $State.appIds[$Agent.key] = $generated
    return $generated
}

function Get-LegalCopilotDisplayName {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Agent,

        [Parameter(Mandatory)]
        [hashtable]$Settings,

        [Parameter(Mandatory)]
        [int]$MaxLength,

        [Parameter(Mandatory)]
        [string]$NameProperty
    )

    $baseName = [string]$Agent[$NameProperty]
    $suffix = [string]$Settings.Solution.AppNameSuffix
    $value = $baseName

    if (Test-LegalCopilotHasText -Value $suffix) {
        $value = "$baseName $suffix".Trim()
    }

    if ($value.Length -gt $MaxLength) {
        $truncated = $value.Substring(0, $MaxLength).Trim()
        Write-Warning "Truncating '$value' to '$truncated' to satisfy a maximum length of $MaxLength."
        return $truncated
    }

    return $value
}

function Get-LegalCopilotCapabilityUrls {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$CapabilityProfile
    )

    $siteUrl = [string]$Context.Settings.SharePoint.SiteUrl
    if (-not (Test-LegalCopilotHasText -Value $siteUrl)) {
        throw 'Settings.SharePoint.SiteUrl is required.'
    }

    $siteUrl = $siteUrl.TrimEnd('/')
    $urls = New-Object System.Collections.Generic.List[string]

    foreach ($libraryKey in @((Get-LegalCopilotHashtableValue -Hashtable $CapabilityProfile -Key 'sharePointLibraries' -Default @()))) {
        $definition = $Context.Provisioning.libraries | Where-Object { $_.key -eq $libraryKey } | Select-Object -First 1
        if ($null -eq $definition) {
            throw "SharePoint library definition '$libraryKey' was not found in SharePointProvisioning.json."
        }

        [void]$urls.Add("$siteUrl/$($definition.urlSegment)")
    }

    foreach ($listKey in @((Get-LegalCopilotHashtableValue -Hashtable $CapabilityProfile -Key 'sharePointLists' -Default @()))) {
        $definition = $Context.Provisioning.lists | Where-Object { $_.key -eq $listKey } | Select-Object -First 1
        if ($null -eq $definition) {
            throw "SharePoint list definition '$listKey' was not found in SharePointProvisioning.json."
        }

        [void]$urls.Add("$siteUrl/$($definition.urlSegment)")
    }

    return @($urls.ToArray() | Select-Object -Unique)
}

function New-LegalCopilotCapabilities {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$Agent
    )

    $profile = $Agent.capabilityProfile
    $capabilities = New-Object System.Collections.Generic.List[object]

    $sharePointUrls = Get-LegalCopilotCapabilityUrls -Context $Context -CapabilityProfile $profile
    if ($sharePointUrls.Count -gt 0) {
        $itemsByUrl = foreach ($url in $sharePointUrls) {
            [ordered]@{ url = $url }
        }

        [void]$capabilities.Add([ordered]@{
            name = 'OneDriveAndSharePoint'
            items_by_url = $itemsByUrl
        })
    }

    $emailProfileKey = [string](Get-LegalCopilotHashtableValue -Hashtable $profile -Key 'emailProfileKey' -Default '')
    if (Test-LegalCopilotHasText -Value $emailProfileKey) {
        $mailboxKey = $emailProfileKey
        if (-not $Context.Settings.Mailboxes.Contains($mailboxKey)) {
            throw "Settings.Mailboxes.$mailboxKey is missing."
        }

        $mailbox = $Context.Settings.Mailboxes[$mailboxKey]
        $emailCapability = [ordered]@{
            name = 'Email'
        }

        if (Test-LegalCopilotHasText -Value ([string]$mailbox.Address)) {
            $emailCapability.shared_mailbox = [string]$mailbox.Address
        }

        $folders = foreach ($folderId in @($mailbox.FolderIds)) {
            if (Test-LegalCopilotHasText -Value ([string]$folderId)) {
                [ordered]@{ folder_id = [string]$folderId }
            }
        }

        if ((Get-LegalCopilotCollectionCount -Value $folders) -gt 0) {
            $emailCapability.folders = $folders
        }

        [void]$capabilities.Add($emailCapability)
    }

    $teamUrls = New-Object System.Collections.Generic.List[string]
    foreach ($channelKey in @((Get-LegalCopilotHashtableValue -Hashtable $profile -Key 'teamsChannelKeys' -Default @()))) {
        if (-not $Context.Settings.TeamsChannels.Contains($channelKey)) {
            throw "Settings.TeamsChannels.$channelKey is missing."
        }

        foreach ($url in @($Context.Settings.TeamsChannels[$channelKey])) {
            if (Test-LegalCopilotHasText -Value ([string]$url)) {
                [void]$teamUrls.Add([string]$url)
            }
        }
    }

    $teamUrls = @($teamUrls.ToArray() | Select-Object -Unique | Select-Object -First 5)
    if ($teamUrls.Count -gt 0) {
        [void]$capabilities.Add([ordered]@{
            name = 'TeamsMessages'
            urls = ($teamUrls | ForEach-Object { [ordered]@{ url = $_ } })
        })
    }

    $meetingItems = New-Object System.Collections.Generic.List[object]
    foreach ($meetingKey in @((Get-LegalCopilotHashtableValue -Hashtable $profile -Key 'meetingKeys' -Default @()))) {
        if (-not $Context.Settings.Meetings.Contains($meetingKey)) {
            throw "Settings.Meetings.$meetingKey is missing."
        }

        foreach ($meeting in @($Context.Settings.Meetings[$meetingKey])) {
            if (-not (Test-LegalCopilotHasText -Value ([string]$meeting.Id))) {
                continue
            }

            [void]$meetingItems.Add([ordered]@{
                id = [string]$meeting.Id
                is_series = [bool]$meeting.IsSeries
            })
        }
    }

    if ($meetingItems.Count -gt 0) {
        [void]$capabilities.Add([ordered]@{
            name = 'Meetings'
            items_by_id = @($meetingItems.ToArray())
        })
    }

    if ([bool](Get-LegalCopilotHashtableValue -Hashtable $profile -Key 'enablePeople' -Default $false)) {
        $peopleCapability = [ordered]@{
            name = 'People'
        }

        $includeRelatedContent = [bool](Get-LegalCopilotHashtableValue -Hashtable $profile -Key 'includeRelatedPeopleContent' -Default $false)
        if ($includeRelatedContent) {
            $peopleCapability.include_related_content = $true
        }

        [void]$capabilities.Add($peopleCapability)
    }

    $webSources = New-Object System.Collections.Generic.List[string]
    foreach ($sourceKey in @((Get-LegalCopilotHashtableValue -Hashtable $profile -Key 'webSourceKeys' -Default @()))) {
        if (-not $Context.Settings.WebSources.Contains($sourceKey)) {
            throw "Settings.WebSources.$sourceKey is missing."
        }

        $url = [string]$Context.Settings.WebSources[$sourceKey]
        if (Test-LegalCopilotHasText -Value $url) {
            [void]$webSources.Add($url)
        }
    }

    $webSources = @($webSources.ToArray() | Select-Object -Unique | Select-Object -First 4)
    if ($webSources.Count -gt 0) {
        [void]$capabilities.Add([ordered]@{
            name = 'WebSearch'
            sites = ($webSources | ForEach-Object { [ordered]@{ url = $_ } })
        })
    }

    $connectors = New-Object System.Collections.Generic.List[object]
    foreach ($connectorKey in @((Get-LegalCopilotHashtableValue -Hashtable $profile -Key 'graphConnectorKeys' -Default @()))) {
        if (-not $Context.Settings.GraphConnectors.Contains($connectorKey)) {
            throw "Settings.GraphConnectors.$connectorKey is missing."
        }

        $connectionId = [string]$Context.Settings.GraphConnectors[$connectorKey]
        if (Test-LegalCopilotHasText -Value $connectionId) {
            [void]$connectors.Add([ordered]@{ connection_id = $connectionId })
        }
    }

    if ($connectors.Count -gt 0) {
        [void]$capabilities.Add([ordered]@{
            name = 'GraphConnectors'
            connections = @($connectors.ToArray())
        })
    }

    return @($capabilities.ToArray())
}

function Get-LegalCopilotWorkerReferences {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$Agent
    )

    $mode = [string]$Context.Settings.Solution.ConnectedAgentReferenceMode
    if (-not (Test-LegalCopilotHasText -Value $mode)) {
        $mode = 'ManifestId'
    }

    $items = New-Object System.Collections.Generic.List[object]
    $warnings = New-Object System.Collections.Generic.List[string]

    foreach ($workerKey in @($Agent.workerAgentKeys)) {
        if (-not $Context.AgentIndex.ContainsKey($workerKey)) {
            throw "Worker agent '$workerKey' referenced by '$($Agent.key)' was not found in AgentCatalog.json."
        }

        $worker = $Context.AgentIndex[$workerKey]
        $workerRef = Get-LegalCopilotAgentRef -Context $Context -Agent $worker

        $value = $null
        if ($mode -eq 'PublishedTitleId') {
            $value = [string]$workerRef.PublishedTitleId
            if (-not (Test-LegalCopilotHasText -Value $value)) {
                [void]$warnings.Add("Missing PublishedTitleId for worker agent '$workerKey'. The worker reference was skipped.")
            }
        }
        else {
            $value = [string]$workerRef.DeclarativeAgentId
            if (-not (Test-LegalCopilotHasText -Value $value)) {
                [void]$warnings.Add("Missing DeclarativeAgentId for worker agent '$workerKey'. The worker reference was skipped.")
            }
        }

        if (Test-LegalCopilotHasText -Value $value) {
            [void]$items.Add([ordered]@{ id = $value })
        }
    }

    return [pscustomobject]@{
        Items = @($items.ToArray())
        Warnings = @($warnings.ToArray())
    }
}

function Get-LegalCopilotSensitivityLabelId {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$Agent
    )

    $agentRef = Get-LegalCopilotAgentRef -Context $Context -Agent $Agent
    $labelKey = [string]$agentRef.SensitivityLabelKey
    if (-not (Test-LegalCopilotHasText -Value $labelKey)) {
        return $null
    }

    if (-not $Context.Settings.SensitivityLabels.Contains($labelKey)) {
        throw "Settings.SensitivityLabels.$labelKey is missing."
    }

    $labelId = [string]$Context.Settings.SensitivityLabels[$labelKey]
    if (-not (Test-LegalCopilotHasText -Value $labelId)) {
        return $null
    }

    return $labelId
}

function New-LegalCopilotDeclarativeManifest {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$Agent
    )

    $agentRef = Get-LegalCopilotAgentRef -Context $Context -Agent $Agent
    $instructionsPath = Join-Path -Path $Context.RootPath -ChildPath $Agent.instructionsFile
    if (-not (Test-Path -LiteralPath $instructionsPath)) {
        throw "Instruction file not found: $instructionsPath"
    }

    $instructions = (Get-Content -LiteralPath $instructionsPath -Raw -Encoding UTF8).Trim()
    if ($instructions.Length -gt 8000) {
        throw "Instructions for agent '$($Agent.key)' exceed the 8,000-character manifest limit."
    }

    $manifest = [ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/copilot/declarative-agent/v1.6/schema.json'
        version = 'v1.6'
        id = [string]$agentRef.DeclarativeAgentId
        name = (Get-LegalCopilotDisplayName -Agent $Agent -Settings $Context.Settings -MaxLength 100 -NameProperty 'fullName')
        description = [string]$Agent.descriptionFull
        disclaimer = [ordered]@{
            text = [string]$Context.AgentCatalog.universalDisclaimer
        }
        instructions = $instructions
    }

    $sensitivityLabelId = Get-LegalCopilotSensitivityLabelId -Context $Context -Agent $Agent
    if (Test-LegalCopilotHasText -Value $sensitivityLabelId) {
        $manifest.sensitivity_label = [ordered]@{ id = $sensitivityLabelId }
    }

    if ([bool]$Agent.behavior.discourageModelKnowledge) {
        $manifest.behavior_overrides = [ordered]@{
            special_instructions = [ordered]@{
                discourage_model_knowledge = $true
            }
        }
    }

    $capabilities = New-LegalCopilotCapabilities -Context $Context -Agent $Agent
    if ($capabilities.Count -gt 0) {
        $manifest.capabilities = $capabilities
    }

    $conversationStarters = foreach ($starter in @($Agent.conversationStarters)) {
        [ordered]@{
            title = [string]$starter.title
            text = [string]$starter.text
        }
    }
    if ($conversationStarters.Count -gt 0) {
        $manifest.conversation_starters = $conversationStarters
    }

    $workerReferences = Get-LegalCopilotWorkerReferences -Context $Context -Agent $Agent
    if ($workerReferences.Items.Count -gt 0) {
        $manifest.worker_agents = $workerReferences.Items
    }

    return [pscustomobject]@{
        Manifest = $manifest
        Warnings = $workerReferences.Warnings
    }
}

function New-LegalCopilotAppManifest {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$Agent,

        [Parameter(Mandatory)]
        [string]$AppId
    )

    $developer = $Context.Settings.Solution.Developer

    return [ordered]@{
        '$schema' = 'https://developer.microsoft.com/json-schemas/teams/vDevPreview/MicrosoftTeams.schema.json'
        manifestVersion = 'devPreview'
        id = $AppId
        version = [string]$Context.Settings.Solution.AppVersion
        developer = [ordered]@{
            name = [string]$developer.Name
            websiteUrl = [string]$developer.WebsiteUrl
            privacyUrl = [string]$developer.PrivacyUrl
            termsOfUseUrl = [string]$developer.TermsOfUseUrl
        }
        icons = [ordered]@{
            color = 'color.png'
            outline = 'outline.png'
        }
        name = [ordered]@{
            short = (Get-LegalCopilotDisplayName -Agent $Agent -Settings $Context.Settings -MaxLength 30 -NameProperty 'shortName')
            full = (Get-LegalCopilotDisplayName -Agent $Agent -Settings $Context.Settings -MaxLength 100 -NameProperty 'fullName')
        }
        description = [ordered]@{
            short = [string]$Agent.descriptionShort
            full = [string]$Agent.descriptionFull
        }
        accentColor = [string]$Context.Settings.Solution.AccentColor
        copilotExtensions = [ordered]@{
            declarativeCopilots = @(
                [ordered]@{
                    id = [string]$Agent.manifestReferenceId
                    file = 'declarative-agent.json'
                }
            )
        }
        permissions = @(
            'identity',
            'messageTeamMembers'
        )
    }
}

function New-LegalCopilotPackages {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context
    )

    $state = ConvertTo-LegalCopilotHashtable -InputObject $Context.ExistingState
    if (-not $state.Contains('appIds')) {
        $state.appIds = @{}
    }
    if (-not $state.Contains('packages')) {
        $state.packages = @()
    }

    $previousPackages = Get-LegalCopilotPackageStateIndex -State $state
    $newPackages = New-Object System.Collections.Generic.List[object]

    $assetsPath = Join-Path -Path $Context.RootPath -ChildPath 'assets\icons'
    $colorIcon = Join-Path -Path $assetsPath -ChildPath 'color.png'
    $outlineIcon = Join-Path -Path $assetsPath -ChildPath 'outline.png'

    if (-not (Test-Path -LiteralPath $colorIcon)) {
        throw "Color icon not found: $colorIcon"
    }
    if (-not (Test-Path -LiteralPath $outlineIcon)) {
        throw "Outline icon not found: $outlineIcon"
    }

    foreach ($agent in $Context.AgentCatalog.agents) {
        $packagePath = Join-Path -Path $Context.PackagesPath -ChildPath $agent.key
        if (Test-Path -LiteralPath $packagePath) {
            Remove-Item -LiteralPath $packagePath -Recurse -Force
        }
        New-LegalCopilotDirectory -Path $packagePath

        $appId = Get-LegalCopilotAppId -Context $Context -Agent $agent -State $state
        $declarativeManifestResult = New-LegalCopilotDeclarativeManifest -Context $Context -Agent $agent
        $appManifest = New-LegalCopilotAppManifest -Context $Context -Agent $agent -AppId $appId

        $manifestPath = Join-Path -Path $packagePath -ChildPath 'manifest.json'
        $declarativeManifestPath = Join-Path -Path $packagePath -ChildPath 'declarative-agent.json'
        Write-LegalCopilotJson -InputObject $appManifest -Path $manifestPath
        Write-LegalCopilotJson -InputObject $declarativeManifestResult.Manifest -Path $declarativeManifestPath

        $zipPath = Join-Path -Path $Context.PackagesPath -ChildPath "$($agent.key).zip"
        if (Test-Path -LiteralPath $zipPath) {
            Remove-Item -LiteralPath $zipPath -Force
        }

        $previousProgressPreference = $ProgressPreference
        try {
            $ProgressPreference = 'SilentlyContinue'
            Copy-Item -LiteralPath $colorIcon -Destination (Join-Path -Path $packagePath -ChildPath 'color.png') -Force
            Copy-Item -LiteralPath $outlineIcon -Destination (Join-Path -Path $packagePath -ChildPath 'outline.png') -Force
            Compress-Archive -Path (Join-Path -Path $packagePath -ChildPath '*') -DestinationPath $zipPath -Force
        }
        finally {
            $ProgressPreference = $previousProgressPreference
        }

        $previousPackage = $null
        if ($previousPackages.ContainsKey($agent.key)) {
            $previousPackage = $previousPackages[$agent.key]
        }

        $agentRef = Get-LegalCopilotAgentRef -Context $Context -Agent $agent
        $packageEntry = [ordered]@{
            agentKey = $agent.key
            displayName = (Get-LegalCopilotDisplayName -Agent $agent -Settings $Context.Settings -MaxLength 100 -NameProperty 'fullName')
            appId = $appId
            declarativeAgentId = [string]$agentRef.DeclarativeAgentId
            publishedTitleId = [string]$agentRef.PublishedTitleId
            packageFolder = $packagePath
            zipPath = $zipPath
            manifestPath = $manifestPath
            declarativeManifestPath = $declarativeManifestPath
            catalogAppId = if ($null -ne $previousPackage) { [string]$previousPackage.catalogAppId } else { '' }
            publishStatus = if ($null -ne $previousPackage) { [string]$previousPackage.publishStatus } else { 'Built' }
            installTargets = if ($null -ne $previousPackage -and $previousPackage.Contains('installTargets')) { $previousPackage.installTargets } else { [ordered]@{ users = @(); teams = @(); chats = @() } }
            warnings = @($declarativeManifestResult.Warnings)
        }

        [void]$newPackages.Add($packageEntry)
    }

    $state.generatedOn = (Get-Date).ToString('o')
    $state.connectedAgentReferenceMode = [string]$Context.Settings.Solution.ConnectedAgentReferenceMode
    $state.siteUrl = [string]$Context.Settings.SharePoint.SiteUrl
    $state.packages = @($newPackages.ToArray())

    Save-LegalCopilotState -Context $Context -State $state
    return $state
}

function Test-LegalCopilotPackages {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$State,

        [Parameter(Mandatory)]
        [bool]$ThrowOnFailure
    )

    $results = New-Object System.Collections.Generic.List[object]
    $hasErrors = $false

    foreach ($package in $State.packages) {
        $errors = New-Object System.Collections.Generic.List[string]
        $warnings = New-Object System.Collections.Generic.List[string]

        if (-not (Test-Path -LiteralPath $package.manifestPath)) {
            [void]$errors.Add("App manifest missing: $($package.manifestPath)")
        }

        if (-not (Test-Path -LiteralPath $package.declarativeManifestPath)) {
            [void]$errors.Add("Declarative agent manifest missing: $($package.declarativeManifestPath)")
        }

        if (-not (Test-Path -LiteralPath $package.zipPath)) {
            [void]$errors.Add("Package zip missing: $($package.zipPath)")
        }

        if ($errors.Count -eq 0) {
            $appManifest = Read-LegalCopilotJson -Path $package.manifestPath
            $declarativeManifest = Read-LegalCopilotJson -Path $package.declarativeManifestPath

            if ([string]$appManifest.id -ne [string]$package.appId) {
                [void]$errors.Add('App manifest id does not match package appId.')
            }

            if ([string]$declarativeManifest.version -ne 'v1.6') {
                [void]$errors.Add('Declarative manifest version is not v1.6.')
            }

            if (-not (Test-LegalCopilotHasText -Value ([string]$declarativeManifest.instructions))) {
                [void]$errors.Add('Declarative manifest instructions are empty.')
            }
            elseif ([string]$declarativeManifest.instructions.Length -gt 8000) {
                [void]$errors.Add('Declarative manifest instructions exceed the 8,000-character limit.')
            }

            if ($declarativeManifest.Contains('conversation_starters') -and $declarativeManifest.conversation_starters.Count -gt 12) {
                [void]$errors.Add('Declarative manifest contains more than 12 conversation starters.')
            }

            if ($declarativeManifest.Contains('capabilities')) {
                $names = @($declarativeManifest.capabilities | ForEach-Object { $_.name })
                $duplicateNames = $names | Group-Object | Where-Object { $_.Count -gt 1 }
                foreach ($duplicateName in $duplicateNames) {
                    [void]$errors.Add("Duplicate capability name found: $($duplicateName.Name)")
                }
            }

            if ([string]$appManifest.name.short.Length -gt 30) {
                [void]$errors.Add('App manifest short name exceeds 30 characters.')
            }

            if ([string]$appManifest.description.short.Length -gt 80) {
                [void]$warnings.Add('App manifest short description exceeds 80 characters and should be reviewed.')
            }
        }

        foreach ($warning in @($package.warnings)) {
            [void]$warnings.Add([string]$warning)
        }

        $result = [ordered]@{
            agentKey = $package.agentKey
            valid = ($errors.Count -eq 0)
            errors = @($errors.ToArray())
            warnings = @($warnings.ToArray())
        }

        if ($errors.Count -gt 0) {
            $hasErrors = $true
        }

        [void]$results.Add($result)
    }

    $report = [ordered]@{
        validatedOn = (Get-Date).ToString('o')
        results = @($results.ToArray())
    }
    Write-LegalCopilotJson -InputObject $report -Path $Context.ValidationPath

    if ($ThrowOnFailure -and $hasErrors) {
        throw "Package validation failed. Review $($Context.ValidationPath) for details."
    }

    return $report
}

function Ensure-LegalCopilotModule {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [bool]$AllowInstall
    )

    if (-not (Get-Module -ListAvailable -Name $Name)) {
        if (-not $AllowInstall) {
            throw "Required PowerShell module '$Name' is not installed."
        }

        Install-Module -Name $Name -Scope CurrentUser -Force -AllowClobber
    }

    Import-Module -Name $Name -ErrorAction Stop
}

function Get-LegalCopilotPnPConnectionParameters {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [string]$Url,

        [Parameter(Mandatory)]
        [string[]]$Scopes
    )

    $parameters = @{
        Url = $Url
        Interactive = $true
    }

    $distinctScopes = @($Scopes | Where-Object { Test-LegalCopilotHasText -Value $_ } | Select-Object -Unique)
    if ($distinctScopes.Count -gt 0) {
        $parameters.Scopes = $distinctScopes
    }

    $clientId = $null
    if ($Context.Settings.Contains('Authentication') -and $Context.Settings.Authentication.Contains('PnPClientId')) {
        $clientId = [string]$Context.Settings.Authentication.PnPClientId
    }

    if (Test-LegalCopilotHasText -Value $clientId) {
        $parameters.ClientId = $clientId
    }

    return $parameters
}

function Connect-LegalCopilotPnP {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [ValidateSet('Site', 'Admin')]
        [string]$Target,

        [string[]]$AdditionalScopes = @()
    )

    Ensure-LegalCopilotModule -Name 'PnP.PowerShell' -AllowInstall $Context.AllowModuleInstall

    $baseScopes = @('Sites.FullControl.All')
    if ($Target -eq 'Admin') {
        $url = [string]$Context.Settings.SharePoint.AdminUrl
        if (-not (Test-LegalCopilotHasText -Value $url)) {
            throw 'Settings.SharePoint.AdminUrl is required for admin-scope operations.'
        }
    }
    else {
        $url = [string]$Context.Settings.SharePoint.SiteUrl
        if (-not (Test-LegalCopilotHasText -Value $url)) {
            throw 'Settings.SharePoint.SiteUrl is required for site-scope operations.'
        }
    }

    $parameters = Get-LegalCopilotPnPConnectionParameters -Context $Context -Url $url -Scopes ($baseScopes + $AdditionalScopes)
    Connect-PnPOnline @parameters
}

function Ensure-LegalCopilotSite {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context
    )

    $siteUrl = [string]$Context.Settings.SharePoint.SiteUrl
    if (-not (Test-LegalCopilotHasText -Value $siteUrl)) {
        throw 'Settings.SharePoint.SiteUrl is required.'
    }

    try {
        Connect-LegalCopilotPnP -Context $Context -Target Site
        [void](Get-PnPWeb)
        return $siteUrl
    }
    catch {
        if (-not [bool]$Context.Settings.SharePoint.CreateSiteIfMissing) {
            throw
        }
    }

    Connect-LegalCopilotPnP -Context $Context -Target Admin
    $siteTitle = [string]$Context.Settings.SharePoint.SiteTitle
    $siteOwner = [string]$Context.Settings.SharePoint.SiteOwnerUpn

    if (-not (Test-LegalCopilotHasText -Value $siteTitle)) {
        throw 'Settings.SharePoint.SiteTitle is required when CreateSiteIfMissing is enabled.'
    }

    if (-not (Test-LegalCopilotHasText -Value $siteOwner)) {
        throw 'Settings.SharePoint.SiteOwnerUpn is required when CreateSiteIfMissing is enabled.'
    }

    [void](New-PnPSite -Type TeamSiteWithoutMicrosoft365Group -Title $siteTitle -Url $siteUrl -Owner $siteOwner)
    Connect-LegalCopilotPnP -Context $Context -Target Site
    [void](Get-PnPWeb)
    return $siteUrl
}

function Ensure-LegalCopilotListOrLibrary {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Definition,

        [Parameter(Mandatory)]
        [bool]$IsLibrary
    )

    $existing = Get-PnPList -Identity $Definition.title -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        $template = if ($IsLibrary) { 'DocumentLibrary' } else { 'GenericList' }
        $parameters = @{
            Title = $Definition.title
            Template = $template
            Url = $Definition.urlSegment
        }

        if ($IsLibrary -and $Definition.enableVersioning) {
            $parameters.EnableVersioning = $true
        }

        [void](New-PnPList @parameters)
        $existing = Get-PnPList -Identity $Definition.title
    }

    return $existing
}

function Ensure-LegalCopilotListColumn {
    param(
        [Parameter(Mandatory)]
        [string]$ListTitle,

        [Parameter(Mandatory)]
        [hashtable]$Column
    )

    $existing = Get-PnPField -List $ListTitle -Identity $Column.internalName -ErrorAction SilentlyContinue
    if ($null -ne $existing) {
        return
    }

    $parameters = @{
        List = $ListTitle
        DisplayName = $Column.displayName
        InternalName = $Column.internalName
        Type = $Column.type
    }

    if ($Column.Contains('addToDefaultView') -and [bool]$Column.addToDefaultView) {
        $parameters.AddToDefaultView = $true
    }

    if ($Column.Contains('choices') -and $null -ne $Column.choices) {
        $parameters.Choices = @($Column.choices)
    }

    [void](Add-PnPField @parameters)
}

function Add-LegalCopilotSeedFile {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$SeedFile
    )

    $libraryDefinition = $Context.Provisioning.libraries | Where-Object { $_.key -eq $SeedFile.libraryKey } | Select-Object -First 1
    if ($null -eq $libraryDefinition) {
        throw "Seed file library '$($SeedFile.libraryKey)' was not found."
    }

    $sourcePath = Join-Path -Path $Context.RootPath -ChildPath $SeedFile.source
    if (-not (Test-Path -LiteralPath $sourcePath)) {
        throw "Seed file not found: $sourcePath"
    }

    $targetUrl = "$($libraryDefinition.urlSegment)/$($SeedFile.fileName)"
    $existing = Get-PnPFile -Url $targetUrl -AsListItem -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        [void](Add-PnPFile -Path $sourcePath -Folder $libraryDefinition.urlSegment -NewFileName $SeedFile.fileName)
    }
}

function Get-LegalCopilotListItemByField {
    param(
        [Parameter(Mandatory)]
        [string]$ListTitle,

        [Parameter(Mandatory)]
        [string]$FieldInternalName,

        [Parameter(Mandatory)]
        [string]$Value
    )

    $items = Get-PnPListItem -List $ListTitle -PageSize 500
    return $items | Where-Object { [string]$_['FieldValues'][$FieldInternalName] -eq $Value } | Select-Object -First 1
}

function Sync-LegalCopilotAllowedWebSources {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context
    )

    $listTitle = 'Allowed Web Sources Register'
    foreach ($entry in $Context.Settings.WebSources.GetEnumerator()) {
        $existing = Get-LegalCopilotListItemByField -ListTitle $listTitle -FieldInternalName 'SourceName' -Value $entry.Key
        $values = @{
            Title = $entry.Key
            SourceName = $entry.Key
            SourceUrl = [string]$entry.Value
            Purpose = 'Approved external grounding source'
        }

        if ($null -eq $existing) {
            [void](Add-PnPListItem -List $listTitle -Values $values)
        }
        else {
            [void](Set-PnPListItem -List $listTitle -Identity $existing.Id -Values $values)
        }
    }
}

function Sync-LegalCopilotAgentCatalogRegister {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$State
    )

    $listTitle = 'Agent Catalog and Title ID Register'

    foreach ($package in $State.packages) {
        $deploymentStatus = [string]$package.publishStatus
        if (-not (Test-LegalCopilotHasText -Value $deploymentStatus)) {
            $deploymentStatus = 'Built'
        }

        $hasInstalls = $package.installTargets.users.Count -gt 0 -or $package.installTargets.teams.Count -gt 0 -or $package.installTargets.chats.Count -gt 0
        if ($hasInstalls) {
            $deploymentStatus = 'Installed'
        }

        $existing = Get-LegalCopilotListItemByField -ListTitle $listTitle -FieldInternalName 'AgentKey' -Value $package.agentKey
        $values = @{
            Title = $package.displayName
            AgentKey = $package.agentKey
            DisplayName = $package.displayName
            TeamsAppId = $package.appId
            DeclarativeAgentId = $package.declarativeAgentId
            PublishedTitleId = $package.publishedTitleId
            DeploymentStatus = $deploymentStatus
        }

        if ($null -eq $existing) {
            [void](Add-PnPListItem -List $listTitle -Values $values)
        }
        else {
            [void](Set-PnPListItem -List $listTitle -Identity $existing.Id -Values $values)
        }
    }
}

function Ensure-LegalCopilotSharePointArtifacts {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$State
    )

    [void](Ensure-LegalCopilotSite -Context $Context)
    Connect-LegalCopilotPnP -Context $Context -Target Site

    foreach ($library in $Context.Provisioning.libraries) {
        [void](Ensure-LegalCopilotListOrLibrary -Definition $library -IsLibrary $true)
    }

    foreach ($list in $Context.Provisioning.lists) {
        [void](Ensure-LegalCopilotListOrLibrary -Definition $list -IsLibrary $false)
        foreach ($column in @($list.columns)) {
            Ensure-LegalCopilotListColumn -ListTitle $list.title -Column $column
        }
    }

    foreach ($seedFile in $Context.Provisioning.seedFiles) {
        Add-LegalCopilotSeedFile -Context $Context -SeedFile $seedFile
    }

    Sync-LegalCopilotAllowedWebSources -Context $Context
    Sync-LegalCopilotAgentCatalogRegister -Context $Context -State $State
}

function Publish-LegalCopilotPackages {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$State
    )

    Connect-LegalCopilotPnP -Context $Context -Target Site -AdditionalScopes @('AppCatalog.ReadWrite.All')

    if ([bool]$Context.Settings.Deployment.RequireAdminReview) {
        Write-Warning 'PnP Teams app publishing uploads directly to the org catalog and does not implement the Graph requiresReview workflow.'
    }

    foreach ($package in $State.packages) {
        $existing = Get-PnPTeamsApp -Identity $package.appId -ErrorAction SilentlyContinue
        if ($null -eq $existing) {
            [void](New-PnPTeamsApp -Path $package.zipPath)
        }
        else {
            [void](Update-PnPTeamsApp -Identity $package.appId -Path $package.zipPath)
        }

        $published = Get-PnPTeamsApp -Identity $package.appId
        $package.catalogAppId = [string]$published.Id
        $package.publishStatus = 'Published'
    }

    Save-LegalCopilotState -Context $Context -State $State
    return $State
}

function Get-LegalCopilotGraphScopes {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context
    )

    $configuredScopes = @()
    if ($Context.Settings.Contains('Authentication') -and $Context.Settings.Authentication.Contains('GraphScopes')) {
        foreach ($scope in @($Context.Settings.Authentication.GraphScopes)) {
            if (Test-LegalCopilotHasText -Value ([string]$scope)) {
                $configuredScopes += [string]$scope
            }
        }
    }

    if ($configuredScopes.Count -gt 0) {
        return $configuredScopes
    }

    return @(
        'AppCatalog.Read.All',
        'TeamsAppInstallation.ReadWriteForUser',
        'TeamsAppInstallation.ReadWriteForTeam',
        'TeamsAppInstallation.ReadWriteForChat'
    )
}

function Connect-LegalCopilotGraph {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context
    )

    Ensure-LegalCopilotModule -Name 'Microsoft.Graph.Authentication' -AllowInstall $Context.AllowModuleInstall
    $scopes = Get-LegalCopilotGraphScopes -Context $Context
    Connect-MgGraph -Scopes $scopes -NoWelcome | Out-Null
}

function Get-LegalCopilotCatalogAppId {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$Package
    )

    if (Test-LegalCopilotHasText -Value ([string]$Package.catalogAppId)) {
        return [string]$Package.catalogAppId
    }

    $uri = "/appCatalogs/teamsApps?`$filter=externalId eq '$($Package.appId)'"
    $response = Invoke-MgGraphRequest -Method GET -Uri $uri -OutputType PSObject
    if ($null -eq $response.value -or $response.value.Count -eq 0) {
        throw "Unable to resolve catalog app id for Teams app $($Package.appId). Publish the app before attempting installation."
    }

    $Package.catalogAppId = [string]$response.value[0].id
    return $Package.catalogAppId
}

function Get-LegalCopilotInstalledApp {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('users', 'teams', 'chats')]
        [string]$Scope,

        [Parameter(Mandatory)]
        [string]$TargetId,

        [Parameter(Mandatory)]
        [string]$ExternalId
    )

    $uriPrefix = switch ($Scope) {
        'users' { "/users/$TargetId/teamwork/installedApps" }
        'teams' { "/teams/$TargetId/installedApps" }
        'chats' { "/chats/$TargetId/installedApps" }
    }

    $response = Invoke-MgGraphRequest -Method GET -Uri "$uriPrefix?`$expand=teamsAppDefinition" -OutputType PSObject
    if ($null -eq $response.value) {
        return $null
    }

    return $response.value | Where-Object { [string]$_.teamsAppDefinition.externalId -eq $ExternalId } | Select-Object -First 1
}

function Install-LegalCopilotTargets {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$State
    )

    $installForUsers = @($Context.Settings.Deployment.InstallForUsers)
    $installForTeams = @($Context.Settings.Deployment.InstallForTeams)
    $installForChats = @($Context.Settings.Deployment.InstallForChats)

    $hasTargets = (Get-LegalCopilotCollectionCount -Value $installForUsers) -gt 0 -or
        (Get-LegalCopilotCollectionCount -Value $installForTeams) -gt 0 -or
        (Get-LegalCopilotCollectionCount -Value $installForChats) -gt 0

    if (-not $hasTargets) {
        return $State
    }

    Connect-LegalCopilotGraph -Context $Context
    $packageIndex = Get-LegalCopilotPackageStateIndex -State $State

    foreach ($userTarget in $installForUsers) {
        if ($null -eq $userTarget) {
            continue
        }
        foreach ($agentKey in @($userTarget.AgentKeys)) {
            $package = $packageIndex[$agentKey]
            if ($null -eq $package) {
                throw "Agent package '$agentKey' was not built."
            }

            $catalogId = Get-LegalCopilotCatalogAppId -Context $Context -Package $package
            $existing = Get-LegalCopilotInstalledApp -Scope 'users' -TargetId $userTarget.UserId -ExternalId $package.appId
            if ($null -eq $existing) {
                $body = @{
                    'teamsApp@odata.bind' = "https://graph.microsoft.com/v1.0/appCatalogs/teamsApps/$catalogId"
                } | ConvertTo-Json
                [void](Invoke-MgGraphRequest -Method POST -Uri "/users/$($userTarget.UserId)/teamwork/installedApps" -Body $body -ContentType 'application/json')
            }

            if ($package.installTargets.users -notcontains [string]$userTarget.UserId) {
                $package.installTargets.users += [string]$userTarget.UserId
            }
        }
    }

    foreach ($teamTarget in $installForTeams) {
        if ($null -eq $teamTarget) {
            continue
        }
        foreach ($agentKey in @($teamTarget.AgentKeys)) {
            $package = $packageIndex[$agentKey]
            if ($null -eq $package) {
                throw "Agent package '$agentKey' was not built."
            }

            $catalogId = Get-LegalCopilotCatalogAppId -Context $Context -Package $package
            $existing = Get-LegalCopilotInstalledApp -Scope 'teams' -TargetId $teamTarget.TeamId -ExternalId $package.appId
            if ($null -eq $existing) {
                $body = @{
                    'teamsApp@odata.bind' = "https://graph.microsoft.com/v1.0/appCatalogs/teamsApps/$catalogId"
                } | ConvertTo-Json
                [void](Invoke-MgGraphRequest -Method POST -Uri "/teams/$($teamTarget.TeamId)/installedApps" -Body $body -ContentType 'application/json')
            }

            if ($package.installTargets.teams -notcontains [string]$teamTarget.TeamId) {
                $package.installTargets.teams += [string]$teamTarget.TeamId
            }
        }
    }

    foreach ($chatTarget in $installForChats) {
        if ($null -eq $chatTarget) {
            continue
        }
        foreach ($agentKey in @($chatTarget.AgentKeys)) {
            $package = $packageIndex[$agentKey]
            if ($null -eq $package) {
                throw "Agent package '$agentKey' was not built."
            }

            $catalogId = Get-LegalCopilotCatalogAppId -Context $Context -Package $package
            $existing = Get-LegalCopilotInstalledApp -Scope 'chats' -TargetId $chatTarget.ChatId -ExternalId $package.appId
            if ($null -eq $existing) {
                $body = @{
                    'teamsApp@odata.bind' = "https://graph.microsoft.com/v1.0/appCatalogs/teamsApps/$catalogId"
                } | ConvertTo-Json
                [void](Invoke-MgGraphRequest -Method POST -Uri "/chats/$($chatTarget.ChatId)/installedApps" -Body $body -ContentType 'application/json')
            }

            if ($package.installTargets.chats -notcontains [string]$chatTarget.ChatId) {
                $package.installTargets.chats += [string]$chatTarget.ChatId
            }
        }
    }

    Save-LegalCopilotState -Context $Context -State $State
    return $State
}

function Remove-LegalCopilotInstalledTargets {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$State
    )

    $installForUsers = @($Context.Settings.Deployment.InstallForUsers)
    $installForTeams = @($Context.Settings.Deployment.InstallForTeams)
    $installForChats = @($Context.Settings.Deployment.InstallForChats)

    $hasTargets = (Get-LegalCopilotCollectionCount -Value $installForUsers) -gt 0 -or
        (Get-LegalCopilotCollectionCount -Value $installForTeams) -gt 0 -or
        (Get-LegalCopilotCollectionCount -Value $installForChats) -gt 0

    if (-not $hasTargets) {
        return $State
    }

    Connect-LegalCopilotGraph -Context $Context
    $packageIndex = Get-LegalCopilotPackageStateIndex -State $State

    foreach ($userTarget in $installForUsers) {
        if ($null -eq $userTarget) {
            continue
        }
        foreach ($agentKey in @($userTarget.AgentKeys)) {
            if (-not $packageIndex.ContainsKey($agentKey)) {
                continue
            }

            $package = $packageIndex[$agentKey]
            $existing = Get-LegalCopilotInstalledApp -Scope 'users' -TargetId $userTarget.UserId -ExternalId $package.appId
            if ($null -ne $existing) {
                [void](Invoke-MgGraphRequest -Method DELETE -Uri "/users/$($userTarget.UserId)/teamwork/installedApps/$($existing.id)")
            }

            $package.installTargets.users = @($package.installTargets.users | Where-Object { $_ -ne [string]$userTarget.UserId })
        }
    }

    foreach ($teamTarget in $installForTeams) {
        if ($null -eq $teamTarget) {
            continue
        }
        foreach ($agentKey in @($teamTarget.AgentKeys)) {
            if (-not $packageIndex.ContainsKey($agentKey)) {
                continue
            }

            $package = $packageIndex[$agentKey]
            $existing = Get-LegalCopilotInstalledApp -Scope 'teams' -TargetId $teamTarget.TeamId -ExternalId $package.appId
            if ($null -ne $existing) {
                [void](Invoke-MgGraphRequest -Method DELETE -Uri "/teams/$($teamTarget.TeamId)/installedApps/$($existing.id)")
            }

            $package.installTargets.teams = @($package.installTargets.teams | Where-Object { $_ -ne [string]$teamTarget.TeamId })
        }
    }

    foreach ($chatTarget in $installForChats) {
        if ($null -eq $chatTarget) {
            continue
        }
        foreach ($agentKey in @($chatTarget.AgentKeys)) {
            if (-not $packageIndex.ContainsKey($agentKey)) {
                continue
            }

            $package = $packageIndex[$agentKey]
            $existing = Get-LegalCopilotInstalledApp -Scope 'chats' -TargetId $chatTarget.ChatId -ExternalId $package.appId
            if ($null -ne $existing) {
                [void](Invoke-MgGraphRequest -Method DELETE -Uri "/chats/$($chatTarget.ChatId)/installedApps/$($existing.id)")
            }

            $package.installTargets.chats = @($package.installTargets.chats | Where-Object { $_ -ne [string]$chatTarget.ChatId })
        }
    }

    Save-LegalCopilotState -Context $Context -State $State
    return $State
}

function Remove-LegalCopilotPublishedPackages {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context,

        [Parameter(Mandatory)]
        [hashtable]$State
    )

    $packagesToRemove = @($State.packages | Where-Object {
            (Test-LegalCopilotHasText -Value ([string]$_.catalogAppId)) -or
            (([string]$_.publishStatus) -in @('Published', 'Installed'))
        })

    if ($packagesToRemove.Count -eq 0) {
        return $State
    }

    Connect-LegalCopilotPnP -Context $Context -Target Site -AdditionalScopes @('AppCatalog.ReadWrite.All')

    foreach ($package in $packagesToRemove) {
        $existing = Get-PnPTeamsApp -Identity $package.appId -ErrorAction SilentlyContinue
        if ($null -ne $existing) {
            [void](Remove-PnPTeamsApp -Identity $package.appId -Force)
        }

        $package.catalogAppId = ''
        $package.publishStatus = 'Retired'
    }

    Save-LegalCopilotState -Context $Context -State $State
    return $State
}

function Remove-LegalCopilotSharePointArtifacts {
    param(
        [Parameter(Mandatory)]
        [pscustomobject]$Context
    )

    Connect-LegalCopilotPnP -Context $Context -Target Site

    foreach ($list in @($Context.Provisioning.lists | Sort-Object -Property title -Descending)) {
        $existing = Get-PnPList -Identity $list.title -ErrorAction SilentlyContinue
        if ($null -ne $existing) {
            [void](Remove-PnPList -Identity $list.title -Force)
        }
    }

    foreach ($library in @($Context.Provisioning.libraries | Sort-Object -Property title -Descending)) {
        $existing = Get-PnPList -Identity $library.title -ErrorAction SilentlyContinue
        if ($null -ne $existing) {
            [void](Remove-PnPList -Identity $library.title -Force)
        }
    }
}
