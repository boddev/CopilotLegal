@{
    Solution = @{
        AppVersion = '1.0.0'
        AppNameSuffix = ''
        AccentColor = '#1F4E79'
        ConnectedAgentReferenceMode = 'ManifestId' # ManifestId or PublishedTitleId
        Developer = @{
            Name = 'Contoso Legal'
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
            FolderIds = @('Inbox')
        }
        Contracts = @{
            Address = 'contracts@contoso.com'
            FolderIds = @('Inbox')
        }
        Privacy = @{
            Address = 'privacy@contoso.com'
            FolderIds = @('Inbox')
        }
        LegalOps = @{
            Address = 'legalops@contoso.com'
            FolderIds = @('Inbox')
        }
    }

    TeamsChannels = @{
        LegalIntake = @(
            'https://teams.microsoft.com/l/channel/REPLACE_ME/legal-intake'
        )
        ContractReviews = @(
            'https://teams.microsoft.com/l/channel/REPLACE_ME/contract-reviews'
        )
        PrivacyCompliance = @(
            'https://teams.microsoft.com/l/channel/REPLACE_ME/privacy-compliance'
        )
        IncidentResponse = @(
            'https://teams.microsoft.com/l/channel/REPLACE_ME/incident-response'
        )
        LegalLeadership = @(
            'https://teams.microsoft.com/l/channel/REPLACE_ME/legal-leadership'
        )
    }

    Meetings = @{
        LegalWeeklyTriage = @(
            @{
                Id = 'REPLACE_WITH_ICALUID'
                IsSeries = $true
            }
        )
        ContractReviewBoard = @(
            @{
                Id = 'REPLACE_WITH_ICALUID'
                IsSeries = $true
            }
        )
        PrivacyReviewForum = @(
            @{
                Id = 'REPLACE_WITH_ICALUID'
                IsSeries = $true
            }
        )
        IncidentBridge = @(
            @{
                Id = 'REPLACE_WITH_ICALUID'
                IsSeries = $false
            }
        )
        LeadershipReview = @(
            @{
                Id = 'REPLACE_WITH_ICALUID'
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
        AgreementRepository = ''
        MatterRepository = ''
        RegulatoryRepository = ''
    }

    SensitivityLabels = @{
        Default = ''
        Privileged = ''
    }

    AgentRefs = @{
        LegalCommandCenter = @{
            AppId = ''
            DeclarativeAgentId = 'legal-command-center-agent'
            PublishedTitleId = ''
            SensitivityLabelKey = 'Default'
        }
        ContractReview = @{
            AppId = ''
            DeclarativeAgentId = 'legal-contract-review-agent'
            PublishedTitleId = ''
            SensitivityLabelKey = 'Privileged'
        }
        NdaTriage = @{
            AppId = ''
            DeclarativeAgentId = 'legal-nda-triage-agent'
            PublishedTitleId = ''
            SensitivityLabelKey = 'Default'
        }
        CompliancePrivacy = @{
            AppId = ''
            DeclarativeAgentId = 'legal-compliance-privacy-agent'
            PublishedTitleId = ''
            SensitivityLabelKey = 'Privileged'
        }
        BriefingMeetingPrep = @{
            AppId = ''
            DeclarativeAgentId = 'legal-briefing-meeting-prep-agent'
            PublishedTitleId = ''
            SensitivityLabelKey = 'Privileged'
        }
        ResponseDrafting = @{
            AppId = ''
            DeclarativeAgentId = 'legal-response-drafting-agent'
            PublishedTitleId = ''
            SensitivityLabelKey = 'Privileged'
        }
        MatterOperations = @{
            AppId = ''
            DeclarativeAgentId = 'legal-matter-operations-agent'
            PublishedTitleId = ''
            SensitivityLabelKey = 'Privileged'
        }
        RiskEscalation = @{
            AppId = ''
            DeclarativeAgentId = 'legal-risk-escalation-agent'
            PublishedTitleId = ''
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
