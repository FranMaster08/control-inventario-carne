## Purpose

Define the canonical PostgreSQL schema requirements for the butcher shop data model.

## Requirements

### Requirement: PostgreSQL schema for butcher shop model
The change SHALL define a PostgreSQL-oriented SQL schema that implements the approved relational model for catalog, branches, units of measure, inventory, transformations, tickets, sales, and payments.

#### Scenario: SQL schema covers approved domains
- **WHEN** the SQL artifact is created
- **THEN** it MUST define tables and relationships for the approved operational domains of the model

### Requirement: Identifier and naming standards
The PostgreSQL schema MUST use `bigint` for primary and foreign key identifiers and SHALL use descriptive English names in `snake_case` for tables, columns, constraints, indexes, and relationships.

#### Scenario: SQL naming is reviewed
- **WHEN** a table, foreign key, or index is defined in the SQL schema
- **THEN** it MUST follow `bigint` identifier usage and descriptive `snake_case` naming conventions

### Requirement: Audit and logical enablement columns
Every table in the PostgreSQL schema MUST include the audit columns `created_at`, `updated_at`, `deleted_at`, `created_user`, `updated_user`, and `is_enable`, and those values MUST be designed to populate automatically when possible.

#### Scenario: Table includes required audit fields
- **WHEN** a table is declared in the SQL schema
- **THEN** the table MUST include the required audit and logical enablement columns

### Requirement: Units of measure as relational table
The PostgreSQL schema SHALL implement units of measure as a dedicated table and MUST use foreign key relationships instead of free-text unit storage in weight-dependent records.

#### Scenario: Product or transaction needs a unit
- **WHEN** a record depends on a weight unit for operation
- **THEN** the SQL schema MUST provide a foreign key path to the units-of-measure table

### Requirement: Multi-branch operational schema
The PostgreSQL schema MUST define a branch table and SHALL attach branch foreign keys to operational tables whose records are created or managed per physical location.

#### Scenario: Operational data belongs to a branch
- **WHEN** inventory, ticket, sale, or payment data is persisted
- **THEN** the SQL schema MUST allow the record to reference a branch through a foreign key

### Requirement: Transformation outputs with typed classification
The PostgreSQL schema SHALL support inventory transformations with multiple output records, and each output MUST store a classification that distinguishes `saleable`, `reusable`, and `waste`.

#### Scenario: Transformation produces saleable and non-saleable outputs
- **WHEN** one transformation event generates cuts, reusable byproducts, and waste
- **THEN** the SQL schema MUST support storing each output as a separate related record with its classification

### Requirement: Direct one-ticket-to-one-sale constraint
The PostgreSQL schema MUST enforce that each sale document references exactly one source ticket and SHALL prevent the same ticket from being reused across multiple sale documents.

#### Scenario: Ticket reuse is attempted
- **WHEN** a second sale tries to reference a ticket that is already linked to another sale
- **THEN** the SQL schema MUST provide a constraint that prevents duplicate sale usage of that ticket
