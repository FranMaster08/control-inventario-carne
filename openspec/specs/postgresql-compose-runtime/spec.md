## Purpose

Define the requirements for running a local PostgreSQL instance through Docker Compose under `infra/`.

## Requirements

### Requirement: Docker Compose runtime for PostgreSQL in `infra/`
The project SHALL provide a Docker Compose definition for a local PostgreSQL runtime at `infra/docker-compose.yml`.

#### Scenario: Compose artifact is created
- **WHEN** the infrastructure artifacts for local database runtime are reviewed
- **THEN** a Docker Compose file MUST exist at `infra/docker-compose.yml`

#### Scenario: Runtime uses PostgreSQL as the database service
- **WHEN** the Compose file is inspected
- **THEN** it MUST define a PostgreSQL service intended for local development use

### Requirement: PostgreSQL must be reachable from macOS host tools
The PostgreSQL runtime MUST publish a host port so that client applications running on macOS outside the Docker network, including DBeaver, can connect using `localhost`.

#### Scenario: DBeaver connects from the host
- **WHEN** a developer configures DBeaver on macOS to connect to the local database
- **THEN** the connection target MUST be `localhost` with the published PostgreSQL port from the Compose configuration

#### Scenario: Access is not limited to the internal Docker network
- **WHEN** PostgreSQL is started through Docker Compose
- **THEN** the service MUST expose its database port to the host and MUST NOT require another container as a proxy for local access

### Requirement: Runtime configuration must be parameterized
The Compose-based PostgreSQL runtime SHALL externalize the database name, database user, password, and published host port through environment variables, and the project MUST provide an example environment file alongside the Compose artifacts.

#### Scenario: Environment template is reviewed
- **WHEN** a developer inspects the infrastructure directory
- **THEN** an example environment file MUST be available for the Compose-based PostgreSQL runtime configuration

#### Scenario: Developer customizes local database settings
- **WHEN** a developer needs to change credentials or the host port for local execution
- **THEN** the runtime configuration MUST allow those values to be changed without editing hardcoded values inside the PostgreSQL service definition

### Requirement: Initial database state must be empty
The Compose-based PostgreSQL runtime MUST start with an empty database instance and SHALL NOT automatically execute the project's SQL schema during container startup.

#### Scenario: Container starts for the first time
- **WHEN** the PostgreSQL service is created from a clean local state
- **THEN** the database instance MUST be available without loading the project schema automatically

#### Scenario: Schema is applied by a developer tool
- **WHEN** the project schema needs to be loaded into the local PostgreSQL instance
- **THEN** that step MUST be performed manually by the developer from an external client or tool, not by automatic initialization from Compose

### Requirement: macOS usage must be documented
The project SHALL document the local runtime workflow for macOS, including how to start PostgreSQL with Docker Compose and how to connect from DBeaver using the published host port.

#### Scenario: Developer follows the local setup instructions
- **WHEN** a macOS developer reads the runtime documentation
- **THEN** the instructions MUST describe how to start the Compose stack and how to connect from DBeaver using `localhost`
