## Purpose

This contract implements a simple on-chain supply chain tracker used to record items and their lifecycle events. The design favors clear, auditable on-chain records and a minimal, gas-conscious on-chain state so that provenance and ownership transitions can be verified trustlessly.

## Assumptions

### Data model

- Items are represented as compact structs and identified by a single on-chain ID.
- Lifecycle events are appended (via events and/or mappings) rather than keeping large mutable histories in storage to save gas.

### Permissions and actors

- A small set of trusted roles (e.g., owner/administrator, manufacturer, transporter, retailer) manage item state transitions. Access control is enforced on mutating functions.
- Actors are identified by Ethereum addresses — off-chain identity mapping is out of scope.

### Immutability and trust

- Critical provenance data and state transitions are stored on-chain (or emitted as events) so they are tamper-evident.
- The system assumes participants act honestly or that disputes are resolved off-chain; the contract enforces permitted state transitions but not business-level dispute resolution.

### Gas and storage

- The implementation prefers event logs and compact storage patterns to minimize gas costs for frequent operations.
- Long or large off-chain documents (e.g., certificates) are referenced by hashes/URIs rather than stored on-chain.
