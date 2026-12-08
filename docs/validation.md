# Validation plan

Use this plan to prove network isolation without confusing connectivity,
authentication, and authorization.

## Evidence to collect

Keep evidence in an approved internal location, not this public repository.

- private endpoint provisioning and connection state;
- provider approval timestamp;
- private endpoint private IP addresses;
- required DNS records;
- name-resolution output from an approved customer client;
- TCP tests for HTTPS and SQL;
- Fabric portal or REST API access from the private path;
- successful authorized item access;
- denied access from an unapproved network; and
- communication policy before and after the change.

Redact tenant IDs, workspace IDs, endpoint names, customer addresses, and
tokens before sharing screenshots.

## Phase 1: before the private endpoint

Record:

```powershell
./scripts/Get-FabricWorkspaceFqdns.ps1 `
  -WorkspaceId <workspace-id>
```

For each required FQDN:

```powershell
[System.Net.Dns]::GetHostAddresses("<fqdn>")
```

Expected result: public resolution or no customer-private endpoint address.

Also inventory workspace items and confirm compatibility.

## Phase 2: after endpoint creation, before approval

```powershell
az network private-endpoint show `
  --resource-group <resource-group> `
  --name <private-endpoint-name> `
  --query properties.manualPrivateLinkServiceConnections
```

Expected result: a pending connection. DNS configuration might be incomplete
until provider approval.

## Phase 3: after provider approval

Confirm:

```powershell
az network private-endpoint show `
  --resource-group <resource-group> `
  --name <private-endpoint-name> `
  --query properties.manualPrivateLinkServiceConnections[].properties.privateLinkServiceConnectionState
```

Expected state: `Approved`.

Inspect custom DNS:

```powershell
az network private-endpoint show `
  --resource-group <resource-group> `
  --name <private-endpoint-name> `
  --query customDnsConfigs
```

Synchronize records, then run:

```powershell
./scripts/Test-FabricPrivateConnectivity.ps1 `
  -WorkspaceId <workspace-id> `
  -SqlEndpoint <provider-supplied-private-link-sql-endpoint>
```

Expected:

- workspace FQDNs resolve to the private endpoint addresses;
- TCP 443 succeeds for required workspace endpoints; and
- TCP 1433 succeeds for the SQL endpoint when required.

## Phase 4: identity and item access

From the same private client:

1. authenticate with an approved provider-tenant identity;
2. open the Fabric workspace;
3. open each required supported item;
4. query only approved test data; and
5. verify expected audit events.

Classify failures correctly:

| Symptom | Likely layer |
|---|---|
| DNS returns public IP | DNS configuration |
| DNS returns no result | Zone, link, forwarding, or record |
| TCP timeout | Routing, firewall, proxy, endpoint state |
| HTTP access restriction | Workspace communication policy or wrong path |
| Sign-in failure | Cross-tenant identity or Conditional Access |
| Access denied after sign-in | Fabric workspace or item authorization |
| SQL login failure after TCP succeeds | SQL authentication or authorization |

## Phase 5: after public access is denied

Repeat all private tests after the documented policy propagation window.

From an unapproved public client, verify:

- workspace content isn't accessible;
- the request is denied by inbound policy; and
- no alternate public endpoint bypass exists.

Do not test with production data.

## Phase 6: rollback test

Set public access back to `Allow`, wait for propagation, and verify recovery:

```powershell
./scripts/Set-FabricWorkspaceInboundPolicy.ps1 `
  -TenantId <provider-tenant-id> `
  -WorkspaceId <workspace-id> `
  -DefaultAction Allow
```

Record the time required for recovery. A rollback that hasn't been tested is
not a rollback plan.

## Acceptance criteria

The change is successful only when:

- required FQDNs resolve privately from every approved customer network;
- required ports connect through the private endpoint;
- authorized identities can access required items;
- unauthorized networks are denied after restriction;
- monitoring and audit evidence are available; and
- the provider can restore access if the private path fails.
