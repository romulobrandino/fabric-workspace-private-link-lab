# Supported scenarios and limitations

This summary reflects public Microsoft documentation reviewed on
December 8, 2026. Fabric capabilities evolve; verify the source documentation
before every production change.

For the complete item-by-item table and Microsoft documentation index, see
[Microsoft Fabric workspace Private Link support matrix](fabric-private-link-support-matrix.md).

## Capacity and workspace requirements

| Area | Current behavior |
|---|---|
| Capacity | Workspace-level private links require an F SKU Fabric capacity. P SKU and trial capacities aren't supported. |
| Private Link service | One `Microsoft.Fabric/privateLinkServicesForFabric` resource per workspace. |
| Private endpoints | Up to 100 per workspace by default; use support for higher limits. |
| Tenant limit | 500 workspace Private Link services per tenant by default. |
| Creation rate | Up to 10 workspace Private Link services per minute. |
| Workspace deletion | A workspace can't be deleted while its Private Link service exists. |
| Public-access policy | Policy changes can take up to 30 minutes. |

## Important unsupported workspace items

The following are blockers for restricting inbound public access:

- **Power BI semantic models**
- **Deployment pipelines**

If the workspace contains unsupported items, Fabric can return:

```text
InboundRestrictionNotEligible
```

Default semantic models are no longer created automatically for Lakehouse,
Warehouse, and mirrored database items, but existing workspaces still require
inventory and validation.

## Supported item examples

Current documentation lists support for:

- Lakehouse and SQL analytics endpoint;
- direct OneLake endpoints and shortcuts;
- notebooks, Spark job definitions, and environments;
- machine learning experiments and models;
- pipelines, copy jobs, and mounted Data Factory;
- Warehouse;
- Dataflows Gen2 continuous integration and continuous delivery;
- variable libraries;
- supported mirrored databases;
- Eventstream and Eventhouse with limitations;
- SQL database in Fabric in preview;
- Activator; and
- Data Agent.

Support for an item type doesn't imply that every feature, connector, sharing
mode, or cross-workspace operation is supported.

## Cogito-related design considerations

### SQL analytics endpoint and Warehouse

- SQL Server Management Studio is supported through workspace-level Private
  Link.
- Use the workspace-private connection string.
- The hostname includes `z{xy}`, where `{xy}` is derived from the workspace ID.
- The SQL hostname isn't included in the private endpoint DNS configuration
  list, so it requires explicit validation.
- The referenced Microsoft setup guidance doesn't publish a separate
  workspace-level A-record recipe for the SQL hostname. This lab doesn't
  generate a guessed record; the provider-supplied private connection string
  and its DNS path are a deployment go/no-go check.
- All SQL analytics endpoints and Warehouses in a workspace share the same
  Tabular Data Stream hostname.

### Power BI semantic models

Power BI semantic models aren't supported in restricted workspaces. This is a
major preflight decision for analytics solutions. If the managed workspace
contains semantic models, don't assume workspace inbound restriction can be
enabled.

### SQL database in Fabric

Workspace-level Private Link support is in preview:

- the SQL database must exist before Private Link is enabled; and
- a SQL database can't be created after workspace-level Private Link is
  enabled.

## Feature limitations

### General management

- Item sharing links aren't supported after restriction.
- Admin APIs aren't covered by workspace-level Private Link in the same way as
  workspace-scoped APIs.
- Workspace monitoring isn't currently supported.
- The OneLake Catalog **Govern** tab isn't available.
- Direct Monitoring hub level-two links might not work as expected.
- OneLake File Explorer also requires tenant access through public access or a
  tenant-level private link.

### Inbound and outbound protection

The Fabric portal doesn't currently enable both inbound workspace Private Link
protection and outbound access protection together. Use the workspace network
communication policy API when both policies are required.

Inbound Private Link doesn't secure Fabric-to-source traffic. Managed private
endpoints and source firewalls are a separate design.

### Data Engineering

- Cross-workspace Lakehouse access requires a managed private endpoint.
- Cross-region shortcuts aren't supported through managed private endpoints.
- Shortcut transforms aren't supported in restricted workspaces.
- Fully qualified workspace and Lakehouse IDs are required for certain
  cross-workspace paths.
- Friendly names don't work for Spark workspace-level Private Link paths.

### Data Factory and Dataflows Gen2

- Workspace staging isn't supported for Fabric Data Warehouse, Snowflake, or
  Teradata connectors in Copy activity and Copy job.
- Copy to Eventhouse isn't supported.
- Dataflows Gen2 requires a virtual network data gateway in the same virtual
  network as the workspace private endpoint.
- Dataflow-to-dataflow access through the Power Platform connector isn't
  supported in the described restricted scenario.
- Copilot in Dataflows Gen2 isn't supported.

### Eventstream, Eventhouse, and events

- Eventstream supports only a limited set of sources and destinations.
- Eventhouse as a direct-ingestion Eventstream destination isn't supported.
- Activator as an Eventstream destination isn't supported.
- Existing Eventstream migration has restrictions.
- Eventhouse doesn't support consuming from Eventstreams or SQL Server
  Tabular Data Stream endpoints in the documented scenario.
- Event consumption across workspaces requires explicit private connectivity.

### Data Agent

- Source-specific Private Link limitations still apply.
- Cross-region Private Link access for SQL sources isn't supported.
- Microsoft Copilot and Copilot Studio integrations aren't supported through
  the documented private-link pattern.

## DNS and proxy limitations

- A workspace FQDN must contain the workspace ID without dashes and the correct
  `z{xy}` prefix.
- A private endpoint for another workspace doesn't provide private access to
  this workspace.
- Internet fallback must be designed explicitly where mixed public/private
  Fabric access is required. The template uses `NxDomainRedirect` when it owns
  the VNet link; central DNS owners must configure or approve equivalent
  behavior.
- Proxies and traffic interceptors, including cloud security proxies, can send
  requests through an unexpected regional egress and cause
  `RequestDeniedByInboundPolicy`.
- Validate resolution and routing from every user population, not only from a
  test virtual machine.

## Identity limitation

Cross-tenant Private Link creates connectivity only. It doesn't:

- invite users into the provider tenant;
- create business-to-business trust;
- satisfy Conditional Access;
- assign workspace roles; or
- grant data permissions.

Identity and network access must both succeed.

## Production decision checklist

Before approving production:

- [ ] Current supported-item list reviewed.
- [ ] Semantic models and deployment pipelines ruled out.
- [ ] Private SQL endpoint supplied and tested.
- [ ] Proxy and regional egress behavior tested.
- [ ] Cross-tenant identities and permissions validated.
- [ ] Private and negative network tests passed.
- [ ] Rollback tested.
