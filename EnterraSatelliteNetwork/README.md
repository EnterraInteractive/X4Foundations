# Enterra Satellite Network

A clean-room, standalone satellite-network overhaul for **X4: Foundations 9.00+**.

This extension is being developed independently. It does not bundle, modify, or redistribute the original Sector Satellites scripts or assets.

## Current implementation

- Initializes on new games and save loads.
- Maintains a shared network snapshot in the global MD namespace.
- Performs a low-frequency audit of known sectors and operational player-owned satellites.
- Counts known sectors with and without operational satellites, plus operational and non-operational satellite totals.
- Counts operational player-owned resource probes and sectors containing them, independently of satellite radar coverage.
- Reports the best yield readings from operational resource probes for ore, silicon, ice, nividium, hydrogen, helium, and methane. Sectors without a probe are marked undiscovered; non-operational probes are counted separately, and the menu does not expose hidden sector-wide yield data.
- Publishes per-sector station totals, non-hostile trade-station totals, measured station radar coverage, actual 50 km core-area satellite coverage percentages, operational satellite counts, resource-probe counts, and probe-reported resource yields while preserving resource discovery fog.
- Reports trade-station radar coverage by comparing each known non-hostile trade station's distance with the actual maximum radar range of nearby operational satellites.
- Uses vanilla X4 radar and trade-offer intelligence: central sensors reveal nearby stations, then the fleet order prioritises known non-hostile trade stations and keeps them inside actual satellite radar range so their native trade prices and offers remain visible and refreshed. The mod does not fabricate or replace market prices.
- Sends throttled high-priority alerts when a player-owned ship, station, satellite, or resource probe detects or is attacked by a hostile, plus loss alerts when a satellite or resource probe is destroyed; network alerts can be toggled in the management menu.
- Provides a management-menu switch to pause or resume all assigned fleet coverage orders without removing them from ships, plus automatic refresh when the menu opens and a manual refresh action.
- Records player satellite/resource-probe launches and losses through Mission Director events (save totals begin when the extension is installed; they are not retroactive).
- Publishes the structured snapshot through the save-safe player blackboard to a native X4 management menu; Lua receives only a lightweight update event.
- Adds a standalone galaxy coverage overview to the top-level menu, with automatic overflow protection so it does not break X4's menu row.
- Adds a repeatable player-ship order that globally prioritises uncovered non-hostile trade stations, then other stations, active jump/highway gates, and finally central sector sensors. It checks actual radar range from operational player satellites, travels with normal navigation, finds collision-safe deployment positions, and deploys only where coverage is missing. It ensures each known sector has an operational central sensor within 20 km of its core. Expiring shared target reservations prevent multiple ships racing to the same gap. It uses basic satellites by default to keep costs low, offers a **Prefer advanced satellites** order option for 75 km coverage (versus 30 km basic range), and falls back to the other macro when the preferred type is out of stock; it requests satellite-category X4 resupply when both are empty, and waits 60 seconds between successful deployments.
- Adds a separate resource-survey ship order with a minable-ware selector and minimum yield setting (X4's 0–15 scale). It ranks known, reachable sectors by the selected ware, excludes hostile, contested, and unsafe sectors, and asks X4's native resource locator for the nearest still-undetected resource area in each candidate sector. It can deploy multiple probes in one sector when distinct resource areas remain undiscovered. Expiring reservations are keyed to the specific resource area, and save-safe probe assignments prevent duplicate deployments while a probe is still activating or waiting for its first reading, while still allowing separate fields in the same sector. Each ship waits for its probe to become operational and publish its best-yield reading, requests category-specific X4 resupply, and observes a 60-second cooldown between deployments.
- Writes a log entry only when network coverage totals change.
- Uses one shared audit rather than separate high-frequency galaxy scans for each feature.
- Rebalances vanilla equipment prices while preserving the vanilla production recipes:
  - Basic satellite: 1,000 Cr average.
  - Advanced satellite: 11,000 Cr average.
  - Resource probe: 1,150 Cr average.

## Using the ship orders

- Assign **Maintain Satellite Network** to a player ship carrying satellites. It prioritises known non-hostile trade stations, then other stations and active jump/highway gates; it also ensures each known sector has an operational central sensor within 20 km of its core.
- Assign **Survey Resource Fields** to a player ship carrying resource probes, then choose the minable ware and minimum yield rating (0–15). Each ship ranks known sectors by the selected ware, targets the nearest still-undetected resource area in each sector, and can deploy multiple probes in one sector when separate fields remain undetected; each probe reports its best yield across resource wares. The menu shows probe readings only, not hidden sector-wide yields.
- Both orders filter out sectors with no reachable gate path, use normal navigation, and request X4 resupply for the exact satellite or resource-probe deployable category they need. The management menu's fleet-automation switch pauses both orders after their current operation.

## Release gate

- GitHub Actions now validates Mission Director and AI-script XML against a pinned, recovered X4 9.00 schema reference, in addition to XML well-formedness, Lua 5.1 syntax, snapshot/UI field contracts, required order/event wiring, save migrations, and equipment prices. The final gate still requires checking against the user's installed 9.00 schemas and exercising the mod in a live game save, including performance.

## Optional future refinements

- Independent alert filters for hostile detection, attacks, and asset losses.
- Additional user-selectable satellite/probe price profiles beyond the current low-cost rebalance.

## Development status

The current package includes the native management menu and save-safe snapshot bridge, the autonomous radar-gap coverage order, the selected-ware resource-survey order, hostile-detection, attack, and deployable-loss alerts, save-safe alert/automation toggles, station-level coverage reporting, resource-yield telemetry, and the equipment-price rebalance. It is **not yet a complete feature release**: the UI, AI order, Mission Director events, resupply behavior, and runtime performance have not been exercised in a running X4 9.00 game. GitHub Actions now checks recovered X4 9.00 Mission Director/AI schemas, XML well-formedness, Lua 5.1 syntax, and required feature wiring; these checks still do not replace validation against the installed game build or an in-game test save.

## Installation

Copy the EnterraSatelliteNetwork folder into the game's extensions directory. This is a standalone alternative: do not install it over the original Sector Satellites folder, and disable the original Sector Satellites extension while using this one to avoid overlapping satellite behavior. Keep only one copy of this extension ID installed.
