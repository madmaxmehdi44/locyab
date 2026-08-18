# Locyab — Project Instructions

## 1. Project Identity

Project name: `locyab`

Locyab is a real, production-oriented mobile application.

This is NOT an MVP, throwaway prototype, proof of concept, or temporary demo.

The project must be implemented with maintainability, extensibility, reliability, testability, Android lifecycle behavior, and future feature expansion in mind.

The primary target platform is Android mobile.

Flutter is the primary application framework.

Native Android/Kotlin code may be used where Android platform capabilities cannot be implemented reliably through Flutter alone.

Other platforms may be supported later, but cross-platform support must not compromise Android functionality.

---

## 2. Core Product Concept

Locyab exchanges geographic location between mobile devices through SMS.

The application has two operating modes:

- Client
- Server

The "Server" is another physical mobile phone running Locyab in Server mode.

There is no cloud server, backend server, database server, or Internet service involved in the core communication path.

The core communication path is:

Client phone
→ GPS
→ SMS
→ Server phone
→ SMS reception
→ message validation
→ coordinate parsing
→ location state
→ map

The initial protocol is intentionally simple.

---

## 3. Current SMS Protocol

At the current stage, the SMS payload MUST contain only latitude and longitude.

Format:

LAT,LNG

Example:

35.721903,51.334812

No other information is currently allowed in the payload.

Do NOT currently add:

- encryption
- JSON
- Client ID
- device ID
- SIM ID
- IMEI
- CPU ID
- timestamp
- accuracy
- labels
- metadata
- authentication token
- checksum
- command data

The current payload is intentionally plain text.

Do not extend the payload format unless the project requirements are explicitly changed.

The architecture must nevertheless make it possible to replace or extend the transport/message protocol later without rewriting the entire application.

---

## 4. Client Mode

When the application runs in Client mode, it must:

1. Obtain the device's geographic location.
2. Display the current location to the user.
3. Allow the user to configure the Server phone number.
4. Allow the user to start and stop location transmission.
5. Send the current location to the Server through SMS.
6. Continue sending according to a configurable transmission interval.
7. Clearly expose operational status to the user.
8. Handle location, SMS, permission, lifecycle, and runtime failures correctly.

The Client must not require an Internet connection for its core location transmission mechanism.

GPS/location acquisition and SMS transmission are independent concerns and must remain separately testable.

---

## 5. Server Mode

When the application runs in Server mode, it must:

1. Receive incoming SMS messages.
2. Identify valid Locyab location messages.
3. Validate latitude and longitude.
4. Parse the coordinates safely.
5. Update the current Client location.
6. Display the latest Client location on the map.
7. Display the last successful location update time/status.
8. Ignore malformed or unrelated SMS messages without crashing.
9. Persist appropriate state where required so the application behaves predictably across lifecycle events.

The application must not assume that every received SMS belongs to Locyab.

The message parser must reject invalid coordinates.

---

## 6. Client Count

The product is intended to support multiple Clients.

The implementation must therefore use abstractions and data structures that can support multiple Client records in the future.

However, do not introduce unnecessary complexity into the first implementation.

The current active behavior may operate with one Client initially.

Do not build a large fleet-management system.

Do not hard-code the architecture around exactly one Client.

The location/state layer should be capable of evolving from:

single Client

to:

multiple Clients

without replacing the core communication and map architecture.

---

## 7. Device Identification

The current SMS protocol does NOT include a device identifier.

Do not make the current system dependent on:

- IMEI
- SIM serial
- CPU ID
- Android hardware serial
- MAC address
- other restricted hardware identifiers

If the application needs an internal local identifier, use a generated application-scoped UUID and persist it locally.

That identifier must remain an internal application concept unless a future protocol explicitly requires transmitting it.

Do not attempt to bypass Android privacy/security restrictions to obtain hardware identifiers.

---

## 8. Location Transmission Interval

The Client must support a configurable location transmission interval.

The interval must be represented as application configuration rather than hard-coded logic.

The Server is intended to be able to control the Client's interval in a future version.

Therefore:

- separate interval configuration from SMS transport
- separate interval scheduling from GPS acquisition
- separate interval scheduling from UI
- do not tightly couple interval handling to the current LAT,LNG message format

Remote Server→Client interval control is a future protocol feature.

Do NOT implement a complex command protocol merely to simulate this feature now.

The current SMS payload remains LAT,LNG only.

---

## 9. Application Modes

The mode selection must occur at application startup.

The initial flow is conceptually:

Locyab
→ Choose Client
→ Choose Server

The selected mode must be represented explicitly in application state.

Mode-specific behavior must not be scattered throughout unrelated UI widgets.

Use clear separation between:

- Client behavior
- Server behavior
- shared services
- shared application state
- presentation

---

## 10. Android SMS Requirements

SMS is a core feature of this application.

Treat SMS handling as a platform capability with explicit abstraction.

The implementation must account for:

- sending SMS
- receiving SMS
- runtime permissions
- Android manifest permissions
- Android version differences
- SMS delivery/result behavior
- application lifecycle
- background behavior
- failure states
- unavailable SIM/network conditions
- duplicate messages
- malformed messages

