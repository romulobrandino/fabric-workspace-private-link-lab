# Step-by-step deployment

This runbook separates provider and customer responsibilities. Replace every
placeholder locally; never commit real identifiers.

## Step 0: Configure cross-tenant identity access

Before creating the network path, complete
[Cross-tenant identity access](cross-tenant-identity.md).

At minimum:

1. **Tenant B - Epic Provider** confirms that it is onboarded for Fabric
   cross-tenant Warehouse access.
2. Epic privately supplies the provider tenant ID using the placeholder
   `<epic-provider-tenant-id>` in public material.
3. **Tenant A - Healthcare Customer** configures users, groups, Conditional
   Access, and multifactor authentication.
4. The customer grants cross-tenant consent using the documented Fabric API.
5. Fabric creates the corresponding provider-side service principals.
6. Epic grants the approved principals Warehouse permissions.
7. Epic supplies the workspace-private SQL connection string.
8. The customer validates Microsoft Entra authentication and authorization.

Supporting Microsoft documentation:

- [Cross-tenant access for Fabric data warehouses](https://learn.microsoft.com/fabric/enterprise/cross-tenant-access)
- [Cross-tenant access for providers](https://learn.microsoft.com/fabric/enterprise/cross-tenant-access-for-providers)
- [Microsoft Entra admin center](https://learn.microsoft.com/entra/fundamentals/entra-admin-center?view=o365-worldwide#explore-the-microsoft-entra-admin-center)

## Phase 0: network preflight

Complete [Prerequisites](prerequisites.md) and review
[Limitations](limitations.md).

Capture a change record containing:

- provider and customer owners;
- maintenance window;
- workspace compatibility result;
- provider tenant and workspace IDs;
- provider Private Link service resource ID;
- customer resource group, virtual network, and subnet;
- expected workspace and SQL endpoint FQDNs;
- approval and rollback contacts; and
- success and rollback criteria.

## Phase 1: provider tenant preparation

### Step 1: Create or identify the Fabric workspace

Open:

```text
https://app.fabric.microsoft.com/
```

The workspace must use an F SKU Fabric capacity.

The workspace ID appears after `/groups/` in the workspace URL:

```text
https://app.fabric.microsoft.com/groups/<WORKSPACE_ID>/?experience=fabric-developer
```

The equivalent Power BI portal address might appear as:

```text
https://app.powerbi.com/groups/<WORKSPACE_ID>/?experience=fabric-developer
```

Example:

```text
https://app.fabric.microsoft.com/groups/12345678-90ab-cdef-1234-567890abcdef/?experience=fabric-developer
```

Workspace ID:

```text
12345678-90ab-cdef-1234-567890abcdef
```

Epic securely supplies:

- Fabric provider tenant ID;
- Fabric workspace ID;
- provider approval contact; and
- the Private Link service resource ID created in Step 2.

Never commit the actual values.

### Enable workspace inbound rules

A Fabric administrator enables:

```text
Admin portal
  -> Tenant settings
  -> Advanced networking
  -> Configure workspace-level inbound network rules
```

Microsoft documents that tenant-setting changes can take up to 15 minutes.

### Verify workspace compatibility

Confirm:

- F SKU capacity;
- no unsupported item types;
- no Power BI semantic models;
- no deployment-pipeline assignment; and
- required Cogito-related item types are listed as supported.

Do not use a production workspace as the first test if its eligibility is
uncertain.

### Register the Fabric resource provider

Run in the provider Azure subscription:

```powershell
az provider register `
  --namespace Microsoft.Fabric `
  --wait
```

Microsoft recommends re-registering `Microsoft.Fabric` when workspace-level
private links are configured for the first time in a tenant.

### Step 2: Create the Private Link service in Azure

This step occurs in an Azure subscription associated with **Tenant B - Epic
Provider**, the same Microsoft Entra tenant that owns the Fabric workspace.

In the Azure portal:

1. Search for **Deploy a custom template**.
2. Select **Build your own template in the editor**.
3. Paste the following Microsoft template:

```json
{
  "$schema": "http://schema.management.azure.com/schemas/2015-01-01/deploymentTemplate.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {},
  "resources": [
    {
      "type": "Microsoft.Fabric/privateLinkServicesForFabric",
      "apiVersion": "2024-06-01",
      "name": "<resource-name>",
      "location": "global",
      "properties": {
        "tenantId": "<tenant-id>",
        "workspaceId": "<workspace-id>"
      }
    }
  ]
}
```

Replace:

| Placeholder | Required value |
|---|---|
| `<resource-name>` | Provider Private Link resource name, for example `pl-ehr01-prod` |
| `<tenant-id>` | Epic/Fabric provider Microsoft Entra tenant ID |
| `<workspace-id>` | Fabric workspace ID from Step 1 |

The inline `<<---` annotations sometimes used in working notes aren't valid
JSON and must not be added to the template.

A reusable parameterized equivalent is stored at:

```text
infra/provider/fabric-private-link-service.json
```

It can also be deployed with Azure CLI:

```powershell
az deployment group create `
  --resource-group <provider-resource-group> `
  --template-file infra/provider/fabric-private-link-service.json `
  --parameters `
      fabricPrivateLinkServiceName=<resource-name> `
      tenantId=<provider-tenant-id> `
      workspaceId=<workspace-id>
```

Capture the deployment output:

```powershell
$providerPlsId = az deployment group show `
  --resource-group <provider-resource-group> `
  --name <deployment-name> `
  --query properties.outputs.privateLinkServiceResourceId.value `
  --output tsv
```

Enable **Show hidden resources** in the Azure resource group if the resource
isn't visible. Copy the complete
`Microsoft.Fabric/privateLinkServicesForFabric` resource ID.

Share the resource ID with the customer through an approved secure channel.

## Phase 2: customer tenant preparation

### Step 3: Register the Fabric provider

```powershell
az provider register `
  --namespace Microsoft.Fabric `
  --wait
```

### Step 4: Prepare the virtual network

Use an existing governed virtual network whenever possible. The selected
subnet should:

- have at least 10 free IP addresses per workspace private endpoint;
- be reachable from intended customer clients;
- use a DNS path that can resolve the private zone; and
- comply with customer network policies.

For an isolated demonstration network:

```powershell
az deployment group create `
  --resource-group <customer-network-resource-group> `
  --template-file infra/customer/lab-vnet.bicep `
  --parameters `
      vnetName=vnet-fabric-private-lab `
      subnetName=snet-private-endpoints
```

The lab template does not deploy a virtual machine or Bastion.

### Step 5: Create the customer private endpoint

Copy and edit the example parameters:

```powershell
Copy-Item `
  infra/customer/main.bicepparam.example `
  infra/customer/main.bicepparam
```

Deploy:

```powershell
az deployment group create `
  --resource-group <customer-private-endpoint-resource-group> `
  --template-file infra/customer/main.bicep `
  --parameters infra/customer/main.bicepparam
```

The Bicep template creates:

- a manual private endpoint connection to the provider resource ID;
- either a new `privatelink.fabric.microsoft.com` zone or a reference to an
  existing central zone; and
- optionally, a virtual network link to the customer VNet with internet
  fallback enabled.

It does not create DNS A records because Microsoft requires the customer to use
the records reported by the approved private endpoint.

For an enterprise central-DNS design, set:

```bicep
param createPrivateDnsZone = false
param privateDnsZoneSubscriptionId = '<connectivity-subscription-id>'
param privateDnsZoneResourceGroupName = '<private-dns-resource-group>'
param privateDnsZoneName = 'privatelink.fabric.microsoft.com'
param managePrivateDnsVnetLink = true
param enableInternetFallback = true
```

`enableInternetFallback = true` applies `NxDomainRedirect` to a link managed by
the template. This lets Azure retry public recursion when the private zone
returns `NXDOMAIN` for a different Fabric workspace. If a central DNS team
already manages the VNet link, set `managePrivateDnsVnetLink = false` and have
that team verify the link's resolution policy. The template then doesn't deploy
to or modify the central DNS resource group. Don't create a second link for a
VNet that is already linked under another name.

## Phase 3: provider approval

### Step 6: Approve the pending connection

The provider Private Link service owner:

1. opens the Fabric workspace Private Link service in Azure;
2. reviews the requesting subscription and private endpoint;
3. confirms the request with the customer change owner; and
4. approves the connection.

Record the approval time and approver in the change record.

## Phase 4: customer DNS

### Step 7: Inspect private endpoint DNS configuration

Wait until the connection state is `Approved`, then inspect:

```powershell
az network private-endpoint show `
  --resource-group <customer-private-endpoint-resource-group> `
  --name <private-endpoint-name> `
  --query customDnsConfigs
```

### Step 8: Preview and create the reported records

First run the synchronization script without `-Apply`. This is a dry run:

```powershell
./scripts/Sync-FabricPrivateDnsRecords.ps1 `
  -PrivateEndpointSubscriptionId <private-endpoint-subscription-id> `
  -PrivateEndpointResourceGroup <customer-private-endpoint-resource-group> `
  -PrivateEndpointName <private-endpoint-name> `
  -PrivateDnsZoneSubscriptionId <private-dns-subscription-id> `
  -PrivateDnsZoneResourceGroup <private-dns-resource-group>
```

After reviewing the proposed records, apply them:

```powershell
./scripts/Sync-FabricPrivateDnsRecords.ps1 `
  -PrivateEndpointSubscriptionId <private-endpoint-subscription-id> `
  -PrivateEndpointResourceGroup <customer-private-endpoint-resource-group> `
  -PrivateEndpointName <private-endpoint-name> `
  -PrivateDnsZoneSubscriptionId <private-dns-subscription-id> `
  -PrivateDnsZoneResourceGroup <private-dns-resource-group> `
  -Apply
```

The subscription parameters can be omitted when both resources are in the
current Azure CLI subscription.

For corporate clients, configure conditional forwarding to the Azure private
zone through the customer's approved resolver architecture.

### Step 9: Validate name resolution

```powershell
./scripts/Get-FabricWorkspaceFqdns.ps1 `
  -WorkspaceId <workspace-id>
```

From the customer network:

```powershell
Resolve-DnsName `
  <workspace-id-without-dashes>.z<first-two-characters>.w.api.fabric.microsoft.com
```

The address must match the private endpoint configuration. Test every required
workspace endpoint, not only the API endpoint.

## Phase 5: application and SQL validation

### Step 10: Validate network connectivity

The Warehouse or SQL analytics endpoint hostname isn't included in the private
endpoint DNS configuration list. The referenced Microsoft setup guidance
doesn't publish a separate workspace-level record recipe for that hostname, so
this lab deliberately doesn't synthesize one. Use the private SQL connection
string supplied by the provider and inspect its resolution from the customer
network:

```powershell
Resolve-DnsName `
  <provider-supplied-private-link-sql-endpoint>
```

If it doesn't resolve to the expected private path, stop the change and resolve
the provider connection-string or DNS-forwarding requirement before denying
public access.

```powershell
./scripts/Test-FabricPrivateConnectivity.ps1 `
  -WorkspaceId <workspace-id> `
  -SqlEndpoint <provider-supplied-private-link-sql-endpoint>
```

Validate:

- private IP resolution;
- TCP 443 for workspace endpoints;
- TCP 1433 for the provider-supplied SQL endpoint when required;
- Fabric portal access from the private client path;
- authentication in the provider tenant; and
- authorization to the required Fabric items.

### Step 11: Perform a negative test

From a client outside the approved network:

- before public access is denied, document the expected public behavior;
- after public access is denied, verify the workspace returns an access
  restriction and doesn't expose data.

## Phase 6: deny public workspace access

### Step 12: Confirm the go/no-go checklist

- [ ] Private endpoint approved.
- [ ] All required DNS records resolve privately.
- [ ] Workspace API reachable on TCP 443.
- [ ] Required SQL endpoint reachable on TCP 1433.
- [ ] Authorized user can access required items.
- [ ] Unapproved client test is ready.
- [ ] Provider rollback operator is present.

### Step 13: Set the communication policy

Provider portal method:

```text
Workspace settings
  -> Inbound networking
  -> Allow connections from selected networks and workspace level private links
```

Provider API method:

```powershell
./scripts/Set-FabricWorkspaceInboundPolicy.ps1 `
  -TenantId <provider-tenant-id> `
  -WorkspaceId <workspace-id> `
  -DefaultAction Deny
```

Microsoft states that the workspace setting can take up to 30 minutes to take
effect.

### Step 14: Repeat validation

Repeat all private and negative tests after policy propagation.

## Rollback

Pre-stage and test the rollback operator's network path before setting the
workspace policy to `Deny`:

- If tenant-level public access is allowed, run the `Allow` command from an
  approved administrative client that has outbound public access to
  `api.fabric.microsoft.com`.
- If tenant-level public access is blocked, run it from a network that has a
  tenant-level private link and can reach `api.fabric.microsoft.com`.
- A network with only a workspace-level private link can't get or set the
  workspace communication policy while tenant-level public access is blocked.
  It isn't a valid rollback path.

If authorized clients can't reach the workspace:

1. Set the workspace communication policy to `Allow`.
2. Wait for policy propagation.
3. Confirm public access from the approved administrative path.
4. Keep the private endpoint for troubleshooting unless security policy
   requires immediate removal.
5. Validate provider approval state, customer DNS, routing, proxy behavior, and
   identity separately.

Rollback command:

```powershell
./scripts/Set-FabricWorkspaceInboundPolicy.ps1 `
  -TenantId <provider-tenant-id> `
  -WorkspaceId <workspace-id> `
  -DefaultAction Allow
```

Don't delete the provider Private Link service while customer endpoints still
depend on it. A workspace can't be deleted while its Private Link service
exists.
