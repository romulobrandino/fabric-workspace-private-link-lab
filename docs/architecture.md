# Cross-tenant architecture

## Design objective

Provide a private inbound network path from a customer-controlled Azure network
to a specific provider-managed Microsoft Fabric workspace without changing the
network policy of unrelated Fabric workspaces.

This pattern fits a managed analytics service in which:

- the provider operates the Fabric workspace;
- the customer operates the client network;
- both organizations maintain separate Microsoft Entra tenants; and
- the customer needs private access to supported workspace resources.

## Architecture diagram

![Epic Cogito Cloud cross-tenant private connectivity](../assets/architecture.svg)

[Open the editable SVG](../assets/architecture.svg) |
[Open the high-resolution PNG](../assets/architecture.png)

The blue path represents customer-controlled private networking. The purple
dashed lane represents Microsoft Entra authentication and Fabric authorization,
which remain separate from network connectivity. The orange and red callouts
identify scope and change-safety guardrails.

<details>
<summary>Accessible text-flow fallback</summary>

```mermaid
flowchart TB
    subgraph OnPrem["Customer corporate network"]
        User["Authorized analyst or administrator"]
        App["Customer application or integration runtime"]
        CorpDns["Corporate DNS"]
    end

    subgraph CustomerTenant["Customer Azure / Microsoft Entra tenant"]
        ER["ExpressRoute or VPN"]
        Hub["Hub or spoke virtual network"]
        Resolver["Azure DNS Private Resolver<br/>or customer DNS forwarder"]
        Zone["Private DNS zone<br/>privatelink.fabric.microsoft.com"]
        PE["Private endpoint<br/>groupId: workspace"]
        Nic["Private endpoint network interface<br/>multiple private IPs"]

        ER --> Hub
        Hub --> Resolver
        Resolver --> Zone
        Hub --> PE
        PE --> Nic
    end

    subgraph ProviderTenant["Provider / Epic Fabric tenant"]
        PLS["Fabric workspace Private Link service<br/>one service per workspace"]
        Workspace["Cogito-related Fabric workspace<br/>F capacity"]
        OneLake["OneLake / Lakehouse"]
        Sql["Warehouse or SQL analytics endpoint"]
        Other["Supported workspace items"]

        PLS --> Workspace
        Workspace --> OneLake
        Workspace --> Sql
        Workspace --> Other
    end

    User --> CorpDns
    App --> CorpDns
    CorpDns --> Resolver
    User --> ER
    App --> ER
    Nic -->|"Microsoft backbone<br/>provider approval"| PLS
```

</details>

## Microsoft reference: four workspace access models

