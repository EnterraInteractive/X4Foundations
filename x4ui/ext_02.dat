-- Interface-Mod "Klar & ruhig" - Stufe 3: Liste "Mein Besitz" nach dem realistischen Zielentwurf
-- (erzeugt von generator/besitz_lua.py aus dieser Vorlage und Teilen von menu_map.lua, Spielversion 9.00)
--
-- Ersetzt im Kartenmenue (MapMenu):
--   createPropertyOwned  - neuer Kopf: Titel mit Anzahl, Filtermarken (Pillen), Sortierzeile.
--                          Das Einsammeln der Daten ist unveraendert aus dem Spiel uebernommen.
--   createPropertySection - Abschnittskoepfe "FLOTTEN  3" statt der zentrierten Ueberschriften
--   createPropertyRow     - zweizeilige Schiffszeilen mit Statusmarke (Bild) und Schild/Huelle
-- Zeilendaten, Auswahl, Rechtsklick, Aufklappen, Untergebene und angedockte Schiffe bleiben wie im Spiel.
-- Stationen, Bauauftraege und die Suche nutzen bei den Zeilen weiter die Originaldarstellung.
-- Tritt ein Fehler auf, schaltet sich der neue Aufbau fuer den Rest der Sitzung ab (Meldung im Logbuch).


-- Texte (Stufe 24a): eigene Seite 77510 in t/0001-l049.xml (deutsch) bzw. t/0001-l044.xml (englisch)
local X4UI_TEXTPAGE = 77510
local function TX(id, ...)
	local text = ReadText(X4UI_TEXTPAGE, id)
	if select("#", ...) > 0 then
		local ok, out = pcall(string.format, text, ...)
		if ok then
			return out
		end
	end
	return text
end

-- Statusmarken sind Bilder mit Schrift: englische Fassung "_en" (Textdatei 77510/3001 = "en")
local MARKE_SUFFIX
local function MARKE(status)
	if MARKE_SUFFIX == nil then
		MARKE_SUFFIX = (TX(3001) == "en") and "_en" or ""
	end
	return "x4ui_marke_" .. status .. MARKE_SUFFIX
end

local ffi = require("ffi")
local C = ffi.C

local SCREEN = "X4UI"
local MAP_FONTSIZE = 9          -- config.mapFontSize im Spiel
local MAP_ROWHEIGHT = 16        -- config.mapRowHeight im Spiel
local INDENT = 12               -- Einrueckung je Ebene (unskaliert)
local CHIP_COLS = 3             -- Spalten fuer die Statusmarke
local BAR_COLS = 2              -- Spalten fuer Schild/Huelle
local CHIP_COLWIDTH = 34         -- Breite je Spalte der Statusmarke (unskaliert)
local BAR_COLWIDTH = 46          -- Breite je Spalte fuer Schild bzw. Huelle (unskaliert)
local TEXT_Y = 3                 -- Abstand des Namens vom oberen Zeilenrand
local CHIP_ASPECT = 4           -- Seitenverhaeltnis der Statusmarken-Bilder (256 x 64)
local PILL_ASPECT = 10          -- Seitenverhaeltnis der Filtermarke (640 x 64)

local menu
for _, m in ipairs(Menus or {}) do
	if m.name == "MapMenu" then
		menu = m
		break
	end
end

local function report(control)
	if type(AddUITriggeredEvent) == "function" then
		AddUITriggeredEvent(SCREEN, control)
	end
end

local function debugText(text)
	if type(DebugError) == "function" then
		DebugError("[X4UI] " .. tostring(text))
	end
end

if (not menu) or (type(menu.createPropertyRow) ~= "function") or (type(menu.createPropertyOwned) ~= "function") then
	debugText("Besitzliste: MapMenu nicht gefunden")
	return
end

-- Sind die Spielfunktionen (ffi) aus menu_map.lua auch hier erreichbar? Sonst nur die Zeilen umbauen.
local ffiOk = pcall(function ()
	local _ = C.GetPlayerID
	local _ = C.GetNumBuildTasks
	local _ = C.GetPlayerShipBuildTasks
	local _ = C.GetNumDockedShips
	local _ = C.IsUICoverOverridden
	local _ = ffi.new("BuildTaskInfo[?]", 1)
end)

local originalCreatePropertyOwned = menu.createPropertyOwned
local originalCreatePropertySection = menu.createPropertySection
local originalCreatePropertyRow = menu.createPropertyRow
local broken = false
-- Einstellungen aus x4ui.lua (Seite "Interface-Mod" im Einstellungsmenue); ohne x4ui.lua gelten die Standardwerte.
local SETTING_DEFAULTS = { namenfarbe = "gruen", besitzliste = "an", besitzlinien = "an" }
local function setting(key)
	if type(X4UI) == "table" and type(X4UI.get) == "function" then
		local ok, value = pcall(X4UI.get, key)
		if ok and value ~= nil then
			return value
		end
	end
	return SETTING_DEFAULTS[key]
end
local function off()
	return broken or (setting("besitzliste") == "aus")
end
local pendingReports = { ffiOk and "besitz_ok" or "besitz_teilweise" }

