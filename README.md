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

## Deployment flow

1. **Provider tenant:** verify workspace compatibility and Fabric capacity.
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
|   |-- deployment.md
|   |-- epic-cogito-overview.md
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
|   |   `-- main.bicepparam.example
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

### 2. Customer: create the private endpoint and DNS zone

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

### 3. Provider: approve the connection

The workspace Private Link service owner approves the pending connection in
Azure. Do not proceed to public-access restriction while approval is pending.

### 4. Customer: synchronize DNS records

After approval:

```powershell
./scripts/Sync-FabricPrivateDnsRecords.ps1 `
  -PrivateEndpointResourceGroup <resource-group> `
  -PrivateEndpointName <private-endpoint-name> `
  -PrivateDnsZoneResourceGroup <resource-group>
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
