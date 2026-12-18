# Enterra Satellite Network — X4 9.00 QA checklist

This checklist is for the final in-game validation pass. XML well-formedness, Lua 5.1 syntax, static field-contract checks, and GitHub Actions do not replace these tests.

Before loading the mod, if Node.js 22 is available, run `npx x4-script-check --game "<X4 Foundations install folder>" EnterraSatelliteNetwork` from the repository root. This validates Mission Director, AI-script, and library patches against the installed game's actual schemas and libraries.

## Install and load

- [ ] Install only the `EnterraSatelliteNetwork` folder under `extensions`; leave the original `sectorsatellites` package untouched and disable that original extension while testing to avoid overlapping behavior.
- [ ] Confirm the extension is enabled and X4 reports no Mission Director, AI-script, or UI Lua errors.
- [ ] Open the top-level **Enterra Satellite Network** menu.
- [ ] Confirm opening the management menu requests an immediate network refresh and the initial snapshot appears without waiting for the five-minute background interval.
- [ ] Use **Refresh network now** and confirm the report updates.
- [ ] Save, reload, and confirm alert/automation settings and launch/loss counters persist.

## Network coverage order

- [ ] Assign **Maintain Satellite Network** to a player ship carrying basic satellites; confirm basic is the default. Enable **Prefer advanced satellites** and confirm advanced stock is used when available, with fallback to basic when it is not.
- [ ] Confirm it globally prioritises uncovered non-hostile trade stations across the galaxy before other stations, then active jump/highway gates, and finally central sector sensors; it obtains a safe position and deploys a satellite.
- [ ] Confirm operational and non-operational satellite counts are accurate globally and per sector.
- [ ] Confirm a station inside the satellite's actual radar range is reported as covered. Confirm sectors without an operational central sensor receive one within 20 km of the core.
- [ ] Repeat with advanced satellites and verify their larger radar range is respected.
- [ ] Repeat with L and XL deployment ships; confirm safe-position spacing scales with ship size and does not cause collision or deployment failures.
- [ ] Assign two coverage ships and confirm reservations prevent both ships from deploying at the same target. Cancel the ship waiting on the other ship's reservation and confirm it does not clear the active reservation.
- [ ] Confirm a ship with no satellite stock requests X4 resupply specifically for satellite stock and resumes after stock is restored.
- [ ] Confirm an unreachable sector or failed navigation path releases its reservation and retries later instead of looping forever.
- [ ] Confirm a ship pauses after its current operation when fleet automation is disabled.
- [ ] Confirm fully covered sectors cause the order to idle for five minutes and that successful deployments are followed by a 60-second cooldown before the next galaxy scan.

## Resource survey order

- [ ] Assign **Survey Resource Fields** to a player ship carrying resource probes.
- [ ] Select ore, set a minimum yield rating, then repeat with silicon and at least one gas ware.
- [ ] Confirm the ship selects a known, reachable, non-hostile, non-contested, non-hazardous sector with non-zero yield and an undetected resource area, then deploys at a safe resource position.
- [ ] Confirm the probe becomes operational and publishes its 9.0 best-yield reading; confirm the order then selects the next undetected resource area after a 60-second deployment cooldown, including a second distinct field in the same sector when available.
- [ ] Confirm the management menu shows probe readings only, reports non-operational probes separately, and labels sectors without any probe as undiscovered.
- [ ] Assign two survey ships to the same ware and confirm resource-area reservations and persistent probe assignments prevent duplicate deployments, including while a probe is waiting for its first reading. Cancel the ship waiting on the other ship's reservation and confirm it does not clear the active reservation. In a sector with multiple resource areas, confirm the order continues to the next undetected area after the first probe becomes operational.
- [ ] Confirm failed navigation releases the resource-area reservation and retries later; no eligible undetected resource area causes the order to idle and retry later.
- [ ] Confirm no-probe stock requests X4 resupply specifically for resource probes.

## Alerts and telemetry

- [ ] Confirm player-owned ships, stations, satellites, and resource probes detecting a hostile produce one throttled high-priority contact alert.
- [ ] Confirm a hostile attack on a player-owned asset produces an attack alert.
- [ ] Confirm a destroyed player satellite or resource probe increments the loss counter, while a collected or deliberately removed deployable does not count as a loss; collecting/removing a resource probe also releases its saved field assignment. Destroying a probe must release its saved resource-area assignment so the fleet can survey that field again if it becomes undetected.
- [ ] Disable network alerts and confirm notifications stop while launch/loss counters continue updating.
- [ ] Confirm player satellite and resource-probe launches increment the correct counters.

## Performance and save compatibility

- [ ] Leave the network active at SETA and normal speed; inspect Mission Director logs for repeated errors or runaway cue activity.
- [ ] Test with a large known galaxy and a large player asset group; confirm the 300-second audit and 60-second asset refresh remain responsive.
- [ ] Confirm manual refresh works without changing saved automation settings.
- [ ] Load a save created before the extension was installed and confirm settings, audit interval, all four launch/loss counters, reservation tables, and resource-area assignments initialise or migrate without errors.
- [ ] Remove the extension from a disposable test save and confirm the original Sector Satellites package remains unchanged.

## Release decision

Release only after all checks pass on X4 9.00 with the supported DLC set and no blocking errors remain in the Mission Director, AI-script, or Lua logs.
