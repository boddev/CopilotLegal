@{
    Solution = @{
        AppVersion = '1.0.0'
        AppNameSuffix = 'Test'
        AccentColor = '#1F4E79'
        ConnectedAgentReferenceMode = 'PublishedTitleId'
        Developer = @{
            Name = 'Contoso Legal Test'
            WebsiteUrl = 'https://contoso.com/legal'
            PrivacyUrl = 'https://contoso.com/privacy'
            TermsOfUseUrl = 'https://contoso.com/terms'
        }
    }

    SharePoint = @{
        AdminUrl = 'https://contoso-admin.sharepoint.com'
        SiteUrl = 'https://contoso.sharepoint.com/sites/legal-copilot-hub'
        CreateSiteIfMissing = $false
        SiteTitle = 'Legal Copilot Hub'
        SiteAlias = 'legal-copilot-hub'
        SiteOwnerUpn = 'legalops@contoso.com'
    }

    Mailboxes = @{
        Legal = @{
            Address = 'legal@contoso.com'
            FolderIds = @('Inbox', 'Legal Intake')
        }
        Contracts = @{
            Address = 'contracts@contoso.com'
            FolderIds = @('Inbox', 'Counterparty')
        }
        Privacy = @{
            Address = 'privacy@contoso.com'
            FolderIds = @('Inbox', 'Regulators')
        }
        LegalOps = @{
            Address = 'legalops@contoso.com'
            FolderIds = @('Inbox', 'Operations')
        }
    }

    TeamsChannels = @{
        LegalIntake = @(
            'https://teams.microsoft.com/l/channel/19%3Alegalintake%40thread.tacv2/Legal%20Intake?groupId=11111111-1111-1111-1111-111111111111&tenantId=aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
        )
        ContractReviews = @(
            'https://teams.microsoft.com/l/channel/19%3Acontractreviews%40thread.tacv2/Contract%20Reviews?groupId=22222222-2222-2222-2222-222222222222&tenantId=aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
        )
        PrivacyCompliance = @(
            'https://teams.microsoft.com/l/channel/19%3Aprivacycompliance%40thread.tacv2/Privacy%20Compliance?groupId=33333333-3333-3333-3333-333333333333&tenantId=aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
        )
        IncidentResponse = @(
            'https://teams.microsoft.com/l/channel/19%3Aincidentresponse%40thread.tacv2/Incident%20Response?groupId=44444444-4444-4444-4444-444444444444&tenantId=aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
        )
        LegalLeadership = @(
            'https://teams.microsoft.com/l/channel/19%3Alegalleadership%40thread.tacv2/Legal%20Leadership?groupId=55555555-5555-5555-5555-555555555555&tenantId=aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'
        )
    }

    Meetings = @{
        LegalWeeklyTriage = @(
            @{
                Id = '010000002300A00045B6C7890D12E003000000000000000000000000000000000001'
                IsSeries = $true
            }
        )
        ContractReviewBoard = @(
            @{
                Id = '010000002300A00045B6C7890D12E003000000000000000000000000000000000002'
                IsSeries = $true
            }
        )
        PrivacyReviewForum = @(
            @{
                Id = '010000002300A00045B6C7890D12E003000000000000000000000000000000000003'
                IsSeries = $true
            }
        )
        IncidentBridge = @(
            @{
                Id = '010000002300A00045B6C7890D12E003000000000000000000000000000000000004'
                IsSeries = $false
            }
        )
        LeadershipReview = @(
            @{
                Id = '010000002300A00045B6C7890D12E003000000000000000000000000000000000005'
                IsSeries = $true
            }
        )
    }

    People = @{
        DefaultIncludeRelatedContent = $true
    }

    WebSources = @{
        ICO = 'https://ico.org.uk'
        EDPB = 'https://edpb.europa.eu'
        FTC = 'https://www.ftc.gov'
        CNIL = 'https://www.cnil.fr'
    }

    GraphConnectors = @{
        AgreementRepository = 'agreements-connection'
        MatterRepository = 'matters-connection'
        RegulatoryRepository = 'regulatory-connection'
    }

    SensitivityLabels = @{
        Default = '66666666-6666-4666-8666-666666666666'
        Privileged = '77777777-7777-4777-8777-777777777777'
    }

    AgentRefs = @{
        LegalCommandCenter = @{
            AppId = '11111111-1111-4111-8111-111111111111'
            DeclarativeAgentId = 'legal-command-center-agent'
            PublishedTitleId = 'title-legal-command-center-agent'
            SensitivityLabelKey = 'Default'
        }
        ContractReview = @{
            AppId = '22222222-2222-4222-8222-222222222222'
            DeclarativeAgentId = 'legal-contract-review-agent'
            PublishedTitleId = 'title-legal-contract-review-agent'
            SensitivityLabelKey = 'Privileged'
        }
        NdaTriage = @{
            AppId = '33333333-3333-4333-8333-333333333333'
            DeclarativeAgentId = 'legal-nda-triage-agent'
            PublishedTitleId = 'title-legal-nda-triage-agent'
            SensitivityLabelKey = 'Default'
        }
        CompliancePrivacy = @{
            AppId = '44444444-4444-4444-8444-444444444444'
            DeclarativeAgentId = 'legal-compliance-privacy-agent'
            PublishedTitleId = 'title-legal-compliance-privacy-agent'
            SensitivityLabelKey = 'Privileged'
        }
        BriefingMeetingPrep = @{
            AppId = '55555555-5555-4555-8555-555555555555'
            DeclarativeAgentId = 'legal-briefing-meeting-prep-agent'
            PublishedTitleId = 'title-legal-briefing-meeting-prep-agent'
            SensitivityLabelKey = 'Privileged'
        }
        ResponseDrafting = @{
            AppId = '88888888-8888-4888-8888-888888888888'
            DeclarativeAgentId = 'legal-response-drafting-agent'
            PublishedTitleId = 'title-legal-response-drafting-agent'
            SensitivityLabelKey = 'Privileged'
        }
        MatterOperations = @{
            AppId = '99999999-9999-4999-8999-999999999999'
            DeclarativeAgentId = 'legal-matter-operations-agent'
            PublishedTitleId = 'title-legal-matter-operations-agent'
            SensitivityLabelKey = 'Privileged'
        }
        RiskEscalation = @{
            AppId = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
            DeclarativeAgentId = 'legal-risk-escalation-agent'
            PublishedTitleId = 'title-legal-risk-escalation-agent'
            SensitivityLabelKey = 'Privileged'
        }
    }

    Deployment = @{
        PublishToCatalog = $false
        RequireAdminReview = $true
        InstallForUsers = @()
        InstallForTeams = @()
        InstallForChats = @()
    }

    Authentication = @{
        PnPClientId = ''
        GraphScopes = @(
            'AppCatalog.Read.All',
            'TeamsAppInstallation.ReadWriteForUser',
            'TeamsAppInstallation.ReadWriteForTeam',
            'TeamsAppInstallation.ReadWriteForChat'
        )
    }
}
