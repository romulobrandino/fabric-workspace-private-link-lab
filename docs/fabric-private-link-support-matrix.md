# Microsoft Fabric workspace Private Link support matrix

This page summarizes Microsoft's
[Supported scenarios and limitations for workspace-level private links](https://learn.microsoft.com/fabric/security/security-workspace-level-private-links-support).

Status reviewed: **December 8, 2026**

Fabric capabilities evolve. Recheck the Microsoft article before each
production design or change.

## Executive summary

Workspace-level Private Link can secure inbound access to many Microsoft Fabric
item types through a workspace-specific private endpoint.

The two most important blockers are:

1. **Deployment pipelines aren't supported.**
2. **Power BI semantic models aren't supported.**

If either blocker is present, Fabric doesn't allow the workspace to restrict
inbound public access. Conversely, after inbound public access is restricted,
unsupported items can't be created in that workspace.

> **Pipeline versus deployment pipeline:** Fabric Data Factory pipelines are
> supported. Fabric deployment pipelines used for lifecycle promotion between
> workspaces are not supported.

## Confirmed supported item types

| Fabric item or capability | Support status | Important notes |
|---|---|---|
| Lakehouse | Supported | Portal and REST APIs are supported. |
| SQL analytics endpoint | Supported | Use the workspace-private connection string and `z{xy}` hostname. |
| OneLake shortcut | Supported with limitations | Cross-workspace restricted access requires a managed private endpoint and approval. |
| Direct OneLake endpoint | Supported | Use the workspace-specific OneLake FQDN. |
| Notebook | Supported | Portal and REST APIs are supported. |
| Spark job definition | Supported | Batch jobs and supported APIs can be used. |
| Environment | Supported | Friendly-name workspace Private Link paths don't work for Spark. |
| Machine learning experiment | Supported | Portal and REST API support. |
| Machine learning model | Supported | REST API support. |
| Data Factory pipeline | Supported with limitations | Don't confuse it with deployment pipelines. |
| Copy job | Supported with limitations | Workspace staging and destination restrictions apply. |
| Mounted Data Factory | Supported | Managed through supported item APIs. |
| Warehouse | Supported | SQL Tabular Data Stream connectivity and SQL Server Management Studio are supported. |
| Dataflows Gen2 continuous integration and continuous delivery | Supported with limitations | Requires a virtual network data gateway in the same VNet; Copilot isn't supported. |
| Variable library | Supported with limitations | Variable libraries can't currently be accessed from a Pipeline. |
| Mirrored database | Supported for listed sources | Unsupported mirroring types can pause when public access is denied. |
| Eventstream | Supported with significant limitations | Source, destination, migration, and artifact-count restrictions apply. |
| Eventhouse | Supported with limitations | Eventstream consumption and SQL Server TDS endpoints aren't supported. |
| SQL database in Fabric | Preview | The SQL database must exist before Private Link is enabled. |
| Activator | Supported with limitations | Supported ingestion paths differ between tenant and workspace Private Link. |
| Data Agent | Supported with limitations | Source limitations apply; cross-region SQL and Copilot integrations aren't supported. |

## Unsupported blockers

### Deployment pipelines

- A workspace assigned to a deployment pipeline can't be configured to deny
  public access.
- Deployment pipelines can't connect to a restricted workspace.
- This restriction doesn't mean Fabric Data Factory pipelines are unsupported.

### Power BI semantic models

- A workspace containing a Power BI semantic model can't enable workspace-level
  inbound restriction.
- Semantic-model creation can be disabled or fail in a restricted workspace.
- Default semantic models stopped being created automatically on
  September 5, 2025.
- Existing default semantic models were decoupled from their parent items on
  November 30, 2025.

Inventory existing workspaces rather than assuming these platform changes
removed every semantic model.

## Workspace-scoped management APIs

Fabric Core APIs under:

```text
v1/workspaces/{workspaceId}
```

operate in a workspace context and support workspace-level Private Link where
documented.

Examples:

- Items
- Folders
- Git
- Managed private endpoints
- Job Scheduler
- OneLake data access roles
- OneLake shortcuts
- Tags
- Workspaces
- External data shares provider

Admin APIs using:

```text
admin/workspaces/{workspaceId}
```

aren't covered by workspace-level Private Link in the same way. Tenant-level
network policy governs the admin API path.

The workspace network communication policy API remains available according to
Microsoft's documented tenant/private-link access matrix. Don't assume
workspace inbound restriction protects every tenant-scoped management API.

## Sharing and cross-workspace behavior

- Existing item-sharing links stop working when the item is in a restricted
  workspace.
- Recipients of external OneLake data shares must use the workspace FQDN.
- A shortcut from one restricted workspace to another requires a managed
  private endpoint and provider approval.
- Cross-region shortcuts aren't supported through managed private endpoints.
- Shortcut transforms aren't supported in restricted workspaces.

## Lakehouse and Spark considerations

- Same-workspace paths can use supported relative or full paths.
- Cross-workspace Lakehouse access requires a managed private endpoint.
- Fully qualified paths should use workspace and Lakehouse IDs rather than
  display names when crossing workspace boundaries.
- Spark workspace-level Private Link paths using friendly names don't work.
- Materialized lake view refresh is supported in preview.

## Warehouse and SQL analytics endpoint

Warehouse and SQL analytics endpoints are supported.

Use the private-link-specific connection string:

```text
{tenant-guid}-{workspace-guid}.z{xy}.datawarehouse.fabric.microsoft.com
```

Where:

- `z` is literal;
- `{xy}` is the first two characters of the workspace ID; and
- the GUIDs represent the tenant and workspace.

You can obtain workspace Private Link connection strings through the supported
REST API by using `privateLinkType=Workspace`.

SQL Server Management Studio can connect through the workspace-level private
link using SQL Tabular Data Stream. All SQL analytics endpoints and Warehouses
in a workspace share the same TDS hostname.

The Warehouse SQL FQDN isn't included in the private endpoint DNS configuration
list, so validate its DNS behavior separately.

## SQL database in Fabric preview

Current preview requirements:

- the SQL database must exist before workspace-level Private Link is enabled;
- a SQL database can't be created after the workspace Private Link is enabled.

Treat preview behavior as subject to change.

## Data Factory and Dataflows Gen2

### Pipelines, copy jobs, and mounted Data Factory

Unsupported scenarios include:

- workspace staging for Fabric Data Warehouse, Snowflake, and Teradata
  connectors in Copy activity and Copy job; and
- Copy to Eventhouse.

Use external staging where Microsoft recommends it.

### Dataflows Gen2

- Use a virtual network data gateway.
- The gateway must be in the same VNet as the workspace private endpoint.
- Dataflow-to-dataflow access through the Power Platform Dataflow connector
  isn't supported in the described restricted scenario.
- Copilot in Dataflows Gen2 isn't supported.

## Real-Time Intelligence

### Eventstream

- Only a limited set of sources and destinations is supported.
- Eventhouse as a direct-ingestion destination isn't supported.
- Activator as an Eventstream destination isn't supported.
- Existing Eventstream migration has restrictions.
- A maximum of 300 Eventstream artifacts is supported per workspace.

### Eventhouse

Unsupported:

- consuming events from Eventstreams; and
- SQL Server TDS endpoints.

### Azure, Fabric, and Business events

Consumers in other workspaces require private connectivity to a restricted
source workspace. Existing configurations can pause after policy changes;
Microsoft retains paused events for the documented period.

## Mirroring

Microsoft currently lists inbound protection support for:

- open mirroring;
- Azure Cosmos DB mirroring;
- Azure SQL Database mirroring;
- Azure SQL Managed Instance mirroring;
- SAP mirroring;
- SharePoint List mirroring; and
- SQL Server 2025 mirroring.

For other mirroring types, active mirrored databases can pause when inbound
public access is denied.

Open-mirroring publishers must write to the OneLake landing zone through a
private-link workspace FQDN when the workspace is restricted.

## Data Agent

Data Agents can use supported data sources in a restricted workspace, but:

- every underlying source limitation still applies;
- cross-region Private Link for SQL sources isn't supported; and
- Microsoft Copilot and Copilot Studio integrations aren't supported through
  this Private Link pattern.

## Supported management tools

Microsoft documents support for:

- Fabric portal from the associated private endpoint;
- supported Fabric REST APIs;
- SQL Server Management Studio for Warehouse;
- Storage Explorer;
- Azure Storage Explorer;
- PowerShell;
- AzCopy; and
- other supported Azure Storage tools for OneLake.

OneLake File Explorer also requires tenant access through public access or a
tenant-level private link.

## Platform limits

| Limit or requirement | Current documented value |
|---|---|
| Supported capacity | Fabric F SKU |
| P SKU and trial | Not supported |
| Private Link services per workspace | 1 |
| Private endpoints per workspace | 100 by default |
| Workspace Private Link services per tenant | 500 by default |
| Workspace Private Link service creation rate | 10 per minute |
| Workspace deletion | Blocked while its Private Link service exists |

Use Microsoft support when documented default limits need to be increased.

## Additional platform limitations

- The Fabric portal doesn't enable inbound and outbound workspace protection
  together. Use the network communication policy API when both are required.
- The OneLake Catalog **Govern** tab isn't available.
- Workspace monitoring isn't currently supported.
- Direct Monitoring hub level-two links can behave unexpectedly.
- Network proxies and traffic interceptors can bypass the expected private
  route, especially across regions.
- Fabric portal access to a restricted workspace must originate through the
  associated workspace private endpoint.

## Common errors

### `RequestDeniedByInboundPolicy`

The request didn't originate through an allowed network path.

Check:

- workspace-specific FQDN;
- private DNS resolution;
- private endpoint approval;
- client network location;
- proxy egress; and
- regional routing.

### `InboundRestrictionNotEligible`

The workspace contains or is associated with an unsupported item or feature.

Check:

- Power BI semantic models;
- deployment-pipeline assignment; and
- the latest supported-item matrix.

## Official Microsoft documentation

### Primary workspace Private Link guidance

- [Workspace-level private links overview](https://learn.microsoft.com/fabric/security/security-workspace-level-private-links-overview)
- [Set up and use workspace-level private links](https://learn.microsoft.com/fabric/security/security-workspace-level-private-links-set-up)
- [Supported scenarios and limitations](https://learn.microsoft.com/fabric/security/security-workspace-level-private-links-support)
- [Cross-workspace communication](https://learn.microsoft.com/fabric/security/security-cross-workspace-communication)
- [Tenant-level Private Link overview](https://learn.microsoft.com/fabric/security/security-private-links-overview)
- [Set workspace network communication policy](https://learn.microsoft.com/rest/api/fabric/core/workspaces/set-network-communication-policy)

### Fabric Core APIs

- [Items](https://learn.microsoft.com/rest/api/fabric/core/items)
- [Folders](https://learn.microsoft.com/rest/api/fabric/core/folders)
- [Git](https://learn.microsoft.com/rest/api/fabric/core/git)
- [Managed private endpoints](https://learn.microsoft.com/rest/api/fabric/core/managed-private-endpoints)
- [Job Scheduler](https://learn.microsoft.com/rest/api/fabric/core/job-scheduler)
- [OneLake data access security](https://learn.microsoft.com/rest/api/fabric/core/onelake-data-access-security)
- [OneLake shortcuts](https://learn.microsoft.com/rest/api/fabric/core/onelake-shortcuts)
- [Tags](https://learn.microsoft.com/rest/api/fabric/core/tags)
- [Workspaces](https://learn.microsoft.com/rest/api/fabric/core/workspaces)
- [External data shares provider](https://learn.microsoft.com/rest/api/fabric/core/external-data-shares-provider)

### Engineering, Warehouse, and SQL

- [Create a Lakehouse](https://learn.microsoft.com/fabric/data-engineering/create-lakehouse)
- [Materialized lake views](https://learn.microsoft.com/fabric/data-engineering/materialized-lake-views/schedule-lineage-run)
- [Create a Warehouse](https://learn.microsoft.com/fabric/data-warehouse/create-warehouse)
- [Warehouse REST API](https://learn.microsoft.com/rest/api/fabric/warehouse/items)
- [Get Warehouse connection string](https://learn.microsoft.com/rest/api/fabric/warehouse/items/get-connection-string)
- [SQL analytics endpoint connection](https://learn.microsoft.com/fabric/data-warehouse/how-to-connect)
- [Get SQL analytics endpoint connection string](https://learn.microsoft.com/rest/api/fabric/sqlendpoint/items/get-connection-string)
- [Create SQL database in Fabric](https://learn.microsoft.com/fabric/database/sql/create)

### Notebooks, Spark, and machine learning

- [Use notebooks](https://learn.microsoft.com/fabric/data-engineering/how-to-use-notebook)
- [Livy API endpoints](https://learn.microsoft.com/fabric/data-engineering/get-started-api-livy)
- [Create a Spark job definition](https://learn.microsoft.com/fabric/data-engineering/create-spark-job-definition)
- [Create and use an environment](https://learn.microsoft.com/fabric/data-engineering/create-and-use-environment)
- [Machine learning experiments](https://learn.microsoft.com/fabric/data-science/machine-learning-experiment)
- [Machine learning model REST API](https://learn.microsoft.com/rest/api/fabric/mlmodel/items)

### Data Factory and Real-Time Intelligence

- [Data pipeline and default destinations](https://learn.microsoft.com/fabric/data-factory/default-destination)
- [Copy job](https://learn.microsoft.com/fabric/data-factory/copy-job-activity)
- [Create and manage Eventstream](https://learn.microsoft.com/fabric/real-time-intelligence/event-streams/create-manage-an-eventstream)
- [Create an Eventhouse](https://learn.microsoft.com/fabric/real-time-intelligence/create-eventhouse)
- [Dataflows Gen2 APIs](https://learn.microsoft.com/fabric/data-factory/dataflow-gen2-public-apis)
- [Variable libraries](https://learn.microsoft.com/fabric/cicd/variable-library/get-started-variable-libraries)
- [Mirroring overview](https://learn.microsoft.com/fabric/mirroring/overview)
- [Private links for Real-Time events](https://learn.microsoft.com/fabric/real-time-hub/private-links-real-time-events)

## Design conclusion for the Cogito scenario

The Cogito-related Fabric design can use workspace-level Private Link when its
required items are in the supported list and its workspace contains no
blocking semantic models or deployment-pipeline assignment.

For a Warehouse or SQL analytics endpoint:

1. confirm workspace eligibility;
2. obtain the workspace-private connection string;
3. validate the `z{xy}` SQL hostname;
4. test TCP 1433 through the customer private endpoint;
5. validate cross-tenant Microsoft Entra authorization; and
6. deny public access only after private-path testing and rollback preparation.
