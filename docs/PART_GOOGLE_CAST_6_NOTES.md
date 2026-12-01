# Google Cast Part 6 — Device discovery

## Included
- SDK-independent receiver discovery coordinator.
- Start/stop discovery lifecycle.
- De-duplicates devices by receiver ID, filters blank IDs/names, and sorts by name.
- Broadcast stream of device-list updates.

## WIRING REQUIRED
Provide a `GoogleCastDiscoveryTransport` adapter around the app's existing
Google Cast SDK:
- `Stream<List<GoogleCastDiscoveredDevice>> get deviceUpdates`
- `Future<void> startDiscovery()`
- `Future<void> stopDiscovery()`

Map SDK receiver identifiers and display names into
`GoogleCastDiscoveredDevice`. Reuse the app's existing discovery/session manager
if one already exists; do not start a second competing SDK scanner. Bind
`updates` to the existing device picker and dispose this coordinator with its
owner.

## Not verified
- No concrete Google Cast SDK adapter or device-picker UI is included.
- Android/iOS discovery permissions and SDK-specific lifecycle requirements
  have not been checked against the host project.
- Dart analyzer/tests and real receiver discovery have not been run.
