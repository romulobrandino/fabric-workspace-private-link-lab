# Epic Cogito overview

## Executive description

Epic Cogito is Epic's integrated analytics and business intelligence
environment. It brings together reporting tools, dashboards, self-service
analysis, a catalog of analytics content, and multiple operational and
analytical data stores.

Healthcare organizations use Cogito to convert data generated through the Epic
electronic health record and related systems into information for clinical,
operational, financial, quality, and strategic decisions.

Public documentation from UC Davis Health describes Cogito as Epic's analytics
module and lists:

- Radar;
- Reporting Workbench;
- SlicerDicer;
- Analytics Catalog; and
- Chronicles, Clarity, and Caboodle.

The University of Iowa describes Cogito Palette as a unified experience for
visualizing and understanding data through Reporting Workbench, Radar, and
SlicerDicer.

Epic's current public **Healthcare Intelligence** positioning extends the
analytics story to:

- artificial intelligence-assisted workflows;
- a cloud-powered data integration platform;
- self-service reporting;
- peer benchmarking; and
- real-world evidence.

## Conceptual role in an Epic environment

Cogito is the analytics layer surrounding Epic's operational workflows. It is
not one database or one reporting tool.

```mermaid
flowchart LR
    Epic["Epic clinical, access, revenue,<br/>and operational workflows"]
    External["Approved external data sources"]

    subgraph Cogito["Epic Cogito analytics environment"]
        Chronicles["Chronicles<br/>operational data"]
        RWB["Reporting Workbench<br/>operational reporting"]
        Radar["Radar<br/>dashboards"]
        Slicer["SlicerDicer<br/>self-service exploration"]
        Catalog["Analytics Catalog<br/>governed content discovery"]
        Clarity["Clarity<br/>relational reporting data"]
        Caboodle["Caboodle<br/>enterprise data warehouse"]
    end

    Cloud["Cloud data integration and<br/>advanced analytics platforms"]
    Decisions["Clinical, operational,<br/>financial, and quality decisions"]

    Epic --> Chronicles
    Chronicles --> RWB
    RWB --> Radar
    Chronicles --> Clarity
    Clarity --> Caboodle
    External --> Caboodle
    Caboodle --> Slicer
    Catalog --> Radar
    Catalog --> RWB
    Caboodle --> Cloud
    Radar --> Decisions
    Slicer --> Decisions
    Cloud --> Decisions
```

This diagram is conceptual. Actual data movement, refresh intervals, supported
integrations, and deployment architecture depend on the organization's Epic
design and current Epic guidance.

## Core user-facing tools

### Radar

Radar provides dashboards tailored to organizational roles and workflows.
Dashboards can combine:

- performance indicators;
- visualizations;
- report links;
- Epic activities; and
- links to other governed resources.

Typical audiences include executives, service-line leaders, operations teams,
clinical leaders, and department managers.

### Reporting Workbench

Reporting Workbench supports operational reporting using configurable criteria,
columns, views, and result actions. It is commonly used when users need
workflow-oriented information from Epic without waiting for a separate
enterprise data-warehouse process.

Examples include:

- patient and encounter worklists;
- operational exceptions;
- quality follow-up;
- appointment and access analysis; and
- communication with defined patient populations.

### SlicerDicer

SlicerDicer provides self-service exploration of patient populations and other
supported data models. Users can apply criteria, divide populations into
segments, compare groups, visualize trends, and save analytical sessions.

Epic's public site also describes SideKick, an embedded artificial intelligence
assistant that can help create reports from plain-language questions. Avoid
assuming that every organization, model, or workflow has the same feature
availability.

### Analytics Catalog

The Analytics Catalog helps users discover available reports, dashboards,
metrics, and analytical content. A curated catalog reduces duplicate report
creation and helps organizations direct users to governed definitions.

## Data stores

### Chronicles

Chronicles is Epic's operational database environment. It supports the
transactional workflows used by the electronic health record.

Operational reporting can be close to the workflow, but production-system
performance and reporting design must be governed carefully.

### Clarity

Clarity provides relational reporting data for detailed and historical
analysis. It supports report development that isn't appropriate for direct
operational database queries.

### Caboodle

Caboodle is Epic's enterprise data-warehouse environment. It supports
standardized analytical models and can combine Epic and approved non-Epic data
for broader analysis.

The precise role of each store, extraction process, and refresh schedule is
organization-specific. Use current Epic implementation guidance rather than
assuming a universal topology.

## Common use cases

### Clinical and quality

