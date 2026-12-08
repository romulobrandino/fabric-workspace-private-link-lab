# Epic Cogito Cloud to Customer Azure with Fabric Workspace Private Link

This public reference lab shows how a customer-owned Azure network can connect
privately to an externally managed Microsoft Fabric workspace, such as a
workspace used by an Epic Cogito Cloud analytics solution.

The pattern uses:

- a Fabric workspace and workspace Private Link service in the provider tenant;
- an Azure private endpoint in the customer tenant;
- private Domain Name System (DNS) resolution in the customer network;
- Fabric workspace inbound access protection; and
- separate Microsoft Entra authentication and Fabric authorization.

> [!IMPORTANT]
> This repository is an independent, customer-neutral learning project. It is
> not an Epic implementation guide and is not affiliated with or endorsed by
> Epic Systems Corporation. It does not reproduce Epic Galaxy documentation,
> customer configurations, tenant identifiers, endpoint names, or proprietary
> support procedures.

Documentation and limitations were reviewed against Microsoft Learn on
December 8, 2026.

## Scenario

A healthcare organization has:

- applications, administrators, or data consumers in its own Azure tenant;
- a virtual network connected to corporate locations through ExpressRoute or a
  Virtual Private Network (VPN); and
- an Epic-managed Fabric workspace in another Microsoft Entra tenant.

The organization needs private inbound connectivity to supported Fabric items,
including a Lakehouse, Warehouse, SQL analytics endpoint, OneLake, notebooks,
and pipelines, without exposing workspace traffic to the public internet.

## What is Epic Cogito?

Epic Cogito is Epic's analytics and business intelligence environment. Public
health-system documentation describes it as the collection of Epic reporting
tools and data stores used to turn clinical, operational, and financial data
into dashboards, reports, self-service analysis, and governed metrics.

Commonly referenced components include:

- **Radar** for role-based dashboards and performance monitoring;
- **Reporting Workbench** for operational and configurable reporting;
- **SlicerDicer** for self-service exploration of patient populations and
  trends;
- **Analytics Catalog** for finding governed reporting content; and
- **Chronicles, Clarity, and Caboodle** as operational and analytical data
  stores serving different reporting needs.

Epic's current public healthcare-intelligence material also highlights
artificial intelligence-assisted workflows, cloud data integration,
self-service reporting, and peer benchmarking.

Cogito is broader than Microsoft Fabric. This repository addresses one specific
networking scenario: private customer access to an externally managed Fabric
workspace used by a Cogito-related cloud analytics solution. It does not claim
that every Cogito component runs in Fabric or that the private endpoint secures
the entire Epic electronic health record environment.

Read [Epic Cogito overview](docs/epic-cogito-overview.md) for the tools, data
stores, use cases, governance model, and relationship to this architecture.

## Architecture

![Epic Cogito Cloud cross-tenant private connectivity](assets/architecture.svg)

[Open the editable SVG](assets/architecture.svg) |
[Open the high-resolution PNG](assets/architecture.png)

The diagram uses official Microsoft Azure and Microsoft Fabric architecture
icons under Microsoft's permitted architecture-diagram use.

<details>
<summary>Accessible text-flow fallback</summary>

```mermaid
flowchart LR
    subgraph Customer["Customer Microsoft Entra tenant"]
        Client["Authorized client<br/>VM, application, or administrator"]
        Hybrid["Corporate network<br/>ExpressRoute or VPN"]
        DNS["Customer DNS<br/>privatelink.fabric.microsoft.com"]
        PE["Azure private endpoint<br/>Target subresource: workspace"]

        Hybrid --> Client
        Client --> DNS
        Client --> PE
    end

    subgraph Provider["Epic / Fabric provider tenant"]
        PLS["Microsoft.Fabric/privateLinkServicesForFabric"]
        WS["Cogito-related Fabric workspace<br/>F capacity"]
        SQL["Warehouse or SQL analytics endpoint"]
        OL["OneLake / Lakehouse"]

        PLS --> WS
        WS --> SQL
        WS --> OL
    end

    PE -->|"Azure Private Link<br/>Provider approval required"| PLS
    Client -. "Microsoft Entra authentication<br/>and Fabric permissions" .-> WS
```

</details>

Private Link provides the network path. It does not grant access to data.
Users and applications must authenticate and have permission in the tenant
where the Fabric workspace resides.

See [Architecture](docs/architecture.md) for the trust boundaries, traffic
flow, DNS design, and hybrid network considerations.

### Microsoft reference: workspace access models

