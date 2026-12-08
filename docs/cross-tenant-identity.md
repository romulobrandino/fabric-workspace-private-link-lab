# Step 0: Cross-tenant identity access

Cross-tenant identity access and Azure Private Link solve different problems:

- **Fabric cross-tenant access** authenticates and authorizes customer
  principals against a provider-managed Fabric Warehouse.
- **Workspace-level Private Link** provides the private network path to the
  provider-managed Fabric workspace.

Both controls must succeed.

## Tenant roles

### Tenant A: Healthcare Customer

Tenant A owns:

- customer users, groups, and service principals;
- Microsoft Entra Conditional Access;
- multifactor authentication;
- cross-tenant consent;
- customer Azure networking, DNS, and the private endpoint; and
- user lifecycle and access removal.

### Tenant B: Epic Provider

Tenant B owns:

- the Cogito-related Fabric workspace and Warehouse;
- the provider-side service principals created for customer principals;
- Warehouse and Fabric permissions;
- the Fabric workspace Private Link service;
- private endpoint connection approval; and
- the provider-side public-access policy.

## Process

```mermaid
sequenceDiagram
    participant A as Tenant A - Healthcare Customer
    participant F as Microsoft Fabric
    participant B as Tenant B - Epic Provider

    B->>A: Confirm provider support and share tenant ID privately
    A->>A: Configure users, groups, Conditional Access, and MFA
    A->>F: Grant cross-tenant Warehouse consent
    F->>B: Create corresponding service principals
    B->>B: Grant Warehouse permissions
    B->>A: Share workspace-private SQL connection string
    A->>B: Authenticate using customer home-tenant identity
    B-->>A: Authorize only approved Warehouse access
```

## Step 0.1: Confirm provider eligibility

Microsoft documents that cross-tenant access for Fabric data warehouses is
generally available for guest tenants, but only through a limited set of
providers.

Before customer consent:

- Epic confirms that it is onboarded for the Fabric cross-tenant feature;
- Epic confirms that the intended Cogito Warehouse supports this access model;
- the customer reviews its agreement and trust in the provider; and
- both teams identify administrators and rollback owners.

Official documentation:

- [Cross-tenant access for Fabric data warehouses](https://learn.microsoft.com/fabric/enterprise/cross-tenant-access)
- [Cross-tenant access for providers](https://learn.microsoft.com/fabric/enterprise/cross-tenant-access-for-providers)

## Step 0.2: Prepare Tenant A

Open the [Microsoft Entra admin center](https://entra.microsoft.com/).

Use the admin center to review:

- customer tenant ID;
- authorized users and Microsoft Entra groups;
- Conditional Access policies;
- multifactor authentication requirements;
- enterprise applications;
- service principals;
- sign-in logs; and
- audit logs.

Supporting documentation:

- [Explore the Microsoft Entra admin center](https://learn.microsoft.com/entra/fundamentals/entra-admin-center?view=o365-worldwide#explore-the-microsoft-entra-admin-center)

When customer access spans separate business entities or Microsoft Entra
tenants, repeat the design and approval process for each tenant rather than
assuming one consent covers every identity source.

## Step 0.3: Review consent implications

Microsoft states that provider-visible guest information can include:

- email addresses;
- user principal names;
- group memberships; and
- directory identifiers.

The customer should complete its security, privacy, and legal review before
providing consent.

Programmatically granted permissions can take effect without an additional
interactive review. Restrict administrative access and record the change.

## Step 0.4: Customer administrator prerequisites

Microsoft's public procedure lists:

- a Microsoft Entra tenant;
- a Global Administrator;
- `Tenant.ReadWrite.All` for consent and revoke-consent APIs;
- Azure PowerShell;
- Microsoft Power BI management cmdlets;
- the Power BI Service enterprise application; and
- the Azure SQL Database enterprise application.

Follow current Microsoft documentation for application installation and
administrative consent.

## Step 0.5: Obtain the provider tenant ID privately

Epic supplies its provider tenant ID through an approved secure channel.

The public repository always uses:

```text
<epic-provider-tenant-id>
```

Never place the real value in:

- source files;
- GitHub issues;
- pull requests;
- screenshots;
- workflow logs; or
- sample commands committed to Git.

## Step 0.6: Provide Fabric cross-tenant consent

Sign in to Fabric as the authorized customer administrator:

```powershell
Connect-PowerBIServiceAccount
```

Submit consent using the provider placeholder:

```powershell
$body = @{
    resourceTenantObjectId = '<epic-provider-tenant-id>'
} | ConvertTo-Json

$url = 'https://api.powerbi.com/v1/ephemeral/crosstenantauth/consent'

Invoke-PowerBIRestMethod `
    -Url $url `
    -Method Put `
    -Body $body `
    -ContentType 'application/json'
```

Run this only after confirming that the provider is trusted and supports the
feature.

## Step 0.7: Provider grants Warehouse access

After customer consent:

1. Fabric creates the corresponding provider-side service principals.
2. Epic selects the approved customer principals or groups.
3. Epic grants the required Warehouse permissions.
4. Epic shares the workspace-private SQL connection string securely.

Private Link does not perform these authorization steps.

## Step 0.8: Customer authentication

Customer users connect with their Tenant A identities through a supported
client such as SQL Server Management Studio.

When required, select Microsoft Entra multifactor authentication. Tenant A
Conditional Access and multifactor-authentication policies continue to apply.

Validate:

- only approved principals can authenticate;
- authorized principals can access only the intended Warehouse;
- unauthorized users are denied;
- sign-ins appear in the expected logs; and
- access removal works.

Microsoft notes that the first sign-in can require a retry after several
minutes while provider-side objects become available.

## Step 0.9: Revoke consent

Use the documented revoke-consent endpoint when the relationship ends:

```powershell
Connect-PowerBIServiceAccount

$body = @{
    resourceTenantObjectId = '<epic-provider-tenant-id>'
} | ConvertTo-Json

$url = 'https://api.powerbi.com/v1/ephemeral/crosstenantauth/revokeConsent'

Invoke-PowerBIRestMethod `
    -Url $url `
    -Method Put `
    -Body $body `
    -ContentType 'application/json'
```

Microsoft states that access is removed within a day, while existing sessions
can remain active. Coordinate provider permission removal and session response
with the consent revocation.

## Completion criteria

Do not proceed to the network access restriction until:

- [ ] Epic confirmed provider onboarding.
- [ ] Customer trust and privacy review completed.
- [ ] Tenant A users and groups were identified.
- [ ] Cross-tenant consent succeeded.
- [ ] Provider-side service principals exist.
- [ ] Epic granted the expected Warehouse permissions.
- [ ] The provider supplied the private SQL connection string.
- [ ] Customer Entra authentication and multifactor authentication work.
- [ ] Unauthorized access was tested and denied.
