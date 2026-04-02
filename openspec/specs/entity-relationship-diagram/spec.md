## Purpose

Define the canonical Mermaid entity-relationship diagram requirements for the butcher shop data model.

## Requirements

### Requirement: Mermaid entity-relationship diagram
The change SHALL provide an entity-relationship diagram in Mermaid format that represents the canonical data model selected for the butcher shop domain.

#### Scenario: Diagram is delivered in Mermaid
- **WHEN** the entity-relationship artifact is produced
- **THEN** it MUST use Mermaid syntax and describe the entities and relations defined by the canonical model

### Requirement: Diagram must mirror the relational model
The Mermaid diagram MUST stay aligned with the relational data model and SHALL not introduce entities or relationships that are absent from the canonical relational definition.

#### Scenario: Diagram consistency is checked
- **WHEN** the relational model defines an entity or relationship as part of the approved domain
- **THEN** the Mermaid diagram MUST represent that same entity or relationship with matching intent

### Requirement: Diagram must show branch, unit, and inventory transformation domains
The Mermaid diagram SHALL include the branch domain, the units-of-measure domain, and the inventory transformation domain as explicit parts of the model.

#### Scenario: Required support domains appear in the diagram
- **WHEN** the diagram is reviewed for coverage
- **THEN** it MUST include entities and relationships for branches, units of measure, and inventory transformations

### Requirement: Diagram must show classified transformation outputs
The Mermaid diagram MUST represent that a transformation can produce multiple outputs and that each output has a classification that distinguishes `saleable`, `reusable`, and `waste`.

#### Scenario: Multiple outputs are visible in the diagram
- **WHEN** a reviewer inspects the transformation area of the diagram
- **THEN** the diagram MUST show one-to-many output relationships and the existence of output classification

### Requirement: Diagram must show direct ticket-to-sale traceability
The Mermaid diagram SHALL represent that each sale document is linked to exactly one ticket in the approved business flow.

#### Scenario: Ticket and sale relation is shown
- **WHEN** the checkout flow is represented in the diagram
- **THEN** the relationship between ticket and sale MUST preserve the one-ticket-per-sale rule
