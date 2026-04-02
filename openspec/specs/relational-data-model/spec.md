## Purpose

Define the canonical relational data model requirements for butcher shop operations.

## Requirements

### Requirement: Canonical relational model for butcher shop operations
The change SHALL define a canonical relational data model in Markdown that covers the operational domain of the butcher shop, including catalog, inventory intake, inventory transformation, ticket generation, sale registration, payment registration, measurement units, and branch management.

#### Scenario: Core domain entities are documented
- **WHEN** the relational model document is created
- **THEN** it MUST identify the entities required for catalog, inventory, tickets, sales, payments, units of measure, and branches

### Requirement: Branch-aware operational relationships
The relational model SHALL represent multiple branches as first-class entities and MUST assign branch ownership to operational records whose behavior depends on physical location, including inventory, tickets, sales, and payments.

#### Scenario: Branch traceability is required
- **WHEN** an operational entity is generated in a specific physical location
- **THEN** the relational model MUST define a relationship that links that entity to a branch

### Requirement: Configurable units of measure
The relational model SHALL include a dedicated units-of-measure entity instead of storing the unit as free text, and products or operational records that depend on weight MUST reference the selected unit through a defined relationship.

#### Scenario: Weight unit must be selectable
- **WHEN** the business needs to work with pounds, kilograms, or other supported units
- **THEN** the relational model MUST provide a unit entity that can be selected and referenced by related data

### Requirement: Inventory transformation with classified outputs
The relational model SHALL represent each inventory transformation as a process that consumes an input record and produces one or more classified outputs. Each output MUST be classified as `saleable`, `reusable`, or `waste`.

#### Scenario: Transformation generates multiple outcomes
- **WHEN** a primary cut or large piece is transformed into smaller outputs
- **THEN** the relational model MUST support multiple output records for the same transformation and MUST preserve the classification of each output

### Requirement: Waste must be distinguishable from reusable byproducts
The relational model MUST distinguish real waste from reusable byproducts so that non-saleable outputs are not automatically treated as loss unless they are explicitly classified as `waste`.

#### Scenario: Reusable byproduct is not recorded as waste
- **WHEN** a transformation produces bone, fat, or another reusable byproduct
- **THEN** the relational model MUST allow that output to be recorded independently from waste

### Requirement: One ticket per sale document
The relational model SHALL define the sales flow so that each sale document corresponds to exactly one previously generated ticket, maintaining direct traceability from weighing to checkout.

#### Scenario: Sale references a single ticket
- **WHEN** a cashier registers a sale from a barcode ticket
- **THEN** the relational model MUST represent a one-to-one relationship between the sale document and the source ticket
