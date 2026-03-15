# Agent Communication Matrix

> 100% M365 Copilot native — all agents are declarative, no backend code required.

## Orchestrator Agent (Tier 3)

| Agent | Capabilities | MCP Data Sources | Agent Dependencies |
|---|---|---|---|
| **Legal Command Center** | OneDrive/SP, People | *none* | Contract Review, NDA Triage, Compliance & Privacy, Briefing & Meeting Prep, Response Drafting, Matter Operations, Risk & Escalation |

## Specialist Agents (Tier 2)

| Agent | Capabilities | MCP Data Sources | Agent Dependencies |
|---|---|---|---|
| **Contract Review** | OneDrive/SP, Email, Teams, Meetings, People, GraphConnectors | *none* | Risk & Escalation |
| **NDA Triage** | OneDrive/SP, Email, Teams, People | *none* | Risk & Escalation |
| **Compliance & Privacy** | OneDrive/SP, Email, Teams, Meetings, People, WebSearch | *none* | Risk & Escalation |
| **Briefing & Meeting Prep** | OneDrive/SP, Email, Teams, Meetings, People | *none* | Risk & Escalation |
| **Response Drafting** | OneDrive/SP, Email, People, WebSearch | *none* | Risk & Escalation |
| **Matter Operations** | OneDrive/SP, Email, Teams, People, GraphConnectors | *none* | Risk & Escalation |

## Utility Agent (Tier 1)

| Agent | Capabilities | MCP Data Sources | Agent Dependencies |
|---|---|---|---|
| **Risk & Escalation** | OneDrive/SP, People | *none* | *none* |

## Graph Connectors

| Connector | Used By |
|---|---|
| **AgreementRepository** | Contract Review, Matter Operations |
| **MatterRepository** | Matter Operations |
| **RegulatoryRepository** | Compliance & Privacy |

## Agent Routing

```
┌──────────────────────────────────────────────────────────────────┐
│               Legal Command Center (Orchestrator)                │
│   Routes to 7 specialist agents based on legal request type      │
└──┬──────┬──────┬──────┬──────────┬──────────┬──────────┬────────┘
   │      │      │      │          │          │          │
   ▼      ▼      ▼      ▼          ▼          ▼          ▼
Contract  NDA   Compliance  Briefing  Response  Matter   Risk &
Review   Triage & Privacy  & Meeting  Drafting  Operations Escalation
   │      │      │       Prep  │          │
   │      │      │          │          │          │
   └──────┴──────┴──────────┴──────────┴──────────┘
                            │
                            ▼
                    Risk & Escalation
                     (Terminal Agent)
```

All 6 specialist agents escalate to Risk & Escalation. It is the terminal agent in the chain.

## SharePoint Libraries

| Library | Used By |
|---|---|
| **Playbooks** | Command Center, Contract Review, Compliance & Privacy, Response Drafting, Risk & Escalation |
| **ExecutedAgreements** | Contract Review, Briefing & Meeting Prep, Matter Operations |
| **Matters** | Briefing & Meeting Prep, Matter Operations, Risk & Escalation |
| **ClauseLibrary** | Contract Review |
| **Precedents** | Contract Review |
| **NdaStandards** | NDA Triage |
| **ComplianceLibrary** | Compliance & Privacy, Response Drafting |
| **ResponseTemplates** | Response Drafting, Matter Operations |
| **DocumentationAndTestAssets** | Command Center, Briefing & Meeting Prep |

## SharePoint Lists

| List | Used By |
|---|---|
| **ApprovalMatrix** | Contract Review, NDA Triage, Compliance & Privacy, Response Drafting, Matter Operations, Risk & Escalation |
| **EscalationTriggerRegister** | Contract Review, NDA Triage, Compliance & Privacy, Response Drafting, Risk & Escalation |
| **RiskRegister** | Briefing & Meeting Prep, Risk & Escalation |
| **MatterRegister** | Briefing & Meeting Prep, Matter Operations |
| **VendorCounterpartyRegister** | Matter Operations |
| **SignatoryAuthorityRegister** | Matter Operations |
| **AgentCatalogRegister** | Command Center |
| **ContentStewardshipRegister** | Command Center |
| **AllowedWebSourcesRegister** | Compliance & Privacy |

## Email Integration

| Shared Mailbox | Used By |
|---|---|
| **contracts@contoso.com** | Contract Review, NDA Triage |
| **privacy@contoso.com** | Compliance & Privacy |
| **legal@contoso.com** | Briefing & Meeting Prep, Response Drafting |
| **legalops@contoso.com** | Matter Operations |

## Teams Channels

| Channel | Used By |
|---|---|
| **LegalIntake** | Contract Review, NDA Triage, Briefing & Meeting Prep, Matter Operations |
| **ContractReviews** | Contract Review, NDA Triage, Briefing & Meeting Prep, Matter Operations |
| **PrivacyCompliance** | Compliance & Privacy, Briefing & Meeting Prep |
| **IncidentResponse** | Compliance & Privacy, Briefing & Meeting Prep |
| **LegalLeadership** | Briefing & Meeting Prep |

## WebSearch Grounded Sites

| Agent | Allowed Sites |
|---|---|
| **Compliance & Privacy** | ico.org.uk, edpb.europa.eu, ftc.gov, cnil.fr |
| **Response Drafting** | ico.org.uk, ftc.gov |