Do not assume that Flutter alone can provide reliable production behavior for every SMS capability.

Use native Android/Kotlin integration when required.

Do not use undocumented APIs.

Do not create unsafe workarounds for Android security restrictions.

If Android imposes a platform restriction that affects a requested behavior, document it clearly and implement the most reliable supported architecture.

---

## 11. Android Location Requirements

Location acquisition must be implemented as a dedicated service/abstraction.

Account for:

- runtime permissions
- precise/approximate location
- foreground/background behavior
- GPS availability
- location service disabled state
- lifecycle transitions
- temporary location failures
- stale location data
- provider availability

Do not place location acquisition logic directly inside UI widgets.

The location layer must expose a clean application-level API.

---

## 12. Background Execution

The application is expected to operate correctly across Android lifecycle changes.

Do not assume that a Flutter widget remaining mounted is equivalent to the application being continuously active.

Design the application so that background behavior is an explicit architectural concern.

Where Android restrictions prevent unrestricted background execution, use supported Android mechanisms and document the limitation.

Do not fake background reliability.

Do not claim a feature is production-ready merely because it works while the app is open.

---

## 13. SMS Parsing

Create a dedicated parser/decoder component for the current message format.

Input:

LAT,LNG

Required validation:

- exactly two numeric fields
- latitude must be in [-90, 90]
- longitude must be in [-180, 180]
- surrounding whitespace should be handled safely
- malformed values must be rejected
- empty values must be rejected
- NaN/infinite values must be rejected
- parser failures must not crash the application

The parser must be independently testable.

Do not mix parsing logic with SMS receiving logic.

---

## 14. Location State

The current Client location is application state, not merely a temporary UI value.

The application must represent location state clearly.

At minimum, distinguish between:

- no location available
- location available
- location stale
- location update in progress
- location update failed

The Server must maintain the latest valid received location.

The map must consume application location state rather than parsing SMS directly.

---

## 15. Map

Do NOT use Google Maps.

Avoid Google Maps SDK and Google Maps API key requirements.

Use an OpenStreetMap-based Flutter map solution.

Preferred map technology:

`flutter_map`

The map must support:

- displaying a base map
- displaying the current/latest Client position
- updating the marker when a new location is received
- centering/focusing the map on the Client location
- future support for multiple markers

The map implementation must remain isolated from SMS and transport logic.

Do not make the map responsible for parsing messages.

---

## 16. Offline Map Direction

Offline support is a future capability, but the current architecture must not prevent it.

The map layer should be designed so a future offline tile provider/source can be introduced without rewriting:

- Client logic
- Server logic
- location state
- SMS transport
- message parsing

Do not introduce a complicated offline map database unless there is a clear technical reason.

Prefer a clean map abstraction over premature offline infrastructure.

---

## 17. Architecture

Use a modular architecture appropriate for a real application.

At minimum, separate these responsibilities:

### Presentation
UI, screens, widgets, user interaction.

### Application State
Mode, location state, SMS state, configuration, status.

### Domain
Location concepts, message concepts, interval/configuration concepts, application rules.

### Services
GPS/location service.
SMS service.
Persistence service.
Map/location presentation integration where appropriate.

### Platform Integration
Android-specific SMS and lifecycle integration.

The exact folder and class structure is not prescribed.

Choose the simplest architecture that provides clear separation of responsibility.

Do not introduce an architecture framework merely for the sake of using one.

Do not put business logic in widgets.

Do not put Android platform details in domain classes.

Do not put map implementation details in SMS services.

Do not put SMS implementation details in location services.

---

## 18. Dependency Management

Before adding dependencies:

1. Inspect the existing `pubspec.yaml`.
2. Determine the Flutter/Dart version.
3. Inspect the current Android configuration.
4. Check package compatibility.
5. Prefer maintained packages.
6. Minimize unnecessary dependencies.

Do not blindly use packages simply because they are popular.

For critical platform capabilities such as SMS and background execution, verify that the selected package actually supports the Android behavior required by the project.

If a package is insufficient, use a native Android integration instead of building the product around an unreliable dependency.

---

## 19. Persistence

Configuration and important application state that must survive application restarts should use appropriate persistent storage.

At minimum, consider persistence for:

- selected mode if product behavior requires it
- Server phone number
- transmission interval
- Client application UUID if used
- appropriate last-known state

Do not introduce a relational database unless the actual domain requires it.

Use the simplest durable storage appropriate for each piece of state.

---

## 20. Error Handling

Errors must be handled intentionally.

The UI should distinguish meaningful operational failures such as:

- location permission denied
- location unavailable
- GPS disabled
- SMS permission denied
- SMS send failure
- SMS receive unavailable
- malformed message
- map initialization failure
- invalid configuration

Do not silently swallow important failures.

Do not expose raw stack traces to normal users.

Log useful diagnostic information in development/debug mode.

Avoid logging sensitive information unnecessarily.

---

## 21. Logging

Introduce structured application logging where useful.

Logging should help diagnose:

- mode changes
- GPS acquisition
- SMS send attempts/results
- SMS reception
- parsing failures
- location updates
- lifecycle transitions
- permission state
- major errors

