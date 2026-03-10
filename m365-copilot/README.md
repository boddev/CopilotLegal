# Microsoft 365 Copilot Legal Solution

This folder contains a configuration-driven Microsoft 365 Copilot implementation of the legal plugin documented in `ImplementationPlan.md`.

## What is included

- Eight declarative-agent package definitions
- SharePoint information-architecture provisioning metadata
- Seed content templates for the legal knowledge foundation
- A sample `legal.local.md` migration template
- PowerShell install and uninstall scripts

## Solution layout

- `config\LegalCopilot.Settings.example.psd1` - tenant-specific configuration template
- `config\AgentCatalog.json` - shared agent metadata used to generate all eight packages
- `config\SharePointProvisioning.json` - libraries, lists, columns, and seed-content definitions
- `content\instructions\*.txt` - agent-specific instruction bodies
- `content\sharepoint-seed\` - starter documents to upload into SharePoint
- `content\migration\legal.local.template.md` - source migration template for organization-specific playbooks and templates
- `scripts\Install-LegalCopilot.ps1` - builds packages, optionally provisions SharePoint, and optionally publishes/installs apps
- `scripts\Uninstall-LegalCopilot.ps1` - removes published apps and optionally removes SharePoint artifacts

## Prerequisites

- Microsoft 365 Copilot licenses for target users
- Permission to upload custom apps to the tenant
- SharePoint Online access to the target legal site
- For SharePoint provisioning or catalog publishing:
  - `PnP.PowerShell`
- For personal, team, or chat app installation/removal:
  - `Microsoft.Graph.Authentication`

The scripts can install missing modules unless you disable module installation.
If your `PnP.PowerShell` environment requires an explicit Entra app registration, populate `Authentication.PnPClientId` in the settings file before provisioning or publishing.

## Quick start

1. Copy `config\LegalCopilot.Settings.example.psd1` to `config\LegalCopilot.Settings.psd1`.
2. Replace the placeholder tenant values, mailbox addresses, Teams URLs, meeting IDs, and app IDs.
3. Add your real legal playbooks, templates, and risk tolerances to the seed content or migrate them from `content\migration\legal.local.template.md`.
4. Build packages only:

   ```powershell
   .\m365-copilot\scripts\Install-LegalCopilot.ps1 -SettingsPath .\m365-copilot\config\LegalCopilot.Settings.psd1 -BuildOnly
   ```

5. Build, provision SharePoint, publish to the Teams app catalog, and optionally install apps to configured targets:

   ```powershell
   .\m365-copilot\scripts\Install-LegalCopilot.ps1 -SettingsPath .\m365-copilot\config\LegalCopilot.Settings.psd1
   ```

6. Remove published apps:

   ```powershell
   .\m365-copilot\scripts\Uninstall-LegalCopilot.ps1 -SettingsPath .\m365-copilot\config\LegalCopilot.Settings.psd1
   ```

7. Remove published apps and the provisioned SharePoint artifacts:

   ```powershell
   .\m365-copilot\scripts\Uninstall-LegalCopilot.ps1 -SettingsPath .\m365-copilot\config\LegalCopilot.Settings.psd1 -RemoveSharePointArtifacts
   ```

## Local validation and retest

Run the local regression harness before tenant deployment changes:

```powershell
.\m365-copilot\scripts\Test-LegalCopilot.ps1 -SkipModuleInstall
```

The harness runs repeated build-only install and uninstall cycles for both connected-agent reference modes and validates:

- package generation for all eight agents
- worker-agent communication against the documented matrix
- capability and source-authority scoping per agent
- required instruction-contract phrases
- heuristic prompt routing to the appropriate agent
- manifest determinism across retest cycles

Results are written to `m365-copilot\build\tests\test-report.json`.

If you only want artifact checks without install and uninstall smoke coverage, add `-SkipScriptSmokeTests`.
This harness validates the local package graph and routing contract; it does not replace live tenant validation of SharePoint grounding, app catalog publishing, or connected-agent runtime behavior.

## Connected-agent references

The install script supports two connected-agent reference modes:

- `ManifestId` - uses the declarative-agent `id` values defined in `AgentCatalog.json`
- `PublishedTitleId` - uses the `PublishedTitleId` values in `Settings.AgentRefs`

Use `PublishedTitleId` if your tenant validation flow requires published connected-agent identifiers instead of manifest IDs.

## Output

The install script writes generated artifacts to `m365-copilot\build\`:

- `packages\` - expanded app packages and zipped upload bundles
- `deployment-state.json` - generated app IDs, package metadata, and publish/install state
- `validation-report.json` - package validation output

## Notes

- The scripts default to safe behavior: uninstall removes apps first and only removes SharePoint artifacts when you ask it to.
- The generated agents intentionally reserve API plugins and Remote MCP actions for later extension work; the MVP is Microsoft 365 native.
- Connected-agent orchestration remains tenant-dependent preview functionality, so the scripts can publish the specialists even if worker references are unavailable.
- The local regression harness currently passes for both `ManifestId` and `PublishedTitleId` reference modes using the deterministic test fixtures in `tests\fixtures\`.
