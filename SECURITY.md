# Security Policy

## Reporting a vulnerability

Do not open a public issue containing credentials, tenant IDs, workspace IDs,
private endpoint addresses, customer data, or undisclosed service behavior.

Report security concerns privately through GitHub's private vulnerability
reporting feature when it is available for this repository.

For vulnerabilities in Microsoft products or services, follow the
[Microsoft Security Response Center reporting process](https://www.microsoft.com/msrc/bounty).

## Public repository rules

Before contributing, remove:

- access tokens and credentials;
- real tenant, subscription, resource group, and workspace identifiers;
- customer names and private endpoint addresses;
- Fabric SQL endpoints from managed environments;
- private DNS records from customer networks;
- screenshots from customer or provider portals; and
- content copied from Epic Galaxy or other restricted documentation.

Use placeholder values such as:

```text
00000000-0000-0000-0000-000000000000
<provider-private-link-service-resource-id>
<provider-supplied-sql-endpoint>
```

## Shared-responsibility statement

This sample addresses a private network path. Security and compliance also
require identity governance, authorization, logging, data protection,
workload-specific controls, operational monitoring, and organizational
processes.