- patient outcomes and quality measures;
- readmissions and length of stay;
- sepsis and deterioration risk;
- population-health cohorts;
- treatment effectiveness;
- care gaps; and
- clinical decision support.

### Operations

- bed and capacity utilization;
- patient throughput;
- appointment access;
- staffing and productivity;
- workflow bottlenecks;
- operating-room utilization; and
- service-line performance.

### Financial and revenue cycle

- denials and payer performance;
- charges, payments, and reimbursement;
- cost and supply transparency;
- resource utilization;
- revenue-cycle trends; and
- financial performance.

### Research and advanced analytics

- governed cohorts;
- predictive models;
- real-world evidence;
- data-science experimentation; and
- integration with approved external datasets.

## Governance requirements

Successful Cogito programs require more than technology.

### Metric governance

Organizations should define:

- metric owner;
- calculation and inclusion criteria;
- authoritative data source;
- refresh timing;
- approved audience; and
- change-control process.

Two dashboards with different definitions of the same metric can undermine
trust even when both are technically correct.

### Report governance

A mature reporting program addresses:

- when to use Radar, Reporting Workbench, SlicerDicer, Clarity, Caboodle, or an
  external analytics platform;
- duplicate and abandoned reports;
- certification or endorsement of trusted content;
- release and testing standards;
- report performance; and
- user education.

### Privacy and security

Analytics can contain protected health information. Controls commonly include:

- minimum-necessary access;
- role-based authorization;
- data classification;
- audit logging;
- appropriate de-identification;
- retention controls;
- secure export and sharing; and
- review of downstream analytics platforms.

A private network path doesn't replace these controls.

## Relationship to Microsoft Fabric

Microsoft Fabric can participate in a Cogito-related cloud analytics design,
but Cogito and Fabric aren't synonyms.

Possible Fabric roles include:

- a managed analytics workspace;
- Lakehouse or Warehouse processing;
- OneLake storage and access;
- SQL analytics endpoints;
- notebooks and data pipelines;
- integration of approved Epic and external data; and
- advanced analytics or artificial intelligence workloads.

The exact workload and ownership model must be confirmed with the Epic and
customer teams.

## What this Private Link project secures

This repository addresses:

```text
Customer client network
  -> customer private endpoint
  -> provider workspace Private Link service
  -> specific Epic-managed Fabric workspace
```

It can help secure supported inbound access to:

- workspace APIs;
- OneLake endpoints;
- supported Lakehouse and Warehouse resources;
- supported SQL analytics endpoints; and
- other item types listed in current Microsoft documentation.

It does **not** automatically secure:

- Epic Hyperspace;
- the Chronicles operational environment;
- all Clarity or Caboodle deployments;
- every Cogito reporting tool;
- Fabric outbound connections to source systems; or
- identity and item authorization.

## Questions to clarify with Epic and the customer

1. Which tenant owns the Fabric workspace?
2. Which Cogito-related workload is hosted in that workspace?
3. Which Fabric item types are present?
4. Are Power BI semantic models present?
5. Is the workspace assigned to a deployment pipeline?
6. Which endpoint should customer applications use?
7. Is a workspace-private SQL connection string available?
8. Which customer networks and applications require access?
9. Which identities are authorized in the provider tenant?
10. Who approves the private endpoint connection and owns rollback?

## Interview-ready definition

> Epic Cogito is Epic's analytics and business intelligence environment. It
> combines user-facing tools such as Radar, Reporting Workbench, SlicerDicer,
> and the Analytics Catalog with operational and analytical data stores such as
> Chronicles, Clarity, and Caboodle. Health systems use it for clinical,
> operational, financial, quality, and research insights. In the architecture
> demonstrated by this repository, Microsoft Fabric is a specific cloud
> analytics workspace associated with a Cogito-related solution. The customer
> accesses that workspace through a cross-tenant Azure private endpoint, while
> identity, Fabric permissions, and broader Epic security remain separate
> controls.

## Public sources

- [Epic Healthcare Intelligence](https://www.epic.com/software/healthcare-intelligence/)
- [UC Davis Health - Epic Cogito](https://health.ucdavis.edu/data/epic-cogito.html)
- [University of Iowa - Cogito Data and Analytics](https://epicsupport.sites.uiowa.edu/epic-resources/cogito-data-and-analytics)
- [Surety Systems - Epic Cogito overview](https://www.suretysystems.com/insights/epic-cogito-unlocking-the-power-of-healthcare-analytics-for-better-care/)

The descriptions above are original summaries of public information. They
aren't substitutes for current Epic implementation and support documentation.
