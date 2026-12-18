-- Enterra Satellite Network: galaxy coverage overview.
-- Uses the native X4 menu Helper API; no third-party UI framework is required.

local menu = {
  name = "EnterraSatelliteNetworkMenu",
  updateInterval = 5,
  page = 1,
  infoLayer = 4,
  snapshot = nil,
  settingsLoaded = false,
  alertsEnabled = true,
  automationEnabled = true,
}

local TOP_LEVEL_ID = "enterrasatellitenetwork"
local SCROLLING_MARK = "esnOverflowScrolling"
local TOP_LEVEL_CHECK = 5

local function topLevelRoom()
  local shown = 0
  for _, entry in ipairs(Helper.topLevelMenus) do
    if Helper.checkTopLevelConditions(entry) then
      shown = shown + 1
    end
  end
  local max = (Helper.maxTableCols or 13) - 2
  return max - shown, shown, max
end

local function hasTopLevelEntry()
  for _, entry in ipairs(Helper.topLevelMenus) do
    if entry.id == TOP_LEVEL_ID then return true end
  end
  return false
end

local function enableTopLevelScrolling(shown, max)
  local cfg = Helper.topLevelConfig
  if not cfg or cfg.scrolling then return end
  cfg.scrolling = true
  cfg[SCROLLING_MARK] = true
  DebugError(string.format("[Enterra Satellite Network] Top menu has %d entries (limit %d); enabled scrolling to preserve access to all menus.", shown, max))
end

local function releaseTopLevelScrolling()
  local cfg = Helper.topLevelConfig
  if not (cfg and cfg.scrolling and cfg[SCROLLING_MARK]) then return end
  local room = topLevelRoom()
  if room >= 0 then
    cfg.scrolling = false
    cfg[SCROLLING_MARK] = nil
  end
end

local scheduleTopLevelCheck
local function checkTopLevelRow()
  menu.topLevelCheckQueued = nil
  if not hasTopLevelEntry() then return end
  local room, shown, max = topLevelRoom()
  if room < 0 then enableTopLevelScrolling(shown, max) else releaseTopLevelScrolling() end
end

scheduleTopLevelCheck = function()
  if menu.topLevelCheckQueued then return end
  menu.topLevelCheckQueued = true
  Helper.addDelayedOneTimeCallbackOnUpdate(checkTopLevelRow, false, getElapsedTime() + TOP_LEVEL_CHECK)
end

local function syncTopLevelEntry()
  if not Helper or not Helper.topLevelMenus then return end
  if not hasTopLevelEntry() then
    local list = Helper.topLevelMenus
    local pos = #list + 1
    for i, entry in ipairs(list) do
      if entry.id == "map" then
        pos = i + 1
        break
      end
    end
    table.insert(list, pos, {
      id = TOP_LEVEL_ID,
      name = "Satellite Network",
      icon = "tlt_map",
      shortcut = "",
      menu = menu.name,
      helpOverlayID = "toplevel_enterrasatellitenetwork",
      helpOverlayText = "Galaxy-wide satellite and resource-probe coverage",
      param = { 0, 0 },
    })
  end
  local room, shown, max = topLevelRoom()
  if room < 0 then enableTopLevelScrolling(shown, max) end
  scheduleTopLevelCheck()
end

