# Google Cast Part 5 — Connection lifecycle

## Included
- SDK-independent connection lifecycle coordinator.
- Observable states: disconnected, connecting, connected, reconnecting, failed.
- Bounded reconnect attempts with configurable delay.
- Explicit disconnect clears the remembered device and cancels pending retry.

## WIRING REQUIRED
Implement `GoogleCastConnectionTransport` using the project's actual Google Cast SDK:
- `Stream<GoogleCastConnectionEvent> get connectionEvents`
- `Future<void> connect(String deviceId)`
- `Future<void> disconnect()`

Forward SDK connection callbacks as `GoogleCastConnectionEvent(true)` on success
and `GoogleCastConnectionEvent(false, reason: ...)` on loss. Instantiate the
lifecycle coordinator from the existing Cast service/provider and dispose it
with that owner. Do not create a second SDK session if the app already owns one.

## Not verified
- This package does not include the project's original source tree or its SDK adapter.
- Dart/Flutter analyzer and tests have not been run in this environment.
- Reconnection behavior must be validated against real receiver devices and the
  chosen Cast SDK; SDKs may manage reconnects internally.