![Microsoft Fabric workspace-level Private Link scenarios](https://learn.microsoft.com/en-us/fabric/security/media/security-workspace-level-private-links-overview/workspace-level-private-links-scenario-intro-diagram.png)

The Microsoft reference diagram illustrates:

- **Workspace 1:** public access denied; VNet A and VNet B connect privately;
- **Workspace 2:** public access denied; VNet B connects privately;
- **Workspace 3:** public and private access allowed for testing only; and
- **Workspace 4:** public access allowed with no workspace private endpoint.

For the Cogito scenario, use the **Workspace 1 or Workspace 2** model: validate
the customer private endpoint and DNS first, then have the Epic/Fabric
workspace owner deny public inbound access.

Source:
[Workspace-level private links in Microsoft Fabric](https://learn.microsoft.com/fabric/security/security-workspace-level-private-links-overview)

## Deployment flow

0. **Customer and provider:** configure Fabric cross-tenant identity access,
   consent, service principals, and Warehouse authorization.
1. **Provider tenant:** identify the Fabric workspace ID and verify
   compatibility and F capacity.
2. **Provider tenant:** enable the tenant control for workspace inbound network
   rules.
3. **Provider tenant:** create
   `Microsoft.Fabric/privateLinkServicesForFabric` for the workspace.
4. **Customer tenant:** create a private endpoint to the provider's Private
   Link service resource ID.
5. **Provider tenant:** approve the pending private endpoint connection.
6. **Customer tenant:** configure private DNS records and hybrid DNS forwarding.
7. **Customer tenant:** validate workspace and SQL endpoint connectivity.
8. **Provider tenant:** deny public workspace access only after successful
   private validation and an agreed rollback plan.

Detailed instructions are in [Deployment](docs/deployment.md).
Complete [Step 0: Cross-tenant identity access](docs/cross-tenant-identity.md)
before restricting workspace networking.

## Connecting to the workspace

Workspace-level Private Link uses workspace-specific fully qualified domain
names:

```text
https://{workspaceId}.z{xy}.w.api.fabric.microsoft.com
https://{workspaceId}.z{xy}.c.fabric.microsoft.com
https://{workspaceId}.z{xy}.onelake.fabric.microsoft.com
https://{workspaceId}.z{xy}.dfs.fabric.microsoft.com
https://{workspaceId}.z{xy}.blob.fabric.microsoft.com
```

Where:

- `{workspaceId}` is the workspace ID without dashes;
- `z` is literal; and
- `{xy}` is the first two characters of the workspace ID.

Warehouse and SQL analytics endpoints use a different hostname:

```text
{tenantGuid}-{workspaceGuid}.z{xy}.datawarehouse.fabric.microsoft.com
```

The SQL hostname isn't included in the private endpoint DNS configuration
list. The referenced Microsoft setup guidance doesn't publish a separate
workspace-level DNS record recipe for this hostname. This lab therefore doesn't
invent or automatically create a SQL record. Use the private SQL connection
string supplied by the workspace owner and validate its name resolution and
TCP 1433 path separately.

See [Cross-tenant architecture](docs/architecture.md) for workspace-ID
discovery and the DNS resolution matrix.

## Prerequisites

The most important requirements are:

- the Fabric workspace must use an **F SKU** capacity;
- the `Microsoft.Fabric` resource provider must be registered in both tenants;
- the provider must supply the workspace ID, tenant ID, and Private Link
  service resource ID;
- the customer private endpoint subnet should reserve at least 10 IP addresses;
- the workspace must not contain unsupported items, especially Power BI
  semantic models, and must not be assigned to a deployment pipeline if public
  access will be denied;
- the provider must approve the private endpoint connection;
- the customer must control DNS for the connected network; and
- users must have valid identities and permissions in the provider tenant.

Review the full [Prerequisites and ownership matrix](docs/prerequisites.md)
before deployment.

## Repository contents

```text
.
|-- README.md
|-- assets/
|   |-- architecture.png
|   |-- architecture.svg
|   `-- README.md
|-- docs/
|   |-- architecture.md
|   |-- cross-tenant-identity.md
|   |-- deployment.md
|   |-- epic-cogito-overview.md
|   |-- fabric-private-link-support-matrix.md
|   |-- interview-talk-track.md
|   |-- limitations.md
|   |-- prerequisites.md
|   |-- references.md
|   |-- troubleshooting.md
|   `-- validation.md
|-- infra/
|   |-- customer/
|   |   |-- lab-vnet.bicep
|   |   |-- main.bicep
|   |   |-- main.bicepparam.example
|   |   `-- modules/
|   |       |-- private-dns-existing.bicep
|   |       `-- private-dns-new.bicep
|   `-- provider/
|       `-- fabric-private-link-service.json
|-- scripts/
|   |-- Get-FabricWorkspaceFqdns.ps1
|   |-- Set-FabricWorkspaceInboundPolicy.ps1
|   |-- Sync-FabricPrivateDnsRecords.ps1
|   `-- Test-FabricPrivateConnectivity.ps1
`-- .github/workflows/validate.yml
```

## Quick start

### 0. Configure cross-tenant identity access

Complete the customer consent and provider authorization process in
[Step 0: Cross-tenant identity access](docs/cross-tenant-identity.md).

Use the placeholder below in all public files:

```text
<epic-provider-tenant-id>
```

### 1. Provider: create the workspace Private Link service

The Fabric workspace owner deploys the provider template in an Azure
subscription associated with the provider tenant:

```powershell
az deployment group create `
  --resource-group <provider-resource-group> `
  --template-file infra/provider/fabric-private-link-service.json `
  --parameters `
      fabricPrivateLinkServiceName=<name> `
      tenantId=<provider-tenant-id> `
      workspaceId=<fabric-workspace-id>
```

The provider shares the resulting resource ID with the customer.

### 2. Customer: create the private endpoint and configure Private DNS

Copy the example parameter file and replace every placeholder:

```powershell
Copy-Item `
  infra/customer/main.bicepparam.example `
  infra/customer/main.bicepparam

az deployment group create `
  --resource-group <customer-private-endpoint-resource-group> `
  --template-file infra/customer/main.bicep `
  --parameters infra/customer/main.bicepparam
```

The deployment uses a manual Private Link connection because approval is
required in the provider tenant.

The example parameters reuse a central
`privatelink.fabric.microsoft.com` zone in a connectivity subscription. The
template can instead create a new zone. It can also create or update the VNet
link with `NxDomainRedirect`, which enables internet fallback when the private
zone returns `NXDOMAIN` for a different Fabric workspace.

Set `managePrivateDnsVnetLink` to `false` when a central DNS team already owns
the link. In that mode, the template doesn't deploy to or modify the central
DNS resource group. If the VNet is already linked under another name, don't
create a second link; either supply that existing link name for management or
leave link management to the central team.

### 3. Provider: approve the connection

The workspace Private Link service owner approves the pending connection in
Azure. Do not proceed to public-access restriction while approval is pending.

### 4. Customer: synchronize DNS records

After approval, preview the records reported by the private endpoint:

```powershell
./scripts/Sync-FabricPrivateDnsRecords.ps1 `
  -PrivateEndpointSubscriptionId <private-endpoint-subscription-id> `
  -PrivateEndpointResourceGroup <resource-group> `
  -PrivateEndpointName <private-endpoint-name> `
  -PrivateDnsZoneSubscriptionId <private-dns-subscription-id> `
  -PrivateDnsZoneResourceGroup <private-dns-resource-group>
```

After reviewing the preview, apply the records:

```powershell
./scripts/Sync-FabricPrivateDnsRecords.ps1 `
  -PrivateEndpointSubscriptionId <private-endpoint-subscription-id> `
  -PrivateEndpointResourceGroup <resource-group> `
  -PrivateEndpointName <private-endpoint-name> `
  -PrivateDnsZoneSubscriptionId <private-dns-subscription-id> `
  -PrivateDnsZoneResourceGroup <private-dns-resource-group> `
  -Apply
```

### 5. Customer: validate the private path

Run from a client that uses the customer virtual network DNS path:

```powershell
./scripts/Test-FabricPrivateConnectivity.ps1 `
  -WorkspaceId <workspace-id> `
  -SqlEndpoint <provider-supplied-private-link-sql-endpoint>
```

### 6. Provider: deny public access

Only after private DNS and Transmission Control Protocol (TCP) connectivity
tests succeed:

```powershell
./scripts/Set-FabricWorkspaceInboundPolicy.ps1 `
  -TenantId <provider-tenant-id> `
  -WorkspaceId <workspace-id> `
  -DefaultAction Deny
```

The script uses an Azure CLI access token for the Fabric REST API. It does not
store credentials.

## What this lab does not do

- It does not create or configure an Epic Cogito Cloud workspace.
- It does not grant Fabric workspace or data permissions.
- It does not create customer or provider identities.
- It does not secure Fabric outbound connections to external data sources.
- It does not deploy a test virtual machine, Azure Bastion, or billable Fabric
  capacity.
- It does not guarantee that an existing workspace is eligible for inbound
  restriction.
- It does not include proprietary Epic or customer documentation.

## Critical limitations

Workspace-level private links have significant workload limitations. At the
time of this review:

- Supported item types include Lakehouse, SQL analytics endpoint, OneLake,
  Notebook, Spark, Warehouse, Data Factory Pipeline, Copy Job, Dataflows Gen2,
  supported mirrored databases, Eventstream, Eventhouse, Activator, and Data
  Agent.
- Power BI semantic models aren't supported.
- Deployment pipelines aren't supported.
- Item sharing links aren't supported after restriction.
- Workspace monitoring isn't supported.
- A workspace supports one Private Link service and up to 100 private
  endpoints by default.
- Cross-region and cross-workspace scenarios have additional restrictions.
- Network proxies and traffic interceptors can bypass the expected private
  path.

Read [Supported scenarios and limitations](docs/limitations.md) before using
this pattern.
Use the detailed
[Microsoft Fabric Private Link support matrix](docs/fabric-private-link-support-matrix.md)
for item-level support, caveats, limits, errors, and Microsoft documentation.

## Security

Never commit:

- tenant, workspace, subscription, or customer identifiers;
- private endpoint IP addresses;
- provider SQL endpoint names;
- access tokens or credentials;
- screenshots containing customer or workspace information; or
- Epic Galaxy or other proprietary documentation.

See [SECURITY.md](SECURITY.md).

## References

This project is based on public Microsoft documentation. See
[References](docs/references.md) for the complete source list.

## License

Code and original documentation in this repository are provided under the
[MIT License](LICENSE).