![Microsoft Fabric workspace-level Private Link scenarios](https://learn.microsoft.com/en-us/fabric/security/media/security-workspace-level-private-links-overview/workspace-level-private-links-scenario-intro-diagram.png)

The Microsoft diagram shows:

- **Workspace 1:** inbound public access is restricted. Clients in VNet A and
  VNet B use separate workspace-level private endpoints.
- **Workspace 2:** inbound public access is restricted. Clients in VNet B use a
  workspace-level private endpoint.
- **Workspace 3:** public and private access are both available. Microsoft
  recommends this only for testing because it doesn't provide complete inbound
  network protection.
- **Workspace 4:** public access remains available and no workspace-level
  private endpoint is configured.

The Cogito pattern in this repository targets the Workspace 1 or Workspace 2
model.

Source:
[Workspace-level private links in Microsoft Fabric](https://learn.microsoft.com/fabric/security/security-workspace-level-private-links-overview)

## Ownership boundaries

| Component | Owner | Responsibility |
|---|---|---|
| Fabric workspace and capacity | Provider | Compatibility, workspace administration, item lifecycle |
| Fabric Private Link service | Provider | Creation, connection approval, lifecycle |
| Workspace communication policy | Provider | Allow or deny public inbound access |
| Customer virtual network | Customer | Routing, subnet capacity, security controls |
| Customer private endpoint | Customer | Deployment, monitoring, deletion |
| Private DNS | Customer | Record creation, forwarding, cache management |
| User and application identities | Both | Cross-tenant trust, authentication, least privilege |
| Data and item permissions | Provider | Fabric role and item authorization |

## Network path

1. The client requests a workspace-specific Fabric fully qualified domain name
   (FQDN).
2. Customer DNS resolves the name through the private DNS design.
3. The response is a private IP assigned to the customer private endpoint.
4. Traffic enters the private endpoint and traverses Azure Private Link.
5. The provider workspace Private Link service maps the request to the
   specified Fabric workspace.
6. Fabric still evaluates Microsoft Entra authentication and workspace/item
   authorization.

The private endpoint is directional. It allows customer clients to initiate
connections to the Fabric workspace; it doesn't let Fabric initiate arbitrary
connections into the customer network.

## Workspace FQDNs

Workspace FQDNs use:

- the workspace ID without dashes; and
- the first two hexadecimal characters of the workspace ID.

The documented forms include:

```text
{workspaceId}.z{xy}.w.api.fabric.microsoft.com
{workspaceId}.z{xy}.c.fabric.microsoft.com
{workspaceId}.z{xy}.onelake.fabric.microsoft.com
{workspaceId}.z{xy}.dfs.fabric.microsoft.com
{workspaceId}.z{xy}.blob.fabric.microsoft.com
```

The repository script `Get-FabricWorkspaceFqdns.ps1` constructs these names
without sending identifiers anywhere.

### Find the workspace ID

Open the workspace in the Fabric portal and copy the GUID following
`/groups/`:

```text
https://app.fabric.microsoft.com/groups/<WORKSPACE_ID>/?experience=fabric-developer
```

The equivalent Power BI portal address might appear as:

```text
https://app.powerbi.com/groups/<WORKSPACE_ID>/?experience=fabric-developer
```

The workspace ID can also be retrieved through the Fabric **List Workspaces**
or **Get Workspace** API.

### Workspace FQDN resolution behavior

| Environment | Expected resolution |
|---|---|
| No Private Link | Public IP address |
| Tenant-level Private Link | Private IP from the tenant-level configuration |
| Matching workspace-level Private Link | Private IP associated with that workspace endpoint |
| Matching tenant and workspace links in the same VNet | Workspace-level private IP |
| Private Link for another workspace | Public IP only when internet fallback is enabled; otherwise resolution fails |

A workspace-specific FQDN can access only its associated workspace. It doesn't
provide access to capacities, unrelated workspaces, or tenant-wide resources.

The workspace ID must be dashless in the hostname, and `z{xy}` must contain the
correct first two characters of the workspace ID. An incorrect hostname won't
resolve to the intended private endpoint.

## SQL endpoint path

For a Warehouse or SQL analytics endpoint, use the workspace-private
connection string supplied by the workspace owner or returned by the supported
Fabric REST API with `privateLinkType=Workspace`.

The documented hostname pattern includes `z{xy}`:

```text
{tenant-guid}-{workspace-guid}.z{xy}.datawarehouse.fabric.microsoft.com
```

This SQL FQDN isn't included in the private endpoint DNS configuration list.
Treat it as an explicit validation item. Don't guess an Epic-managed endpoint
or publish it in this repository.

## DNS architecture

Microsoft's cross-tenant procedure requires the customer to:

1. wait for provider approval;
2. inspect the private endpoint DNS configuration;
3. create or reuse `privatelink.fabric.microsoft.com`;
4. create the listed A records; and
5. link or forward the zone to every client network that requires access.

Enterprise environments commonly host the zone centrally in a connectivity
subscription. The customer template supports both models:

- create a zone in the selected DNS resource group; or
- reuse an existing central zone, with optional VNet-link management.

When the template manages the link, internet fallback is enabled by default
with `resolutionPolicy: 'NxDomainRedirect'`. Microsoft documents this policy
for API version `2024-06-01` or later. It retries public recursion when a
Private Link zone returns `NXDOMAIN`, which prevents the Fabric zone from
breaking resolution for public or private workspaces that don't have records
in the linked zone.

If a central team already manages the VNet link, the deployment leaves it
unchanged and that team must confirm the fallback policy. A VNet shouldn't be
linked twice to the same zone under different link names.

For hybrid clients, a common design is:

```text
Corporate DNS
  -> conditional forwarder for privatelink.fabric.microsoft.com
  -> Azure DNS Private Resolver inbound endpoint
  -> Azure Private DNS zone
  -> Fabric private endpoint IPs
```

Validate the customer's existing DNS architecture before choosing a resolver
pattern. Avoid linking empty private zones broadly because they can shadow
public namespaces and cause `NXDOMAIN` responses.

## Network security versus identity security

The design has two independent gates:

1. **Network gate:** the request must originate through an approved private
   endpoint when the workspace denies public access.
2. **Identity gate:** the principal must authenticate and have permission in
   the provider tenant and Fabric workspace.

A successful DNS lookup and TCP connection doesn't prove authorization. A user
can reach the private endpoint and still receive an authentication or
authorization failure.

## Inbound versus outbound protection

This design secures inbound access to the Fabric workspace. It does not:

- make connections from Fabric to customer or external data sources private;
- create Fabric managed private endpoints for outbound sources;
- replace source-system firewalls; or
- secure unrelated provider workspaces.

If Fabric must initiate private connectivity to customer data sources, design
Fabric outbound access protection and managed private endpoints as a separate
workstream.

## Availability and recovery

- One workspace Private Link service can have multiple customer private
  endpoints.
- Use separate endpoints for independent networks or regions when required.
- Validate DNS and routing from every intended site.
- Define how clients behave if a private endpoint or customer network path is
  unavailable.
- Retain a controlled rollback method for the Fabric communication policy.

Private Link improves network isolation; it doesn't replace application
resiliency, data recovery, capacity planning, or operational monitoring.
