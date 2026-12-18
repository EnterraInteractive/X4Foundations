# Enterra Satellite Network

A clean-room, standalone satellite-network overhaul for **X4: Foundations 9.00+**.

This extension is being developed independently. It does not bundle, modify, or redistribute the original Sector Satellites scripts or assets.

## Current implementation

- Initializes on new games and save loads.
- Maintains a shared network snapshot in the global MD namespace.
- Performs a low-frequency audit of known sectors and functional player-owned satellites.
- Counts known sectors, covered sectors, uncovered sectors, and deployed player satellites.
- Counts functional player-owned resource probes and sectors containing them, independently of satellite radar coverage.
- Reports X4 9.0 sector yield ratings for ore, silicon, ice, nividium, hydrogen, helium, and methane, plus the best active resource-probe rating in each known sector.
- Publishes a per-known-sector record containing the sector name, known station count, functional satellite count, resource-probe count, and separate coverage flags.
- Reports station-by-station radar coverage by comparing each known non-hostile station's distance with the actual maximum radar range of nearby functional satellites.
- Sends throttled high-priority alerts when a player-owned ship, station, satellite, or resource probe detects or is attacked by a hostile; alerts can be toggled in the management menu.
- Provides a management-menu switch to pause or resume all assigned fleet coverage orders without removing them from ships.
- Records player satellite and resource-probe launches through Mission Director events (session totals begin when the extension initializes; they are not retroactive).
- Publishes the launch counters and per-sector records to a native X4 management menu.
- Adds a standalone galaxy coverage overview to the top-level menu, with automatic overflow protection so it does not break X4's menu row.
- Adds a repeatable player-ship order that checks each known non-hostile station and active gate against the actual radar range of nearby functional player satellites, travels to uncovered targets using normal navigation, and deploys only where coverage is missing. Empty sectors receive a central sensor. Expiring shared target reservations prevent multiple assigned ships from racing to deploy at the same gap. The order requests normal X4 resupply when stock is empty.
- Writes a log entry only when network coverage totals change.
- Uses one shared audit rather than separate high-frequency galaxy scans for each feature.
- Rebalances vanilla equipment prices while preserving the vanilla production recipes:
  - Basic satellite: 1,000 Cr average.
  - Advanced satellite: 11,000 Cr average.
  - Resource probe: 1,150 Cr average.

## Planned systems

1. Configurable satellite/probe acquisition and deployment costs (initial economy rebalance is in place).
2. Fleet-operated deployment, gap filling, and maintenance (station/gate radar-gap targeting is implemented; replenishment behavior and navigation need in-game verification).
3. Shared station discovery and trade-intelligence refresh.
4. Hostile-contact detection, filtering, and alert routing.
5. Resource survey orchestration and coverage reports.
6. Galaxy-wide network management UI with per-sector status.
7. Save-safe settings migrations and performance controls.

## Development status

The current package now includes the native management-menu shell and live snapshot bridge, an initial autonomous gap-filling ship order, and the telemetry/equipment-price systems. The order and menu have not yet been exercised in a running X4 9.00 game. It is **not yet a complete feature release**. Final validation requires loading the extension in X4 9.00 and checking the Mission Director log and market prices in a test save. The XML files have been checked locally for well-formedness; in-game behavior is not yet verified.

## Installation

Copy the EnterraSatelliteNetwork folder into the game's extensions directory. Do not install it over the original Sector Satellites folder. Keep only one copy of this extension ID installed.