local function fail(where, err)
	broken = true
	debugText("Besitzliste Fehler (" .. where .. "): " .. tostring(err))
	pendingReports[#pendingReports + 1] = "besitz_fehler"
end

-- ------------------------------------------------------------------------------------------------------------
-- Statusmarken
-- ------------------------------------------------------------------------------------------------------------
local STATUS = {
	{ key = "wartet",  patterns = { "wait", "syncpoint", "queue", "holdposition", "holdfire" } },
	{ key = "kampf",   patterns = { "attack", "attacktarget", "protect", "escort", "police", "patrol", "intercept", "bombard", "defend", "defendposition", "defendarea", "guard", "intersectordefence", "intersectordefense", "plunder", "board", "flee", "tacticalorder", "lasertower", "deploystaticdefence", "deploystaticdefense" } },
	{ key = "handel",  patterns = { "trade", "autotrade", "repeatorders", "buy", "sell", "load", "unload", "transfer", "middleman", "distribut", "disitribut", "supply", "logistics", "depositinventory" } },
	{ key = "bergbau", patterns = { "mining", "automine", "localmining", "sectormining", "mine", "collect", "salvage", "prospect", "recycle" } },
	{ key = "bau",     patterns = { "build", "deploy", "equip", "repair", "transferworkers" } },
	{ key = "flug",    patterns = { "move", "travel", "flyto", "explore", "visit", "follow", "undock", "dockat", "dock", "search", "rescue", "taxi", "planet", "recon", "assist" } },
}

local function statusFor(rawicon, ordername, orderdescription, behaviourrawicon, behaviourname)
	-- Prefer the game's stable icon identifiers, then use the visible order/behaviour
	-- labels as a fallback. This keeps status chips useful when an order has no icon.
	local sources = {
		tostring(rawicon or ""),
		tostring(behaviourrawicon or ""),
		string.lower(tostring(ordername or "")),
		string.lower(tostring(behaviourname or "")),
		string.lower(tostring(orderdescription or "")),
	}
	for i, value in ipairs(sources) do
		sources[i] = string.lower(value)
	end
	local hasSource = false
	for _, value in ipairs(sources) do
		if value ~= "" then
			hasSource = true
			break
		end
	end
	if not hasSource then
		return "idle"
	end
	for _, entry in ipairs(STATUS) do
		for _, pattern in ipairs(entry.patterns) do
			for _, value in ipairs(sources) do
				if (value ~= "") and string.find(value, pattern, 1, true) then
					return entry.key
				end
			end
		end
	end
	return "aktiv"
end

local SIZES = { "ship_xl", "ship_l", "ship_m", "ship_s", "ship_xs" }
local function sizeText(classid)
	for _, class in ipairs(SIZES) do
		if Helper.isComponentClass(classid, class) then
			return Helper.getClassText(class)
		end
	end
	return ""
end

local function sameColor(a, b)
	return (type(a) == "table") and (type(b) == "table") and (a.r == b.r) and (a.g == b.g) and (a.b == b.b)
end

local function joinParts(parts)
	local out = {}
	for _, p in ipairs(parts) do
		if p and (p ~= "") then
			out[#out + 1] = p
		end
	end
	return table.concat(out, "  \194\183  ")    -- "  Â·  "
end

local function truncate(text, font, width)
	if (type(TruncateText) == "function") and width and (width > 0) then
		return TruncateText(text, font, Helper.scaleFont(font, MAP_FONTSIZE), width)
	end
	return text
end

-- ------------------------------------------------------------------------------------------------------------
-- Kopf: Filter und Sortierung
-- ------------------------------------------------------------------------------------------------------------
local FILTERS = {
	{ category = "propertyall",     label = TX(1110),            helpOverlayID = "mapst_po_propertyowned", helpText = { 1028, 3220 } },
	{ category = "stations",        label = TX(1111),       helpOverlayID = "mapst_po_stations",      helpText = { 1028, 3221 } },
	{ category = "fleets",          label = TX(1112),         helpOverlayID = "mapst_po_fleets",        helpText = { 1028, 3223 } },
	{ category = "unassignedships", label = TX(1113), helpOverlayID = "mapst_po_unassigned",    helpText = { 1028, 3224 } },
	{ category = "inventoryships",  label = TX(1114),    helpOverlayID = "mapst_po_inventory",     helpText = { 1028, 3225 } },
	{ category = "deployables",     label = TX(1115),      helpOverlayID = "mapst_po_deployables",   helpText = { 1028, 3226 } },
}
local SORTERS = {
	{ id = "name",   text = { 1001, 2809 } },
	{ id = "class",  text = { 1001, 8026 } },
	{ id = "hull",   text = { 1001, 1 } },
	{ id = "sector", text = { 1001, 11284 } },
}
local SECTION_LABELS = {
	ownedstations = TX(1121),
	ownedfleets = TX(1122),
	ownedships = TX(1116),
	inventoryships = TX(1117),
	owneddeployables = TX(1123),
}

-- ------------------------------------------------------------------------------------------------------------
-- Mods ueber kuertees UI Extensions (z. B. "Custom Tabs" von Mycu): Diese Mods melden sich mit Rueckrufen fuer
-- "Mein Besitz" an. MUIO baut die Liste selbst und ruft diese Rueckrufe an denselben Stellen auf wie UI Extensions:
-- Beginn (Reiterliste), nach dem Einsammeln der Daten (Filtern) und nach den Abschnitten (eigene Abschnitte).
-- Ohne UI Extensions gibt es menu.uix_callbacks nicht; dann bleibt alles wie bisher.
-- ------------------------------------------------------------------------------------------------------------
local uixConfig      -- bleibt zwischen den Aufrufen erhalten (wie die config-Tabelle der Karte)

local function uixCallbacks(name)
	local all = rawget(menu, "uix_callbacks")
	if (type(all) == "table") and (type(all[name]) == "table") and next(all[name]) then
		return all[name]
	end
	return nil
end

local function uixCall(name, ...)
	local list = uixCallbacks(name)
	if not list then
		return nil
	end
	local results = {}
	for id, cb in pairs(list) do
		if type(cb) == "function" then
			local ok, r = pcall(cb, ...)
			if ok then
				results[#results + 1] = r
			elseif type(DebugError) == "function" then
				DebugError("[X4UI] Rueckruf " .. name .. " (" .. tostring(id) .. "): " .. tostring(r))
			end
		end
	end
	return results
end

-- Reiter fuer die Filtermarken: eigene Beschriftung fuer die Reiter des Spiels, dazu Reiter anderer Mods
local function chipEntries()
	if not uixCallbacks("createPropertyOwned_on_start") then
		return FILTERS
	end
	if not uixConfig then
		local cats = {}
		for _, f in ipairs(FILTERS) do
			cats[#cats + 1] = { category = f.category, name = f.label, icon = "", helpOverlayID = f.helpOverlayID, helpOverlayText = ReadText(f.helpText[1], f.helpText[2]) }
		end
		uixConfig = { propertyCategories = cats, mapRowHeight = MAP_ROWHEIGHT, mapFontSize = MAP_FONTSIZE }
	end
	uixCall("createPropertyOwned_on_start", uixConfig)
	local own = {}
	for _, f in ipairs(FILTERS) do
		own[f.category] = f
	end
	local list = {}
	for _, c in ipairs(uixConfig.propertyCategories or {}) do
		if type(c) == "table" and c.category then
			if own[c.category] then
				list[#list + 1] = own[c.category]
			else
				local label = tostring(c.name or c.category)
				if (type(c.icon) == "string") and (c.icon ~= "") then
					label = "\027[" .. c.icon .. "] " .. label
				end
				list[#list + 1] = { category = c.category, label = label, helpOverlayID = c.helpOverlayID, helpText = nil, helpOverlayText = c.helpOverlayText, foreign = true }
			end
		end
	end
	if #list == 0 then
		return FILTERS
	end
	return list
end

local function filterActive(entry)
	if (menu.mode == "selectCV") and entry.foreign then
		local results = uixCall("onSetActiveStateForCVMode_on_createPropertyOwned", { category = entry.category })
		for _, r in ipairs(results or {}) do
			if r == true then
				return true
			end
		end
		return false
	end
	if menu.mode == "hire" then
		return entry.category ~= "deployables"
	elseif menu.mode == "selectCV" then
		return entry.category == "propertyall"
	elseif (menu.mode == "selectComponent") and menu.modeparam and (menu.modeparam[3] == "deployables") then
		return entry.category == "deployables"
	end
	return true
end

local function createHeader(frame, border, counts, numships, entries)
	local numcols = 6
	local tabtable = frame:addTable(numcols, {
		tabOrder = 2,
		reserveScrollBar = false,
		backgroundID = "solid",
		backgroundColor = Color["frame_background_semitransparent"],
		backgroundPadding = 0,
		frameborder = border.id,
	})

	-- Titel und Anzahl
	local row = tabtable:addRow(nil, { fixed = true, bgColor = Color["x4ui_transparent"], borderBelow = false })
	row[1]:setColSpan(3):createText(ReadText(1001, 1000), { font = Helper.standardFontBold, fontsize = 13, color = Color["x4ui_titel"], x = Helper.standardTextOffsetx + 4, y = 4, minRowHeight = 30 })
	row[4]:setColSpan(3):createText(string.format(TX(1118), numships, counts.stations or 0), { halign = "right", color = Color["x4ui_leise"], x = Helper.standardTextOffsetx + 4, y = 8, minRowHeight = 30 })

	-- Filtermarken, drei je Zeile
	local frow
	for i, entry in ipairs(entries or FILTERS) do
		if (i - 1) % 3 == 0 then
			frow = tabtable:addRow("property_tabs", { fixed = true, bgColor = Color["x4ui_transparent"], borderBelow = false })
		end
		local col = ((i - 1) % 3) * 2 + 1
		local isactive = (entry.category == menu.propertyMode)
		local cell = frow[col]:setColSpan(2)
		local width = math.floor(cell:getWidth() - Helper.scaleX(8))
		local height = math.max(Helper.scaleY(20), math.floor(width / PILL_ASPECT))
		local label = entry.label
		if counts[entry.category] then
			label = label .. "  " .. counts[entry.category]
		end
		local button = cell:createButton({
			scaling = false,
			width = width,
			height = height,
			x = Helper.scaleX(4),
			y = Helper.scaleY(3),
			bgColor = Color["x4ui_transparent"],
			highlightColor = Color["x4ui_hover"],
			borderColor = Color["x4ui_transparent"],
			active = filterActive(entry),
			mouseOverText = label,
			helpOverlayID = entry.helpOverlayID,
			helpOverlayText = entry.helpText and ReadText(entry.helpText[1], entry.helpText[2]) or entry.helpOverlayText,
		})
		button:setIcon("x4ui_pille_10", { width = width, height = height, x = 0, y = 0, color = isactive and Color["x4ui_filter_bg_aktiv"] or Color["x4ui_filter_bg"] })
		button:setText(label, { halign = "center", color = isactive and Color["x4ui_filter_fg_aktiv"] or Color["x4ui_filter_fg"], font = isactive and Helper.standardFontBold or Helper.standardFont })
		frow[col].handlers.onClick = function () return menu.buttonPropertySubMode(entry.category, col) end
	end

	-- Sortierzeile
	local srow = tabtable:addRow(true, { fixed = true, bgColor = Color["x4ui_transparent"] })
	srow[1]:createText(TX(1119), { color = Color["x4ui_leise"], x = Helper.standardTextOffsetx + 4 })
	for i, s in ipairs(SORTERS) do
		local col = i + 1
		local down = (menu.propertySorterType == s.id)
		local up = (menu.propertySorterType == s.id .. "inverse")
		local text = ReadText(s.text[1], s.text[2])
		if down then
			text = text .. " \027[table_arrow_inv_down]"
		elseif up then
			text = text .. " \027[table_arrow_inv_up]"
		end
		srow[col]:createButton({
			height = Helper.sortButtonHeight,
			bgColor = (down or up) and Color["x4ui_sortierung_aktiv"] or Color["x4ui_transparent"],
			highlightColor = Color["x4ui_hover"],
			borderColor = Color["x4ui_transparent"],
		}):setText(text, { halign = "center", color = (down or up) and Color["x4ui_titel"] or Color["x4ui_leise"] })
		srow[col].handlers.onClick = function () return menu.buttonPropertySorter(s.id) end
	end

	tabtable:setSelectedRow(menu.selectedRows.propertytabs or menu.selectedRows.infotable2 or 0)
	tabtable:setSelectedCol(menu.selectedCols.propertytabs or Helper.currentTableCol[menu.infoTable2] or 0)
	menu.selectedRows.propertytabs = nil
	menu.selectedCols.propertytabs = nil
	return tabtable
end

-- ------------------------------------------------------------------------------------------------------------
-- createPropertyOwned: Daten wie im Spiel, Kopf neu
-- ------------------------------------------------------------------------------------------------------------
local function newCreatePropertyOwned(state, frame, instance)
	local infoTableData = menu.infoTableData[instance]
	local entries = chipEntries()
	-- Reiter einer Mod, die es nicht (mehr) gibt: zurueck auf "Alle"
	do
		local known = false
		for _, e in ipairs(entries) do
			if e.category == menu.propertyMode then
				known = true
			end
		end
		if not known then
			menu.propertyMode = "propertyall"
		end
	end

	-- ===== aus menu_map.lua: Daten einsammeln =====
	infoTableData.maxIcons = 5
	infoTableData.shipIconWidth = menu.getShipIconWidth()
	local maxicons = infoTableData.maxIcons

	infoTableData.stations = { }
	infoTableData.fleetLeaderShips = { }
	infoTableData.unassignedShips = { }
	infoTableData.constructionShips = { }
	infoTableData.inventoryShips = { }
	infoTableData.deployables = { }
	infoTableData.subordinates = { }
	infoTableData.dockedships = { }
	infoTableData.constructions = { }
	infoTableData.fleetUnitData = { }
	infoTableData.fleetUnitSubordinates = { }
	infoTableData.fleetUnitReplacements = { }
	infoTableData.moduledata = { }

	local onlineitems = {}
	if menu.propertyMode == "inventoryships" then
		onlineitems = {}    -- x4ui: OnlineGetUserItems() ist fuer Erweiterungen gesperrt
	end

	local playerobjects = {}
	if Helper.isPlayerCovered() and (not C.IsUICoverOverridden()) then
		playerobjects[1] = ConvertStringTo64Bit(tostring(C.GetPlayerOccupiedShipID()))
	else
		playerobjects = GetContainedObjectsByOwner("player")
	end
	for i = #playerobjects, 1, -1 do
		local object = playerobjects[i]
		local object64 = ConvertIDTo64Bit(object)
		local name, hull, purpose, uirelation, sector, classid, realclassid, idcode, fleetname = GetComponentData(object, "name", "hullpercent", "primarypurpose", "uirelation", "sector", "classid", "realclassid", "idcode", "fleetname")
		if menu.isObjectValid(object64, classid, realclassid) then
			playerobjects[i] = { id = object, name = name, fleetname = fleetname, objectid = idcode, classid = classid, realclassid = realclassid, hull = hull, purpose = purpose, relation = uirelation, sector = sector }
		else
			table.remove(playerobjects, i)
		end
	end

	table.sort(playerobjects, menu.componentSorter(menu.propertySorterType))

	local playerid = C.GetPlayerID()
	for _, entry in ipairs(playerobjects) do
		local object = entry.id
		local object64 = ConvertIDTo64Bit(object)
		local object_string = tostring(object)

		local basestation, isdeployable, assignedpilot, isfleetlead = GetComponentData(object, "basestation", "isdeployable", "assignedpilot", "isfleetlead")
		if isfleetlead then
			-- get all fleet unit subordinate data here once instead of doing recursion
			menu.getFleetUnitSubordinates(instance, object64, false)
		end
		-- Determine subordinates that may appear in the menu
		local subordinates = menu.getSubordinates(object, object64, false, entry.classid)
		infoTableData.subordinates[object_string] = subordinates
		-- Find docked ships
		local dockedships = {}
		if Helper.isComponentClass(entry.classid, "container") then
			Helper.ffiVLA(dockedships, "UniverseID", C.GetNumDockedShips, C.GetDockedShips, object64, nil)
		end
		for i = #dockedships, 1, -1 do
			local convertedID = ConvertStringToLuaID(tostring(dockedships[i]))
			local loccommander = GetCommander(convertedID)
			if not loccommander then
				dockedships[i] = { component = convertedID }
			else
				table.remove(dockedships, i)
			end
		end
		infoTableData.dockedships[object_string] = dockedships
		-- Check if object is station, fleet leader or unassigned
		local commander
		if Helper.isComponentClass(entry.classid, "controllable") then
			commander = GetCommander(object)
		end
		if not commander then
			if Helper.isComponentClass(entry.realclassid, "station") then
				table.insert(infoTableData.stations, object)
			elseif Helper.isComponentClass(entry.classid, "buildstorage") then
				if not basestation then
					table.insert(infoTableData.stations, object)
				end
			elseif isdeployable or Helper.isComponentClass(entry.classid, "lockbox") or Helper.isComponentClass(entry.classid, "collectablewares") then
				table.insert(infoTableData.deployables, object)
			elseif #subordinates > 0 then
				table.insert(infoTableData.fleetLeaderShips, object)
			else
				table.insert(infoTableData.unassignedShips, object)
			end
		end

		if Helper.isComponentClass(entry.realclassid, "station") then
			local constructions = {}
			local constructionshipsbymacro = {}
			-- builds in progress
			local n = C.GetNumBuildTasks(object64, 0, true, false)
			local buf = ffi.new("BuildTaskInfo[?]", n)
			n = C.GetBuildTasks(buf, n, object64, 0, true, false)
			for i = 0, n - 1 do
				table.insert(constructions, { id = buf[i].id, buildingcontainer = buf[i].buildingcontainer, component = buf[i].component, macro = ffi.string(buf[i].macro), factionid = ffi.string(buf[i].factionid), buildercomponent = buf[i].buildercomponent, price = buf[i].price, ismissingresources = buf[i].ismissingresources, queueposition = buf[i].queueposition, inprogress = true })
			end
			if #constructions > 0 then
				table.insert(constructions, { empty = true })
			end
			-- other builds
			local n = C.GetNumBuildTasks(object64, 0, false, false)
			local buf = ffi.new("BuildTaskInfo[?]", n)
			n = C.GetBuildTasks(buf, n, object64, 0, false, false)
			for i = 0, n - 1 do
				local component = buf[i].component
				local macro = ffi.string(buf[i].macro)
				if (component == 0) and (macro ~= "") then
					if constructionshipsbymacro[macro] then
						constructions[constructionshipsbymacro[macro]].amount = constructions[constructionshipsbymacro[macro]].amount + 1
						table.insert(constructions[constructionshipsbymacro[macro]].ids, buf[i].id)
					else
						table.insert(constructions, { id = buf[i].id, buildingcontainer = buf[i].buildingcontainer, component = component, macro = macro, factionid = ffi.string(buf[i].factionid), buildercomponent = buf[i].buildercomponent, price = buf[i].price, ismissingresources = buf[i].ismissingresources, queueposition = buf[i].queueposition, inprogress = false, amount = 1, ids = { buf[i].id } })
						constructionshipsbymacro[macro] = #constructions
					end
				else
					table.insert(constructions, { id = buf[i].id, buildingcontainer = buf[i].buildingcontainer, component = component, macro = macro, factionid = ffi.string(buf[i].factionid), buildercomponent = buf[i].buildercomponent, price = buf[i].price, ismissingresources = buf[i].ismissingresources, queueposition = buf[i].queueposition, inprogress = false })
				end
			end
			infoTableData.constructions[object_string] = constructions
		elseif Helper.isComponentClass(entry.classid, "ship") then
			if menu.propertyMode == "inventoryships" then
				local pilot = ConvertIDTo64Bit(assignedpilot)
				if pilot and (pilot ~= playerid) then
					local inventory = GetInventory(pilot)
					if next(inventory) then
						local sortedWares = {}
						for ware, entry in pairs(inventory) do
							local ispersonalupgrade = GetWareData(ware, "ispersonalupgrade")
							if (not ispersonalupgrade) and (not onlineitems[ware]) then
								table.insert(infoTableData.inventoryShips, object)
								break
							end
						end
					end
				end
			end
		end
	end

	local constructionshipsbymacro = {}
	local n = C.GetNumPlayerShipBuildTasks(true, false)
	local buf = ffi.new("BuildTaskInfo[?]", n)
	n = C.GetPlayerShipBuildTasks(buf, n, true, false)
	for i = 0, n - 1 do
		local factionid = ffi.string(buf[i].factionid)
		if factionid == "player" then
			table.insert(infoTableData.constructionShips, { id = buf[i].id, buildingcontainer = buf[i].buildingcontainer, component = buf[i].component, macro = ffi.string(buf[i].macro), factionid = factionid, buildercomponent = buf[i].buildercomponent, price = buf[i].price, ismissingresources = buf[i].ismissingresources, queueposition = buf[i].queueposition, inprogress = true })
		end
	end
	if #infoTableData.constructionShips > 0 then
		table.insert(infoTableData.constructionShips, { empty = true })
	end
	local n = C.GetNumPlayerShipBuildTasks(false, false)
	local buf = ffi.new("BuildTaskInfo[?]", n)
	n = C.GetPlayerShipBuildTasks(buf, n, false, false)
	for i = 0, n - 1 do
		local factionid = ffi.string(buf[i].factionid)
		if factionid == "player" then
			local component = buf[i].component
			local macro = ffi.string(buf[i].macro)
			if (component == 0) and (macro ~= "") then
				if constructionshipsbymacro[macro] then
					infoTableData.constructionShips[constructionshipsbymacro[macro]].amount = infoTableData.constructionShips[constructionshipsbymacro[macro]].amount + 1
					table.insert(infoTableData.constructionShips[constructionshipsbymacro[macro]].ids, buf[i].id)
				else
					table.insert(infoTableData.constructionShips, { id = buf[i].id, buildingcontainer = buf[i].buildingcontainer, component = component, macro = macro, factionid = factionid, buildercomponent = buf[i].buildercomponent, price = buf[i].price, ismissingresources = buf[i].ismissingresources, queueposition = buf[i].queueposition, inprogress = false, amount = 1, ids = { buf[i].id } })
					constructionshipsbymacro[macro] = #infoTableData.constructionShips
				end
			else
				table.insert(infoTableData.constructionShips, { id = buf[i].id, buildingcontainer = buf[i].buildingcontainer, component = component, macro = macro, factionid = factionid, buildercomponent = buf[i].buildercomponent, price = buf[i].price, ismissingresources = buf[i].ismissingresources, queueposition = buf[i].queueposition, inprogress = false })
			end
		end
	end
	-- ===== Ende Daten =====

	-- andere Mods duerfen die Daten filtern (z. B. Custom Tabs: Objekte in eigene Reiter verschieben)
	for _, r in ipairs(uixCall("createPropertyOwned_on_add_other_objects_infoTableData", infoTableData) or {}) do
		if (type(r) == "table") and (type(r.infoTableData) == "table") then
			infoTableData = r.infoTableData
			menu.infoTableData[instance] = infoTableData
		end
	end

	local counts = {
		propertyall = nil,
		stations = #infoTableData.stations,
		fleets = #infoTableData.fleetLeaderShips,
		unassignedships = #infoTableData.unassignedShips,
		deployables = #infoTableData.deployables,
	}
	local numships = 0
	for _, entry in ipairs(playerobjects) do
		if Helper.isComponentClass(entry.classid, "ship") then
			numships = numships + 1
		end
	end
	counts.propertyall = numships + #infoTableData.stations

	state.started = true

	-- ===== aus menu_map.lua: Rahmen und Liste anlegen =====
	local propertyownedborder = frame:addFrameBorder("propertyowned", {
		offsetBottom = Helper.standardContainerOffset,
		active = menu.panelState.leftmenu,
		color = Helper.getFrameBorderColor(menu, menu.panelState.leftmenu, menu.panelPins.leftmenu),
		linewidth = Helper.getFrameBorderLineWidth(menu, menu.panelState.leftmenu),
	})
	Helper.setFrameBorderIcon(menu, propertyownedborder, "left", menu.sideBarWidth / 2)

	local ftable = frame:addTable(5 + maxicons, {
		tabOrder = 1,
		multiSelect = true,
		x = Helper.standardContainerOffset,
		width = frame.properties.width - 2 * Helper.standardContainerOffset,
		backgroundID = "solid",
		backgroundColor = Color["frame_background_semitransparent"],
		backgroundPadding = Helper.standardContainerOffset,
		frameborder = propertyownedborder.id,
	})
	ftable:setDefaultCellProperties("text", { minRowHeight = MAP_ROWHEIGHT, fontsize = MAP_FONTSIZE })
	ftable:setDefaultCellProperties("button", { height = MAP_ROWHEIGHT })
	ftable:setDefaultComplexCellProperties("button", "text", { fontsize = MAP_FONTSIZE })

	--  [+/-] [Object Name][Location] [Sub_1] [Sub_2] [Sub_3] ... [Sub_N] [Shield/Hull Bar]
	ftable:setColWidth(1, Helper.scaleY(MAP_ROWHEIGHT) + Helper.standardContainerOffset, false)
	ftable:setDefaultBackgroundColSpan(2, 4 + maxicons)
	ftable:setColWidthMinPercent(2, 14)
	ftable:setColWidthMinPercent(4, 5)
	for i = 1, maxicons do
		ftable:setColWidth(5 + i - 1, infoTableData.shipIconWidth, false)
	end
	ftable:setColWidth(5 + maxicons, infoTableData.shipIconWidth, false)
	-- ===== Ende Rahmen =====

	-- breitere Spalten fuer Statusmarke (6-8) und Schild/Huelle (9-10); die Spalten 2-4 werden dafuer schmaler
	for col = 6, 8 do
		ftable:setColWidth(col, Helper.scaleX(CHIP_COLWIDTH), false)
	end
	for col = 9, 10 do
		ftable:setColWidth(col, Helper.scaleX(BAR_COLWIDTH), false)
	end

	-- ===== aus menu_map.lua: Abschnitte und Auswahl =====
	local numdisplayed = 0
	local maxvisibleheight = ftable:getFullHeight()
	local ispropertyall = menu.propertyMode == "propertyall"
	if menu.mode ~= "selectCV" then
		if (menu.propertyMode == "stations") or ispropertyall then
			numdisplayed = menu.createPropertySection(instance, "ownedstations", ftable, ispropertyall and ReadText(1001, 8379) or nil, infoTableData.stations, "-- " .. ReadText(1001, 33) .. " --", menu.mode ~= "hire", numdisplayed, nil, menu.propertySorterType)
		end
	end
	if (menu.propertyMode == "fleets") or ispropertyall then
		numdisplayed = menu.createPropertySection(instance, "ownedfleets", ftable, ispropertyall and ReadText(1001, 8326) or nil, infoTableData.fleetLeaderShips, "-- " .. ReadText(1001, 34) .. " --", nil, numdisplayed, nil, menu.propertySorterType)			-- {1001,8326} = Fleets
	end
	if (menu.propertyMode == "unassignedships") or ispropertyall then
		numdisplayed = menu.createPropertySection(instance, "ownedships", ftable, ispropertyall and ReadText(1001, 8327) or nil, infoTableData.unassignedShips, "-- " .. ReadText(1001, 34) .. " --", nil, numdisplayed, nil, menu.propertySorterType)	-- {1001,8327} = Unassigned Ships
	end
	if menu.propertyMode == "inventoryships" then
		numdisplayed = menu.createPropertySection(instance, "inventoryships", ftable, nil, infoTableData.inventoryShips, "-- " .. ReadText(1001, 34) .. " --", nil, numdisplayed, true, menu.propertySorterType)	-- {1001,8327} = Ships with Inventory
	end
	if (menu.propertyMode == "unassignedships") or ispropertyall then
		-- construction rows do not use the shield/hull bar widget
		menu.createConstructionSection(instance, "constructionships", ftable, ispropertyall and ReadText(1001, 8328) or nil, infoTableData.constructionShips)
	end
	if menu.mode ~= "selectCV" then
		if menu.propertyMode == "deployables" then
			numdisplayed = menu.createPropertySection(instance, "owneddeployables", ftable, nil, infoTableData.deployables, "-- " .. ReadText(1001, 34) .. " --", nil, numdisplayed, nil, menu.propertySorterType)
		end
	end

	for _, cbname in ipairs({ "createPropertyOwned_on_createPropertySection_unassignedships", "createPropertyOwned_on_createPropertySection" }) do
		for _, r in ipairs(uixCall(cbname, numdisplayed, instance, ftable, infoTableData) or {}) do
			if (type(r) == "table") and (type(r.numdisplayed) == "number") and (r.numdisplayed > numdisplayed) then
				numdisplayed = r.numdisplayed
			end
		end
	end

	if numdisplayed > 50 then
		ftable.properties.maxVisibleHeight = maxvisibleheight + 50 * (Helper.scaleY(MAP_ROWHEIGHT) + Helper.borderSize)
	end

	menu.numFixedRows = ftable.numfixedrows

	if menu.selectedRows["propertyowned"] then
		ftable:setSelectedRow(menu.selectedRows["propertyowned"])
		menu.selectedRows["propertyowned"] = nil
		if menu.topRows["propertyowned"] then
			ftable:setTopRow(menu.topRows["propertyowned"])
			menu.topRows["propertyowned"] = nil
		end
		if menu.selectedCols["propertyowned"] then
			ftable:setSelectedCol(menu.selectedCols["propertyowned"])
			menu.selectedCols["propertyowned"] = nil
		end
	else
		menu.settoprow = ((not menu.settoprow) or (menu.settoprow == 0)) and ((menu.setrow and menu.setrow > 21) and (menu.setrow - 17) or 1) or menu.settoprow
		ftable:setTopRow(menu.settoprow)
		local highlightborderrow = menu.sethighlightborderrow or menu.setrow
		if menu.infoTable then
			local result = GetShiftStartEndRow(menu.infoTable)
			if result then
				if highlightborderrow then
					local shiftstart, shiftend = table.unpack(result)
					local ismultiselected = ftable.rows[highlightborderrow] and ftable.rows[highlightborderrow].properties.multiSelected
					if (not ismultiselected) or (((not shiftstart) or (shiftstart <= highlightborderrow)) and ((not shiftend) or (shiftend >= highlightborderrow))) then
						ftable:setShiftStartEnd(shiftstart, shiftend)
					end
				end
			end
		end
		ftable:setSelectedRow(highlightborderrow)
	end
	menu.setrow = nil
	menu.settoprow = nil
	menu.setcol = nil
	menu.sethighlightborderrow = nil
	-- ===== Ende Abschnitte =====

	-- feine Trennlinien (Einstellung "trennlinien")
	if (type(X4UI) == "table") and (type(X4UI.applyLines) == "function") then
		pcall(X4UI.applyLines, ftable)
	end

	local tabtable = createHeader(frame, propertyownedborder, counts, numships, entries)

	-- ===== aus menu_map.lua: Verbindungen =====
	ftable.properties.y = tabtable.properties.y + tabtable:getFullHeight() + Helper.standardContainerOffset

	menu.playerinfotable:addConnection(1, 2, true)
	tabtable:addConnection(2, 2)
	ftable:addConnection(3, 2)
end

menu.createPropertyOwned = function (frame, instance)
	if off() or (not ffiOk) then
		return originalCreatePropertyOwned(frame, instance)
	end
	local state = { started = false }
	local ok, err = pcall(newCreatePropertyOwned, state, frame, instance)
	if not ok then
		fail("Kopf", err)
		if not state.started then
			return originalCreatePropertyOwned(frame, instance)
		end
	end
end

local function isPropertyOwnedList(instance)
	if instance == "left" then
		return menu.infoTableMode == "propertyowned"
	elseif instance == "right" then
		return menu.searchTableMode == "propertyowned"
	end
	return (menu.infoTableMode == "propertyowned") or (menu.searchTableMode == "propertyowned")
end

-- Objektliste (Stufe 10a): Schiffszeilen wie in "Mein Besitz". Die Spalten der Objektliste sind beim ersten
-- Abschnitt schon festgelegt (das Spiel hat die Tabellenhoehe abgefragt); daher Pixelbreiten umverteilen:
-- Statusmarke und Schild/Huelle bekommen ihre Breite, die Namensspalte gibt sie ab (Summe bleibt gleich).
local function isObjectList(instance)
	if instance == "left" then
		return menu.infoTableMode == "objectlist"
	elseif instance == "right" then
		return menu.searchTableMode == "objectlist"
	end
	return false
end

local function prepareObjectListColumns(instance, ftable)
	if ftable.x4uiCols ~= nil then
		return ftable.x4uiCols
	end
	ftable.x4uiCols = false
	local maxicons = menu.infoTableData[instance].maxIcons
	local numcols = 5 + maxicons
	if numcols ~= ftable.numcolumns then
		return false
	end
	local barcol = numcols - BAR_COLS + 1
	local chipcol = barcol - CHIP_COLS
	if chipcol < 4 then
		return false
	end
	local want = {}
	for c = chipcol, chipcol + CHIP_COLS - 1 do
		want[c] = Helper.scaleX(CHIP_COLWIDTH)
	end
	for c = barcol, numcols do
		want[c] = Helper.scaleX(BAR_COLWIDTH)
	end
	local cd = ftable.columndata
	if (type(cd) == "table") and cd.final then
		local old, new = 0, 0
		for c, w in pairs(want) do
			old = old + cd[c].width
			new = new + w
		end
		-- Mehrbedarf von den Spalten 2-4 (Name, Ort, Zusatz) abziehen, anteilig nach ihrer Breite
		local need = new - old
		local avail = cd[2].width + cd[3].width + cd[4].width
		if avail - need < Helper.scaleX(150) then
			return false
		end
		for c, w in pairs(want) do
			cd[c].width = w
		end
		local rest = need
		for _, c in ipairs({ 3, 4 }) do
			local take = math.min(rest, math.max(0, math.floor(need * cd[c].width / avail)))
			take = math.min(take, math.max(0, cd[c].width - Helper.scaleX(12)))
			cd[c].width = cd[c].width - take
			rest = rest - take
		end
		cd[2].width = cd[2].width - rest
	else
		for c, w in pairs(want) do
			ftable:setColWidth(c, w, false)
		end
	end
	ftable.x4uiCols = true
	return true
end

-- ------------------------------------------------------------------------------------------------------------
-- Abschnittskoepfe
-- ------------------------------------------------------------------------------------------------------------
menu.createPropertySection = function (instance, id, ftable, name, array, nonetext, showmodules, numdisplayed, hidesubordinates, sorter)
	-- Objektliste: Spalten fuer die neuen Schiffszeilen vorbereiten, Abschnitte wie im Spiel
	if (not off()) and isObjectList(instance) and (menu.mode == nil) and (setting("objektliste") ~= "aus") then
		pcall(prepareObjectListColumns, instance, ftable)
	end
	-- nur in "Mein Besitz" umbauen; die Objektliste nutzt dieselbe Funktion mit anderen Abschnitten
	if off() or (not isPropertyOwnedList(instance)) then
		return originalCreatePropertySection(instance, id, ftable, name, array, nonetext, showmodules, numdisplayed, hidesubordinates, sorter)
	end
	local maxicons = menu.infoTableData[instance].maxIcons
	local row
	if name then
		row = ftable:addRow(false, { bgColor = Color["x4ui_abschnitt_bg"] })
		row[1]:setColSpan(3 + maxicons):createText(SECTION_LABELS[id] or name, { font = Helper.standardFontBold, fontsize = 8, color = Color["x4ui_abschnitt_fg"], x = Helper.standardTextOffsetx + 6, y = 2, minRowHeight = 22 })
		row[4 + maxicons]:setColSpan(2):createText(tostring(#array), { halign = "right", fontsize = 8, color = Color["x4ui_abschnitt_fg"], x = Helper.standardTextOffsetx + 6, y = 2, minRowHeight = 22 })
	end
	if id == menu.highlightedbordersection then
		menu.sethighlightborderrow = (row and row.index or 0) + 1
	end

	local propertysectionrowgroup = ftable:addRowGroup({})
	local prevnumdisplayed = numdisplayed
	if #array > 0 then
		for _, component in ipairs(array) do
			numdisplayed = menu.createPropertyRow(instance, ftable, propertysectionrowgroup, component, 0, nil, showmodules, hidesubordinates, numdisplayed, sorter)
		end
	end
	if numdisplayed == prevnumdisplayed then
		local nrow = propertysectionrowgroup:addRow(id, { interactive = false })
		nrow[2]:setColSpan(4 + maxicons):createText(TX(1120), { color = Color["x4ui_leise"] })
	end
	return numdisplayed
end

-- ------------------------------------------------------------------------------------------------------------
-- Schiffszeilen
-- ------------------------------------------------------------------------------------------------------------

local function useNewRow(instance, component, ftable)
	if off() or (menu.mode ~= nil) or (#menu.searchtext > 0) then
		return false
	end
	local objectlist = false
	if not isPropertyOwnedList(instance) then
		-- Objektliste: nur wenn die Spalten vorbereitet werden konnten
		if (not isObjectList(instance)) or (setting("objektliste") == "aus") or (not ftable) or (ftable.x4uiCols ~= true) then
			return false
		end
		objectlist = true
	end
	local classid, realclassid, isplayerowned = GetComponentData(component, "classid", "realclassid", "isplayerowned")
	if (not classid) or ((not isplayerowned) and (not objectlist)) then
		return false
	end
	return Helper.isComponentClass(classid, "ship") and (not Helper.isComponentClass(realclassid, "station"))
end

local function newPropertyRow(state, instance, ftable, rowgroup, component, iteration, commanderlocation, showmodules, hidesubordinates, numdisplayed, sorter)
	local data = menu.infoTableData[instance]
	local maxicons = data.maxIcons
	local subordinates = data.subordinates[tostring(component)] or {}
	local dockedships = data.dockedships[tostring(component)] or {}
	local convertedComponent = ConvertStringTo64Bit(tostring(component))

	numdisplayed = numdisplayed + 1

	if (not menu.isPropertyExtended(tostring(component))) and menu.isCommander(convertedComponent, 0) then
		menu.extendedproperty[tostring(component)] = true
	end

	local subordinatefound = false
	for _, subordinate in ipairs(subordinates) do
		if (subordinate.component and (data.fleetUnitSubordinates[tostring(subordinate.component)] ~= true)) or subordinate.fleetunit then
			subordinatefound = true
			break
		end
	end

	local location, locationtext, isdocked, isplayerowned, macro, isally, classid, shiptypename, fleetname = GetComponentData(component, "sectorid", "sector", "isdocked", "isplayerowned", "macro", "isally", "classid", "shiptypename", "fleetname")
	local isfleet = (iteration == 0) and (#subordinates > 0)
	local name, color, bgcolor, font, mouseover = menu.getContainerNameAndColors(component, iteration, isfleet, false, true)
	local _, actualname = string.match(name, "^([ ]*)(.*)$")
	actualname = actualname or name
	if (setting("namenfarbe") == "weiss") and menu.holomapcolor and sameColor(color, menu.holomapcolor.playercolor) then
		color = Color["x4ui_row_name"]
	end

	-- W3: eigenes Schiff ohne Kapitaen (Einstellung "ohnekapitaen"): rotes Warnsymbol vor dem Namen
	local nocaptain = false
	if isplayerowned and (setting("ohnekapitaen") ~= "aus") and C.IsComponentClass(convertedComponent, "ship") and (not C.IsComponentClass(convertedComponent, "spacesuit")) then
		local assignedpilot, isdeployable = GetComponentData(component, "assignedpilot", "isdeployable")
		nocaptain = (not isdeployable) and ((assignedpilot == nil) or (assignedpilot == 0) or (assignedpilot == ""))
	end
	local displaylocation = location and not (commanderlocation and IsSameComponent(location, commanderlocation))
	local _, rawicon, _, ordername, orderdescription, _, ordermouseover, _, _, behaviourrawicon, behaviourname = menu.getOrderInfo(convertedComponent)
	local status = statusFor(rawicon, ordername, orderdescription, behaviourrawicon, behaviourname)

	-- Stufe 19a: feine Linie zwischen zwei Objektzeilen (Einstellung "besitzlinien"). Die Linie wird beim Aufbau
	-- eingefuegt, damit alle Zeilennummern (Auswahl, Rahmen, oberste Zeile) von Anfang an zur Tabelle passen.
	if setting("besitzlinien") ~= "aus" then
		local prev = ftable.rows[#ftable.rows]
		local n = ftable.numcolumns or 0
		if prev and (type(prev.rowdata) == "table") and (n > 0) then
			local lineColor = Color["x4ui_trennlinie"]
			rawset(prev.properties, "borderBelow", false)
			local sep = rowgroup:addRow(false, { bgColor = lineColor, borderBelow = false, interactive = false })
			sep[1]:setColSpan(n):createText(" ", { fontsize = 1, minRowHeight = 1, scaling = false, cellBGColor = lineColor })
		end
	end
	local row = rowgroup:addRow({ "property", component, nil, iteration }, { bgColor = bgcolor, multiSelected = menu.isSelectedComponent(component) })
	state.rowAdded = true
	if (menu.getNumSelectedComponents() == 1) and menu.isSelectedComponent(component) then
		menu.setrow = row.index
	end
	if IsSameComponent(component, menu.highlightedbordercomponent) then
		menu.sethighlightborderrow = row.index
	end

	local expandable = (subordinates.hasRendered and (not hidesubordinates) and subordinatefound) or (#dockedships > 0)
	if expandable then
		row[1]:createButton({ scaling = false, bgColor = Color["x4ui_transparent"], borderColor = Color["x4ui_transparent"], highlightColor = Color["x4ui_hover"] }):setText(menu.isPropertyExtended(tostring(component)) and "-" or "+", { scaling = true, halign = "center", color = Color["x4ui_leise"] })
		row[1].handlers.onClick = function () return menu.buttonExtendProperty(tostring(component)) end
	end

	local numcols = 5 + maxicons
	local barcol = numcols - BAR_COLS + 1
	local chipcol = barcol - CHIP_COLS
	local namecols = chipcol - 2

	local line1
	local leaderline         -- Flotte: Name des Fuehrungsschiffs als eigene zweite Zeile
	local sub = {}
	if isfleet then
		line1 = (fleetname and fleetname ~= "") and fleetname or actualname
		if line1 ~= actualname then
			leaderline = actualname
		end
		local counts = {}
		for _, entry in ipairs(menu.getPropertyOwnedFleetData(instance, component, macro, maxicons) or {}) do
			if entry.icon and entry.count then
				counts[#counts + 1] = string.format("\027[%s]%d", entry.icon, entry.count)
			end
		end
		if #counts > 0 then
			sub[#sub + 1] = table.concat(counts, " ")
		end
	else
		line1 = actualname
		sub[#sub + 1] = shiptypename
		sub[#sub + 1] = sizeText(classid)
		-- Put the current command directly in the row so fleet orders can be scanned
		-- from Property Owned without opening each ship's information panel.
		if isplayerowned and ordername and (ordername ~= "") then
			sub[#sub + 1] = ordername
		end
	end
	if displaylocation then
		sub[#sub + 1] = locationtext
	end
	if isdocked then
		sub[#sub + 1] = "\027[order_dockat]"
	end
	local line2 = joinParts(sub)

	local namecell = row[2]:setColSpan(namecols)
	local textx = Helper.standardTextOffsetx + iteration * INDENT
	local available = namecell:getWidth() - Helper.scaleX(textx) - Helper.scaleX(6)
	local line1t = truncate(line1, font, available - (nocaptain and Helper.scaleX(MAP_FONTSIZE + 8) or 0))
	local line2t = truncate(line2, font, available)
	local leadert = leaderline and truncate(leaderline, font, available)

	local tip = {}
	if (line1t ~= line1) or (line2t ~= line2) or (leadert ~= leaderline) then
		tip[#tip + 1] = line1
		if leaderline then
			tip[#tip + 1] = leaderline
		end
		tip[#tip + 1] = line2
	end
	if ordername and (ordername ~= "") then
		tip[#tip + 1] = ordername .. (ordermouseover and ("\n" .. ColorText["text_error"] .. ordermouseover .. "\027X") or "")
		if orderdescription and (orderdescription ~= "") then
			tip[#tip + 1] = Helper.indentText(orderdescription, "  ", GetCurrentMouseOverWidth(), GetCurrentMouseOverFont())
		end
	end
	if behaviourrawicon and (behaviourrawicon ~= "") and behaviourname and (behaviourname ~= "") then
		tip[#tip + 1] = behaviourname
	end
	if mouseover and (mouseover ~= "") then
		tip[#tip + 1] = mouseover
	end
	if nocaptain then
		tip[#tip + 1] = ColorText["text_error"] .. TX(1130) .. "\027X"
	end

	local nametext = (nocaptain and (Helper.convertColorToText(Color["x4ui_balken_gefahr"]) .. "\027[warning]\027X ") or "") .. Helper.convertColorToText(color) .. line1t .. "\027X\n"
	if leadert then
		nametext = nametext .. Helper.convertColorToText(color) .. leadert .. "\027X\n"
	end
	if line2t ~= "" then
		nametext = nametext .. ColorText["x4ui_row_sub"] .. line2t .. "\027X"
	else
		nametext = string.gsub(nametext, "\n$", "")
	end
	namecell:createText(nametext, {
		font = (isfleet and Helper.standardFontBold) or font,
		x = textx,
		y = TEXT_Y,
		minRowHeight = (leadert and 3 or 2) * MAP_ROWHEIGHT + 10,
		mouseOverText = table.concat(tip, "\n"),
	})
	-- Zeilenhoehe wie das Spiel sie berechnet: Textblock plus Abstand oben
	local rowheight = row[2]:getMinTextHeight(true) + Helper.scaleY(TEXT_Y)

	-- Statusmarke: Bild mit eingebackener Beschriftung. Icons werden um die Zeilenmitte gesetzt
	-- (widget_fullscreen.lua: cellposy = Mitte der Zeile, y verschiebt nach unten), daher y = 0.
	local chipcell = row[chipcol]:setColSpan(CHIP_COLS)
	local cellwidth = chipcell:getWidth()
	local chipheight = math.floor(math.min(rowheight * 0.52, (cellwidth - Helper.scaleX(8)) / CHIP_ASPECT))
	local chipwidth = chipheight * CHIP_ASPECT
	-- fremde Schiffe (Objektliste): keine Statusmarke, ihre Befehle sind nicht bekannt
	if isplayerowned then chipcell:createIcon(MARKE(status), {
		scaling = false,
		width = chipwidth,
		height = chipheight,
		x = math.floor((cellwidth - chipwidth) / 2),
		y = 0,
		color = Color["x4ui_weiss"],
		mouseOverText = (ordername and ordername ~= "") and ordername or "",
	}) end

	-- Schild und Huelle als zwei Statusbalken nebeneinander (der Kombi-Balken des Spiels hat eine feste,
	-- sehr kleine Hoehe). Statusbalken werden von der Oberkante der Zeile aus gesetzt.
	local object64 = convertedComponent
	local function shieldvalue()
		return IsComponentOperational(object64) and (GetComponentData(object64, "shieldpercent") or 0) or 0
	end
	local function hullvalue()
		return IsComponentOperational(object64) and (GetComponentData(object64, "hullpercent") or 0) or 0
	end
	local shield = shieldvalue()
	local hull = hullvalue()
	local shieldcolor = (shield < 25) and Color["x4ui_balken_gefahr"] or ((shield < 60) and Color["x4ui_balken_achtung"] or Color["x4ui_balken_schild"])
	local hullcolor = (hull < 35) and Color["x4ui_balken_gefahr"] or ((hull < 70) and Color["x4ui_balken_achtung"] or Color["x4ui_balken_huelle"])
	local barheight = math.max(Helper.scaleY(6), math.floor(rowheight * 0.18))
	local bary = math.floor((rowheight - barheight) / 2)
	local function tooltip()
		local sh = shieldvalue()
		return ((sh > 0) and (ReadText(1001, 2) .. ReadText(1001, 120) .. " " .. sh .. "%\n") or "") .. ReadText(1001, 1) .. ReadText(1001, 120) .. " " .. hullvalue() .. "%"
	end
	for i, entry in ipairs({ { value = shieldvalue, color = shieldcolor }, { value = hullvalue, color = hullcolor } }) do
		local cell = row[barcol + i - 1]
		local width = math.floor(cell:getWidth() - Helper.scaleX(8))
		cell:createStatusBar({
			scaling = false,
			current = entry.value,
			start = entry.value,
			max = 100,
			width = width,
			height = barheight,
			x = Helper.scaleX(2),
			y = bary,
			valueColor = entry.color,
			posChangeColor = Color["x4ui_transparent"],
			negChangeColor = Color["x4ui_transparent"],
			markerColor = Color["x4ui_transparent"],
			cellBGColor = Color["x4ui_transparent"],
			mouseOverText = tooltip,
		})
	end

	if row[1].type == "button" then
		row[1].properties.height = rowheight
	end

	if Helper.isComponentClass(classid, "ship_xl") then
		AddKnownItem("shiptypes_xl", macro)
	elseif Helper.isComponentClass(classid, "ship_l") then
		AddKnownItem("shiptypes_l", macro)
	elseif Helper.isComponentClass(classid, "ship_m") then
		AddKnownItem("shiptypes_m", macro)
	elseif GetMacroData(macro, "islasertower") then
		AddKnownItem("lasertowers", macro)
	elseif Helper.isComponentClass(classid, "ship_s") then
		AddKnownItem("shiptypes_s", macro)
	elseif Helper.isComponentClass(classid, "ship_xs") then
		AddKnownItem("shiptypes_xs", macro)
	end

	if menu.isPropertyExtended(tostring(component)) then
		if subordinates.hasRendered and (not hidesubordinates) and subordinatefound then
			numdisplayed = menu.createSubordinateSection(instance, ftable, rowgroup, component, false, false, iteration, location or commanderlocation, numdisplayed, sorter, isplayerowned, isally)
		end
		if #dockedships > 0 then
			local isdockedshipsextended = menu.isDockedShipsExtended(tostring(component), false)
			local drow = rowgroup:addRow({ "dockedships", component }, {})
			drow[1]:createButton():setText(isdockedshipsextended and "-" or "+", { halign = "center" })
			drow[1].handlers.onClick = function () return menu.buttonExtendDockedShips(tostring(component), false) end
			local text = ReadText(1001, 3265)
			for i = 1, iteration + 1 do
				text = "    " .. text
			end
			drow[2]:setColSpan(3):createText(text)
			local numdockedplayerships = 0
			for _, dockedship in ipairs(dockedships) do
				if GetComponentData(dockedship.component, "isplayerowned") then
					numdockedplayerships = numdockedplayerships + 1
				end
			end
			if numdockedplayerships > 0 then
				drow[5]:setColSpan(1 + maxicons):createText("\027[order_dockat] " .. numdockedplayerships, { halign = "right", color = menu.holomapcolor.playercolor })
			end
			if IsSameComponent(component, menu.highlightedbordercomponent) and (menu.highlightedborderstationcategory == "dockedships") then
				menu.sethighlightborderrow = drow.index
			end
			if isdockedshipsextended then
				for _, dockedship in ipairs(menu.sortComponentListHelper(dockedships, sorter)) do
					numdisplayed = menu.createPropertyRow(instance, ftable, rowgroup, dockedship.component, iteration + 2, location or commanderlocation, nil, true, numdisplayed, sorter)
				end
			end
		end
	end

	return numdisplayed
end

menu.createPropertyRow = function (instance, ftable, rowgroup, component, iteration, commanderlocation, showmodules, hidesubordinates, numdisplayed, sorter)
	local okcheck, usenew = pcall(useNewRow, instance, component, ftable)
	if not (okcheck and usenew) then
		return originalCreatePropertyRow(instance, ftable, rowgroup, component, iteration, commanderlocation, showmodules, hidesubordinates, numdisplayed, sorter)
	end
	local state = { rowAdded = false }
	local ok, result = pcall(newPropertyRow, state, instance, ftable, rowgroup, component, iteration, commanderlocation, showmodules, hidesubordinates, numdisplayed, sorter)
	if ok then
		return result
	end
	fail("Zeile", result)
	if state.rowAdded then
		return numdisplayed + 1
	end
	return originalCreatePropertyRow(instance, ftable, rowgroup, component, iteration, commanderlocation, showmodules, hidesubordinates, numdisplayed, sorter)
end

-- Rueckmeldung ans Logbuch, wenn die Karte geoeffnet wird
local originalOnShowMenu = menu.onShowMenu
if type(originalOnShowMenu) == "function" then
	menu.onShowMenu = function (...)
		pcall(function ()
			for _, control in ipairs(pendingReports) do
				report(control)
			end
			pendingReports = {}
		end)
		return originalOnShowMenu(...)      -- Endaufruf: kein Mod-Code in der Aufrufkette (gesperrte Funktionen)
	end
end
