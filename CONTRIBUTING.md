# Contributing

Contributions that improve security, clarity, automation, and alignment with
current Microsoft documentation are welcome.

## Before opening a pull request

1. Use only synthetic identifiers and examples.
2. Do not include Epic Galaxy, customer, or Microsoft-confidential content.
3. Run the repository validation workflow locally where possible.
4. Link changes in behavior to current public Microsoft documentation.
5. Explain any compatibility or security impact.

## Style

- Prefer explicit names over unexplained acronyms.
- Keep PowerShell compatible with PowerShell 7.
- Use Bicep for customer-side Azure resources.
- Use the documented ARM resource type and API version for the provider-side
  Fabric Private Link service.
- Never hardcode credentials.
- Fail explicitly when required values or permissions are missing.