local function split(value, separator)
  local result = {}
  if not value or value == "" then return result end
  for part in string.gmatch(value, "([^" .. separator .. "]+)") do
    result[#result + 1] = part
  end
  return result
end

local ffi = require("ffi")
local C = ffi.C
pcall(ffi.cdef, "typedef uint64_t UniverseID;")
pcall(ffi.cdef, "UniverseID GetPlayerID(void);")
local playerId = 0

local function ensurePlayerId()
  if playerId == 0 then
    local ok, rawPlayerId = pcall(function() return C.GetPlayerID() end)
    if not ok or rawPlayerId == nil then return false end
    playerId = ConvertStringTo64Bit(tostring(rawPlayerId))
  end
  return playerId ~= 0
end

local function asBoolean(value)
  return value == true or value == 1 or tonumber(value) == 1
end

local function readNetworkSnapshot()
  if not ensurePlayerId() then return nil end
  local ok, data = pcall(GetNPCBlackboard, playerId, "$ESN_NetworkSnapshot")
  if not ok or type(data) ~= "table" then return nil end

  local result = {
    known = tonumber(data.knownSectorCount) or 0,
    averageRadarCoverage = tonumber(data.averageRadarCoverage) or 0,
    covered = tonumber(data.coveredSectorCount) or 0,
    uncovered = tonumber(data.uncoveredSectorCount) or 0,
    satellites = tonumber(data.satelliteCount) or 0,
    inactiveSatellites = tonumber(data.nonOperationalSatelliteCount) or 0,
    probeSectors = tonumber(data.sectorsWithResourceProbes) or 0,
    probes = tonumber(data.resourceProbeCount) or 0,
    inactiveProbes = tonumber(data.nonOperationalResourceProbeCount) or 0,
    knownStations = tonumber(data.knownStationCount) or 0,
    tradeStations = tonumber(data.tradeStationCount) or 0,
    stationsWithRadarCoverage = tonumber(data.stationsWithRadarCoverage) or 0,
    satelliteLaunches = tonumber(data.satellitesLaunched) or 0,
    probeLaunches = tonumber(data.resourceProbesLaunched) or 0,
    satellitesLost = tonumber(data.satellitesLost) or 0,
    probesLost = tonumber(data.resourceProbesLost) or 0,
    sectors = {},
  }

  for _, sector in ipairs(data.sectors or {}) do
    result.sectors[#result.sectors + 1] = {
      name = tostring(sector.sectorName or ""),
      stations = tonumber(sector.stationCount) or 0,
      tradeStations = tonumber(sector.tradeStationCount) or 0,
      coveredStations = tonumber(sector.coveredStationCount) or 0,
      radarCoverage = tonumber(sector.sectorRadarCoverage) or 0,
      satellites = tonumber(sector.satelliteCount) or 0,
      inactiveSatellites = tonumber(sector.nonOperationalSatelliteCount) or 0,
      probes = tonumber(sector.resourceProbeCount) or 0,
      inactiveProbes = tonumber(sector.nonOperationalResourceProbeCount) or 0,
      hasInactiveProbe = asBoolean(sector.hasNonOperationalResourceProbe),
      covered = asBoolean(sector.hasSatelliteCoverage),
      surveyed = asBoolean(sector.hasResourceProbe),
      probeOre = tonumber(sector.bestProbeOreRating) or 0,
      probeSilicon = tonumber(sector.bestProbeSiliconRating) or 0,
      probeIce = tonumber(sector.bestProbeIceRating) or 0,
      probeNividium = tonumber(sector.bestProbeNividiumRating) or 0,
      probeHydrogen = tonumber(sector.bestProbeHydrogenRating) or 0,
      probeHelium = tonumber(sector.bestProbeHeliumRating) or 0,
      probeMethane = tonumber(sector.bestProbeMethaneRating) or 0,
    }
  end

  table.sort(result.sectors, function(a, b)
    if a.radarCoverage ~= b.radarCoverage then return a.radarCoverage < b.radarCoverage end
    local aStationCoverage = a.tradeStations > 0 and (a.coveredStations / a.tradeStations) or 1
    local bStationCoverage = b.tradeStations > 0 and (b.coveredStations / b.tradeStations) or 1
    if aStationCoverage ~= bStationCoverage then return aStationCoverage < bStationCoverage end
    return string.lower(a.name) < string.lower(b.name)
  end)
  return result
end

local function addTextRow(tableWidget, text, selectable, fontSize)
  local row = tableWidget:addRow(selectable or false, {})
  row[1]:createText(text, { fontsize = fontSize or Helper.standardFontSize })
  return row
end

function menu.cleanup()
  menu.infoFrame = nil
end

function menu.createFrame()
  Helper.clearDataForRefresh(menu, menu.infoLayer)
  menu.infoFrame = Helper.createFrameHandle(menu, {
    layer = menu.infoLayer,
    standardButtons = { back = true, close = true, help = false },
    width = Helper.viewWidth,
    height = Helper.viewHeight,
    x = 0,
    y = 0,
  })
  menu.infoFrame:setBackground("solid", { color = Color["frame_background_semitransparent"] })
  local topBottom = Helper.createTopLevelTab(menu, TOP_LEVEL_ID, menu.infoFrame, "", nil, true)
  local y = ((topBottom or 0) > 0) and (topBottom + Helper.borderSize) or Helper.frameBorder
  local width = Helper.viewWidth - 2 * Helper.frameBorder
  local height = Helper.viewHeight - y - Helper.frameBorder
  local tableWidget = menu.infoFrame:addTable(1, {
    tabOrder = 1,
    x = Helper.frameBorder,
    y = y,
    width = width,
    height = height,
  })

  addTextRow(tableWidget, "ENTERRA SATELLITE NETWORK", false, 16)
  addTextRow(tableWidget, "Galaxy-wide radar coverage and resource-probe deployment report", false)
  addTextRow(tableWidget, " ", false)

  addTextRow(tableWidget, " ", false)
  addTextRow(tableWidget, "NETWORK CONTROLS", false, 14)
  local alertRow = tableWidget:addRow(true, {})
  local alertButton = alertRow[1]:createButton({ height = 28 })
  alertButton:setText(menu.settingsLoaded and (menu.alertsEnabled and "Network alerts: ON  — click to disable" or "Network alerts: OFF  — click to enable") or "Network alerts: loading...")
  alertRow[1].handlers.onClick = function()
    AddUITriggeredEvent("EnterraSatelliteNetworkMenu", "ToggleAlerts", "")
  end
  local refreshRow = tableWidget:addRow(true, {})
  local refreshButton = refreshRow[1]:createButton({ height = 28 })
  refreshButton:setText("Refresh network now")
  refreshRow[1].handlers.onClick = function()
    AddUITriggeredEvent("EnterraSatelliteNetworkMenu", "RefreshNetwork", "")
  end
  local automationRow = tableWidget:addRow(true, {})
  local automationButton = automationRow[1]:createButton({ height = 28 })
  automationButton:setText(menu.settingsLoaded and (menu.automationEnabled and "Fleet automation: ON  — click to pause" or "Fleet automation: PAUSED  — click to resume") or "Fleet automation: loading...")
  automationRow[1].handlers.onClick = function()
    AddUITriggeredEvent("EnterraSatelliteNetworkMenu", "ToggleAutomation", "")
  end
  addTextRow(tableWidget, " ", false)
  addTextRow(tableWidget, "Ship orders: Maintain Satellite Network  |  Survey Resource Fields (choose a ware)", false)

  local snapshot = menu.snapshot
  if not snapshot then
    addTextRow(tableWidget, "Waiting for the first network audit...", false)
    addTextRow(tableWidget, "The network monitor runs automatically after the game loads.", false)
  else
    addTextRow(tableWidget, string.format("Known sectors: %d    With operational satellites: %d    Without satellites: %d",
      snapshot.known, snapshot.covered, snapshot.uncovered), false)
    addTextRow(tableWidget, string.format("Average 50 km core-area satellite coverage: %.1f%%", snapshot.averageRadarCoverage), false)
    addTextRow(tableWidget, string.format("Operational satellites: %d    Known stations: %d",
      snapshot.satellites, snapshot.knownStations), false)
    addTextRow(tableWidget, string.format("Non-hostile trade stations: %d    Radar-covered: %d    Uncovered: %d",
      snapshot.tradeStations, snapshot.stationsWithRadarCoverage, math.max(0, snapshot.tradeStations - snapshot.stationsWithRadarCoverage)), false)
    addTextRow(tableWidget, string.format("Operational satellites: %d    Non-operational: %d    Operational resource probes: %d in %d sectors    Non-operational: %d",
      snapshot.satellites, snapshot.inactiveSatellites, snapshot.probes, snapshot.probeSectors, snapshot.inactiveProbes), false)
    addTextRow(tableWidget, string.format("Recorded in this save — launched: %d satellites / %d probes    lost: %d satellites / %d probes",
      snapshot.satelliteLaunches, snapshot.probeLaunches, snapshot.satellitesLost, snapshot.probesLost), false)
    addTextRow(tableWidget, "SECTOR COVERAGE", false, 14)
    addTextRow(tableWidget, "50 km core     Sector     Trade covered / total trade / all known     Satellites active/inactive     Probes active/inactive     Best yield reported by operational probes", false)
    for _, sector in ipairs(snapshot.sectors) do
      local ratings
      if sector.surveyed then
        ratings = string.format("Best probe yield — Ore %.1f  Si %.1f  Ice %.1f  Niv %.1f  H2 %.1f  He %.1f  CH4 %.1f",
          sector.probeOre, sector.probeSilicon, sector.probeIce, sector.probeNividium,
          sector.probeHydrogen, sector.probeHelium, sector.probeMethane)
      elseif sector.hasInactiveProbe then
        ratings = "Resource probe present but not operational — readings unavailable"
      else
        ratings = "Resource data undiscovered — no probe"
      end
      addTextRow(tableWidget, string.format("%6.1f%%  %-24s  %3d / %3d / %3d              %3d/%d         %3d/%d   %s",
        sector.radarCoverage, sector.name, sector.coveredStations, sector.tradeStations, sector.stations, sector.satellites, sector.inactiveSatellites, sector.probes, sector.inactiveProbes, ratings), false)
    end
  end

  menu.infoFrame:display()
  menu.lastRefreshTime = getElapsedTime()
end

function menu.onShowMenu()
  syncTopLevelEntry()
  menu.snapshot = readNetworkSnapshot()
  AddUITriggeredEvent("EnterraSatelliteNetworkMenu", "RequestSettings", "")
  AddUITriggeredEvent("EnterraSatelliteNetworkMenu", "RefreshNetwork", "")
  Helper.setTabScrollCallback(menu, menu.onTabScroll)
  menu.createFrame()
end

function menu.onTabScroll(direction)
  local step = (direction == "right") and 1 or ((direction == "left") and -1 or 0)
  if step ~= 0 then Helper.scrollTopLevel(menu, TOP_LEVEL_ID, step) end
end

function menu.onUpdate()
  if menu.infoFrame then menu.infoFrame:update() end
end

function menu.onCloseElement(dueToClose)
  Helper.closeMenu(menu, dueToClose)
  menu.cleanup()
end

local function onSettingsUpdated(_, payload)
  local values = split(payload, "|")
  if #values < 2 then return end
  menu.alertsEnabled = values[1] == "1"
  menu.automationEnabled = values[2] == "1"
  menu.settingsLoaded = true
  if menu.infoFrame then menu.createFrame() end
end

local function onNetworkSnapshot()
  menu.snapshot = readNetworkSnapshot()
  if menu.infoFrame then menu.createFrame() end
end

local function init()
  if not Helper then return end
  Helper.registerMenu(menu)
  syncTopLevelEntry()
  RegisterEvent("ESN.NetworkSnapshot", onNetworkSnapshot)
  RegisterEvent("ESN.SettingsUpdated", onSettingsUpdated)
end

Register_OnLoad_Init(init)