Do not log sensitive data unnecessarily.

Do not log raw private messages in production without a strong reason.

---

## 22. Testing

Testing is part of the implementation.

At minimum, create automated tests for:

- coordinate parsing
- coordinate validation
- invalid message handling
- location state transitions
- configuration/interval logic
- relevant domain logic

Platform-specific Android SMS behavior must also have an explicit integration/device test strategy.

Do not claim SMS functionality is verified merely because the Flutter project compiles.

Physical Android devices will likely be required to validate the complete Client↔Server flow.

---

## 23. Code Quality

Production-oriented code must be:

- null-safe
- modular
- readable
- testable
- maintainable
- reasonably documented
- free of unnecessary duplication

Avoid:

- giant files
- giant widgets
- global mutable state where unnecessary
- hard-coded configuration
- hidden side effects
- dead code
- fake implementations
- placeholder behavior presented as complete functionality

Do not over-engineer.

Prefer explicit and understandable code over abstract complexity.

---

## 24. Security Direction

Encryption is intentionally NOT part of the current protocol.

Do not implement encryption now.

However, do not design the architecture in a way that makes future protocol security impossible.

Future protocol evolution may introduce:

- Client identity
- message authentication
- encryption
- replay protection
- timestamps
- ACK messages
- Server→Client commands

These are future requirements.

Current requirement remains:

LAT,LNG

---

## 25. Future Protocol Direction

The communication architecture should conceptually separate:

Transport
→ SMS

from:

Message format
→ current LAT,LNG

This separation is required because future versions may introduce:

- encrypted payloads
- message types
- commands
- acknowledgements
- Client identifiers
- timestamps
- authentication

Do not implement those features now.

Prepare the architecture for them.

---

## 26. Multi-Client Future

The Server is expected to evolve into a multi-Client system.

Future concepts may include:

- Client registration
- Client IDs
- phone number association
- multiple current locations
- Client status
- last-seen time
- Client list
- individual configuration
- map markers per Client

Do not implement a complete multi-client management system now.

Do, however, avoid data structures and abstractions that make multiple Clients impossible.

---

## 27. Development Workflow

Before modifying code:

1. Inspect the complete project structure.
2. Inspect `pubspec.yaml`.
3. Inspect Android configuration.
4. Determine Flutter/Dart versions.
5. Determine what is already implemented.
6. Identify architectural constraints.
7. Identify platform limitations.
8. Form a concise implementation plan.

Then implement incrementally.

After implementation:

1. Run dependency resolution.
2. Run formatter.
3. Run analyzer.
4. Run automated tests.
5. Build the Android application.
6. Fix compilation/analyzer/test issues.
7. Verify Android permissions and manifest.
8. Verify critical flows as far as the environment allows.

Do not stop at analysis.

Do not stop after generating code.

The expected outcome is a modified, buildable, testable project.

---

## 28. Hermes Workflow

Use Hermes capabilities appropriately.

Before major implementation work:

- inspect available repository context
- inspect relevant skills when useful
- inspect the existing project before changing it
- use terminal/file tools for actual project work
- use todo/task tracking for multi-step implementation where useful
- use delegation only when a task is genuinely independent and delegation improves reliability

Do not delegate trivial work.

Do not create multiple agents merely for appearance of sophistication.

Do not overwrite existing files without inspecting them first.

Do not assume a dependency or API is current without verification when current documentation is necessary.

---

## 29. Changes to Requirements

The requirements in this file are the current product contract.

If implementation details conflict with the contract:

1. preserve product behavior
2. choose the simplest technically sound implementation
3. document important deviations
4. do not silently change requirements

If a platform restriction makes a requirement impossible exactly as specified, implement the closest supported behavior and report the limitation precisely.

Do not invent functionality to hide a limitation.

---

## 30. Definition of Done

A feature is not complete merely because source code exists.

A feature is complete when:

- implementation exists
- architecture is coherent
- analyzer passes
- relevant tests pass
- Android build succeeds
- permissions/configuration are correct
- runtime behavior has been verified where possible
- limitations are documented
- no obvious placeholder behavior remains

For device-only functionality, explicitly distinguish:

CODE VERIFIED

from:

DEVICE VERIFIED

---

## 31. Current Non-Negotiable Product Rules

The following rules must not be changed without an explicit project decision:

1. Locyab has Client and Server modes.
2. Client and Server communicate directly through SMS.
3. The Server is a physical Android phone running Locyab.
4. Current SMS payload is plain `LAT,LNG`.
5. Current SMS payload contains no encryption or additional metadata.
6. Google Maps is not used.
7. Android is the primary platform.
8. The project is production-oriented and designed for future evolution.
9. Multi-Client support is a future requirement and must remain architecturally possible.
10. Security enhancements will be added in a later protocol revision.

---

## 32. Working Principle

Build the smallest correct system that belongs to a real product.

Do not build a toy prototype.

Do not prematurely build every future feature.

Do not sacrifice architecture for speed.

Do not sacrifice reliability for abstraction.

Prefer simple, explicit, testable components with clean boundaries.

When uncertain, inspect the existing project and current platform/package documentation before making architectural assumptions.