-- TheBest v016 diagnostics starts before the main source is compiled.
local diagnostics = (function()
	local old = _G.TheBestDiagnostics
	if type(old) == "table" and type(old.Close) == "function" then pcall(old.Close) end
	local state = { Version = "v016", Status = "starting", Events = {}, Connections = {}, Closed = false, Signatures = {}, SignatureOrder = {}, DuplicateCount = 0 }
	local busy, scheduled = false, false
	local filename = "TheBest_v016_error-report.txt"
	local absolute = "D:/MyProfile10/Desktop/Игры/Roblox/TheBest Versions/" .. filename
	local function timestamp()
		local ok, value = pcall(os.date, "!%Y-%m-%d %H:%M:%S UTC")
		return ok and value or tostring(os.clock())
	end
	local function folderExists(path)
		if type(isfolder) ~= "function" then return false end
		local ok, exists = pcall(isfolder, path)
		return ok and exists == true
	end
	local function render()
		local rows = {
			"TheBest v016 error report", "Updated: " .. timestamp(),
			"Status: " .. tostring(state.Status), "Report: " .. tostring(state.Path or absolute),
			"Main source: @TheBest_v016", "Console entries can also originate from the game.",
			"Repeated entries suppressed: " .. tostring(state.DuplicateCount), "",
		}
		for _, event in ipairs(state.Events) do rows[#rows + 1] = event end
		return table.concat(rows, "\n") .. "\n"
	end
	function state.Flush()
		if busy or state.Closed or type(writefile) ~= "function" then return false end
		busy = true
		local paths = {}
		if state.Path then paths[#paths + 1] = state.Path end
		if folderExists("TheBest_Reports") then paths[#paths + 1] = "TheBest_Reports/" .. filename end
		paths[#paths + 1] = absolute
		if type(makefolder) == "function" then
			if not folderExists("thebest") then pcall(makefolder, "thebest") end
			if not folderExists("thebest/error-reports") then pcall(makefolder, "thebest/error-reports") end
		end
		paths[#paths + 1] = "thebest/error-reports/" .. filename
		for _, path in ipairs(paths) do
			state.Path = path
			local contents = render()
			local ok = pcall(writefile, path, contents)
			if ok and type(readfile) == "function" then
				local readOk, saved = pcall(readfile, path)
				ok = readOk and saved == contents
			end
			if ok then busy = false; return true end
		end
		state.Path = nil
		busy = false
		return false
	end
	function state.Record(kind, message, trace)
		if state.Closed or busy then return end
		local details = tostring(message or "")
		if trace and trace ~= "" then details = details .. "\n" .. tostring(trace) end
		details = details:sub(1, 16000)
		local signature = tostring(kind) .. details
		if state.Signatures[signature] then
			state.DuplicateCount += 1
			return
		end
		state.Signatures[signature] = true
		state.SignatureOrder[#state.SignatureOrder + 1] = signature
		state.Events[#state.Events + 1] = "[" .. timestamp() .. "] " .. tostring(kind) .. "\n" .. details .. "\n"
		if #state.Events > 120 then
			table.remove(state.Events, 1)
			local oldest = table.remove(state.SignatureOrder, 1)
			state.Signatures[oldest] = nil
		end
		if not scheduled then
			scheduled = true
			task.delay(0.25, function() scheduled = false; state.Flush() end)
		end
	end
	function state.Close()
		if state.Closed then return end
		state.Flush()
		state.Closed = true
		for _, connection in ipairs(state.Connections) do pcall(function() connection:Disconnect() end) end
		table.clear(state.Connections)
	end
	_G.TheBestDiagnostics = state
	pcall(function()
		local signal = game:GetService("LogService").MessageOut
		table.insert(state.Connections, signal:Connect(function(message, kind)
			if kind == Enum.MessageType.MessageError then state.Record("CONSOLE ERROR", message)
			elseif kind == Enum.MessageType.MessageWarning and tostring(message):find("THEBEST", 1, true) then
				state.Record("THEBEST WARNING", message)
			end
		end))
	end)
	pcall(function()
		table.insert(state.Connections, game:GetService("ScriptContext").Error:Connect(function(message, trace)
			state.Record("SCRIPT ERROR", message, trace)
		end))
	end)
	state.Record("START", "Compiling main source.")
	state.Flush()
	return state
end)()

local function startTheBest(source)
	if type(loadstring) ~= "function" then
		diagnostics.Status = "failed: loadstring unavailable"
		diagnostics.Record("BOOT ERROR", diagnostics.Status)
		diagnostics.Flush()
		warn("[THEBEST] loadstring is unavailable; report: " .. tostring(diagnostics.Path))
		return
	end
	local ok, chunk, compileError = pcall(loadstring, source, "@TheBest_v016")
	if not ok or type(chunk) ~= "function" then
		diagnostics.Status = "compile failed"
		diagnostics.Record("COMPILE ERROR", ok and compileError or chunk)
		diagnostics.Flush()
		warn("[THEBEST] Compile failed; report: " .. tostring(diagnostics.Path))
		return
	end
	if type(setfenv) == "function" and type(getfenv) == "function" then pcall(setfenv, chunk, getfenv()) end
	diagnostics.Status = "running"
	diagnostics.Flush()
	local ran, failure = xpcall(chunk, function(problem)
		local trace = tostring(problem)
		if debug and type(debug.traceback) == "function" then trace = debug.traceback(trace, 2) end
		diagnostics.Status = "startup failed"
		diagnostics.Record("UNHANDLED ERROR", trace)
		diagnostics.Flush()
		return trace
	end)
	if ran then
		diagnostics.Status = "startup finished"
		diagnostics.Record("READY", "Main startup returned. Runtime error listeners remain active.")
	else
 pcall(function()
  local roots={game:GetService("CoreGui")}
  local player=game:GetService("Players").LocalPlayer
  local gui=player and player:FindFirstChildOfClass("PlayerGui")
  if gui then roots[#roots+1]=gui end
  for _,root in ipairs(roots) do
   local menu=root:FindFirstChild("MainFrameGUI")
   local status=menu and menu:FindFirstChild("BuildStatus",true)
   if status and status:IsA("TextLabel") then
    status.Text="Startup failed\nSee v016 error report"
    status.TextWrapped=true
   end
  end
 end)
 warn("[THEBEST] " .. tostring(failure))
end
	diagnostics.Flush()
	print("[THEBEST] Error report: " .. tostring(diagnostics.Path or "file writing unavailable"))
end

local main=readfile("thebest/runtime-v016/main.lua")
local function applyStandReportPatch(source)
 if #source==3004497 and source:find("local rollReporter=(",1,true) and source:find("local buildEquipmentList=(",1,true) then return source end
 assert(#source==3000017,"TheBest source patch: unexpected base size")
 local edits={{At=466681,Old=[===[					return "None"
]===],New=[===[					return "None",false
]===]},
{At=466832,Old=[===[				return succeeded and tostring(result or "None") or "None"
]===],New=[===[				return succeeded and tostring(result or "None") or "None", succeeded and result~=nil
]===]},
{At=470643,Old=[===[]===],New=[===[ local rollReporter=(function(deps)
 local stopped,inFlight,sequence=false,false,0
 local function standName()
  local value=deps.Stand()
  return type(value)=="string" and value~="" and value~="None" and value or nil
 end
 return {Report=function(mode,active)
  if stopped or not active() then return end
  local deadline=deps.Clock()+4
  local stand=standName()
  while not stand and not stopped and active() and deps.Clock()<deadline do
   deps.Wait(.05);stand=standName()
  end
  if not stand or stopped or not active() then return end
  sequence+=1
  local number,character=sequence,deps.Character()
  local complete,skin=false,nil
  if not inFlight then
   inFlight=true
   deps.Spawn(function()
    local ok,name,confirmed=pcall(deps.Shiny)
    inFlight=false
    if not stopped and sequence==number and deps.Character()==character and standName()==stand then
     if ok and confirmed~=false and type(name)=="string" and name~="" and name~="nil" then skin=name end
     complete=true
    end
   end)
   local untilTime=deps.Clock()+1.5
   while not complete and not stopped and active() and deps.Character()==character and deps.Clock()<untilTime do deps.Wait(.05) end
  end
  if stopped or not active() or deps.Character()~=character or standName()~=stand then return end
  local title=(mode=="RibFarm" or mode=="RibShinyFarm") and "Rib Farm" or "Stand Farm"
  deps.Notify(title.." #"..tostring(number),stand.."\nSkin: "..(skin or "unavailable"),5)
 end,Cleanup=function()stopped=true end}
end)({Stand=deps.Stand,Shiny=deps.Shiny,
  Character=function()return deps.Player.Character end,Clock=deps.Clock,Wait=deps.Wait,Spawn=deps.Spawn,Notify=deps.Notify})
]===]},
{At=481527,Old=[===[]===],New=[===[   local hadStand=deps.Stand()~="None"
]===]},
{At=481933,Old=[===[]===],New=[===[   if ok and not hadStand and state.Mode and (name=="Arrow" or name=="Rib") then
    local consumed=deps.CountItem(name=="Arrow" and arrowName or "Rib Cage of The Saint's Corpse")<before
    if consumed or deps.Stand()~="None" then rollReporter.Report(state.Mode,function()return current(state)end) end
   end
]===]},
{At=498264,Old=[===[]===],New=[===[  rollReporter.Cleanup()
]===]},
{At=1011522,Old=[===[			local optimizer=_G.TheBestOptimization
			if optimizer and not optimizer.Take("Visuals",deltaTime) then return end
			if Lighting.ClockTime~=_G.Config.clocktime then Lighting.ClockTime = _G.Config.clocktime end
]===],New=[===[			local clock=tonumber(_G.Config.clocktime) or 12
			if clock~=clock or math.abs(clock)==math.huge then clock=12 end
			clock=_G.Config.xenonAlwaysNight and 0 or (_G.Config.xenonAlwaysDay and 12 or clock%24)
			if Lighting.ClockTime~=clock then Lighting.ClockTime=clock end
]===]},
{At=1012025,Old=[===[]===],New=[===[			local optimizer=_G.TheBestOptimization
			if optimizer and not optimizer.Take("Visuals",deltaTime) then return end
]===]},
{At=1022227,Old=[===[			local function buildEquipmentList(playerStats, equippedStatName, styleSlots)
				local equippedValue = getPlayerStatText(playerStats, equippedStatName)
				local equippedLabel = equippedValue .. " (equipped)"
				local list = { equippedLabel }
				local seen = { [string.lower(equippedValue)] = true }
				local slots = {}
				for _, item in ipairs(playerStats:GetChildren()) do
					local isStyleSlot = item.Name:match("StyleSlot") ~= nil
					if item.Name:match("Slot") and isStyleSlot == styleSlots then
						local succeeded, rawValue = pcall(function()
							return item.Value
						end)
						local value = succeeded and tostring(rawValue or "") or ""
						local normalized = string.lower(value)
						if value ~= "" and normalized ~= "none" and not seen[normalized] then
							seen[normalized] = true
							table.insert(slots, { Name = item.Name, Value = value })
						end
					end
				end
				table.sort(slots, function(left, right)
					return left.Name < right.Name
				end)
				for _, slot in ipairs(slots) do
					table.insert(list, slot.Value)
				end
				return list, equippedLabel
			end
]===],New=[===[			local buildEquipmentList=(function(deps)
 local function text(value)
  return type(value)=="string" and value:match("^%s*(.-)%s*$") or nil
 end
 local function key(value)
  return string.lower(text(value) or "")
 end
 local function stringChild(object,name)
  local child=object and object:FindFirstChild(name)
  return child and child:IsA("StringValue") and text(child.Value) or nil
 end
 local function skinMetadata(object)
  if not object then return nil,false end
  local skin,identity
  local conflict=false
  local function accept(value)
   value=text(value)
   if not value or value=="" then return end
   local normalized=key(value)
   if identity and identity~=normalized then conflict=true end
   skin,identity=value,normalized
  end
  -- Only explicit metadata on this exact slot/model identifies its skin.
  for _,name in ipairs({"StandSkin","Skin"}) do
   accept(stringChild(object,name))
   accept(object:GetAttribute(name))
  end
  return not conflict and skin or nil,conflict
 end
 local function equippedSkin(player,standStat,standName)
  local skin,conflict=skinMetadata(standStat)
  if skin or conflict or not player then return skin end
  local character=player.Character
  if not character and deps.Living then
   local living=deps.Living()
   character=living and living:FindFirstChild(player.Name)
  end
  local stand=character and character:FindFirstChild("StandMorph")
  if not stand or not stand:IsA("Model") or stand:GetAttribute("TheBestSkinCustom") then return nil end
  -- A stale rig during a stand switch must not label the newly equipped stand.
  if key(stringChild(stand,"Stand Name"))~=key(standName) then return nil end
  return skinMetadata(stand)
 end
 local function standLabel(stand,skin)
  if key(stand)=="none" or stand=="" then return stand end
  local suffix=skin and (key(skin)=="none" and "no skin" or skin) or "skin unavailable"
  return stand.." — "..suffix
 end
 return function(playerStats,equippedStatName,styleSlots,player)
  local stat=playerStats:FindFirstChild(equippedStatName)
  local equippedValue=deps.StatText(playerStats,equippedStatName)
  local equippedLabel=equippedValue
  if not styleSlots then equippedLabel=standLabel(equippedValue,equippedSkin(player,stat,equippedValue)) end
  equippedLabel=equippedLabel.." (equipped)"
  local list={equippedLabel}
  local seen={[string.lower(equippedValue)]=true}
  local slots={}
  for _,item in ipairs(playerStats:GetChildren()) do
   local isStyleSlot=item.Name:match("StyleSlot")~=nil
   if item.Name:match("Slot") and isStyleSlot==styleSlots then
    local succeeded,rawValue=pcall(function() return item.Value end)
    local value=succeeded and tostring(rawValue or "") or ""
    local normalized=string.lower(value)
    if value~="" and normalized~="none" and (not styleSlots or not seen[normalized]) then
     seen[normalized]=true
     local label=value
     if not styleSlots then
      label=standLabel(value,skinMetadata(item)).." ("..item.Name..")"
     end
     table.insert(slots,{Name=item.Name,Value=label})
    end
   end
  end
  table.sort(slots,function(left,right) return left.Name<right.Name end)
  for _,slot in ipairs(slots) do table.insert(list,slot.Value) end
  return list,equippedLabel
 end
end)({
 StatText=getPlayerStatText,
 Living=function() return workspace:FindFirstChild("Living") end,
})
]===]},
{At=1024299,Old=[===[							playerStandsList, equippedStandLabel = buildEquipmentList(playerStats, "Stand", false)
]===],New=[===[							playerStandsList, equippedStandLabel = buildEquipmentList(playerStats, "Stand", false, player)
]===]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  assert(source:sub(start,start+#edit.Old-1)==edit.Old,"TheBest source patch: base mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+#edit.Old
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyStandReportPatch(main)
local function applyEspKeybindPatch(source)
 local edits={{Old=[===[	OpenMenu = "Delete",]===],New=[===[	OpenMenu = "Delete",
	esp = "Unknown",]===]},
{Old=[===[		Library:CreateToggle(basicSettingsSection, "Enable ESP", _G.Config.mhud, function(v)
			_G.Config.mhud = v
			SaveConfig()
		end)]===],New=[===[		do
			local espToggleControl = Library:CreateToggle(basicSettingsSection, "Enable ESP", _G.Config.mhud, function(v)
				_G.Config.mhud = v
				SaveConfig()
			end)
			table.insert(Library.RuntimeConnections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
				if gameProcessed or _G.TheBestBuildingUI or _G.TheBestCapturingKeybind
					or UserInputService:GetFocusedTextBox()
					or input.UserInputType ~= Enum.UserInputType.Keyboard then
					return
				end
				local binding = getKey("esp")
				if binding == Enum.KeyCode.Unknown or input.KeyCode ~= binding then
					return
				end
				local enabled = not (_G.Config.mhud == true)
				espToggleControl.SetState(enabled, true)
				if Library.SbrEspToggle then
					Library.SbrEspToggle.SetState(enabled, false)
				end
			end))
		end]===]},
{Old=[===[				Library:CreateToggle(sbrSettingsSection, "Player ESP",]===],New=[===[				Library.SbrEspToggle = Library:CreateToggle(sbrSettingsSection, "Player ESP",]===]},
{Old=[===[					OpenMenu = "Open Menu Bind",]===],New=[===[					OpenMenu = "Open Menu Bind",
					esp = "ESP Bind",]===]},
{Old=[===[					"OpenMenu",]===],New=[===[					"OpenMenu",
					"esp",]===]},
{Old=[===[					["Enable ESP"] = ]===],New=[===[					["ESP Bind"] = "Клавиша ESP",
					["Enable ESP"] = ]===]}}
 for _,edit in ipairs(edits) do
  local start,finish=source:find(edit.Old,1,true)
  assert(start and not source:find(edit.Old,finish+1,true),"TheBest ESP keybind: source mismatch")
  source=source:sub(1,start-1)..edit.New..source:sub(finish+1)
 end
 return source
end
main=applyEspKeybindPatch(main)
local function applyMenuControlsPatch(source)
 assert(#source==3005291,"TheBest controls patch: unexpected source size")
 local edits={{At=42480,Old=[====[]====],New=[====[	aimbotDuration = 2,
]====]},
{At=45439,Old=[====[]====],New=[====[	autoParry = "Unknown",
]====]},
{At=47449,Old=[====[]====],New=[====[	if keyName == "Unknown" then return nil end
]====]},
{At=54433,Old=[====[local TheBestPendingEnabledRestore=loadJsonFile("thebest/restore-enabled-v016.json")
]====],New=[====[local TheBestPendingEnabledRestore
if not _G.TheBestProfileLoadInProgress then TheBestPendingEnabledRestore=loadJsonFile("thebest/restore-enabled-v016.json") end
]====]},
{At=55217,Old=[====[_G.Config.aimbotActivation = _G.Config.aimbotActivation == "Toggle" and "Toggle" or "Hold"
]====],New=[====[_G.Config.aimbotActivation = (_G.Config.aimbotActivation == "Toggle" or _G.Config.aimbotActivation == "Custom") and _G.Config.aimbotActivation or "Hold"
do
 local duration=tonumber(_G.Config.aimbotDuration)
 _G.Config.aimbotDuration=duration and duration==duration and duration>0 and duration<math.huge and duration or 2
end
]====]},
{At=110538,Old=[====[]====],New=[====[		local aimbotCustomSession = nil
]====]},
{At=124129,Old=[====[]====],New=[====[			aimbotCustomSession = nil
]====]},
{At=124327,Old=[====[]====],New=[====[			if aimbotCustomSession then
				local session = aimbotCustomSession
				local character = getTargetCharacter(getAimbotTarget())
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local ownCharacter = LocalPlayer.Character
				local ownHumanoid = ownCharacter and ownCharacter:FindFirstChildOfClass("Humanoid")
				if _G.Config.aimbotActivation ~= "Custom" or os.clock() >= session.ExpiresAt
					or getAimbotTarget() ~= session.Target or character ~= session.TargetCharacter
					or ownCharacter ~= session.Character or not humanoid or humanoid.Health <= 0
					or not ownHumanoid or ownHumanoid.Health <= 0 then
					resetAimbotInput()
					return
				end
			end
]====]},
{At=198007,Old=[====[]====],New=[====[					elseif _G.Config.aimbotActivation == "Custom" then
						local target = getAimbotTarget()
						local character = getTargetCharacter(target)
						local humanoid = character and character:FindFirstChildOfClass("Humanoid")
						if not targetHead(target) or not humanoid or humanoid.Health <= 0 then
							resetAimbotInput()
							return
						end
						local duration = tonumber(_G.Config.aimbotDuration)
						if not duration or duration ~= duration or duration <= 0 or duration == math.huge then
							duration = 2
						end
						aimbotCustomSession = {
							ExpiresAt = os.clock() + duration,
							Target = target,
							TargetCharacter = character,
							Character = LocalPlayer.Character,
						}
						holdingAimbot = true
]====]},
{At=198984,Old=[====[				if _G.Config.aimbotActivation ~= "Toggle" then
]====],New=[====[				if _G.Config.aimbotActivation == "Hold" then
]====]},
{At=199214,Old=[====[]====],New=[====[			resetAimbotInput()
]====]},
{At=199494,Old=[====[				holdingAimbot = false
]====],New=[====[				resetAimbotInput()
]====]},
{At=225986,Old=[====[]====],New=[====[					["Config Profiles"] = "Профили настроек",
					["Saved Profiles"] = "Сохранённые профили",
					["Profile Name"] = "Название профиля",
					["Enter profile name"] = "Введи название",
					["Save Profile"] = "Сохранить профиль",
					["Load Profile"] = "Загрузить профиль",
					["Delete Profile"] = "Удалить профиль",
					["Auto Parry Bind"] = "Клавиша автопарирования",
					["Clear"] = "Сбросить",
]====]},
{At=240576,Old=[====[]====],New=[====[					["Custom"] = "По времени",
					["Custom Duration (Seconds)"] = "Время захвата (секунды)",
]====]},
{At=398008,Old=[====[			label.Size = UDim2.new(0.48, -4, 1, 0)
]====],New=[====[			label.Size = UDim2.new(0.4, -4, 1, 0)
]====]},
{At=398449,Old=[====[			input.Size = UDim2.new(0.31, -4, 0, 24)
			input.Position = UDim2.new(0.48, 0, 0.5, -12)
]====],New=[====[			input.Size = UDim2.new(0.29, -4, 0, 24)
			input.Position = UDim2.new(0.4, 0, 0.5, -12)
]====]},
{At=398645,Old=[====[			input.Text = tostring(_G.Keybinds and _G.Keybinds[action] or "")
]====],New=[====[			local function keyText()
				local key = _G.Keybinds and _G.Keybinds[action]
				return key == "Unknown" and "None" or tostring(key or "None")
			end
			input.Text = keyText()
]====]},
{At=399051,Old=[====[			setButton.Size = UDim2.new(0.21, -4, 0, 24)
			setButton.Position = UDim2.new(0.79, 0, 0.5, -12)
]====],New=[====[			setButton.Size = UDim2.new(0.14, -4, 0, 24)
			setButton.Position = UDim2.new(0.7, 0, 0.5, -12)
]====]},
{At=399543,Old=[====[]====],New=[====[			local clearButton = Instance.new("TextButton")
			clearButton.Size = UDim2.new(0.15, -4, 0, 24)
			clearButton.Position = UDim2.new(0.85, 0, 0.5, -12)
			clearButton.BackgroundColor3 = T.dropdownBg
			clearButton.BorderSizePixel = 0
			Library.Localization.SetText(clearButton, "Clear")
			clearButton.TextColor3 = T.text
			clearButton.TextSize = 12
			clearButton.Font = Enum.Font.SourceSansBold
			clearButton.Parent = frame
			local clearCorner = Instance.new("UICorner")
			clearCorner.CornerRadius = UDim.new(0, 4)
			clearCorner.Parent = clearButton
]====]},
{At=399570,Old=[====[]====],New=[====[			local function cancelCapture()
				if captureConn then captureConn:Disconnect(); captureConn = nil end
				if Library.CancelKeybindCapture == cancelCapture then
					Library.CancelKeybindCapture = nil
					_G.TheBestCapturingKeybind = nil
				end
				Library.Localization.SetText(setButton, "Set")
			end
]====]},
{At=399606,Old=[====[				if not keyName or keyName == "" or not Enum.KeyCode[keyName] then
					input.Text = tostring(_G.Keybinds and _G.Keybinds[action] or "")
]====],New=[====[				keyName = type(keyName) == "string" and keyName:match("^%s*(.-)%s*$") or ""
				if keyName == "" or keyName == "None" then keyName = "Unknown" end
				local valid, value = pcall(function() return Enum.KeyCode[keyName] end)
				if not valid or not value then
					input.Text = keyText()
]====]},
{At=399940,Old=[====[				input.Text = keyName
]====],New=[====[				input.Text = keyText()
]====]},
{At=400112,Old=[====[]====],New=[====[			clearButton.MouseButton1Click:Connect(function()
				cancelCapture()
				applyKey("Unknown")
			end)
]====]},
{At=400162,Old=[====[]====],New=[====[				if Library.CancelKeybindCapture then Library.CancelKeybindCapture() end
				Library.CancelKeybindCapture = cancelCapture
]====]},
{At=400200,Old=[====[					Library.Localization.SetText(setButton, "...")
				if captureConn then
					captureConn:Disconnect()
				end
]====],New=[====[				Library.Localization.SetText(setButton, "...")
]====]},
{At=400405,Old=[====[					if gameProcessed or inputObject.UserInputType ~= Enum.UserInputType.Keyboard then
						return
					end
]====],New=[====[					if gameProcessed or inputObject.UserInputType ~= Enum.UserInputType.Keyboard then return end
]====]},
{At=400554,Old=[====[					_G.TheBestCapturingKeybind = nil
						Library.Localization.SetText(setButton, "Set")
					captureConn:Disconnect()
					captureConn = nil
]====],New=[====[					cancelCapture()
]====]},
{At=400707,Old=[====[]====],New=[====[				table.insert(Library.RuntimeConnections, captureConn)
]====]},
{At=400715,Old=[====[]====],New=[====[			frame.Destroying:Connect(cancelCapture)
]====]},
{At=401042,Old=[====[]====],New=[====[				clearButton.BackgroundColor3 = theme.dropdownBg
				clearButton.TextColor3 = theme.text
]====]},
{At=413303,Old=[====[			local openMenuKey = getKey and getKey("OpenMenu") or Enum.KeyCode.Delete
]====],New=[====[			local openMenuKey = getKey("OpenMenu")
]====]},
{At=606233,Old=[====[	local runtime = { Players = {}, Connections = {}, Enabled = false, Stopped = false, Phase = "waiting" }
]====],New=[====[	local runtime = { Players = {}, Connections = {}, Enabled = false, Stopped = false, Phase = "waiting",
		MatchSize = options.PlaceId == 5818061503 and 2 or 1 }
	local function isOpponent(player)
		if player == players.LocalPlayer then return false end
		if runtime.MatchSize ~= 2 then return true end
		local localPlayer = players.LocalPlayer
		local localTeam, remoteTeam = localPlayer and localPlayer.Team, player.Team
		if not localTeam or not remoteTeam or localPlayer.Neutral == true or player.Neutral == true then return true, true end
		return localTeam ~= remoteTeam
	end
]====]},
{At=608405,Old=[====[		return tonumber(text:match("the 1v1 is beginning in%s+(%d+)"))
]====],New=[====[		local first, second, count = text:match("the ([12])%s*v%s*([12]) is beginning in%s+(%d+)")
		if first ~= second then return nil end
		return tonumber(count), tonumber(first)
]====]},
{At=609394,Old=[====[			local result
]====],New=[====[			local result, matchSize
]====]},
{At=609502,Old=[====[					local count = parseCountdown(object.Text)
]====],New=[====[					local count, size = parseCountdown(object.Text)
]====]},
{At=609863,Old=[====[						if shown then result = result and math.min(result, count) or count end
]====],New=[====[						if shown and (not result or count < result) then result, matchSize = count, size end
]====]},
{At=609964,Old=[====[			return result
]====],New=[====[			return result, matchSize
]====]},
{At=611888,Old=[====[		local known, pending = 0, 0
]====],New=[====[		local known, pending, unresolved = 0, 0, 0
]====]},
{At=611960,Old=[====[			if record.SpawnCFrame then known += 1 else pending += 1 end
			if self.Enabled and record.SpawnCFrame then
]====],New=[====[			local opponent, unknownTeam = isOpponent(record.Player)
			if unknownTeam then unresolved += 1 end
			if opponent then
				if record.SpawnCFrame then known += 1 else pending += 1 end
			end
			if self.Enabled and opponent and record.SpawnCFrame then
]====]},
{At=612632,Old=[====[]====],New=[====[			elseif self.MatchSize == 2 and unresolved > 0 then text = "2v2 teams unavailable; named markers include other participants."
]====]},
{At=612964,Old=[====[		local countdown = readCountdown()
]====],New=[====[		local countdown, matchSize = readCountdown()
]====]},
{At=613027,Old=[====[]====],New=[====[			self.MatchSize = matchSize or self.MatchSize
]====]},
{At=615885,Old=[====[	local initial = readCountdown()
	if initial ~= nil then runtime.Phase, runtime.Countdown = "prefight", initial end
]====],New=[====[	local initial, matchSize = readCountdown()
	if initial ~= nil then runtime.Phase, runtime.Countdown = "prefight", initial; runtime.MatchSize = matchSize or runtime.MatchSize end
]====]},
{At=616725,Old=[====[]====],New=[====[					PlaceId = game.PlaceId,
]====]},
{At=638529,Old=[====[		Library:CreateToggle(autoParrySection, "Enable Auto Parry", _G.Config.autoParryEnabled, function(state)
]====],New=[====[		do
		local parryToggleControl = Library:CreateToggle(autoParrySection, "Enable Auto Parry", _G.Config.autoParryEnabled, function(state)
]====]},
{At=638777,Old=[====[]====],New=[====[			table.insert(Library.RuntimeConnections, UserInputService.InputBegan:Connect(function(input, processed)
				if processed or _G.TheBestBuildingUI or _G.TheBestCapturingKeybind
					or UserInputService:GetFocusedTextBox()
					or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
				local binding = getKey("autoParry")
				if binding == Enum.KeyCode.Unknown or input.KeyCode ~= binding then return end
				parryToggleControl.SetState(not (_G.Config.autoParryEnabled == true), true)
			end))
		end
]====]},
{At=645038,Old=[====[			firesignal(Event2.OnClientEvent, "AddCD", { Name = "ULTIMATE ABILITY COOLDOWN", Cooldown = 3 })
]====],New=[====[]====]},
{At=645659,Old=[====[			if gp then
]====],New=[====[			if gp or _G.TheBestCapturingKeybind or UserInputService:GetFocusedTextBox()
				or inp.UserInputType ~= Enum.UserInputType.Keyboard then
]====]},
{At=645897,Old=[====[				events()
]====],New=[====[				local succeeded, shuffleError = pcall(events)
				if not succeeded then
					_G.crackeSandwichCD = true
					warn("[THEBEST] Boxing Shuffle: " .. tostring(shuffleError))
					return
				end
]====]},
{At=656454,Old=[====[		Library:CreateDropdown(
			miscSection,
			"Aimbot Activation",
			{ "Hold", "Toggle" },
			_G.Config.aimbotActivation,
			false,
			function(v)
]====],New=[====[		do
			local customDurationInput
			Library:CreateDropdown(
				miscSection,
				"Aimbot Activation",
				{ "Hold", "Toggle", "Custom" },
				_G.Config.aimbotActivation,
				false,
				function(v)
					resetAimbotInput()
					_G.Config.aimbotActivation = (v == "Toggle" or v == "Custom") and v or "Hold"
					if customDurationInput then customDurationInput.SetVisible(_G.Config.aimbotActivation == "Custom") end
					SaveConfig()
				end,
				true
			)
			customDurationInput = Library:CreateTextInput(miscSection, "Custom Duration (Seconds)", _G.Config.aimbotDuration, "2.5", function(value)
				local duration = tonumber((tostring(value):gsub(",", ".")))
				if not duration or duration ~= duration or duration <= 0 or duration == math.huge then
					if customDurationInput then customDurationInput.SetValue(tostring(_G.Config.aimbotDuration), false) end
					return
				end
]====]},
{At=656624,Old=[====[				_G.Config.aimbotActivation = v == "Toggle" and "Toggle" or "Hold"
]====],New=[====[				_G.Config.aimbotDuration = duration
]====]},
{At=656711,Old=[====[			end,
			true
		)
]====],New=[====[			end)
			if customDurationInput then customDurationInput.SetVisible(_G.Config.aimbotActivation == "Custom") end
		end
]====]},
{At=1032261,Old=[====[]====],New=[====[					autoParry = "Auto Parry Bind",
]====]},
{At=1032673,Old=[====[]====],New=[====[					"autoParry",
]====]},
{At=1033619,Old=[====[]====],New=[====[do
	local profileSection = Library:CreateFunctionTab(tabKeybinds, "Config Profiles")
	local function validJson(value, depth)
		if depth > 16 then return false end
		local kind = type(value)
		if kind == "boolean" or kind == "string" then return true end
		if kind == "number" then return value == value and math.abs(value) < math.huge end
		if kind ~= "table" then return false end
		for key, entry in pairs(value) do
			if type(key) ~= "string" and type(key) ~= "number" then return false end
			if not validJson(entry, depth + 1) then return false end
		end
		return true
	end
	local function validate(snapshot)
		if type(snapshot) ~= "table" or snapshot.schema ~= 1
			or type(snapshot.config) ~= "table" or type(snapshot.keybinds) ~= "table"
			or not validJson(snapshot, 0) then return false end
		for key, value in pairs(snapshot.config) do
			local default = DEFAULT_CONFIG[key]
			if default ~= nil and type(value) ~= type(default) then return false end
		end
		for action, name in pairs(snapshot.keybinds) do
			if type(action) ~= "string" or type(name) ~= "string" then return false end
			local ok, key = pcall(function() return Enum.KeyCode[name] end)
			if not ok or not key then return false end
		end
		return true
	end
	local function read(path)
		if type(readfile) ~= "function" or (type(isfile) == "function" and not isfile(path)) then return nil end
		return readfile(path)
	end
	local function restart(snapshot)
		assert(not _G.TheBestProfileLoadInProgress, "Профиль уже загружается.")
		local bootSource = assert(read("thebest/runtime-v016/boot.lua"), "Не найден boot.lua.")
		local boot, compileError = loadstring(bootSource, "@TheBestProfileLoader")
		assert(boot, compileError)
		local configRaw, keybindsRaw = HttpService:JSONEncode(snapshot.config), HttpService:JSONEncode(snapshot.keybinds)
		local previousConfig, previousKeybinds = read(CONFIG_FILE), read(KEYBINDS_FILE)
		_G.TheBestProfileLoadInProgress = true
		local ok, errorMessage = pcall(function()
			local shutdown = _G.TheBestEmergencyShutdown
			assert(type(shutdown) == "function" and shutdown(), "Не удалось остановить текущее меню.")
			writefile(CONFIG_FILE, configRaw)
			writefile(KEYBINDS_FILE, keybindsRaw)
			assert(read(CONFIG_FILE) == configRaw and read(KEYBINDS_FILE) == keybindsRaw, "Не удалось записать настройки.")
			boot()
			local diagnostics = _G.TheBestDiagnostics
			assert(not diagnostics or diagnostics.Status == "startup finished", "Ошибка загрузки профиля. См. журнал v016.")
		end)
		if not ok then
			local shutdown = _G.TheBestEmergencyShutdown
			if type(shutdown) == "function" then pcall(shutdown) end
			if previousConfig and previousKeybinds then
				pcall(writefile, CONFIG_FILE, previousConfig)
				pcall(writefile, KEYBINDS_FILE, previousKeybinds)
				pcall(boot)
			end
			_G.TheBestProfileLoadInProgress = nil
			error(errorMessage)
		end
		_G.TheBestProfileLoadInProgress = nil
	end
	local createProfiles = (function(deps)
	local profileFile = "thebest/profiles.json"
	local backupFile = profileFile .. ".backup"
	local profiles = {}
	local loadError
	local function validName(value)
		return type(value) == "string" and value:match("^%s*(.-)%s*$") or ""
	end
	local function copy(value)
		return deps.Decode(deps.Encode(value))
	end
	local function decodeStore(raw)
		if not raw then return nil end
		local ok, value = pcall(deps.Decode, raw)
		if ok and type(value) == "table" and value.schema == 1 and type(value.profiles) == "table" then
			return value.profiles
		end
		return nil
	end
	local function read(path)
		local ok, raw = pcall(deps.Read, path)
		return ok and type(raw) == "string" and raw or nil
	end
	local function write(path, raw)
		local ok = pcall(deps.Write, path, raw)
		return ok and read(path) == raw
	end
	local function persist(nextProfiles)
		local raw = deps.Encode({ schema = 1, profiles = nextProfiles })
		local previous = read(profileFile)
		if previous and decodeStore(previous) and not write(backupFile, previous) then
			return false, "Не удалось сохранить резервную копию профилей."
		end
		if not write(profileFile, raw) then
			if previous then write(profileFile, previous) end
			return false, "Не удалось записать профили."
		end
		profiles = nextProfiles
		return true
	end
	local current = read(profileFile)
	local backup = read(backupFile)
	if current or backup then
		profiles = decodeStore(current) or decodeStore(backup)
		if not profiles then
			profiles = {}
			loadError = "Файл профилей повреждён."
		end
	end
	local api = {}
	function api.List()
		local names = {}
		for name in pairs(profiles) do
			if type(name) == "string" then table.insert(names, name) end
		end
		table.sort(names)
		return names
	end
	function api.Save(name)
		if loadError then return false, loadError end
		name = validName(name)
		if name == "" then return false, "Введи название профиля." end
		local ok, snapshot = pcall(function()
			local value = deps.Snapshot()
			assert(deps.Validate(value), "Invalid settings")
			return copy(value)
		end)
		if not ok then return false, "Не удалось сохранить текущие настройки." end
		local nextProfiles = table.clone(profiles)
		nextProfiles[name] = snapshot
		return persist(nextProfiles)
	end
	function api.Delete(name)
		if loadError then return false, loadError end
		if not profiles[name] then return false, "Выбери профиль." end
		local nextProfiles = table.clone(profiles)
		nextProfiles[name] = nil
		return persist(nextProfiles)
	end
	function api.Load(name)
		local snapshot = profiles[name]
		if not snapshot then return false, "Выбери профиль." end
		local ok, accepted = pcall(deps.Validate, snapshot)
		if not ok or not accepted then return false, "Профиль содержит некорректные настройки." end
		local loaded, reason = pcall(deps.Restart, copy(snapshot))
		if not loaded then return false, tostring(reason) end
		return true
	end
	function api.Status()
		return loadError
	end
	if not current and not backup then
		local ok, reason = api.Save("Исходные настройки")
		if not ok then loadError = reason end
	end
	return api
end
)
	local profiles = createProfiles({
		Read = read, Write = function(path, value)
			assert(type(writefile) == "function", "Файлы недоступны.")
			ensureConfigFolder()
			writefile(path, value)
		end,
		Encode = function(value) return HttpService:JSONEncode(value) end,
		Decode = function(value) return HttpService:JSONDecode(value) end,
		Snapshot = function() return { schema = 1, config = _G.Config, keybinds = _G.Keybinds } end,
		Validate = validate, Restart = restart,
	})
	local selectedName
	local names = profiles.List()
	selectedName = names[1]
	local dropdown = Library:CreateDropdown(profileSection, "Saved Profiles", names, selectedName, false, function(value)
		selectedName = value
	end)
	local input = Library:CreateTextInput(profileSection, "Profile Name", "", "Enter profile name")
	local status = Library:CreateStatusLabel(profileSection, profiles.Status() or "")
	local function refresh()
		local updated = profiles.List()
		dropdown.Update(updated)
		if selectedName and table.find(updated, selectedName) then
			dropdown.SetValue(selectedName)
		else
			selectedName = updated[1]
			if selectedName then dropdown.SetValue(selectedName) end
		end
	end
	Library:CreateButton(profileSection, "Save Profile", function()
		local name = input.GetValue():match("^%s*(.-)%s*$")
		local ok, reason = profiles.Save(name)
		if ok then selectedName = name; refresh() end
		status.SetText(ok and "Профиль сохранён." or reason)
	end)
	Library:CreateButton(profileSection, "Load Profile", function()
		status.SetText("Применяю профиль…")
		task.defer(function()
			local ok, reason = profiles.Load(selectedName)
			if not ok then warn("[THEBEST] " .. tostring(reason)); pcall(status.SetText, tostring(reason)) end
		end)
	end)
	Library:CreateButton(profileSection, "Delete Profile", function()
		local ok, reason = profiles.Delete(selectedName)
		if ok then selectedName = nil; refresh() end
		status.SetText(ok and "Профиль удалён." or reason)
	end)
end

]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  assert(source:sub(start,start+#edit.Old-1)==edit.Old,"TheBest controls patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+#edit.Old
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyMenuControlsPatch(main)
local function applyShuffleForwardingPatch(source)
 assert(#source==3020276,"TheBest shuffle patch: unexpected source size")
 local edits={{At=62890,Old=[====[		for _, object in ipairs(character:GetChildren()) do
]====],New=[====[		for _, object in ipairs(character.GetChildren(character)) do
]====]},
{At=63229,Old=[====[			and deps.Typeof(self) == "Instance" and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction"))
]====],New=[====[			and deps.Typeof(self) == "Instance" and (self.ClassName == "RemoteEvent" or self.ClassName == "RemoteFunction")
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  assert(source:sub(start,start+#edit.Old-1)==edit.Old,"TheBest shuffle patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+#edit.Old
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyShuffleForwardingPatch(main)
local function applyToolsHealthPatch(source)
 assert(#source==3020301,"TheBest shuffle patch: unexpected source size")
 local edits={{At=60913,Old=[====[  if observer and (not observerVisible or observerVisible()) then
]====],New=[====[  local shown=observer and (not observerVisible or observerVisible())
  if _G.TheBestTools then _G.TheBestTools.SetMeasuring(shown==true) end
  if shown then
]====]},
{At=62364,Old=[====[]====],New=[====[do
 if type(_G.TheBestToolsCleanup)=="function" then pcall(_G.TheBestToolsCleanup) end
 _G.TheBestSessionEntries=_G.TheBestSessionEntries or {}
 local tools=(function(deps)
 local runtime={Build="v016.30 · 24.11.2026",Measuring=false,Stopped=false,JournalVersion=0}
 local entries=deps.Entries or {}
 local profiles,started={},deps.Clock()
 local sequence=0
 for _,entry in ipairs(entries) do sequence=math.max(sequence,entry.id or 0) end
 function runtime.Log(kind,text)
  if runtime.Stopped then return end
  text=tostring(text or ""):gsub("\r","")
  if #text>400 then local ok,index=pcall(utf8.offset,text,0,401);text=text:sub(1,(ok and index or 401)-1) end
  local previous=entries[#entries]
  if previous and previous.kind==kind and previous.text==text and deps.Clock()-(previous.clock or 0)<2 then
   previous.count=(previous.count or 1)+1;previous.clock=deps.Clock()
  else
   sequence+=1
   table.insert(entries,{id=sequence,kind=kind,text=text,time=deps.Timestamp(),clock=deps.Clock(),count=1})
   if #entries>300 then table.remove(entries,1) end
  end
  runtime.JournalVersion+=1
  if runtime.OnJournal then runtime.OnJournal() end
 end
 function runtime.Journal(kind)
  local lines={}
  for i=#entries,1,-1 do
   local e=entries[i]
   if not kind or kind=="all" or e.kind==kind then
    table.insert(lines,string.format("%s [%s] %s%s",e.time,e.kind,e.text,e.count>1 and " ×"..e.count or ""))
   end
  end
  return table.concat(lines,"\n\n"),#lines
 end
 function runtime.ClearJournal() table.clear(entries);runtime.JournalVersion+=1;if runtime.OnJournal then runtime.OnJournal() end end
 function runtime.FormatHealth(health,maximum)
  if health==nil then return "— HP" end
  local function text(value)return string.format("%.1f",value):gsub("%.0$","")end
  return text(health)..(maximum and " / "..text(maximum) or "").." HP"
 end
 function runtime.SetMeasuring(value)
  value=value==true and not runtime.Stopped
  if value~=runtime.Measuring then table.clear(profiles);started=deps.Clock() end
  runtime.Measuring=value
 end
 function runtime.Run(name,callback,...)
  if not runtime.Measuring or runtime.Stopped then return callback(...) end
  local before=deps.Clock()
  local result=table.pack(callback(...))
  local elapsed=math.max(0,deps.Clock()-before)*1000
  local p=profiles[name] or {Total=0,Count=0,Peak=0}
  p.Total+=elapsed;p.Count+=1;p.Peak=math.max(p.Peak,elapsed);profiles[name]=p
  return table.unpack(result,1,result.n)
 end
 function runtime.Wrap(name,callback) return function(...) return runtime.Run(name,callback,...) end end
 function runtime.ProfileText()
  local elapsed=math.max(deps.Clock()-started,.001)
  local rows={}
  for name,p in pairs(profiles) do table.insert(rows,{Name=name,Time=p.Total/elapsed,Count=p.Count/elapsed,Peak=p.Peak}) end
  table.sort(rows,function(a,b)return a.Time>b.Time end)
  local text={"Обработчики: мс/с · вызовов/с · пик, мс"}
  for _,row in ipairs(rows) do table.insert(text,string.format("%s: %.2f · %.0f · %.2f",row.Name,row.Time,row.Count,row.Peak)) end
  if #rows==0 then table.insert(text,"Ожидание измерений активных функций…") end
  table.clear(profiles);started=deps.Clock()
  return table.concat(text,"\n")
 end
 function runtime.Conflicts(bindings,labels)
  local keys,lines={},{}
  for action,key in pairs(bindings or {}) do
   if type(key)=="string" and key~="" and key~="Unknown" and key~="None" then
    keys[key]=keys[key] or {};table.insert(keys[key],labels and labels[action] or action)
   end
  end
  for key,actions in pairs(keys) do
   if #actions>1 then table.sort(actions);table.insert(lines,key..": "..table.concat(actions,", ")) end
  end
  table.sort(lines)
  return #lines==0 and "Совпадений клавиш нет." or "Совпадают бинды:\n"..table.concat(lines,"\n"),#lines
 end
 function runtime.Visible(object)
  if not object or not object.Parent then return false end
  while object do
   if object:IsA("GuiObject") and not object.Visible then return false end
   if object:IsA("LayerCollector") and not object.Enabled then return false end
   object=object.Parent
  end
  return true
 end
 function runtime.Cleanup()
  runtime.Stopped=true;runtime.Measuring=false;runtime.OnJournal=nil;table.clear(profiles)
 end
 return runtime
end
)({Clock=os.clock,Timestamp=function()return os.date("%H:%M:%S")end,Entries=_G.TheBestSessionEntries})
 tools.Health=(function(deps)
 local cache=setmetatable({},{__mode="k"})
 local currentNames={"CurrentHealth","Health","CurrentHP","HP"}
 local maximumNames={"MaxHealth","MaximumHealth","MaxHP"}
 local function number(value)
  return type(value)=="number" and value==value and value>=0 and value<math.huge and value or nil
 end
 local function named(object,names)
  if not object then return nil end
  for _,name in ipairs(names) do
   local attribute=number(object:GetAttribute(name))
   if attribute~=nil then return attribute end
   local child=object:FindFirstChild(name)
   if child then
    if child:IsA("NumberValue") or child:IsA("IntValue") then
     local value=number(child.Value);if value~=nil then return value end
    elseif child:IsA("Folder") or child:IsA("Configuration") then
     local value=child:FindFirstChild("Current") or child:FindFirstChild("Value")
     if value and (value:IsA("NumberValue") or value:IsA("IntValue")) then
      local result=number(value.Value);if result~=nil then return result end
     end
    end
   end
  end
  return nil
 end
 return function(player,fallbackCharacter,fallbackHumanoid)
  local living=deps.Living()
  local character=(living and player and living:FindFirstChild(player.Name)) or (player and player.Character) or fallbackCharacter
  local humanoid=character and character:FindFirstChildOfClass("Humanoid")
  if not humanoid and fallbackHumanoid and fallbackHumanoid.Parent==character then humanoid=fallbackHumanoid end
  local now=deps.Clock()
  local previous=player and cache[player]
  if previous and previous.Character==character and previous.Humanoid==humanoid and now-previous.Time<.1 then
   return previous.Health,previous.Maximum
  end
  local health,maximum
  local stats=player and player:FindFirstChild("PlayerStats")
  local sources={character,stats,player,humanoid}
  for i=1,4 do
   local source=sources[i]
   if health==nil then health=named(source,currentNames) end
   if maximum==nil then maximum=named(source,maximumNames) end
  end
  if health==nil and humanoid then health=number(humanoid.Health) end
  if maximum==nil and humanoid then maximum=number(humanoid.MaxHealth) end
  if maximum and (maximum<=0 or (health and maximum<health)) then maximum=nil end
  if player then cache[player]={Character=character,Humanoid=humanoid,Health=health,Maximum=maximum,Time=now} end
  return health,maximum
 end
end
)({Clock=os.clock,Living=function()return workspace:FindFirstChild("Living")end})
 _G.TheBestTools=tools
 local errorConnection
 pcall(function()
  errorConnection=game:GetService("ScriptContext").Error:Connect(function(message,stack)
   if tostring(message):find("TheBest",1,true) or tostring(stack):find("TheBest",1,true) then tools.Log("error",message) end
  end)
 end)
 _G.TheBestToolsCleanup=function()
  tools.Cleanup();if errorConnection then errorConnection:Disconnect() end
  if _G.TheBestTools==tools then _G.TheBestTools=nil;_G.TheBestToolsCleanup=nil end
 end
 tools.Log("system","Запущена сборка "..tools.Build)
 print("[TheBest] "..tools.Build)
end
]====]},
{At=94999,Old=[====[			if _G.Config.showHealthBar then
				local ratio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
]====],New=[====[			local actualHealth,actualMaximum=_G.TheBestTools.Health(player,player.Character,humanoid)
			if (_G.Config.showHealthBar or _G.Config.showHealthText) and actualHealth~=nil then
				local ratio = actualMaximum and math.clamp(actualHealth / actualMaximum, 0, 1) or 1
]====]},
{At=95381,Old=[====[				v.healthBack.Visible = true
]====],New=[====[				v.healthBack.Visible = _G.Config.showHealthBar and actualMaximum~=nil
]====]},
{At=95802,Old=[====[				v.healthFill.Visible = true
]====],New=[====[				v.healthFill.Visible = _G.Config.showHealthBar and actualMaximum~=nil
]====]},
{At=95871,Old=[====[					v.healthText.Text = string.format("%d HP", math.floor(humanoid.Health + 0.5))
					v.healthText.Position = Vector2.new(minX - 22, maxY - fillHeight - 6)
]====],New=[====[					v.healthText.Text = _G.TheBestTools.FormatHealth(actualHealth,actualMaximum)
					v.healthText.Position = Vector2.new(minX - 10 - #v.healthText.Text*3, maxY - fillHeight - 6)
]====]},
{At=98432,Old=[====[				or cfg.showName or cfg.showDistance or cfg.showSkeleton or cfg.showHealthBar or cfg.showTracers
]====],New=[====[				or cfg.showName or cfg.showDistance or cfg.showSkeleton or cfg.showHealthBar or cfg.showHealthText or cfg.showTracers
]====]},
{At=108532,Old=[====[		RunService:BindToRenderStep("DrawingESP_Update", Enum.RenderPriority.Camera.Value + 1, updateEsp)
]====],New=[====[		RunService:BindToRenderStep("DrawingESP_Update", Enum.RenderPriority.Camera.Value + 1, _G.TheBestTools.Wrap("ESP игроков",updateEsp))
]====]},
{At=323816,Old=[====[			local backgroundAnimationConnection = RunService.RenderStepped:Connect(function(deltaTime)
]====],New=[====[			local backgroundAnimationConnection = RunService.RenderStepped:Connect(_G.TheBestTools.Wrap("Фон меню",function(deltaTime)
]====]},
{At=324699,Old=[====[			end)
]====],New=[====[			end))
]====]},
{At=400111,Old=[====[]====],New=[====[					Frame = frame, Label = label,
]====]},
{At=403674,Old=[====[]====],New=[====[					if Library.RefreshKeybindWarnings then Library.RefreshKeybindWarnings() end
]====]},
{At=424631,Old=[====[]====],New=[====[				local kind=(tostring(title):find("Stand Farm",1,true) or tostring(title):find("Rib Farm",1,true)) and "roll" or "notice"
				_G.TheBestTools.Log(kind,tostring(title)..": "..tostring(message))
]====]},
{At=509716,Old=[====[]====],New=[====[                if state=="confirmed" or state=="unconfirmed" or state=="error" then _G.TheBestTools.Log(state=="error" and "error" or "sale",tostring(state)..": "..tostring(detail)) end
]====]},
{At=569282,Old=[====[				updateItemEspDistances()
]====],New=[====[				_G.TheBestTools.Run("ESP предметов",updateItemEspDistances)
]====]},
{At=740656,Old=[====[]====],New=[====[		 status.Frame.Size=UDim2.new(1,0,0,100)
		 local profileStatus=Library:CreateStatusLabel(section,"Измерение активных обработчиков…")
		 profileStatus.Frame.Size=UDim2.new(1,0,0,140)
		 Library:CreateStatusLabel(section,"Измеряются локальные обработчики, пока открыт этот раздел.")
]====]},
{At=740756,Old=[====[]====],New=[====[		   profileStatus.SetText(_G.TheBestTools.ProfileText())
]====]},
{At=741629,Old=[====[]====],New=[====[do
 local tools=_G.TheBestTools
 local section=Library:CreateFunctionTab(tab_misc,"Журнал сессии")
 local kinds={all="Все",roll="Стенды и скины",sale="Продажи",error="Ошибки",skin="Библиотека скинов",notice="Уведомления",system="Система"}
 local kind="all"
 local pane=Instance.new("ScrollingFrame")
 pane.Name="SessionJournal";pane.Size=UDim2.new(1,0,0,240)
 pane.BackgroundColor3=T.dropdownBg;pane.BorderSizePixel=0;pane.ScrollBarThickness=4
 pane.AutomaticCanvasSize=Enum.AutomaticSize.Y;pane.CanvasSize=UDim2.new()
 local text=Instance.new("TextLabel")
 text.Position=UDim2.fromOffset(6,6);text.Size=UDim2.new(1,-18,0,0);text.AutomaticSize=Enum.AutomaticSize.Y
 text.BackgroundTransparency=1;text.TextColor3=T.text;text.TextSize=12;text.Font=Enum.Font.SourceSans
 text.TextWrapped=true;text.TextXAlignment=Enum.TextXAlignment.Left;text.TextYAlignment=Enum.TextYAlignment.Top
 text.Parent=pane
 local status=Library:CreateStatusLabel(section,"")
 local lastVersion,lastKind
 local function refresh()
  if not tools.Visible(section.frame) then return end
  if lastVersion==tools.JournalVersion and lastKind==kind then return end
  lastVersion,lastKind=tools.JournalVersion,kind
  local value,count=tools.Journal(kind)
  text.Text=count>0 and value or "Событий пока нет."
  status.SetText("Событий: "..count.." · последние сверху")
 end
 Library:CreateDropdown(section,"Показывать",{"Все","Стенды и скины","Продажи","Ошибки","Библиотека скинов","Уведомления","Система"},"Все",false,function(value)
  for key,label in pairs(kinds) do if label==value then kind=key;break end end
  refresh()
 end)
 Library:CreateButton(section,"Обновить журнал",refresh)
 Library:CreateButton(section,"Очистить журнал",function() tools.ClearJournal();refresh() end)
 pane.Parent=section.elementContainer;table.insert(section.elements,pane)
 tools.OnJournal=refresh
 local elapsed=0
 table.insert(Library.RuntimeConnections,game:GetService("RunService").Heartbeat:Connect(function(delta)
  elapsed+=delta;if elapsed<1 then return end;elapsed=0
  if tools.Visible(section.frame) then refresh() end
 end))
 registerThemeListener(function(theme) pane.BackgroundColor3=theme.dropdownBg;text.TextColor3=theme.text;pane.ScrollBarImageColor3=theme.accent end)
end

]====]},
{At=1020834,Old=[====[		_G.miscVisualConn = RunService.RenderStepped:Connect(function(deltaTime)
]====],New=[====[		_G.miscVisualConn = RunService.RenderStepped:Connect(_G.TheBestTools.Wrap("Освещение и эффекты",function(deltaTime)
]====]},
{At=1021611,Old=[====[		end)
]====],New=[====[		end))
]====]},
{At=1031598,Old=[====[]====],New=[====[		infoSection.HealthStatus=Library:CreateStatusLabel(infoSection,"— HP")
]====]},
{At=1036412,Old=[====[]====],New=[====[					local health,maximum=_G.TheBestTools.Health(plr)
					infoSection.HealthStatus.SetText(_G.TheBestTools.FormatHealth(health,maximum))
]====]},
{At=1039815,Old=[====[]====],New=[====[                local conflictStatus=Library:CreateStatusLabel(keybindSection,"")
                Library.RefreshKeybindWarnings=function()
                 local text,count=_G.TheBestTools.Conflicts(_G.Keybinds,keybindLabels)
                 conflictStatus.SetText(text);conflictStatus.Frame.Size=UDim2.new(1,0,0,24+count*36)
                 Library:LayoutFunctionTabs(tabKeybinds)
                end
                Library.RefreshKeybindWarnings()
]====]},
{At=2279569,Old=[====[		local auraConnection=game:GetService("RunService").Heartbeat:Connect(updateSkinAura)
]====],New=[====[		local auraConnection=game:GetService("RunService").Heartbeat:Connect(_G.TheBestTools.Wrap("Ауры скинов",updateSkinAura))
]====]},
{At=2848066,Old=[====[		createStandTab(tab_stands, "Stand Skins", standSkinEntries, function(stand, skin)
]====],New=[====[		do
		local standCards=createStandTab(tab_stands, "Stand Skins", standSkinEntries, function(stand, skin)
]====]},
{At=2849630,Old=[====[]====],New=[====[do
 local tools=_G.TheBestTools
 local section=Library:CreateFunctionTab(tab_misc,"Локальные скины")
 local rows,selected,previewFile,previewBusy={},nil,nil,false
 local generation=0
 local store,dropdown,nameInput,standDropdown
 local status=Library:CreateStatusLabel(section,"Выбери сохранённый скин. Предпросмотр не меняет персонажа.")
 status.Frame.Size=UDim2.new(1,0,0,40)
 local preview=Instance.new("ViewportFrame")
 preview.Name="CapturedSkinPreview";preview.Size=UDim2.new(1,0,0,220)
 preview.BackgroundColor3=T.dropdownBg;preview.BorderSizePixel=0
 preview.Ambient=Color3.fromRGB(195,195,210);preview.LightColor=Color3.fromRGB(255,244,225)
 local world=Instance.new("WorldModel");world.Parent=preview
 local camera=Instance.new("Camera");camera.FieldOfView=32;camera.Parent=preview;preview.CurrentCamera=camera
 local function clearPreview()
  generation+=1;previewFile=nil;world:ClearAllChildren()
 end
 local function rebuild(index)
  local entries,groups={},{}
  local info=_G.TheBestCapturedSkinInfo
  for file in pairs(info) do if store.File({file=file}) then info[file]=nil end end
  for _,entry in ipairs(_G.TheBestStandCatalogEntries or {}) do
   local copy={Name=entry.Name,Skins={}}
   for _,skin in ipairs(entry.Skins or {}) do
    local file=type(skin)=="table" and skin.Value or skin
    if not store.File({file=file}) then table.insert(copy.Skins,skin) end
   end
   groups[entry.Name]=copy;table.insert(entries,copy)
  end
  local count=0
  for _,record in ipairs(index.entries) do
   local file=store.File(record)
   if file and type(record.name)=="string" and type(record.stand)=="string" and _G.TheBestCatalogIsAvailableFile(file) then
    local group=groups[record.stand]
    if not group then group={Name=record.stand,Skins={"None"}};groups[record.stand]=group;table.insert(entries,group) end
    table.insert(group.Skins,{Name=record.name.." [Local]",Value=file})
    info[file]={file=file,name=record.name,stand=record.stand};count+=1
   end
  end
  _G.TheBestStandCatalogEntries=entries;_G.TheBestCapturedSkinCount=count
  local visible={}
  for _,entry in ipairs(entries) do if #entry.Skins>1 then table.insert(visible,entry) end end
  if standCards then standCards.SetItems(visible) end
 end
 store=(function(deps)
 local function fileOf(record)
  local file=type(record)=="table" and type(record.file)=="string" and record.file:gsub("\\","/"):gsub("^ssoc_skins/","")
  return file and file:match("^captured%-[%w%-]+%.ssoc$") and file or nil
 end
 local function read()
  local raw=deps.Read()
  if not raw then return {schema=1,entries={}},nil end
  local index=deps.Decode(raw)
  assert(type(index)=="table" and index.schema==1 and type(index.entries)=="table","Каталог скинов повреждён.")
  return index,raw
 end
 local function key(text) return tostring(text or ""):lower():gsub("%s+","") end
 local api={File=fileOf}
 function api.List()
  local ok,index=pcall(read)
  if not ok then return {},tostring(index) end
  local rows={}
  for n,record in ipairs(index.entries) do
   if fileOf(record) and type(record.name)=="string" and type(record.stand)=="string" then
    table.insert(rows,{Index=n,File=fileOf(record),Name=record.name,Stand=record.stand,
     Label=tostring(n)..". "..record.name.." — "..record.stand})
   end
  end
  return rows
 end
 function api.Change(row,name,stand,remove)
  local ok,result=pcall(function()
   assert(type(row)=="table","Выбери локальный скин.")
   local index,raw=read()
   local record=index.entries[row.Index]
   assert(fileOf(record)==row.File and record.name==row.Name and record.stand==row.Stand,"Каталог изменился. Обнови список.")
   if remove then table.remove(index.entries,row.Index)
   else
    name=type(name)=="string" and name:match("^%s*(.-)%s*$") or ""
    stand=type(stand)=="string" and stand:match("^%s*(.-)%s*$") or ""
    assert(#name>0 and #name<=160 and not name:find("[%c]"),"Введи название скина.")
    assert(#stand>0 and #stand<=120 and not stand:find("[%c]"),"Выбери стенд.")
    for i,other in ipairs(index.entries) do
     assert(i==row.Index or type(other)~="table" or key(other.stand)~=key(stand) or key(other.name)~=key(name),"В этой категории уже есть скин с таким названием.")
    end
    record.name,record.stand=name,stand
   end
   local nextRaw=deps.Encode(index)
   if raw then deps.Backup(raw) end
   local written,why=pcall(function()deps.Write(nextRaw);assert(deps.Read()==nextRaw,"Запись каталога не подтверждена.")end)
   if not written then
    if raw then pcall(deps.Write,raw) end
    error(why,0)
   end
   return index
  end)
  if not ok then return false,tostring(result) end
  local refreshed,why=pcall(deps.Changed,result,row,remove)
  return true,not refreshed and ("Сохранено. Обновление меню не завершено: "..tostring(why)) or nil
 end
 return api
end
)({
  Read=function() local p="thebest/captured-skins/index.json";return isfile(p) and readfile(p) or nil end,
  Decode=function(raw)return HttpService:JSONDecode(raw)end,Encode=function(value)return HttpService:JSONEncode(value)end,
  Backup=function(raw)
   local p="thebest/captured-skins/index.json.backup";writefile(p,raw);assert(readfile(p)==raw,"Не удалось сохранить резервную копию.")
  end,
  Write=function(raw)writefile("thebest/captured-skins/index.json",raw)end,
  Changed=function(index,row,removed)
   if removed then
    for name,file in pairs(_G.skinChanger_stands) do if file==row.File then _G.skinChanger_stands[name]="" end end
    if _G.Config.playerStandOutfitSkin==row.File then disablePlayerOutfit() end
    SaveSkinDB();SaveConfig()
    if type(_G.TheBestClearSelectedSkinAura)=="function" then _G.TheBestClearSelectedSkinAura() end
    if type(_G.TheBestApplyStandSkinFromMorph)=="function" and getStandMorph2() then _G.TheBestApplyStandSkinFromMorph(getStandMorph2()) end
   end
   rebuild(index)
   tools.Log("skin",(removed and "Убрано из библиотеки: " or "Обновлено: ")..row.Name.." / "..row.Stand)
  end,
 })
 local labels={}
 local function refresh()
  local wanted=selected and selected.File
  clearPreview();selected=nil
  local why;rows,why=store.List();table.clear(labels)
  local nextLabel
  for _,row in ipairs(rows) do table.insert(labels,row.Label) end
  for _,row in ipairs(rows) do if row.File==wanted then nextLabel=row.Label;break end end
  if #labels==0 then labels[1]="None" end
  if dropdown then dropdown.Update(labels);dropdown.SetValue(nextLabel or labels[1]) end
  if why then status.SetText(why) end
 end
 refresh()
 dropdown=Library:CreateDropdown(section,"Сохранённый скин",labels,"None",false,function(label)
  clearPreview();selected=nil
  for _,row in ipairs(rows) do if row.Label==label then selected=row;break end end
  if selected and nameInput and standDropdown then
   nameInput.SetValue(selected.Name);standDropdown.SetValue(selected.Stand)
   status.SetText(selected.Name.." / "..selected.Stand)
  end
 end)
 nameInput=Library:CreateTextInput(section,"Название скина","","Новое название")
 local standNames={};for _,entry in ipairs(_G.TheBestStandCatalogEntries or {}) do table.insert(standNames,entry.Name) end;table.sort(standNames)
 standDropdown=Library:CreateDropdown(section,"Категория стенда",standNames,standNames[1],false,function()end)
 dropdown.SetValue(labels[1])
 Library:CreateButton(section,"Обновить список",refresh)
 Library:CreateButton(section,"Сохранить название и категорию",function()
  local ok,why=store.Change(selected,nameInput.GetValue(),standDropdown.GetValue(),false)
  if ok then refresh();status.SetText(why or "Сохранено. Каталог обновлён.") else status.SetText(why) end
 end)
 Library:CreateButton(section,"Предпросмотр скина",function()
  if previewBusy then status.SetText("Предпросмотр ещё загружается…");return end
  if not selected then status.SetText("Выбери локальный скин.");return end
  clearPreview();local token,row=generation,selected;previewBusy=true
  status.SetText("Подготовка предпросмотра…")
  task.spawn(function()
   local model
   local ok,why=pcall(function()
    local template=findBaseStandTemplate(row.Stand)
    assert(template,"Базовая модель стенда не найдена.")
    model=template:Clone();assert(model,"Не удалось скопировать базовую модель.")
    for _,object in ipairs(model:GetDescendants()) do
     if object:IsA("BaseScript") or object:IsA("ModuleScript") then object:Destroy() end
    end
    assert(LoadModel(row.File,row.Stand,model,true)~=false,"Не удалось построить модель скина.")
    for _,object in ipairs(model:GetDescendants()) do
     if object:IsA("BasePart") then object.Anchored=true;object.CanCollide=false;object.CanTouch=false;object.CanQuery=false end
    end
    assert(token==generation and preview.Parent,"Предпросмотр отменён.")
    model.Parent=world
    local box,size=model:GetBoundingBox();local distance=math.max(size.X,size.Y,size.Z,1)*1.9
    camera.CFrame=CFrame.lookAt(box.Position+Vector3.new(distance*.28,size.Y*.08,-distance),box.Position)
    previewFile=row.File
   end)
   previewBusy=false
   if token~=generation or not preview.Parent then if model then model:Destroy() end;return end
   if ok then status.SetText("Предпросмотр готов: "..row.Name) else if model then model:Destroy() end;status.SetText(tostring(why));tools.Log("error",tostring(why)) end
  end)
 end)
 Library:CreateButton(section,"Применить просмотренный скин",function()
  if not selected or previewFile~=selected.File then status.SetText("Сначала открой предпросмотр выбранного скина.");return end
  _G.skinChanger_stands[ANY_STAND_SKIN_DB_KEY]=selected.File
  _G.skinChanger_stands[selected.Stand]=selected.File;_G.skinChanger_stands[BASE_STAND_DB_KEY]=""
  SaveSkinDB()
  local morph=getStandMorph2()
  if morph and _G.TheBestApplyStandSkinFromMorph then _G.TheBestApplyStandSkinFromMorph(morph) end
  status.SetText("Скин выбран: "..selected.Name)
 end)
 local removeCandidate,removeTime
 Library:CreateButton(section,"Убрать выбранный скин из библиотеки",function()
  if not selected then status.SetText("Выбери локальный скин.");return end
  if removeCandidate~=selected or os.clock()-(removeTime or 0)>7 then
   removeCandidate,removeTime=selected,os.clock();status.SetText("Нажми ещё раз, чтобы убрать: "..selected.Name);return
  end
  local ok,why=store.Change(selected,nil,nil,true)
  removeCandidate=nil
  if ok then refresh();status.SetText(why or "Запись убрана. Модель и резервная копия сохранены.") else status.SetText(why) end
 end)
 preview.Parent=section.elementContainer;table.insert(section.elements,preview)
 preview.Destroying:Connect(function()generation+=1 end)
 registerThemeListener(function(theme)preview.BackgroundColor3=theme.dropdownBg end)
end

		end
]====]},
{At=2903374,Old=[====[						"TheBestPlayerListIdentityCleanup", "TheBestXenonIntegrationCleanup", "TheBestOptimizationCleanup",
]====],New=[====[						"TheBestPlayerListIdentityCleanup", "TheBestXenonIntegrationCleanup", "TheBestOptimizationCleanup", "TheBestToolsCleanup",
]====]},
{At=2978481,Old=[====[			renderConnection = runService.RenderStepped:Connect(step)
]====],New=[====[			renderConnection = runService.RenderStepped:Connect(_G.TheBestTools.Wrap("Эффекты меню",step))
]====]},
{At=2995336,Old=[====[]====],New=[====[	local buildLabel=label(frame,_G.TheBestTools.Build,620,664,245,24,11)
]====]},
{At=3008904,Old=[====[]====],New=[====[  position(context.BuildLabel,classic and 614 or 620,footerY,classic and 100 or 210,24)
  if context.BuildLabel then context.BuildLabel.Text=classic and context.BuildShort or context.BuildText end
]====]},
{At=3009824,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.30",BuildText=_G.TheBestTools.Build,
]====]},
{At=3013760,Old=[====[]====],New=[====[		buildLabel.TextColor3=theme.textDim
]====]},
{At=3017391,Old=[====[]====],New=[====[			_G.TheBestTools.Log("notice",tostring(title)..": "..tostring(text))
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  assert(source:sub(start,start+#edit.Old-1)==edit.Old,"TheBest shuffle patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+#edit.Old
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyToolsHealthPatch(main)
local function applyEnvironmentHealthPatch(source)
 assert(#source==3044443,"TheBest shuffle patch: unexpected source size")
 local edits={{At=44563,Old=[====[]====],New=[====[	clockTimeEnabled = true,
	antiVampBurnEnabled = false,
	blueWaterEnabled = false,
	keybindNotificationsEnabled = true,
]====]},
{At=62629,Old=[====[ local runtime={Build="v016.30 · 24.11.2026",Measuring=false,Stopped=false,JournalVersion=0}
]====],New=[====[ local runtime={Build="v016.31 · 24.11.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=63751,Old=[====[    table.insert(lines,string.format("%s [%s] %s%s",e.time,e.kind,e.text,e.count>1 and " ×"..e.count or ""))
]====],New=[====[    table.insert(lines,string.format("%s [%s] %s%s",e.time,runtime.Translate(({roll="Stand Rolls",sale="Sales",error="Errors",skin="Skin Library",notice="Notifications",system="System"})[e.kind] or e.kind),runtime.Translate(e.kind=="system" and e.text:gsub("^Запущена сборка ","Loaded build ") or e.text),e.count>1 and " ×"..e.count or ""))
]====]},
{At=65302,Old=[====[  local text={"Обработчики: мс/с · вызовов/с · пик, мс"}
  for _,row in ipairs(rows) do table.insert(text,string.format("%s: %.2f · %.0f · %.2f",row.Name,row.Time,row.Count,row.Peak)) end
  if #rows==0 then table.insert(text,"Ожидание измерений активных функций…") end
]====],New=[====[  local text={runtime.Translate("Handlers: ms/s · calls/s · peak, ms")}
  for _,row in ipairs(rows) do table.insert(text,string.format("%s: %.2f · %.0f · %.2f",runtime.Translate(row.Name),row.Time,row.Count,row.Peak)) end
  if #rows==0 then table.insert(text,runtime.Translate("Waiting for active handler measurements...")) end
]====]},
{At=65912,Old=[====[    keys[key]=keys[key] or {};table.insert(keys[key],labels and labels[action] or action)
]====],New=[====[    keys[key]=keys[key] or {};table.insert(keys[key],runtime.Translate(labels and labels[action] or action))
]====]},
{At=66181,Old=[====[  return #lines==0 and "Совпадений клавиш нет." or "Совпадают бинды:\n"..table.concat(lines,"\n"),#lines
]====],New=[====[  return #lines==0 and runtime.Translate("No keybind conflicts.") or runtime.Translate("Conflicting keybinds:").."\n"..table.concat(lines,"\n"),#lines
]====]},
{At=68370,Old=[====[]====],New=[====[  local gameHealth=character and character:FindFirstChild("Health")
  if gameHealth and (gameHealth:IsA("DoubleConstrainedValue") or gameHealth:IsA("IntConstrainedValue")) then
   local current,maximum=number(gameHealth.Value),number(gameHealth.MaxValue)
   if maximum and (maximum<=0 or (current and maximum<current)) then maximum=nil end
   return current,maximum
  end
]====]},
{At=68903,Old=[====[  if health==nil and humanoid then health=number(humanoid.Health) end
]====],New=[====[  if health==nil and humanoid and not deps.RequireGameHealth then health=number(humanoid.Health) end
]====]},
{At=69277,Old=[====[)({Clock=os.clock,Living=function()return workspace:FindFirstChild("Living")end})
]====],New=[====[)({Clock=os.clock,RequireGameHealth=true,Living=function()return workspace:FindFirstChild("Living")end})
]====]},
{At=69849,Old=[====[ tools.Log("system","Запущена сборка "..tools.Build)
]====],New=[====[ tools.Log("system","Loaded build "..tools.Build)
]====]},
{At=69954,Old=[====[]====],New=[====[do
 if type(_G.TheBestClockCleanup)=="function" then pcall(_G.TheBestClockCleanup) end
 local lighting=game:GetService("Lighting")
 local night=(function(previous,deps)
 if type(previous)=="table" and previous.Version==1 then return previous end
 local state={Version=1,Enabled=false,Installed=false,ReportedHour=0}
 function state.SetEnabled(value)
  if not value then state.Enabled=false;return true end
  if not state.Installed then
   if type(deps.Hook)~="function" or type(deps.CheckCaller)~="function" then
    return false,"This executor does not support separate game and visual time."
   end
   local original
   local function index(object,key)
    if state.Enabled and object==deps.Lighting and not deps.CheckCaller() then
     if key=="ClockTime" then return state.ReportedHour end
     if key=="TimeOfDay" then return "00:00:00" end
    end
    return original(object,key)
   end
   local ok,result=pcall(deps.Hook,deps.Game,"__index",deps.Closure(index))
   if not ok or type(result)~="function" then return false,"Could not install separate night-time reads." end
   original=result;state.Installed=true
  end
  state.ReportedHour=0;state.Enabled=true
  return true
 end
 function state.Refresh() state.ReportedHour=0 end
 return state
end
)(rawget(_G,"TheBestNightClockReadRuntime"),{
  Game=game,Lighting=lighting,Hook=hookmetamethod,CheckCaller=checkcaller,Closure=type(newcclosure)=="function" and newcclosure or function(callback)return callback end,
 })
 _G.TheBestNightClockReadRuntime=night
 local runtime=(function(deps)
 local stopped,controlled=false,false
 local original=deps.Lighting.ClockTime
 local nextNight=0
 local lastCharacter
 local runtime={LastError=nil}
 local function number(value)return type(value)=="number" and value==value and math.abs(value)<math.huge and value%24 or nil end
 local function serverTime()
  local source=deps.ServerClock()
  return source and number(source.Value) or nil
 end
 local function update(force)
  if stopped then return end
  local config=deps.Config()
  local desired
  if config.clockTimeEnabled then
   desired=config.xenonAlwaysNight and 0 or (config.xenonAlwaysDay and 12 or number(config.clocktime))
   desired=desired or 12
  elseif deps.Night.Enabled then
   desired=serverTime()
  elseif force or controlled then desired=serverTime() or original end
  if desired~=nil and deps.Lighting.ClockTime~=desired then deps.Lighting.ClockTime=desired end
  controlled=config.clockTimeEnabled==true or deps.Night.Enabled
 end
 function runtime.SetClockEnabled(value)
  local config=deps.Config();config.clockTimeEnabled=value==true
  if not value then config.xenonAlwaysNight=false;config.xenonAlwaysDay=false end
  if runtime.OnClockChanged then runtime.OnClockChanged(config.clockTimeEnabled) end
  update(true)
 end
 function runtime.SetAntiBurn(value)
  local config=deps.Config()
  local ok,reason=deps.Night.SetEnabled(value==true)
  config.antiVampBurnEnabled=ok and value==true
  runtime.LastError=not ok and reason or nil
  lastCharacter=nil;nextNight=0
  runtime.Step()
  update(true)
  return ok,reason
 end
 function runtime.Step()
  if stopped then return end
  local now=deps.Clock()
  if deps.Night.Enabled and now>=nextNight then
   nextNight=now+5;deps.Night.Refresh()
   local character=deps.Character()
   if character and character~=lastCharacter then
    lastCharacter=character
    pcall(deps.ClearBurn,character)
   end
  end
  update(false)
 end
 function runtime.Cleanup()
  if stopped then return end
  stopped=true;runtime.OnClockChanged=nil;deps.Night.SetEnabled(false)
  deps.Lighting.ClockTime=serverTime() or original
 end
 runtime.SetAntiBurn(deps.Config().antiVampBurnEnabled==true)
 return runtime
end
)({Lighting=lighting,Night=night,Clock=os.clock,Config=function()return _G.Config end,
  ServerClock=function()return game:GetService("ReplicatedStorage"):FindFirstChild("ClockTime")end,
  Character=function()return game:GetService("Players").LocalPlayer.Character end,
  ClearBurn=function(character)
   local remote=character:FindFirstChild("RemoteEvent")
   if remote and remote:IsA("RemoteEvent") then remote:FireServer("VampireBurnOff") end
  end,
 })
 _G.TheBestClock=runtime
 _G.TheBestClockCleanup=function()
  runtime.Cleanup()
  if _G.TheBestClock==runtime then _G.TheBestClock=nil;_G.TheBestClockCleanup=nil end
 end
end
]====]},
{At=116397,Old=[====[		RunService:BindToRenderStep("DrawingESP_Update", Enum.RenderPriority.Camera.Value + 1, _G.TheBestTools.Wrap("ESP игроков",updateEsp))
]====],New=[====[		RunService:BindToRenderStep("DrawingESP_Update", Enum.RenderPriority.Camera.Value + 1, _G.TheBestTools.Wrap("Player ESP",updateEsp))
]====]},
{At=149232,Old=[====[]====],New=[====[do
 if type(_G.TheBestWaterCleanup)=="function" then pcall(_G.TheBestWaterCleanup) end
 local runtime=(function(deps)
 local records=setmetatable({},{__mode="k"})
 local stopped,nextScan=false,0
 local function capture(ocean)
  local record=records[ocean]
  if record then return record end
  record={Color=ocean.Color,Blue=false,OldTexture=false}
  records[ocean]=record
  record.Connection=ocean:GetPropertyChangedSignal("Color"):Connect(function()
   if stopped or not ocean.Parent or ocean.Color==record.AppliedColor then return end
   record.Color=ocean.Color
   if record.Blue then record.AppliedColor=deps.Blue;ocean.Color=deps.Blue end
  end)
  return record
 end
 local function blue(ocean,record,enabled)
  if enabled then
   record.Blue=true;record.AppliedColor=deps.Blue
   if ocean.Color~=deps.Blue then ocean.Color=deps.Blue end
  elseif record.Blue then
   record.Blue=false;record.AppliedColor=nil;ocean.Color=record.Color
  end
 end
 local function texture(ocean,record,enabled)
  if enabled and not record.OldTexture then
   local original=ocean:FindFirstChild("WaterTextMaterial")
   if original then
    local saved=original:Clone()
    if not saved then return end
    record.Texture=saved;original:Destroy()
   end
   record.OldTexture=true
  elseif not enabled and record.OldTexture then
   if record.Texture and not ocean:FindFirstChild("WaterTextMaterial") then record.Texture.Parent=ocean;record.Texture=nil end
   record.OldTexture=false
  end
 end
 local runtime={}
 function runtime.Apply()
  if stopped then return end
  local ocean=deps.Ocean()
  if not ocean or not ocean:IsA("BasePart") then return end
  local record=capture(ocean)
  local config=deps.Config()
  blue(ocean,record,config.blueWaterEnabled==true)
  texture(ocean,record,config.OldWaterTexture==true)
 end
 function runtime.Step()
  if stopped or deps.Clock()<nextScan then return end
  nextScan=deps.Clock()+1
  local config=deps.Config()
  if config.blueWaterEnabled or config.OldWaterTexture then runtime.Apply() end
 end
 function runtime.Cleanup()
  if stopped then return end
  stopped=true
  for ocean,record in pairs(records) do
   record.Connection:Disconnect()
   if ocean.Parent then blue(ocean,record,false);texture(ocean,record,false) end
   if record.Texture then record.Texture:Destroy() end
  end
  table.clear(records)
 end
 runtime.Apply()
 return runtime
end
)({Ocean=getOcean,Config=function()return _G.Config end,Clock=os.clock,Blue=BrickColor.new("Royal blue").Color})
 _G.TheBestWater=runtime
 _G.TheBestWaterCleanup=function()
  runtime.Cleanup()
  if _G.TheBestWater==runtime then _G.TheBestWater=nil;_G.TheBestWaterCleanup=nil end
 end
end

]====]},
{At=206486,Old=[====[]====],New=[====[  local ownedBindState=function(action)
   if action=="aimbot" then return _G.Config.enableAimbot==true and holdingAimbot end
   if action=="speedhack" then return speedhackState.IsRunning() end
   if action=="fly" then return flyActive end
   if action=="standPilot" then if _G.Config.pilotMode=="Stand Only" then return nil end;return standPilotActive end
   local field=({esp="mhud",autoParry="autoParryEnabled",invisibility="invisibilityEnabled",classicPilot="classicPilotEnabled"})[action]
   if field then return _G.Config[field]==true end
  end
  _G.TheBestGetBindState=ownedBindState
]====]},
{At=209959,Old=[====[]====],New=[====[			if _G.TheBestGetBindState==ownedBindState then _G.TheBestGetBindState=nil end
]====]},
{At=211206,Old=[====[]====],New=[====[["Handlers: ms/s · calls/s · peak, ms"]="Обработчики: мс/с · вызовов/с · пик, мс",
["Waiting for active handler measurements..."]="Ожидание измерений активных функций…",
["No keybind conflicts."]="Совпадений клавиш нет.",
["Conflicting keybinds:"]="Совпадают бинды:",
["Player ESP"]="ESP игроков",
["Skin Auras"]="Ауры скинов",
["Menu Effects"]="Эффекты меню",
["Item ESP"]="ESP предметов",
["Menu Background"]="Фон меню",
["Lighting and Effects"]="Освещение и эффекты",
["Measuring active handlers..."]="Измерение активных обработчиков…",
["Local handlers are measured while this section is open."]="Измеряются локальные обработчики, пока открыт этот раздел.",
["Session Journal"]="Журнал сессии",
["Stand Rolls"]="Стенды и скины",
["Sales"]="Продажи",
["Errors"]="Ошибки",
["Skin Library"]="Библиотека скинов",
["Notifications"]="Уведомления",
["System"]="Система",
["All"]="Все",
["Show"]="Показывать",
["No events yet."]="Событий пока нет.",
["Events:"]="Событий:",
["newest first"]="последние сверху",
["Refresh Journal"]="Обновить журнал",
["Clear Journal"]="Очистить журнал",
["Enable Clock Time"]="Изменять время суток",
["Anti Vamp Burn"]="Защита вампира от солнца",
["Blue Water"]="Синяя вода",
["Game time flows normally when Clock Time is off."]="Когда изменение времени выключено, используется текущее время игры.",
["Anti Vamp Burn keeps game clock reads at midnight; visible time stays separate."]="Проверки игры видят полночь; видимое время настраивается отдельно.",
["This executor does not support separate game and visual time."]="Этот исполнитель не поддерживает раздельное игровое и видимое время.",
["Could not install separate night-time reads."]="Не удалось включить ночное время для проверок игры.",
["A profile is already loading."]="Профиль уже загружается.",
["boot.lua was not found."]="Не найден boot.lua.",
["Could not stop the current menu."]="Не удалось остановить текущее меню.",
["Could not write settings."]="Не удалось записать настройки.",
["Profile loading failed. See the v016 log."]="Ошибка загрузки профиля. См. журнал v016.",
["Could not back up profiles."]="Не удалось сохранить резервную копию профилей.",
["Could not write profiles."]="Не удалось записать профили.",
["The profiles file is damaged."]="Файл профилей повреждён.",
["Enter a profile name."]="Введи название профиля.",
["Could not save current settings."]="Не удалось сохранить текущие настройки.",
["Select a profile."]="Выбери профиль.",
["The profile contains invalid settings."]="Профиль содержит некорректные настройки.",
["Files are unavailable."]="Файлы недоступны.",
["Profile saved."]="Профиль сохранён.",
["Applying profile..."]="Применяю профиль…",
["Profile deleted."]="Профиль удалён.",
["Initial settings"]="Исходные настройки",
["Unlimited"]="Без ограничения",
[" Hz"]=" Гц",
[" ms"]=" мс",
[" KB/s"]=" КБ/с",
["Keybind Notifications"]="Уведомления биндов",
["Pressed"]="Нажата",
["Fly"]="Полёт",
["Speedhack"]="Ускорение",
["Menu"]="Меню",
["Select Target"]="Выбор цели",
["Stand Pilot"]="Управление стендом",
["Invisibility"]="Невидимость",
["Classic Pilot"]="Классическое управление",
["TP To Target"]="Телепорт к цели",
["TP To Dio OH"]="Телепорт к Dio OH",
["Safe Zone"]="Безопасная зона",
["FPS: %.0f | Frame: %.1f ms\nNetwork ping: %s | Data ping: %s\nSend: %s | Receive: %s\nESP: %s | Adaptive load reduction: %s"]="FPS: %.0f | Кадр: %.1f мс\nСетевой пинг: %s | Пинг данных: %s\nОтправка: %s | Приём: %s\nESP: %s | Адаптивное снижение нагрузки: %s",
]====]},
{At=300834,Old=[====[]====],New=[====[ {"Loaded build ","Запущена сборка "},
]====]},
{At=304530,Old=[====[]====],New=[====[					if text=="Исходные настройки" then text="Initial settings" end
]====]},
{At=307714,Old=[====[]====],New=[====[			_G.TheBestTools.Translate=Library.Localization.Translate
]====]},
{At=331724,Old=[====[			local backgroundAnimationConnection = RunService.RenderStepped:Connect(_G.TheBestTools.Wrap("Фон меню",function(deltaTime)
]====],New=[====[			local backgroundAnimationConnection = RunService.RenderStepped:Connect(_G.TheBestTools.Wrap("Menu Background",function(deltaTime)
]====]},
{At=411079,Old=[====[]====],New=[====[					_G.TheBestKeybindCaptureEndedAt=os.clock()
]====]},
{At=527230,Old=[====[]====],New=[====[					_G.Config.clockTimeEnabled=true
					if _G.TheBestClock then _G.TheBestClock.SetClockEnabled(true) end
]====]},
{At=527435,Old=[====[]====],New=[====[					_G.Config.clockTimeEnabled=true
					if _G.TheBestClock then _G.TheBestClock.SetClockEnabled(true) end
]====]},
{At=577729,Old=[====[				_G.TheBestTools.Run("ESP предметов",updateItemEspDistances)
]====],New=[====[				_G.TheBestTools.Run("Item ESP",updateItemEspDistances)
]====]},
{At=577909,Old=[====[				if not lightingGuard then
]====],New=[====[				if _G.Config.clockTimeEnabled and not lightingGuard then
]====]},
{At=749189,Old=[====[		 local profileStatus=Library:CreateStatusLabel(section,"Измерение активных обработчиков…")
]====],New=[====[		 local profileStatus=Library:CreateStatusLabel(section,"Measuring active handlers...")
]====]},
{At=749362,Old=[====[		 Library:CreateStatusLabel(section,"Измеряются локальные обработчики, пока открыт этот раздел.")
]====],New=[====[		 Library:CreateStatusLabel(section,"Local handlers are measured while this section is open.")
		 Library.Localization.Register(function()profileStatus.SetText(_G.TheBestTools.ProfileText())end)
]====]},
{At=749669,Old=[====[		   local function metric(value,unit)return value and string.format("%.0f%s",value,unit) or "--"end
		   status.SetText(string.format("FPS: %.0f | Frame: %.1f ms\nNetwork ping: %s | Data ping: %s\nSend: %s | Receive: %s\nESP: %s | Adaptive load reduction: %s",
		    data.FPS,data.FrameMs,metric(data.NetworkPing," ms"),metric(data.DataPing," ms"),metric(data.Send," KB/s"),metric(data.Receive," KB/s"),data.EspRate==0 and "Unlimited" or tostring(data.EspRate).." Hz",data.Pressure and "ON" or "OFF"))
]====],New=[====[		   local function metric(value,unit)return value and string.format("%.0f%s",value,Library.Localization.Translate(unit)) or "--"end
		   status.SetText(string.format(Library.Localization.Translate("FPS: %.0f | Frame: %.1f ms\nNetwork ping: %s | Data ping: %s\nSend: %s | Receive: %s\nESP: %s | Adaptive load reduction: %s"),
		    data.FPS,data.FrameMs,metric(data.NetworkPing," ms"),metric(data.DataPing," ms"),metric(data.Send," KB/s"),metric(data.Receive," KB/s"),data.EspRate==0 and Library.Localization.Translate("Unlimited") or tostring(data.EspRate)..Library.Localization.Translate(" Hz"),data.Pressure and "ON" or "OFF"))
]====]},
{At=750574,Old=[====[ local section=Library:CreateFunctionTab(tab_misc,"Журнал сессии")
 local kinds={all="Все",roll="Стенды и скины",sale="Продажи",error="Ошибки",skin="Библиотека скинов",notice="Уведомления",system="Система"}
]====],New=[====[ local section=Library:CreateFunctionTab(tab_misc,"Session Journal")
 local kinds={all="All",roll="Stand Rolls",sale="Sales",error="Errors",skin="Skin Library",notice="Notifications",system="System"}
]====]},
{At=751836,Old=[====[  text.Text=count>0 and value or "Событий пока нет."
  status.SetText("Событий: "..count.." · последние сверху")
]====],New=[====[  text.Text=count>0 and value or Library.Localization.Translate("No events yet.")
  status.SetText(string.format("%s %d · %s",Library.Localization.Translate("Events:"),count,Library.Localization.Translate("newest first")))
]====]},
{At=751991,Old=[====[ Library:CreateDropdown(section,"Показывать",{"Все","Стенды и скины","Продажи","Ошибки","Библиотека скинов","Уведомления","Система"},"Все",false,function(value)
]====],New=[====[ Library:CreateDropdown(section,"Show",{"All","Stand Rolls","Sales","Errors","Skin Library","Notifications","System"},"All",false,function(value)
]====]},
{At=752324,Old=[====[ Library:CreateButton(section,"Обновить журнал",refresh)
 Library:CreateButton(section,"Очистить журнал",function() tools.ClearJournal();refresh() end)
]====],New=[====[ Library:CreateButton(section,"Refresh Journal",refresh)
 Library:CreateButton(section,"Clear Journal",function() tools.ClearJournal();refresh() end)
]====]},
{At=752603,Old=[====[]====],New=[====[ Library.Localization.Register(function()lastKind=nil;refresh()end)
]====]},
{At=752841,Old=[====[ registerThemeListener(function(theme) pane.BackgroundColor3=theme.dropdownBg;text.TextColor3=theme.text;pane.ScrollBarImageColor3=theme.accent end)
]====],New=[====[ registerThemeListener(function(theme)pane.BackgroundColor3=theme.dropdownBg;text.TextColor3=theme.text;pane.ScrollBarImageColor3=theme.accent end)
]====]},
{At=826424,Old=[====[]====],New=[====[		do
   local control=Library:CreateToggle(visualsSection,"Enable Clock Time",_G.Config.clockTimeEnabled,function(value)
    _G.TheBestClock.SetClockEnabled(value);SaveConfig()
   end)
   _G.TheBestClock.OnClockChanged=function(value)control.SetState(value,false)end
   Library:CreateStatusLabel(visualsSection,"Game time flows normally when Clock Time is off.")
   local status=Library:CreateStatusLabel(visualsSection,"Anti Vamp Burn keeps game clock reads at midnight; visible time stays separate.")
   status.Frame.Size=UDim2.new(1,0,0,40)
   local antiControl
   antiControl=Library:CreateToggle(visualsSection,"Anti Vamp Burn",_G.Config.antiVampBurnEnabled,function(value)
    local ok,reason=_G.TheBestClock.SetAntiBurn(value)
    status.SetText(reason or "Anti Vamp Burn keeps game clock reads at midnight; visible time stays separate.")
    if not ok and antiControl then antiControl.SetState(false,false) end
    SaveConfig()
   end)
   antiControl.SetState(_G.Config.antiVampBurnEnabled,false)
  end
]====]},
{At=826548,Old=[====[]====],New=[====[			if _G.TheBestClock then _G.TheBestClock.Step() end
]====]},
{At=827957,Old=[====[		Library:CreateToggle(visualsSection, "Old Water Texture", _G.Config.OldWaterTexture, function(val)
			_G.Config.OldWaterTexture = val
			local succ, err = pcall(function()
				local ocean = getOcean()
				if not ocean then
					return
				end
				local hasTexture = ocean:FindFirstChild("WaterTextMaterial") ~= nil
				if val then
					ocean.BrickColor = BrickColor.new("Bright blue")
					if hasTexture then
						ocean:FindFirstChild("WaterTextMaterial"):Destroy()
					end
				else
					ocean.BrickColor = BrickColor.new("Royal blue")
					if not hasTexture then
						createWaterTexture()
					end
				end
			end)
			if not succ then
				warn("[OLD WATER TEXTURE] " .. err)
			end
			SaveConfig()
		end)
]====],New=[====[  Library:CreateToggle(visualsSection,"Blue Water",_G.Config.blueWaterEnabled,function(value)
   _G.Config.blueWaterEnabled=value==true;_G.TheBestWater.Apply();SaveConfig()
  end)
  Library:CreateToggle(visualsSection,"Old Water Texture",_G.Config.OldWaterTexture,function(value)
   _G.Config.OldWaterTexture=value==true;_G.TheBestWater.Apply();SaveConfig()
  end)
]====]},
{At=1032200,Old=[====[		_G.miscVisualConn = RunService.RenderStepped:Connect(_G.TheBestTools.Wrap("Освещение и эффекты",function(deltaTime)
			local clock=tonumber(_G.Config.clocktime) or 12
			if clock~=clock or math.abs(clock)==math.huge then clock=12 end
			clock=_G.Config.xenonAlwaysNight and 0 or (_G.Config.xenonAlwaysDay and 12 or clock%24)
			if Lighting.ClockTime~=clock then Lighting.ClockTime=clock end
]====],New=[====[		_G.miscVisualConn = RunService.RenderStepped:Connect(_G.TheBestTools.Wrap("Lighting and Effects",function(deltaTime)
			if _G.TheBestClock then _G.TheBestClock.Step() end
]====]},
{At=1033037,Old=[====[]====],New=[====[			if _G.TheBestWater then _G.TheBestWater.Step() end
]====]},
{At=1051909,Old=[====[]====],New=[====[                Library.Localization.Register(Library.RefreshKeybindWarnings)
                Library:CreateToggle(keybindSection,"Keybind Notifications",_G.Config.keybindNotificationsEnabled,function(value)
                 _G.Config.keybindNotificationsEnabled=value==true;SaveConfig()
                end)
]====]},
{At=1053757,Old=[====[		assert(not _G.TheBestProfileLoadInProgress, "Профиль уже загружается.")
		local bootSource = assert(read("thebest/runtime-v016/boot.lua"), "Не найден boot.lua.")
]====],New=[====[		assert(not _G.TheBestProfileLoadInProgress, "A profile is already loading.")
		local bootSource = assert(read("thebest/runtime-v016/boot.lua"), "boot.lua was not found.")
]====]},
{At=1054387,Old=[====[			assert(type(shutdown) == "function" and shutdown(), "Не удалось остановить текущее меню.")
]====],New=[====[			assert(type(shutdown) == "function" and shutdown(), "Could not stop the current menu.")
]====]},
{At=1054589,Old=[====[			assert(read(CONFIG_FILE) == configRaw and read(KEYBINDS_FILE) == keybindsRaw, "Не удалось записать настройки.")
]====],New=[====[			assert(read(CONFIG_FILE) == configRaw and read(KEYBINDS_FILE) == keybindsRaw, "Could not write settings.")
]====]},
{At=1054785,Old=[====[			assert(not diagnostics or diagnostics.Status == "startup finished", "Ошибка загрузки профиля. См. журнал v016.")
]====],New=[====[			assert(not diagnostics or diagnostics.Status == "startup finished", "Profile loading failed. See the v016 log.")
]====]},
{At=1056422,Old=[====[			return false, "Не удалось сохранить резервную копию профилей."
]====],New=[====[			return false, "Could not back up profiles."
]====]},
{At=1056625,Old=[====[			return false, "Не удалось записать профили."
]====],New=[====[			return false, "Could not write profiles."
]====]},
{At=1056940,Old=[====[			loadError = "Файл профилей повреждён."
]====],New=[====[			loadError = "The profiles file is damaged."
]====]},
{At=1057311,Old=[====[		if name == "" then return false, "Введи название профиля." end
]====],New=[====[		if name == "" then return false, "Enter a profile name." end
]====]},
{At=1057550,Old=[====[		if not ok then return false, "Не удалось сохранить текущие настройки." end
]====],New=[====[		if not ok then return false, "Could not save current settings." end
]====]},
{At=1057849,Old=[====[		if not profiles[name] then return false, "Выбери профиль." end
]====],New=[====[		if not profiles[name] then return false, "Select a profile." end
]====]},
{At=1058094,Old=[====[		if not snapshot then return false, "Выбери профиль." end
]====],New=[====[		if not snapshot then return false, "Select a profile." end
]====]},
{At=1058220,Old=[====[		if not ok or not accepted then return false, "Профиль содержит некорректные настройки." end
]====],New=[====[		if not ok or not accepted then return false, "The profile contains invalid settings." end
]====]},
{At=1058569,Old=[====[		local ok, reason = api.Save("Исходные настройки")
]====],New=[====[		local ok, reason = api.Save("Initial settings")
]====]},
{At=1058781,Old=[====[			assert(type(writefile) == "function", "Файлы недоступны.")
]====],New=[====[			assert(type(writefile) == "function", "Files are unavailable.")
]====]},
{At=1060096,Old=[====[		status.SetText(ok and "Профиль сохранён." or reason)
]====],New=[====[		status.SetText(ok and "Profile saved." or reason)
]====]},
{At=1060237,Old=[====[		status.SetText("Применяю профиль…")
]====],New=[====[		status.SetText("Applying profile...")
]====]},
{At=1060646,Old=[====[		status.SetText(ok and "Профиль удалён." or reason)
]====],New=[====[		status.SetText(ok and "Profile deleted." or reason)
]====]},
{At=2291663,Old=[====[		local auraConnection=game:GetService("RunService").Heartbeat:Connect(_G.TheBestTools.Wrap("Ауры скинов",updateSkinAura))
]====],New=[====[		local auraConnection=game:GetService("RunService").Heartbeat:Connect(_G.TheBestTools.Wrap("Skin Auras",updateSkinAura))
]====]},
{At=2861792,Old=[====[do
 local tools=_G.TheBestTools
 local section=Library:CreateFunctionTab(tab_misc,"Локальные скины")
 local rows,selected,previewFile,previewBusy={},nil,nil,false
 local generation=0
 local store,dropdown,nameInput,standDropdown
 local status=Library:CreateStatusLabel(section,"Выбери сохранённый скин. Предпросмотр не меняет персонажа.")
 status.Frame.Size=UDim2.new(1,0,0,40)
 local preview=Instance.new("ViewportFrame")
 preview.Name="CapturedSkinPreview";preview.Size=UDim2.new(1,0,0,220)
 preview.BackgroundColor3=T.dropdownBg;preview.BorderSizePixel=0
 preview.Ambient=Color3.fromRGB(195,195,210);preview.LightColor=Color3.fromRGB(255,244,225)
 local world=Instance.new("WorldModel");world.Parent=preview
 local camera=Instance.new("Camera");camera.FieldOfView=32;camera.Parent=preview;preview.CurrentCamera=camera
 local function clearPreview()
  generation+=1;previewFile=nil;world:ClearAllChildren()
 end
 local function rebuild(index)
  local entries,groups={},{}
  local info=_G.TheBestCapturedSkinInfo
  for file in pairs(info) do if store.File({file=file}) then info[file]=nil end end
  for _,entry in ipairs(_G.TheBestStandCatalogEntries or {}) do
   local copy={Name=entry.Name,Skins={}}
   for _,skin in ipairs(entry.Skins or {}) do
    local file=type(skin)=="table" and skin.Value or skin
    if not store.File({file=file}) then table.insert(copy.Skins,skin) end
   end
   groups[entry.Name]=copy;table.insert(entries,copy)
  end
  local count=0
  for _,record in ipairs(index.entries) do
   local file=store.File(record)
   if file and type(record.name)=="string" and type(record.stand)=="string" and _G.TheBestCatalogIsAvailableFile(file) then
    local group=groups[record.stand]
    if not group then group={Name=record.stand,Skins={"None"}};groups[record.stand]=group;table.insert(entries,group) end
    table.insert(group.Skins,{Name=record.name.." [Local]",Value=file})
    info[file]={file=file,name=record.name,stand=record.stand};count+=1
   end
  end
  _G.TheBestStandCatalogEntries=entries;_G.TheBestCapturedSkinCount=count
  local visible={}
  for _,entry in ipairs(entries) do if #entry.Skins>1 then table.insert(visible,entry) end end
  if standCards then standCards.SetItems(visible) end
 end
 store=(function(deps)
 local function fileOf(record)
  local file=type(record)=="table" and type(record.file)=="string" and record.file:gsub("\\","/"):gsub("^ssoc_skins/","")
  return file and file:match("^captured%-[%w%-]+%.ssoc$") and file or nil
 end
 local function read()
  local raw=deps.Read()
  if not raw then return {schema=1,entries={}},nil end
  local index=deps.Decode(raw)
  assert(type(index)=="table" and index.schema==1 and type(index.entries)=="table","Каталог скинов повреждён.")
  return index,raw
 end
 local function key(text) return tostring(text or ""):lower():gsub("%s+","") end
 local api={File=fileOf}
 function api.List()
  local ok,index=pcall(read)
  if not ok then return {},tostring(index) end
  local rows={}
  for n,record in ipairs(index.entries) do
   if fileOf(record) and type(record.name)=="string" and type(record.stand)=="string" then
    table.insert(rows,{Index=n,File=fileOf(record),Name=record.name,Stand=record.stand,
     Label=tostring(n)..". "..record.name.." — "..record.stand})
   end
  end
  return rows
 end
 function api.Change(row,name,stand,remove)
  local ok,result=pcall(function()
   assert(type(row)=="table","Выбери локальный скин.")
   local index,raw=read()
   local record=index.entries[row.Index]
   assert(fileOf(record)==row.File and record.name==row.Name and record.stand==row.Stand,"Каталог изменился. Обнови список.")
   if remove then table.remove(index.entries,row.Index)
   else
    name=type(name)=="string" and name:match("^%s*(.-)%s*$") or ""
    stand=type(stand)=="string" and stand:match("^%s*(.-)%s*$") or ""
    assert(#name>0 and #name<=160 and not name:find("[%c]"),"Введи название скина.")
    assert(#stand>0 and #stand<=120 and not stand:find("[%c]"),"Выбери стенд.")
    for i,other in ipairs(index.entries) do
     assert(i==row.Index or type(other)~="table" or key(other.stand)~=key(stand) or key(other.name)~=key(name),"В этой категории уже есть скин с таким названием.")
    end
    record.name,record.stand=name,stand
   end
   local nextRaw=deps.Encode(index)
   if raw then deps.Backup(raw) end
   local written,why=pcall(function()deps.Write(nextRaw);assert(deps.Read()==nextRaw,"Запись каталога не подтверждена.")end)
   if not written then
    if raw then pcall(deps.Write,raw) end
    error(why,0)
   end
   return index
  end)
  if not ok then return false,tostring(result) end
  local refreshed,why=pcall(deps.Changed,result,row,remove)
  return true,not refreshed and ("Сохранено. Обновление меню не завершено: "..tostring(why)) or nil
 end
 return api
end
)({
  Read=function() local p="thebest/captured-skins/index.json";return isfile(p) and readfile(p) or nil end,
  Decode=function(raw)return HttpService:JSONDecode(raw)end,Encode=function(value)return HttpService:JSONEncode(value)end,
  Backup=function(raw)
   local p="thebest/captured-skins/index.json.backup";writefile(p,raw);assert(readfile(p)==raw,"Не удалось сохранить резервную копию.")
  end,
  Write=function(raw)writefile("thebest/captured-skins/index.json",raw)end,
  Changed=function(index,row,removed)
   if removed then
    for name,file in pairs(_G.skinChanger_stands) do if file==row.File then _G.skinChanger_stands[name]="" end end
    if _G.Config.playerStandOutfitSkin==row.File then disablePlayerOutfit() end
    SaveSkinDB();SaveConfig()
    if type(_G.TheBestClearSelectedSkinAura)=="function" then _G.TheBestClearSelectedSkinAura() end
    if type(_G.TheBestApplyStandSkinFromMorph)=="function" and getStandMorph2() then _G.TheBestApplyStandSkinFromMorph(getStandMorph2()) end
   end
   rebuild(index)
   tools.Log("skin",(removed and "Убрано из библиотеки: " or "Обновлено: ")..row.Name.." / "..row.Stand)
  end,
 })
 local labels={}
 local function refresh()
  local wanted=selected and selected.File
  clearPreview();selected=nil
  local why;rows,why=store.List();table.clear(labels)
  local nextLabel
  for _,row in ipairs(rows) do table.insert(labels,row.Label) end
  for _,row in ipairs(rows) do if row.File==wanted then nextLabel=row.Label;break end end
  if #labels==0 then labels[1]="None" end
  if dropdown then dropdown.Update(labels);dropdown.SetValue(nextLabel or labels[1]) end
  if why then status.SetText(why) end
 end
 refresh()
 dropdown=Library:CreateDropdown(section,"Сохранённый скин",labels,"None",false,function(label)
  clearPreview();selected=nil
  for _,row in ipairs(rows) do if row.Label==label then selected=row;break end end
  if selected and nameInput and standDropdown then
   nameInput.SetValue(selected.Name);standDropdown.SetValue(selected.Stand)
   status.SetText(selected.Name.." / "..selected.Stand)
  end
 end)
 nameInput=Library:CreateTextInput(section,"Название скина","","Новое название")
 local standNames={};for _,entry in ipairs(_G.TheBestStandCatalogEntries or {}) do table.insert(standNames,entry.Name) end;table.sort(standNames)
 standDropdown=Library:CreateDropdown(section,"Категория стенда",standNames,standNames[1],false,function()end)
 dropdown.SetValue(labels[1])
 Library:CreateButton(section,"Обновить список",refresh)
 Library:CreateButton(section,"Сохранить название и категорию",function()
  local ok,why=store.Change(selected,nameInput.GetValue(),standDropdown.GetValue(),false)
  if ok then refresh();status.SetText(why or "Сохранено. Каталог обновлён.") else status.SetText(why) end
 end)
 Library:CreateButton(section,"Предпросмотр скина",function()
  if previewBusy then status.SetText("Предпросмотр ещё загружается…");return end
  if not selected then status.SetText("Выбери локальный скин.");return end
  clearPreview();local token,row=generation,selected;previewBusy=true
  status.SetText("Подготовка предпросмотра…")
  task.spawn(function()
   local model
   local ok,why=pcall(function()
    local template=findBaseStandTemplate(row.Stand)
    assert(template,"Базовая модель стенда не найдена.")
    model=template:Clone();assert(model,"Не удалось скопировать базовую модель.")
    for _,object in ipairs(model:GetDescendants()) do
     if object:IsA("BaseScript") or object:IsA("ModuleScript") then object:Destroy() end
    end
    assert(LoadModel(row.File,row.Stand,model,true)~=false,"Не удалось построить модель скина.")
    for _,object in ipairs(model:GetDescendants()) do
     if object:IsA("BasePart") then object.Anchored=true;object.CanCollide=false;object.CanTouch=false;object.CanQuery=false end
    end
    assert(token==generation and preview.Parent,"Предпросмотр отменён.")
    model.Parent=world
    local box,size=model:GetBoundingBox();local distance=math.max(size.X,size.Y,size.Z,1)*1.9
    camera.CFrame=CFrame.lookAt(box.Position+Vector3.new(distance*.28,size.Y*.08,-distance),box.Position)
    previewFile=row.File
   end)
   previewBusy=false
   if token~=generation or not preview.Parent then if model then model:Destroy() end;return end
   if ok then status.SetText("Предпросмотр готов: "..row.Name) else if model then model:Destroy() end;status.SetText(tostring(why));tools.Log("error",tostring(why)) end
  end)
 end)
 Library:CreateButton(section,"Применить просмотренный скин",function()
  if not selected or previewFile~=selected.File then status.SetText("Сначала открой предпросмотр выбранного скина.");return end
  _G.skinChanger_stands[ANY_STAND_SKIN_DB_KEY]=selected.File
  _G.skinChanger_stands[selected.Stand]=selected.File;_G.skinChanger_stands[BASE_STAND_DB_KEY]=""
  SaveSkinDB()
  local morph=getStandMorph2()
  if morph and _G.TheBestApplyStandSkinFromMorph then _G.TheBestApplyStandSkinFromMorph(morph) end
  status.SetText("Скин выбран: "..selected.Name)
 end)
 local removeCandidate,removeTime
 Library:CreateButton(section,"Убрать выбранный скин из библиотеки",function()
  if not selected then status.SetText("Выбери локальный скин.");return end
  if removeCandidate~=selected or os.clock()-(removeTime or 0)>7 then
   removeCandidate,removeTime=selected,os.clock();status.SetText("Нажми ещё раз, чтобы убрать: "..selected.Name);return
  end
  local ok,why=store.Change(selected,nil,nil,true)
  removeCandidate=nil
  if ok then refresh();status.SetText(why or "Запись убрана. Модель и резервная копия сохранены.") else status.SetText(why) end
 end)
 preview.Parent=section.elementContainer;table.insert(section.elements,preview)
 preview.Destroying:Connect(function()generation+=1 end)
 registerThemeListener(function(theme)preview.BackgroundColor3=theme.dropdownBg end)
end
]====],New=[====[]====]},
{At=2924097,Old=[====[						"mhud", "showHitbox", "showCoordinates", "hitboxEnabled", "hitboxAdaptive",
]====],New=[====[						"clockTimeEnabled", "antiVampBurnEnabled", "blueWaterEnabled", "mhud", "showHitbox", "showCoordinates", "hitboxEnabled", "hitboxAdaptive",
]====]},
{At=2926993,Old=[====[						"TheBestPlayerListIdentityCleanup", "TheBestXenonIntegrationCleanup", "TheBestOptimizationCleanup", "TheBestToolsCleanup",
]====],New=[====[						"TheBestPlayerListIdentityCleanup", "TheBestXenonIntegrationCleanup", "TheBestOptimizationCleanup", "TheBestToolsCleanup", "TheBestClockCleanup", "TheBestWaterCleanup",
]====]},
{At=3002123,Old=[====[			renderConnection = runService.RenderStepped:Connect(_G.TheBestTools.Wrap("Эффекты меню",step))
]====],New=[====[			renderConnection = runService.RenderStepped:Connect(_G.TheBestTools.Wrap("Menu Effects",step))
]====]},
{At=3033782,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.30",BuildText=_G.TheBestTools.Build,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.31",BuildText=_G.TheBestTools.Build,
]====]},
{At=3035316,Old=[====[		wantedVisible=visible;menuGeneration+=1
]====],New=[====[		wantedVisible=visible;Library.MenuWantedVisible=visible;menuGeneration+=1
]====]},
{At=3039474,Old=[====[]====],New=[====[do
 local tools=_G.TheBestTools
 local ui=activeMainUI
 local userInput=game:GetService("UserInputService")
 local notices=(function(deps)
 local stopped=false
 local lastPress={}
 local runtime={}
 function runtime.Input(key,processed)
  if stopped or not deps.Enabled() or deps.Focused() or deps.Capturing() then return end
  if type(key)~="string" or key=="Unknown" then return end
  local now=deps.Clock()
  if lastPress[key] and now-lastPress[key]<.08 then return end
  local actions={}
  for action,binding in pairs(deps.Bindings() or {}) do
   if binding==key and binding~="Unknown" and binding~="None" and binding~=""
    and (not processed or (key=="Tab" and action=="aimbot")) then table.insert(actions,action) end
  end
  if #actions==0 then return end
  lastPress[key]=now;table.sort(actions)
  deps.Delay(.04,function()
   if stopped or not deps.Alive() or not deps.Enabled() or deps.Capturing() then return end
   local lines={}
   for _,action in ipairs(actions) do
    local state=deps.State(action)
    local word=state==true and "ON" or (state==false and "OFF" or "Pressed")
    table.insert(lines,deps.Translate(deps.Labels[action] or action)..": "..deps.Translate(word))
   end
   deps.Notify(deps.Translate("Keybinds"),table.concat(lines,"\n"))
  end)
 end
 function runtime.Stop() stopped=true;table.clear(lastPress) end
 return runtime
end
)({Clock=os.clock,Delay=task.delay,
  Enabled=function()return _G.Config.keybindNotificationsEnabled~=false end,
  Focused=function()return userInput:GetFocusedTextBox()~=nil end,
  Capturing=function()return _G.TheBestCapturingKeybind==true or os.clock()-(_G.TheBestKeybindCaptureEndedAt or -math.huge)<.15 end,
  Bindings=function()return _G.Keybinds end,
  Alive=function()return _G.TheBestTools==tools and ui and ui.ScreenGui and ui.ScreenGui.Parent~=nil and not _G.TheBestBuildingUI end,
  Translate=Library.Localization.Translate,
  Labels={esp="ESP",autoParry="Auto Parry",aimbot="Aimbot",speedhack="Speedhack",fly="Fly",standPilot="Stand Pilot",invisibility="Invisibility",classicPilot="Classic Pilot",OpenMenu="Menu",safeZone="Safe Zone",selectTarget="Select Target",tpToTrgt="TP To Target",tpToDioOverHeaven="TP To Dio OH"},
  State=function(action)
   if action=="OpenMenu" then return Library.MenuWantedVisible~=false end
   if type(_G.TheBestGetBindState)=="function" then return _G.TheBestGetBindState(action) end
  end,
  Notify=function(title,text)
   pcall(function()game:GetService("StarterGui"):SetCore("SendNotification",{Title=title,Text=text,Duration=2})end)
   tools.Log("notice",text)
  end,
 })
 table.insert(Library.RuntimeConnections,userInput.InputBegan:Connect(function(input,processed)
  if input.UserInputType==Enum.UserInputType.Keyboard then notices.Input(input.KeyCode.Name,processed) end
 end))
 table.insert(Library.RuntimeConnections,ui.ScreenGui.Destroying:Connect(notices.Stop))
end

]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  assert(source:sub(start,start+#edit.Old-1)==edit.Old,"TheBest shuffle patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+#edit.Old
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyEnvironmentHealthPatch(main)
local function applyKeybindNotificationOptionsPatch(source)
 assert(#source==3050261,"TheBest keybind notification patch: unexpected source size")
 local edits={{At=44683,Old=[====[]====],New=[====[	keybindNotificationActions = {OpenMenu=false},
]====]},
{At=54548,Old=[====[]====],New=[====[do
 local actions=_G.Config.keybindNotificationActions
 actions=type(actions)=="table" and table.clone(actions) or {}
 if actions.OpenMenu==nil then actions.OpenMenu=false end
 _G.Config.keybindNotificationActions=actions
end

]====]},
{At=219737,Old=[====[]====],New=[====[["Keybind Notification Settings"]="Настройки уведомлений биндов",
["Choose which keybinds show notifications."]="Выбери, какие бинды показывают уведомления.",
["Open Menu"]="Открытие и закрытие меню",
]====]},
{At=1066582,Old=[====[]====],New=[====[                local notificationSection=Library:CreateFunctionTab(tabKeybinds,"Keybind Notification Settings")
                Library:CreateStatusLabel(notificationSection,"Choose which keybinds show notifications.")
                local function addNotificationToggle(actionName)
                 local label=(keybindLabels[actionName] or actionName):gsub(" Bind$","")
                 Library:CreateToggle(notificationSection,label,_G.Config.keybindNotificationActions[actionName]~=false,function(value)
                  _G.Config.keybindNotificationActions[actionName]=value==true;SaveConfig()
                 end)
                end
]====]},
{At=1066772,Old=[====[]====],New=[====[                        addNotificationToggle(actionName)
]====]},
{At=1066981,Old=[====[]====],New=[====[                        addNotificationToggle(actionName)
]====]},
{At=3036680,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.31",BuildText=_G.TheBestTools.Build,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.32",BuildText=_G.TheBestTools.Build,
]====]},
{At=3043032,Old=[====[]====],New=[====[    and deps.ActionEnabled(action)
]====]},
{At=3043387,Old=[====[    local state=deps.State(action)
    local word=state==true and "ON" or (state==false and "OFF" or "Pressed")
    table.insert(lines,deps.Translate(deps.Labels[action] or action)..": "..deps.Translate(word))
]====],New=[====[    if deps.ActionEnabled(action) then
     local state=deps.State(action)
     local word=state==true and "ON" or (state==false and "OFF" or "Pressed")
     table.insert(lines,deps.Translate(deps.Labels[action] or action)..": "..deps.Translate(word))
    end
]====]},
{At=3043604,Old=[====[   deps.Notify(deps.Translate("Keybinds"),table.concat(lines,"\n"))
]====],New=[====[   if #lines>0 then deps.Notify(deps.Translate("Keybinds"),table.concat(lines,"\n")) end
]====]},
{At=3043882,Old=[====[]====],New=[====[  ActionEnabled=function(action)return _G.Config.keybindNotificationActions[action]~=false end,
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  assert(source:sub(start,start+#edit.Old-1)==edit.Old,"TheBest keybind notification patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+#edit.Old
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyKeybindNotificationOptionsPatch(main)
local function applyCoreHonkPatch(source)
 assert(#source==3051783,"TheBest core honk patch: unexpected source size")
 local edits={{At=3019493,Old=[====[]====],New=[====[	do
		local hit=make("TextButton",{Name="OrbitCoreHitArea",Text="",BackgroundTransparency=1,
			BorderSizePixel=0,Position=UDim2.fromOffset(0,32),Size=UDim2.fromOffset(176,70),
			AutoButtonColor=false,Selectable=false,Active=true,ZIndex=5},core)
		local sound
		connect(hit.Activated,function()
			if stopped then return end
			if not sound then
				local loader=getcustomasset or getsynasset
				if type(loader)~="function" or type(writefile)~="function" then return end
				local ok,asset=pcall(function()
					local file="thebest/freddy-honk-098a50138504.mp3"
					if not (isfile and isfile(file)) then
						ensureConfigFolder()
						writefile(file,decodeBase64("SUQzAwAAAAAIQFRZRVIAAAAGAAAAMjAxOABUWFhYAAAADwAAAGNvbXBpbGF0aW9uADEAVFBFMQAAABEAAAAxMDEgU291bmRib2FyZHMAVFhYWAAAABkAAABUWFhYADEwMXNvdW5kYm9hcmRzLmNvbQBUSVQyAAAABgAAAEhvbmsAVFhYWAAAAA8AAABzdWJ0aXRsZQBCb28hAFRBTEIAAAAnAAAARml2ZSBOaWdodHMgYXQgRnJlZGR5J3MgKEZOQUYpIFNvdW5kcwBUUEUyAAAAEQAAADEwMSBTb3VuZGJvYXJkcwBUQ09OAAAADAAAAFNvdW5kYm9hcmQAVFhYWAAAABYAAABncm91cGluZwBTb3VuZGJvYXJkcwBUUFVCAAAAEQAAADEwMSBTb3VuZGJvYXJkcwBUWFhYAAAASQAAAGNvbW1lbnQAT3JpZ2luYWwgcGFnZTogaHR0cHM6Ly93d3cuMTAxc291bmRib2FyZHMuY29tL3NvdW5kcy8xNjgxNi1ob25rAFRYWFgAAAEjAAAB//5kAGUAcwBjAHIAaQBwAHQAaQBvAG4AAAD//kgAbwBuAGsAIAAUICAAcwBvAHUAbgBkAGIAbwBhAHIAZAAgAGMAbABpAHAAIABmAHIAbwBtACAARgBpAHYAZQAgAE4AaQBnAGgAdABzACAAYQB0ACAARgByAGUAZABkAHkAJwBzACAAKABGAE4AQQBGACkAIABTAG8AdQBuAGQAcwAuACAATwByAGkAZwBpAG4AYQBsACAAcABhAGcAZQA6ACAAaAB0AHQAcABzADoALwAvAHcAdwB3AC4AMQAwADEAcwBvAHUAbgBkAGIAbwBhAHIAZABzAC4AYwBvAG0ALwBzAG8AdQBuAGQAcwAvADEANgA4ADEANgAtAGgAbwBuAGsAAABUWFhYAAAANwAAAHB1cmwAaHR0cHM6Ly93d3cuMTAxc291bmRib2FyZHMuY29tL3NvdW5kcy8xNjgxNi1ob25rAFRYWFgAAABbAAAAYXV0aG9yX3VybABodHRwczovL3d3dy4xMDFzb3VuZGJvYXJkcy5jb20vYm9hcmRzLzEwMjU1LWZpdmUtbmlnaHRzLWF0LWZyZWRkeXMtZm5hZi1zb3VuZHMAVEVOQwAAABQAAAAxMDFzb3VuZGJvYXJkcy5jb20AVENPUAAAAJMAAAH//qkAIAAyADAAMQA4ACAAUgBpAGcAaAB0AHMAIABiAGUAbABvAG4AZwAgAHQAbwAgAHQAaABlAGkAcgAgAHIAZQBzAHAAZQBjAHQAaQB2AGUAIABvAHcAbgBlAHIAcwAuACAAVQBzAGUAcgAtAHUAcABsAG8AYQBkAGUAZAAgAGMAbwBuAHQAZQBuAHQALgAAAFRSQ0sAAAAGAAAAOS8xNwBUU1NFAAAADgAAAExhdmY2MS43LjEwMAAAAAAAAAAAAAAA//uQxAACEl4BDMewZYrpQWNJxAuQAFAIfkMP4AGDFEzQ8CZPJ54cGCxYsWLFi9e+vXr1690REQnFm7/1wMWIRERAghHd3Di3dwBEQQiIgt3d3d3REREREd3d3d3REREREf67u7ppwIICAAt3d93dEQIiIiO7u7vuiIheidd3d3/0JEL3c93OO76Ilf0AEKIIAziJ6Ju5/on13fTr/4cDfJ30/w4GYAy2AAMGS4adZYJqTFHwqoaqAgyDjJ8zPY180iCzE6ZA1GNJFoxmVSEjGQAk5KHwcFAMCHfVJIHAhxyJ2nxtzEs5E552MYpQxuniEMu/XmnebSLu4w9MhYVWJUC3EU1bHBafQUUN38+4VKhES0p+i33dBouwCAQgvQwYEoEwUUKF1kGPCEGI4vc33wjMiEzurzoz6Vlf//9f////0Qnp7o03V0axkOYjqSxzojsxEIylmQtECDIylIKQpQZEqgAAbikaKAMAhXMiC/O679MR0UM0b5Nk1AM9rNOXw0MNjBNzgPM40yNiB6MWTjSlgxwVC4+RKQADQYHg4GBo//uSxB8AHakhLU7vS+MLI+o1rD+PyGAwqHoHL5c5oKKDkSR3FqOq0sFFxmwACB8wsGM+OAUGl5gsFiwOmGsoQHgAI0jjAwAxh5PZIThBgLqxnQuZC8gWEbv2CrRqAhq1Y83NkqYmYkHSvO/96kx+rcppTSS6ZnJrVWgyhmkb5NMxJ9AEYREZgMayMYCecEAAiIOLpz0jXJxocRmL+MuoaelrX+axwztbu9m7XaWmiE44bvv8mBEi2jSS+Dpt2RUWpT1a1kAAJJyOW1psRwRoTsmmTitRmQMvDSqMhyhcZiqaCiHUMjjIVLt9VTRtmEcTBafIoo7D/y6R268Uk0HS5SKZJnxrotVSud6o6JgwK9FqsLMbxPElNMGFCpdEyRUMCghyZgOmgl+Fxyrp9iEATF5uDysTgpljvyvsNtwWovNa8jvSu3Tw1BEVSVIcgCQ/VTo11PfFB0v2/IWJyTtP0ePFY4KdQSx9+9mCJApn5reAyNy4keNgkxwKgsYtB+GwIGaLcblHkQAAAFTCEJjHJRz7xSjHQGwLNZhQCRo3RBl4Ev/7ksQNg5edHTJu8wbDIaQmRd5ooxklsn0CoYpNhxNDGczEdEJBtUVLxGSoDi4ReEfzKkWVKZcsO/TeOVBDJZA1iENHvvoytQ8swouWXWGSsYiyuItLTrZgV2LgiXlSsdZg7ak4Uw943ruP3AlLPyyprV7HX9x53Lu9f23jnK2trAo/iIY94wGLFEHnSbrMO1T59xwy/uGXPz3/ct/39fq9vLCxr86fPbZpXS5xmtUBd3///R6cPCHQNMRmcPQl1DCtMr4EMKxHNF581IKzAMtP8DsgQJm0TBATPn2wy2FDkQqPFqsxQNTAhjQJgFOXaZ8YDByEhgAwCFgTR2LugixSNxVErG/wXRjRFbZAGWmGH4mpq6iaK4xUcygADg1SFAQ0UHABjCS2mGtYguDqjJXrLLw3DUC61Rb/usMcf3rP/qSqnpc24K1iQluZMDFhBakwQZIJfLoQi5P0l6rnZw3n/6wy1zD+1bs/SwxTZzM09c1ON2ftaT+V9TNWbrZCqgAAgABkxTSD56zMKjw4Y6RoWHNGoYDmTLJ7wWBXEalDACX/+5LEEQOYuRs4Tm8lWyMjp43N5LE9IhMQMDveY5FMEWge8IHRWB1DgZENn/aGAAsciBCoKfauY1LVaXXZYu92FsBhrTyMYOxBwCmSCCGGuLjk7XoZUGRhf5H9VBoTbK7bi6M7k+zP3+WO1pcEQlGruP91Y+b+fjk5Z1Sw3flbcE6UAKyknyYta4qA/9KivVddyLuopEqWcu0crwubqVbMulkzK8d24Cv1dZ1pVdh95YZm5JHIPzK8XAFCAEx2Ez6ICHj2RgoxSBzWS5BMZVKGVBpjMiHCpUCjOAtXo1CiA+MBQjQiE3cKNABzZLgWyjCAQoIlUCYuB4aaQlq+LMFiNo+4iMUmY5oHFSADikvGTR1/o83WoudLmKAoZ5mvW4y8+EKzsaxmWWy2ki0tpq+fNbs73Z7F37s2n9qYMAcF7ki4aQcCAF7BxBQWXIXUjevph8VVJBbIHhiLS0h2+7BEOwfDCw8eiMPww3F3HnexyM83Ljcvl8EPJyCo1J5ZA2xSSkbDFGATnkTDC1CzT8PAqU5oTGFgE38wMLDTTDNdYUAS//uSxBACGXUdMg7vJYq5tGZd3BZ4YUDgoWGC9SvRxHNUNwCxHLxRnKcZuRGHhgGIk81dW1MACIICQM6CSBYppBgAmEyeG5qBHfcGJmMKgqy2Hnah6ehmIM6n7OrseYlInRgW/vW+d7v/3n+d3HsoeNiOVPTxaG4dVLKXORNMwdPlBKDiUUVyIXJDrGcZL5Op0S9wGOtsiLAihTAUcYDXLZdGCF4s0dZycWu2aq5Y2l6qVL1zIPkzTYrBb+UMr5yzLAAsADcZCIwDpcwLJAxJT0y8IowQA8yCFIUAUwMAMLgSWyRAQMVufaBnHtpcFqCQEIkpglYxB6HAbnNP1ci7fO40pyYMZTpocZ3T93Sbt3t97b38Fw1f7Uz+zQ7q28Nd/u+b1jNcfqYmvv8+kfd7F4JDGMaXQwCchhnLJmZQHRTEpjXXTt5UGuY1s893auI5oeEGHobIHYsEhwqMKLCLoj0//////10+7I7XoZCLEwCMCQMMIppNnBqMFQxKPsMRBoNWYTB2AzIRARIakwGRAJko+IQAODCy5j4WFBY0dJMXNP/7ksQZg9pdJTIu7yWTNSPnAc3g+zgHYy5NOhuxLmNSZgM2GeOKqmyyu4eQBooEyDzTx3B35sxg0JBxOVCIAAI8mWKyIDFt+vBpkOQxYsX5pYRrKRb3xt/5VYp+455Y2/w/PefK9upudzuzXx+bhxqcqdOYLuJ8lu2ysHWuXEBggGYd2iVvi8rTLEiHwbWGH+dxxPsMDVOgHaHDCqiYkmdB1mmWcpY+j0rHZ3N3Yft25zWGqfqRxhiYgOYmEkga4HZgsJGzwOJAY4UGAB0cEnhASZADL7A0ciEBnFKEyA4Y2cWMmGDQngCSWa6NBhiVDFXRgQatYkKgMFGAJyngAXsOHA8SawoD+yBWWxq3S4LAQTiy2qL8h21jRageEKAM6h17p2forGeHM7fOflUsZ0/4cv3Ix2nt6pJZPLQbAlM/RdxQ0LAE6F4U8YuPRUySoTOdYusy5R8aK0JOmLrpgKkX+0uAGZOujGpNp7aOFAz8OPI3oW46sXX7G6GPX56kvTpt1S6xg0ZpOFoWNAw+BzA57NbhQwKUTKoMEZgNrhUKg4z/+5LED4MZcR82DvMjyv2kpwXM4gAcC0JJk4QJGGSwmAQqYoDpgQBGzi4YGJAPOQYHjNBHHgaaS0MgUxT4Ym3IJOToB1EEOTIRwZTmCpCODvamg00UJgZ9yYFwIdn4HilVSiNwQoU0tnvJHKJzdru+fv+ZZZ8/W8dU1/mGqjsuY0gCnDwJc0aUuh5qV58Plz4AUuzd94FevfAt3WXa71yBpMncVVsGrYdNNtcjvO+1BOlgrCaBqTlucut36eVSyXzBEIoABAlCfAOKAOlZYSo4GCU5mNBIreBsMKgYWKYqEjJQVIAOY9CA4ATT43MNj44MMV5GvIYIB1gJFlgPC2MdT5eE0JjJ54TIHOIUKjspO9cB81gpFStnQnoDFfE1ZS+bpyZ4HylDQ4y1J4Wz3KXv4//81zWPea7/O8yw7rGSS2WCRVFnelx2CnCXLApEEUbf9L17nygnkqsTFm/jN17sO0EzRNjl1aWRCBYekjF2psyYGpS6rfrWfhv2mv7L7Fy0AADE7jAgTjiIBxkeCPnAEmdQJGELoH3BVZNzHgqHhCsC//uSxBCDl7UfNk7vA8sHpGYJ3mRoRg2EJMIBjggxPQ8kmCgIYwDoRmUCqKI8CMCUyomROsoM7ReJf4UqmwZ2o0po0cVh92o3dcqGH7KgRYLjjYWwOe0d8oIk0SaE9b3cZNhq//97//3X9//5nrl/X0laA2kL8SXRzX26rxCMbB4i/UnYFDUcaUzL5VL6Wtat63Yu1eavQ7DTXm8iMQjrXIUu1ezN00nCbk0JuUvoeBoWqB64zCZKAG/pVDIfo5h4snhgQYeEB6AJg1CmOg4CBaY0ExhU3nNwmZVB51gLkI3GlCIADpI/B2b3MBlbPZBCZhps+0ZopZxwDkZXSDSqZU02wCXLJlTpP+FgWsjkqtDQ0oknYBdeQsIlziwNPW+0v1v/9c7Y/Dv/3Kk+pbwp5uZagCRy6bSAUc2i3gwNmaa7os+e+lnI1Lnpyt2K87S4b1rLdNWtQ9jFpXSZ0EuhqXAgFvaKW00wi/yYytUold////66AADIHMHmoOwgHMDR1FsnMGicKOIMGieNLA7AgSgI4TBYEAhiDDApzQEVjCIzzP/7ksQXAhWVJzBOxZqB7LRoqbYdsmwMxwCSgRi0SekySAA9qgUodqVPNSO9RRGkWDeQAgRJhEALqPTSyuxBFijomkwegJIgHcBi9kZMTaPA6iqOoktHq1furVdJJzUQkCw0GlAL4ooskQsIxHAP44vVU2Lg5/AwmeUX/emZz/np/nav4pKtT8sn4VCaDYpEQ8dUtvi0SVARdExR8DxklLx6CGE4BTIwQJarYQtJAJQFJVrgFRwH0TOHlaGvlXkt1vHM7MDpzGkW98MUHTFVWQRGqjuKCoZMLonzTU7op6Kr/moOCKHip2YebKm3QkpalH///WYIrjxUu7IkCgeT/////vNvpa/Wjrscc44qmF4IAsAZgFuh2MGJhDH5pqHxhZdBl8JoWTAMbYwKJgwDAswFGQx5BACg2Dh9TFCAdWkDgFh1JKH1hofZdWvVKK3Mdq2YjOvRJ13S7WUG0skq9ilE4xUANmkMV4DAhG41GTmr9P2rnc1zmjU+BRksLoAKAA+jF0qxaVl9z5hT329evZYtc2tb4/+s23X1gMsO6uWl1Vb/+5LESYNULRsqLqn6UpUj5IHuvCgkCOpxClMIg5///////Sj4YFqex8MF5gtu5sWAhl37RpULRhi9hjGMhhubQXAYAiYYIgMFAfL6mcHKX1qFIRxyuJcaten1HrLCxGjyOJozKGNFgSvXsFlglAMIkJtI7JfVbNXW8fXvvXx7f7xnV7eu9Q6M7EPShYV6LKgAqOYHaDRmnYmKG8j4ruFjePiv+96zqusyWewdRnSbc06pojLeC9aW6Qx//////ov9ypR7j9aD71WjADL+GCKg0fvB4ZFLecXhGZ0lmNayZ6gqYpBAYJliIwCEgTgMwNByDC/O0RjQNZTIUvOUJyl3usK7nvLFNIocRdvt31/VcKJBRLVRkksLW9QcvZnP5/z84+Kf6rbNpbWOc8gx1UqWVcMLK2uEW9vuLqDuvz8/43////v/OoUe1YOKZjwI4aNf//17Y0RuQFybwF9lFr6qJbkSiUiqTALAQMIFGo2/ApDDENUM3kD0w7VdTBhDhMFwgUwqwOTB0BMGgjjAqAeLVGCQBapVH6BHRIxy2X6s1PPD//uSxGyDE6kbJE914YJ7oyPB54o4mb763EvHvfNnj9/JA+HmXzpdnDAkox2pfFM31rF5s23rN/ql87tNJh+iF9OhJYVkREUFWe3IbV8YtVL/9dDRZRaIcOQgk8AN////oStNsys2sw4q9l0DlEmSTAoRDIIlB4XHqkABYwFAFjCDFwNd4GwgNyMf8FEwekXTJ7B1MJsKMxPwQjB1COPD1NSyO40KqwhSGoNFlCYwAicRZPAzAIEk3YxT2YzIp+RztLOymA3Hf5+LMek0vHfHoOUEnEzCrgdxljwJQwRYc586XzyqKkHtuy0r6B06LAZz49iIPAhhthyg3B6HTdalN/SUnq//9dSZimg6SBfRT////q1CnqTuzBxL6va6PWWTMB0Dk1BgKDAVKgDjCjA2LPMQsGYwChgzICDaMAkW0w2wUDA4CYMQ4GYoBdMBkDM0xAyEGDHe+YYqA9DgRER5Zj6TDtx1/4XMPzF41Tv2xlvi56z3AZRFGWP64b4I6iNswz2YBwiwcBogaijYG2sPLJLasf/6p7/N/nfxeAwH8aIyRP/7ksSUgxStHyRPaanC3yPlAey9sNw6BHxpCfg0jXHoWGR8wMkO2r41S+9Z/zj++/n6+t/31ekz5qh42x7kM////////fktlMvVABICvYgKhuUggSm0BsIGYZjoGYQsntEogeTUgIwdeMQUzIp45YhMREhUhLhO0oHIXCTwVsXBEiwSrlkni4UTE0MzIfJCiJjIJCYF4myAE8RAlwToc4dYF4LWfIoNAhxPj8OBRdNUd722rZ7dzyBDy0QMNVkeeFwCdiCCqSNCfdr6b63+gyC1IK003dB6Tss0B0HmO///p6OhZC4AAgGe6VR6R4QYYQYihEqSJBKqmdAGAC2TOEcHwXGoXRQl2xCGTaQ+JCCGCELBlgtIkAjonBBWFFyIyeAqSlmaGidOFN3ZISiGsNbaEzOTui1MlHARbQWrH37eh1XQftuEtn52knN/3Lev7z9/jz8+8/Vql+kjKgbzLUBx15Pq4MmShNdM/9Z0EPdv4ggEUfa4ZvixsuzKf///6QGerMKHQaQIaQJYRgatypqhmessa6Cq/gclCy05QqwG/mj/+5LErAMTYRU2bu4jwnqg5w3MGjhk4MewmmF0p64mTOAChFKlkSDFEqaz9SR1M2/eyFw3cksOt1hSi7ES9wla01WpaMKVsWcIh7pbpGELlxJr7QFFrUSooxSwFanKak73/y5d7r+f38rF2/fikQZQkYjK3wQAWmTGY6xZg8OzkvlVeklks3fpKB+YY33lBLomyiZbyWSx8asUkXe2AG+tgRGQShx+glhoBg8BI8eyxGFiTYI3cikRlILgFVaARsXjNUAxiLDtowCIM4CzBj8O+mmjCku6zS4OZ5LmidbDRwxplE9LJWIau4OIsLwsJ7aWw/ZAtyU8Yyymu7ecG8l/7wlW7X73+9/3v554/du5VpifjD7kxGvNKQre9DBa6VcaiEVtqkkF63jPyamnfrwDYqYPjRX5C40PTl6EUsxG6aJyOk3cp7fOXgAAAHWGmBaVhpIhVNDFwGAiVDMGMlcWOBgFqhgJMBkAMKJgtCAImmIVaZUCYw5zK46BsSNJAIxwNAEWwqQ3HBQEbZPWGWDVVN8GAUa6rqNcypc0g4iHmMlF//uSxNWDlSUHNA7vI0qioqcJzeBylqc8kLOtcX3AKAhlYZtbFgnATojcaryyznUe2dynb9+/+v7aeWMXL9LOy2WbrKKvIIgwiYkMM9WJCrCqYqGrS98DpTpWpQlkI46jXFwy2pMSyESrGWRWEtrALIUTGpM+h51GtwW/cNM5WZDcbiUMSqfr8uigVV////Q3Yh1TBdoTgICTBU+jjgIyQsCY4CKYoBmSQZoYKYSgg4pMzKyYoNCS0DjXCUwQPOrlTpiE3FsDigyRYekmM48mNbStiiBjMHZnEoVttca2swKRGwCOjh2UTS6TQac4C9k50aRk1qSs79u0xWDZmMYzn4TzLKrtdp+dqSvCvHaaancdYXtOu9NxBIsgHGgFNCxOwsGMCUGNUsKApDq/aQrArWmIxqROhDc7jEX/r01xI+Jrwpkv6QvcjQvxgkreFr6abFGiPk1t/aWfjfa66gAAhOUwLWzgQFMIjgDehglkZqACQCHA5jTIHDxigmrsxwpaeY2gLxMfFFajZk0uwcdQjxQXvaYESR5KBhrUoIUJbo88EP/7ksTzA9qpGzJu8yPDLCNmQd3keMcX3FVlyEusNEFlGPEIMccakZFmpTOpGRZVaSJg7i0bj+s7GMe+pfpOcvVMa8reu/qis4WqSzujX1FDKDS2QdDA2JhQBTlepe6DoAR8kSxJMsK9EpjG5XfvybLl2TP8qdCXUkDd18xOC2gtCgh7lzPK/UktzzmSrer287FtIlygmtgKOmFyeJMQwWkgWQOwPIdMREwCVpgx7pQALZQEO3hZqCAo4teMHAzTyYUCCIlfFKCZd9TpjrGJdL2KNHbukureCSdl5aLi7I27tSO6a9Gmf06fNZEuJwiUwfNzt+rJLNNav3vyztRukcR238llDZqUecskD/rAiIFQNQtFRIDB5igCLAIYTKawwvOGEhGdoKNqrWpCLv/QSmB8sKtR0GBq0KUKrruXCu9aS84LXeuZWlaM41GVvvAWVPQbvgYsDkZQRzSANmEGuZELmXmodsDQkHCBhEeukKh7ygA5iphZs/QkVJOmSBQgFTahUAAYDAR0MNNGwuVjbUyiyHZeqTzvp3o0J2pNiLo9MF3/+5LE6QOYTSU4Tm8jkw2jp0XM7KMJ/hRruIXt8iFSMiolw1UemQqvfFLaiY5BbnPTLIjaryb8Nb1cylsfdJ/qeMQzC6bOOS+Lu64yULSlrjQUJQJgYSM9ghHdJJYd0m5gIDPVAVnS9YaFsenqblFRNgT0YKhaqcLDZsyhRwIM8z6S0UIsRUUieFmluMw5iC17EIwXMBqBM1TDCyXnhq5qnmct+a6SEHTJyB60HCUBxgywYPMsbLigIa0ovKFARkwxh0QsvJSxwVwjFqFsBSSaFDigTlIYoav07Tbjow17wBToqlqW1fNMVyaroIrMrQ1abGYmja1ZtmesVuwL/1b3d/v+aps7NWGbDjOVKbjKoLZS8CgzQnrWFT5Lyqat2YEYcAn0uov6ulnq6WwF4lnsMZ4l0y7kPTsPWpQ4sBJFReLrtex3pREXVzfWMvszrsn7TX5UHtcAzAKAdMA9UU0FwiTAeF9M0EHEAAymTKAkYBQEgUgMw4ywF5AgIVkAgQhCCEgUMtIeDfxG9BZSo3BGcoAWHyMkHcFYFQmEYvHCXUes//uSxOyDmQEVNg5vA8sTouYF3ehCOkdTi0J63Ynb1qUTG0TJ4g5yjFHkR5qkphr7MjpokeHr4xmGzM0ZVN98VgTn6aLCYQ4jNJiPoeAwh/MCtSAixlPG5zSyJyaSrTqGp2bNLsTllhQ1ZV0aTWX0KA2zMR8q58+bWeO8X///8VRbfY/76k/26SVVaEgAFoKQWmvaGEYYJEJqVgKGDSMaZX4OhgthZH6mYsChkCCgQyhRjA1BwqMEVtjQHscLeLxASCAA+rQEUmuzkMMRtMYBxCQNb6u5ppbX0lnwSuynr+u6zy/O3HJA2BVNMUFFDSxfEoBgZ3qleA2a08txq2rP0Eh/D+d5vWVaT0MmYsspeUXBJbEX8k8oXM+sMR+je92YjKZ+IRu/Fr+Hcfw/8d46w/DP8s9ZYS+VU0xi/stD7v///9C+NvbbWpwuYuFWpPxdZYJxCXWqAMwUQUhR5UyfxbDBXL5MfccgwExuTDME6EYB5hrg2F1DLXL0HSk2Q/ekzGNRZtwgQsEF+JQApDP6Fj2Ys1VM1tCcS9nF2MErCRowpv/7ksTsg5hVGyQvZeeTJiNjwe3kyELMgpLTPol73pAYtK8/UUNcYJOFUudHC+xdW11Wvxlgk+vNr4+dWoprq4NkvKeCrKWIwLKtVM7ppVbk9MKOq3JtVeN/FKf+jzWsYx595vAxaDNJOHyT///9/lltpDXE7rRbFnXCpidEVUVFBIYJ4Txi2Lzm0EVsYmAe5ogBZGFsByfChoKBBjJBg4omABwkGYOIoCF7+m8AWwTTQ0C4AkiYZMOhSs5xQy80yy3qp0KohBLzwwWkgKHAqeYpJhomj2c6aCKBYk8RgGIsQOuR/Yu/khaeqol4g4XQLoOFLI1L/zt29Xc7lunpu1OZ3+4143chylhty2ToOPw1xnz6NRs1ZZu3qvADgMoUEWWsItkwRS4ag7B42/9yXumoGmO47O2tz9d3LEvjcjcBrjXGIOXA8YoX7tWA2f/////8+jabgNG8YcPICCFFzJYAsgBME8HAw6BiwWyiYUwYhhJi2mCMAgY64ehgfATGA+FACgVTAeBBBgAQMAxBQMwBAIMBQA9W8eBBLyGCoASDABz/+5LE7IOXDRsgL2XpU4GjpAHuZJjA4BaMAsA0wKgbzAEAwMAMFEwGACgaCiYDICwNAmLgmCDpCFXQQIgQFBiG1gxggCB4xyjORKA5mCJAOBiJLhkOGC5RkIKl6HISCIABRelH9FYcAE4VlBggqF2JdK6dy5VYi+6ufKvL+/s55czvQU+19gT5AkATkjyESg4qCNIlip3DDBGKsoR2FhxPoxgCEIq8K1xAKEAECQNKhl5f8cAlnAgDAoaED5a9XIVCAEKKwqYDQK1lBkv40ASBEYINQ4vEWnawnxCrbyy5Rn///////99Ovtb6a9tbJ3zVda8iIynoti2IwKgKAAJADqnZgBcHSC6KAQDCoZApiABuaoM0YfUydFEXZ+gzdIItvCWwxIgPxejQYYW6VcW581u1UqlYkSmCMpqUG4qyHkIlLBo4ieoK4iGF0qsUBA9Jff/n////qv5pp43jUHpiGPCpRlwTAdoJEpcoXNQ1MyiWc5kyG4ETlGUlmoeF4zsv3R//9+lb3qLDBOKCpkE6IAAAQAuBAWY3qBmQahAiSFZS//uSxOaAJOILIC9sVcJOJKddx6U6uBtmAp9MjYY8Conll0nbEyx+pBViLSkk04AuDHkXfSQ9GvSZtVRyvWIuIB6NSHaNNV5HeJ6G81E+r7zXa5iIo20sVq2nYFf////7qfWimmhxMhJaQwuKpVA2ZIlzo6SokMFSWFyXHRECWLaVUikGkW/MpEpNYDF//9XYFC0WeRIpKDo9xh4Zmm5cZPJBl0BEQQBQSLSrlZ4XIMMgQHAYw+Ekm3lcq3cToLfNOfVgKYiDqqogBQWAJhkBP8+tnC5KpdEaT9RJjIQEbEZi1upGq0rmItUuW5C15QKRzu8HRa7LorSJfOtE5bvLeNTf57SaVwuDwuRCqZU9KKscupRVUApYXgRJERdnHuwZcVYJihdQLAFHUWuiyyzUzJaWrNRf////////Xt36o3e5ui6MqO9myWudley7Bgn0VTDPT6KzRoA4miSkMXWXVI0OLXFRFoXEYMupaL+RhlUBP8+ELSeMOIKoNVIWFrUSCt5U1q9S0FtssZnHWYLQllss0EpUTLKeJpcJ0cMUvaPIHf/7ksTPgRLNGzDuPTUC2z7jwcSL0DmaK1ipl1qipO01Le2vx8Sn2CrRcWf9VlzpqzgdRQNtnjzdvWuxUfQjey4fiionGs+GyysDLa9yuWnP////6p5++adnZ0RKqiCpDPZGVGHlEhxHoxBQUQphAgUgsJDjqQoQOYcJGUYwkyOKBMwBiwweDEAh+zXnjhh5VUlJQnCTE1laOEwj7YIk2np+rk5WVKssgYTwgo6VuArbaRNp4LjAHCoDSMS9sBpKoEBrqCIU0/ixItrTRMWlyM2SFD7JUKtUVxCjgh1YMvRgqJG0I6sqKZFaRpqdCKcbKkDZU2UbaaRugoFTgwbmQtnBliGnlWGE4bVX/9378z//5///d7n9/169bC7vaXfcdtJqUIOpKCCFIkUJ6gSRNyeggyWJyWYoEBFBInWwnRQRiCMEczJ6bayNVJXBUT3EiTOo3x0AgAAQvlbxzKM0Yg/EpsV43SzlvcxenaaVx6im5ZUwnm3DY/MXl6FQnlr0R0goVV6KBFR7lx5dVMKFE2pyGzMS+FO407VcsebX9BeGJc//+5LE7wKYXgkSDTC5SzPBYZmnpLkblJiCFiE4O1BTQ3ckwjbvSU4pURp0ieI9eeYp8BCxRJFqCSyBI9jwPTqLet7km8+zhsfe5//6+fxvP9//l/Oq+etyNeKuUilJKDetLtzel7aipJMq2yXmmaJ9JJlkKFiFHBiJKLmEQnJipxggVOKlbDxI9FIwhWEQe/dmgYiejqwjhr1F6iGwzI+FrPoC66JssQojQzxxsMkh/dltm7C9e5ZK6eQoF+bw/Sd1l3y6thRWiHqBy8vzVWvZZK3Snhbui2I5OnEkVKLo3LvpW9LKiFcW6Ps2fs+ZPPMlZacUJMLUByfw3Q6MPQc90W7kDc26c6ZmZmZmZmZmf2ZmZnep2zOL469NIcrz7c1rS+22zEe0hhWalKLWRIlt1K1csWKiQdq19HxoeovfMYRzKx2R3ziyMrrxHQ1A8h6OJwdFq5cKcPx8BACJIWBQPNr2TRhyNPZlfitLnnhGLW607Mx2O7sY15jGao4nnXx3axortijoZdkcF+QmTF6WLOcsxLXN0JGJBbVbjJNJPBwH//uSxO2CmTYRDMyxM8MlQiFBlLC4T6UVarJYWgUgnIQZhRBeFGoCHso8Ego8zET6xd2QreyEviRIvr29qLe37922t8fv7/7ffP/+b/48Q0Rv0zLosu3lKFvfLIsSs2yiiVsIaSI4UtvLVldscHdT48RHaZssYteLY4GRgfD+jIZrGYCOTXBaVWjFAPWskKsAYTguYfsIHY3DkeWDhUL5GYZq2ssKs9P2ct/fmL1WW2rUsj1+n+vQXK0fnbCBZy5GRIsKtQ4R59RMtNnoLFqPuVvgY6Mqs3QdK8CU+7NxplUJwVHjdA/eoHQfbCAqi5QrJsRi50Z0FGDlHvUvtxv9z/PPc/V78+m9/mD3032Qge9CtUUZAqDcXFg7sQQ6XKGYn4mFUA+0usdI5cQIjs8OlrZwfiWbCUV1Z8vRrCSfQIbCwej0xE4lA6XVQ1lVepaXQACHxHjp0EbiNu68if2EvK+1+zSxuxGbVeUyWvFs8N41bkerRaP3pnWKWmHcolGj0TiLP2OwgRNC0868OdLWXk9tX4ujEwrbQx8hyQ+3yOcdhP/7ksTqgxgCDwpNGZnDDEGhBZQzOQi1qQuDs1MmWHIGlu8mxokofJhNekc5CU529NaeqfFbh/+ZP8f1/6yszk5/9OUl67rGzfWcxPut7eKiQyYZL6QdsfNVVLWLzqIrGq05Pkdj1eVS2PROHYiJFwSD1hZQRCOTh9KGZRrIiBeTigsGA5CCWEj3KE8ZgTgbXW9YcpmTQrEH0VzK5SUtHaxl36jVi/Xq18ruVBR4XO9nr27WNBQ8izaTU0WJvSO4xB0ZKMC3TjJ0dM/ZynU874tKIp7CXTvLQNTWlVtoWbUhmm1WMWYgzSajlHQ2bMEbFEkVVYkl9KTeTl47P7LM/v7/XyPlsf88djWSQVqr9bjUnsGZ8UkDyqNx3QRXUWbk5qXbIxvcNj9zO1Xuq6USUhOSKgJkzKvzHQuWaMbigL8/mZFu5fFWX2GlBom+nocNnUDy9UAAiQhRMEVPu5C72KQNG4oSxpERWikxpwlMoCFM7u1UhqKJAgfSBlHppOrtH7txVMrutV+/3gU7znQOstXs2zTDy846YTAk678d5pXYJsv/+5LE74MYxhEGTRmXwyVB4MWkvzghtrb8FKY63MKWO/QOY2w5fyuhtZE/bDluau1iiva+U7e3L7NafP7N5mb7bfms1mt68+1zk1WV2Jp1pdCWlqtaeNIS1XWBSyg0SI31CZc8dFcRW1kl9DO1Q/n5O9cRG4FJduVwTTB0YpUgmkg1aNwPp4CSrGolulkcSsrbi91yAg5k1IR5l77Q5jRR6e1hf7ju7nXsV7P540mN+aszm7sur6q9r02GWlPRaLqJFm5pr34OM7cPr7a3pOGs/oW5hLTk8e8KTqtQNktEnMJaxTmOLQuHwhOpsfJ6D6dFNRidTObueu3zfn7f/9///3f/vFd9XmUXjO7dKSRcJhz4OtjLkFHagenj9FpaJSQ+KhkpLcJnDY7IpPG5fbVoBIZLRgC5gtLJFBIzfOzqrrxUPnDOMtg3JRlFgpVdLZwX5/pQ7lqvSRynhN7PWMvsfqgu8ptXqWvjK8rFrHtJepJFZI6wYwT1nF9CuReiiyKQ8uG8HnOglhVJTSToWfniiVaVGCrKgnKBDD1KcYqCRDeJ//uQxO4DGYoRBkylicLoQaEBkzM5SZBrcG9WibWEEyiBLVkE8mlbFX33x3z63/9+/+8N/j689KQsQdV3B3d7HjyRWCJCyvw3yhgtsBgtnyKiE9ZXcjO4q5wZl52zqxOIxWGCtTQWFRISzsibXCEwUWxRSxGQzK1DEGlDOTRnshYzoTa5UJRftEE1Ag+1KVp+kLJw47fYewKSPKwL+F6Vi1tA3bdHmKb1qv3e+b5tQ+EpgjA9ZLnTxRV3Oda3Cb55rFR1Fxds1mCqymbDOMg4eNeK7GzLIIquMOT2dasmR9mRETdKUbww2lLpThW4jqU5erbxCfmJ+3ilMYp6IHZYyD2DAcQHoSO4gCUfiRBRQcapGORlXT9XwEWonLJM30E/TTqrVWvsLCxp4+DvNBc0ip5NtbegSgHSuD8NCIyMZzogxjuNsnReVMy5AACGumIBEHAJJRkKpPaHjiJZrZM40tOLGXHb+qKupePbjD7CRruxLWjxWaIopouVqVl4ZviGmzB0DZgRO9mm6U2RSEozNoOLGXCW4saSLC4uenorZ1bs//uSxPCCGQYPBAwZ98MHwiCY9D84dFzLM9ssqOQ7OI6ey937uNI6WRffa+5oa5COMGChojOpIsxQesKFWLli/Bw8Fxw5juzNzg8OPbhg9zqZkacqqdNjOss6KTqATqXZ3Z6osvKKqY51otCmxjQpgShBzJHYnR2PB/lvMJWvnW3/piNb98nIzOzcsvzF2rqajd3lbVWW447w1nj3k72e/tbvz27J/OyfQRZ9du/O9PLP1ZW+lf5NH12pFZkzTE2rUoaWN/VqaRwOmMxfKmueTbm5bZnNfVoFMCMYznIP7rXz/fkPMNjv9b6zrErkx5j4fXZV1vSwnn64XmqIqWBgiRplMoV2tnQjKNTGpDeQlPlcpiSExL+VkUnC6KpXH0MBMHqznqhRZoaVyGqtEE6RxmGAex2WD7QleArnaoiSJwup1qcgBpHIOQw8adzKAgMgCLDeDgGKO+ZKq1UxY7XaDbLd85xDjap41PAh7/ib05LDWEQ8qKKDu4gLVcJTDuICk69WHaR8PFtcRTkywVQKzaZqDVHFgrAoMxcAAq0IpBXcdv/7ksTyAhg6EQUkofuDMsIfwYM++GhQwqhFJqYcIyAZODoRTPO03sOa221nPtBywRtx8tbiw1Zr3XLAnFh8/SNEdt5BS7BMdajUbg5K5ctaIciwoBDjlWz9gaL+hyGKdWljTEQgotyoRCKWDjQkYwiZ9l2JYYxiVWh5CUJAUZVHOXgvhK0flUt2xoBdWBwOLUXRxFUiRaPJE0mpFIxa60TFFHRZZiySVaVKykvvXupfUtqS6vS3bSX3a0o7W/062yDipPIZeZep7nOLmFFC0XGR+prrVqnYPNfTjtm2ze2JlyW/vP87bt+3Nb6rPSSDFc5GtyeQnzK2MqsaWWM8hLC1Vsc2ZCYS2kCUM0Q9l3kni/PQ52ZtVhgF8JeZJ0GQaROHhpKIkgsTBEfmChBGjqYhwj/bSxISTImavA4wUoP9uFmNoqDFJwVo1CfIS1YqMDIf6OybfTr/fX///9r6aZzM6Oh0rs3o/HTM5dy319fXLIjzWc+W3HaPNKz333SdjMUoJwW9yyh48Z271FB/e2sXOlbm0hhm16v5D1M5i8O/sMH/+5LE8QIZKg8Ax433wxRCH8EzP9ixnDtVlWGSypUo+cPhK0pul8lKSSVi4Vxk4qHk0DM2WDkJYDW0TBu0Urh1uMuX86q1WbuU+CtMZLxPomo2ylccWbIVGHRWDcBIR3V8p6Per2H3VfhWxO5rS1WXmIiJ8GtagNczTy9yeaDaz5uzCaqBaN3OZXRnWe8U5JrNRQG+Kfmf/IRd493tw+9JpSouJnReUXkNGlQGNC7WTKtEbB5PFC5OLFl8HPJJBa0VgskzSR7I2QhqHTQJIaXMdzG352M9+Yebaplluzj89YqVZfGK0a3i4fy+rjMtZqzFM+bvNw6yuUN1XlFnBbR0LiyZQrIspwWJzTKlGcpW0BKpXOKhziOuu9kr7x542YKncptFmLqkC3JIydhyfTwouI/qDAA7BkRHxcyDFyMvQPQBqubDD+fABAXY7yc75yUpmWZX3L0///MU1nr/Zx1P3P3O4xSaUyEYEZOylUdp6DGWkSkqVYRGDCEngzNDSQLUL49Eos9zJg8ZWxCfQKarJd0UcYeWotY1jYTVfKVfDlPy//uSxPAAV/4Q+gEzHwMUQh9kE2OgvSWqmeV/GmlfYaob1PYhUEvxWlL6wM6UTYy8bZmvxNhECNZVxCYPdFY7KJOuWH5IqurQ2zMXFTMgNW9uj9IUqAz6myBoqFdjMFOBqadDWlSIZqpMGa4ugmI/Bct+0X1+Qti6RKVi7VLVjJCsVTty3B+jAyCCSmEzKTvPIy7z/9/5/+vr6/1////r/6/+f////74+/jH9//neMfWqybhfPg+lJdQLemdap48K+8U3vFodKtc+9x/D/q+trwGGJuDmWmfi0e7q8OXNPvet7+a6zm2MfGq4rCgQHuXjpSzsEOKdTfFngqVxV1lWokMNBOq9rRhzn7lWuc60iTQiFsSSsLohaAPZnFgOk4TRLuc55IxXE1OZ+Wg3w3G8l5KkGjQHGAGuGoLuP4zwwAUImZSo4gpKwbBxl2EUO5ZSmgAAkAAKSA0GAHAAWAZXXtgRSzhCYKGfd+xYJcohoJLjT8DQocAgY0IRWKt6Y8EAUW0JRI15ca8NPaSg+84jFi0EyIAHczOkDRkBUoFBUMM4gf/7ksT0AFmSEPigpx0DKkIfsoLwACSqZgEOZcuW7VcZoOYNwDTAyhQbFiC11LHIZYBhanzOkUhwwsFBAOWIMBWcEUBaCCjItYgdxH0UoRQaEqokgFBZiQI6gCAiHeECoEKATcDy+gcXKzSY5ecunD9dFRlkpmGuSYAimLEQdLqNoYJBhUDVKD4gLDqMECxJCiWGN1IwPD8YuTECwqft53M4rIcqaVSGXV7VXn3alyjs1Kt+vlunzmvnY7TdfydcJ1pxtqWW6uw7Zq005RWZVMRXtSk5rCftYYVanaGTTSPMPswcJhSx1bC8qIBdtbazQqERlIgJUCgUMmsXh//////jsVvU0at4V7lLKb0Z5ep7sofb//////nMZ63ZtbpO09TtreVFlaYAQAAAAAAAA6MbEU1jdxweSSLbSTaWYqGgRcMVHDDOcxxhMTDS/ZjpYWBg0cWMmExEEDDAKMKGohGZmkBGJgs2g4AjDQoMAAYAgQySLzL0IMzEwxCETFQOMlh0UExiwFBUPA4eBxEEg6YoGpmsTmJAqCkQAh2udthkJGL/+5LE7wAsUi74uY0ABN+lo2c3wAChIYBBhiIRixcMVIwWRhhhCmJF8YFE5mtGmDFePBAxMHiIKmBwCPAFzjO5RMDgEFB8ePpk4XGAyGa3EZikpGdgiAiqYRDgwIH3LTorq7Qlq/dwIB4JEyUZgUDBx6MOAgLhsWMBCAjC4rHkwNDsCBQBEhQNx2JgYII+MEjadc8GAcABwcBYGMI0VgIBSYEgoZqvMIAVG4sBJfRg8EmCgoQhAQhCNd5/////+XsWZ3/////L/qtd0uPKos0f/WqAAAAAAwZAIwEA0wRCMGD8YqgGYLgKY3jwYGgQbMDSFyFPJ1XPiI2BQSpNmFYxhUXzAd7TYkkQwHlljAwEBouOyPQwoGzBITMBhkZEJgATGGheHCwxCSjdDUNGIYMJRhMDFAcMKCIx2LwCIxZTESeMSigzQajGQ1MMCcAhQMJZh8ImRTyIwuFAIOBwwsJzDYnMAjEwYQjKhIGmoZ2ShnZMGHh0Z5GYQCjFwHJigYaBYoFDNwSMZAwxQgDGIJMEAcycIjYD0M1AQw2MANFAAMSQ//uSxGgAKI0vJrneABQQJagTOcAAligBLxuIYdBBICm6mARIl2YCASw5hcRDREFhkGHMOexIBQwHmBQ2YhCJikBgEGjILZUGAAYASYa6VM2vmDAGTF8LA8FAxOAoA5g4Nl5ETQQMBABBwABYKFBBAx3MYCYuaYMDjmVf/////211/////+ChnI+f4AAAAAAAGIwMXIUxMZCNTMMCQicp6QLAhIge8g1Egu4mAhWZ2CSwQIbEUHWgTTEgBYl1GjCYAZ4JNEyMEzDJHGU0ECsMAIqWAgVFQFGchETExTUxUBAY+jHoFLVGETwQO4IS0IMDmkxSASgFGExGUEUvuJPZiQILJlYBZmQwBouCDoitYVDICfBgwRqVBB8MSAMwwUQFCEB5hwgEQ9FAASAI2cCJkqp4DGRuAhAgCC6eK1lY8JWSE4ISajrvsrpUwF/AJZKZmBgDA1AhKdp0ZQi8katwCgkgADW13Pg0+HlHTBYDAQaYcqR/nRUjxfZaAMPbVKsMf/////+x3//////3V7VyAAAANykLzPsv9hi8wEATCkvOZP/7ksQKANhtA0KdzYADASFoUcy/yE8yAHQ4CuA7z4KXLSFBqf0RmXBqdLpNGXMqZuQXDjThJllW61ROYt8FwwxFMPsZg4YeeXPM+ristXaaCCO9JIOhh34FZGDCc0uXMLDy5ijSqC2XAS3BB6Yv0mZjZdho0EJ6K3KDCogbctmQgb/uyu9QV1WvojAkWIhJpzk1oi/kRvNKcd2Yhrmr0DMNbae/taH4zMJCrrldutL24waKgAAKhITYNMS5lDlQ1k/lWL16cgMABdTQXNghnjY3dggQSc0OlzCICRxbspYsaOLDjI7N4rUiHzsufEICo44IwAZJH74wO3BeTHpWVAIX3NFoEeKrU35mnVm2RvUYGG4YD4lNySbmUbx4AmHAObDGK9pDfVibdu5h4IgQJnDyCChm/A6A1dsPVhKoBMGiIWhy83Gg1GKGm1fsZEMMgmIeaEbtUuEuIREzKr95xeG/9sLE9bzjEonraqKA9v7claZST5f4z5gc6PqrkujdUXR52/VCnAgAAGZ0uTYXyZemQYBguYiDeTq2RGNdKjS7YIf/+5LEDoDZFQ0/DvNpgyagp6HeajC1jBigKGxM8TBlrzR2dXriqZIAhpmDwusyiNpdupIzEgIMNWEMHy6TO2gz602euqASkoq4XJ4HjNIUABdEwkNNl3gQBr3UqYs8JANrUMECT9JIFJyELE49J2UFsDCgsySfAUOgPSEbO8r/s7YKrMa4HLPgV/26ZXZShwMKBYeqyp8pf/bBgQA/HIjC2myKu7oMHSYatTrLIelsjTaRbRyZW58E1f1TQC1jH6XnAAAP64bwO+6jzq2AkDTEJOjDpXDCAETAkAlgXKd1/3lAQ1mWsUl03baw5U1GGEAIBmGUUySPpbOCpyu9gJMSTAVrHnsxFlEbhTrwgaAgMJJgoWLNa8kK9j1AIJo5pzGzoaPBJ0Z9qSARMhBIYSDhomdGdgkHAYSDIQBk9yIIO8xUYII9F0TnCWIzd5l1v0IEx1j7QF7sGeVxL7QK5uxTB4w6sSo9X2VGFCO7DdqTzkKxlbWCiXF3TlkZjzTIaQZBRx2FTtB1//7GaoQACAAul/pl9JW1hU4EA4xLFw7CAcIH//uSxAuA2AEFPo7zTcMUIKfhzeOI0WAZSLYnVqKJmOA0Y25kDP21yS0TMXebkYjJYYGXWWEaa3F7guBQMKDA0rB0jdx6XKo2tSpNUCAsacCQL7vvOuGDAM7hKGTkqABwiaEw9IqFpVR9U5mOnhAZpC1aO7GUK0AQXBmQFB55MGjaW+btMFigw+Jow0CksMUszl2HSioxx3qm+VIg/woLZS6rye5W7MkMEkGgUjs0EazduVrlKFEOPLAv//wJGvAAATckysbqw2yBAWDAsZBoZqR4gUCK2sqVRnXDBAAMhi01tsQMAGkvm+ryVXXlxjgDoRSh6mFBggegRhVEQxohStml0VnvBZfKDHnCwgDlrAjiNRlzRFQl6TBAnOUDIBDFhC6Us1omCAGXEbsbScQJAaNI0ABg+1dR0ODl9GGYBZJwR0Ac5qafb3LSBigPHSsVqLF44vDGZAFId5HHaWt73yd4wKJtonVgh3bkvlZ1U8jnPpBjXOQ4w1CelzFYcnP//oYFsIAAADX2uvU6a5pe1h1zDBQzrUVTD0Ai+L9p8rnS8P/7ksQPgNlJBTyO83CDFKCnYd5mMMBQXMTgsOTUoHhyW409ZcgeRy4CMdkp5oUvpBoIFr6lvSEMmprIb+IJitoqWHGdtwa+OngRAsucWVPneBIEheZVPHtJsEOW65cZdg8HmMhgggDL7kmFQuEtiMACmpgoGLrjImca5l+HDSYa2sMSgixWWmPoy0IajLGYEypoAEBQPAztUsqx+rMIhspfKW0Mubx+W5SYy4LV6/GDbNNhuUL5TTeR4HDs//+7NsgABG7z8IiLoMzQSGAoJmNRLHjIvDwNq8cKOzzEUE4NRo5YLAxSCEHA0nTSrte+YQfM3B0uI5UMTjwQE3EEgQ8iTTAwCRHnaGiaSz5uRkUxkQwh6c6z6uMAxC4zSpjRgGEh0tVmaAyLlySgVGeKUcvEzXHvSuUipWCAyEAAxCsTZIUQE1y/zx0rElctqC8Zp9Ieqwt1qWSj37tRa85LX4If1wSABY0p5MxWJUcPgFNAxpdJDKwboy5AeYOqu5XWdy///qJT1fgAEACQtu4y7kyGdtcAIBmIj5HEIaLBs2jU80z/+5LEDgDZRP87DvNRgwciJ6HebbhNMwGAQxXIc7OEUeExpzQbT+xZS4KjkxKFXnsMHjbpM4RDMJI46IjDBwLTmbjD0peZ51qGbg07Mcr2mJQStgwaHTQzpHkQ5D87dpLxnAoXjq8IMagAIBZVCEEDQET3L6GAxGb0WRkMGK2oKLYY69qLbBzInV4I5Uvw1BTQ3bLuBwZ87Nh1o1AsUMSVHgrwOphm6buXEUAcSdWerPe77GWjGTmnZJMrhUrhMoeyNv3cAgjMJe8FtxnfwVXMFosBVrMHXtVeh32kQgxnjT/whXovyHc+rnZeKkMaLUP1m1hl7n9VKYvCZ0wgjwIgd3JVE22d8wGFzIwZclpky9T3US5zAwpNfhZNJ/ZXNyxOB4DC56H2YHDVEJAaxd6EKwUFGTwZh5LFlPKb07UJK0EwIMBS8pu1+pVpZE8sdTyhUduS6R2IdXgTAFPLrkIlMvexgg8ZNnd6ksqywwtswAiMLTBoeaQyh7npfKiYlcw////wttGRGAxTNGjrsS5sUyvAQV4I08Ot7WrpXvwhPMEO//uSxA6A1YURRI5rcUKsoikRvT54cnErNorPXFyKXuACXZQzmaS3Wa25LCzHDQ/6t6ERekopiXjh8eAW5XepLuc6YMOGRndpp6CIlL2eGYiHuTsibuxhyJZNJtmCw4VBnngadeaW0MUEIkRAVi25M9ctZw7dlWNmQXLltNBwa1iX0tJbhlcTjUzo2Y43F3WQGFKBaV4I0/sej+NRBI8/P///6a/NiEQAHbdlnTA052dQWh2JPobel4rgbdprpQ69wQmHgCqDzAYamaOPNFEL9k0Vo4/jMN3HQBmtRpgqdT69pZZMStNVEWXYzVNYlCZYBiuO6kjemZbm9I6IGOCLDfrxeCJwU+4gDE3ADCVrQbOQNDseUrCodoUgl87lEcIDZdZjVSk5EcILea3cjtiXSmJYoiv7BUBwc7z8xJd4sjV1AbgzPGKVXhzo6Xf//g7qigBQCDP5+rBzbKaM7EAAMgsobH61XWf5r7VFgxEEDJWcMEJy6T8z72z9BFzHBlCm9jUkUfkKwpwZYYCBQLny5Kp5O80JBxKurVjGACUyOJncef/7ksQpANXFDUSOb07Cv6GoUc1i2CUwDeaJRgRocJCwN+3Pm1ct7GxBMHta6Vr1oeg2HZWIyZQfjNP8giuL5jot1bctnpdlblTkw3fpKeU2YxBZe+MVZndHSy2MjpBm8PtWfWXQfCVtgUJbu2LGf/XtT0AIABVRryZaQLjlkHnWKZreJwUXBgVWtIYPa7A4kAThIpMxjJOl4rNHO+0QEhxOSL0TpzXYGMCCo28O4BbK5TxzVW45pOFiD+50t6y/xYInAFtYnW3o38lrdiDATGkWUfnjZO8j7rAAnEBiyZkHvS/UumVtBhgeJStya9zUGLYKMU9eK5cu0DhsOorM1Lf1KQutB6ezw5I60TMLQUV1+w9xwKymYNiiTboLdWtv4j2MgAAAL6kEegNwGvpUBUKwLFJhgFgkCLOn1kkEvozc0oP0wgRfmbbNXhx+RQeNEL0tWPUURgSkeAxbMIQNwB4vdr1ZXACVw2BWAaRGJ+vFsyF6PGYYfqKVH2uJKIRBwh6E+oEZAomwcYCFgmXYfhvttadpyU9BZM165PwNK7EtQab/+5LEQIDVvQlAju9OyrmhKBHN4eCa/WFS1jvjDZBrmMc1g0QIUzstw+km5Q6Aexr1otrkJYYjyJFqfDDKZiMbrBOSABAAdNTV+Lb2LHZILA834GDVwzQHJ0u9EYegB1zgKwAQQ7UBvtOwQ3chEiNTLkrOkMDyaNrCGJ6RkAUIghDaFU8ftqHmIuYYEzz5wx8/LomBEL9yabatyxpYEwShbI5T3QzAteHS+Q05TFy4dl8A2pGh8l0vXObmJqWPOoLLL8vh6WyirL4tG5yIZ27VC4y549a1SXaiDAMmCutnnonXomvL1OYEUrcxP4bktqdqfgDYADc8WVv37a0woBzWsWLOLyqUjZoWqQw83OSIWtDwBFMHbaQACY1RaPtJYGHKtLHCUQ6sjF3DwWELWnJXI30AMYjMWfG3kp5e0cv2mI9beSSGIDa2ZaoFIYE40/DGPRGCmcPKypy47JYYa619BxMeBZv40ySWORxcryznyidiXJx/vryCNxOenZHe5O41I9FME9mrtziy0DVPX8st4kMnOZQux2GT5541eSMAIACI//uSxFiA1X0JRI5vKQK3oOhRzWXYzbhRFiUZZcYGAx0ImgoPF2WTWXiYSFCEauOY0OWsLLjdHBQjInfDjS1xowuqavRwwW4MAgos12llsxcCgiknVZi9ty1RNOElWyr9c6Q3oWBGjsBLIgAFdN6Vv0hgMHgoFdLswxLtPWt8uCnTLKamwcBmzwp0zti/ZlN+bluOX/RuzA+dre7MZXmt91X55NSKCC+gQ4kUYqBbV+asAs8LMNs+rDXGjXzEsnAAAAB3IHcVrFdrCaZgh6HAh+DQAPC9/IJgJ2TAp4OijNXynav1XWXWBgDNmEJC2KTsAMkaOOBYwQtVtQ7OXIbpbxu0LCW52UU8OPqF82KvtTfArnscCLhN1nsrcZyWg0hUwCBnHeaPwC6bZl5kR0/Rths08gVWEiIJh6HuyG9K36iFNLP/4gxK1nh/9pCyEXjlzK7g6Jo0iTs3TWL0agEwcsSK00Lv3e3oMkFlkBmU067+UK8h0AhTHGHQ7D48Xnt66aCQwyZTmpoLZpDg4BSgjyyxRoHXlLlns3LE84wDSU9N+P/7ksRyAdWZCT0OZ1dCtKEnIc3p2IgNfGM/GIy6hpnLy/RQXcuUhoizE6GH28pndbuBOosZYREIjDEkfUzJyq/UcXG2KVykABggNCo9Tbj08XsDjL0RmXT1p/GZzkrjEh/PN+1+4/hNyz0tFjxvO1eymEPx6SnzDDrOBTPg5g2kWXOUcxOVJhTuWU3sAAAAfB3bCji738X2WL8b/CJCDygjNq+zoqKCNgmWhkjLFlmEQBcZlpg8HAsfM2n4cjrGWRAAoiUQL0wO7P25oveZbAytcMxbCNaS0MEWTTU9lnSl3xD4j+y1hkngZ2C0hvEtRQlMphazVQPAbxQmxM35RZiYXQ5r/Sqt8ByBT30e5XQY22j0veU05jdXk31TKrZm5SSlFsr+i8oqRJQ8S2B2qDZ1O7yjDbTVgIz0Lavo4LZ3kCm0KScVA6UEuMwRVfogaIG8rySBEBNiVuAFTWcDBDBpBEoyqjGxwfOME3yp4e+bhglzLsQzWfW7fyXcGLRakhyMzLdRAKdQLuSp2mXNYyGUEFlTOkh83jiKLoJldsQeBqn/+5LEi4HVbQU5DmcYSosg5uHN5kgudOaaq8d7Kdi+q6ekihzKtL8pRTvNCt44x7bc9Utel/45AK8YZhrU9SxdDqG0tNk97/oZ6LVOKkwAAACMtefPJVBob0GBVTHuwESDcMR8Xdyo0EwLJzwQPW46hKCkoYBmzAbZOsiRNd8YAiCOqQqRpmkdNtmMvoH/EE0WIS2md6F4va/4siifsHXfMoLJriylQlxxgMLAXySuEAot8LA3/bZrLWy/CdSm6lL5J1T7TpOMgV11qeVxK62RW5m8VtTr8QbDcrlFq7Tckt1ecjfW1Et9iDizLAn6ltecZOjua4KoJCqL8JmjJIMgibDHXcRZJVAgGaQauhgIgZJiOXG7ytgqAZhK7JowErgOQDQEb1qKQxjcE5oeASoYjL4KT1YEZRhokKfly7Xgl1oKXg4VxOP18sZUXFX9UsvbfbkWxMVQu2xRlAhHTMpmomc6pkMhpOlwou/zFzUNFA2LMScRrME0CHRvpzlcUMjMQf58KxdynVmQsCZX/3b15o02s2ke4PDuR6uOJn2pU+oi//uSxKqB1h0BMQ7zR0q0ICXV3L5oUjVXEiMpFa1HIAAEgfhpsbcRL8wIAoyf0oio4IBUxbARxKrMACAJkExpmQBocBidEuRRXKKAoYcmIZ/gU1WCmmOE2NdBtETWhmo4EKg9+1tArcutTcMUEsLZJ1tJuOw7cCCMT0qsZSqZlbAWFDxiUCM4s+G2HhYLY6QsCDqvtFGAFzYUnKwVUFppapGezU+vSHKWYcZYKefCNwBUMEaZVKCTimSI19kICJ6cNJFpTBggsnKZPAfoi1MpcZcziJnA4FTHWMjaUHh4PDokC9rtOSoMabaeZCJDFKG3Vy7LdjInD4slrvo6UMvlAqnA+itLXWY1GonMlkoblc3a3D0xB7jQ07qitGHAQ2WY05OYYHmuMYIFnEWgsOlLTF3EF0TG4FunIV4XcQAK4fxLZx1jJkq3Pe7L6tcgR+GyyBZsYhqHmwWpTF7lmbfWDX8jsbk+bEakRlFzOZisOvzKYzIKStJonJufOAQBYfcxy4q24QGDJMAPBoYOGIGGRCAYM+yhwMYA1miwkTibUl5QS//7ksTCAdXI/yqu4ZOCuqDkwd1hIC9S1+o/DXVZpSiLBiaTksxa5TJesxahAjTmbwG9r/vGvFYRlUplQjYvtU6Co6QBBIlIrRASOmIvN7gc1Gx+0vUzCYICKos9SE4ty2d/XjZ2wg5JixHSSo0lSWE0A0ZT9MMuDmOVjhPjSalMVR3mUr4yOP585K9ZzRQP1InnM8k4tqNOueIwKAACwDUjigL+teXs1wAiN6oyyBurawp/VHmd0x1J5zUEdrUK6fOlelHafKWEfJ8PoqeUTXAa3WpG5yTsGRxV8QYSqF+LALET1pO4GUIyIaUjMBaD8FuDjchYyRKAuokpPksexlGBCFAbAmBKCqEVCbhqRKFSJiEuifTYlaWTQ+OxtLOrldFGK6BrB3586IDkNmzp8XUBinmDPSzQkCm0VUxBTUVVVVUAAABw8Q3SsLVIVQC4sedMsqn+kymNL5KoKxhbxdVpa1Za0pY0bpKsqjz0v4+a5WCySD3dbqzXOo5VH9hkTq7mnCft+ZVAMUnH6Qmq0LqhpqqSIXE1a+X2SaMDxpBtoLP/+5LE2gCVfQMiDmHvyoEgpSmHpfrOXQqM6LUoLbNuiq4sITGkjKl1ZxGGFhmnOjBsCyVrr8wE40lBoYBoEboWGiEPUOiw9kPQbHhzYqtFFh6UXcCxwgiKHQ////9YWrlvbjvqLho47o9yFkbBLStXqr7tTRLYx/MquzsRRRTlp1IRg4XBWnUdK0g4DikCgREAiEQekbTP8nQiJAnNNlkuSmnNr2whic0wvI4iT+wUVYrUNr1JuSIqZRPzGlUUJKwkysKRscbg9gmRUts5H8NRSDyplChp5xaLNIXYmwzqIuh5UqQTRE0SJtM/RWdLSMGtURCmEkoGyiJVGuSsKl0IhLEM44waQqvERplRZtlVzZWClTYNykjKniZrnVktxmaTzsWlWKplmb49u4jqttWqAZ7z5g3MQgRM0EBIwABSyyApQJibXVkT9xjsgBcHDwMCYXTxQmEl9KWhUWb8eOiM3RpIVk+GCNeVXVGHtLQHqhpU4Ouu8wpIVlQgSGViAkSJVILEg8amsSahMmfEzaRZl7CFCZRKaGCJ5wQAws+hQ2GV//uSxPaCGMGXDG3hEcrQtF9dx6QIRqMB2ZaBLNks9ivMUT25kCJLYYwLCHGCQ+khYUlhUgZQ8gOeCwieSL8+mORRMFD8ZFVIISpAhViql1KRITxzG2SCRFRYozI6UU5isbaY740mTGsQB8KUUKVABazGlBXIBGEYIcakMkqiKpk0RWJW13HmXKOiCCJ2RRCK4ekoriKmSFoqrFRJWKiSvCQYmEnHhJxQUCkAoFQSBVonHhJx4ScYFGoJGoJAtonJkSrItAUbCQKpISsicmRKsJKgKLUSNVRq5OTIlWRKgkWokapISsiKWRKWRMgkWgSLRJFpGlLIlJkTIBj1Ei0aLSk5ZExZGFA1qJFjSQGFEShxExYKYoBHqBjwk48KNKHETEgVBEGWKooxIJEikSxUGjVFZQREsNJRqioEKkxBTUUzLjEwMKqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqv/7ksT/gxlpnuxOMS3LNjRdyZYZoaqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqggQABJSbkM8BFERILZgbAc9ejQ2zO68TvyaXWeGBAxApUZUWGsNWp6xyFBYnKhiQwN5Y5CgoKWWD0Kyc4XCbKJVJKcJwaQrJpwnCbKJU4kupNhpCRHU1F2G2URCcSXUbc0hIjqai7D2URCcSXUbc0hIjp0ojQHzIqEI0cLoEZ4mFIiGTpRGwfJRUIRo4XQNniYUiIZOlEbB8lFQhGjhdA2eJhSRDJ0ojYPkoqIRo4XgslK1DlgmiIslK1DkoTREWCStQ5KVkkxBTUUzLjEwMKqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqr/+5DEnIPYuaSrTA0tyAAANIAAAASqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqo="))
					end
					return loader(file)
				end)
				if not ok then return end
				sound=make("Sound",{Name="OrbitCoreHonk",SoundId=asset,Volume=.7,Looped=false},core)
			end
			sound.TimePosition=0
			sound:Play()
		end)
	end
]====]},
{At=3038000,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.32",BuildText=_G.TheBestTools.Build,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.33",BuildText=_G.TheBestTools.Build,
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  assert(source:sub(start,start+#edit.Old-1)==edit.Old,"TheBest core honk patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+#edit.Old
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyCoreHonkPatch(main)
local function applyCosmeticCatalogPatch(source)
 assert(#source==3082005,"TheBest cosmetic catalog patch: unexpected source size")
 local edits={{At=262097,Old=[====[					["Misc"] = "\208\160\208\176\208\183\208\189\208\190\208\181",
]====],New=[====[					["Aurora Night"] = "Северное сияние",
                    ["Custom Stands"] = "Кастомные стенды",
                    ["CUSTOM STANDS"] = "КАСТОМНЫЕ СТЕНДЫ",
                    ["Misc"] = "\208\160\208\176\208\183\208\189\208\190\208\181",
]====]},
{At=428823,Old=[====[ local captured=_G.TheBestCapturedSkinInfo and _G.TheBestCapturedSkinInfo[skinName]
 if captured then
]====],New=[====[ local captured=(_G.TheBestCustomStandFiles and _G.TheBestCustomStandFiles[skinName]) or (_G.TheBestCapturedSkinInfo and _G.TheBestCapturedSkinInfo[skinName])
 if captured or standName=="Custom Stands" then
]====]},
{At=429101,Old=[====[  badge.Text="LOCAL MODEL";badge.TextColor3=T.textDim;badge.TextSize=15
]====],New=[====[  Library.Localization.SetText(badge,standName=="Custom Stands" and not captured and "CUSTOM STANDS" or "LOCAL MODEL");badge.TextColor3=T.textDim;badge.TextSize=15
]====]},
{At=836080,Old=[====[]====],New=[====[SKYBOX_PRESETS["Aurora Night"]={SkyboxLf={hash="54b0db86c2405a711d409cfa534db6611d399c94d8997b23e31d3e3adae66471",bytes=227304,url="https://raw.githubusercontent.com/BestRegards05/BestHub/main/thebest/skyboxes/aurora-night/54b0db86c2405a711d409cfa534db6611d399c94d8997b23e31d3e3adae66471.b64"},SkyboxBk={hash="bc0573ff239868271cd006243d114b6f8bd45001e2807438e26d0ad363766619",bytes=224280,url="https://raw.githubusercontent.com/BestRegards05/BestHub/main/thebest/skyboxes/aurora-night/bc0573ff239868271cd006243d114b6f8bd45001e2807438e26d0ad363766619.b64"},SkyboxRt={hash="f0f1bd556b537a6565be38a8a269975de6875d44c88dbab539d0b7a45bf67c66",bytes=225439,url="https://raw.githubusercontent.com/BestRegards05/BestHub/main/thebest/skyboxes/aurora-night/f0f1bd556b537a6565be38a8a269975de6875d44c88dbab539d0b7a45bf67c66.b64"},SkyboxFt={hash="a772da01e9ff0b9167fc96053d85bf67b20afc2b7cb809e95902a39feeb14297",bytes=224958,url="https://raw.githubusercontent.com/BestRegards05/BestHub/main/thebest/skyboxes/aurora-night/a772da01e9ff0b9167fc96053d85bf67b20afc2b7cb809e95902a39feeb14297.b64"},SkyboxUp={hash="45fde7e3dc28f9c6d9e3154704df6c352b5e76752a5fe12243cd5b0ff869132d",bytes=318842,url="https://raw.githubusercontent.com/BestRegards05/BestHub/main/thebest/skyboxes/aurora-night/45fde7e3dc28f9c6d9e3154704df6c352b5e76752a5fe12243cd5b0ff869132d.b64"},SkyboxDn={hash="8c2efae9a16ac4d9f29333c7aaac5e398b9f42e919f6a6931f7028c164d13727",bytes=159473,url="https://raw.githubusercontent.com/BestRegards05/BestHub/main/thebest/skyboxes/aurora-night/8c2efae9a16ac4d9f29333c7aaac5e398b9f42e919f6a6931f7028c164d13727.b64"}}
]====]},
{At=836726,Old=[====[  if not isfile(file) then writefile(file,decodeBase64(record.data)) end
]====],New=[====[  if not isfile(file) then
    local encoded=record.data or game:HttpGet(record.url)
    local decoded=decodeBase64(encoded)
    assert(not record.bytes or #decoded==record.bytes,"Skybox image download is incomplete")
    writefile(file,decoded)
   end
]====]},
{At=839798,Old=[====[			{"Default","Alien Horizon","Cloud Sea","Peach Dawn","Moonlit Clouds","Deep Stars","Milky Way","Silent Cosmos","Violet Orbit","Spiral Galaxy","Amber Nebula","Black Hole","Sunset Clouds HD"},
]====],New=[====[			{"Default","Alien Horizon","Cloud Sea","Peach Dawn","Moonlit Clouds","Deep Stars","Milky Way","Silent Cosmos","Violet Orbit","Spiral Galaxy","Amber Nebula","Black Hole","Sunset Clouds HD","Aurora Night"},
]====]},
{At=2875407,Old=[====[		local standSkinEntries = {}
for _, entry in ipairs(_G.TheBestStandCatalogEntries or {}) do
 local hasSkin=false
]====],New=[====[-- Keep imported cosmetics together without changing their original stand mapping.
local customStandFiles=table.clone(_G.TheBestCapturedSkinInfo or {})
local eclipseFile="captured-eclipse-f29557b10817e577773c3e5bfd7f82fcd87f7bbd995a8fa254a050633351ad78.ssoc"
customStandFiles[eclipseFile]={name="Eclipse",stand="Star Platinum"}
_G.TheBestCustomStandFiles=customStandFiles
local customSkins={"None"}
local seenCustom={}
local standSkinEntries={}
for _,entry in ipairs(_G.TheBestStandCatalogEntries or {}) do
 local regular=table.clone(entry)
 regular.Skins={"None"}
]====]},
{At=2875622,Old=[====[  if type(value)=="string" and value~="" and value~="None" then hasSkin=true;break end
]====],New=[====[  if customStandFiles[value] then
   if not seenCustom[value] then
    seenCustom[value]=true
    table.insert(customSkins,{Name=customStandFiles[value].name,Value=value})
   end
  elseif type(value)=="string" and value~="" and value~="None" then
   table.insert(regular.Skins,skin)
  end
 end
 if #regular.Skins>1 then table.insert(standSkinEntries,regular) end
end
table.insert(customSkins,{Name="Eclipse",Value=eclipseFile})
table.insert(standSkinEntries,{Name="Custom Stands",Skins=customSkins})
do
 local resolve=_G.TheBestResolveCatalogSkin
 local available=_G.TheBestCatalogIsAvailableFile
 local unconfirmed=_G.TheBestCatalogSkinUnconfirmed
 _G.TheBestCatalogIsAvailableFile=function(file)
  return file==eclipseFile or available(file)
 end
 _G.TheBestCatalogSkinUnconfirmed=function(stand,skin)
  if customStandFiles[skin] then return false end
  return unconfirmed(stand,skin)
 end
 _G.TheBestResolveCatalogSkin=function(stand,skin)
  local custom=customStandFiles[skin]
  if custom then stand=custom.stand end
  if skin~=eclipseFile then return resolve(stand,skin) end
  local ok,err=pcall(function()
   if _G.TheBestStandModelDataCache[skin] then return end
   local path="ssoc_skins/"..skin
   local data
   if isfile(path) then data=HttpService:JSONDecode(decodeData(readfile(path))) end
   if type(data)~="table" or not data.Head or not data.UpperTorso then
    local raw=game:HttpGet("https://raw.githubusercontent.com/BestRegards05/BestHub/main/thebest/models/eclipse/f29557b10817e577773c3e5bfd7f82fcd87f7bbd995a8fa254a050633351ad78.json")
    assert(#raw==285016,"Eclipse download is incomplete")
    data=HttpService:JSONDecode(raw)
    assert(type(data)=="table" and data.Head and data.UpperTorso,"Invalid Eclipse model")
    writefile(path,encodeData(raw))
   end
   _G.TheBestStandModelDataCache[skin]=data
  end)
  if not ok then return nil,tostring(err) end
  return skin
]====]},
{At=2875714,Old=[====[ if hasSkin then table.insert(standSkinEntries,entry) end
]====],New=[====[]====]},
{At=2875882,Old=[====[			print("[DEBUG.2924] st: " .. stand .. " | sk: " .. skin)
]====],New=[====[			local custom=_G.TheBestCustomStandFiles and _G.TheBestCustomStandFiles[skin]
            if custom then stand=custom.stand end
]====]},
{At=3068222,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.33",BuildText=_G.TheBestTools.Build,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.34",BuildText=_G.TheBestTools.Build,
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  assert(source:sub(start,start+#edit.Old-1)==edit.Old,"TheBest cosmetic catalog patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+#edit.Old
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyCosmeticCatalogPatch(main)
local function applyRollbackHonkPatch(source)
 assert(#source==3086496,"TheBest rollback honk patch: unexpected source size")
 local edits={{At=262097,Old=[====[					["Aurora Night"] = "Северное сияние",
                    ["Custom Stands"] = "Кастомные стенды",
]====],New=[====[					["Custom Stands"] = "Кастомные стенды",
]====]},
{At=836499,OldBytes=1605,Prefix=[====[SKYBOX_PRESETS["Aurora Night"]={SkyboxLf={hash="54b0db86c2405a71]====],Suffix=[====[a16ac4d9f29333c7aaac5e398b9f42e919f6a6931f7028c164d13727.b64"}}
]====],New=[====[]====]},
{At=838750,Old=[====[  if not isfile(file) then
    local encoded=record.data or game:HttpGet(record.url)
    local decoded=decodeBase64(encoded)
    assert(not record.bytes or #decoded==record.bytes,"Skybox image download is incomplete")
    writefile(file,decoded)
   end
]====],New=[====[  if not isfile(file) then writefile(file,decodeBase64(record.data)) end
]====]},
{At=842002,Old=[====[			{"Default","Alien Horizon","Cloud Sea","Peach Dawn","Moonlit Clouds","Deep Stars","Milky Way","Silent Cosmos","Violet Orbit","Spiral Galaxy","Amber Nebula","Black Hole","Sunset Clouds HD","Aurora Night"},
]====],New=[====[			{"Default","Alien Horizon","Cloud Sea","Peach Dawn","Moonlit Clouds","Deep Stars","Milky Way","Silent Cosmos","Violet Orbit","Spiral Galaxy","Amber Nebula","Black Hole","Sunset Clouds HD"},
]====]},
{At=3024493,Old=[====[					local file="thebest/freddy-honk-098a50138504.mp3"
]====],New=[====[					local file="thebest/freddy-honk-9d7a1e5e579d.mp3"
]====]},
{At=3024618,OldBytes=29367,Prefix=[====[						writefile(file,decodeBase64("SUQzAwAAAAAIQFRZRVIAAAAGAAAAM]====],Suffix=[====[qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqo="))
]====],New=[====[						writefile(file,decodeBase64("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qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqN6+iQy+J/TM2fkpMQU1FMy4xMDCqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqr/+5LEPoPBUAYAD3gAIAAANIAAAASqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq"))
]====]},
{At=3072713,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.34",BuildText=_G.TheBestTools.Build,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.34-r1",BuildText=_G.TheBestTools.Build,
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest rollback honk patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyRollbackHonkPatch(main)
local function applyCapturedHUDPatch(source)
 assert(#source==3067059,"TheBest captured HUD patch: unexpected source size")
 local edits={{At=43510,Old=[====[]====],New=[====[	classicGameHUDEnabled = false,
]====]},
{At=262232,Old=[====[]====],New=[====[                    ["Classic Game HUD"] = "Старый HUD игры",
                    ["Classic HUD is off."] = "Старый HUD выключен.",
                    ["Original captured HUD enabled."] = "Включён оригинальный сохранённый HUD.",
                    ["Classic HUD could not be loaded."] = "Не удалось загрузить старый HUD.",
]====]},
{At=763150,Old=[====[]====],New="\n"..[====[
do
local function createCapturedHUD(deps)
 local root,widgets,heartbeat,changed,hidden,rows=nil,nil,nil,{}, {},{}
 local generation,elapsed,rowElapsed,sourceElapsed=0,0,0,0
 local stopped=false
 local classes={ScreenGui=true,Frame=true,ScrollingFrame=true,ImageLabel=true,TextLabel=true,UITextSizeConstraint=true,UIGradient=true}
 local function enum(value)
  local group,item=tostring(value):match('^Enum%.([^%.]+)%.(.+)$')
  assert(group and Enum[group][item],"Invalid captured HUD enum")
  return Enum[group][item]
 end
 local function unpackValue(value)
  if type(value)~="table" or not value.__t then return value end
  local kind,v=value.__t,value.v
  if kind=="Enum" then return enum(v)
  elseif kind=="Vector2" then return Vector2.new(v[1],v[2])
  elseif kind=="Color3" then return Color3.new(v[1],v[2],v[3])
  elseif kind=="UDim" then return UDim.new(v[1],v[2])
  elseif kind=="UDim2" then return UDim2.new(v[1],v[2],v[3],v[4])
  elseif kind=="Rect" then return Rect.new(v[1],v[2],v[3],v[4])
  elseif kind=="Font" then return Font.new(v.Family,enum(v.Weight),enum(v.Style))
  elseif kind=="NumberSequence" then
   local points={};for _,p in ipairs(v) do table.insert(points,NumberSequenceKeypoint.new(p.Time,p.Value,p.Envelope or 0)) end
   return NumberSequence.new(points)
  elseif kind=="ColorSequence" then
   local points={};for _,p in ipairs(v) do table.insert(points,ColorSequenceKeypoint.new(p.Time,Color3.new(p.Color[1],p.Color[2],p.Color[3]))) end
   return ColorSequence.new(points)
  end
  error("Unsupported captured HUD value: "..tostring(kind))
 end
 local function build(data)
  assert(type(data)=="table" and data.schema==1 and type(data.nodes)=="table" and #data.nodes<=100,"Invalid captured HUD template")
  local objects={}
  local ok,result=pcall(function()
   for _,node in ipairs(data.nodes) do
    assert(classes[node.class] and type(node.id)=="number" and not objects[node.id],"Invalid captured HUD object")
    local object=Instance.new(node.class);objects[node.id]=object;object.Name=node.name
    for property,value in pairs(node.properties or {}) do
     if property~="Parent" and property~="Name" and not (property=="Font" and node.properties.FontFace) then
      local assigned,why=pcall(function()object[property]=unpackValue(value)end)
      if not assigned then error(node.name.."."..property..": "..tostring(why)) end
     end
    end
   end
   for _,node in ipairs(data.nodes) do if node.parent then objects[node.id].Parent=assert(objects[node.parent],"Missing HUD parent") end end
   local gui=assert(objects[data.root]);assert(gui:IsA("ScreenGui"))
   gui.Name="TheBestCapturedClassicHUD";gui.ResetOnSpawn=false;gui.Enabled=true;gui.DisplayOrder=4
   gui:SetAttribute("TheBestCapturedClassicHUD",true)
   local indicators=assert(objects[data.targets.indicators])
   local list=assert(objects[data.targets.playerlist])
   local template=assert(objects[data.targets.template]);template.Visible=false
   local bars=assert(indicators:FindFirstChild("Bars"))
   return {Root=gui,Indicators=indicators,List=list,Template=template,Header=list:FindFirstChild("Indicators"),
    Health=assert(bars:FindFirstChild("Health")),HealthLost=bars:FindFirstChild("HealthLost"),
    Experience=assert(bars:FindFirstChild("Experience")),HealthLabel=bars:FindFirstChild("HealthLabel"),Level=indicators:FindFirstChild("Level"),
    Timer=indicators:FindFirstChild("MultiTimer"),FullWidth=data.fullBarWidth,RowStep=data.rowStep or .085}
  end)
  if not ok then for _,object in pairs(objects) do object:Destroy() end;error(result) end
  return result
 end
 local function restoreNative()
  for object,state in pairs(hidden) do
   state.Connection:Disconnect()
   if object.Parent then object.Visible=state.Visible end
  end
  hidden={}
 end
 local function stop()
  if heartbeat then heartbeat:Disconnect();heartbeat=nil end
  for _,connection in ipairs(changed) do connection:Disconnect() end;changed={}
  restoreNative()
  if root then root:Destroy() end
  root=nil;widgets=nil;rows={}
 end
 local function nativePanels()
  local gui=deps.Gui();local hud=gui and (gui:FindFirstChild("HUD") or gui:FindFirstChild("MainHUD"))
  if not hud then return end
  local main=hud:FindFirstChild("Main")
  local indicators=main and (main:FindFirstChild("Indicators") or main:FindFirstChild("Indicators",true))
  local list=hud:FindFirstChild("Playerlist") or hud:FindFirstChild("PlayerList") or hud:FindFirstChild("Leaderboard",true)
  if indicators and list and indicators:IsA("GuiObject") and list:IsA("GuiObject") then return hud,indicators,list end
 end
 local function hideNative(object)
  if hidden[object] then return end
  local state={Visible=object.Visible,Writing=false};hidden[object]=state
  state.Connection=object:GetPropertyChangedSignal("Visible"):Connect(function()
   if state.Writing then return end
   if root and object.Visible then state.Visible=true;state.Writing=true;object.Visible=false;state.Writing=false end
  end)
  state.Writing=true;object.Visible=false;state.Writing=false
 end
 local function bindNative()
  local hud,indicators,list=nativePanels()
  if not hud then return false end
  for object,state in pairs(hidden) do
   if object~=indicators and object~=list then
    state.Connection:Disconnect();if object.Parent then object.Visible=state.Visible end;hidden[object]=nil
   end
  end
  hideNative(indicators);hideNative(list)
  widgets.Source=hud;widgets.SourceIndicators=indicators
  root.Enabled=not hud:IsA("ScreenGui") or hud.Enabled
  return true
 end
 local function stat(subject,name,fallback)
  local stats=subject:FindFirstChild("PlayerStats")
  local value=stats and stats:FindFirstChild(name)
  return value and value.Value or fallback
 end
 local function setText(label,value)if label and label.Text~=value then label.Text=value end end
 local function setBar(bar,ratio)
  if not bar then return end
  local size=bar.Size;local width=widgets.FullWidth*math.clamp(ratio,0,1)
  if math.abs(size.X.Scale-width)>.000001 or size.X.Offset~=0 then bar.Size=UDim2.new(width,0,size.Y.Scale,size.Y.Offset) end
 end
 local function format(value)
  return math.abs(value-math.floor(value+.5))<.001 and tostring(math.floor(value+.5)) or string.format("%.1f",value)
 end
 local function updateBars()
  local hp,maxHP=deps.Health(deps.Player)
  if type(hp)=="number" and type(maxHP)=="number" and maxHP>0 then
   setBar(widgets.Health,hp/maxHP);setBar(widgets.HealthLost,hp/maxHP)
   setText(widgets.HealthLabel,"H E A L T H - "..format(hp).."/"..format(maxHP))
  end
  local level=tonumber(stat(deps.Player,"Level",1)) or 1
  setText(widgets.Level,tostring(level))
  local xp=tonumber(stat(deps.Player,"Experience",0)) or 0
  local maximum=tonumber(stat(deps.Player,"MaxExperience",level*50)) or level*50
  setBar(widgets.Experience,maximum>0 and xp/maximum or 0)
  if widgets.Timer then
   local timer=widgets.SourceIndicators and widgets.SourceIndicators:FindFirstChild("MultiTimer")
   widgets.Timer.Visible=timer~=nil and timer.Visible
   if timer then setText(widgets.Timer,timer.Text) end
  end
 end
 local playersDirty=true;local players={};local layoutHeight
 local function updateRows()
  if playersDirty then
   players=deps.Players:GetPlayers();table.sort(players,function(a,b)return a.Name:lower()<b.Name:lower()end);playersDirty=false
  end
  local present={};local list=widgets.List;local template=widgets.Template
  local height=list.AbsoluteSize.Y
  if height<=0 then height=math.max(1,deps.ViewportHeight()*list.Size.Y.Scale+list.Size.Y.Offset) end
  local rowSize=template.Size;local rowPosition=template.Position
  local rowHeight=height*rowSize.Y.Scale+rowSize.Y.Offset
  local start=height*rowPosition.Y.Scale+rowPosition.Y.Offset
  local step=height*widgets.RowStep
  if layoutHeight~=height and widgets.Header then
   local header=widgets.Header;local size=header.Size
   local original=widgets.HeaderHeight or size.Y;widgets.HeaderHeight=original
   header.Size=UDim2.new(size.X.Scale,size.X.Offset,0,height*original.Scale+original.Offset)
  end
  layoutHeight=height
  for index,subject in ipairs(players) do
   present[subject]=true
   local record=rows[subject]
   if not record then
    local row=template:Clone();row.Name=subject.Name;row.Visible=true;row.Parent=list
    record={Frame=row,Name=row:FindFirstChild("PlayerName"),Gang=row:FindFirstChild("GangName"),Prestige=row:FindFirstChild("Prestige")};rows[subject]=record
    for _,name in ipairs({"PlayerNameRanked","PlayerRank"}) do local label=row:FindFirstChild(name);if label then label.Visible=false end end
   end
   record.Frame.Size=UDim2.new(rowSize.X.Scale,rowSize.X.Offset,0,rowHeight)
   record.Frame.Position=UDim2.new(rowPosition.X.Scale,rowPosition.X.Offset,0,start+(index-1)*step)
   local config=deps.Config();local localOverride=subject==deps.Player and config.playerListIdentityEnabled
   local name=localOverride and tostring(config.playerListCustomName or "") or ""
   local gang=localOverride and tostring(config.playerListCustomGang or "") or ""
   if name=="" then name=subject.Name end
   if gang=="" then gang=tostring(stat(subject,"Gang","Gang-less")) end
   if gang=="" or gang=="None" then gang="Gang-less" end
   setText(record.Name,name);setText(record.Gang,gang)
   local prestige=tonumber(stat(subject,"Prestige",0)) or 0
   setText(record.Prestige and record.Prestige:FindFirstChild("TextLabel"),({[0]="0","I","II","III"})[prestige] or tostring(prestige))
  end
  for subject,record in pairs(rows) do if not present[subject] then record.Frame:Destroy();rows[subject]=nil end end
  local canvas=math.max(height,start+#players*step+rowHeight)
  list.CanvasSize=UDim2.new(0,0,0,canvas)
 end
 local function enable(value)
  generation+=1;local operation=generation
  if not value then stop();return true end
  if stopped then return false,"HUD controller stopped" end
  if root then return true end
  local ok,result=pcall(function()
   local data=deps.Template()
   if generation~=operation or stopped then return "cancelled" end
   local loaded=build(data)
   if generation~=operation or stopped then loaded.Root:Destroy();return "cancelled" end
   widgets=loaded;root=loaded.Root
   if not nativePanels() then error("Current HUD panels were not found") end
   root.Parent=assert(deps.Gui(),"PlayerGui is not ready")
   bindNative();playersDirty=true;layoutHeight=nil;elapsed=0;rowElapsed=0;sourceElapsed=0
   updateBars();updateRows()
   table.insert(changed,deps.Players.PlayerAdded:Connect(function()playersDirty=true end))
   table.insert(changed,deps.Players.PlayerRemoving:Connect(function()playersDirty=true end))
   heartbeat=deps.Heartbeat:Connect(function(dt)
    if not root then return end
    elapsed+=dt;if elapsed<.25 then return end
    local delta=elapsed;elapsed=0;rowElapsed+=delta;sourceElapsed+=delta
    if sourceElapsed>=1 then sourceElapsed=0;root.Enabled=bindNative() end
    updateBars()
    if rowElapsed>=1 then rowElapsed=0;updateRows() end
   end)
   return true
  end)
  if not ok then stop();return false,tostring(result) end
  if result=="cancelled" then return false,"cancelled" end
  return true
 end
 return {SetEnabled=enable,Cleanup=function()if stopped then return end;generation+=1;stopped=true;stop()end}
end

 if type(_G.TheBestCapturedHUDCleanup)=="function" then pcall(_G.TheBestCapturedHUDCleanup) end
 local template
 local function loadTemplate()
  if template then return template end
  local file="thebest/classic-hud-c9cf4befa6eaf819773be5a3518bb95051105cd4d2919df662838a8b705f14ee.json"
  local function parse(raw)
   assert(type(raw)=="string" and #raw==43049,"Captured HUD download is incomplete")
   local data=game:GetService("HttpService"):JSONDecode(raw)
   assert(data.schema==1 and #data.nodes==38,"Invalid captured HUD data")
   return data
  end
  if type(isfile)=="function" and isfile(file) then local ok,data=pcall(function()return parse(readfile(file))end);if ok then template=data;return data end end
  local raw=game:HttpGet("https://raw.githubusercontent.com/BestRegards05/BestHub/main/thebest/hud/classic/c9cf4befa6eaf819773be5a3518bb95051105cd4d2919df662838a8b705f14ee.json")
  template=parse(raw)
  if type(writefile)=="function" then pcall(function()ensureConfigFolder();writefile(file,raw)end) end
  return template
 end
 local runtime=createCapturedHUD({
  Gui=function()return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")end,
  Player=game:GetService("Players").LocalPlayer,Players=game:GetService("Players"),
  Heartbeat=game:GetService("RunService").Heartbeat,Template=loadTemplate,Config=function()return _G.Config end,
  ViewportHeight=function()return workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y or 1080 end,
  Health=function(player)
   local character=player.Character
   local health=character and character:FindFirstChild("Health")
   if health then local ok,hp,maximum=pcall(function()return health.Value,health.MaxValue end);if ok and type(hp)=="number" and type(maximum)=="number" and maximum>0 then return hp,maximum end end
   if _G.TheBestTools and type(_G.TheBestTools.Health)=="function" then return _G.TheBestTools.Health(player) end
   local hum=character and character:FindFirstChildOfClass("Humanoid");return hum and hum.Health or 0,hum and hum.MaxHealth or 100
  end})
 _G.TheBestCapturedHUDCleanup=runtime.Cleanup
 local control,status
 local function setEnabled(value)
  _G.Config.classicGameHUDEnabled=value==true;SaveConfig()
  task.spawn(function()
   local ok,reason=runtime.SetEnabled(value==true)
   if not ok and reason~="cancelled" then
    _G.Config.classicGameHUDEnabled=false;SaveConfig()
    if control then control.SetValue(false,false) end
    if status then status.SetText("Classic HUD could not be loaded.") end
    warn("[Classic HUD] "..tostring(reason))
   elseif ok and status then status.SetText(value and "Original captured HUD enabled." or "Classic HUD is off.") end
  end)
 end
 control=Library:CreateToggle(visualsSection,"Classic Game HUD",_G.Config.classicGameHUDEnabled==true,setEnabled)
 status=Library:CreateStatusLabel(visualsSection,"Classic HUD is off.")
 if _G.Config.classicGameHUDEnabled==true then task.defer(function()setEnabled(true)end) end
end
]====]},
{At=2933795,Old=[====[						"TheBestPlayerListIdentityCleanup", "TheBestXenonIntegrationCleanup", "TheBestOptimizationCleanup", "TheBestToolsCleanup", "TheBestClockCleanup", "TheBestWaterCleanup",
]====],New=[====[						"TheBestPlayerListIdentityCleanup", "TheBestCapturedHUDCleanup", "TheBestXenonIntegrationCleanup", "TheBestOptimizationCleanup", "TheBestToolsCleanup", "TheBestClockCleanup", "TheBestWaterCleanup",
]====]},
{At=3053273,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.34-r1",BuildText=_G.TheBestTools.Build,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.37",BuildText=_G.TheBestTools.Build,
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest captured HUD patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyCapturedHUDPatch(main)
local function applyHUDActivationFixPatch(source)
 assert(#source==3081728,"TheBest captured HUD patch: unexpected source size")
 local edits={{At=262336,Old=[====[]====],New=[====[                    ["Loading classic HUD..."] = "Загрузка старого HUD...",
]====]},
{At=767603,Old=[====[]====],New=[====[ local nativeCache
]====]},
{At=767736,Old=[====[  if not hud then return end
  local main=hud:FindFirstChild("Main")
]====],New=[====[  if not gui then return end
  if nativeCache and nativeCache[2]:IsDescendantOf(gui) and nativeCache[3]:IsDescendantOf(gui) then return table.unpack(nativeCache) end
  local main=hud and hud:FindFirstChild("Main")
]====]},
{At=767911,Old=[====[  local list=hud:FindFirstChild("Playerlist") or hud:FindFirstChild("PlayerList") or hud:FindFirstChild("Leaderboard",true)
  if indicators and list and indicators:IsA("GuiObject") and list:IsA("GuiObject") then return hud,indicators,list end
]====],New=[====[  local list=hud and (hud:FindFirstChild("Playerlist") or hud:FindFirstChild("PlayerList") or hud:FindFirstChild("Leaderboard",true))
  if indicators and list and indicators:IsA("GuiObject") and list:IsA("GuiObject") then nativeCache={hud,indicators,list};return table.unpack(nativeCache) end
  local function key(name)return name:lower():gsub("[^%w]","")end
  local function hasBars(object)
   local health=object:FindFirstChild("Health",true) or object:FindFirstChild("HealthBar",true)
   local xp=object:FindFirstChild("Experience",true) or object:FindFirstChild("ExperienceBar",true) or object:FindFirstChild("XP",true)
   return health and xp
  end
  -- Scan on enable/respawn only; valid panel references are reused between updates.
  for _,screen in ipairs(gui:GetChildren()) do
   if screen:IsA("ScreenGui") and screen~=root and not screen.Name:lower():find("thebest",1,true) then
    for _,object in ipairs(screen:GetDescendants()) do
     if object:IsA("GuiObject") then
      local name=key(object.Name)
      if not indicators and (name=="indicators" or name=="stats" or name=="healthandexperience" or name=="healthbar") and hasBars(object) then indicators=object;hud=screen end
      if not indicators and name=="bars" and hasBars(object) then indicators=object.Parent;hud=screen end
      if not list and (name=="playerlist" or name=="playerslist" or name=="leaderboard") then list=object end
     end
    end
   end
  end
  if indicators and list and indicators:IsA("GuiObject") and list:IsA("GuiObject") then nativeCache={hud or indicators:FindFirstAncestorOfClass("ScreenGui"),indicators,list};return table.unpack(nativeCache) end
]====]},
{At=774951,OldBytes=877,Prefix=[====[  if template then return template end
  local file="thebest/cla]====],Suffix=[====[call(function()ensureConfigFolder();writefile(file,raw)end) end
]====],New=[=====[  if not template then template=game:GetService("HttpService"):JSONDecode([====[{"schema":1,"root":1,"nodes":[{"name":"HUD","id":1,"class":"ScreenGui","attributes":[],"properties":{"Enabled":true,"SafeAreaCompatibility":{"__t":"Enum","v":"Enum.SafeAreaCompatibility.FullscreenExtension"},"ScreenInsets":{"__t":"Enum","v":"Enum.ScreenInsets.DeviceSafeInsets"},"ZIndexBehavior":{"__t":"Enum","v":"Enum.ZIndexBehavior.Global"},"ResetOnSpawn":true,"IgnoreGuiInset":true,"ClipToDeviceSafeArea":true,"DisplayOrder":0}},{"name":"Playerlist","parent":1,"id":50,"class":"ScrollingFrame","attributes":{"OriginalSize":{"__t":"UDim2","v":[0.17900000512599945,0,0.3199999928474426,0]}},"properties":{"LayoutOrder":0,"Active":false,"Visible":true,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":true,"VerticalScrollBarPosition":{"__t":"Enum","v":"Enum.VerticalScrollBarPosition.Right"},"TopImage":"rbxasset://textures/ui/Scroll/scroll-top.png","HorizontalScrollBarInset":{"__t":"Enum","v":"Enum.ScrollBarInset.None"},"AnchorPoint":{"__t":"Vector2","v":[0,0]},"VerticalScrollBarInset":{"__t":"Enum","v":"Enum.ScrollBarInset.None"},"ElasticBehavior":{"__t":"Enum","v":"Enum.ElasticBehavior.WhenScrollable"},"ScrollingDirection":{"__t":"Enum","v":"Enum.ScrollingDirection.XY"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.17900000512599945,0,0.3199999928474426,0]},"ScrollBarImageColor3":{"__t":"Color3","v":[1,1,1]},"MidImage":"rbxasset://textures/ui/Scroll/scroll-middle.png","ScrollBarImageTransparency":0,"ClipsDescendants":true,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"CanvasPosition":{"__t":"Vector2","v":[0,0]},"ScrollBarThickness":5,"AutomaticCanvasSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Rotation":0,"CanvasSize":{"__t":"UDim2","v":[0,0,0.5,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.8059999942779541,0,0.033439937978982925,0]},"ScrollingEnabled":true,"BottomImage":"rbxasset://textures/ui/Scroll/scroll-bottom.png","BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"Indicators","parent":50,"id":51,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,0.15000000596046448,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"rbxassetid://5928446618","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,0.15000000596046448,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[3.9774766946720774e-7,0,-1.4063044062595509e-8,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Prestige","parent":51,"id":52,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.30000001192092896,0,0.4467891454696655,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,0.988235354423523,0.6352941393852234]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.30000001192092896,0,0.4467891454696655,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":17,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"PRESTIGE","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0.2652035653591156,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"UITextSizeConstraint","parent":52,"id":53,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":17,"MinTextSize":1}},{"name":"Players","parent":51,"id":54,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.2871089577674866,0,0.4467891454696655,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[0.8117647767066956,0.9686275124549866,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.2871089577674866,0,0.4467891454696655,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":17,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"PLAYER","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.3000001013278961,0,0.2652035653591156,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"UITextSizeConstraint","parent":54,"id":55,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":17,"MinTextSize":1}},{"name":"Gang","parent":51,"id":56,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.2958586812019348,0,0.4467891454696655,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[0.8392157554626465,0.8235294818878174,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.2958586812019348,0,0.4467891454696655,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":17,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"GANG","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.6999999284744263,0,0.2652035653591156,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"UITextSizeConstraint","parent":56,"id":57,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":17,"MinTextSize":1}},{"name":"Template","parent":50,"id":58,"class":"Frame","attributes":{"OriginalSize":{"__t":"UDim2","v":[0.75,0,0.05999999865889549,0]},"BackgroundTransparency":1},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.75,0,0.05999999865889549,0]},"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Rotation":0,"Style":{"__t":"Enum","v":"Enum.FrameStyle.Custom"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.20000000298023224,0,0.125,0]},"Visible":false,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"PlayerNameRanked","parent":58,"id":59,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.38232120871543884,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/Inconsolata.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":0,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.38232120871543884,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Left"},"RichText":false,"TextSize":16,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Code"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.1826787143945694,0,0.11737081408500671,0]},"Visible":false,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"GangName","parent":58,"id":60,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.42500001192092896,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/Jura.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":0,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.42500001192092896,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Right"},"RichText":false,"TextSize":14,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Jura"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.574999988079071,0,0.11737089604139328,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"UITextSizeConstraint","parent":60,"id":61,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":14,"MinTextSize":1}},{"name":"ImageLabel","parent":58,"id":62,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1.0499999523162842,0,1.7999999523162842,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"rbxassetid://5928446618","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1.0499999523162842,0,1.7999999523162842,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,-0.2826291024684906,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Prestige","parent":58,"id":63,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[0.1531263291835785,0,1.3171268701553345,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"rbxassetid://5928443068","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.1531263291835785,0,1.3171268701553345,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[-0.16358837485313416,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"TextLabel","parent":63,"id":64,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":0,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":14,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"PlayerRank","parent":58,"id":65,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.1597849577665329,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/GothamSSm.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Heavy"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":0,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.1597849577665329,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":16,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.GothamBlack"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[-0.0044240341521799564,0,0.11700011789798737,0]},"Visible":false,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"UITextSizeConstraint","parent":65,"id":66,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":16,"MinTextSize":1}},{"name":"PlayerName","parent":58,"id":67,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.514917254447937,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/Inconsolata.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":0,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.514917254447937,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":16,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Code"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.0500827357172966,0,0.11737081408500671,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"UITextSizeConstraint","parent":67,"id":68,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":16,"MinTextSize":1}},{"name":"Main","parent":1,"id":117,"class":"Frame","attributes":{"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"BackgroundTransparency":1},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Rotation":0,"Style":{"__t":"Enum","v":"Enum.FrameStyle.Custom"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"Visible":true,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Indicators","parent":117,"id":1681,"class":"Frame","attributes":{"OriginalSize":{"__t":"UDim2","v":[0.13300000131130219,0,0.20200000703334808,0]},"BackgroundTransparency":1},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.13300000131130219,0,0.20200000703334808,0]},"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Rotation":0,"Style":{"__t":"Enum","v":"Enum.FrameStyle.Custom"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"Visible":true,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"ImageLabel","parent":1681,"id":1682,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"rbxassetid://5927656531","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":3,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":-90,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Sparkle","parent":1682,"id":1683,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"http://www.roblox.com/asset/?id=669133414","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":3,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":false,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Level","parent":1681,"id":1684,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.257188618183136,0,0.2802548110485077,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":false,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":4,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.257188618183136,0,0.2802548110485077,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Left"},"RichText":false,"TextSize":24,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"1","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.5976441502571106,0,0.35668784379959106,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"MultiTimer","parent":1681,"id":1685,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.9649310111999512,0,0.1092032790184021,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[0.7803922295570374,1,0.7568628191947937]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/Inconsolata.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.9649310111999512,0,0.1092032790184021,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Right"},"RichText":false,"TextSize":60,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"1.5X EXP: 3600","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Code"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[1.5147780179977417,0,0.26417747139930725,0]},"Visible":false,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"TextLabel","parent":1681,"id":1686,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.1645231693983078,0,0.2802548110485077,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":false,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":4,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.1645231693983078,0,0.2802548110485077,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Right"},"RichText":false,"TextSize":16,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"Lv.","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.433120995759964,0,0.35668784379959106,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Bars","parent":1681,"id":1687,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[2.992000102996826,0,0.2290000021457672,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[2.992000102996826,0,0.2290000021457672,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.3619999587535858,0,0.4008922874927521,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"HealthLost","parent":1687,"id":1688,"class":"ImageLabel","attributes":{"BackgroundTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.6385301947593689,0,0.4759387969970703,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":-1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.6385301947593689,0,0.4759387969970703,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0,0,0]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":0,"Position":{"__t":"UDim2","v":[0.041423212736845016,0,-1.0302601083367335e-7,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,0.20392157137393951,0.20392157137393951]}}},{"name":"Gradient","parent":1688,"id":1689,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"http://www.roblox.com/asset/?id=43479241","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":0,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Health","parent":1687,"id":1690,"class":"ImageLabel","attributes":{"BackgroundTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.6385302543640137,0,0.4759387969970703,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.6385302543640137,0,0.4759387969970703,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0,0,0]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":0,"Position":{"__t":"UDim2","v":[0.04142327234148979,0,-1.0302601083367335e-7,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[0,1,0.49803924560546875]}}},{"name":"Gradient","parent":1690,"id":1691,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"http://www.roblox.com/asset/?id=43479241","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Experience","parent":1687,"id":1692,"class":"ImageLabel","attributes":{"BackgroundTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.6385301947593689,0,0.3958333134651184,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0,0,0.3958333134651184,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0,0,0]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":0,"Position":{"__t":"UDim2","v":[0.041423212736845016,0,0.47593873739242554,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,1,0.49803924560546875]}}},{"name":"ProgressSample","parent":1692,"id":1693,"class":"Frame","attributes":{"OriginalSize":{"__t":"UDim2","v":[0.035999998450279236,0,1,0]},"BackgroundTransparency":0.5},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.035999998450279236,0,1,0]},"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Rotation":0,"Style":{"__t":"Enum","v":"Enum.FrameStyle.Custom"},"BackgroundTransparency":0.5,"Position":{"__t":"UDim2","v":[1,0,0,0]},"Visible":false,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,1,0.49803924560546875]}}},{"name":"Gradient","parent":1692,"id":1694,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"http://www.roblox.com/asset/?id=43479241","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"ImageLabel","parent":1687,"id":1695,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[0.6957212090492249,0,0.9601515531539917,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"rbxassetid://5928935333","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.6957212090492249,0,0.9601515531539917,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,-0.08775780349969864,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Label","parent":1687,"id":1696,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.5218323469161987,0,0,8]},"BackgroundTransparency":1,"TextStrokeTransparency":0.5},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0.5,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":3,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.5218323469161987,0,0,8]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Right"},"RichText":false,"TextSize":10,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"E X P E R I E N C E","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.13405321538448334,0,0.5217245817184448,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"HealthLabel","parent":1687,"id":1697,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.5218324661254883,0,0,8]},"BackgroundTransparency":1,"TextStrokeTransparency":0.5},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0.5,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":3,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.5218324661254883,0,0,8]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Right"},"RichText":false,"TextSize":10,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"H E A L T H - 100/100","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.13405320048332214,0,0.10172459483146667,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}}],"targets":{"indicators":1681,"playerlist":50,"template":58},"fullBarWidth":0.6385302543640137,"rowStep":0.085,"source":"Captured original YBA HUD panels"}]====]) end
]=====]},
{At=776943,Old=[====[]====],New=[====[ local request=0
]====]},
{At=776977,Old=[====[  _G.Config.classicGameHUDEnabled=value==true;SaveConfig()
]====],New=[====[  value=value==true;request+=1;local operation=request
  _G.Config.classicGameHUDEnabled=value;pcall(SaveConfig)
  if status then status.SetText(value and "Loading classic HUD..." or "Classic HUD is off.") end
]====]},
{At=777060,Old=[====[   local ok,reason=runtime.SetEnabled(value==true)
]====],New=[====[   local called,ok,reason=pcall(runtime.SetEnabled,value)
   if not called then reason=ok;ok=false end
   if request~=operation then return end
]====]},
{At=777153,Old=[====[    _G.Config.classicGameHUDEnabled=false;SaveConfig()
    if control then control.SetValue(false,false) end
    if status then status.SetText("Classic HUD could not be loaded.") end
]====],New=[====[]====]},
{At=777381,Old=[====[]====],New=[====[    _G.Config.classicGameHUDEnabled=false;pcall(SaveConfig)
    if control then control.SetState(false,false) end
    if status then status.SetText("Classic HUD could not be loaded.");status.Label.Text ..= " "..tostring(reason) end
]====]},
{At=777510,Old=[====[ control=Library:CreateToggle(visualsSection,"Classic Game HUD",_G.Config.classicGameHUDEnabled==true,setEnabled)
]====],New=[====[ local initial=_G.Config.classicGameHUDEnabled==true
 local ready=false
 control=Library:CreateToggle(visualsSection,"Classic Game HUD",initial,function(value)if ready then setEnabled(value)end end)
]====]},
{At=777696,Old=[====[ if _G.Config.classicGameHUDEnabled==true then task.defer(function()setEnabled(true)end) end
]====],New=[====[ ready=true
 if initial then task.defer(function()setEnabled(true)end) end
]====]},
{At=3067945,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.37",BuildText=_G.TheBestTools.Build,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.38",BuildText=_G.TheBestTools.Build,
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest captured HUD patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyHUDActivationFixPatch(main)
local function applySemanticHUDPatch(source)
 assert(#source==3126029,"TheBest captured HUD patch: unexpected source size")
 local edits={{At=767361,Old=[====[   if object.Parent then object.Visible=state.Visible end
]====],New=[====[   if object.Parent then object[state.Property]=state.Visible end
]====]},
{At=767713,Old=[====[]====],New=[====[ local discoveryError="Current HUD panels were not found"
]====]},
{At=768300,Old=[====[]====],New=[====[  if nativeCache then
   if nativeCache[2]:IsDescendantOf(gui) then indicators=nativeCache[2];hud=nativeCache[1] end
   if nativeCache[3]:IsDescendantOf(gui) then list=nativeCache[3] end
  end
]====]},
{At=768459,OldBytes=355,Prefix=[====[  local function key(name)return name:lower():gsub("[^%w]","")en]====],Suffix=[====[ue) or object:FindFirstChild("XP",true)
   return health and xp
]====],New=[====[  local function key(name)return tostring(name):gsub("<[^>]*>",""):lower():gsub("[^%w]","")end
  local function own(object)
   while object and object~=gui do
    if object==root or object.Name:lower():find("thebest",1,true) or object.Name:lower():find("loadingscreen",1,true) then return true end
    object=object.Parent
   end
   return false
]====]},
{At=768820,OldBytes=762,Prefix=[====[  -- Scan on enable/respawn only; valid panel references are reu]====],Suffix=[====[yerslist" or name=="leaderboard") then list=object end
     end
]====],New=[====[  local function common(a,b)
   if not a or not b then return end
   local parents={};while a and a~=gui do parents[a]=true;a=a.Parent end
   while b and b~=gui do if parents[b] then return b end;b=b.Parent end
  end
  local function contains(container,object)return container and object and (container==object or object:IsDescendantOf(container))end
  local function visible(object)
   while object and object~=gui do
    if object:IsA("GuiObject") and not object.Visible or object:IsA("ScreenGui") and not object.Enabled then return false end
    object=object.Parent
   end
   return true
  end
  -- Anonymous React containers are discovered once by content, then cached.
  local healthLabel,xpLabel,playersHeader,namedIndicators,namedList,healthByName,xpByName
  local memberLabels={};local memberNames={}
  for _,player in ipairs(deps.Players:GetPlayers()) do memberNames[key(player.Name)]=true end
  local objects=gui:GetDescendants()
  for _,object in ipairs(objects) do
   if not own(object) and object:IsA("GuiObject") then
    local name=key(object.Name)
    if name=="playerlist" or name=="playerslist" or name=="leaderboard" or name=="playerboard" or name=="scoreboard" then namedList=namedList or object end
    if name=="indicators" or name=="healthandexperience" or name=="stats" then namedIndicators=namedIndicators or object end
    if name=="health" or name=="healthbar" then healthByName=healthByName or object end
    if name=="experience" or name=="experiencebar" then xpByName=xpByName or object end
    if (object:IsA("TextLabel") or object:IsA("TextButton")) and visible(object) then
     local text=key(object.Text)
     if text=="health" or text:match("^health%d") then healthLabel=healthLabel or object end
     if text=="experience" or text:match("^experience%d") then xpLabel=xpLabel or object end
     if text=="players" or text=="prestigeplayergang" then playersHeader=playersHeader or object end
     if memberNames[text] or text=="gangless" then table.insert(memberLabels,object) end
]====]},
{At=769603,Old=[====[  if indicators and list and indicators:IsA("GuiObject") and list:IsA("GuiObject") then nativeCache={hud or indicators:FindFirstAncestorOfClass("ScreenGui"),indicators,list};return table.unpack(nativeCache) end
]====],New=[====[  healthLabel=healthLabel or healthByName;xpLabel=xpLabel or xpByName
  indicators=indicators or common(healthLabel,xpLabel)
  if namedIndicators and contains(namedIndicators,healthLabel) and contains(namedIndicators,xpLabel) then indicators=namedIndicators end
  list=list or namedList
  if not list and playersHeader then
   for _,label in ipairs(memberLabels) do
    local candidate=common(playersHeader,label)
    if candidate and not contains(candidate,healthLabel) and not contains(candidate,xpLabel) then
     if not list or candidate:IsDescendantOf(list) then list=candidate end
    end
   end
   if not list then list=playersHeader.Parent end
  end
  local function panel(object)
   while object and not object:IsA("GuiObject") and not object:IsA("ScreenGui") do object=object.Parent end
   return object
  end
  indicators=panel(indicators);list=panel(list)
  if indicators and list and indicators~=list and not contains(indicators,list) and not contains(list,indicators) then
   hud=indicators:IsA("ScreenGui") and indicators or indicators:FindFirstAncestorOfClass("ScreenGui")
   if hud then nativeCache={hud,indicators,list};return table.unpack(nativeCache) end
  end
  discoveryError="HUD discovery: Health="..tostring(healthLabel~=nil)..", Experience="..tostring(xpLabel~=nil)..", Players="..tostring(playersHeader~=nil)
  if deps.ReportMissing then deps.ReportMissing(gui,objects,discoveryError) end
]====]},
{At=769890,Old=[====[  local state={Visible=object.Visible,Writing=false};hidden[object]=state
  state.Connection=object:GetPropertyChangedSignal("Visible"):Connect(function()
]====],New=[====[  local property=object:IsA("ScreenGui") and "Enabled" or "Visible"
  local state={Property=property,Visible=object[property],Writing=false};hidden[object]=state
  state.Connection=object:GetPropertyChangedSignal(property):Connect(function()
]====]},
{At=770081,Old=[====[   if root and object.Visible then state.Visible=true;state.Writing=true;object.Visible=false;state.Writing=false end
]====],New=[====[   if root and object[property] then state.Visible=true;state.Writing=true;object[property]=false;state.Writing=false end
]====]},
{At=770206,Old=[====[  state.Writing=true;object.Visible=false;state.Writing=false
]====],New=[====[  state.Writing=true;object[property]=false;state.Writing=false
]====]},
{At=770466,Old=[====[    state.Connection:Disconnect();if object.Parent then object.Visible=state.Visible end;hidden[object]=nil
]====],New=[====[    state.Connection:Disconnect();if object.Parent then object[state.Property]=state.Visible end;hidden[object]=nil
]====]},
{At=770686,Old=[====[  root.Enabled=not hud:IsA("ScreenGui") or hud.Enabled
]====],New=[====[  local state=hidden[hud]
  root.Enabled=not hud:IsA("ScreenGui") or state and state.Visible or not state and hud.Enabled
]====]},
{At=775398,Old=[====[   if not nativePanels() then error("Current HUD panels were not found") end
]====],New=[====[   if not nativePanels() then error(discoveryError) end
]====]},
{At=820222,Old=[====[]====],New=[====[  ReportMissing=function(gui,objects,reason)
   if type(writefile)~="function" then return end
   pcall(function()
    local report={reason=reason,build="v016.39",nodes={}}
    for _,object in ipairs(objects) do
     if object:IsA("GuiObject") or object:IsA("ScreenGui") then
      local node={path=object:GetFullName(),class=object.ClassName}
      if object:IsA("GuiObject") then node.x=object.AbsolutePosition.X;node.y=object.AbsolutePosition.Y;node.w=object.AbsoluteSize.X;node.h=object.AbsoluteSize.Y;node.visible=object.Visible end
      table.insert(report.nodes,node)
     end
    end
    ensureConfigFolder();writefile("thebest/classic-hud-diagnostic.json",game:GetService("HttpService"):JSONEncode(report))
   end)
  end,
]====]},
{At=3112246,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.38",BuildText=_G.TheBestTools.Build,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.39",BuildText=_G.TheBestTools.Build,
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest captured HUD patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applySemanticHUDPatch(main)
local function applyCompleteHUDPatch(source)
 assert(#source==3129618,"TheBest captured HUD patch: unexpected source size")
 local edits={{At=763871,Old=[====[ local classes={ScreenGui=true,Frame=true,ScrollingFrame=true,ImageLabel=true,TextLabel=true,UITextSizeConstraint=true,UIGradient=true}
]====],New=[====[ local classes={ScreenGui=true,Frame=true,ScrollingFrame=true,ImageLabel=true,TextLabel=true,UITextSizeConstraint=true,UIGradient=true,UIAspectRatioConstraint=true}
]====]},
{At=766678,Old=[====[]====],New=[====[   local blood=Instance.new("Frame");blood.Name="ClassicBlood";blood.BackgroundTransparency=1;blood.Position=UDim2.fromScale(.058,.255);blood.Size=UDim2.fromScale(.23,.03);blood.Visible=false;blood.Parent=gui
   local bloodText=Instance.new("TextLabel");bloodText.Name="Label";bloodText.Text="BLOOD";bloodText.Font=Enum.Font.Arcade;bloodText.TextSize=14;bloodText.TextColor3=Color3.new(0,0,0);bloodText.TextXAlignment=Enum.TextXAlignment.Left;bloodText.BackgroundTransparency=1;bloodText.Position=UDim2.new(0,2,0,-20);bloodText.Size=UDim2.new(1,0,0,20);bloodText.Parent=blood
   local track=Instance.new("Frame");track.Name="Track";track.BackgroundColor3=Color3.fromRGB(40,40,40);track.BorderSizePixel=2;track.BorderColor3=Color3.fromRGB(105,105,105);track.Size=UDim2.new(1,0,0,12);track.Parent=blood
   local fill=Instance.new("Frame");fill.Name="Fill";fill.BackgroundColor3=Color3.fromRGB(218,32,10);fill.BorderSizePixel=0;fill.Position=UDim2.fromOffset(3,3);fill.Size=UDim2.new(1,-6,1,-6);fill.Parent=track
   local money=data.targets.money and objects[data.targets.money]
]====]},
{At=767031,Old=[====[    Timer=indicators:FindFirstChild("MultiTimer"),FullWidth=data.fullBarWidth,RowStep=data.rowStep or .085}
]====],New=[====[    Timer=indicators:FindFirstChild("MultiTimer"),FullWidth=data.fullBarWidth,RowStep=data.rowStep or .085,
    RowReference=data.rowReferenceHeight or {0,0,.5,0},Gold=Color3.new(table.unpack(data.prestigeGold or {.937255,.721569,.219608})),
    Money=money and money:FindFirstChild("Money"),Blood=blood,BloodFill=fill}
]====]},
{At=767721,Old=[====[]====],New=[====[ local nativeExtras,nativeBloodFill,nativeMoney={}
 local function viewport()
  if deps.ViewportSize then return deps.ViewportSize() end
  local height=deps.ViewportHeight();return Vector2.new(height*16/9,height)
 end
 local function bounds(object)
  if deps.Bounds then return deps.Bounds(object) end
  return object.AbsolutePosition,object.AbsoluteSize
 end
 local function expandPanel(object,side)
  local view=viewport();local current=object;local selected=object
  while current and current:IsA("GuiObject") do
   local p,s=bounds(current)
   if s.X<=0 or s.Y<=0 then
    local minimum,maximum
    for _,child in ipairs(current:GetDescendants()) do
     if child:IsA("GuiObject") and child.AbsoluteSize.X>0 and child.AbsoluteSize.Y>0 then
      local a,b=child.AbsolutePosition,child.AbsolutePosition+child.AbsoluteSize
      minimum=minimum and Vector2.new(math.min(minimum.X,a.X),math.min(minimum.Y,a.Y)) or a
      maximum=maximum and Vector2.new(math.max(maximum.X,b.X),math.max(maximum.Y,b.Y)) or b
     end
    end
    if minimum then p,s=minimum,maximum-minimum end
   end
   local fits=s.X>0 and s.Y>0 and s.X<=view.X*(side=="left" and .55 or .42) and s.Y<=view.Y*(side=="left" and .58 or .95)
   local placed=side=="left" and p.X<view.X*.1 and p.Y<view.Y*.58 or side=="right" and p.X>view.X*.5
   if fits and placed then selected=current elseif current~=object and s.X>0 and s.Y>0 then break end
   current=current.Parent
  end
  return selected
 end
]====]},
{At=767941,Old=[====[  if nativeCache and nativeCache[2]:IsDescendantOf(gui) and nativeCache[3]:IsDescendantOf(gui) then return table.unpack(nativeCache) end
]====],New=[====[  local extrasValid=true;for object in pairs(nativeExtras) do if not object:IsDescendantOf(gui) then extrasValid=false;break end end
  if nativeCache and extrasValid and nativeCache[2]:IsDescendantOf(gui) and nativeCache[3]:IsDescendantOf(gui) then return table.unpack(nativeCache) end
]====]},
{At=768559,Old=[====[  if indicators and list and indicators:IsA("GuiObject") and list:IsA("GuiObject") then nativeCache={hud,indicators,list};return table.unpack(nativeCache) end
]====],New=[====[]====]},
{At=769745,Old=[====[  local healthLabel,xpLabel,playersHeader,namedIndicators,namedList,healthByName,xpByName
]====],New=[====[  local healthLabel,xpLabel,playersHeader,namedIndicators,namedList,healthByName,xpByName,bloodLabel
  nativeExtras={};nativeBloodFill=nil;nativeMoney=nil
]====]},
{At=770592,Old=[====[]====],New=[====[    if name=="gems" or name=="gemdisplay" or name=="diamonds" or name=="currencydisplay" or name=="currencies" or name=="dropmoney" then nativeExtras[expandPanel(object,"left")]=true end
    if name=="bloodbar" or name=="bloodframe" then bloodLabel=bloodLabel or object end
]====]},
{At=770897,Old=[====[]====],New=[====[     if text=="blood" or text:match("^blood%d") then bloodLabel=object end
]====]},
{At=771087,Old=[====[]====],New=[====[     local number=object.Text:gsub("[,%s]","")
     if number:match("^%$%d+") then nativeMoney=object;nativeExtras[expandPanel(object,"left")]=true
     elseif number:match("^%d+$") then
      local parent=object.Parent;local p,s=bounds(object);local view=viewport()
      if parent and p.X<view.X*.08 and p.Y>view.Y*.15 and p.Y<view.Y*.6 and s.X<view.X*.25 and (parent:FindFirstChildWhichIsA("ImageLabel",true) or parent:FindFirstChildWhichIsA("ImageButton",true)) then nativeExtras[expandPanel(parent,"left")]=true end
     end
]====]},
{At=771976,Old=[====[]====],New=[====[  if bloodLabel then
   local blood=expandPanel(bloodLabel.Parent,"left");nativeExtras[blood]=true
   local bestScore=-math.huge;local origin=bounds(bloodLabel)
   for _,object in ipairs(blood:GetDescendants()) do
    if object:IsA("GuiObject") then
     local color=object.BackgroundColor3;local name=key(object.Name)
     if object:IsA("ImageLabel") then color=object.ImageColor3 end
     local red=color.R>.5 and color.G<.35 and color.B<.35 and (object:IsA("ImageLabel") or object.BackgroundTransparency<1)
     if name=="fill" or red then
      local position=bounds(object);local score=(red and 100000 or 0)+(name=="fill" and 1000 or 0)-(position-origin).Magnitude
      if score>bestScore then nativeBloodFill=object;bestScore=score end
     end
    end
   end
  end
  if indicators then indicators=expandPanel(indicators,"left") end
  if list then list=expandPanel(list,"right") end
  for object in pairs(nativeExtras) do if object==hud or contains(object,list) then nativeExtras[object]=nil end end
]====]},
{At=773222,Old=[====[   if object~=indicators and object~=list then
]====],New=[====[   if object~=indicators and object~=list and not nativeExtras[object] then
]====]},
{At=773440,Old=[====[]====],New=[====[  for object in pairs(nativeExtras) do hideNative(object) end
]====]},
{At=774943,Old=[====[]====],New=[====[  if widgets.Money then
   local amount=stat(deps.Player,"Money",nil) or stat(deps.Player,"Cash",nil)
   if amount~=nil then setText(widgets.Money,tostring(amount))
   elseif nativeMoney then setText(widgets.Money,nativeMoney.Text:gsub("[^%d]","")) end
  end
  local blood,maximumBlood
  for _,container in ipairs({deps.Player.Character or false,deps.Player:FindFirstChild("PlayerStats") or false}) do
   local value=container and container:FindFirstChild("Blood")
   if value then local ok,v,m=pcall(function()return value.Value,value.MaxValue end);if ok and type(v)=="number" and type(m)=="number" and m>0 then blood,maximumBlood=v,m;break end end
  end
  local ratio=blood and blood/maximumBlood or nativeBloodFill and nativeBloodFill.Size.X.Scale
  widgets.Blood.Visible=ratio~=nil
  if ratio then widgets.BloodFill.Size=UDim2.new(math.clamp(ratio,0,1),-6,1,-6) end
]====]},
{At=775711,Old=[====[  local rowHeight=height*rowSize.Y.Scale+rowSize.Y.Offset
  local start=height*rowPosition.Y.Scale+rowPosition.Y.Offset
  local step=height*widgets.RowStep
]====],New=[====[  local reference=math.max(height,deps.ViewportHeight()*widgets.RowReference[3]+widgets.RowReference[4])
  local rowHeight=reference*rowSize.Y.Scale+rowSize.Y.Offset
  local start=reference*rowPosition.Y.Scale+rowPosition.Y.Offset
  local step=reference*widgets.RowStep
]====]},
{At=776050,Old=[====[   header.Size=UDim2.new(size.X.Scale,size.X.Offset,0,height*original.Scale+original.Offset)
]====],New=[====[   header.Size=UDim2.new(size.X.Scale,size.X.Offset,0,reference*original.Scale+original.Offset)
]====]},
{At=777418,Old=[====[   setText(record.Prestige and record.Prestige:FindFirstChild("TextLabel"),({[0]="0","I","II","III"})[prestige] or tostring(prestige))
]====],New=[====[   local prestigeText=record.Prestige and record.Prestige:FindFirstChild("TextLabel")
   setText(prestigeText,({[0]="0","I","II","III"})[prestige] or tostring(prestige))
   local color=prestige==3 and widgets.Gold or template.PlayerName.TextColor3
   if record.Name then record.Name.TextColor3=color end
   if prestigeText then prestigeText.TextColor3=color end
]====]},
{At=779468,OldBytes=43141,Prefix=[====[  if not template then template=game:GetService("HttpService"):J]====],Suffix=[=====[":0.085,"source":"Captured original YBA HUD panels"}]====]) end
]=====],New=[=====[  if not template then template=game:GetService("HttpService"):JSONDecode([====[{"schema":1,"root":1,"nodes":[{"name":"HUD","id":1,"class":"ScreenGui","attributes":[],"properties":{"Enabled":true,"SafeAreaCompatibility":{"__t":"Enum","v":"Enum.SafeAreaCompatibility.FullscreenExtension"},"ScreenInsets":{"__t":"Enum","v":"Enum.ScreenInsets.DeviceSafeInsets"},"ZIndexBehavior":{"__t":"Enum","v":"Enum.ZIndexBehavior.Global"},"ResetOnSpawn":true,"IgnoreGuiInset":true,"ClipToDeviceSafeArea":true,"DisplayOrder":0}},{"name":"Playerlist","parent":1,"id":50,"class":"ScrollingFrame","attributes":{"OriginalSize":{"__t":"UDim2","v":[0.17900000512599945,0,0.3199999928474426,0]}},"properties":{"LayoutOrder":0,"Active":false,"Visible":true,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":true,"VerticalScrollBarPosition":{"__t":"Enum","v":"Enum.VerticalScrollBarPosition.Right"},"TopImage":"rbxasset://textures/ui/Scroll/scroll-top.png","HorizontalScrollBarInset":{"__t":"Enum","v":"Enum.ScrollBarInset.None"},"AnchorPoint":{"__t":"Vector2","v":[0,0]},"VerticalScrollBarInset":{"__t":"Enum","v":"Enum.ScrollBarInset.None"},"ElasticBehavior":{"__t":"Enum","v":"Enum.ElasticBehavior.WhenScrollable"},"ScrollingDirection":{"__t":"Enum","v":"Enum.ScrollingDirection.XY"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.17900000512599945,0,0.3199999928474426,0]},"ScrollBarImageColor3":{"__t":"Color3","v":[1,1,1]},"MidImage":"rbxasset://textures/ui/Scroll/scroll-middle.png","ScrollBarImageTransparency":0,"ClipsDescendants":true,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"CanvasPosition":{"__t":"Vector2","v":[0,0]},"ScrollBarThickness":5,"AutomaticCanvasSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Rotation":0,"CanvasSize":{"__t":"UDim2","v":[0,0,0.5,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.8059999942779541,0,0.033439937978982925,0]},"ScrollingEnabled":true,"BottomImage":"rbxasset://textures/ui/Scroll/scroll-bottom.png","BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"Indicators","parent":50,"id":51,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,0.15000000596046448,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"rbxassetid://5928446618","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,0.15000000596046448,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[3.9774766946720774e-7,0,-1.4063044062595509e-8,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Prestige","parent":51,"id":52,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.30000001192092896,0,0.4467891454696655,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,0.988235354423523,0.6352941393852234]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.30000001192092896,0,0.4467891454696655,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":17,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"PRESTIGE","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0.2652035653591156,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"UITextSizeConstraint","parent":52,"id":53,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":17,"MinTextSize":1}},{"name":"Players","parent":51,"id":54,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.2871089577674866,0,0.4467891454696655,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[0.8117647767066956,0.9686275124549866,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.2871089577674866,0,0.4467891454696655,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":17,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"PLAYER","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.3000001013278961,0,0.2652035653591156,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"UITextSizeConstraint","parent":54,"id":55,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":17,"MinTextSize":1}},{"name":"Gang","parent":51,"id":56,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.2958586812019348,0,0.4467891454696655,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[0.8392157554626465,0.8235294818878174,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.2958586812019348,0,0.4467891454696655,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":17,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"GANG","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.6999999284744263,0,0.2652035653591156,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"UITextSizeConstraint","parent":56,"id":57,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":17,"MinTextSize":1}},{"name":"Template","parent":50,"id":58,"class":"Frame","attributes":{"OriginalSize":{"__t":"UDim2","v":[0.75,0,0.05999999865889549,0]},"BackgroundTransparency":1},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.75,0,0.05999999865889549,0]},"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Rotation":0,"Style":{"__t":"Enum","v":"Enum.FrameStyle.Custom"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.20000000298023224,0,0.125,0]},"Visible":false,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"PlayerNameRanked","parent":58,"id":59,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.38232120871543884,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/Inconsolata.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":0,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.38232120871543884,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Left"},"RichText":false,"TextSize":16,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Code"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.1826787143945694,0,0.11737081408500671,0]},"Visible":false,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"GangName","parent":58,"id":60,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.42500001192092896,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/Jura.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":0,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.42500001192092896,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Right"},"RichText":false,"TextSize":14,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Jura"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.574999988079071,0,0.11737089604139328,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"UITextSizeConstraint","parent":60,"id":61,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":14,"MinTextSize":1}},{"name":"ImageLabel","parent":58,"id":62,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1.0499999523162842,0,1.7999999523162842,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"rbxassetid://5928446618","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1.0499999523162842,0,1.7999999523162842,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,-0.2826291024684906,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Prestige","parent":58,"id":63,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[0.1531263291835785,0,1.3171268701553345,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"rbxassetid://5928443068","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.1531263291835785,0,1.3171268701553345,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[-0.16358837485313416,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"TextLabel","parent":63,"id":64,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":0,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":14,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"PlayerRank","parent":58,"id":65,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.1597849577665329,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/GothamSSm.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Heavy"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":0,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.1597849577665329,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":16,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.GothamBlack"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[-0.0044240341521799564,0,0.11700011789798737,0]},"Visible":false,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"UITextSizeConstraint","parent":65,"id":66,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":16,"MinTextSize":1}},{"name":"PlayerName","parent":58,"id":67,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.514917254447937,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/Inconsolata.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":0,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.514917254447937,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Center"},"RichText":false,"TextSize":16,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Code"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.0500827357172966,0,0.11737081408500671,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"UITextSizeConstraint","parent":67,"id":68,"class":"UITextSizeConstraint","attributes":[],"properties":{"MaxTextSize":16,"MinTextSize":1}},{"name":"Main","parent":1,"id":117,"class":"Frame","attributes":{"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"BackgroundTransparency":1},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Rotation":0,"Style":{"__t":"Enum","v":"Enum.FrameStyle.Custom"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"Visible":true,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Indicators","parent":117,"id":1681,"class":"Frame","attributes":{"OriginalSize":{"__t":"UDim2","v":[0.13300000131130219,0,0.20200000703334808,0]},"BackgroundTransparency":1},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.13300000131130219,0,0.20200000703334808,0]},"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Rotation":0,"Style":{"__t":"Enum","v":"Enum.FrameStyle.Custom"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"Visible":true,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"ImageLabel","parent":1681,"id":1682,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"rbxassetid://5927656531","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":3,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":-90,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Sparkle","parent":1682,"id":1683,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"http://www.roblox.com/asset/?id=669133414","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":3,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":false,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Level","parent":1681,"id":1684,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.257188618183136,0,0.2802548110485077,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":false,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":4,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.257188618183136,0,0.2802548110485077,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Left"},"RichText":false,"TextSize":24,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"1","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.5976441502571106,0,0.35668784379959106,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"MultiTimer","parent":1681,"id":1685,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.9649310111999512,0,0.1092032790184021,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[0.7803922295570374,1,0.7568628191947937]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/Inconsolata.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.9649310111999512,0,0.1092032790184021,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Right"},"RichText":false,"TextSize":60,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"1.5X EXP: 3600","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Code"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[1.5147780179977417,0,0.26417747139930725,0]},"Visible":false,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"TextLabel","parent":1681,"id":1686,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.1645231693983078,0,0.2802548110485077,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":false,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":4,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.1645231693983078,0,0.2802548110485077,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Right"},"RichText":false,"TextSize":16,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"Lv.","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.433120995759964,0,0.35668784379959106,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Bars","parent":1681,"id":1687,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[2.992000102996826,0,0.2290000021457672,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[2.992000102996826,0,0.2290000021457672,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.3619999587535858,0,0.4008922874927521,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"HealthLost","parent":1687,"id":1688,"class":"ImageLabel","attributes":{"BackgroundTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.6385301947593689,0,0.4759387969970703,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":-1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.6385301947593689,0,0.4759387969970703,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0,0,0]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":0,"Position":{"__t":"UDim2","v":[0.041423212736845016,0,-1.0302601083367335e-7,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,0.20392157137393951,0.20392157137393951]}}},{"name":"Gradient","parent":1688,"id":1689,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"http://www.roblox.com/asset/?id=43479241","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":0,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Health","parent":1687,"id":1690,"class":"ImageLabel","attributes":{"BackgroundTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.6385302543640137,0,0.4759387969970703,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.6385302543640137,0,0.4759387969970703,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0,0,0]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":0,"Position":{"__t":"UDim2","v":[0.04142327234148979,0,-1.0302601083367335e-7,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[0,1,0.49803924560546875]}}},{"name":"Gradient","parent":1690,"id":1691,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"http://www.roblox.com/asset/?id=43479241","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Experience","parent":1687,"id":1692,"class":"ImageLabel","attributes":{"BackgroundTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.6385301947593689,0,0.3958333134651184,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0,0,0.3958333134651184,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0,0,0]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":0,"Position":{"__t":"UDim2","v":[0.041423212736845016,0,0.47593873739242554,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,1,0.49803924560546875]}}},{"name":"ProgressSample","parent":1692,"id":1693,"class":"Frame","attributes":{"OriginalSize":{"__t":"UDim2","v":[0.035999998450279236,0,1,0]},"BackgroundTransparency":0.5},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.035999998450279236,0,1,0]},"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Rotation":0,"Style":{"__t":"Enum","v":"Enum.FrameStyle.Custom"},"BackgroundTransparency":0.5,"Position":{"__t":"UDim2","v":[1,0,0,0]},"Visible":false,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,1,0.49803924560546875]}}},{"name":"Gradient","parent":1692,"id":1694,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"http://www.roblox.com/asset/?id=43479241","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1,0,1,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,0,0]},"SliceScale":1,"Active":false,"BorderSizePixel":0,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"ImageLabel","parent":1687,"id":1695,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[0.6957212090492249,0,0.9601515531539917,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"Image":"rbxassetid://5928935333","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":2,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.6957212090492249,0,0.9601515531539917,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Stretch"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0,0,-0.08775780349969864,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Label","parent":1687,"id":1696,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.5218323469161987,0,0,8]},"BackgroundTransparency":1,"TextStrokeTransparency":0.5},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0.5,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":3,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.5218323469161987,0,0,8]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Right"},"RichText":false,"TextSize":10,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"E X P E R I E N C E","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.13405321538448334,0,0.5217245817184448,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"HealthLabel","parent":1687,"id":1697,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[0.5218324661254883,0,0,8]},"BackgroundTransparency":1,"TextStrokeTransparency":0.5},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/PressStart2P.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0.5,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":3,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.5218324661254883,0,0,8]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Right"},"RichText":false,"TextSize":10,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"H E A L T H - 100/100","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Arcade"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.13405320048332214,0,0.10172459483146667,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":false,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"DropMoney","parent":117,"id":1674,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[0.02814599871635437,0,0.060219358652830124,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"ImageTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0.5]},"Image":"rbxassetid://10469475410","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":3,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.02814599871635437,0,0.060219358652830124,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.019999999552965164,0,0.5,0]},"SliceScale":1,"Active":false,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[0,0,0]}}},{"name":"Money","parent":1674,"id":1675,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[1.5233380794525146,0,0.7142857313156128,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/ComicNeueAngular.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[1.5233380794525146,0,0.7142857313156128,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Left"},"RichText":false,"TextSize":14,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"0","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Cartoon"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[1.2000000476837158,0,0.14300000667572021,0]},"Visible":true,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"Template","parent":1675,"id":1676,"class":"TextLabel","attributes":{"TextTransparency":0,"OriginalSize":{"__t":"UDim2","v":[6.354641437530518,0,1,0]},"BackgroundTransparency":1,"TextStrokeTransparency":0},"properties":{"LayoutOrder":0,"TextWrapped":true,"LineHeight":1,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":false,"TextColor3":{"__t":"Color3","v":[1,1,1]},"FontFace":{"__t":"Font","v":{"Family":"rbxasset://fonts/families/ComicNeueAngular.json","Style":"Enum.FontStyle.Normal","Weight":"Enum.FontWeight.Regular"}},"TextStrokeTransparency":0,"AnchorPoint":{"__t":"Vector2","v":[0,0]},"BorderSizePixel":1,"Active":false,"TextTruncate":{"__t":"Enum","v":"Enum.TextTruncate.None"},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":1,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[6.354641437530518,0,1,0]},"TextXAlignment":{"__t":"Enum","v":"Enum.TextXAlignment.Left"},"RichText":false,"TextSize":14,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"Text":"+100","TextStrokeColor3":{"__t":"Color3","v":[0,0,0]},"TextTransparency":0,"Rotation":0,"Font":{"__t":"Enum","v":"Enum.Font.Cartoon"},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[1.1999996900558472,0,0,0]},"Visible":false,"TextYAlignment":{"__t":"Enum","v":"Enum.TextYAlignment.Center"},"TextScaled":true,"BackgroundColor3":{"__t":"Color3","v":[1,1,1]}}},{"name":"UIAspectRatioConstraint","parent":1674,"id":1679,"class":"UIAspectRatioConstraint","attributes":[],"properties":{"AspectRatio":1,"DominantAxis":{"__t":"Enum","v":"Enum.DominantAxis.Width"},"AspectType":{"__t":"Enum","v":"Enum.AspectType.FitWithinMaxSize"}}},{"name":"ButtonIcon","parent":1674,"id":1680,"class":"ImageLabel","attributes":{"BackgroundTransparency":1,"OriginalSize":{"__t":"UDim2","v":[0.75,0,0.75,0]},"ImageTransparency":0},"properties":{"LayoutOrder":0,"BorderMode":{"__t":"Enum","v":"Enum.BorderMode.Outline"},"Selectable":true,"AnchorPoint":{"__t":"Vector2","v":[0.5,0.5]},"Image":"rbxassetid://10469473291","TileSize":{"__t":"UDim2","v":[1,0,1,0]},"ImageRectSize":{"__t":"Vector2","v":[0,0]},"SizeConstraint":{"__t":"Enum","v":"Enum.SizeConstraint.RelativeXY"},"ZIndex":3,"AutomaticSize":{"__t":"Enum","v":"Enum.AutomaticSize.None"},"Size":{"__t":"UDim2","v":[0.75,0,0.75,0]},"ResampleMode":{"__t":"Enum","v":"Enum.ResamplerMode.Default"},"ScaleType":{"__t":"Enum","v":"Enum.ScaleType.Fit"},"Visible":true,"ClipsDescendants":false,"BorderColor3":{"__t":"Color3","v":[0.10588236153125763,0.16470588743686676,0.20784315466880798]},"SliceCenter":{"__t":"Rect","v":[0,0,0,0]},"ImageColor3":{"__t":"Color3","v":[1,1,1]},"ImageTransparency":0,"Rotation":0,"ImageRectOffset":{"__t":"Vector2","v":[0,0]},"BackgroundTransparency":1,"Position":{"__t":"UDim2","v":[0.5,0,0.5,0]},"SliceScale":1,"Active":true,"BorderSizePixel":1,"BackgroundColor3":{"__t":"Color3","v":[0.9725490808486938,0.9725490808486938,0.9725490808486938]}}}],"targets":{"indicators":1681,"playerlist":50,"template":58,"money":1674},"fullBarWidth":0.6385302543640137,"rowStep":0.085,"source":"Captured original YBA HUD panels","rowReferenceHeight":[0,0,0.5,0],"prestigeGold":[0.9372549653053284,0.7215686440467834,0.2196078598499298]}]====]) end
]=====]},
{At=823079,Old=[====[]====],New=[====[  ViewportSize=function()return workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920,1080)end,
]====]},
{At=823194,Old=[====[    local report={reason=reason,build="v016.39",nodes={}}
]====],New=[====[    local report={reason=reason,build="v016.40",nodes={}}
]====]},
{At=3115835,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.39",BuildText=_G.TheBestTools.Build,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.40",BuildText=_G.TheBestTools.Build,
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest captured HUD patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyCompleteHUDPatch(main)
local function applyHUDPolishPatch(source)
 assert(#source==3141801,"TheBest captured HUD patch: unexpected source size")
 local edits={{At=763871,Old=[====[]====],New=[====[ local moneyCleanup,discoveryDirty,reported
 local function openMoney()
  if not root or not deps.OpenMoney then return false,"Native money input is unavailable" end
  if moneyCleanup then pcall(moneyCleanup);moneyCleanup=nil end
  local ok,cleanup=deps.OpenMoney(root)
  if ok and type(cleanup)=="function" then moneyCleanup=cleanup end
  return ok,cleanup
 end
]====]},
{At=767283,Old=[====[   local track=Instance.new("Frame");track.Name="Track";track.BackgroundColor3=Color3.fromRGB(40,40,40);track.BorderSizePixel=2;track.BorderColor3=Color3.fromRGB(105,105,105);track.Size=UDim2.new(1,0,0,12);track.Parent=blood
]====],New=[====[   local track=Instance.new("Frame");track.Name="Track";track.BackgroundColor3=Color3.fromRGB(48,48,48);track.BorderSizePixel=0;track.Size=UDim2.new(1,0,0,12);track.Parent=blood
]====]},
{At=767783,Old=[====[]====],New=[====[   if money then
    local click=Instance.new("TextButton");click.Name="ClassicMoneyInput";click.Text="";click.BackgroundTransparency=1;click.AutoButtonColor=false;click.Size=UDim2.fromScale(3,1);click.ZIndex=10;click.Parent=money
    table.insert(changed,click.Activated:Connect(function()local ok,reason=openMoney();if not ok then warn("[Classic HUD] "..tostring(reason)) end end))
   end
]====]},
{At=768378,Old=[====[    Money=money and money:FindFirstChild("Money"),Blood=blood,BloodFill=fill}
]====],New=[====[    Money=money and money:FindFirstChild("Money"),Blood=blood,BloodFill=fill,OtherBars={}}
]====]},
{At=768790,Old=[====[]====],New=[====[  if moneyCleanup then pcall(moneyCleanup);moneyCleanup=nil end
]====]},
{At=769038,Old=[====[ local nativeExtras,nativeBloodFill,nativeMoney={}
]====],New=[====[ local nativeExtras,nativeBloodFill,nativeMoney,nativeStatuses={},nil,nil,{}
 local function statusCaption(value)
  local plain=tostring(value):gsub("<[^>]*>",""):upper()
  local key=plain:gsub("[^%w]","")
  if key:find("BLOOD",1,true) or key:find("RAGE",1,true) or key:find("FOOTWORK",1,true) or key:find("HAMON",1,true) or key:find("SPIN",1,true) or key:find("ENERGY",1,true) or key:find("HEAT",1,true) or key:find("AWAKENING",1,true) or key:find("FIGHTINGSPIRIT",1,true) or key:find("FURY",1,true) then return plain end
 end
]====]},
{At=769583,Old=[====[   if s.X<=0 or s.Y<=0 then
]====],New=[====[   if s.X<=0 or s.Y<=0 or (s.X>view.X*.55 or s.Y>view.Y*.58) and current.BackgroundTransparency==1 then
]====]},
{At=769692,Old=[====[     if child:IsA("GuiObject") and child.AbsoluteSize.X>0 and child.AbsoluteSize.Y>0 then
      local a,b=child.AbsolutePosition,child.AbsolutePosition+child.AbsoluteSize
]====],New=[====[     if child:IsA("GuiObject") and child.Visible and (child.BackgroundTransparency<1 or child:IsA("ImageLabel") or child:IsA("TextLabel") and child.Text~="") then
      local a,cs=bounds(child);local b=a+cs
      if cs.X>0 and cs.Y>0 then
]====]},
{At=770047,Old=[====[]====],New=[====[      end
]====]},
{At=770856,Old=[====[  if nativeCache and extrasValid and nativeCache[2]:IsDescendantOf(gui) and nativeCache[3]:IsDescendantOf(gui) then return table.unpack(nativeCache) end
]====],New=[====[  if nativeCache and not discoveryDirty and extrasValid and nativeCache[2]:IsDescendantOf(gui) and nativeCache[3]:IsDescendantOf(gui) then return table.unpack(nativeCache) end
  discoveryDirty=false
]====]},
{At=772261,Old=[====[    if object:IsA("GuiObject") and not object.Visible or object:IsA("ScreenGui") and not object.Enabled then return false end
]====],New=[====[    local state=hidden[object]
    if object:IsA("GuiObject") and not (state and state.Visible or not state and object.Visible) or object:IsA("ScreenGui") and not (state and state.Visible or not state and object.Enabled) then return false end
]====]},
{At=772618,Old=[====[  nativeExtras={};nativeBloodFill=nil;nativeMoney=nil
]====],New=[====[  nativeExtras={};nativeBloodFill=nil;nativeMoney=nil;nativeStatuses={}
  local statusLabels={}
]====]},
{At=773822,Old=[====[]====],New=[====[     if statusCaption(object.Text) then table.insert(statusLabels,object) end
]====]},
{At=774824,Old=[====[]====],New=[====[  -- New HUD artwork can sit outside the frame that owns its labels.
  local view=viewport()
  for _,object in ipairs(objects) do
   if not own(object) and object:IsA("GuiObject") and visible(object) then
    local p,s=bounds(object);local blocked=false;local ancestor=object
    while ancestor and ancestor~=gui do
     if key(ancestor.Name):find("quest",1,true) or key(ancestor.Name):find("chat",1,true) or key(ancestor.Name):find("daily",1,true) then blocked=true;break end
     ancestor=ancestor.Parent
    end
    if not blocked and p.X>=-view.X*.05 and p.X+s.X<view.X*.46 and p.Y>view.Y*.045 and p.Y<view.Y*.23 and p.Y+s.Y<view.Y*.3 then
     local text=object:IsA("TextLabel") and key(object.Text) or ""
     local numbers=object:IsA("TextLabel") and object.Text:match("^%s*%d+%s*/%s*%d+%s*$")
     local artwork=(object:IsA("ImageLabel") or object:IsA("Frame") and object.BackgroundTransparency<1) and (s.X>view.X*.2 and s.Y>view.Y*.025 or s.X>view.X*.05 and s.Y>view.Y*.08)
     if artwork or numbers or text=="health" or text=="experience" or text:match("^lv%d") then nativeExtras[object]=true end
    end
   end
  end
]====]},
{At=776465,Old=[====[]====],New=[====[  for _,label in ipairs(statusLabels) do
   local source=label.Parent;local position=bounds(label);local caption=statusCaption(label.Text)
   if position.X<view.X*.55 and position.Y<view.Y*.75 then
    local chosen,fill,best
    for _=1,3 do
     if not source or not source:IsA("GuiObject") or contains(source,healthLabel) or contains(source,xpLabel) or contains(source,playersHeader) then break end
     for _,object in ipairs(source:GetDescendants()) do
      if object:IsA("Frame") or object:IsA("ImageLabel") then
       local color=object:IsA("ImageLabel") and object.ImageColor3 or object.BackgroundColor3
       local name=key(object.Name);local colorful=math.max(color.R,color.G,color.B)-math.min(color.R,color.G,color.B)>.25
       if name=="fill" or colorful and object.BackgroundTransparency<1 then
        local p=bounds(object);local score=(name=="fill" and 1000 or 0)+(colorful and 500 or 0)-(p-position).Magnitude
        if not best or score>best then fill=object;chosen=source;best=score end
       end
      end
     end
     if fill then break end;source=source.Parent
    end
    if chosen then table.insert(nativeStatuses,{Source=chosen,Label=label,Fill=fill,Caption=caption});nativeExtras[chosen]=true end
   end
  end
  table.sort(nativeStatuses,function(a,b)return select(1,bounds(a.Label)).Y<select(1,bounds(b.Label)).Y end)
]====]},
{At=776920,Old=[====[   if hud then nativeCache={hud,indicators,list};return table.unpack(nativeCache) end
]====],New=[====[   if hud then
    nativeCache={hud,indicators,list}
    if deps.ReportMissing and not reported then
     local selection={indicators=indicators:GetFullName(),playerlist=list:GetFullName(),extra={}}
     for object in pairs(nativeExtras) do table.insert(selection.extra,object:GetFullName()) end
     deps.ReportMissing(gui,objects,"HUD enabled; native selection saved for overlap diagnostics",selection);reported=true
    end
    return table.unpack(nativeCache)
   end
]====]},
{At=777167,Old=[====[  if deps.ReportMissing then deps.ReportMissing(gui,objects,discoveryError) end
]====],New=[====[  if deps.ReportMissing and not reported then deps.ReportMissing(gui,objects,discoveryError);reported=true end
]====]},
{At=779859,Old=[====[   if amount~=nil then setText(widgets.Money,tostring(amount))
   elseif nativeMoney then setText(widgets.Money,nativeMoney.Text:gsub("[^%d]","")) end
]====],New=[====[   if amount==nil and nativeMoney then amount=tonumber((nativeMoney.Text:gsub("[,$%s]",""))) end
   if tonumber(amount) then setText(widgets.Money,string.format("%.0f",math.floor(tonumber(amount)))) end
]====]},
{At=780627,Old=[====[]====],New=[====[  local used={};local statusIndex=0
  for _,status in ipairs(nativeStatuses) do
   if status.Source.Parent and status.Fill.Parent then
    local isBlood=status.Caption:gsub("[^%w]",""):find("BLOOD",1,true)~=nil
    local bar=isBlood and widgets.Blood or widgets.OtherBars[status.Source]
    if not bar then bar=widgets.Blood:Clone();bar.Name="ClassicStatusBar";bar.Parent=root;widgets.OtherBars[status.Source]=bar end
    used[status.Source]=true
    bar.Visible=true;bar.Label.Text=status.Label.Text:gsub("<[^>]*>",""):upper();bar.Position=UDim2.fromScale(.058,.255+statusIndex*.045)
    bar.Track.Fill.BackgroundColor3=status.Fill:IsA("ImageLabel") and status.Fill.ImageColor3 or status.Fill.BackgroundColor3
    bar.Track.Fill.Size=UDim2.new(math.clamp(status.Fill.Size.X.Scale,0,1),-6,1,-6)
    statusIndex+=1
   end
  end
  for source,bar in pairs(widgets.OtherBars) do if not used[source] then bar:Destroy();widgets.OtherBars[source]=nil end end
]====]},
{At=780982,Old=[====[   players=deps.Players:GetPlayers();table.sort(players,function(a,b)return a.Name:lower()<b.Name:lower()end);playersDirty=false
]====],New=[====[   players=deps.Players:GetPlayers();playersDirty=false
]====]},
{At=781117,Old=[====[]====],New=[====[  table.sort(players,function(a,b)
   if a==b then return false end
   if a==deps.Player then return true end;if b==deps.Player then return false end
   local ap,bp=tonumber(stat(a,"Prestige",0)) or 0,tonumber(stat(b,"Prestige",0)) or 0
   if ap~=bp then return ap>bp end
   return a.Name:lower()<b.Name:lower()
  end)
]====]},
{At=784304,Old=[====[]====],New=[====[   reported=false;nativeCache=nil
]====]},
{At=784723,Old=[====[]====],New=[====[   table.insert(changed,deps.Gui().DescendantAdded:Connect(function(object)
    if object:IsA("TextLabel") and not object:IsDescendantOf(root) then
     task.defer(function()if root and object.Parent and statusCaption(object.Text) then discoveryDirty=true end end)
    end
   end))
]====]},
{At=785238,Old=[====[ return {SetEnabled=enable,Cleanup=function()if stopped then return end;generation+=1;stopped=true;stop()end}
]====],New=[====[ return {SetEnabled=enable,OpenMoney=openMoney,Cleanup=function()if stopped then return end;generation+=1;stopped=true;stop()end}
]====]},
{At=834688,Old=[====[]====],New=[====[local function createCapturedMoneyBridge(deps)
 local function own(object)
  while object do if object.Name:lower():find("thebest",1,true) then return true end;object=object.Parent end
  return false
 end
 local function shown(object)
  while object do
   if object:IsA("GuiObject") and not object.Visible or object:IsA("ScreenGui") and not object.Enabled then return false end
   object=object.Parent
  end
  return true
 end
 local function dispatch(event,...)
  local args=table.pack(...)
   if type(deps.Connections)=="function" then
    local read,connections=pcall(deps.Connections,event)
    if read then
     local invoked=false
     for _,connection in ipairs(connections) do
      local ok=pcall(function()
       if connection.Enabled==false then return end
       if type(connection.Fire)=="function" then connection:Fire(table.unpack(args,1,args.n));invoked=true
       elseif type(connection.Function)=="function" then connection.Function(table.unpack(args,1,args.n));invoked=true end
      end)
     end
     if invoked then return true end
    end
   elseif type(deps.Fire)=="function" then
    local ok=pcall(deps.Fire,event,table.unpack(args,1,args.n));if ok then return true end
   end
  return false
 end
 local function activate(button)
  for _,event in ipairs({button.Activated,button.MouseButton1Click}) do if dispatch(event,nil,1) then return true end end
  return false
 end
 local function open(overlay)
  local gui=deps.Gui();if not gui then return false,"PlayerGui is unavailable" end
  local marker,button
  local view=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920,1080)
  for _,object in ipairs(gui:GetDescendants()) do
   if not own(object) and (object:IsA("TextLabel") or object:IsA("TextButton")) and object.Text:gsub("[,%s]",""):match("^%$%d+") then
    local p=object.AbsolutePosition
    if deps.Bounds then p=deps.Bounds(object) end
    if p.X<view.X*.15 and p.Y>view.Y*.15 and p.Y<view.Y*.7 then marker=object;break end
   end
  end
  if not marker then return false,"Native money label was not found" end
  local scope=marker
  for _=1,7 do
   if not scope or scope:IsA("ScreenGui") then break end
   if scope:IsA("GuiButton") then button=scope;break end
   for _,child in ipairs(scope:GetChildren()) do if child:IsA("GuiButton") then button=child;break end end
   if button then break end;scope=scope.Parent
  end
  if not button then return false,"Native money button was not found" end
  local input
  for _,object in ipairs(scope:GetDescendants()) do
   if object:IsA("TextBox") then
    local current,open=object,true
    while current and current~=scope do if current:IsA("GuiObject") and not current.Visible then open=false;break end;current=current.Parent end
    if open then input=object;break end
   end
  end
  local previous={}
  for _,object in ipairs(gui:GetDescendants()) do if object:IsA("TextBox") then previous[object]=shown(object) end end
  if not input and not activate(button) then return false,"Executor cannot invoke the native money button" end
  for _=1,12 do
   if input then break end
   for _,object in ipairs(gui:GetDescendants()) do
    if object:IsA("TextBox") and not own(object) then
     local context=(object.Name.." "..object.PlaceholderText.." "..object:GetFullName()):lower()
     local inWidget=object:IsDescendantOf(button) or scope and object:IsDescendantOf(scope)
     local opened=previous[object]~=true and shown(object) or previous[object]==nil
     local named=context:find("amount",1,true) or context:find("money",1,true) or context:find("сум",1,true)
     if inWidget or opened and named then input=object;break end
    end
   end
   if input then break end;task.wait()
  end
  if not input then return false,"Native money input did not open" end
  if shown(input) then if deps.Focus then deps.Focus(input) else input:CaptureFocus() end;return true end
  -- Keep the native hierarchy intact; forward manual text entry to its handlers.
  local host=Instance.new("Frame");host.Name="ClassicMoneyPrompt";host.Position=UDim2.fromScale(.06,.5);host.Size=UDim2.fromOffset(230,38);host.BackgroundColor3=Color3.fromRGB(35,30,22);host.BorderColor3=Color3.fromRGB(151,121,57);host.ZIndex=20;host.Parent=overlay
  local proxy=Instance.new("TextBox");proxy.Name="Amount";proxy.Text="";proxy.PlaceholderText=input.PlaceholderText~="" and input.PlaceholderText or "Amount";proxy.Font=Enum.Font.SourceSans;proxy.TextColor3=Color3.new(1,1,1);proxy.Position=UDim2.fromOffset(4,2);proxy.Size=UDim2.new(1,-8,1,-4);proxy.ZIndex=21;proxy.TextSize=18;proxy.BackgroundTransparency=1;proxy.Parent=host
  local finished=false;local lost
  local function cleanup()
   if finished then return end;finished=true
   if lost then lost:Disconnect() end
   host:Destroy()
  end
  local function submit(enter,key)
   if finished then return end
   input.Text=proxy.Text
   task.defer(function()
    if input.Parent and not dispatch(input.FocusLost,enter,key) then warn("[Classic HUD] Native money submit handler is unavailable") end
    cleanup()
   end)
  end
  if deps.ConnectInput then lost=deps.ConnectInput(proxy,submit) else lost=proxy.FocusLost:Connect(submit) end
  if deps.Focus then deps.Focus(proxy) else proxy:CaptureFocus() end
  return true,cleanup
 end
 return {Open=open}
end

 local moneyBridge=createCapturedMoneyBridge({Gui=function()return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")end,Connections=getconnections,Fire=firesignal})
]====]},
{At=834723,Old=[====[]====],New=[====[  OpenMoney=moneyBridge.Open,
]====]},
{At=835262,Old=[====[  ReportMissing=function(gui,objects,reason)
]====],New=[====[  ReportMissing=function(gui,objects,reason,selection)
]====]},
{At=835377,Old=[====[    local report={reason=reason,build="v016.40",nodes={}}
]====],New=[====[    local report={reason=reason,build="v016.41",selection=selection,nodes={}}
]====]},
{At=835606,Old=[====[]====],New=[====[      if object:IsA("TextLabel") then node.text=object.Text:sub(1,80) elseif object:IsA("ImageLabel") then node.image=object.Image end
]====]},
{At=3128018,Old=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.40",BuildText=_G.TheBestTools.Build,
]====],New=[====[		Animation=animationButton,AnimationMenu=animationMenu,LayoutButton=layoutButton,FooterKey=footerKey,BuildLabel=buildLabel,BuildShort="v016.41",BuildText=_G.TheBestTools.Build,
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits) do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest captured HUD patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New)
  cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor))
 return table.concat(pieces)
end
main=applyHUDPolishPatch(main)
local function applyGoldaParryPatch(source)
 assert(#source==3153656,"TheBest parry patch: unexpected source size")
 local edits={{At=41634,Old=[====[]====],New=[====[	autoParryVersion = "V1",
	autoParryV2 = {},
]====]},
{At=63056,Old=[====[ local runtime={Build="v016.31 · 24.11.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.42 · 01.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=315315,Old=[====[]====],New=[====[russian["Parry implementation"]="Версия автопарирования"
russian["V2 uses Golda animation timings."]="V2 использует тайминги анимаций Golda."
russian["Ping compensation"]="Компенсация пинга"
russian["Ping multiplier"]="Множитель пинга"
russian["Facing check"]="Проверка направления"
russian["Parry animation"]="Анимация для парирования"
russian["Animation ID"]="ID анимации"
russian["Animation name"]="Название анимации"
russian["Parry after (sec)"]="Парировать через (сек)"
russian["Block hold (sec)"]="Держать блок (сек)"
russian["Max parry distance"]="Дальность парирования"
russian["Repeat at (sec)"]="Повторы через (сек)"
russian["Animation facing check"]="Направление для этой анимации"
russian["Facing angle (deg)"]="Угол направления (град)"
russian["Distance based timing"]="Тайминг по расстоянию"
russian["Distance / delay steps"]="Расстояние / задержка"
russian["Animation enabled"]="Анимация включена"
russian["New parry animation"]="Новая анимация парирования"
russian["Save parry animation"]="Сохранить анимацию парирования"
russian["Delete parry animation"]="Удалить анимацию парирования"
russian["Enter animation settings, then save."]="Заполни настройки анимации и сохрани."
russian["Enter a valid animation ID."]="Введи корректный ID анимации."
russian["Enter valid numbers."]="Введи корректные числа."
russian["Parry animation saved."]="Анимация парирования сохранена."
russian["Parry animation deleted."]="Анимация парирования удалена."
russian["Name"]="Название"
]====]},
{At=660743,Old=[====[]====],New=[====[		AutoParry._generation = 0
]====]},
{At=662630,Old=[====[]====],New=[====[			local generation=AutoParry._generation
			if not AutoParry._active or not PARRY_CONFIG.enabled then return false end
]====]},
{At=663288,Old=[====[]====],New=[====[			if generation~=AutoParry._generation or not PARRY_CONFIG.enabled then return false end
			AutoParry._blockingRemote=remote
]====]},
{At=663390,Old=[====[			remote:FireServer("StopBlocking", nil)
]====],New=[====[			if generation==AutoParry._generation then
				remote:FireServer("StopBlocking", nil)
				AutoParry._blockingRemote=nil
			end
]====]},
{At=665657,Old=[====[]====],New=[====[			local generation=AutoParry._generation
]====]},
{At=665713,Old=[====[]====],New=[====[				if generation~=AutoParry._generation or not AutoParry._active then return end
]====]},
{At=666281,Old=[====[]====],New=[====[			if not AutoParry._active then AutoParry._generation+=1 end
]====]},
{At=666647,Old=[====[]====],New=[====[			AutoParry._generation+=1
			if AutoParry._blockingRemote then
				pcall(function()AutoParry._blockingRemote:FireServer("StopBlocking",nil)end)
				AutoParry._blockingRemote=nil
			end
]====]},
{At=667134,Old=[====[]====],New="\n"..[====[
-- THEBEST_GOLDA_PARRY_V2_42
local parryVersionUI=(function()
 local sources=(function()
-- Original recovered factory bodies; dependencies are bound by combat-v2.luau.
local sources={}
sources[1316]=function(__GoldaRecoveredContext)
    return function(_,P)
        if not __GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]then
            return;
        end;
        local q=tostring(P.Animation and P.Animation.AnimationId or""):match("%d+");
        if not(q)then
            return;
        end;
        local W=_:FindFirstAncestorOfClass("Model");
        local A,C=__GoldaRecoveredContext.c(_,W);
        local c,z=C and not __GoldaRecoveredContext.o.pilotOwn[P];
        if c then
            local V=P.Looped;
            z=if V then A=="my stand"and not tostring(P.Name):lower():find("idle")and P.Name~="Walk"and P.Name~="Move"else not V;
        else
            z=c;
        end;
        if z then
            __GoldaRecoveredContext.K[5][__GoldaRecoveredContext.K[4]]=os.clock();
            __GoldaRecoveredContext.T.mine[P]=os.clock();
        end;
        if C then
            if A=="my stand"then
                __GoldaRecoveredContext.T.myStand=W;
            end;
        end;
        if C then
            if A=="my character"then
                if P.Name=="Run"then
                    __GoldaRecoveredContext.i[5][__GoldaRecoveredContext.i[4]]=P;
                elseif q==__GoldaRecoveredContext.w then
                    __GoldaRecoveredContext.i[5][__GoldaRecoveredContext.i[4]]=P;
                end;
            end;
        end;
        local K,w,i=tostring(P.Name):lower(),C and A=="my stand"and not __GoldaRecoveredContext.o.pilotOwn[P];
        if w then
            c=P.Looped;
            i=if c then not(K:find("idle")or K:find("walk")or K:find("run")or K:find("float")or K:find("pose")or K=="move")else not c;
        else
            i=w;
        end;
        if i then
            __GoldaRecoveredContext.j[P]=os.clock();
        end;
        w=not C;
        K=(if C then w else __GoldaRecoveredContext.settings.ap)and __GoldaRecoveredContext.O(__GoldaRecoveredContext.S,q)or nil;
        K=K and(if K.enabled==false then nil else K);
        local j;
        local V,t=__GoldaRecoveredContext.settings.logger and(if C then __GoldaRecoveredContext.settings.loggerMine else w);
        if V then
            c,i=__GoldaRecoveredContext.l.Character and __GoldaRecoveredContext.l.Character:FindFirstChild("HumanoidRootPart"),__GoldaRecoveredContext.s(W);
            z=c and i and(i-c.Position).Magnitude or nil;
            if z==nil or z<=__GoldaRecoveredContext.settings.loggerRadius then
                j=__GoldaRecoveredContext.y[5][__GoldaRecoveredContext.y[4]].Add({id=q,track=P.Name,model=W and W.Name or"?",source=C and"me"or(A=="other player"and"player"or"stand"),stand=if C then w else A~="other player",dist=z,ap=K~=nil});
            else end;
            t=j;
        else
            t=j;
        end;
        if C then
            if __GoldaRecoveredContext.settings.aim then
                __GoldaRecoveredContext.X(q);
            end;
        end;
        if C then
            if __GoldaRecoveredContext.o.aimSwing then
                __GoldaRecoveredContext.o.aimSwing(q,P);
            end;
        end;
        if C then
            return;
        end;
        local j=__GoldaRecoveredContext.k(_,W);
        local s=j and j.Parent or W;
        if q=="4263928734"then
            if s then
                __GoldaRecoveredContext.o.blocks[s]=P;
            end;
        end;
        V=P.Looped;
        c=if V then A~="other player"and not tostring(P.Name):lower():find("idle")else not V;
        if c then
            V=j and j.Parent;
            _=V and(__GoldaRecoveredContext.M:GetPlayerFromCharacter(V));
            if _ then
                z,A=__GoldaRecoveredContext.T.others,{};
                A.at,A.body,z[_]=os.clock(),W,A;
            end;
        end;
        if __GoldaRecoveredContext.settings.friendNoAp then
            if __GoldaRecoveredContext.x.ownsMove(W,j)then
                if t then
                    t("Friend's move, left alone",true);
                end;
                return;
            end;
        end;
        if __GoldaRecoveredContext.settings.lag then
            if __GoldaRecoveredContext.settings.lagDodge then
                if __GoldaRecoveredContext.Y.onAttack then
                    V=__GoldaRecoveredContext.O(__GoldaRecoveredContext.S,q);
                    if V then
                        if V.enabled~=false then
                            i=__GoldaRecoveredContext.F(W,j);
                            if i then
                                pcall(__GoldaRecoveredContext.Y.onAttack,i.Position,V);
                            end;
                        end;
                    end;
                end;
            end;
        end;
        if __GoldaRecoveredContext.settings.autoEscape and not __GoldaRecoveredContext.o.pilot then
            i=__GoldaRecoveredContext.O(__GoldaRecoveredContext.o.escape,q);
            if i and i.enabled~=false then
                local T=os.clock();
                local y=__GoldaRecoveredContext.o.presetFor(__GoldaRecoveredContext.settings.escapePresets,__GoldaRecoveredContext.o.myStand())or __GoldaRecoveredContext.o.presetDefault(__GoldaRecoveredContext.o.ESCAPE);
                local function X(k)
                    local M,x=pcall(function()
                        return Enum.KeyCode[k];
                    end);
                    local Y=M and x and k~="None"and T>=(__GoldaRecoveredContext.o.escapeReady[k]or 0)and x or nil;
                    return Y;
                end;
                local k=X(y.key);
                local M,x=i.second~=false and X(y.key2)or nil;
                if(k or M)and __GoldaRecoveredContext.b(W,j,i,"Escape")then
                    local X=__GoldaRecoveredContext.F(W,j);
                    C=__GoldaRecoveredContext.l.Character and __GoldaRecoveredContext.l.Character:FindFirstChild("HumanoidRootPart");
                    c=M and X and C and(X.Position-C.Position).Magnitude<y.near;
                    if c then
                        k=nil;
                        x=k;
                    else
                        x=k;
                    end;
                    V=math.max((tonumber(i.delay)or 0)-(__GoldaRecoveredContext.settings.pingAdapt and __GoldaRecoveredContext.J()*__GoldaRecoveredContext.settings.pingMul or 0),0);
                    _=c and 0 or V;
                    if x then
                        __GoldaRecoveredContext.o.escapeReady[y.key]=T+_+math.max(y.cd,0);
                    end;
                    if M then
                        __GoldaRecoveredContext.o.escapeReady[y.key2]=T+_+math.max(y.cd2,0);
                    end;
                    __GoldaRecoveredContext.o.counterUntil=math.max(__GoldaRecoveredContext.o.counterUntil,T+V+0.6);
                    task.delay(_,function()
                        if __GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]then
                            if __GoldaRecoveredContext.settings.autoEscape then
                                __GoldaRecoveredContext.o.skip(X,x,M,y);
                            end;
                        end;
                    end);
                else
                    x=k;
                end;
            end;
        end;
        if __GoldaRecoveredContext.settings.autoCounter and os.clock()>=__GoldaRecoveredContext.o.counterUntil then
            i=__GoldaRecoveredContext.O(__GoldaRecoveredContext.S,q);
            _=i and i.enabled~=false and setmetatable({distance=tonumber(i.counterDist)or __GoldaRecoveredContext.settings.counterDist},{__index=i});
            if _ and(__GoldaRecoveredContext.b(W,j,_,"Counter"))then
                local T,S,y,X=os.clock();
                c,V=ipairs,__GoldaRecoveredContext.runtime[68](__GoldaRecoveredContext.o.countersNow());
                for k,M in c(__GoldaRecoveredContext.runtime:ny(V))do
                    for u=1,3,1 do
                        local x=M["key"..u];
                        k,C=pcall(function()
                            return Enum.KeyCode[x];
                        end);
                        if not X and k and C and x~="None"and T>=__GoldaRecoveredContext.o.counterReady(M)[u]then
                            S,X=M,C;
                            y=u;
                        else end;
                    end;
                end;
                if X then
                    local u=__GoldaRecoveredContext.l.Character;
                    local k=S.specs and u and not u:FindFirstChildOfClass("Tool")and __GoldaRecoveredContext.o.DIGITS[tonumber(S.slot)];
                    __GoldaRecoveredContext.o.counterReady(S)[y]=T+math.max(tonumber(S["cd"..y])or 0,0);
                    __GoldaRecoveredContext.o.counterUntil=T+math.max(1,(i.startsec or 0)+(i.hold or 0.5)+0.2,k and S.away+0.4 or 0);
                    __GoldaRecoveredContext.o.letGoF();
                    task.spawn(function()
                        local T;
                        if k then
                            local y=os.clock();
                            __GoldaRecoveredContext.m[23](k,0.05);
                            T=(u:FindFirstChildOfClass("Tool"));
                            while if T then not T else os.clock()-y<0.25 do
                                __GoldaRecoveredContext.m[24].Heartbeat:Wait();
                                T=(u:FindFirstChildOfClass("Tool"));
                            end;
                        else end;
                        __GoldaRecoveredContext.o.specPress=S.specs and X;
                        __GoldaRecoveredContext.m[23](X,0.05);
                        __GoldaRecoveredContext.o.specPress=nil;
                        if T then
                            task.wait(S.away);
                            if __GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]then
                                if T.Parent==u then
                                    if __GoldaRecoveredContext.l.Character==u then
                                        __GoldaRecoveredContext.m[23](k,0.05);
                                    end;
                                end;
                            end;
                        end;
                    end);
                end;
            end;
        end;
        if __GoldaRecoveredContext.settings.m1Trade then
            local u=__GoldaRecoveredContext.O(__GoldaRecoveredContext.o.m1,q);
            if u and u.enabled~=false then
                local function T()
                    local S=__GoldaRecoveredContext.l.Character and __GoldaRecoveredContext.l.Character:FindFirstChild("RemoteEvent");
                    if not S then
                        return;
                    end;
                    local y=math.max(math.floor(tonumber(u.clicks)or 1),1);
                    for X=1,y,1 do
                        if X>1 then
                            task.wait(math.max(tonumber(u.every)or 0.35,0));
                        end;
                        X=__GoldaRecoveredContext.o.swing and os.clock()-__GoldaRecoveredContext.o.swing.at<0.8 or os.clock()-__GoldaRecoveredContext.o.clickAt<0.8;
                        local y=setmetatable({distance=math.min(tonumber(u.distance)or 0,X and __GoldaRecoveredContext.settings.m1Range or __GoldaRecoveredContext.settings.m1FirstRange)},{__index=u});
                        if __GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]then
                            if __GoldaRecoveredContext.settings.m1Trade then
                                if not(__GoldaRecoveredContext.b(W,j,y,"M1"))then
                                    return;
                                end;
                            else
                                return;
                            end;
                        else
                            return;
                        end;
                        X,y=s and(s:FindFirstChild("Blocking_Capacity")),s and __GoldaRecoveredContext.o.blocks[s];
                        if X then
                            if X:IsA("ValueBase")then
                                local s=tonumber(X.Value);
                                if s then
                                    if s>0 then
                                        return;
                                    elseif y then
                                        if y.IsPlaying then
                                            return;
                                        end;
                                    end;
                                elseif y then
                                    if y.IsPlaying then
                                        return;
                                    end;
                                end;
                            elseif y then
                                if y.IsPlaying then
                                    return;
                                end;
                            end;
                        elseif y then
                            if y.IsPlaying then
                                return;
                            end;
                        end;
                        y=math.max(tonumber(u.hold)or 0.1,0.03);
                        __GoldaRecoveredContext.o.m1Until=math.max(__GoldaRecoveredContext.o.m1Until,os.clock()+y+0.45);
                        if __GoldaRecoveredContext.o.letGoF()then
                            __GoldaRecoveredContext.m[24].Heartbeat:Wait();
                        end;
                        if __GoldaRecoveredContext.o.m1Click then
                            __GoldaRecoveredContext.o.m1Click();
                        end;
                        pcall(function()
                            S:FireServer("HoldAttack",{Bool=true,Type="m1"});
                        end);
                        task.wait(y);
                        pcall(function()
                            S:FireServer("HoldAttack",{Bool=false,Type="m1"});
                        end);
                    end;
                end;
                local S=math.max(tonumber(u.delay)or 0,0);
                if u.after then
                    local u=false;
                    local function s()
                        if u then
                            return;
                        end;
                        u=true;
                        task.delay(S,T);
                    end;
                    pcall(function()
                        P.Stopped:Once(s);
                    end);
                    C=(P.Length or 0)/math.max(P.Speed or 1,0.01);
                    task.delay((C>0 and C or 1)+0.1,s);
                else
                    task.delay(S,T);
                end;
            end;
        end;
        if __GoldaRecoveredContext.settings.ap and K then
            local u=K;
        do
            _,V=u.startsec or 0,0;
            if u.farOn then
                C,i=__GoldaRecoveredContext.l.Character and __GoldaRecoveredContext.l.Character:FindFirstChild("HumanoidRootPart"),__GoldaRecoveredContext.F(W,j);
                z=C and i and(i.Position-C.Position).Magnitude or nil;
                A=__GoldaRecoveredContext.e(u,z);
                if A then
                    _,V=A,A-_;
                else end;
            else end;
            local K={_};
            for T,T in ipairs(u.repeats or{})do
                table.insert(K,T+V);
            end;
            c=__GoldaRecoveredContext.settings.pingAdapt and __GoldaRecoveredContext.J()*__GoldaRecoveredContext.settings.pingMul or 0;
            if __GoldaRecoveredContext.settings.holdMoves then
                if os.clock()>=__GoldaRecoveredContext.o.counterUntil then
                    __GoldaRecoveredContext.o.guardUntil=math.max(__GoldaRecoveredContext.o.guardUntil,os.clock()+math.max(table.unpack(K))-c+(u.hold or 0.2));
                end;
            end;
            local T={};
            local function i(S,s,y)
                T[S]=s;
                if t then
                    S={};
                    for X=1,#K,1 do
                        table.insert(S,T[X]or"...");
                    end;
                    s=true;
                    for X,X in pairs(T)do
                        s=if X:find("^F at")then s else false;
                    end;
                    t(table.concat(S,"  |  "),s and y);
                end;
            end;
            if t then
                t(#K==1 and string.format("F at %.2fs coming",K[1])or#K.." presses coming",true);
            end;
            w=ipairs;
            for T,S in w(K)do
                local K,s=math.max(S-c,0),false;
                if K>=__GoldaRecoveredContext.o.F_GAP then
                    task.delay(math.max(K-__GoldaRecoveredContext.o.F_GAP-0.02,0),function()
                        s=__GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]and __GoldaRecoveredContext.settings.ap and os.clock()>=math.max(__GoldaRecoveredContext.o.counterUntil,__GoldaRecoveredContext.o.m1Until)and __GoldaRecoveredContext.o.ownF()and __GoldaRecoveredContext.b(W,j,u,"AP")and __GoldaRecoveredContext.o.letGoF();
                    end);
                end;
                task.delay(K,function()
                    if __GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]then
                        if not(__GoldaRecoveredContext.settings.ap)then
                            return;
                        end;
                    else
                        return;
                    end;
                    local c,K=os.clock()+(tonumber(u.hold)or 0);
                    if os.clock()<__GoldaRecoveredContext.o.m1Until then
                        if os.clock()>=__GoldaRecoveredContext.o.counterUntil then
                            local y=os.clock();
                            while true do
                                task.wait(__GoldaRecoveredContext.o.m1Until-os.clock());
                                local X=__GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]and __GoldaRecoveredContext.settings.ap;
                                local k=if X then os.clock()>=__GoldaRecoveredContext.o.m1Until else not X;
                                if k then
                                    break;
                                end;
                            end;
                            if __GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]then
                                if not(__GoldaRecoveredContext.settings.ap)then
                                    return;
                                end;
                            else
                                return;
                            end;
                            K=os.clock()-y;
                        else end;
                    else end;
                    local y=os.clock()<__GoldaRecoveredContext.o.counterUntil and"countering"or K and c-os.clock()<0.1 and"M1 trading";
                    if y then
                        i(T,string.format("skipped %.2fs: %s",S,y),false);
                        return;
                    end;
                    local y,X=__GoldaRecoveredContext.b(W,j,u,"AP");
                    if y or s then
                        if __GoldaRecoveredContext.o.ownF()then
                            i(T,string.format("F at %.2fs: your block",S),true);
                            return;
                        end;
                        i(T,string.format("F at %.2fs",S)..(K and string.format(", waited %.2fs: M1 trading",K)or""),true);
                        if not(__GoldaRecoveredContext.o.pressF(c))then
                            i(T,string.format("skipped %.2fs: F just went up",S),false);
                        end;
                    else
                        i(T,string.format("skipped %.2fs: %s",S,X or"?"),false);
                    end;
                end);
            end;
        end;end;
        if __GoldaRecoveredContext.settings.antiTS then
            local u=__GoldaRecoveredContext.O(__GoldaRecoveredContext.o.ts,q);
            if u and u.enabled~=false then
                task.delay(math.max(tonumber(u.delay)or 1.5,0),function()
                    local c=__GoldaRecoveredContext.l.Character;
                    local K=c and(c:FindFirstChild("HumanoidRootPart"));
                    local T=c and(c:FindFirstChildOfClass("Humanoid"));
                    if __GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]then
                        if __GoldaRecoveredContext.settings.antiTS then
                            if __GoldaRecoveredContext.o.away then
                                return;
                            elseif not K then
                                return;
                            elseif T then
                                if T.Health<=0 then
                                    return;
                                elseif not(__GoldaRecoveredContext.b(W,j,u,"TS"))then
                                    return;
                                end;
                            else
                                return;
                            end;
                        else
                            return;
                        end;
                    else
                        return;
                    end;
                    __GoldaRecoveredContext.o.away=true;
                    local i=K.CFrame;
                    local S=CFrame.new(i.Position+Vector3.new(0,tonumber(u.height)or 500,0));
                    local l;
                    pcall(function()
                        local s=c.Archivable;
                        c.Archivable=true;
                        l=c:Clone();
                        c.Archivable=s;
                        s=l;
                        for c,c in ipairs(s:GetDescendants())do
                            if c:IsA("BasePart")then
                                c.Anchored=true;
                                c.CanCollide=false;
                                c.CanQuery=false;
                                c.CanTouch=false;
                            elseif c:IsA("LuaSourceContainer")then
                                c:Destroy();
                            elseif c:IsA("Sound")then
                                c:Destroy();
                            end;
                        end;
                        s=l:FindFirstChildOfClass("Humanoid");
                        if s then
                            s.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;
                        end;
                        l.Name="GoldaYBA_You";
                        s=l;
                        s.Parent=workspace;
                    end);
                    T=Enum.RenderPriority.Camera.Value;
                    local function c()
                        if K.Parent then
                            K.CFrame=i;
                        end;
                    end;
                    __GoldaRecoveredContext.m[24]:BindToRenderStep("GoldaYBA_TSDown",T-1,c);
                    local function c()
                        if K.Parent then
                            K.CFrame=S;
                        end;
                    end;
                    __GoldaRecoveredContext.m[24]:BindToRenderStep("GoldaYBA_TSUp",T+2,c);
                    local function T()
                        if not(K.Parent)then
                            return;
                        end;
                        K.CFrame=S;
                        K.AssemblyLinearVelocity=Vector3.new(0.0,0.0,0.0);
                    end;
                    c=__GoldaRecoveredContext.m[24].Heartbeat:Connect(T);
                    task.wait(math.max(tonumber(u.away)or 0.8,0.05));
                    c:Disconnect();
                    __GoldaRecoveredContext.m[24]:UnbindFromRenderStep("GoldaYBA_TSDown");
                    __GoldaRecoveredContext.m[24]:UnbindFromRenderStep("GoldaYBA_TSUp");
                    if K.Parent then
                        K.CFrame=i;
                        K.AssemblyLinearVelocity=Vector3.new(0.0,0.0,0.0);
                    end;
                    if l then
                        l:Destroy();
                    end;
                    __GoldaRecoveredContext.o.away=false;
                end);
            end;
        end;
        if __GoldaRecoveredContext.settings.antiCounter then
            w=__GoldaRecoveredContext.O(__GoldaRecoveredContext.o.anti,q);
            if w then
                if w.enabled~=false then
                    if __GoldaRecoveredContext.b(W,j,w,"Anti counter")then
                        __GoldaRecoveredContext.o.dodgeFrom=__GoldaRecoveredContext.F(W,j);
                        __GoldaRecoveredContext.o.dodgeUntil=os.clock()+math.max(tonumber(w.stay)or 1,0.1);
                    end;
                end;
            end;
        end;
        if __GoldaRecoveredContext.settings.barrage then
            local u=__GoldaRecoveredContext.O(__GoldaRecoveredContext.H,q);
            if u and u.enabled~=false then
                local c,K=os.clock(),false;
                pcall(function()
                    P.Stopped:Once(function()
                        local T,w=P.Length or 0,math.max(P.Speed or 1,0.01);
                        if T>0 then
                            if os.clock()-c<T/w-0.08 then
                                K=true;
                            end;
                        end;
                    end);
                end);
                local function c()
                    local T=P.IsPlaying or not K;
                    return T;
                end;
                task.delay(u.delay or 0,function()
                    if __GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]then
                        if __GoldaRecoveredContext.settings.barrage then
                            if c()then
                                if not(__GoldaRecoveredContext.b(W,j,u,"BR"))then
                                    return;
                                end;
                            else
                                return;
                            end;
                        else
                            return;
                        end;
                    else
                        return;
                    end;
                    local c=__GoldaRecoveredContext.m[27]();
                    if not c then
                        return;
                    end;
                    local T=__GoldaRecoveredContext.settings.barrageRange;
                    local w,i,O={distance=T,facing=u.facing,facingAngle=(u.facingAngle or 60)+20},{distance=T},j and j.Parent;
                    if __GoldaRecoveredContext.o.downed[O]then
                        return;
                    elseif not(__GoldaRecoveredContext.b(W,j,i,"BR"))then
                        return;
                    end;
                    local S,l=os.clock(),false;
                    T=__GoldaRecoveredContext.m[28].InputBegan:Connect(function(s)
                        if s.KeyCode==c then
                            if os.clock()-S>0.15 then
                                l=true;
                            end;
                        end;
                    end);
                    __GoldaRecoveredContext.m[29](c);
                    while true do
                        local s=__GoldaRecoveredContext.L[5][__GoldaRecoveredContext.L[4]]and __GoldaRecoveredContext.settings.barrage;
                        if not(s and os.clock()-S<(tonumber(u.hold)or 0))then
                            break;
                        end;
                        task.wait();
                        s=K or P.Looped and not P.IsPlaying;
                        if l or __GoldaRecoveredContext.o.downed[O]then
                            break;
                        elseif not(__GoldaRecoveredContext.b(W,j,s and i or w,"BR"))then
                            break;
                        end;
                    end;
                    T:Disconnect();
                    __GoldaRecoveredContext.m[30](c);
                end);
            end;
        end;
    end
end

sources[1409]=function(__GoldaRecoveredContext)
    return function(u,m)
        for L in tostring(u):gmatch("%d+")do
            if L==m then
                return true;
            end;
        end;
        return false;
    end
end

sources[1453]=function(__GoldaRecoveredContext)
    return function(u)
        if not u then
            return nil;
        end;
        local m=u:FindFirstChild("HumanoidRootPart")or u.PrimaryPart;
        if m then
            return m.Position;
        end;
        local m,L=pcall(function()
            return u:GetPivot();
        end);
        return m and L and L.Position or nil;
    end
end

sources[1464]=function(__GoldaRecoveredContext)
    return function(u,L)
        local c,o=ipairs,u.list;
        for u,u in c(o)do
            if __GoldaRecoveredContext.m(u.id,L)then
                return u;
            end;
        end;
        return nil;
    end
end

sources[1478]=function(__GoldaRecoveredContext)
    return function(u,o)
        local K=__GoldaRecoveredContext.m.Character;
        if K then
            if u:IsDescendantOf(K)then
                if o==K then
                    return"my character",true;
                elseif o==nil then
                    return"my character",true;
                end;
                return"my stand",true;
            end;
        end;
        if __GoldaRecoveredContext.L(o)then
            return"my stand",true;
        end;
        if o then
            if __GoldaRecoveredContext.c:GetPlayerFromCharacter(o)then
                return"other player",false;
            end;
        end;
        return"other stand/NPC",false;
    end
end

sources[1479]=function(__GoldaRecoveredContext)
    return function(u,L)
        local c=u;
        while c and c~=workspace do
            if c:IsA("Model")then
                if __GoldaRecoveredContext.m:GetPlayerFromCharacter(c)then
                    return c:FindFirstChild("HumanoidRootPart");
                end;
            end;
            c=c.Parent;
        end;
        u=L and __GoldaRecoveredContext.m:FindFirstChild(L.Name);
        c=u and u.Character;
        return c and c:FindFirstChild("HumanoidRootPart")or L and L:FindFirstChild("HumanoidRootPart");
    end
end

sources[1480]=function(__GoldaRecoveredContext)
    return function(u,m)
        if m then
            if m.Parent then
                return m;
            end;
        end;
        m=u and(u:FindFirstChild("HumanoidRootPart"));
        if m then
            if m.Parent then
                return m;
            end;
        end;
        return nil;
    end
end

sources[1481]=function(__GoldaRecoveredContext)
    return function(u,K,T,w)
        local i,j=__GoldaRecoveredContext.m(u,K),__GoldaRecoveredContext.L.Character and __GoldaRecoveredContext.L.Character:FindFirstChild("HumanoidRootPart");
        if not(j)then
            return false,"no character";
        end;
        if not(i)then
            return false,"they're gone";
        end;
        u=(i.Position-j.Position).Magnitude;
        if u>(T.distance or 0)then
            return false,string.format("too far (%d studs)",math.floor(u));
        end;
        u=T.facing and(w~="AP"or __GoldaRecoveredContext.settings.facingEnabled);
        if u then
            if not(__GoldaRecoveredContext.o())then
                local u,m=T.facingAngle or 60,K or i;
                w=j.Position-m.Position;
                w=Vector3.new(w.X,0,w.Z);
                local L=m.CFrame.LookVector;
                L=Vector3.new(L.X,0,L.Z);
                if w.Magnitude>0.01 then
                    if L.Magnitude>0.01 then
                        m=L.Unit:Dot(w.Unit);
                        local L=math.deg(math.acos(math.clamp(m,-1,1)));
                        if L>u then
                            return false,string.format("not facing (%d deg)",math.floor(L));
                        end;
                    end;
                end;
            end;
        end;
        return true;
    end
end

sources[1482]=function(__GoldaRecoveredContext)
    return function(u,L)
        if u.farOn then
            if not(L)then
                return nil;
            end;
        else
            return nil;
        end;
        local c,o,K=ipairs,u.farSteps;
        for u,u in c(__GoldaRecoveredContext.m(o))do
            K=if L>=u[1]then u[2]else K;
        end;
        return K;
    end
end

sources[1511]=function(__GoldaRecoveredContext)
    return function(u)
        if not(u)then
            return false;
        end;
        local L,c=ipairs,{"Owner","Player"};
        for o,K in L(c)do
            o=u:FindFirstChild(K);
            local L=o and(o:IsA("ObjectValue")or o:IsA("StringValue"));
            if L then
                if o.Value==__GoldaRecoveredContext.m then
                    return true;
                elseif o.Value==__GoldaRecoveredContext.m.Name then
                    return true;
                elseif o.Value==__GoldaRecoveredContext.m.DisplayName then
                    return true;
                end;
            end;
            o=u:GetAttribute(K);
            if o~=nil then
                if o==__GoldaRecoveredContext.m.Name then
                    return true;
                elseif o==__GoldaRecoveredContext.m.DisplayName then
                    return true;
                elseif o==__GoldaRecoveredContext.m.UserId then
                    return true;
                end;
            end;
        end;
        return false;
    end
end

sources[1512]=function(__GoldaRecoveredContext)
    return function()
        local u=__GoldaRecoveredContext.m.Character and __GoldaRecoveredContext.m.Character:FindFirstChildOfClass("Humanoid");
        if not(u)then
            return false;
        end;
        if u.FloorMaterial==Enum.Material.Air then
            return true;
        end;
        local m=u:GetState();
        return m==Enum.HumanoidStateType.Jumping or m==Enum.HumanoidStateType.Freefall;
    end
end

sources[1513]=function(__GoldaRecoveredContext)
    return function(u)
        local m={};
        for L,c in tostring(u or""):gmatch("([%d%.]+)%s*/%s*([%d%.]+)")do
            L,c=tonumber(L),tonumber(c);
            if L then
                if c then
                    table.insert(m,{L,c});
                end;
            end;
        end;
        table.sort(m,function(u,L)
            return u[1]<L[1];
        end);
        return m;
    end
end

sources[1378]=function(__GoldaRecoveredContext)
    return function()
        local m,L=pcall(function()
            local c=__GoldaRecoveredContext.u[1].Network.ServerStatsItem["Data Ping"];
            return c:GetValue();
        end);
        if m then
            if type(L)=="number"then
                return L/1000;
            end;
        end;
        m,L=pcall(function()
            return __GoldaRecoveredContext.u[2]:GetNetworkPing();
        end);
        return m and type(L)=="number"and L or 0;
    end
end

sources[1043]=function(__GoldaVirtualContext)
-- Unverified recovered function; not the complete menu.
    return function()
        __GoldaVirtualContext.upv1.guardUntil = 0
        __GoldaVirtualContext.upv2(false)
    end
end

sources[1046]=function(__GoldaVirtualContext)
-- Unverified recovered function; not the complete menu.
    return function(r22)
        local r7 = __GoldaVirtualContext.upv1.gen
        local r3 = __GoldaVirtualContext.upv1.down
        local r4 = not r3
        local r2, r3_1, r4_1, r2_1, r3_2, r2_2, r3_3, r4_2
        if r3 then
            if __GoldaVirtualContext.upv3 then
                if r7 ~= __GoldaVirtualContext.upv1.gen then
                    return false
                end
                r2 = __GoldaVirtualContext.upv4
                r3_1 = __GoldaVirtualContext.upv5
                r4_1 = __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] or 0
                r2[r3_1] = r4_1 + 1
                if not __GoldaVirtualContext.upv1.down then
                    r2_1 = __GoldaVirtualContext.upv6.sendF
                    r3_2 = 3105927201 == 32863452
                    r2_1(true)
                end
                task.wait(math.max(r22 - os.clock(), 0) + __GoldaVirtualContext.upv2)
                if __GoldaVirtualContext.upv3 then
                    if r7 ~= __GoldaVirtualContext.upv1.gen then
                        return true
                    end
                    r2_2 = __GoldaVirtualContext.upv4
                    r3_3 = __GoldaVirtualContext.upv5
                    r4_2 = __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] or 1
                    r2_2[r3_3] = r4_2 - 1
                    if __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] > 0 then
                        return true
                    end
                    __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] = nil
                    if __GoldaVirtualContext.upv1.down then
                        if not __GoldaVirtualContext.upv1.mine then
                            __GoldaVirtualContext.upv6.sendF(false)
                            return true
                        end
                    end
                    return true
                end
                return true
            end
        elseif os.clock() < __GoldaVirtualContext.upv1.upAt + __GoldaVirtualContext.upv2 then
            while true do
                task.wait(__GoldaVirtualContext.upv1.upAt + __GoldaVirtualContext.upv2 - os.clock())
                local r3_4 = __GoldaVirtualContext.upv1.down
                local r4_3 = not r3_4
                if r3_4 then
                    break
                elseif not (os.clock() < __GoldaVirtualContext.upv1.upAt + __GoldaVirtualContext.upv2) then
                    break
                end
            end
            if __GoldaVirtualContext.upv3 then
                local r3_5 = __GoldaVirtualContext.upv1
                if r7 ~= r3_5.gen then
                    return false
                end
                local r2_3 = os.clock
                local r3_6 = not not r3_5
                if r22 - r2_3() < 0.1 then
                    return false
                end
                r2 = __GoldaVirtualContext.upv4
                r3_1 = __GoldaVirtualContext.upv5
                r4_1 = __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] or 0
                r2[r3_1] = r4_1 + 1
                if not __GoldaVirtualContext.upv1.down then
                    r2_1 = __GoldaVirtualContext.upv6.sendF
                    r3_2 = 3105927201 == 32863452
                    r2_1(true)
                end
                task.wait(math.max(r22 - os.clock(), 0) + __GoldaVirtualContext.upv2)
                if __GoldaVirtualContext.upv3 then
                    if r7 ~= __GoldaVirtualContext.upv1.gen then
                        return true
                    end
                    r2_2 = __GoldaVirtualContext.upv4
                    r3_3 = __GoldaVirtualContext.upv5
                    r4_2 = __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] or 1
                    r2_2[r3_3] = r4_2 - 1
                    if __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] > 0 then
                        return true
                    end
                    __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] = nil
                    if __GoldaVirtualContext.upv1.down then
                        if not __GoldaVirtualContext.upv1.mine then
                            __GoldaVirtualContext.upv6.sendF(false)
                            return true
                        end
                    end
                    return true
                end
                return true
            end
        elseif __GoldaVirtualContext.upv3 then
            if r7 ~= __GoldaVirtualContext.upv1.gen then
                return false
            end
            __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] = (__GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] or 0) + 1
            if not __GoldaVirtualContext.upv1.down then
                r2_1 = __GoldaVirtualContext.upv6.sendF
                r3_2 = 3105927201 == 32863452
                r2_1(true)
            end
            task.wait(math.max(r22 - os.clock(), 0) + __GoldaVirtualContext.upv2)
            if __GoldaVirtualContext.upv3 then
                if r7 ~= __GoldaVirtualContext.upv1.gen then
                    return true
                end
                __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] = (__GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] or 1) - 1
                if __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] > 0 then
                    return true
                end
                __GoldaVirtualContext.upv4[__GoldaVirtualContext.upv5] = nil
                if __GoldaVirtualContext.upv1.down then
                    if not __GoldaVirtualContext.upv1.mine then
                        __GoldaVirtualContext.upv6.sendF(false)
                        return true
                    end
                end
                return true
            end
            return true
        end
        return false
    end
end

sources[1047]=function(__GoldaVirtualContext)
-- Unverified recovered function; not the complete menu.
    return function()
        __GoldaVirtualContext.upv1.gen = __GoldaVirtualContext.upv1.gen + 1
        if not __GoldaVirtualContext.upv2[__GoldaVirtualContext.upv3] then
            if not __GoldaVirtualContext.upv1.down then
                return os.clock() - __GoldaVirtualContext.upv1.sent[false] < 0.03
            end
        end
        __GoldaVirtualContext.upv2[__GoldaVirtualContext.upv3] = nil
        __GoldaVirtualContext.upv4.sendF(false)
        return true
    end
end

sources[1049]=function(__GoldaVirtualContext)
-- Unverified recovered function; not the complete menu.
    return function()
        local r4 = __GoldaVirtualContext.upv1.mine
        if r4 then
            r4 = __GoldaVirtualContext.upv1.down
            if r4 then
                return not __GoldaVirtualContext.upv2[__GoldaVirtualContext.upv3]
            end
        end
        return r4
    end
end

sources[1050]=function(__GoldaVirtualContext)
-- Unverified recovered function; not the complete menu.
    return function(r29)
        local r2 = __GoldaVirtualContext.upv1
        local r4 = __GoldaVirtualContext.upv1.sent
        local r5 = os.clock()
        r2.down = r29
        r4[r29] = r5
        table.insert(__GoldaVirtualContext.upv2(r29), os.clock())
        if not r29 then
            __GoldaVirtualContext.upv1.upAt = os.clock()
        end
        __GoldaVirtualContext.upv3:SendKeyEvent(r29, __GoldaVirtualContext.upv4, false, game)
    end
end

sources.Tuple=(function()
local Runtime={}
Runtime[109]=unpack
Runtime[68]=table.pack
Runtime[87]=table.move
Runtime["Wr"]=function(u,m,L,...)
    local c=u[68](...);
    u[87](c,1,c.n,L+1,m);
end
Runtime["ny"]=function(u,m)
    return u[109](m,1,m.n);
end
return Runtime

end)()
return sources

end)()
 local defaults=(function()
return {["ap"]={{["enabled"]=true,["facingAngle"]=80,["id"]="4095589649",["farSteps"]="1/0.29, 2/0.22, 6/0.1, 7/0.2,  9/0.3",["startsec"]=0,["farOn"]=false,["name"]="AllM1_1",["facing"]=true,["distance"]=15,["repeats"]={},["hold"]=0.5},{["enabled"]=true,["facingAngle"]=80,["id"]="4095625816",["distance"]=23,["startsec"]=0.51,["farOn"]=true,["hold"]=0.2,["facing"]=true,["repeats"]={},["name"]="AllM2"},{["enabled"]=true,["facingAngle"]=80,["id"]="4095590714",["farSteps"]="3/0.08, 5/0.05",["startsec"]=0,["farOn"]=false,["name"]="AllM1_2",["facing"]=true,["distance"]=15,["repeats"]={},["hold"]=0.5},{["enabled"]=true,["facingAngle"]=80,["id"]="4095591763",["farSteps"]="",["startsec"]=0,["farOn"]=false,["name"]="AllM1_3",["facing"]=true,["distance"]=15,["repeats"]={},["hold"]=0.5},{["enabled"]=true,["facingAngle"]=80,["id"]="4095592767",["farSteps"]="",["startsec"]=0,["farOn"]=false,["name"]="AllM1_4",["facing"]=true,["distance"]=15,["repeats"]={},["hold"]=0.5},{["enabled"]=true,["facingAngle"]=80,["id"]="4095593647",["farSteps"]="5/0.01",["startsec"]=0,["farOn"]=false,["name"]="AllM1_5",["facing"]=true,["distance"]=15,["repeats"]={},["hold"]=0.5},{["enabled"]=true,["facingAngle"]=80,["id"]="5227558947",["distance"]=23,["startsec"]=0.4,["hold"]=0.4,["facing"]=true,["name"]="D4C_Chop",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4096014941",["farSteps"]="8/0.5",["startsec"]=0.5,["farOn"]=false,["name"]="All_Crit",["facing"]=true,["distance"]=23,["repeats"]={},["hold"]=0.2},{["enabled"]=true,["facingAngle"]=80,["id"]="6049426097",["farSteps"]="",["startsec"]=0.5,["farOn"]=false,["hold"]=0.2,["name"]="TW_Shinei",["repeats"]={},["distance"]=80},{["enabled"]=true,["facingAngle"]=80,["id"]="7250792726",["distance"]=24,["startsec"]=0.52,["hold"]=0.2,["facing"]=true,["name"]="GE_Beatdown",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="15573643799",["distance"]=25,["startsec"]=0.2,["hold"]=3.1,["facing"]=true,["name"]="SF_LivingZippers",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6835249882",["distance"]=25,["startsec"]=0.48,["hold"]=0.2,["facing"]=true,["name"]="SC_BarrageFinisher",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6835261066",["distance"]=25,["startsec"]=0.48,["hold"]=0.2,["facing"]=true,["name"]="SC_HeavyPunch",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4595562165",["distance"]=25,["startsec"]=0.2,["hold"]=0.5,["facing"]=true,["name"]="SC_MillionsPricks",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4608512208",["distance"]=25,["startsec"]=0.5,["hold"]=0.7,["facing"]=true,["name"]="SC_CycleSlash",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6240821360",["distance"]=25,["startsec"]=0,["hold"]=1.7,["facing"]=true,["name"]="SCR_ArrowBarrage",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6869897553",["distance"]=40,["startsec"]=0.65,["hold"]=1,["facing"]=true,["name"]="MR_CrossfireHurricane",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6869896659",["distance"]=25,["startsec"]=0.39,["hold"]=1.4,["facing"]=false,["repeats"]={},["name"]="MR_RedBind"},{["enabled"]=true,["facingAngle"]=80,["id"]="4073802828",["distance"]=80,["startsec"]=0.2,["hold"]=0.4,["facing"]=false,["name"]="SexP_RapidFire",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6455260236",["distance"]=70,["startsec"]=0.5,["hold"]=0.8,["facing"]=false,["name"]="SexP_MultiShot",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="5303743107",["distance"]=20,["startsec"]=0.45,["hold"]=0.2,["facing"]=false,["name"]="SexP_StandBarrageFinisher",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="5227552992",["farSteps"]="",["startsec"]=0,["farOn"]=false,["name"]="GE_KickBarrage",["facing"]=true,["hold"]=3.8,["repeats"]={},["distance"]=23},{["enabled"]=true,["facingAngle"]=80,["id"]="4825999731",["farSteps"]="",["startsec"]=0.4,["farOn"]=false,["name"]="BB_RodPull",["facing"]=true,["distance"]=60,["repeats"]={},["hold"]=0.5},{["enabled"]=true,["facingAngle"]=80,["id"]="4879759800",["distance"]=23,["startsec"]=0.45,["hold"]=0.2,["facing"]=true,["name"]="BB_RodSlap",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4480559082",["distance"]=23,["startsec"]=0.1,["hold"]=0.2,["facing"]=true,["name"]="BBClicks_2",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4480559245",["distance"]=23,["startsec"]=0.1,["hold"]=0.2,["facing"]=true,["name"]="BBClicks_3",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4480559418",["distance"]=23,["startsec"]=0.1,["hold"]=0.2,["facing"]=true,["name"]="BBClicks_4",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4480559777",["distance"]=23,["startsec"]=0.1,["hold"]=0.2,["facing"]=true,["name"]="BBClicks_5",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4480558941",["distance"]=23,["startsec"]=0.1,["hold"]=0.2,["facing"]=true,["name"]="BBClicks_1",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4480558748",["distance"]=23,["startsec"]=0.3,["hold"]=0.2,["facing"]=false,["name"]="BBM2",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4691787301",["farSteps"]="",["startsec"]=0.2,["farOn"]=false,["hold"]=1.07,["distance"]=80,["repeats"]={},["name"]="HP_Skill"},{["enabled"]=true,["facingAngle"]=80,["id"]="6651725175",["farSteps"]="",["startsec"]=0.5,["farOn"]=false,["hold"]=0.4,["name"]="HP_VineTrap",["repeats"]={},["distance"]=60},{["enabled"]=true,["facingAngle"]=80,["id"]="5100003193",["distance"]=23,["startsec"]=0.4,["hold"]=0.3,["facing"]=true,["name"]="HP_DoubleVineSlap",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6048575522",["distance"]=23,["startsec"]=0.2,["hold"]=1.4,["facing"]=true,["name"]="SP_OraKicks",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4139919881",["distance"]=23,["startsec"]=0.4,["hold"]=0.2,["facing"]=false,["name"]="SP_StarFinger",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13899360363",["distance"]=23,["startsec"]=0.4,["hold"]=0.2,["facing"]=true,["name"]="SM_BarrageFinisher",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13819662751",["distance"]=30,["startsec"]=0.35,["hold"]=0.9,["facing"]=true,["name"]="SM_TailWhip",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13819640221",["distance"]=30,["startsec"]=0.1,["hold"]=0.9,["facing"]=false,["name"]="SM_DinoBarrage",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13819639002",["distance"]=30,["startsec"]=0.3,["hold"]=1.8,["facing"]=false,["name"]="SM_DinoArmy",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13819651365",["distance"]=35,["startsec"]=0,["hold"]=0.6,["facing"]=false,["name"]="SM_Frossilization",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13819649449",["distance"]=35,["startsec"]=0.65,["hold"]=0.6,["facing"]=false,["name"]="SM_Frossilization2",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13819661705",["distance"]=30,["startsec"]=0.3,["hold"]=0.5,["facing"]=false,["name"]="SMFull_TailWhip",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13897749317",["distance"]=30,["startsec"]=0.4,["hold"]=0.2,["facing"]=false,["name"]="SMFull_ClawFinisher",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13819650372",["distance"]=30,["startsec"]=0.4,["hold"]=0.6,["facing"]=false,["name"]="SMFull_Frossilization",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13819648081",["distance"]=30,["startsec"]=0,["hold"]=0.6,["facing"]=true,["name"]="SMFull_Frossilization2",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13819641343",["distance"]=30,["startsec"]=0.3,["hold"]=0.6,["facing"]=true,["name"]="SMFull_BarrageCast",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="13819637981",["distance"]=30,["startsec"]=0.3,["hold"]=1.8,["facing"]=true,["name"]="SMFull_DinoArmy",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6696140087",["distance"]=23,["startsec"]=0.1,["hold"]=0.2,["facing"]=true,["name"]="AnubisClick_1",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6696140608",["distance"]=23,["startsec"]=0.1,["hold"]=0.2,["facing"]=true,["name"]="AnubisClick_2",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6696144393",["distance"]=23,["startsec"]=0.1,["hold"]=0.2,["facing"]=true,["name"]="AnubisClick_3",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6696144795",["distance"]=23,["startsec"]=0.1,["hold"]=0.1,["facing"]=true,["name"]="AnubisClick_4",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6704817374",["distance"]=23,["startsec"]=0.3,["hold"]=0.3,["facing"]=true,["name"]="AnubisM2",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6704817082",["distance"]=23,["startsec"]=0.3,["hold"]=0.3,["facing"]=true,["name"]="Anubis_StandBarrageFinisher",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="5793968491",["distance"]=24,["startsec"]=0.2,["hold"]=0.4,["facing"]=true,["repeats"]={},["name"]="WS_AcidicSpew"},{["enabled"]=true,["facingAngle"]=80,["id"]="7189005773",["distance"]=23,["startsec"]=0.3,["hold"]=0.2,["facing"]=true,["name"]="KQ_FirstBomb",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="7189003645",["distance"]=23,["startsec"]=0.5,["hold"]=0.5,["facing"]=true,["name"]="KQ_ScatteredCoinBomb",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="114045176898001",["distance"]=56,["startsec"]=0.6,["hold"]=3.3,["facing"]=true,["repeats"]={},["name"]="JHamon_TommyGunBarrage"},{["enabled"]=true,["facingAngle"]=80,["id"]="11835659609",["distance"]=50,["startsec"]=0.38,["hold"]=2,["facing"]=true,["repeats"]={},["name"]="JHamon_ClackerBoomegang"},{["enabled"]=true,["facingAngle"]=80,["id"]="118093111712149",["farSteps"]="",["startsec"]=0.15,["farOn"]=false,["hold"]=2.3,["facing"]=true,["name"]="HP_Skill",["repeats"]={},["distance"]=26},{["enabled"]=true,["facingAngle"]=80,["id"]="80942004535945",["distance"]=23,["startsec"]=0.4,["hold"]=0.3,["facing"]=true,["name"]="JaesarHamon_HamonHypnosis",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="140176415013134",["distance"]=35,["startsec"]=0.35,["hold"]=0.4,["facing"]=true,["repeats"]={},["name"]="ZHamon_SendoKick"},{["enabled"]=true,["facingAngle"]=80,["id"]="12020102983",["distance"]=23,["startsec"]=0.3,["hold"]=0.4,["facing"]=true,["name"]="ZHamon_ZoomPunch",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="11886825775",["distance"]=23,["startsec"]=0.3,["hold"]=0.3,["facing"]=true,["name"]="Box_Livershot",["repeats"]={}},{["enabled"]=true,["facingAngle"]=30,["id"]="12733016318",["distance"]=23,["startsec"]=0.2,["hold"]=0.4,["facing"]=true,["name"]="Vamp_LifeAbsorption",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="12733022476",["distance"]=90,["startsec"]=0.5,["hold"]=0.6,["facing"]=true,["repeats"]={},["name"]="Vamp_SpaceRipperStingyEyes"},{["enabled"]=true,["facingAngle"]=80,["id"]="12733018380",["distance"]=23,["startsec"]=0.3,["hold"]=2,["facing"]=true,["name"]="Vamp_SuperHumanBarrage",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="10443024044",["distance"]=40,["startsec"]=0.5,["hold"]=0.4,["facing"]=true,["repeats"]={},["name"]="Pluck_UnsealedSteel"},{["enabled"]=true,["facingAngle"]=80,["id"]="10444683732",["distance"]=35,["startsec"]=0.5,["hold"]=0.75,["facing"]=true,["repeats"]={},["name"]="Pluck_CrescentSlice"},{["enabled"]=true,["facingAngle"]=80,["id"]="10443021814",["distance"]=23,["startsec"]=0.4,["hold"]=0.5,["facing"]=true,["repeats"]={},["name"]="Pluck_PierceStrike"},{["enabled"]=true,["facingAngle"]=80,["id"]="4133365890",["distance"]=17,["startsec"]=0.45,["hold"]=0.2,["facing"]=true,["repeats"]={},["name"]="SwordM2"},{["enabled"]=true,["facingAngle"]=80,["id"]="4133371885",["distance"]=15,["startsec"]=0.2,["hold"]=0.2,["facing"]=true,["name"]="SwordM1_1",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4133370717",["distance"]=15,["startsec"]=0.2,["hold"]=0.2,["facing"]=true,["name"]="SwordM1_2",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4133369836",["distance"]=15,["startsec"]=0.2,["hold"]=0.2,["facing"]=true,["name"]="SwordM1_3",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4133369016",["distance"]=15,["startsec"]=0.2,["hold"]=0.2,["facing"]=true,["name"]="SwordM1_4",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="4133367942",["distance"]=15,["startsec"]=0.2,["hold"]=0.2,["facing"]=true,["name"]="SwordM1_5",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6780938176",["distance"]=23,["startsec"]=0.15,["hold"]=0.7,["facing"]=true,["name"]="RHCP_LightingLabs",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="6780928238",["distance"]=70,["startsec"]=0.6,["hold"]=1,["facing"]=false,["repeats"]={},["name"]="RHCP_ElectricDischarge"},{["enabled"]=true,["facingAngle"]=80,["id"]="6780927892",["distance"]=23,["startsec"]=0.55,["hold"]=0.6,["facing"]=true,["name"]="RHCP_ElectricFlash",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="12293318922",["distance"]=23,["startsec"]=0.3,["hold"]=0.5,["facing"]=true,["name"]="PH_KillerVirus",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="10726618090",["farSteps"]="10/0.4, 20/0.6",["startsec"]=1.2,["farOn"]=true,["name"]="KC_BloodSlash",["facing"]=true,["distance"]=60,["repeats"]={},["hold"]=0.4},{["enabled"]=true,["facingAngle"]=80,["id"]="4812642386",["distance"]=60,["startsec"]=0.45,["hold"]=0.3,["facing"]=true,["name"]="SP_PlatinumSlam",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="12020106156",["farSteps"]="",["startsec"]=0.35,["farOn"]=false,["name"]="JonathanHamon_MetalSiverOverdrive",["facing"]=true,["distance"]=20,["repeats"]={},["hold"]=0.3},{["enabled"]=true,["facingAngle"]=80,["id"]="12020161283",["farSteps"]="",["startsec"]=0.3,["farOn"]=false,["name"]="JonathanHamon_SunlightYellowOverdrive",["facing"]=true,["distance"]=20,["repeats"]={},["hold"]=1.8},{["enabled"]=true,["facingAngle"]=80,["id"]="4211798914",["farSteps"]="1/0.29, 2/0.22, 6/0.1, 7/0.2,  9/0.3",["startsec"]=0.1,["farOn"]=false,["name"]="BoxM1_1",["facing"]=true,["hold"]=0.5,["repeats"]={},["distance"]=16},{["enabled"]=true,["facingAngle"]=80,["id"]="4211802698",["farSteps"]="",["startsec"]=0.2,["farOn"]=false,["name"]="BoxM1_5",["facing"]=true,["hold"]=0.2,["repeats"]={},["distance"]=15},{["enabled"]=true,["facingAngle"]=80,["id"]="4211801897",["farSteps"]="",["startsec"]=0.2,["farOn"]=false,["name"]="BoxM1_4",["facing"]=true,["hold"]=0.5,["repeats"]={},["distance"]=15},{["enabled"]=true,["facingAngle"]=80,["id"]="4211801059",["farSteps"]="",["startsec"]=0,["farOn"]=true,["name"]="BoxM1_3",["facing"]=true,["hold"]=0.5,["repeats"]={},["distance"]=17},{["enabled"]=false,["facingAngle"]=80,["id"]="4211799970",["farSteps"]="",["startsec"]=0.2,["farOn"]=false,["name"]="BoxM1_2",["facing"]=true,["hold"]=0.2,["repeats"]={},["distance"]=15},{["enabled"]=true,["facingAngle"]=80,["id"]="4211804997",["distance"]=19,["startsec"]=0.5,["hold"]=0.2,["facing"]=true,["repeats"]={},["name"]="BoxM2"},{["enabled"]=true,["facingAngle"]=80,["id"]="11835661536",["distance"]=50,["startsec"]=0.4,["hold"]=0.9,["facing"]=true,["repeats"]={},["name"]="Spin_BallThrow"},{["enabled"]=true,["facingAngle"]=80,["id"]="15573647320",["distance"]=50,["startsec"]=0.35,["hold"]=0.4,["facing"]=true,["name"]="SF_StandZE",["repeats"]={}},{["enabled"]=true,["facingAngle"]=90,["id"]="10726619714",["distance"]=20,["startsec"]=0.2,["hold"]=1.1,["facing"]=true,["repeats"]={},["name"]="CD_YoAngelo"},{["enabled"]=true,["facingAngle"]=90,["id"]="5303988283",["distance"]=20,["startsec"]=0.4,["hold"]=0.2,["facing"]=true,["repeats"]={},["name"]="TH_SecondErasure"},{["enabled"]=true,["facingAngle"]=90,["id"]="124500775323666",["distance"]=30,["startsec"]=0,["hold"]=1.35,["facing"]=true,["name"]="STW_Barrage",["repeats"]={}},{["enabled"]=true,["facingAngle"]=90,["id"]="98740926401939",["distance"]=20,["startsec"]=0.3,["hold"]=0.3,["facing"]=true,["name"]="STW_HeavyChop",["repeats"]={}},{["enabled"]=true,["facingAngle"]=90,["id"]="83378529435767",["distance"]=50,["startsec"]=0.6,["hold"]=0.5,["facing"]=true,["name"]="STW_KnifeThrow",["repeats"]={}},{["enabled"]=true,["facingAngle"]=90,["id"]="75371369107568",["distance"]=25,["startsec"]=0.15,["hold"]=0.2,["facing"]=true,["name"]="STWM1_1",["repeats"]={}},{["enabled"]=true,["facingAngle"]=90,["id"]="101280088140644",["distance"]=20,["startsec"]=0.2,["hold"]=0.2,["facing"]=true,["name"]="STWM1_2",["repeats"]={}},{["enabled"]=true,["facingAngle"]=80,["id"]="70706217552888",["distance"]=25,["startsec"]=0.4,["hold"]=0.3,["facing"]=true,["repeats"]={},["name"]="CDR"},{["enabled"]=true,["facingAngle"]=80,["id"]="5248107852",["farSteps"]="20/0.5 25/0.6 30/0.7 35/0.8 40/0.9",["startsec"]=0.4,["farOn"]=true,["hold"]=0.5,["distance"]=60,["repeats"]={},["name"]="ThrowKnife"},{["enabled"]=true,["facingAngle"]=80,["id"]="5248128116",["farSteps"]="20/0.8 25/0.8",["startsec"]=0.4,["farOn"]=true,["name"]="ThrowKnife",["facing"]=false,["hold"]=0.5,["repeats"]={},["distance"]=60},{["enabled"]=true,["facingAngle"]=80,["id"]="10726619267",["farSteps"]="",["startsec"]=1.4,["farOn"]=false,["name"]="ShardShot",["facing"]=true,["distance"]=60,["repeats"]={},["hold"]=0.4},{["enabled"]=true,["facingAngle"]=60,["id"]="4133363765",["farSteps"]="",["startsec"]=0.6,["farOn"]=false,["name"]="CMoon_Skill",["facing"]=false,["hold"]=0.6,["repeats"]={},["distance"]=30},{["enabled"]=true,["facingAngle"]=80,["id"]="105314776561082",["farSteps"]="",["startsec"]=0.2,["farOn"]=false,["name"]="DD_ChopSui",["facing"]=true,["hold"]=0.5,["repeats"]={},["distance"]=20},{["enabled"]=true,["facingAngle"]=80,["id"]="99196384875527",["farSteps"]="",["startsec"]=0.5,["farOn"]=false,["name"]="DD_NoMickey",["facing"]=true,["hold"]=0.2,["repeats"]={},["distance"]=16},{["enabled"]=true,["facingAngle"]=80,["id"]="12292886724",["farSteps"]="25/0.7",["startsec"]=0.5,["farOn"]=true,["name"]="SAWgb_Skill1",["facing"]=true,["hold"]=0.2,["repeats"]={},["distance"]=50},{["enabled"]=true,["facingAngle"]=80,["id"]="12292668429",["farSteps"]="",["startsec"]=0.4,["farOn"]=false,["name"]="SAWgb_Skill2",["facing"]=false,["hold"]=1.2,["repeats"]={},["distance"]=16},{["enabled"]=true,["facingAngle"]=80,["id"]="12293320463",["farSteps"]="",["startsec"]=0.6,["farOn"]=false,["name"]="SAWgb_Skill3",["facing"]=false,["hold"]=0.4,["repeats"]={},["distance"]=40},{["enabled"]=true,["facingAngle"]=80,["id"]="118144231278908",["farSteps"]="",["startsec"]=0.35,["farOn"]=false,["name"]="CDR_DiamondSlam",["facing"]=true,["distance"]=30,["repeats"]={},["hold"]=1.6},{["enabled"]=true,["facingAngle"]=80,["id"]="6105486059",["farSteps"]="",["startsec"]=0.45,["farOn"]=false,["name"]="TWOH_RealityOverwritingPunch",["facing"]=true,["distance"]=25,["repeats"]={},["hold"]=0.3},{["enabled"]=true,["facingAngle"]=80,["id"]="5303792071",["farSteps"]="8/0.5",["startsec"]=0.2,["farOn"]=false,["name"]="TUSKact4",["facing"]=false,["distance"]=40,["repeats"]={},["hold"]=0.6},{["enabled"]=true,["facingAngle"]=80,["id"]="6216078473",["farSteps"]="7/0.5",["startsec"]=0,["farOn"]=true,["name"]="MIHM1_67",["facing"]=true,["distance"]=20,["repeats"]={},["hold"]=0.6},{["enabled"]=true,["facingAngle"]=80,["id"]="6216079832",["farSteps"]="5/0.01",["startsec"]=0.2,["farOn"]=true,["name"]="MIHM1_3",["facing"]=true,["distance"]=20,["repeats"]={},["hold"]=0.3},{["enabled"]=true,["facingAngle"]=80,["id"]="6216052429",["farSteps"]="",["startsec"]=0.51,["farOn"]=true,["name"]="MIHM2",["facing"]=true,["distance"]=17,["repeats"]={},["hold"]=0.2},{["enabled"]=true,["facingAngle"]=80,["id"]="6277192242",["farSteps"]="",["startsec"]=0.2,["farOn"]=true,["name"]="MIH_Skill",["facing"]=true,["distance"]=45,["repeats"]={},["hold"]=1.5},{["enabled"]=true,["facingAngle"]=80,["id"]="119227701023654",["farSteps"]="",["startsec"]=0.2,["farOn"]=false,["name"]="DD3",["facing"]=true,["distance"]=80,["repeats"]={},["hold"]=0.6},{["enabled"]=true,["facingAngle"]=80,["id"]="12472187035",["farSteps"]="",["startsec"]=0.3,["farOn"]=false,["name"]="WA_IcePunch",["facing"]=true,["hold"]=0.2,["repeats"]={},["distance"]=15},{["enabled"]=true,["facingAngle"]=80,["id"]="12472188145",["farSteps"]="",["startsec"]=0.3,["farOn"]=false,["name"]="WA_IceSweeps",["facing"]=true,["hold"]=1,["repeats"]={},["distance"]=30},{["enabled"]=true,["facingAngle"]=80,["id"]="12472183894",["farSteps"]="",["startsec"]=0.5,["farOn"]=false,["name"]="WA_IceSwipe",["facing"]=true,["hold"]=0.3,["repeats"]={},["distance"]=25},{["enabled"]=true,["facingAngle"]=80,["id"]="11886826413",["farSteps"]="",["startsec"]=0.15,["farOn"]=false,["name"]="Box_KnuckeSandwicj",["facing"]=true,["hold"]=1.1,["repeats"]={},["distance"]=20},{["enabled"]=true,["facingAngle"]=80,["id"]="12733014191",["farSteps"]="",["startsec"]=0.4,["farOn"]=true,["name"]="Vamp_ObvilionOfDeath",["facing"]=true,["hold"]=0.25,["repeats"]={},["distance"]=35},{["enabled"]=false,["facingAngle"]=80,["id"]="10443020851",["farSteps"]="",["startsec"]=0.3,["farOn"]=false,["name"]="Pluck_MortalSlash",["facing"]=true,["hold"]=1,["repeats"]={},["distance"]=40},{["enabled"]=true,["facingAngle"]=60,["id"]="9997935665",["farSteps"]="",["startsec"]=0.5,["farOn"]=false,["hold"]=0.5,["name"]="SF_Lasso",["repeats"]={},["distance"]=60},{["enabled"]=true,["facingAngle"]=60,["id"]="9957254307",["farSteps"]="",["startsec"]=0,["farOn"]=false,["hold"]=0.8,["name"]="KickBarrage2_",["repeats"]={},["distance"]=60},{["enabled"]=true,["facingAngle"]=80,["id"]="10726617608",["farSteps"]="30/0.6 50/0.7 70/0.8",["startsec"]=0.4,["farOn"]=true,["name"]="SPTW_BearingShot",["facing"]=true,["hold"]=0.3,["repeats"]={},["distance"]=80}}}

end)()
 local createBackend=(function()
-- Golda animation-based AP, adapted to The Best's explicit services and lifecycle.
-- Factories are the recovered originals. Only AP is enabled in the shared handler.
return function(deps)
    local sources, config = deps.Sources, deps.Config
    local services = deps.Services
    local player, players = services.Players.LocalPlayer, services.Players
    local input, world = services.UserInputService, services.Workspace
    local session, destroyed, respawnConnection = nil, false, nil
    local generation=0
    local api = {}
    local function clone(value)
        if type(value) ~= "table" then return value end
        local result = {}
        for key, entry in pairs(value) do result[key] = clone(entry) end
        return result
    end
    if type(config.animations) ~= "table" then config.animations = clone(deps.DefaultAnimations) end
    if type(config.pingAdapt) ~= "boolean" then config.pingAdapt = true end
    if type(config.facingEnabled) ~= "boolean" then config.facingEnabled = false end
    config.pingMul = math.clamp(tonumber(config.pingMul) or 1, 0, 2)

    local function warnOnce(state, reason)
        if not state.warned then
            state.warned = true
            if deps.OnError then deps.OnError(tostring(reason)) end
        end
    end
    function api.Stop()
        generation+=1
        if respawnConnection then respawnConnection:Disconnect();respawnConnection=nil end
        local previous = session
        session = nil
        if not previous then return end
        -- Every activation has its own flag and capture objects. A later Start
        -- cannot resurrect delayed callbacks from an earlier activation.
        previous.flag[5][1] = false
        previous.settings.ap = false
        previous.pressContext.upv3 = false
        previous.block.gen += 1
        for _, connection in pairs(previous.connections) do connection:Disconnect() end
        table.clear(previous.connections)
        if previous.block.down and not previous.block.mine then
            pcall(previous.state.sendF, false)
        end
        table.clear(previous.holds)
    end
    function api.Start()
        if destroyed or session then return session ~= nil end
        if deps.IsEnabled and not deps.IsEnabled() then return false end
        generation+=1
        local flag = {[4]=1,[5]={[1]=true}}
        local settings = {
            ap=true, facingEnabled=config.facingEnabled, pingAdapt=config.pingAdapt,
            pingMul=config.pingMul, logger=false, friendNoAp=false, lag=false,
            autoEscape=false, autoCounter=false, m1Trade=false, antiTS=false,
            antiCounter=false, barrage=false, aim=false, holdMoves=false,
        }
        local manualF = input:IsKeyDown(Enum.KeyCode.F)
        local block = {gen=0,down=manualF,mine=manualF,upAt=-math.huge,sent={[true]=-math.huge,[false]=-math.huge}}
        local holds, history = {}, {[true]={},[false]={}}
        local state = {pilotOwn={},blocks={},downed={},counterUntil=0,m1Until=0,
            guardUntil=0,clickAt=0,F_GAP=0.06}
        -- Use The Best's existing game block transport. No synthetic F events
        -- are injected into InputBegan, so physical F retains its ownership.
        local transport={SendKeyEvent=function(_,down,key)
            assert(key==Enum.KeyCode.F,"Unexpected parry input")
            local character=player.Character
            local remote=character and character:FindFirstChild("RemoteEvent")
            if remote then remote:FireServer(down and "StartBlocking" or "StopBlocking",nil)end
        end}
        local sendContext = {upv1=block,upv2=function(down)
            local list = history[down]
            if #list >= 32 then table.remove(list,1) end
            return list
        end,upv3=transport,upv4=Enum.KeyCode.F}
        state.sendF = sources[1050](sendContext)
        state.ownF = sources[1049]({upv1=block,upv2=holds,upv3=Enum.KeyCode.F})
        state.letGoF = sources[1047]({upv1=block,upv2=holds,upv3=Enum.KeyCode.F,upv4=state})
        local pressContext = {upv1=block,upv2=state.F_GAP,upv3=true,
            upv4=holds,upv5=Enum.KeyCode.F,upv6=state}
        state.pressF = sources[1046](pressContext)
        local positionRoot = sources[1480]({})
        local context = {
            L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),
            K={[4]=1,[5]={[1]=0}},T={mine={},others={}},i={[4]=1,[5]={}},
            w="",j={},S={list=config.animations},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),
            k=sources[1479]({m=players}),F=positionRoot,
            b=sources[1481]({m=positionRoot,L=player,settings=settings,o=sources[1512]({m=player})}),
            J=sources[1378]({u={services.Stats,player}}),
            e=sources[1482]({m=sources[1513]({})}),runtime=sources.Tuple,
        }
        local handler = sources[1316](context)
        local current = {flag=flag,settings=settings,block=block,holds=holds,
            state=state,pressContext=pressContext,connections={},
            bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session = current
        local function connect(signal, callback)
            local connection = signal:Connect(callback)
            table.insert(current.connections,connection)
            return connection
        end
        local function observe(animator, track)
            if session ~= current or not flag[5][1] then return end
            if deps.IsEnabled and not deps.IsEnabled() then api.Stop(); return end
            if input:GetFocusedTextBox() then return end
            local now = os.clock()
            if current.seen[track] and now-current.seen[track] < 0.05 then return end
            current.seen[track] = now
            settings.facingEnabled,settings.pingAdapt,settings.pingMul = config.facingEnabled,config.pingAdapt,config.pingMul
            context.S.list = config.animations
            task.spawn(function()
                if session ~= current then return end
                local ok,reason = pcall(handler,animator,track)
                if not ok then warnOnce(current,reason) end
            end)
        end
        local function bind(object)
            if session~=current or not flag[5][1] then return end
            if current.bound[object] then return end
            if object:IsA("Animator") then
                current.bound[object] = connect(object.AnimationPlayed,function(track)observe(object,track)end)
            elseif object:IsA("Humanoid") and not object:FindFirstChildOfClass("Animator") then
                current.bound[object] = connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
            if object:IsA("Animator") and object.Parent and current.bound[object.Parent] then
                current.bound[object.Parent]:Disconnect()
                current.bound[object.Parent]=nil
            end
        end
        -- Listen at Workspace so new characters, stands and Living containers
        -- are covered after respawn. Scan only Living when it already exists.
        connect(world.DescendantAdded,bind)
        for _,object in ipairs((world:FindFirstChild("Living") or world):GetDescendants()) do bind(object) end
        connect(input.InputBegan,function(event,processed)
            if event.KeyCode==Enum.KeyCode.F and not processed and not input:GetFocusedTextBox() then
                block.mine,block.down=true,true
            end
        end)
        connect(input.InputEnded,function(event)
            if event.KeyCode==Enum.KeyCode.F then
                block.mine,block.down,block.upAt=false,false,os.clock()
                if holds[Enum.KeyCode.F] then state.sendF(true)end
            end
        end)
        connect(player.CharacterRemoving,function()
            api.Stop()
            local token=generation
            respawnConnection=player.CharacterAdded:Connect(function()
                if respawnConnection then respawnConnection:Disconnect();respawnConnection=nil end
                task.defer(function()
                    if generation==token and not destroyed and deps.IsEnabled and deps.IsEnabled() then api.Start() end
                end)
            end)
        end)
        return true
    end
    function api.Refresh()
        local enabled = not deps.IsEnabled or deps.IsEnabled()
        if enabled then return api.Start() end
        api.Stop()
        return false
    end
    function api.IsActive() return session ~= nil end
    function api.Destroy() api.Stop();destroyed=true end
    return api
end

end)()
 local createControls=(function()
return function(deps)
    local Library,section,config = deps.Library,deps.Section,deps.Config
    local original,v2,save = deps.BackendV1,deps.BackendV2,deps.Save
    local oldStart,oldStop,oldDestroy = original.Start,original.Stop,original.Destroy
    local api,rowsV1,rowsV2 = {},{},{}
    local ready = false
    config.autoParryVersion = config.autoParryVersion=="V2" and "V2" or "V1"
    function original.Start()
        if config.autoParryVersion=="V2" then oldStop();return v2.Start() end
        v2.Stop()
        return oldStart()
    end
    function original.Stop() v2.Stop();return oldStop() end
    function original.Destroy() v2.Destroy();return oldDestroy() end
    local function visibility()
        local useV2 = config.autoParryVersion=="V2"
        for _,frame in ipairs(rowsV1) do frame.Visible=not useV2 end
        for _,frame in ipairs(rowsV2) do frame.Visible=useV2 end
        Library:LayoutFunctionTabs(section.classLabel)
    end
    local selector=Library:CreateDropdown(section,"Parry implementation",{"V1","V2"},config.autoParryVersion,false,function(value)
        if value~="V1" and value~="V2" then return end
        if config.autoParryVersion==value then return end
        original.Stop()
        config.autoParryVersion=value
        if ready then visibility() end
        save()
        if config.autoParryEnabled then original.Start() end
    end,true,true)
    local versionRow=section.elements[#section.elements]
    function api.AddControls()
        -- The original enable toggle is shared by both implementations. The
        -- original three settings rows retain their existing V1 callbacks.
        for index,frame in ipairs(section.elements) do
            if frame~=versionRow and index>2 then table.insert(rowsV1,frame) end
        end
        local firstV2=#section.elements+1
        local vconfig=config.autoParryV2
        Library:CreateStatusLabel(section,"V2 uses Golda animation timings.")
        Library:CreateToggle(section,"Ping compensation",vconfig.pingAdapt,function(value)vconfig.pingAdapt=value;save()end)
        Library:CreateSlider(section,"Ping multiplier",vconfig.pingMul,0,2,function(value)vconfig.pingMul=value;save()end)
        Library:CreateToggle(section,"Facing check",vconfig.facingEnabled,function(value)vconfig.facingEnabled=value;save()end)
        local current=1
        local draft={}
        local inputs,toggles={},{}
        local syncing=false
        local labels,indexOf={},{}
        local function copy(value)
            if type(value)~="table" then return value end
            local result={};for key,entry in pairs(value)do result[key]=copy(entry)end;return result
        end
        local function sync()
            syncing=true
            draft=copy(vconfig.animations[current] or {id="",name="",enabled=true,startsec=0,hold=0.2,distance=20,facing=false,facingAngle=80,repeats={}})
            for key,control in pairs(inputs)do
                local value=draft[key]
                if key=="repeats" then value=table.concat(type(value)=="table" and value or {},", ")end
                control.SetValue(tostring(value==nil and "" or value))
            end
            for key,control in pairs(toggles)do control.SetState(draft[key]==true,false)end
            syncing=false
        end
        local function refreshLabels()
            table.clear(labels);table.clear(indexOf)
            for index,entry in ipairs(vconfig.animations)do
                local label=tostring(index)..". "..tostring(entry.name or entry.id or "?")
                table.insert(labels,label);indexOf[label]=index
            end
        end
        refreshLabels()
        local list=Library:CreateDropdown(section,"Parry animation",labels,labels[1],false,function(value)
            current=indexOf[value] or 0;sync()
        end,true,true)
        local function input(key,label,placeholder)
            inputs[key]=Library:CreateTextInput(section,label,"",placeholder,function(value)
                if not syncing then draft[key]=value end
            end)
        end
        local function toggle(key,label)
            toggles[key]=Library:CreateToggle(section,label,false,function(value)
                if not syncing then draft[key]=value end
            end)
        end
        input("id","Animation ID","123456789")
        input("name","Animation name","Name")
        input("startsec","Parry after (sec)","0")
        input("hold","Block hold (sec)","0.2")
        input("distance","Max parry distance","20")
        input("repeats","Repeat at (sec)","0.2, 0.5")
        toggle("facing","Animation facing check")
        input("facingAngle","Facing angle (deg)","80")
        toggle("farOn","Distance based timing")
        input("farSteps","Distance / delay steps","5/0.1, 10/0.2")
        toggle("enabled","Animation enabled")
        local status=Library:CreateStatusLabel(section,"")
        Library:CreateButton(section,"New parry animation",function()current=0;sync();status.SetText("Enter animation settings, then save.")end)
        Library:CreateButton(section,"Save parry animation",function()
            local entry=copy(draft)
            if not tostring(entry.id):match("%d+")then status.SetText("Enter a valid animation ID.");return end
            entry.id=tostring(entry.id);entry.name=tostring(entry.name or "")
            if entry.name==""then entry.name=entry.id end
            for key,limit in pairs({startsec=30,hold=10,distance=200,facingAngle=180})do
                local value=tonumber(entry[key])
                if not value or value~=value then status.SetText("Enter valid numbers.");return end
                entry[key]=math.clamp(value,0,limit)
            end
            entry.repeats={}
            if type(draft.repeats)=="table"then
                for _,number in ipairs(draft.repeats)do
                    if #entry.repeats>=32 then break end
                    table.insert(entry.repeats,math.clamp(tonumber(number) or 0,0,30))
                end
            else
                for number in tostring(draft.repeats or ""):gmatch("%d+%.?%d*")do
                    if #entry.repeats>=32 then break end
                    table.insert(entry.repeats,math.clamp(tonumber(number),0,30))
                end
            end
            entry.farSteps=tostring(entry.farSteps or "")
            if current==0 then table.insert(vconfig.animations,entry);current=#vconfig.animations
            else vconfig.animations[current]=entry end
            refreshLabels();list.Update(labels);list.SetValue(labels[current]);save()
            if config.autoParryVersion=="V2" and config.autoParryEnabled then v2.Stop();v2.Start()end
            status.SetText("Parry animation saved.")
        end)
        Library:CreateButton(section,"Delete parry animation",function()
            if current<1 or not vconfig.animations[current]then return end
            table.remove(vconfig.animations,current);current=math.min(current,#vconfig.animations)
            refreshLabels();list.Update(labels)
            if labels[current]then list.SetValue(labels[current])else current=0;sync()end
            save();status.SetText("Parry animation deleted.")
            if config.autoParryVersion=="V2" and config.autoParryEnabled then v2.Stop();v2.Start()end
        end)
        sync()
        for index=firstV2,#section.elements do table.insert(rowsV2,section.elements[index])end
        ready=true;visibility()
    end
    api.Selector=selector
    return api
end

end)()
 if type(_G.Config.autoParryV2)~="table"then _G.Config.autoParryV2={}end
 local v2=createBackend({Sources=sources,Config=_G.Config.autoParryV2,DefaultAnimations=defaults.ap,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),
   Workspace=game:GetService("Workspace"),Stats=game:GetService("Stats")},
  IsEnabled=function()return _G.Config.autoParryEnabled==true and _G.Config.autoParryVersion=="V2"end,
  OnError=function(reason)warn("[TheBest Auto Parry V2] "..reason)end})
 return createControls({Library=Library,Section=autoParrySection,Config=_G.Config,
  BackendV1=AutoParry,BackendV2=v2,Save=SaveConfig})
end)()
]====]},
{At=672486,Old=[====[				if not config or config.autoParryShowRadius ~= true or not root
]====],New=[====[				if not config or config.autoParryVersion=="V2" or config.autoParryShowRadius ~= true or not root
]====]},
{At=673698,Old=[====[]====],New=[====[		parryVersionUI.AddControls()
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyGoldaParryPatch(main)
local function applyGoldaParryStartupPatch(source)
 assert(#source==3238480,"TheBest parry patch: unexpected source size")
 local edits={{At=63101,Old=[====[ local runtime={Build="v016.42 · 01.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.43 · 01.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=669948,Old=[====[local parryVersionUI=(function()
]====],New=[====[AutoParry._versionUI=(function()
]====]},
{At=758491,Old=[====[		parryVersionUI.AddControls()
]====],New=[====[		AutoParry._versionUI.AddControls()
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyGoldaParryStartupPatch(main)
local function applyParryAdvancedSettingsPatch(source)
 assert(#source==3238486,"TheBest parry patch: unexpected source size")
 local edits={{At=63101,Old=[====[ local runtime={Build="v016.43 · 01.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.44 · 01.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=315438,Old=[====[russian["V2 uses Golda animation timings."]="V2 использует тайминги анимаций Golda."
]====],New=[====[russian["Hide Advanced Settings"]="Скрыть расширенные настройки"
russian["V2 uses animation timings."]="V2 использует тайминги анимаций."
]====]},
{At=377186,OldBytes=257,Prefix=[====[		function Library:CreateDropdown(
			tabData,
			labelText,
			]====],Suffix=[====[Data or not tabData.elementContainer then
				return nil
			end
]====],New=[====[		Library.MatchesDropdownPrefix=(function()
return function(value,query,translate)
    local function normalize(text)
        text=tostring(text or ""):gsub("^%s+",""):gsub("%s+$",""):gsub("%s+"," ")
        local ok,result=pcall(function()
            local out={}
            for _,code in utf8.codes(text)do
                if code>=65 and code<=90 or code>=1040 and code<=1071 then code+=32
                elseif code==1025 then code=1105 end
                table.insert(out,utf8.char(code))
            end
            return table.concat(out)
        end)
        return ok and result or string.lower(text)
    end
    local prefix=normalize(query)
    if prefix==""then return true end
    local function matches(text)
        text=normalize(text)
        if text:sub(1,#prefix)==prefix then return true end
        -- Numbered animation labels are presentation; their names remain searchable.
        text=text:gsub("^%d+%.%s+","")
        return text:sub(1,#prefix)==prefix
    end
    return matches(value)or translate and matches(translate(value))or false
end

end)()
function Library:CreateDropdown(
			tabData,
			labelText,
			items,
			defaultItem,
			multiSelect,
			callback,
			preferNonNoneDefault,
			omitNoneOption,
			prefixSearch
		)
			if not tabData or not tabData.elementContainer then
				return nil
			end
			prefixSearch = true -- Search is available in every dropdown.
]====]},
{At=386411,OldBytes=315,Prefix=[====[ local english = string.lower(tostring(value or ""))
 local tran]====],Suffix=[====[nslated, word, 1, true) then return false end
 end
 return true
]====],New=[====[ return Library.MatchesDropdownPrefix(value,searchQuery,Library.Localization.Translate)
]====]},
{At=669919,OldBytes=42995,Prefix=[====[-- THEBEST_GOLDA_PARRY_V2_42
AutoParry._versionUI=(function()
 l]====],Suffix=[====[upv3:SendKeyEvent(r29, __GoldaVirtualContext.upv4, false, game)
]====],New=[====[-- THEBEST_PARRY_V2_42
AutoParry._versionUI=(function()
 local sources=(function()
-- Original recovered factory bodies; dependencies are bound by combat-v2.luau.
local sources={}
sources[1316]=function(__TheBestParryContext)
    return function(_,P)
        if not __TheBestParryContext.L[5][__TheBestParryContext.L[4]]then
            return;
        end;
        local q=tostring(P.Animation and P.Animation.AnimationId or""):match("%d+");
        if not(q)then
            return;
        end;
        local W=_:FindFirstAncestorOfClass("Model");
        local A,C=__TheBestParryContext.c(_,W);
        local c,z=C and not __TheBestParryContext.o.pilotOwn[P];
        if c then
            local V=P.Looped;
            z=if V then A=="my stand"and not tostring(P.Name):lower():find("idle")and P.Name~="Walk"and P.Name~="Move"else not V;
        else
            z=c;
        end;
        if z then
            __TheBestParryContext.K[5][__TheBestParryContext.K[4]]=os.clock();
            __TheBestParryContext.T.mine[P]=os.clock();
        end;
        if C then
            if A=="my stand"then
                __TheBestParryContext.T.myStand=W;
            end;
        end;
        if C then
            if A=="my character"then
                if P.Name=="Run"then
                    __TheBestParryContext.i[5][__TheBestParryContext.i[4]]=P;
                elseif q==__TheBestParryContext.w then
                    __TheBestParryContext.i[5][__TheBestParryContext.i[4]]=P;
                end;
            end;
        end;
        local K,w,i=tostring(P.Name):lower(),C and A=="my stand"and not __TheBestParryContext.o.pilotOwn[P];
        if w then
            c=P.Looped;
            i=if c then not(K:find("idle")or K:find("walk")or K:find("run")or K:find("float")or K:find("pose")or K=="move")else not c;
        else
            i=w;
        end;
        if i then
            __TheBestParryContext.j[P]=os.clock();
        end;
        w=not C;
        K=(if C then w else __TheBestParryContext.settings.ap)and __TheBestParryContext.O(__TheBestParryContext.S,q)or nil;
        K=K and(if K.enabled==false then nil else K);
        local j;
        local V,t=__TheBestParryContext.settings.logger and(if C then __TheBestParryContext.settings.loggerMine else w);
        if V then
            c,i=__TheBestParryContext.l.Character and __TheBestParryContext.l.Character:FindFirstChild("HumanoidRootPart"),__TheBestParryContext.s(W);
            z=c and i and(i-c.Position).Magnitude or nil;
            if z==nil or z<=__TheBestParryContext.settings.loggerRadius then
                j=__TheBestParryContext.y[5][__TheBestParryContext.y[4]].Add({id=q,track=P.Name,model=W and W.Name or"?",source=C and"me"or(A=="other player"and"player"or"stand"),stand=if C then w else A~="other player",dist=z,ap=K~=nil});
            else end;
            t=j;
        else
            t=j;
        end;
        if C then
            if __TheBestParryContext.settings.aim then
                __TheBestParryContext.X(q);
            end;
        end;
        if C then
            if __TheBestParryContext.o.aimSwing then
                __TheBestParryContext.o.aimSwing(q,P);
            end;
        end;
        if C then
            return;
        end;
        local j=__TheBestParryContext.k(_,W);
        local s=j and j.Parent or W;
        if q=="4263928734"then
            if s then
                __TheBestParryContext.o.blocks[s]=P;
            end;
        end;
        V=P.Looped;
        c=if V then A~="other player"and not tostring(P.Name):lower():find("idle")else not V;
        if c then
            V=j and j.Parent;
            _=V and(__TheBestParryContext.M:GetPlayerFromCharacter(V));
            if _ then
                z,A=__TheBestParryContext.T.others,{};
                A.at,A.body,z[_]=os.clock(),W,A;
            end;
        end;
        if __TheBestParryContext.settings.friendNoAp then
            if __TheBestParryContext.x.ownsMove(W,j)then
                if t then
                    t("Friend's move, left alone",true);
                end;
                return;
            end;
        end;
        if __TheBestParryContext.settings.lag then
            if __TheBestParryContext.settings.lagDodge then
                if __TheBestParryContext.Y.onAttack then
                    V=__TheBestParryContext.O(__TheBestParryContext.S,q);
                    if V then
                        if V.enabled~=false then
                            i=__TheBestParryContext.F(W,j);
                            if i then
                                pcall(__TheBestParryContext.Y.onAttack,i.Position,V);
                            end;
                        end;
                    end;
                end;
            end;
        end;
        if __TheBestParryContext.settings.autoEscape and not __TheBestParryContext.o.pilot then
            i=__TheBestParryContext.O(__TheBestParryContext.o.escape,q);
            if i and i.enabled~=false then
                local T=os.clock();
                local y=__TheBestParryContext.o.presetFor(__TheBestParryContext.settings.escapePresets,__TheBestParryContext.o.myStand())or __TheBestParryContext.o.presetDefault(__TheBestParryContext.o.ESCAPE);
                local function X(k)
                    local M,x=pcall(function()
                        return Enum.KeyCode[k];
                    end);
                    local Y=M and x and k~="None"and T>=(__TheBestParryContext.o.escapeReady[k]or 0)and x or nil;
                    return Y;
                end;
                local k=X(y.key);
                local M,x=i.second~=false and X(y.key2)or nil;
                if(k or M)and __TheBestParryContext.b(W,j,i,"Escape")then
                    local X=__TheBestParryContext.F(W,j);
                    C=__TheBestParryContext.l.Character and __TheBestParryContext.l.Character:FindFirstChild("HumanoidRootPart");
                    c=M and X and C and(X.Position-C.Position).Magnitude<y.near;
                    if c then
                        k=nil;
                        x=k;
                    else
                        x=k;
                    end;
                    V=math.max((tonumber(i.delay)or 0)-(__TheBestParryContext.settings.pingAdapt and __TheBestParryContext.J()*__TheBestParryContext.settings.pingMul or 0),0);
                    _=c and 0 or V;
                    if x then
                        __TheBestParryContext.o.escapeReady[y.key]=T+_+math.max(y.cd,0);
                    end;
                    if M then
                        __TheBestParryContext.o.escapeReady[y.key2]=T+_+math.max(y.cd2,0);
                    end;
                    __TheBestParryContext.o.counterUntil=math.max(__TheBestParryContext.o.counterUntil,T+V+0.6);
                    task.delay(_,function()
                        if __TheBestParryContext.L[5][__TheBestParryContext.L[4]]then
                            if __TheBestParryContext.settings.autoEscape then
                                __TheBestParryContext.o.skip(X,x,M,y);
                            end;
                        end;
                    end);
                else
                    x=k;
                end;
            end;
        end;
        if __TheBestParryContext.settings.autoCounter and os.clock()>=__TheBestParryContext.o.counterUntil then
            i=__TheBestParryContext.O(__TheBestParryContext.S,q);
            _=i and i.enabled~=false and setmetatable({distance=tonumber(i.counterDist)or __TheBestParryContext.settings.counterDist},{__index=i});
            if _ and(__TheBestParryContext.b(W,j,_,"Counter"))then
                local T,S,y,X=os.clock();
                c,V=ipairs,__TheBestParryContext.runtime[68](__TheBestParryContext.o.countersNow());
                for k,M in c(__TheBestParryContext.runtime:ny(V))do
                    for u=1,3,1 do
                        local x=M["key"..u];
                        k,C=pcall(function()
                            return Enum.KeyCode[x];
                        end);
                        if not X and k and C and x~="None"and T>=__TheBestParryContext.o.counterReady(M)[u]then
                            S,X=M,C;
                            y=u;
                        else end;
                    end;
                end;
                if X then
                    local u=__TheBestParryContext.l.Character;
                    local k=S.specs and u and not u:FindFirstChildOfClass("Tool")and __TheBestParryContext.o.DIGITS[tonumber(S.slot)];
                    __TheBestParryContext.o.counterReady(S)[y]=T+math.max(tonumber(S["cd"..y])or 0,0);
                    __TheBestParryContext.o.counterUntil=T+math.max(1,(i.startsec or 0)+(i.hold or 0.5)+0.2,k and S.away+0.4 or 0);
                    __TheBestParryContext.o.letGoF();
                    task.spawn(function()
                        local T;
                        if k then
                            local y=os.clock();
                            __TheBestParryContext.m[23](k,0.05);
                            T=(u:FindFirstChildOfClass("Tool"));
                            while if T then not T else os.clock()-y<0.25 do
                                __TheBestParryContext.m[24].Heartbeat:Wait();
                                T=(u:FindFirstChildOfClass("Tool"));
                            end;
                        else end;
                        __TheBestParryContext.o.specPress=S.specs and X;
                        __TheBestParryContext.m[23](X,0.05);
                        __TheBestParryContext.o.specPress=nil;
                        if T then
                            task.wait(S.away);
                            if __TheBestParryContext.L[5][__TheBestParryContext.L[4]]then
                                if T.Parent==u then
                                    if __TheBestParryContext.l.Character==u then
                                        __TheBestParryContext.m[23](k,0.05);
                                    end;
                                end;
                            end;
                        end;
                    end);
                end;
            end;
        end;
        if __TheBestParryContext.settings.m1Trade then
            local u=__TheBestParryContext.O(__TheBestParryContext.o.m1,q);
            if u and u.enabled~=false then
                local function T()
                    local S=__TheBestParryContext.l.Character and __TheBestParryContext.l.Character:FindFirstChild("RemoteEvent");
                    if not S then
                        return;
                    end;
                    local y=math.max(math.floor(tonumber(u.clicks)or 1),1);
                    for X=1,y,1 do
                        if X>1 then
                            task.wait(math.max(tonumber(u.every)or 0.35,0));
                        end;
                        X=__TheBestParryContext.o.swing and os.clock()-__TheBestParryContext.o.swing.at<0.8 or os.clock()-__TheBestParryContext.o.clickAt<0.8;
                        local y=setmetatable({distance=math.min(tonumber(u.distance)or 0,X and __TheBestParryContext.settings.m1Range or __TheBestParryContext.settings.m1FirstRange)},{__index=u});
                        if __TheBestParryContext.L[5][__TheBestParryContext.L[4]]then
                            if __TheBestParryContext.settings.m1Trade then
                                if not(__TheBestParryContext.b(W,j,y,"M1"))then
                                    return;
                                end;
                            else
                                return;
                            end;
                        else
                            return;
                        end;
                        X,y=s and(s:FindFirstChild("Blocking_Capacity")),s and __TheBestParryContext.o.blocks[s];
                        if X then
                            if X:IsA("ValueBase")then
                                local s=tonumber(X.Value);
                                if s then
                                    if s>0 then
                                        return;
                                    elseif y then
                                        if y.IsPlaying then
                                            return;
                                        end;
                                    end;
                                elseif y then
                                    if y.IsPlaying then
                                        return;
                                    end;
                                end;
                            elseif y then
                                if y.IsPlaying then
                                    return;
                                end;
                            end;
                        elseif y then
                            if y.IsPlaying then
                                return;
                            end;
                        end;
                        y=math.max(tonumber(u.hold)or 0.1,0.03);
                        __TheBestParryContext.o.m1Until=math.max(__TheBestParryContext.o.m1Until,os.clock()+y+0.45);
                        if __TheBestParryContext.o.letGoF()then
                            __TheBestParryContext.m[24].Heartbeat:Wait();
                        end;
                        if __TheBestParryContext.o.m1Click then
                            __TheBestParryContext.o.m1Click();
                        end;
                        pcall(function()
                            S:FireServer("HoldAttack",{Bool=true,Type="m1"});
                        end);
                        task.wait(y);
                        pcall(function()
                            S:FireServer("HoldAttack",{Bool=false,Type="m1"});
                        end);
                    end;
                end;
                local S=math.max(tonumber(u.delay)or 0,0);
                if u.after then
                    local u=false;
                    local function s()
                        if u then
                            return;
                        end;
                        u=true;
                        task.delay(S,T);
                    end;
                    pcall(function()
                        P.Stopped:Once(s);
                    end);
                    C=(P.Length or 0)/math.max(P.Speed or 1,0.01);
                    task.delay((C>0 and C or 1)+0.1,s);
                else
                    task.delay(S,T);
                end;
            end;
        end;
        if __TheBestParryContext.settings.ap and K then
            local u=K;
        do
            _,V=u.startsec or 0,0;
            if u.farOn then
                C,i=__TheBestParryContext.l.Character and __TheBestParryContext.l.Character:FindFirstChild("HumanoidRootPart"),__TheBestParryContext.F(W,j);
                z=C and i and(i.Position-C.Position).Magnitude or nil;
                A=__TheBestParryContext.e(u,z);
                if A then
                    _,V=A,A-_;
                else end;
            else end;
            local K={_};
            for T,T in ipairs(u.repeats or{})do
                table.insert(K,T+V);
            end;
            c=__TheBestParryContext.settings.pingAdapt and __TheBestParryContext.J()*__TheBestParryContext.settings.pingMul or 0;
            if __TheBestParryContext.settings.holdMoves then
                if os.clock()>=__TheBestParryContext.o.counterUntil then
                    __TheBestParryContext.o.guardUntil=math.max(__TheBestParryContext.o.guardUntil,os.clock()+math.max(table.unpack(K))-c+(u.hold or 0.2));
                end;
            end;
            local T={};
            local function i(S,s,y)
                T[S]=s;
                if t then
                    S={};
                    for X=1,#K,1 do
                        table.insert(S,T[X]or"...");
                    end;
                    s=true;
                    for X,X in pairs(T)do
                        s=if X:find("^F at")then s else false;
                    end;
                    t(table.concat(S,"  |  "),s and y);
                end;
            end;
            if t then
                t(#K==1 and string.format("F at %.2fs coming",K[1])or#K.." presses coming",true);
            end;
            w=ipairs;
            for T,S in w(K)do
                local K,s=math.max(S-c,0),false;
                if K>=__TheBestParryContext.o.F_GAP then
                    task.delay(math.max(K-__TheBestParryContext.o.F_GAP-0.02,0),function()
                        s=__TheBestParryContext.L[5][__TheBestParryContext.L[4]]and __TheBestParryContext.settings.ap and os.clock()>=math.max(__TheBestParryContext.o.counterUntil,__TheBestParryContext.o.m1Until)and __TheBestParryContext.o.ownF()and __TheBestParryContext.b(W,j,u,"AP")and __TheBestParryContext.o.letGoF();
                    end);
                end;
                task.delay(K,function()
                    if __TheBestParryContext.L[5][__TheBestParryContext.L[4]]then
                        if not(__TheBestParryContext.settings.ap)then
                            return;
                        end;
                    else
                        return;
                    end;
                    local c,K=os.clock()+(tonumber(u.hold)or 0);
                    if os.clock()<__TheBestParryContext.o.m1Until then
                        if os.clock()>=__TheBestParryContext.o.counterUntil then
                            local y=os.clock();
                            while true do
                                task.wait(__TheBestParryContext.o.m1Until-os.clock());
                                local X=__TheBestParryContext.L[5][__TheBestParryContext.L[4]]and __TheBestParryContext.settings.ap;
                                local k=if X then os.clock()>=__TheBestParryContext.o.m1Until else not X;
                                if k then
                                    break;
                                end;
                            end;
                            if __TheBestParryContext.L[5][__TheBestParryContext.L[4]]then
                                if not(__TheBestParryContext.settings.ap)then
                                    return;
                                end;
                            else
                                return;
                            end;
                            K=os.clock()-y;
                        else end;
                    else end;
                    local y=os.clock()<__TheBestParryContext.o.counterUntil and"countering"or K and c-os.clock()<0.1 and"M1 trading";
                    if y then
                        i(T,string.format("skipped %.2fs: %s",S,y),false);
                        return;
                    end;
                    local y,X=__TheBestParryContext.b(W,j,u,"AP");
                    if y or s then
                        if __TheBestParryContext.o.ownF()then
                            i(T,string.format("F at %.2fs: your block",S),true);
                            return;
                        end;
                        i(T,string.format("F at %.2fs",S)..(K and string.format(", waited %.2fs: M1 trading",K)or""),true);
                        if not(__TheBestParryContext.o.pressF(c))then
                            i(T,string.format("skipped %.2fs: F just went up",S),false);
                        end;
                    else
                        i(T,string.format("skipped %.2fs: %s",S,X or"?"),false);
                    end;
                end);
            end;
        end;end;
        if __TheBestParryContext.settings.antiTS then
            local u=__TheBestParryContext.O(__TheBestParryContext.o.ts,q);
            if u and u.enabled~=false then
                task.delay(math.max(tonumber(u.delay)or 1.5,0),function()
                    local c=__TheBestParryContext.l.Character;
                    local K=c and(c:FindFirstChild("HumanoidRootPart"));
                    local T=c and(c:FindFirstChildOfClass("Humanoid"));
                    if __TheBestParryContext.L[5][__TheBestParryContext.L[4]]then
                        if __TheBestParryContext.settings.antiTS then
                            if __TheBestParryContext.o.away then
                                return;
                            elseif not K then
                                return;
                            elseif T then
                                if T.Health<=0 then
                                    return;
                                elseif not(__TheBestParryContext.b(W,j,u,"TS"))then
                                    return;
                                end;
                            else
                                return;
                            end;
                        else
                            return;
                        end;
                    else
                        return;
                    end;
                    __TheBestParryContext.o.away=true;
                    local i=K.CFrame;
                    local S=CFrame.new(i.Position+Vector3.new(0,tonumber(u.height)or 500,0));
                    local l;
                    pcall(function()
                        local s=c.Archivable;
                        c.Archivable=true;
                        l=c:Clone();
                        c.Archivable=s;
                        s=l;
                        for c,c in ipairs(s:GetDescendants())do
                            if c:IsA("BasePart")then
                                c.Anchored=true;
                                c.CanCollide=false;
                                c.CanQuery=false;
                                c.CanTouch=false;
                            elseif c:IsA("LuaSourceContainer")then
                                c:Destroy();
                            elseif c:IsA("Sound")then
                                c:Destroy();
                            end;
                        end;
                        s=l:FindFirstChildOfClass("Humanoid");
                        if s then
                            s.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;
                        end;
                        l.Name="TheBestAP_You";
                        s=l;
                        s.Parent=workspace;
                    end);
                    T=Enum.RenderPriority.Camera.Value;
                    local function c()
                        if K.Parent then
                            K.CFrame=i;
                        end;
                    end;
                    __TheBestParryContext.m[24]:BindToRenderStep("TheBestAP_TSDown",T-1,c);
                    local function c()
                        if K.Parent then
                            K.CFrame=S;
                        end;
                    end;
                    __TheBestParryContext.m[24]:BindToRenderStep("TheBestAP_TSUp",T+2,c);
                    local function T()
                        if not(K.Parent)then
                            return;
                        end;
                        K.CFrame=S;
                        K.AssemblyLinearVelocity=Vector3.new(0.0,0.0,0.0);
                    end;
                    c=__TheBestParryContext.m[24].Heartbeat:Connect(T);
                    task.wait(math.max(tonumber(u.away)or 0.8,0.05));
                    c:Disconnect();
                    __TheBestParryContext.m[24]:UnbindFromRenderStep("TheBestAP_TSDown");
                    __TheBestParryContext.m[24]:UnbindFromRenderStep("TheBestAP_TSUp");
                    if K.Parent then
                        K.CFrame=i;
                        K.AssemblyLinearVelocity=Vector3.new(0.0,0.0,0.0);
                    end;
                    if l then
                        l:Destroy();
                    end;
                    __TheBestParryContext.o.away=false;
                end);
            end;
        end;
        if __TheBestParryContext.settings.antiCounter then
            w=__TheBestParryContext.O(__TheBestParryContext.o.anti,q);
            if w then
                if w.enabled~=false then
                    if __TheBestParryContext.b(W,j,w,"Anti counter")then
                        __TheBestParryContext.o.dodgeFrom=__TheBestParryContext.F(W,j);
                        __TheBestParryContext.o.dodgeUntil=os.clock()+math.max(tonumber(w.stay)or 1,0.1);
                    end;
                end;
            end;
        end;
        if __TheBestParryContext.settings.barrage then
            local u=__TheBestParryContext.O(__TheBestParryContext.H,q);
            if u and u.enabled~=false then
                local c,K=os.clock(),false;
                pcall(function()
                    P.Stopped:Once(function()
                        local T,w=P.Length or 0,math.max(P.Speed or 1,0.01);
                        if T>0 then
                            if os.clock()-c<T/w-0.08 then
                                K=true;
                            end;
                        end;
                    end);
                end);
                local function c()
                    local T=P.IsPlaying or not K;
                    return T;
                end;
                task.delay(u.delay or 0,function()
                    if __TheBestParryContext.L[5][__TheBestParryContext.L[4]]then
                        if __TheBestParryContext.settings.barrage then
                            if c()then
                                if not(__TheBestParryContext.b(W,j,u,"BR"))then
                                    return;
                                end;
                            else
                                return;
                            end;
                        else
                            return;
                        end;
                    else
                        return;
                    end;
                    local c=__TheBestParryContext.m[27]();
                    if not c then
                        return;
                    end;
                    local T=__TheBestParryContext.settings.barrageRange;
                    local w,i,O={distance=T,facing=u.facing,facingAngle=(u.facingAngle or 60)+20},{distance=T},j and j.Parent;
                    if __TheBestParryContext.o.downed[O]then
                        return;
                    elseif not(__TheBestParryContext.b(W,j,i,"BR"))then
                        return;
                    end;
                    local S,l=os.clock(),false;
                    T=__TheBestParryContext.m[28].InputBegan:Connect(function(s)
                        if s.KeyCode==c then
                            if os.clock()-S>0.15 then
                                l=true;
                            end;
                        end;
                    end);
                    __TheBestParryContext.m[29](c);
                    while true do
                        local s=__TheBestParryContext.L[5][__TheBestParryContext.L[4]]and __TheBestParryContext.settings.barrage;
                        if not(s and os.clock()-S<(tonumber(u.hold)or 0))then
                            break;
                        end;
                        task.wait();
                        s=K or P.Looped and not P.IsPlaying;
                        if l or __TheBestParryContext.o.downed[O]then
                            break;
                        elseif not(__TheBestParryContext.b(W,j,s and i or w,"BR"))then
                            break;
                        end;
                    end;
                    T:Disconnect();
                    __TheBestParryContext.m[30](c);
                end);
            end;
        end;
    end
end

sources[1409]=function(__TheBestParryContext)
    return function(u,m)
        for L in tostring(u):gmatch("%d+")do
            if L==m then
                return true;
            end;
        end;
        return false;
    end
end

sources[1453]=function(__TheBestParryContext)
    return function(u)
        if not u then
            return nil;
        end;
        local m=u:FindFirstChild("HumanoidRootPart")or u.PrimaryPart;
        if m then
            return m.Position;
        end;
        local m,L=pcall(function()
            return u:GetPivot();
        end);
        return m and L and L.Position or nil;
    end
end

sources[1464]=function(__TheBestParryContext)
    return function(u,L)
        local c,o=ipairs,u.list;
        for u,u in c(o)do
            if __TheBestParryContext.m(u.id,L)then
                return u;
            end;
        end;
        return nil;
    end
end

sources[1478]=function(__TheBestParryContext)
    return function(u,o)
        local K=__TheBestParryContext.m.Character;
        if K then
            if u:IsDescendantOf(K)then
                if o==K then
                    return"my character",true;
                elseif o==nil then
                    return"my character",true;
                end;
                return"my stand",true;
            end;
        end;
        if __TheBestParryContext.L(o)then
            return"my stand",true;
        end;
        if o then
            if __TheBestParryContext.c:GetPlayerFromCharacter(o)then
                return"other player",false;
            end;
        end;
        return"other stand/NPC",false;
    end
end

sources[1479]=function(__TheBestParryContext)
    return function(u,L)
        local c=u;
        while c and c~=workspace do
            if c:IsA("Model")then
                if __TheBestParryContext.m:GetPlayerFromCharacter(c)then
                    return c:FindFirstChild("HumanoidRootPart");
                end;
            end;
            c=c.Parent;
        end;
        u=L and __TheBestParryContext.m:FindFirstChild(L.Name);
        c=u and u.Character;
        return c and c:FindFirstChild("HumanoidRootPart")or L and L:FindFirstChild("HumanoidRootPart");
    end
end

sources[1480]=function(__TheBestParryContext)
    return function(u,m)
        if m then
            if m.Parent then
                return m;
            end;
        end;
        m=u and(u:FindFirstChild("HumanoidRootPart"));
        if m then
            if m.Parent then
                return m;
            end;
        end;
        return nil;
    end
end

sources[1481]=function(__TheBestParryContext)
    return function(u,K,T,w)
        local i,j=__TheBestParryContext.m(u,K),__TheBestParryContext.L.Character and __TheBestParryContext.L.Character:FindFirstChild("HumanoidRootPart");
        if not(j)then
            return false,"no character";
        end;
        if not(i)then
            return false,"they're gone";
        end;
        u=(i.Position-j.Position).Magnitude;
        if u>(T.distance or 0)then
            return false,string.format("too far (%d studs)",math.floor(u));
        end;
        u=T.facing and(w~="AP"or __TheBestParryContext.settings.facingEnabled);
        if u then
            if not(__TheBestParryContext.o())then
                local u,m=T.facingAngle or 60,K or i;
                w=j.Position-m.Position;
                w=Vector3.new(w.X,0,w.Z);
                local L=m.CFrame.LookVector;
                L=Vector3.new(L.X,0,L.Z);
                if w.Magnitude>0.01 then
                    if L.Magnitude>0.01 then
                        m=L.Unit:Dot(w.Unit);
                        local L=math.deg(math.acos(math.clamp(m,-1,1)));
                        if L>u then
                            return false,string.format("not facing (%d deg)",math.floor(L));
                        end;
                    end;
                end;
            end;
        end;
        return true;
    end
end

sources[1482]=function(__TheBestParryContext)
    return function(u,L)
        if u.farOn then
            if not(L)then
                return nil;
            end;
        else
            return nil;
        end;
        local c,o,K=ipairs,u.farSteps;
        for u,u in c(__TheBestParryContext.m(o))do
            K=if L>=u[1]then u[2]else K;
        end;
        return K;
    end
end

sources[1511]=function(__TheBestParryContext)
    return function(u)
        if not(u)then
            return false;
        end;
        local L,c=ipairs,{"Owner","Player"};
        for o,K in L(c)do
            o=u:FindFirstChild(K);
            local L=o and(o:IsA("ObjectValue")or o:IsA("StringValue"));
            if L then
                if o.Value==__TheBestParryContext.m then
                    return true;
                elseif o.Value==__TheBestParryContext.m.Name then
                    return true;
                elseif o.Value==__TheBestParryContext.m.DisplayName then
                    return true;
                end;
            end;
            o=u:GetAttribute(K);
            if o~=nil then
                if o==__TheBestParryContext.m.Name then
                    return true;
                elseif o==__TheBestParryContext.m.DisplayName then
                    return true;
                elseif o==__TheBestParryContext.m.UserId then
                    return true;
                end;
            end;
        end;
        return false;
    end
end

sources[1512]=function(__TheBestParryContext)
    return function()
        local u=__TheBestParryContext.m.Character and __TheBestParryContext.m.Character:FindFirstChildOfClass("Humanoid");
        if not(u)then
            return false;
        end;
        if u.FloorMaterial==Enum.Material.Air then
            return true;
        end;
        local m=u:GetState();
        return m==Enum.HumanoidStateType.Jumping or m==Enum.HumanoidStateType.Freefall;
    end
end

sources[1513]=function(__TheBestParryContext)
    return function(u)
        local m={};
        for L,c in tostring(u or""):gmatch("([%d%.]+)%s*/%s*([%d%.]+)")do
            L,c=tonumber(L),tonumber(c);
            if L then
                if c then
                    table.insert(m,{L,c});
                end;
            end;
        end;
        table.sort(m,function(u,L)
            return u[1]<L[1];
        end);
        return m;
    end
end

sources[1378]=function(__TheBestParryContext)
    return function()
        local m,L=pcall(function()
            local c=__TheBestParryContext.u[1].Network.ServerStatsItem["Data Ping"];
            return c:GetValue();
        end);
        if m then
            if type(L)=="number"then
                return L/1000;
            end;
        end;
        m,L=pcall(function()
            return __TheBestParryContext.u[2]:GetNetworkPing();
        end);
        return m and type(L)=="number"and L or 0;
    end
end

sources[1043]=function(__TheBestParryContext)
-- Unverified recovered function; not the complete menu.
    return function()
        __TheBestParryContext.upv1.guardUntil = 0
        __TheBestParryContext.upv2(false)
    end
end

sources[1046]=function(__TheBestParryContext)
-- Unverified recovered function; not the complete menu.
    return function(r22)
        local r7 = __TheBestParryContext.upv1.gen
        local r3 = __TheBestParryContext.upv1.down
        local r4 = not r3
        local r2, r3_1, r4_1, r2_1, r3_2, r2_2, r3_3, r4_2
        if r3 then
            if __TheBestParryContext.upv3 then
                if r7 ~= __TheBestParryContext.upv1.gen then
                    return false
                end
                r2 = __TheBestParryContext.upv4
                r3_1 = __TheBestParryContext.upv5
                r4_1 = __TheBestParryContext.upv4[__TheBestParryContext.upv5] or 0
                r2[r3_1] = r4_1 + 1
                if not __TheBestParryContext.upv1.down then
                    r2_1 = __TheBestParryContext.upv6.sendF
                    r3_2 = 3105927201 == 32863452
                    r2_1(true)
                end
                task.wait(math.max(r22 - os.clock(), 0) + __TheBestParryContext.upv2)
                if __TheBestParryContext.upv3 then
                    if r7 ~= __TheBestParryContext.upv1.gen then
                        return true
                    end
                    r2_2 = __TheBestParryContext.upv4
                    r3_3 = __TheBestParryContext.upv5
                    r4_2 = __TheBestParryContext.upv4[__TheBestParryContext.upv5] or 1
                    r2_2[r3_3] = r4_2 - 1
                    if __TheBestParryContext.upv4[__TheBestParryContext.upv5] > 0 then
                        return true
                    end
                    __TheBestParryContext.upv4[__TheBestParryContext.upv5] = nil
                    if __TheBestParryContext.upv1.down then
                        if not __TheBestParryContext.upv1.mine then
                            __TheBestParryContext.upv6.sendF(false)
                            return true
                        end
                    end
                    return true
                end
                return true
            end
        elseif os.clock() < __TheBestParryContext.upv1.upAt + __TheBestParryContext.upv2 then
            while true do
                task.wait(__TheBestParryContext.upv1.upAt + __TheBestParryContext.upv2 - os.clock())
                local r3_4 = __TheBestParryContext.upv1.down
                local r4_3 = not r3_4
                if r3_4 then
                    break
                elseif not (os.clock() < __TheBestParryContext.upv1.upAt + __TheBestParryContext.upv2) then
                    break
                end
            end
            if __TheBestParryContext.upv3 then
                local r3_5 = __TheBestParryContext.upv1
                if r7 ~= r3_5.gen then
                    return false
                end
                local r2_3 = os.clock
                local r3_6 = not not r3_5
                if r22 - r2_3() < 0.1 then
                    return false
                end
                r2 = __TheBestParryContext.upv4
                r3_1 = __TheBestParryContext.upv5
                r4_1 = __TheBestParryContext.upv4[__TheBestParryContext.upv5] or 0
                r2[r3_1] = r4_1 + 1
                if not __TheBestParryContext.upv1.down then
                    r2_1 = __TheBestParryContext.upv6.sendF
                    r3_2 = 3105927201 == 32863452
                    r2_1(true)
                end
                task.wait(math.max(r22 - os.clock(), 0) + __TheBestParryContext.upv2)
                if __TheBestParryContext.upv3 then
                    if r7 ~= __TheBestParryContext.upv1.gen then
                        return true
                    end
                    r2_2 = __TheBestParryContext.upv4
                    r3_3 = __TheBestParryContext.upv5
                    r4_2 = __TheBestParryContext.upv4[__TheBestParryContext.upv5] or 1
                    r2_2[r3_3] = r4_2 - 1
                    if __TheBestParryContext.upv4[__TheBestParryContext.upv5] > 0 then
                        return true
                    end
                    __TheBestParryContext.upv4[__TheBestParryContext.upv5] = nil
                    if __TheBestParryContext.upv1.down then
                        if not __TheBestParryContext.upv1.mine then
                            __TheBestParryContext.upv6.sendF(false)
                            return true
                        end
                    end
                    return true
                end
                return true
            end
        elseif __TheBestParryContext.upv3 then
            if r7 ~= __TheBestParryContext.upv1.gen then
                return false
            end
            __TheBestParryContext.upv4[__TheBestParryContext.upv5] = (__TheBestParryContext.upv4[__TheBestParryContext.upv5] or 0) + 1
            if not __TheBestParryContext.upv1.down then
                r2_1 = __TheBestParryContext.upv6.sendF
                r3_2 = 3105927201 == 32863452
                r2_1(true)
            end
            task.wait(math.max(r22 - os.clock(), 0) + __TheBestParryContext.upv2)
            if __TheBestParryContext.upv3 then
                if r7 ~= __TheBestParryContext.upv1.gen then
                    return true
                end
                __TheBestParryContext.upv4[__TheBestParryContext.upv5] = (__TheBestParryContext.upv4[__TheBestParryContext.upv5] or 1) - 1
                if __TheBestParryContext.upv4[__TheBestParryContext.upv5] > 0 then
                    return true
                end
                __TheBestParryContext.upv4[__TheBestParryContext.upv5] = nil
                if __TheBestParryContext.upv1.down then
                    if not __TheBestParryContext.upv1.mine then
                        __TheBestParryContext.upv6.sendF(false)
                        return true
                    end
                end
                return true
            end
            return true
        end
        return false
    end
end

sources[1047]=function(__TheBestParryContext)
-- Unverified recovered function; not the complete menu.
    return function()
        __TheBestParryContext.upv1.gen = __TheBestParryContext.upv1.gen + 1
        if not __TheBestParryContext.upv2[__TheBestParryContext.upv3] then
            if not __TheBestParryContext.upv1.down then
                return os.clock() - __TheBestParryContext.upv1.sent[false] < 0.03
            end
        end
        __TheBestParryContext.upv2[__TheBestParryContext.upv3] = nil
        __TheBestParryContext.upv4.sendF(false)
        return true
    end
end

sources[1049]=function(__TheBestParryContext)
-- Unverified recovered function; not the complete menu.
    return function()
        local r4 = __TheBestParryContext.upv1.mine
        if r4 then
            r4 = __TheBestParryContext.upv1.down
            if r4 then
                return not __TheBestParryContext.upv2[__TheBestParryContext.upv3]
            end
        end
        return r4
    end
end

sources[1050]=function(__TheBestParryContext)
-- Unverified recovered function; not the complete menu.
    return function(r29)
        local r2 = __TheBestParryContext.upv1
        local r4 = __TheBestParryContext.upv1.sent
        local r5 = os.clock()
        r2.down = r29
        r4[r29] = r5
        table.insert(__TheBestParryContext.upv2(r29), os.clock())
        if not r29 then
            __TheBestParryContext.upv1.upAt = os.clock()
        end
        __TheBestParryContext.upv3:SendKeyEvent(r29, __TheBestParryContext.upv4, false, game)
]====]},
{At=735038,Old=[====[-- Golda animation-based AP, adapted to The Best's explicit services and lifecycle.
]====],New=[====[-- The Best animation-based AP, adapted to The Best's explicit services and lifecycle.
]====]},
{At=744016,OldBytes=1661,Prefix=[====[    local ready = false
    config.autoParryVersion = config.aut]====],Suffix=[====[y:CreateStatusLabel(section,"V2 uses Golda animation timings.")
]====],New=[====[    local ready,expanded,advancedControl,advancedRow,versionRow = false,false,nil,nil,nil
    config.autoParryVersion = config.autoParryVersion=="V2" and "V2" or "V1"
    function original.Start()
        if config.autoParryVersion=="V2" then oldStop();return v2.Start() end
        v2.Stop()
        return oldStart()
    end
    function original.Stop() v2.Stop();return oldStop() end
    function original.Destroy() v2.Destroy();return oldDestroy() end
    local function visibility()
        local useV2 = config.autoParryVersion=="V2"
        local dropdown=_G.currentOpenDropdown
        if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then
            dropdown.close()
            _G.currentOpenDropdown=nil
        end
        versionRow.Visible=true
        if advancedRow then advancedRow.Visible=useV2 end
        for _,frame in ipairs(rowsV1) do frame.Visible=not useV2 end
        for _,frame in ipairs(rowsV2) do frame.Visible=expanded and useV2 end
        if advancedControl then advancedControl.SetText(expanded and "Hide Advanced Settings" or "Advanced Settings")end
        Library:LayoutFunctionTabs(section.classLabel)
    end
    local selector=Library:CreateDropdown(section,"Parry implementation",{"V1","V2"},config.autoParryVersion,false,function(value)
        if value~="V1" and value~="V2" then return end
        if config.autoParryVersion==value then return end
        original.Stop()
        config.autoParryVersion=value
        expanded=false
        if ready then visibility() end
        save()
        if config.autoParryEnabled then original.Start() end
    end,true,true)
    versionRow=section.elements[#section.elements]
    function api.AddControls()
        -- The original enable toggle is shared by both implementations. The
        -- original three settings rows retain their existing V1 callbacks.
        for index,frame in ipairs(section.elements) do
            if frame~=versionRow and index>2 then table.insert(rowsV1,frame) end
        end
        local enabledRow=section.elements[2]
        if enabledRow then enabledRow.LayoutOrder=2 end
        advancedControl=Library:CreateButton(section,"Advanced Settings",function()
            expanded=not expanded
            visibility()
        end)
        advancedRow=section.elements[#section.elements]
        advancedRow.LayoutOrder=3
        versionRow.LayoutOrder=1
        for index,frame in ipairs(rowsV1)do frame.LayoutOrder=index+3 end
        local firstV2=#section.elements+1
        local vconfig=config.autoParryV2
        Library:CreateStatusLabel(section,"V2 uses animation timings.")
]====]},
{At=751038,Old=[====[        for index=firstV2,#section.elements do table.insert(rowsV2,section.elements[index])end
]====],New=[====[        for index=firstV2,#section.elements do
            local frame=section.elements[index]
            frame.LayoutOrder=index-firstV2+4
            table.insert(rowsV2,frame)
        end
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyParryAdvancedSettingsPatch(main)
local function applyAutoBarragePatch(source)
 assert(#source==3240122,"TheBest parry patch: unexpected source size")
 local edits={{At=41679,OldBytes=4050,Prefix=[====[	autoParryTargetOnly = false,
	autoParryRadius = 20,
	autoParryC]====],Suffix=[====[	OpenMenu = "Delete",
	esp = "Unknown",
	autoParry = "Unknown",
]====],New=[====[	autoBarrageEnabled = false,
	autoBarrageSettings = {},
	autoParryTargetOnly = false,
	autoParryRadius = 20,
	autoParryCooldown = 1,
	autoParryShowRadius = false,
	autoParryRadiusColor = { R = 255, G = 58, B = 70 },
	autoParryRadiusTransparency = 0.55,
	autoParryRadiusYOffset = -1.5,
	autoParryAttacks = { "HeavyMarker", "Reality Overwrite Punch", "Reality Overwriting Punch" },
	autoParryBlockSequence = {
		releaseAttack = true,
		releaseInput = "E",
		beforeBlockDelay = 0.45,
		holdDuration = 0.3,
	},
	enableSpeedhack = false,
	speedhackActivation = "Hold",
	enableSpeedExploits = false,
	speedExploitsVal = 16,
	meStrafeSpeed = 16,
	enableMobileExploit = false,
	speedhackValue = 3,
	enableFly = false,
	fovValue = 70,
	flySpeed = 80,
	unlockTimeSkip = false,
	timeSkipAngle = 0.3,
	oldSoundsAndAnimations = false,
	enableAimbot = false,
	aimbotMode = "Target Lock",
	aimbotActivation = "Hold",
	aimbotDuration = 2,
	prediction = 0.15,
	circle = false,
	circleRadius = 250,
	Resolution = 1,
	xenonItemEsp = false,
	xenonItemEspItems = false,
	xenonItemNotify = false,
	xenonItemCollectionDelay = 0.6,
	xenonSkipFullInventory = true,
	xenonItemFarm = false,
	xenonSelectedItems = {},
	xenonArrowPityFarm = false,
	xenonRibPityFarm = false,
	xenonPityAmount = 20,
	xenonUseRedeemedItems = false,
	xenonKeepAnyShiny = false,
	xenonStandFarm = false,
	xenonRibFarm = false,
	xenonSelectedStands = {},
	xenonShinyFarm = false,
	xenonRibShinyFarm = false,
	xenonSelectedShinies = {},
	xenonNpcFarm = false,
	xenonNpcFarmTarget = "",
	xenonSelectedSellItems = {},
	xenonAutoSell = false,
	xenonWebhookEnabled = false,
	xenonWebhookUrl = "",
	xenonNoFog = false,
	xenonAlwaysNight = false,
	xenonAlwaysDay = false,
	xenonNoClip = false,
	xenonStealMoney = false,
	xenonHideOwnName = false,
	xenonHideAllNames = false,
	webPullEnabled = false,
	xenonAutoArcade = false,
	xenonAutoPrestige = false,
	playerListIdentityEnabled = false,
	classicGameHUDEnabled = false,
	playerListCustomName = "",
	playerListCustomGang = "",
	xenonStandAttach = false,
	xenonStandAttachTarget = "",
	xenonStandAttachDistance = 2.5,
	xenonPredictionStrength = 0.5,
	xenonFollowStand = false,
	xenonViewStand = false,
	xenonDestroyMap = false,
	xenonWaypoint = false,
	xenonSpawnpoint = false,
	xenonSpawnpointName = false,
	xenonAnimationSearch = "",
	xenonSelectedEmote = "",
	xenonSbrAuto = false,
	xenonSbrUseHorse = false,
	xenonSbrBarrierNoclip = false,
	xenonSbrDelay1 = 5,
	xenonSbrDelay2 = 5,
	xenonSbrDelay3 = 5,
	xenonSbrDelay4 = 5,
	xenonSbrDelay5 = 5,
	xenonSbrHideDelay = 5,
	xenonHorseWalkSpeed = 0,
	xenonHorseJumpPower = 0,
	pilotMode = "Free",
	standPilotEnabled = false,
	standPilotSpeed = 50,
	targetLockPredict = 10,
	standOnlyTimeout = 3,
	standPilotUnderground = 15,
	standPilotYPos = 5,
	invisibilityEnabled = false,
	classicPilotEnabled = false,
	classicPilotSpeed = 1.5,
	classicPilotJumpPower = 1.5,
	classicPilotBodyDistance = 37,
	classicPilotHideBody = true,
	classicPilotReturnToStand = true,
	clocktime = 12,
	clockTimeEnabled = true,
	antiVampBurnEnabled = false,
	blueWaterEnabled = false,
	keybindNotificationsEnabled = true,
	keybindNotificationActions = {OpenMenu=false},
	skyboxPreset = "Default",
	skyboxEnabled = false,
	Finisher = "None",
	goldaKills = 0,
	removeBarrage = false,
	changeMap = false,
	leghtink = "...",
	OldWaterTexture = false,
	OldMapTextures = false,
	oldYbaMapEnabled = false,
	loadingScreenBoxEnabled = false,
	loadingScreenCameraEnabled = false,
	skillTreeSceneEnabled = false,
	skillTreeCameraEnabled = false,
	poseEnabled = false,
	pose = "...",
	itemSkinGloves = "...",
	playerOutfitUsername = "",
	playerOutfitEnabled = false,
	playerOutfitFavorites = {},
	playerStandOutfitEnabled = false,
	playerStandOutfitSkin = "",
	playerStandOutfitStand = "",
	playerNpcOutfitEnabled = false,
	playerNpcOutfitName = "",
	npcOutfitKeepPose = true,
	standAuraEnabled = false,
	showAuraWithoutStand = false,
	standAuraRgb = false,
	standAuraR = 0,
	standAuraG = 0,
	standAuraB = 0,
}

local DEFAULT_KEYBINDS = {
	OpenMenu = "Delete",
	esp = "Unknown",
	autoParry = "Unknown",
	blockReset = "Unknown",
]====]},
{At=63101,Old=[====[ local runtime={Build="v016.44 · 01.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.45 · 01.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=317444,Old=[====[]====],New=[====[russian["Auto Barrage"]="Автобараж"
russian["Enable Auto Barrage"]="Включить автобараж"
russian["Barrage key"]="Клавиша баража"
russian["Barrage range"]="Дальность баража"
russian["Barrage animation"]="Анимация для баража"
russian["Press after (sec)"]="Нажать через (сек)"
russian["Hold for (sec)"]="Удерживать (сек)"
russian["Max reaction distance"]="Дальность реакции"
russian["Only when facing me"]="Только если направлен на меня"
russian["New barrage animation"]="Новая анимация баража"
russian["Save barrage animation"]="Сохранить анимацию баража"
russian["Delete barrage animation"]="Удалить анимацию баража"
russian["Barrage animation saved."]="Анимация баража сохранена."
russian["Barrage animation deleted."]="Анимация баража удалена."
russian["Block Reset"]="Сброс блока"
russian["Reset Block Now"]="Сбросить блок"
russian["Block Reset Bind"]="Клавиша сброса блока"
russian["Assign a key in Keybinds."]="Назначь клавишу в разделе «Клавиши»."
russian["Block reset."]="Блок сброшен."
russian["Could not reset block."]="Не удалось сбросить блок."
]====]},
{At=611337,Old=[====[]====],New=[====[			autoBarrage = Library:CreateFunctionTab(tab_functions, "Auto Barrage"),
			blockReset = Library:CreateFunctionTab(tab_functions, "Block Reset"),
]====]},
{At=743297,Old=[====[                if holds[Enum.KeyCode.F] then state.sendF(true)end
]====],New=[====[                if holds[Enum.KeyCode.F] then state.sendF(true)else state.sendF(false)end
]====]},
{At=752862,OldBytes=661,Prefix=[====[ if type(_G.Config.autoParryV2)~="table"then _G.Config.autoParry]====],Suffix=[====[_G.Config,
  BackendV1=AutoParry,BackendV2=v2,Save=SaveConfig})
]====],New=[====[sources[1041]=function(__TheBestReactionContext)
-- Unverified recovered function; not the complete menu.
    return function()
        if __TheBestReactionContext.upv1.barrageKey ~= "None" then
            local r2, r3 = pcall(function()
                return Enum.KeyCode[__TheBestReactionContext.upv1.barrageKey]
            end)
            if r2 then
                if r3 then
                    return r3
                end
            end
            return nil
        end
        return nil
    end
end

sources[1053]=function(__TheBestReactionContext)
-- Unverified recovered function; not the complete menu.
    return function(r27)
        local r1_1 = (__TheBestReactionContext.upv1[r27] or 0) - 1
        if r1_1 <= 0 then
            __TheBestReactionContext.upv1[r27] = nil
            __TheBestReactionContext.upv2:SendKeyEvent(false, r27, false, game)
            return
        end
        __TheBestReactionContext.upv1[r27] = r1_1
    end
end

sources.FinisherMarker=function(__TheBestReactionContext)
    return function(u,L)
        if type(u)=="string"then
            if u:sub(1,9)=="Finisher:"then
                if type(L)=="table"then
                    if typeof(L.Origin)=="Instance"then
                        local u=L.Origin:FindFirstAncestorOfClass("Model");
                        if u then
                            __TheBestReactionContext.m.downed[u]=true;
                            if __TheBestReactionContext.m.onKill then
                                pcall(__TheBestReactionContext.m.onKill,u,L);
                            end;
                        end;
                    end;
                end;
            end;
        end;
    end
end


 if type(_G.Config.autoBarrageSettings)~="table"then _G.Config.autoBarrageSettings={}end
 if type(_G.Config.autoParryV2)~="table"then _G.Config.autoParryV2={}end
 local v2=createBackend({Sources=sources,Config=_G.Config.autoParryV2,DefaultAnimations=defaults.ap,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),
   Workspace=game:GetService("Workspace"),Stats=game:GetService("Stats")},
  IsEnabled=function()return _G.Config.autoParryEnabled==true and _G.Config.autoParryVersion=="V2"end,
  OnError=function(reason)warn("[TheBest Auto Parry V2] "..reason)end})

 local createBarrageBackend=(function()
return function(deps)
    local sources,config,services=deps.Sources,deps.Config,deps.Services
    local players,input,world=services.Players,services.UserInputService,services.Workspace
    local player=players.LocalPlayer
    local session,respawn,destroyed,generation=nil,nil,false,0
    local api={}
    local function copy(value)
        if type(value)~="table"then return value end
        local result={};for key,item in pairs(value)do result[key]=copy(item)end;return result
    end
    if type(config.animations)~="table"then config.animations=copy(deps.DefaultAnimations)end
    if type(config.barrageKey)~="string"then config.barrageKey="E"end
    config.range=math.clamp(tonumber(config.range)or 13,1,100)
    local function releaseOwned(current,key)
        local remote=current.remotes[key]
        current.remotes[key]=nil
        if remote and not current.manual[key]then
            pcall(function()remote:FireServer("InputEnded",{Input=key})end)
        end
    end
    function api.Stop()
        generation+=1
        if respawn then respawn:Disconnect();respawn=nil end
        local previous=session;session=nil
        if not previous then return end
        previous.flag[5][1]=false;previous.settings.barrage=false
        for _,connection in ipairs(previous.connections)do connection:Disconnect()end
        table.clear(previous.connections)
        for key in pairs(previous.remotes)do releaseOwned(previous,key)end
        table.clear(previous.holds)
    end
    function api.Start()
        if destroyed or session then return session~=nil end
        if not deps.IsEnabled()then return false end
        generation+=1
        local flag={[4]=1,[5]={[1]=true}}
        local settings={ap=false,barrage=true,barrageRange=config.range,barrageKey=config.barrageKey,
            logger=false,friendNoAp=false,lag=false,autoEscape=false,autoCounter=false,
            m1Trade=false,antiTS=false,antiCounter=false,aim=false,holdMoves=false}
        local current={flag=flag,settings=settings,holds={},remotes={},manual={},cancelled={},
            downAt={},connections={},bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session=current
        local state={pilotOwn={},blocks={},downed=setmetatable({},{__mode="k"}),clickAt=0}
        local transport={SendKeyEvent=function(_,down,key)
            if session~=current or not flag[5][1]then return end
            if down then
                local character=player.Character
                local remote=character and character:FindFirstChild("RemoteEvent")
                if not remote then return end
                current.remotes[key]=remote;current.downAt[key]=os.clock();current.cancelled[key]=nil
                local ok,reason=pcall(function()remote:FireServer("InputBegan",{Input=key})end)
                if not ok then
                    current.remotes[key]=nil;current.holds[key]=nil
                    if deps.OnError then deps.OnError(tostring(reason))end
                end
            else releaseOwned(current,key)end
        end}
        local keyOf=sources[1041]({upv1=settings})
        local release=sources[1053]({upv1=current.holds,upv2=transport})
        local positionRoot=sources[1480]({})
        local context={L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),
            K={[4]=1,[5]={[1]=0}},T={mine={},others={}},i={[4]=1,[5]={}},w="",j={},
            S={list={}},H={list=config.animations},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),
            k=sources[1479]({m=players}),F=positionRoot,
            b=sources[1481]({m=positionRoot,L=player,settings=settings,o=sources[1512]({m=player})}),
            runtime=sources.Tuple,m={}}
        context.m[27]=function()
            if session~=current or not flag[5][1]or not deps.IsEnabled()or input:GetFocusedTextBox()then return nil end
            settings.barrageKey=config.barrageKey
            local key=keyOf()
            if not key or key==Enum.KeyCode.Unknown or current.manual[key]or input:IsKeyDown(key)then return nil end
            local character=player.Character
            local remote=character and character:FindFirstChild("RemoteEvent")
            return remote and key or nil
        end
        context.m[28]=input
        context.m[29]=function(key)
            if session~=current or not flag[5][1]then return end
            current.holds[key]=(current.holds[key]or 0)+1
            if current.holds[key]==1 then transport:SendKeyEvent(true,key,false,game)end
        end
        context.m[30]=function(key)
            -- A late release from a stopped activation must never affect its successor.
            if session==current and flag[5][1]and current.holds[key]then release(key)end
        end
        local handler=sources[1316](context)
        local function connect(signal,callback)
            local connection=signal:Connect(callback);table.insert(current.connections,connection);return connection
        end
        local function observe(animator,track)
            if session~=current or not flag[5][1]then return end
            if not deps.IsEnabled()then api.Stop();return end
            if input:GetFocusedTextBox()then return end
            local now=os.clock();if current.seen[track]and now-current.seen[track]<.05 then return end
            current.seen[track]=now;settings.barrageRange=config.range;context.H.list=config.animations
            task.spawn(function()
                if session~=current then return end
                local ok,reason=pcall(handler,animator,track)
                if not ok and deps.OnError then deps.OnError(tostring(reason))end
            end)
        end
        local function bind(object)
            if session~=current or not flag[5][1]or current.bound[object]then return end
            if object:IsA("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
                if object.Parent and current.bound[object.Parent]then current.bound[object.Parent]:Disconnect();current.bound[object.Parent]=nil end
            elseif object:IsA("Humanoid")and not object:FindFirstChildOfClass("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
        end
        connect(input.InputBegan,function(event,processed)
            local key=event.KeyCode
            if current.remotes[key]and os.clock()-(current.downAt[key]or 0)>.15 then current.cancelled[key]=true end
            if not processed and not input:GetFocusedTextBox()then current.manual[key]=true end
        end)
        connect(input.InputEnded,function(event)
            local key=event.KeyCode;current.manual[key]=nil
            if current.remotes[key]and not current.cancelled[key]then
                task.defer(function()
                    if session==current and current.remotes[key]and current.holds[key]and not current.manual[key]and not current.cancelled[key]then
                        pcall(function()current.remotes[key]:FireServer("InputBegan",{Input=key})end)
                    end
                end)
            end
        end)
        local finisher=sources.FinisherMarker({m=state})
        local function bindEffect(remote)
            if(remote.Name=="ClientFX"or remote.Name=="ClientVFX")and remote:IsA("RemoteEvent")and not current.bound[remote]then
                current.bound[remote]=connect(remote.OnClientEvent,finisher)
            end
        end
        for _,remote in ipairs(services.ReplicatedStorage:GetChildren())do bindEffect(remote)end
        connect(services.ReplicatedStorage.ChildAdded,bindEffect)
        connect(world.DescendantAdded,bind)
        for _,object in ipairs((world:FindFirstChild("Living")or world):GetDescendants())do bind(object)end
        connect(player.CharacterRemoving,function()
            api.Stop();local token=generation
            respawn=player.CharacterAdded:Connect(function()
                if respawn then respawn:Disconnect();respawn=nil end
                task.defer(function()if generation==token and not destroyed and deps.IsEnabled()then api.Start()end end)
            end)
        end)
        return true
    end
    function api.Refresh()if deps.IsEnabled()then return api.Start()end;api.Stop();return false end
    function api.Restart()api.Stop();return api.Refresh()end
    function api.IsActive()return session~=nil end
    function api.Destroy()api.Stop();destroyed=true end
    return api
end

end)()
 local createBarrageControls=(function()
return function(deps)
    local Library,section,root,config,backend,save=deps.Library,deps.Section,deps.RootConfig,deps.Config,deps.Backend,deps.Save
    local advancedRows,expanded,ready={},false,false
    local advanced
    local function layout()
        local dropdown=_G.currentOpenDropdown
        if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then
            dropdown.close();_G.currentOpenDropdown=nil
        end
        for _,frame in ipairs(advancedRows)do frame.Visible=expanded end
        if advanced then advanced.SetText(expanded and "Hide Advanced Settings"or"Advanced Settings")end
        Library:LayoutFunctionTabs(section.classLabel)
    end
    Library:CreateToggle(section,"Enable Auto Barrage",root.autoBarrageEnabled==true,function(value)
        root.autoBarrageEnabled=value;save();backend.Refresh()
    end)
    advanced=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;layout()end)
    local firstAdvanced=#section.elements+1
    local keys={"None"}
    for _,key in ipairs(Enum.KeyCode:GetEnumItems())do if key~=Enum.KeyCode.Unknown then table.insert(keys,key.Name)end end
    table.sort(keys,function(a,b)if a==b then return false elseif a=="None"then return true elseif b=="None"then return false end;return a<b end)
    Library:CreateDropdown(section,"Barrage key",keys,config.barrageKey,false,function(value)
        config.barrageKey=value;save();if ready then backend.Restart()end
    end,true,true)
    Library:CreateSlider(section,"Barrage range",config.range,1,100,function(value)config.range=value;save()end)
    local current,draft,syncing=1,{},false
    local inputs,toggles,labels,indexOf={},{},{},{}
    local function copy(value)
        if type(value)~="table"then return value end
        local result={};for key,item in pairs(value)do result[key]=copy(item)end;return result
    end
    local function sync()
        syncing=true
        draft=copy(config.animations[current]or{id="",name="",enabled=true,delay=0,hold=.2,distance=15,facing=false,facingAngle=90})
        for key,control in pairs(inputs)do control.SetValue(tostring(draft[key]==nil and""or draft[key]))end
        for key,control in pairs(toggles)do control.SetState(draft[key]==true,false)end
        syncing=false
    end
    local function names()
        table.clear(labels);table.clear(indexOf)
        for index,entry in ipairs(config.animations)do
            local label=tostring(index)..". "..tostring(entry.name or entry.id or"?")
            table.insert(labels,label);indexOf[label]=index
        end
    end
    names()
    local list=Library:CreateDropdown(section,"Barrage animation",labels,labels[1],false,function(value)
        current=indexOf[value]or 0;sync()
    end,true,true)
    local function input(key,label,placeholder)
        inputs[key]=Library:CreateTextInput(section,label,"",placeholder,function(value)if not syncing then draft[key]=value end end)
    end
    local function toggle(key,label)
        toggles[key]=Library:CreateToggle(section,label,false,function(value)if not syncing then draft[key]=value end end)
    end
    input("id","Animation ID","123456789")
    input("name","Animation name","Name")
    input("delay","Press after (sec)","0.1")
    input("hold","Hold for (sec)","0.2")
    input("distance","Max reaction distance","15")
    toggle("facing","Only when facing me")
    input("facingAngle","Facing angle (deg)","90")
    toggle("enabled","Animation enabled")
    local status=Library:CreateStatusLabel(section,"")
    Library:CreateButton(section,"New barrage animation",function()current=0;sync();status.SetText("Enter animation settings, then save.")end)
    Library:CreateButton(section,"Save barrage animation",function()
        local entry=copy(draft)
        if not tostring(entry.id):match("%d+")then status.SetText("Enter a valid animation ID.");return end
        entry.id=tostring(entry.id);entry.name=tostring(entry.name or"")
        if entry.name==""then entry.name=entry.id end
        for key,limit in pairs({delay=30,hold=20,distance=200,facingAngle=180})do
            local value=tonumber(entry[key])
            if not value or value~=value then status.SetText("Enter valid numbers.");return end
            entry[key]=math.clamp(value,0,limit)
        end
        if current==0 then table.insert(config.animations,entry);current=#config.animations
        else config.animations[current]=entry end
        names();list.Update(labels);list.SetValue(labels[current]);save();backend.Restart()
        status.SetText("Barrage animation saved.")
    end)
    Library:CreateButton(section,"Delete barrage animation",function()
        if current<1 or not config.animations[current]then return end
        table.remove(config.animations,current);current=math.min(current,#config.animations)
        names();list.Update(labels)
        if labels[current]then list.SetValue(labels[current])else current=0;sync()end
        save();backend.Restart();status.SetText("Barrage animation deleted.")
    end)
    sync()
    for index=1,#section.elements do section.elements[index].LayoutOrder=index end
    for index=firstAdvanced,#section.elements do table.insert(advancedRows,section.elements[index])end
    ready=true;layout()
    return {SetEnabled=function(value)root.autoBarrageEnabled=value==true;save();backend.Refresh()end}
end

end)()
 local installBlockReset=(function()
return function(deps)
    local ap,Library,section=deps.AutoParry,deps.Library,deps.Section
    function ap.ResetBlock()
        local restore=deps.Config.autoParryEnabled==true
        ap.Stop()
        local generation=ap._generation
        local released=false
        local inputReleased=pcall(function()deps.VirtualInputManager:SendKeyEvent(false,Enum.KeyCode.F,false,game)end)
        released=inputReleased
        local character=deps.Player.Character
        local remote=character and character:FindFirstChild("RemoteEvent")
        if remote then
            local serverReleased=pcall(function()remote:FireServer("StopBlocking",nil)end)
            released=serverReleased or released
        end
        if restore then
            task.defer(function()
                if deps.IsCurrent()and ap._generation==generation and deps.Config.autoParryEnabled==true then ap.Start()end
            end)
        end
        return released
    end
    local status=Library:CreateStatusLabel(section,"Assign a key in Keybinds.")
    local function run()
        local ok,released=pcall(ap.ResetBlock)
        status.SetText(ok and released and "Block reset."or"Could not reset block.")
    end
    Library:CreateButton(section,"Reset Block Now",run)
    table.insert(Library.RuntimeConnections,deps.Input.InputBegan:Connect(function(event,processed)
        if processed or _G.TheBestCapturingKeybind or _G.TheBestBuildingUI
            or deps.Input:GetFocusedTextBox()or event.UserInputType~=Enum.UserInputType.Keyboard then return end
        local key=deps.GetKey()
        if key and key~=Enum.KeyCode.Unknown and event.KeyCode==key then run()end
    end))
    return ap.ResetBlock
end

end)()
 local barrageDefaults=(function()
return {{["enabled"]=true,["name"]="Anubis_barrage",["hold"]=6,["facingAngle"]=90,["id"]="11154840409",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="BarrageSC",["hold"]=7,["facingAngle"]=100,["id"]="6835245845",["distance"]=14,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="SM_barrage",["hold"]=6,["facingAngle"]=90,["id"]="13899359450",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="SMFull_barrage",["hold"]=6,["facingAngle"]=90,["id"]="13897748529",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="Anubis_barrage",["hold"]=6,["facingAngle"]=90,["id"]="6696150108",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="MIH_Barrage",["hold"]=0.6,["facingAngle"]=90,["id"]="6216053394",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="BarrageWA",["hold"]=7,["facingAngle"]=100,["id"]="5030894377",["distance"]=14,["delay"]=0.1,["facing"]=true}}

end)()
 local barrage=createBarrageBackend({Sources=sources,Config=_G.Config.autoBarrageSettings,DefaultAnimations=barrageDefaults,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),
   Workspace=game:GetService("Workspace"),ReplicatedStorage=game:GetService("ReplicatedStorage")},
  IsEnabled=function()return _G.Config.autoBarrageEnabled==true end,
  OnError=function(reason)warn("[TheBest Auto Barrage] "..reason)end})
 local previousDestroy=AutoParry.Destroy
 AutoParry.Destroy=function()
  barrage.Destroy()
  if _G.TheBestAutoBarrageCleanup==barrage.Destroy then _G.TheBestAutoBarrageCleanup=nil end
  return previousDestroy()
 end
 _G.TheBestAutoBarrageCleanup=barrage.Destroy
 createBarrageControls({Library=Library,Section=_G.TheBestFunctionSections.autoBarrage,
  RootConfig=_G.Config,Config=_G.Config.autoBarrageSettings,Backend=barrage,Save=SaveConfig})
 local controls=createControls({Library=Library,Section=autoParrySection,Config=_G.Config,
  BackendV1=AutoParry,BackendV2=v2,Save=SaveConfig})
 installBlockReset({AutoParry=AutoParry,Library=Library,Section=_G.TheBestFunctionSections.blockReset,
  Config=_G.Config,Player=game:GetService("Players").LocalPlayer,Input=game:GetService("UserInputService"),
  VirtualInputManager=game:GetService("VirtualInputManager"),GetKey=function()return getKey("blockReset")end,
  IsCurrent=function()return _G.AutoParry==AutoParry end})
 return controls
]====]},
{At=1238803,OldBytes=430,Prefix=[====[					selectTarget = "Select Target Bind",
					speedhack = "Spee]====],Suffix=[====[					"safeZone",
					"OpenMenu",
					"esp",
					"autoParry",
]====],New=[====[					blockReset = "Block Reset Bind",
					selectTarget = "Select Target Bind",
					speedhack = "Speedhack Bind",
					fly = "Fly Bind",
					aimbot = "Aimbot Bind",
					standPilot = "Stand Pilot Bind",
					invisibility = "Invisibility Bind",
					classicPilot = "Classic Pilot Bind",
					tpToTrgt = "TP To Target Bind",
					tpToDioOverHeaven = "TP To Dio OH Bind",
				}
				local keybindOrder = {
					"safeZone",
					"OpenMenu",
					"esp",
					"autoParry",
					"blockReset",
]====]},
{At=3104102,Old=[====[						"colosseumSpawnMarkers", "unlockTimeSkip", "enableBoxModify", "autoParryEnabled", "autoParryShowRadius", "enableAntiTS",
]====],New=[====[						"colosseumSpawnMarkers", "unlockTimeSkip", "enableBoxModify", "autoParryEnabled", "autoBarrageEnabled", "autoParryShowRadius", "enableAntiTS",
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyAutoBarragePatch(main)
local function applyCountersPatch(source)
 assert(#source==3261847,"TheBest parry patch: unexpected source size")
 local edits={{At=41735,OldBytes=4075,Prefix=[====[	autoParryTargetOnly = false,
	autoParryRadius = 20,
	autoParryC]====],Suffix=[====[p = "Unknown",
	autoParry = "Unknown",
	blockReset = "Unknown",
]====],New=[====[	autoCounterEnabled = false,
	antiCounterEnabled = false,
	autoCounterSettings = {},
	antiCounterSettings = {},
	autoParryTargetOnly = false,
	autoParryRadius = 20,
	autoParryCooldown = 1,
	autoParryShowRadius = false,
	autoParryRadiusColor = { R = 255, G = 58, B = 70 },
	autoParryRadiusTransparency = 0.55,
	autoParryRadiusYOffset = -1.5,
	autoParryAttacks = { "HeavyMarker", "Reality Overwrite Punch", "Reality Overwriting Punch" },
	autoParryBlockSequence = {
		releaseAttack = true,
		releaseInput = "E",
		beforeBlockDelay = 0.45,
		holdDuration = 0.3,
	},
	enableSpeedhack = false,
	speedhackActivation = "Hold",
	enableSpeedExploits = false,
	speedExploitsVal = 16,
	meStrafeSpeed = 16,
	enableMobileExploit = false,
	speedhackValue = 3,
	enableFly = false,
	fovValue = 70,
	flySpeed = 80,
	unlockTimeSkip = false,
	timeSkipAngle = 0.3,
	oldSoundsAndAnimations = false,
	enableAimbot = false,
	aimbotMode = "Target Lock",
	aimbotActivation = "Hold",
	aimbotDuration = 2,
	prediction = 0.15,
	circle = false,
	circleRadius = 250,
	Resolution = 1,
	xenonItemEsp = false,
	xenonItemEspItems = false,
	xenonItemNotify = false,
	xenonItemCollectionDelay = 0.6,
	xenonSkipFullInventory = true,
	xenonItemFarm = false,
	xenonSelectedItems = {},
	xenonArrowPityFarm = false,
	xenonRibPityFarm = false,
	xenonPityAmount = 20,
	xenonUseRedeemedItems = false,
	xenonKeepAnyShiny = false,
	xenonStandFarm = false,
	xenonRibFarm = false,
	xenonSelectedStands = {},
	xenonShinyFarm = false,
	xenonRibShinyFarm = false,
	xenonSelectedShinies = {},
	xenonNpcFarm = false,
	xenonNpcFarmTarget = "",
	xenonSelectedSellItems = {},
	xenonAutoSell = false,
	xenonWebhookEnabled = false,
	xenonWebhookUrl = "",
	xenonNoFog = false,
	xenonAlwaysNight = false,
	xenonAlwaysDay = false,
	xenonNoClip = false,
	xenonStealMoney = false,
	xenonHideOwnName = false,
	xenonHideAllNames = false,
	webPullEnabled = false,
	xenonAutoArcade = false,
	xenonAutoPrestige = false,
	playerListIdentityEnabled = false,
	classicGameHUDEnabled = false,
	playerListCustomName = "",
	playerListCustomGang = "",
	xenonStandAttach = false,
	xenonStandAttachTarget = "",
	xenonStandAttachDistance = 2.5,
	xenonPredictionStrength = 0.5,
	xenonFollowStand = false,
	xenonViewStand = false,
	xenonDestroyMap = false,
	xenonWaypoint = false,
	xenonSpawnpoint = false,
	xenonSpawnpointName = false,
	xenonAnimationSearch = "",
	xenonSelectedEmote = "",
	xenonSbrAuto = false,
	xenonSbrUseHorse = false,
	xenonSbrBarrierNoclip = false,
	xenonSbrDelay1 = 5,
	xenonSbrDelay2 = 5,
	xenonSbrDelay3 = 5,
	xenonSbrDelay4 = 5,
	xenonSbrDelay5 = 5,
	xenonSbrHideDelay = 5,
	xenonHorseWalkSpeed = 0,
	xenonHorseJumpPower = 0,
	pilotMode = "Free",
	standPilotEnabled = false,
	standPilotSpeed = 50,
	targetLockPredict = 10,
	standOnlyTimeout = 3,
	standPilotUnderground = 15,
	standPilotYPos = 5,
	invisibilityEnabled = false,
	classicPilotEnabled = false,
	classicPilotSpeed = 1.5,
	classicPilotJumpPower = 1.5,
	classicPilotBodyDistance = 37,
	classicPilotHideBody = true,
	classicPilotReturnToStand = true,
	clocktime = 12,
	clockTimeEnabled = true,
	antiVampBurnEnabled = false,
	blueWaterEnabled = false,
	keybindNotificationsEnabled = true,
	keybindNotificationActions = {OpenMenu=false},
	skyboxPreset = "Default",
	skyboxEnabled = false,
	Finisher = "None",
	goldaKills = 0,
	removeBarrage = false,
	changeMap = false,
	leghtink = "...",
	OldWaterTexture = false,
	OldMapTextures = false,
	oldYbaMapEnabled = false,
	loadingScreenBoxEnabled = false,
	loadingScreenCameraEnabled = false,
	skillTreeSceneEnabled = false,
	skillTreeCameraEnabled = false,
	poseEnabled = false,
	pose = "...",
	itemSkinGloves = "...",
	playerOutfitUsername = "",
	playerOutfitEnabled = false,
	playerOutfitFavorites = {},
	playerStandOutfitEnabled = false,
	playerStandOutfitSkin = "",
	playerStandOutfitStand = "",
	playerNpcOutfitEnabled = false,
	playerNpcOutfitName = "",
	npcOutfitKeepPose = true,
	standAuraEnabled = false,
	showAuraWithoutStand = false,
	standAuraRgb = false,
	standAuraR = 0,
	standAuraG = 0,
	standAuraB = 0,
}

local DEFAULT_KEYBINDS = {
	OpenMenu = "Delete",
	esp = "Unknown",
	autoParry = "Unknown",
	blockReset = "Unknown",
	autoCounter = "Unknown",
	antiCounter = "Unknown",
]====]},
{At=63182,Old=[====[ local runtime={Build="v016.45 · 01.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.46 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=215135,OldBytes=1984,Prefix=[====[   local field=({esp="mhud",autoParry="autoParryEnabled",invisib]====],Suffix=[====[y("speedhack") then
				speedhackState.Begin(input.KeyCode, gp)
]====],New=[====[   local field=({esp="mhud",autoParry="autoParryEnabled",autoCounter="autoCounterEnabled",antiCounter="antiCounterEnabled",invisibility="invisibilityEnabled",classicPilot="classicPilotEnabled"})[action]
   if field then return _G.Config[field]==true end
  end
  _G.TheBestGetBindState=ownedBindState
		addFunctionConnection(UserInputService.InputBegan:Connect(function(input, gp)
			if UserInputService:GetFocusedTextBox() or _G.TheBestCapturingKeybind or _G.TheBestBuildingUI
				or input.UserInputType ~= Enum.UserInputType.Keyboard or input.KeyCode == Enum.KeyCode.Unknown then return end
			if input.KeyCode == getKey("aimbot") then
				if _G.Config.enableAimbot and aimbotPressedKey == nil then
					aimbotPressedKey = input.KeyCode
					if _G.Config.aimbotActivation == "Toggle" then
						holdingAimbot = not holdingAimbot
					elseif _G.Config.aimbotActivation == "Custom" then
						local target = getAimbotTarget()
						local character = getTargetCharacter(target)
						local humanoid = character and character:FindFirstChildOfClass("Humanoid")
						if not targetHead(target) or not humanoid or humanoid.Health <= 0 then
							resetAimbotInput()
							return
						end
						local duration = tonumber(_G.Config.aimbotDuration)
						if not duration or duration ~= duration or duration <= 0 or duration == math.huge then
							duration = 2
						end
						aimbotCustomSession = {
							ExpiresAt = os.clock() + duration,
							Target = target,
							TargetCharacter = character,
							Character = LocalPlayer.Character,
						}
						holdingAimbot = true
					else
						holdingAimbot = true
					end
				end
				return
			end
			if input.KeyCode == getKey("selectTarget") then
				local selectedTarget = findTargetInCircle()
				if selectedTarget then
					setLockedTarget(selectedTarget)
					SaveConfig()
				end
			elseif input.KeyCode == getKey("speedhack") then
				speedhackState.Begin(input.KeyCode, false)
]====]},
{At=318928,Old=[====[]====],New=[====[russian["Auto Counter"]="Автоконтрприём"
russian["Anti Counter"]="Антиконтрприём"
russian["Enable Auto Counter"]="Включить автоконтрприём"
russian["Enable Anti Counter"]="Включить антиконтрприём"
russian["Auto Counter Bind"]="Клавиша автоконтрприёма"
russian["Anti Counter Bind"]="Клавиша антиконтрприёма"
russian["Assign your counter skill keys and cooldowns."]="Укажи клавиши своих контрприёмов и их перезарядки."
russian["Counter distance"]="Дальность контрприёма"
russian["Counter preset"]="Пресет контрприёмов"
russian["Counter 1 key"]="Клавиша контрприёма 1"
russian["Counter 2 key"]="Клавиша контрприёма 2"
russian["Counter 3 key"]="Клавиша контрприёма 3"
russian["Counter 1 cooldown (sec)"]="Перезарядка контрприёма 1 (сек)"
russian["Counter 2 cooldown (sec)"]="Перезарядка контрприёма 2 (сек)"
russian["Counter 3 cooldown (sec)"]="Перезарядка контрприёма 3 (сек)"
russian["Style weapon slot"]="Слот оружия стиля"
russian["Put weapon away after (sec)"]="Убрать оружие через (сек)"
russian["New preset name"]="Имя нового пресета"
russian["New counter preset"]="Создать пресет контрприёмов"
russian["Delete counter preset"]="Удалить пресет контрприёмов"
russian["Enter a unique preset name."]="Введи уникальное имя пресета."
russian["The default preset cannot be deleted."]="Пресет по умолчанию нельзя удалить."
russian["Use preset for current stand"]="Привязать к текущему стенду"
russian["Use preset for current style"]="Привязать к текущему стилю"
russian["Clear stand preset assignment"]="Убрать привязку к стенду"
russian["Clear style preset assignment"]="Убрать привязку к стилю"
russian["Current stand or style is unavailable."]="Текущий стенд или стиль недоступен."
russian["Stand: %s | Preset: %s\nStyle: %s | Preset: %s"]="Стенд: %s | Пресет: %s\nСтиль: %s | Пресет: %s"
russian["Only while attacking"]="Только во время атаки"
russian["Counter turn angle (deg)"]="Угол разворота (град)"
russian["Counter turn speed"]="Скорость разворота"
russian["Counter animation"]="Анимация контрприёма"
russian["Turn away for (sec)"]="Отвернуться на (сек)"
russian["New counter animation"]="Новая анимация контрприёма"
russian["Save counter animation"]="Сохранить анимацию контрприёма"
russian["Delete counter animation"]="Удалить анимацию контрприёма"
russian["Counter animation saved."]="Анимация контрприёма сохранена."
russian["Counter animation deleted."]="Анимация контрприёма удалена."
]====]},
{At=427432,OldBytes=4386,Prefix=[====[		function Library:CreateKeybind(tabData, action, displayName)
	]====],Suffix=[====[nd
					applyKey(inputObject.KeyCode.Name)
					cancelCapture()
]====],New=[====[		Library.NormalizeKeybind = function(value)
    if type(value)~="string"then return nil end
    if value==" "then return "Space"end
    value=value:match("^%s*(.-)%s*$")
    local aliases={
        [""]="Unknown",none="Unknown",unknown="Unknown",["Нет"]="Unknown",["нет"]="Unknown",
        ["."]="Period",[">"]="Period",[","]="Comma",["<"]="Comma",["/"]="Slash",["?"]="Slash",
        [";"]="Semicolon",[":"]="Semicolon",["'"]="Quote",['"']="Quote",
        ["["]="LeftBracket",["{"]="LeftBracket",["]"]="RightBracket",["}"]="RightBracket",
        ["\\"]="BackSlash",["|"]="BackSlash",["-"]="Minus",["_"]="Minus",["="]="Equals",["+"]="Equals",
        ["`"]="Backquote",["~"]="Backquote",
        ["0"]="Zero",[")"]="Zero",["1"]="One",["!"]="One",["2"]="Two",["@"]="Two",
        ["3"]="Three",["#"]="Three",["4"]="Four",["$"]="Four",["5"]="Five",["%"]="Five",
        ["6"]="Six",["^"]="Six",["7"]="Seven",["&"]="Seven",["8"]="Eight",["*"]="Eight",["9"]="Nine",["("]="Nine",
        esc="Escape",ctrl="LeftControl",control="LeftControl",shift="LeftShift",alt="LeftAlt",
        enter="Return",spacebar="Space",del="Delete",ins="Insert",pgup="PageUp",pgdn="PageDown",
    }
    local russian="ёйцукенгшщзхъфывапролджэячсмитьбю"
    local capitals="ЁЙЦУКЕНГШЩЗХЪФЫВАПРОЛДЖЭЯЧСМИТЬБЮ"
    local physical={"Backquote","Q","W","E","R","T","Y","U","I","O","P","LeftBracket","RightBracket","A","S","D","F","G","H","J","K","L","Semicolon","Quote","Z","X","C","V","B","N","M","Comma","Period"}
    for _,letters in ipairs({russian,capitals})do
        local index=0
        for _,code in utf8.codes(letters)do index+=1;aliases[utf8.char(code)]=physical[index]end
    end
    local lowered=string.lower(value)
    local name=aliases[value]or aliases[lowered]or value
    for _,key in ipairs(Enum.KeyCode:GetEnumItems())do
        if string.lower(key.Name)==string.lower(name)then return key.Name end
    end
    return nil
end

		function Library:CreateKeybind(tabData, action, displayName)
			if not tabData or not tabData.elementContainer then
				return nil
			end
			local frame = Instance.new("Frame")
			frame.Size = UDim2.new(1, 0, 0, 32)
			frame.BackgroundColor3 = T.surface
			frame.BackgroundTransparency = 0
			frame.BorderSizePixel = 0
			frame.Parent = tabData.elementContainer
			local label = Instance.new("TextLabel")
			label.Size = UDim2.new(0.4, -4, 1, 0)
			label.Position = UDim2.new(0, 4, 0, 0)
			label.BackgroundTransparency = 1
				Library.Localization.SetText(label, displayName or action)
			label.TextColor3 = T.text
			label.TextSize = 12
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextYAlignment = Enum.TextYAlignment.Center
			label.Font = Enum.Font.SourceSans
			label.Parent = frame
			local input = Instance.new("TextBox")
			input.Size = UDim2.new(0.29, -4, 0, 24)
			input.Position = UDim2.new(0.4, 0, 0.5, -12)
			input.BackgroundColor3 = T.dropdownBg
			input.BorderSizePixel = 0
			input.ClearTextOnFocus = false
			local function keyText()
				local key = _G.Keybinds and _G.Keybinds[action]
				return key == "Unknown" and "None" or tostring(key or "None")
			end
			input.Text = keyText()
				Library.Localization.SetPlaceholder(input, "Key")
			input.TextColor3 = T.text
			input.TextSize = 12
			input.Font = Enum.Font.SourceSans
			input.Parent = frame
			local inputCorner = Instance.new("UICorner")
			inputCorner.CornerRadius = UDim.new(0, 4)
			inputCorner.Parent = input
			local setButton = Instance.new("TextButton")
			setButton.Size = UDim2.new(0.14, -4, 0, 24)
			setButton.Position = UDim2.new(0.7, 0, 0.5, -12)
			setButton.BackgroundColor3 = T.dropdownBg
			setButton.BorderSizePixel = 0
				Library.Localization.SetText(setButton, "Set")
			setButton.TextColor3 = T.text
			setButton.TextSize = 12
			setButton.Font = Enum.Font.SourceSansBold
			setButton.Parent = frame
			local buttonCorner = Instance.new("UICorner")
			buttonCorner.CornerRadius = UDim.new(0, 4)
			buttonCorner.Parent = setButton
			local clearButton = Instance.new("TextButton")
			clearButton.Size = UDim2.new(0.15, -4, 0, 24)
			clearButton.Position = UDim2.new(0.85, 0, 0.5, -12)
			clearButton.BackgroundColor3 = T.dropdownBg
			clearButton.BorderSizePixel = 0
			Library.Localization.SetText(clearButton, "Clear")
			clearButton.TextColor3 = T.text
			clearButton.TextSize = 12
			clearButton.Font = Enum.Font.SourceSansBold
			clearButton.Parent = frame
			local clearCorner = Instance.new("UICorner")
			clearCorner.CornerRadius = UDim.new(0, 4)
			clearCorner.Parent = clearButton
			local captureConn = nil
			local function cancelCapture()
				if captureConn then captureConn:Disconnect(); captureConn = nil end
				if Library.CancelKeybindCapture == cancelCapture then
					Library.CancelKeybindCapture = nil
					_G.TheBestCapturingKeybind = nil
					_G.TheBestKeybindCaptureEndedAt=os.clock()
				end
				Library.Localization.SetText(setButton, "Set")
			end
			local function applyKey(keyName)
				keyName = Library.NormalizeKeybind(keyName)
				if not keyName then input.Text = keyText(); return false end
				if _G.Keybinds then
					if action == "aimbot" and _G.Keybinds[action] ~= keyName then
						resetAimbotInput()
					end
					_G.Keybinds[action] = keyName
					if Library.RefreshKeybindWarnings then Library.RefreshKeybindWarnings() end
				end
				input.Text = keyText()
				if SaveKeybinds then
					SaveKeybinds()
				end
				return true
			end
			input.FocusLost:Connect(function()
				applyKey(input.Text)
			end)
			clearButton.MouseButton1Click:Connect(function()
				cancelCapture()
				applyKey("Unknown")
			end)
			setButton.MouseButton1Click:Connect(function()
				if Library.CancelKeybindCapture then Library.CancelKeybindCapture() end
				Library.CancelKeybindCapture = cancelCapture
				_G.TheBestCapturingKeybind = true
				Library:ReleaseKeyboardFocus()
				Library.Localization.SetText(setButton, "...")
				captureConn = UserInputService.InputBegan:Connect(function(inputObject, gameProcessed)
					if inputObject.UserInputType ~= Enum.UserInputType.Keyboard or inputObject.KeyCode == Enum.KeyCode.Unknown then return end
					if applyKey(inputObject.KeyCode.Name) then cancelCapture() end
]====]},
{At=444618,Old=[====[			if gameProcessed then
				return
			end
]====],New=[====[			if UserInputService:GetFocusedTextBox() or _G.TheBestCapturingKeybind then return end
]====]},
{At=604757,Old=[====[				if gameProcessed or _G.TheBestBuildingUI or _G.TheBestCapturingKeybind
]====],New=[====[				if _G.TheBestBuildingUI or _G.TheBestCapturingKeybind
]====]},
{At=612896,Old=[====[]====],New=[====[			autoCounter = Library:CreateFunctionTab(tab_functions, "Auto Counter"),
			antiCounter = Library:CreateFunctionTab(tab_functions, "Anti Counter"),
]====]},
{At=668542,Old=[====[			if not PARRY_CONFIG.enabled then
]====],New=[====[			if not PARRY_CONFIG.enabled or os.clock()<(AutoParry._counterUntil or 0)then
]====]},
{At=740129,Old=[====[        local state = {pilotOwn={},blocks={},downed={},counterUntil=0,m1Until=0,
]====],New=[====[        local state = {pilotOwn={},blocks={},downed={},counterUntil=deps.GetCounterUntil and deps.GetCounterUntil()or 0,m1Until=0,
]====]},
{At=745565,Old=[====[]====],New=[====[    function api.PrepareCounter(untilTime)
        if not session then return false end
        session.state.counterUntil=math.max(session.state.counterUntil,tonumber(untilTime)or os.clock())
        session.state.guardUntil=0
        return session.state.letGoF()
    end
]====]},
{At=756221,OldBytes=615,Prefix=[====[ if type(_G.Config.autoBarrageSettings)~="table"then _G.Config.a]====],Suffix=[====[=function(reason)warn("[TheBest Auto Parry V2] "..reason)end})

]====],New=[====[sources.AntiCounterFrame=function(__TheBestCounterContext)
    return function(y)
        local X=__TheBestCounterContext.m.Character;
        local m,k,M=X and(X:FindFirstChild("HumanoidRootPart")),X and(X:FindFirstChildOfClass("Humanoid")),__TheBestCounterContext.L.dodgeFrom;
        if not __TheBestCounterContext.c[5][__TheBestCounterContext.c[4]]then
            __TheBestCounterContext.o(k);
            pcall(function()
                __TheBestCounterContext.u[5]:UnbindFromRenderStep("TheBest_AntiCounterCam");
                __TheBestCounterContext.u[5]:UnbindFromRenderStep("TheBest_AntiCounter");
            end);
            return;
        end;
        local u,c,x=__TheBestCounterContext.L.skipping and os.clock()<__TheBestCounterContext.L.skipping.untilT and __TheBestCounterContext.L.skipping or nil,__TheBestCounterContext.K.antiCounter and M and M.Parent and os.clock()<__TheBestCounterContext.L.dodgeUntil,__TheBestCounterContext.L.expect;
        X=x and __TheBestCounterContext.K.m1Aim and os.clock()>=x.at and os.clock()<x.untilT and(__TheBestCounterContext.T:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)or __TheBestCounterContext.L.clickAt>=x.since);
        if X then
            __TheBestCounterContext.L.expect=nil;
            __TheBestCounterContext.w(x.untilT);
        end;
        x=(if c then not c else __TheBestCounterContext.K.m1Aim)and __TheBestCounterContext.L.facing and os.clock()<__TheBestCounterContext.L.facing.untilT and __TheBestCounterContext.L.facing.foe.Parent and __TheBestCounterContext.L.facing or nil;
        if __TheBestCounterContext.i[5][__TheBestCounterContext.i[4]]then
            __TheBestCounterContext.o(k);
            return;
        elseif __TheBestCounterContext.L.pilot then
            __TheBestCounterContext.o(k);
            return;
        elseif m then
            if k then
                if u then
                elseif c then
                elseif x then else
                    __TheBestCounterContext.o(k);
                    return;
                end;
            else
                __TheBestCounterContext.o(k);
                return;
            end;
        else
            __TheBestCounterContext.o(k);
            return;
        end;
        if __TheBestCounterContext.j[5][__TheBestCounterContext.j[4]]then
            if __TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].cam~=(u~=nil)then
                __TheBestCounterContext.o(k);
            end;
        end;
        if not __TheBestCounterContext.j[5][__TheBestCounterContext.j[4]]then
            if u then
            elseif x then
            elseif not(os.clock()-__TheBestCounterContext.g[5][__TheBestCounterContext.g[4]]<0.6)then
                if not(__TheBestCounterContext.O())then
                    X=Enum.UserInputType.MouseButton1;
                    if not(__TheBestCounterContext.T:IsMouseButtonPressed(X))then
                        return;
                    end;
                end;
            end;
            c=workspace.CurrentCamera.CFrame.LookVector;
            local L=__TheBestCounterContext.S(c);
            __TheBestCounterContext.j[5][__TheBestCounterContext.j[4]]={back=L,tilt=math.asin(math.clamp(c.Y,-1,1)),cam=u~=nil,foe=u and u.foe or M,locked=__TheBestCounterContext.T.MouseBehavior==Enum.MouseBehavior.LockCenter or __TheBestCounterContext.l.RotationType==Enum.RotationType.CameraRelative};
            __TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].yaw=(__TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].locked or __TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].cam)and L or __TheBestCounterContext.S(m.CFrame.LookVector);
            if not(__TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].locked)then
                if not(__TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].cam)then
                    __TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].gave=k.AutoRotate;
                end;
            end;
        end;
        if u then
            __TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].yaw,__TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].pitch=u.yaw,u.pitch;
            __TheBestCounterContext.s();
            return;
        end;
        if not(__TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].locked)then
            k.AutoRotate=false;
        end;
        __TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].foe=x and x.foe or M;
        k=__TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].foe.Position-m.Position;
        if Vector3.new(k.X,0,k.Z).Magnitude<0.01 then
            return;
        end;
        M,X=x and 0 or math.rad(math.clamp(__TheBestCounterContext.K.counterAngle,30,180)),(__TheBestCounterContext.S(k)-__TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].yaw+3.141592653589793)%6.283185307179586-3.141592653589793;
        u,c=(X+M+3.141592653589793)%6.283185307179586-3.141592653589793,(X-M+3.141592653589793)%6.283185307179586-3.141592653589793;
        X=math.abs(u)<=math.abs(c)and u or c;
        u=math.clamp(x and __TheBestCounterContext.K.m1AimSharp or __TheBestCounterContext.K.counterSharp,1,10);
        if u<10 then
            M=3.141592653589793/((10-u)*0.05)*y;
            X=math.clamp(X,-M,M);
        else end;
        __TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].yaw=__TheBestCounterContext.j[5][__TheBestCounterContext.j[4]].yaw+X;
        __TheBestCounterContext.s();
    end
end

sources.CounterCleanup=function(__TheBestCounterContext)
    return function(u)
        if not __TheBestCounterContext.m[5][__TheBestCounterContext.m[4]]then
            return;
        end;
        if __TheBestCounterContext.m[5][__TheBestCounterContext.m[4]].gave~=nil then
            if u then
                u.AutoRotate=__TheBestCounterContext.m[5][__TheBestCounterContext.m[4]].gave;
            end;
        end;
        local K,T=__TheBestCounterContext.L(),__TheBestCounterContext.m[5][__TheBestCounterContext.m[4]].foe;
        if __TheBestCounterContext.m[5][__TheBestCounterContext.m[4]].locked or __TheBestCounterContext.m[5][__TheBestCounterContext.m[4]].cam then
            if K then
                u=T and T.Parent and T.Position-K.Position;
                pcall(__TheBestCounterContext.c,u and Vector3.new(u.X,0,u.Z).Magnitude>0.01 and __TheBestCounterContext.o(u)or __TheBestCounterContext.m[5][__TheBestCounterContext.m[4]].back,__TheBestCounterContext.m[5][__TheBestCounterContext.m[4]].pitch and __TheBestCounterContext.m[5][__TheBestCounterContext.m[4]].tilt);
            end;
        end;
        __TheBestCounterContext.m[5][__TheBestCounterContext.m[4]]=nil;
    end
end

sources.CounterApply=function(__TheBestCounterContext)
    return function()
        local u=__TheBestCounterContext.m[5][__TheBestCounterContext.m[4]]and __TheBestCounterContext.L[5][__TheBestCounterContext.L[4]]and __TheBestCounterContext.c();
        if not(u)then
            return;
        end;
        if __TheBestCounterContext.L[5][__TheBestCounterContext.L[4]].locked or __TheBestCounterContext.L[5][__TheBestCounterContext.L[4]].cam then
            __TheBestCounterContext.o(__TheBestCounterContext.L[5][__TheBestCounterContext.L[4]].yaw,__TheBestCounterContext.L[5][__TheBestCounterContext.L[4]].pitch);
        end;
        if not(__TheBestCounterContext.L[5][__TheBestCounterContext.L[4]].cam)then
            u.CFrame=CFrame.new(u.Position)*CFrame.Angles(0,__TheBestCounterContext.L[5][__TheBestCounterContext.L[4]].yaw,0);
        end;
    end
end

sources.CounterYaw=function(__TheBestCounterContext)
    return function(u)
        return math.atan2(-u.X,-u.Z);
    end
end

sources.CounterCamera=function(__TheBestCounterContext)
    return function(u,L)
        local c=workspace.CurrentCamera;
        local o=c.Focus.Position;
        if L then
            c.CFrame=CFrame.new(o)*CFrame.Angles(0,u,0)*CFrame.Angles(L,0,0)*CFrame.new(0,0,(c.CFrame.Position-o).Magnitude);
        else
            c.CFrame=CFrame.new(o)*CFrame.Angles(0,u-__TheBestCounterContext.m(c.CFrame.LookVector),0)*CFrame.new(-o)*c.CFrame;
        end;
    end
end

sources.CounterReady=function(__TheBestCounterContext)
    return function(u)
        if u.name=="Default"then
            return __TheBestCounterContext.m.ready;
        end;
        __TheBestCounterContext.m.readyOf[u]=__TheBestCounterContext.m.readyOf[u]or{0,0,0};
        local L=__TheBestCounterContext.m.readyOf;
        return L[u];
    end
end


 if type(_G.Config.autoCounterSettings)~="table"then _G.Config.autoCounterSettings={}end
 if type(_G.Config.antiCounterSettings)~="table"then _G.Config.antiCounterSettings={}end
 if type(_G.Config.autoBarrageSettings)~="table"then _G.Config.autoBarrageSettings={}end
 if type(_G.Config.autoParryV2)~="table"then _G.Config.autoParryV2={}end
 local v2=createBackend({Sources=sources,Config=_G.Config.autoParryV2,DefaultAnimations=defaults.ap,
  GetCounterUntil=function()return AutoParry._counterUntil or 0 end,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),
   Workspace=game:GetService("Workspace"),Stats=game:GetService("Stats")},
  IsEnabled=function()return _G.Config.autoParryEnabled==true and _G.Config.autoParryVersion=="V2"end,
  OnError=function(reason)warn("[TheBest Auto Parry V2] "..reason)end})

 function AutoParry.PrepareCounter(untilTime)
  AutoParry._counterUntil=math.max(AutoParry._counterUntil or 0,tonumber(untilTime)or os.clock())
  if _G.Config.autoParryVersion=="V2"then v2.PrepareCounter(AutoParry._counterUntil)
  else AutoParry._generation+=1;AutoParry._blockingRemote=nil end
  local character=game:GetService("Players").LocalPlayer.Character
  local remote=character and character:FindFirstChild("RemoteEvent")
  if remote then pcall(function()remote:FireServer("StopBlocking",nil)end)end
  return true
 end
]====]},
{At=772341,OldBytes=3360,Prefix=[====[        if processed or _G.TheBestCapturingKeybind or _G.TheBest]====],Suffix=[====[processed or _G.TheBestBuildingUI or _G.TheBestCapturingKeybind
]====],New=[====[        if _G.TheBestCapturingKeybind or _G.TheBestBuildingUI
            or deps.Input:GetFocusedTextBox()or event.UserInputType~=Enum.UserInputType.Keyboard then return end
        local key=deps.GetKey()
        if key and key~=Enum.KeyCode.Unknown and event.KeyCode==key then run()end
    end))
    return ap.ResetBlock
end

end)()
 local barrageDefaults=(function()
return {{["enabled"]=true,["name"]="Anubis_barrage",["hold"]=6,["facingAngle"]=90,["id"]="11154840409",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="BarrageSC",["hold"]=7,["facingAngle"]=100,["id"]="6835245845",["distance"]=14,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="SM_barrage",["hold"]=6,["facingAngle"]=90,["id"]="13899359450",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="SMFull_barrage",["hold"]=6,["facingAngle"]=90,["id"]="13897748529",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="Anubis_barrage",["hold"]=6,["facingAngle"]=90,["id"]="6696150108",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="MIH_Barrage",["hold"]=0.6,["facingAngle"]=90,["id"]="6216053394",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="BarrageWA",["hold"]=7,["facingAngle"]=100,["id"]="5030894377",["distance"]=14,["delay"]=0.1,["facing"]=true}}

end)()
 local barrage=createBarrageBackend({Sources=sources,Config=_G.Config.autoBarrageSettings,DefaultAnimations=barrageDefaults,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),
   Workspace=game:GetService("Workspace"),ReplicatedStorage=game:GetService("ReplicatedStorage")},
  IsEnabled=function()return _G.Config.autoBarrageEnabled==true end,
  OnError=function(reason)warn("[TheBest Auto Barrage] "..reason)end})
 local previousDestroy=AutoParry.Destroy
 AutoParry.Destroy=function()
  barrage.Destroy()
  if _G.TheBestAutoBarrageCleanup==barrage.Destroy then _G.TheBestAutoBarrageCleanup=nil end
  return previousDestroy()
 end
 _G.TheBestAutoBarrageCleanup=barrage.Destroy
 createBarrageControls({Library=Library,Section=_G.TheBestFunctionSections.autoBarrage,
  RootConfig=_G.Config,Config=_G.Config.autoBarrageSettings,Backend=barrage,Save=SaveConfig})
 local controls=createControls({Library=Library,Section=autoParrySection,Config=_G.Config,
  BackendV1=AutoParry,BackendV2=v2,Save=SaveConfig})

 local createCountersBackend=(function()
return function(deps)
    local sources,config,anti,services=deps.Sources,deps.Config,deps.AntiConfig,deps.Services
    local players,input,world,run=services.Players,services.UserInputService,services.Workspace,services.RunService
    local player=players.LocalPlayer
    local session,respawn,destroyed,generation=nil,nil,false,0
    local views={};local cooldowns={ready={0,0,0},readyOf=setmetatable({},{__mode="k"})}
    local api={}
    local function copy(value)
        if type(value)~="table"then return value end
        local result={};for key,item in pairs(value)do result[key]=copy(item)end;return result
    end
    local function emptyPreset()return {key1="None",key2="None",key3="None",cd1=15,cd2=15,cd3=15,slot="None",away=.5}end
    api.EmptyPreset=emptyPreset
    if type(config.presets)~="table"then config.presets={}end
    if type(config.presets.Default)~="table"then config.presets.Default=emptyPreset()end
    if not config.presets[config.activePreset]then config.activePreset="Default"end
    if type(config.standPresets)~="table"then config.standPresets={}end
    if type(config.specPresets)~="table"then config.specPresets={}end
    config.range=math.clamp(tonumber(config.range)or 20,1,100)
    if type(anti.animations)~="table"then anti.animations=copy(deps.AntiDefaults)end
    anti.angle=math.clamp(tonumber(anti.angle)or 150,30,180)
    anti.sharpness=math.clamp(tonumber(anti.sharpness)or 10,1,10)
    if type(anti.onlyWhileAttacking)~="boolean"then anti.onlyWhileAttacking=true end
    function api.GetLoadout()
        local stats=player:FindFirstChild("PlayerStats")
        local function value(name)
            local node=stats and stats:FindFirstChild(name)
            return node and tostring(node.Value)or"None"
        end
        return value("Stand"),value("Spec")
    end
    local function resolved()
        local stand,spec=api.GetLoadout()
        local standPreset=config.standPresets[stand]or config.activePreset
        if not config.presets[standPreset]then standPreset="Default"end
        local specPreset=config.specPresets[spec]
        if not config.presets[specPreset]then specPreset=nil end
        return standPreset,specPreset
    end
    api.ResolvedPresets=resolved
    local function view(role,name)
        local id=role..":"..name
        if not views[id]then
            views[id]=setmetatable({name=name,specs=role=="spec"},{__index=function(_,key)
                local preset=config.presets[name]or config.presets.Default
                return preset[key]
            end})
        end
        return views[id]
    end
    local function getRoot()
        local character=player.Character
        return character and character:FindFirstChild("HumanoidRootPart")
    end
    local function humanoid()
        local character=player.Character
        return character and character:FindFirstChildOfClass("Humanoid")
    end
    local function releaseOwned(current,key)
        local record=current.owned[key];current.owned[key]=nil
        if not record then return end
        if record.virtual then pcall(function()services.VirtualInputManager:SendKeyEvent(false,key,false,game)end)
        elseif not input:IsKeyDown(key)then pcall(function()record.remote:FireServer("InputEnded",{Input=key})end)end
    end
    function api.Stop()
        generation+=1
        if respawn then respawn:Disconnect();respawn=nil end
        local previous=session;session=nil
        if not previous then return end
        previous.flag[5][1]=false
        previous.settings.autoCounter,previous.settings.antiCounter=false,false
        for _,connection in ipairs(previous.connections)do connection:Disconnect()end
        table.clear(previous.connections)
        pcall(function()run:UnbindFromRenderStep("TheBest_AntiCounter")end)
        pcall(function()run:UnbindFromRenderStep("TheBest_AntiCounterCam")end)
        pcall(previous.cleanup,previous.humanoid or humanoid())
        previous.rotation[5][1]=nil
        for key in pairs(previous.owned)do releaseOwned(previous,key)end
    end
    function api.Start()
        if destroyed or session then return session~=nil end
        if not(deps.AutoEnabled()or deps.AntiEnabled())then return false end
        generation+=1
        local flag={[4]=1,[5]={[1]=true}}
        local settings={ap=false,barrage=false,autoCounter=deps.AutoEnabled(),antiCounter=deps.AntiEnabled(),
            counterDist=config.range,counterAngle=anti.angle,counterSharp=anti.sharpness,
            m1Aim=false,logger=false,friendNoAp=false,lag=false,autoEscape=false,m1Trade=false,
            antiTS=false,aim=false,holdMoves=false}
        local rotation={[4]=1,[5]={}}
        local attackClock={[4]=1,[5]={[1]=-math.huge}}
        local state={pilotOwn={},blocks={},counterUntil=0,clickAt=0,dodgeUntil=0,
            ready=cooldowns.ready,readyOf=cooldowns.readyOf}
        state.counterReady=sources.CounterReady({m=state})
        state.countersNow=function()
            local a,b=resolved();local result={view("stand",a)}
            if b then table.insert(result,view("spec",b))end
            return result
        end
        state.DIGITS={[0]=Enum.KeyCode.Zero,Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,
            Enum.KeyCode.Four,Enum.KeyCode.Five,Enum.KeyCode.Six,Enum.KeyCode.Seven,Enum.KeyCode.Eight,Enum.KeyCode.Nine}
        state.letGoF=function()return deps.PrepareCounter(state.counterUntil)end
        local current={flag=flag,settings=settings,rotation=rotation,owned={},connections={},
            mask=(settings.autoCounter and 1 or 0)+(settings.antiCounter and 2 or 0),
            bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session=current
        local yaw=sources.CounterYaw({})
        local rawCamera=sources.CounterCamera({m=yaw})
        local function setCamera(a,b)
            local camera=world.CurrentCamera
            if camera and camera.CFrame and camera.Focus then rawCamera(a,b)end
        end
        local cleanup=sources.CounterCleanup({m=rotation,L=getRoot,c=setCamera,o=yaw})
        current.cleanup=cleanup
        local apply=sources.CounterApply({m=flag,L=rotation,c=getRoot,o=setCamera})
        local frame=sources.AntiCounterFrame({m=player,L=state,c=flag,o=cleanup,u={[5]=run},
            K=settings,T=input,w=function()end,i={[4]=1,[5]={[1]=false}},j=rotation,g=attackClock,
            O=function()return anti.onlyWhileAttacking==false end,S=yaw,l=services.UserGameSettings or{},s=apply})
        local function tap(key,duration)
            if session~=current or not flag[5][1]or not deps.AutoEnabled()or input:GetFocusedTextBox()
                or key==Enum.KeyCode.Unknown or input:IsKeyDown(key)then return end
            local character=player.Character
            local human=humanoid();if not character or human and human.Health<=0 then return end
            local virtual=false
            for _,digit in pairs(state.DIGITS)do if key==digit then virtual=true;break end end
            local remote=character:FindFirstChild("RemoteEvent")
            if not virtual and not remote then return end
            local record={remote=remote,virtual=virtual};current.owned[key]=record
            local ok,reason=pcall(function()
                if virtual then services.VirtualInputManager:SendKeyEvent(true,key,false,game)
                else remote:FireServer("InputBegan",{Input=key})end
            end)
            if not ok then current.owned[key]=nil;if deps.OnError then deps.OnError(tostring(reason))end;return end
            task.wait(math.clamp(tonumber(duration)or .05,.01,1))
            if session==current and current.owned[key]==record then releaseOwned(current,key)end
        end
        local rootOf=sources[1480]({})
        local context={L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),K=attackClock,
            T={mine=setmetatable({},{__mode="k"}),others=setmetatable({},{__mode="k"})},i={[4]=1,[5]={}},
            w="",j=setmetatable({},{__mode="k"}),S={list=deps.AttackList()},H={list={}},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),k=sources[1479]({m=players}),F=rootOf,
            b=sources[1481]({m=rootOf,L=player,settings=settings,o=sources[1512]({m=player})}),
            m={[23]=tap,[24]=run},runtime=sources.Tuple}
        state.anti={list=anti.animations}
        local handler=sources[1316](context)
        local function sync()
            settings.autoCounter,settings.antiCounter=deps.AutoEnabled(),deps.AntiEnabled()
            settings.counterDist,settings.counterAngle,settings.counterSharp=config.range,anti.angle,anti.sharpness
            state.pilot=deps.MovementBusy and deps.MovementBusy()or false
            state.anti.list=anti.animations;context.S.list=deps.AttackList()
        end
        local function connect(signal,callback)
            local connection=signal:Connect(callback);table.insert(current.connections,connection);return connection
        end
        local function observe(animator,track)
            if session~=current or not flag[5][1]or input:GetFocusedTextBox()then return end
            sync();if state.pilot then return end
            local now=os.clock();if current.seen[track]and now-current.seen[track]<.05 then return end
            current.seen[track]=now
            task.spawn(function()
                if session~=current then return end
                local ok,reason=pcall(handler,animator,track)
                if not ok and deps.OnError then deps.OnError(tostring(reason))end
            end)
        end
        local function bind(object)
            if session~=current or current.bound[object]then return end
            if object:IsA("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
                if object.Parent and current.bound[object.Parent]then current.bound[object.Parent]:Disconnect();current.bound[object.Parent]=nil end
            elseif object:IsA("Humanoid")and not object:FindFirstChildOfClass("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
        end
        if settings.antiCounter then run:BindToRenderStep("TheBest_AntiCounter",Enum.RenderPriority.Camera.Value+1,function(delta)
            if session~=current then return end
            sync()
            local human=humanoid();current.humanoid=human
            if not settings.antiCounter or not world.CurrentCamera or input:GetFocusedTextBox()
                or not human or human.Health<=0 or state.pilot then pcall(cleanup,human);return end
            local ok,reason=pcall(frame,delta)
            if not ok then pcall(cleanup,human);if not current.frameWarned and deps.OnError then current.frameWarned=true;deps.OnError(tostring(reason))end end
        end)end
        connect(input.InputBegan,function(event,processed)
            if not processed and event.UserInputType==Enum.UserInputType.MouseButton1 then state.clickAt=os.clock()end
        end)
        connect(world.DescendantAdded,bind)
        for _,object in ipairs((world:FindFirstChild("Living")or world):GetDescendants())do bind(object)end
        connect(player.CharacterRemoving,function()
            api.Stop();local token=generation
            respawn=player.CharacterAdded:Connect(function()
                if respawn then respawn:Disconnect();respawn=nil end
                task.defer(function()if generation==token and not destroyed then api.Start()end end)
            end)
        end)
        return true
    end
    function api.Refresh()
        local mask=(deps.AutoEnabled()and 1 or 0)+(deps.AntiEnabled()and 2 or 0)
        if session and session.mask~=mask then api.Stop()end
        if mask~=0 then return api.Start()end
        api.Stop();return false
    end
    function api.Restart()api.Stop();return api.Refresh()end
    function api.Destroy()api.Stop();destroyed=true end
    return api
end

end)()
 local createCountersControls=(function()
return function(deps)
    local Library,root,config,anti,backend,save=deps.Library,deps.RootConfig,deps.Config,deps.AntiConfig,deps.Backend,deps.Save
    local keys={"None"}
    for _,key in ipairs(Enum.KeyCode:GetEnumItems())do if key~=Enum.KeyCode.Unknown then table.insert(keys,key.Name)end end
    table.sort(keys,function(a,b)if a==b then return false elseif a=="None"then return true elseif b=="None"then return false end;return a<b end)
    local function advanced(section)
        local rows,expanded,button={},false,nil
        local function apply()
            local dropdown=_G.currentOpenDropdown
            if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then dropdown.close();_G.currentOpenDropdown=nil end
            for _,frame in ipairs(rows)do frame.Visible=expanded end
            button.SetText(expanded and"Hide Advanced Settings"or"Advanced Settings")
            Library:LayoutFunctionTabs(section.classLabel)
        end
        button=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;apply()end)
        local first=#section.elements+1
        return function()
            for index=1,#section.elements do section.elements[index].LayoutOrder=index end
            for index=first,#section.elements do table.insert(rows,section.elements[index])end
            apply()
        end
    end
    local autoSection,antiSection=deps.AutoSection,deps.AntiSection
    local autoToggle=Library:CreateToggle(autoSection,"Enable Auto Counter",root.autoCounterEnabled==true,function(value)
        root.autoCounterEnabled=value;save();backend.Refresh()
    end)
    local finishAuto=advanced(autoSection)
    Library:CreateStatusLabel(autoSection,"Assign your counter skill keys and cooldowns.")
    Library:CreateSlider(autoSection,"Counter distance",config.range,1,100,function(value)config.range=value;save()end)
    local ready,syncing=false,false
    local fields={}
    local status=Library:CreateStatusLabel(autoSection,"")
    local function currentPreset()return config.presets[config.activePreset]or config.presets.Default end
    local function inUse()
        local stand,spec=backend.GetLoadout();local a,b=backend.ResolvedPresets()
        status.SetText(string.format(Library.Localization.Translate("Stand: %s | Preset: %s\nStyle: %s | Preset: %s"),stand,a,spec,b or"None"))
    end
    local function sync()
        syncing=true
        local p=currentPreset()
        for key,control in pairs(fields)do control.SetValue(p[key]or(key:sub(1,2)=="cd"and 15 or"None"))end
        syncing=false;inUse()
    end
    local names={}
    local function presetNames()
        table.clear(names);for name in pairs(config.presets)do table.insert(names,name)end;table.sort(names)
    end
    presetNames()
    local presets=Library:CreateDropdown(autoSection,"Counter preset",names,config.activePreset,false,function(value)
        if not config.presets[value]then return end
        config.activePreset=value;sync()
        if ready then save();backend.Restart()end
    end,true,true)
    for index=1,3 do
        local key="key"..index;local cd="cd"..index
        fields[key]=Library:CreateDropdown(autoSection,"Counter "..index.." key",keys,currentPreset()[key],false,function(value)
            if syncing then return end
            currentPreset()[key]=value;if ready then save();backend.Restart()end
        end,true,true)
        fields[cd]=Library:CreateTextInput(autoSection,"Counter "..index.." cooldown (sec)",tostring(currentPreset()[cd]or 15),"15",function(value)
            if syncing then return end
            local number=tonumber(value)
            if not number or number~=number then status.SetText("Enter valid numbers.");return end
            currentPreset()[cd]=math.clamp(number,0,600);if ready then save();backend.Restart()end
        end)
    end
    fields.slot=Library:CreateDropdown(autoSection,"Style weapon slot",{"None","1","2","3","4","5","6","7","8","9","0"},currentPreset().slot or"None",false,function(value)
        if syncing then return end
        currentPreset().slot=value;if ready then save();backend.Restart()end
    end,true,true)
    fields.away=Library:CreateTextInput(autoSection,"Put weapon away after (sec)",tostring(currentPreset().away or .5),"0.5",function(value)
        if syncing then return end
        local number=tonumber(value)
        if not number or number~=number then status.SetText("Enter valid numbers.");return end
        currentPreset().away=math.clamp(number,0,10);if ready then save();backend.Restart()end
    end)
    local newName=""
    Library:CreateTextInput(autoSection,"New preset name","","Name",function(value)newName=tostring(value):match("^%s*(.-)%s*$")end)
    Library:CreateButton(autoSection,"New counter preset",function()
        if newName==""or #newName>80 or config.presets[newName]then status.SetText("Enter a unique preset name.");return end
        local copy={};for key,value in pairs(currentPreset())do copy[key]=value end
        config.presets[newName]=copy;presetNames();presets.Update(names);presets.SetValue(newName)
    end)
    Library:CreateButton(autoSection,"Delete counter preset",function()
        local name=config.activePreset
        if name=="Default"then status.SetText("The default preset cannot be deleted.");return end
        config.presets[name]=nil
        for _,map in ipairs({config.standPresets,config.specPresets})do for actor,preset in pairs(map)do if preset==name then map[actor]=nil end end end
        presetNames();presets.Update(names);presets.SetValue("Default")
    end)
    for _,kind in ipairs({"stand","style"})do
        Library:CreateButton(autoSection,kind=="stand"and"Use preset for current stand"or"Use preset for current style",function()
            local stand,spec=backend.GetLoadout();local name=kind=="stand"and stand or spec
            if name=="None"or name==""then status.SetText("Current stand or style is unavailable.");return end
            local map=kind=="stand"and config.standPresets or config.specPresets
            map[name]=config.activePreset;save();backend.Restart();inUse()
        end)
        Library:CreateButton(autoSection,kind=="stand"and"Clear stand preset assignment"or"Clear style preset assignment",function()
            local stand,spec=backend.GetLoadout();local name=kind=="stand"and stand or spec
            local map=kind=="stand"and config.standPresets or config.specPresets
            map[name]=nil;save();backend.Restart();inUse()
        end)
    end
    sync();ready=true;finishAuto()
    Library.Localization.Register(inUse)

    local antiToggle=Library:CreateToggle(antiSection,"Enable Anti Counter",root.antiCounterEnabled==true,function(value)
        root.antiCounterEnabled=value;save();backend.Refresh()
    end)
    local finishAnti=advanced(antiSection)
    Library:CreateToggle(antiSection,"Only while attacking",anti.onlyWhileAttacking,function(value)anti.onlyWhileAttacking=value;save()end)
    Library:CreateSlider(antiSection,"Counter turn angle (deg)",anti.angle,30,180,function(value)anti.angle=value;save()end)
    Library:CreateSlider(antiSection,"Counter turn speed",anti.sharpness,1,10,function(value)anti.sharpness=value;save()end)
    local current,draft,updating=1,{},false
    local inputs,toggles,labels,indexOf={},{},{},{}
    local function copy(value)if type(value)~="table"then return value end;local out={};for k,v in pairs(value)do out[k]=copy(v)end;return out end
    local function syncAnti()
        updating=true
        draft=copy(anti.animations[current]or{id="",name="",enabled=true,stay=1,distance=20,facing=false,facingAngle=60})
        for key,control in pairs(inputs)do control.SetValue(tostring(draft[key]==nil and""or draft[key]))end
        for key,control in pairs(toggles)do control.SetState(draft[key]==true,false)end
        updating=false
    end
    local function antiNames()
        table.clear(labels);table.clear(indexOf)
        for i,entry in ipairs(anti.animations)do local label=i..". "..tostring(entry.name or entry.id);table.insert(labels,label);indexOf[label]=i end
    end
    antiNames()
    local list=Library:CreateDropdown(antiSection,"Counter animation",labels,labels[1],false,function(value)current=indexOf[value]or 0;syncAnti()end,true,true)
    local function entryInput(key,label,placeholder)
        inputs[key]=Library:CreateTextInput(antiSection,label,"",placeholder,function(value)if not updating then draft[key]=value end end)
    end
    local function entryToggle(key,label)
        toggles[key]=Library:CreateToggle(antiSection,label,false,function(value)if not updating then draft[key]=value end end)
    end
    entryInput("id","Animation ID","123456789");entryInput("name","Animation name","Name")
    entryInput("stay","Turn away for (sec)","1");entryInput("distance","Max reaction distance","20")
    entryToggle("facing","Only when facing me");entryInput("facingAngle","Facing angle (deg)","60")
    entryToggle("enabled","Animation enabled")
    local antiStatus=Library:CreateStatusLabel(antiSection,"")
    Library:CreateButton(antiSection,"New counter animation",function()current=0;syncAnti();antiStatus.SetText("Enter animation settings, then save.")end)
    Library:CreateButton(antiSection,"Save counter animation",function()
        local entry=copy(draft)
        if not tostring(entry.id):match("%d+")then antiStatus.SetText("Enter a valid animation ID.");return end
        entry.id=tostring(entry.id);entry.name=tostring(entry.name or"");if entry.name==""then entry.name=entry.id end
        for key,limit in pairs({stay=10,distance=200,facingAngle=180})do
            local number=tonumber(entry[key]);if not number or number~=number then antiStatus.SetText("Enter valid numbers.");return end
            entry[key]=math.clamp(number,key=="stay"and .1 or 0,limit)
        end
        if current==0 then table.insert(anti.animations,entry);current=#anti.animations else anti.animations[current]=entry end
        antiNames();list.Update(labels);list.SetValue(labels[current]);save();backend.Restart();antiStatus.SetText("Counter animation saved.")
    end)
    Library:CreateButton(antiSection,"Delete counter animation",function()
        if current<1 or not anti.animations[current]then return end
        table.remove(anti.animations,current);current=math.min(current,#anti.animations)
        antiNames();list.Update(labels);if labels[current]then list.SetValue(labels[current])else current=0;syncAnti()end
        save();backend.Restart();antiStatus.SetText("Counter animation deleted.")
    end)
    syncAnti();finishAnti()
    table.insert(Library.RuntimeConnections,deps.Input.InputBegan:Connect(function(event,processed)
        if _G.TheBestCapturingKeybind or _G.TheBestBuildingUI or deps.Input:GetFocusedTextBox()
            or event.UserInputType~=Enum.UserInputType.Keyboard then return end
        for action,control in pairs({autoCounter=autoToggle,antiCounter=antiToggle})do
            local key=deps.GetKey(action)
            if key and key~=Enum.KeyCode.Unknown and key==event.KeyCode then control.SetState(not control.GetState(),true)end
        end
    end))
    return {AutoToggle=autoToggle,AntiToggle=antiToggle}
end

end)()
 local antiDefaults=(function()
return {{["enabled"]=true,["stay"]=0.8,["name"]="Vamp",["facingAngle"]=60,["id"]="12733019319",["distance"]=20},{["enabled"]=true,["stay"]=1,["name"]="Spin",["facingAngle"]=60,["id"]="11835654584",["distance"]=20},{["enabled"]=true,["stay"]=0.8,["name"]="GER",["facingAngle"]=60,["id"]="4139325504",["distance"]=15},{["enabled"]=true,["stay"]=1,["name"]="CD",["facingAngle"]=60,["id"]="10726615286",["distance"]=20}}

end)()
 local settingsOk,userSettings=pcall(function()return UserSettings():GetService("UserGameSettings")end)
 local counters=createCountersBackend({Sources=sources,Config=_G.Config.autoCounterSettings,AntiConfig=_G.Config.antiCounterSettings,AntiDefaults=antiDefaults,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),
   Workspace=game:GetService("Workspace"),RunService=game:GetService("RunService"),VirtualInputManager=game:GetService("VirtualInputManager"),
   UserGameSettings=settingsOk and userSettings or{}},
  AutoEnabled=function()return _G.Config.autoCounterEnabled==true end,AntiEnabled=function()return _G.Config.antiCounterEnabled==true end,
  AttackList=function()return _G.Config.autoParryV2.animations end,
  MovementBusy=function()return _G.Config.enableFly==true or _G.Config.standPilotEnabled==true or _G.Config.classicPilotEnabled==true end,
  PrepareCounter=function(untilTime)return AutoParry.PrepareCounter(untilTime)end,
  OnError=function(reason)warn("[TheBest Counters] "..reason)end})
 local previousCounterDestroy=AutoParry.Destroy
 AutoParry.Destroy=function()counters.Destroy();return previousCounterDestroy()end
 createCountersControls({Library=Library,RootConfig=_G.Config,Config=_G.Config.autoCounterSettings,AntiConfig=_G.Config.antiCounterSettings,Backend=counters,
  AutoSection=_G.TheBestFunctionSections.autoCounter,AntiSection=_G.TheBestFunctionSections.antiCounter,Save=SaveConfig,
  Input=game:GetService("UserInputService"),GetKey=function(action)return getKey(action)end})
 installBlockReset({AutoParry=AutoParry,Library=Library,Section=_G.TheBestFunctionSections.blockReset,
  Config=_G.Config,Player=game:GetService("Players").LocalPlayer,Input=game:GetService("UserInputService"),
  VirtualInputManager=game:GetService("VirtualInputManager"),GetKey=function()return getKey("blockReset")end,
  IsCurrent=function()return _G.AutoParry==AutoParry end})
 return controls
end)()
		if _G.Config.autoParryEnabled == true then AutoParry.Start() end
		do
		local parryToggleControl = Library:CreateToggle(autoParrySection, "Enable Auto Parry", _G.Config.autoParryEnabled, function(state)
			_G.Config.autoParryEnabled = state
			SaveConfig()
			if state then
				_G.AutoParry.Start()
			else
				_G.AutoParry.Stop()
			end
		end)
			table.insert(Library.RuntimeConnections, UserInputService.InputBegan:Connect(function(input, processed)
				if _G.TheBestBuildingUI or _G.TheBestCapturingKeybind
]====]},
{At=824571,Old=[====[				if gameProcessed or CharacterInputService:GetFocusedTextBox() then
]====],New=[====[				if CharacterInputService:GetFocusedTextBox() or _G.TheBestCapturingKeybind or _G.TheBestBuildingUI
					or input.UserInputType ~= Enum.UserInputType.Keyboard or input.KeyCode == Enum.KeyCode.Unknown then
]====]},
{At=965451,Old=[====[				if processed or not active or game:GetService("UserInputService"):GetFocusedTextBox() then return end
]====],New=[====[				if not active or _G.TheBestCapturingKeybind or _G.TheBestBuildingUI or game:GetService("UserInputService"):GetFocusedTextBox()
					or input.UserInputType ~= Enum.UserInputType.Keyboard or input.KeyCode == Enum.KeyCode.Unknown then return end
]====]},
{At=1260487,OldBytes=449,Prefix=[====[					selectTarget = "Select Target Bind",
					speedhack = "Spee]====],Suffix=[====[			"OpenMenu",
					"esp",
					"autoParry",
					"blockReset",
]====],New=[====[					autoCounter = "Auto Counter Bind",
					antiCounter = "Anti Counter Bind",
					selectTarget = "Select Target Bind",
					speedhack = "Speedhack Bind",
					fly = "Fly Bind",
					aimbot = "Aimbot Bind",
					standPilot = "Stand Pilot Bind",
					invisibility = "Invisibility Bind",
					classicPilot = "Classic Pilot Bind",
					tpToTrgt = "TP To Target Bind",
					tpToDioOverHeaven = "TP To Dio OH Bind",
				}
				local keybindOrder = {
					"safeZone",
					"OpenMenu",
					"esp",
					"autoParry",
					"blockReset",
					"autoCounter",
					"antiCounter",
]====]},
{At=3125805,Old=[====[						"colosseumSpawnMarkers", "unlockTimeSkip", "enableBoxModify", "autoParryEnabled", "autoBarrageEnabled", "autoParryShowRadius", "enableAntiTS",
]====],New=[====[						"colosseumSpawnMarkers", "unlockTimeSkip", "enableBoxModify", "autoParryEnabled", "autoBarrageEnabled", "autoCounterEnabled", "antiCounterEnabled", "autoParryShowRadius", "enableAntiTS",
]====]},
{At=3254451,OldBytes=1739,Prefix=[====[    and (not processed or (key=="Tab" and action=="aimbot")) the]====],Suffix=[====[get",tpToTrgt="TP To Target",tpToDioOverHeaven="TP To Dio OH"},
]====],New=[====[    then table.insert(actions,action) end
  end
  if #actions==0 then return end
  lastPress[key]=now;table.sort(actions)
  deps.Delay(.04,function()
   if stopped or not deps.Alive() or not deps.Enabled() or deps.Capturing() then return end
   local lines={}
   for _,action in ipairs(actions) do
    if deps.ActionEnabled(action) then
     local state=deps.State(action)
     local word=state==true and "ON" or (state==false and "OFF" or "Pressed")
     table.insert(lines,deps.Translate(deps.Labels[action] or action)..": "..deps.Translate(word))
    end
   end
   if #lines>0 then deps.Notify(deps.Translate("Keybinds"),table.concat(lines,"\n")) end
  end)
 end
 function runtime.Stop() stopped=true;table.clear(lastPress) end
 return runtime
end
)({Clock=os.clock,Delay=task.delay,
  Enabled=function()return _G.Config.keybindNotificationsEnabled~=false end,
  ActionEnabled=function(action)return _G.Config.keybindNotificationActions[action]~=false end,
  Focused=function()return userInput:GetFocusedTextBox()~=nil end,
  Capturing=function()return _G.TheBestCapturingKeybind==true or os.clock()-(_G.TheBestKeybindCaptureEndedAt or -math.huge)<.15 end,
  Bindings=function()return _G.Keybinds end,
  Alive=function()return _G.TheBestTools==tools and ui and ui.ScreenGui and ui.ScreenGui.Parent~=nil and not _G.TheBestBuildingUI end,
  Translate=Library.Localization.Translate,
  Labels={esp="ESP",autoParry="Auto Parry",autoCounter="Auto Counter",antiCounter="Anti Counter",aimbot="Aimbot",speedhack="Speedhack",fly="Fly",standPilot="Stand Pilot",invisibility="Invisibility",classicPilot="Classic Pilot",OpenMenu="Menu",safeZone="Safe Zone",selectTarget="Select Target",tpToTrgt="TP To Target",tpToDioOverHeaven="TP To Dio OH"},
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyCountersPatch(main)
local function applyRemainingCombatPatch(source)
 assert(#source==3302743,"TheBest parry patch: unexpected source size")
 local edits={{At=41820,Old=[====[]====],New=[====[	m1TradingEnabled = false,
	autoEscapeEnabled = false,
	m1TradingSettings = {},
	autoEscapeSettings = {},
	aimVersion = "V1",
	aimV2 = {},
	visualOptimizationEnabled = false,
	visualOptimizationSettings = {},
]====]},
{At=45974,Old=[====[]====],New=[====[	m1Trading = "Unknown",
	autoEscape = "Unknown",
]====]},
{At=63346,Old=[====[ local runtime={Build="v016.46 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.47 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=137939,OldBytes=1274,Prefix=[====[			return findTargetByName(_G.Config.input_TargetSurvName)
		end]====],Suffix=[====[th <= 0 then
					resetAimbotInput()
					return
				end
			end
]====],New=[====[			if _G.Config.aimVersion=="V2"and _G.TheBestAimV2 then return _G.TheBestAimV2.GetTarget()end
			return findTargetByName(_G.Config.input_TargetSurvName)
		end
		function targetHead(target)
			local char = getTargetCharacter(target)
			if not char then
				return nil
			end
			return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
		end
		function resetAimbotInput()
			if _G.TheBestAimV2 then _G.TheBestAimV2.Reset()end
			holdingAimbot = false
			aimbotPressedKey = nil
			aimbotCustomSession = nil
		end
		function aimAtTarget(deltaTime)
			if not _G.Config.enableAimbot or _G.Config.aimbotMode ~= "Target Lock" then
				resetAimbotInput()
				return
			end
			if not holdingAimbot and not(_G.Config.aimVersion=="V2"and _G.TheBestAimV2 and _G.TheBestAimV2.IsWindowActive())then
                if _G.TheBestAimV2 then _G.TheBestAimV2.Idle()end
                return
            end
			if aimbotCustomSession then
				local session = aimbotCustomSession
				local character = getTargetCharacter(getAimbotTarget())
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local ownCharacter = LocalPlayer.Character
				local ownHumanoid = ownCharacter and ownCharacter:FindFirstChildOfClass("Humanoid")
				if _G.Config.aimbotActivation ~= "Custom" or os.clock() >= session.ExpiresAt
					or getAimbotTarget() ~= session.Target or character ~= session.TargetCharacter
					or ownCharacter ~= session.Character or not humanoid or humanoid.Health <= 0
					or not ownHumanoid or ownHumanoid.Health <= 0 then
					resetAimbotInput()
					return
				end
			end
			if _G.Config.aimVersion=="V2"and _G.TheBestAimV2 then _G.TheBestAimV2.Aim(getAimbotTarget(),deltaTime,holdingAimbot);return end
]====]},
{At=215299,OldBytes=3560,Prefix=[====[   local field=({esp="mhud",autoParry="autoParryEnabled",autoCou]====],Suffix="\n"..[====[
			end
			if cam then
				Camera = cam
			end
			aimAtTarget()
]====],New=[====[   local field=({esp="mhud",autoParry="autoParryEnabled",autoCounter="autoCounterEnabled",antiCounter="antiCounterEnabled",m1Trading="m1TradingEnabled",autoEscape="autoEscapeEnabled",invisibility="invisibilityEnabled",classicPilot="classicPilotEnabled"})[action]
   if field then return _G.Config[field]==true end
  end
  _G.TheBestGetBindState=ownedBindState
		addFunctionConnection(UserInputService.InputBegan:Connect(function(input, gp)
			if UserInputService:GetFocusedTextBox() or _G.TheBestCapturingKeybind or _G.TheBestBuildingUI
				or input.UserInputType ~= Enum.UserInputType.Keyboard or input.KeyCode == Enum.KeyCode.Unknown then return end
			if input.KeyCode == getKey("aimbot") then
				if _G.Config.enableAimbot and aimbotPressedKey == nil then
					aimbotPressedKey = input.KeyCode
					if _G.Config.aimbotActivation == "Toggle" then
						holdingAimbot = not holdingAimbot
					elseif _G.Config.aimbotActivation == "Custom" then
						local target = getAimbotTarget()
						local character = getTargetCharacter(target)
						local humanoid = character and character:FindFirstChildOfClass("Humanoid")
						if not targetHead(target) or not humanoid or humanoid.Health <= 0 then
							resetAimbotInput()
							return
						end
						local duration = tonumber(_G.Config.aimbotDuration)
						if not duration or duration ~= duration or duration <= 0 or duration == math.huge then
							duration = 2
						end
						if _G.Config.aimVersion=="V2"and _G.TheBestAimV2 then _G.TheBestAimV2.PinTarget(target)end
						aimbotCustomSession = {
							ExpiresAt = os.clock() + duration,
							Target = target,
							TargetCharacter = character,
							Character = LocalPlayer.Character,
						}
						holdingAimbot = true
					else
						holdingAimbot = true
					end
				end
				return
			end
			if input.KeyCode == getKey("selectTarget") then
				local selectedTarget = findTargetInCircle()
				if selectedTarget then
					setLockedTarget(selectedTarget)
					SaveConfig()
				end
			elseif input.KeyCode == getKey("speedhack") then
				speedhackState.Begin(input.KeyCode, false)
			elseif input.KeyCode == getKey("fly") then
				toggleFly()
			elseif input.KeyCode == getKey("standPilot") and (standPilotActive or _G.Config.standPilotEnabled) then
				if _G.Config.pilotMode == "Stand Only" then
					makethis()
				else
					startStandPilot()
				end
			elseif input.KeyCode == getKey("tpToTrgt") then
				tpToSelectedTarget()
			elseif input.KeyCode == getKey("tpToDioOverHeaven") then
				tpToDioOH()
			end
		end))
		addFunctionConnection(UserInputService.InputEnded:Connect(function(input)
			if input.KeyCode == aimbotPressedKey then
				aimbotPressedKey = nil
				if _G.Config.aimbotActivation == "Hold" then
					holdingAimbot = false
				end
			end
			speedhackState.End(input.KeyCode)
		end))
		addFunctionConnection(LocalPlayer.CharacterRemoving:Connect(function()
			stopSpeedhack()
			resetAimbotInput()
		end))
		addFunctionConnection(UserInputService.TextBoxFocused:Connect(function() stopSpeedhack() end))
		addFunctionConnection(UserInputService.WindowFocusReleased:Connect(function()
			stopSpeedhack()
			aimbotPressedKey = nil
			if _G.Config.aimbotActivation ~= "Toggle" then
				resetAimbotInput()
			end
		end))
		addFunctionConnection(RunService.RenderStepped:Connect(function(deltaTime)
			local cam = workspace.CurrentCamera
			local mouseLocation = UserInputService:GetMouseLocation()
			local inset = GuiService:GetGuiInset()
			if _G.q_circle then
				_G.q_circle.Position = Vector2.new(mouseLocation.X, mouseLocation.Y - inset.Y)
				_G.q_circle.Radius = _G.Config.circleRadius
				_G.q_circle.Visible = _G.Config.circle
			end
			if cam then
				Camera = cam
			end
			aimAtTarget(deltaTime)
]====]},
{At=322279,Old=[====[]====],New=[====[russian["Aim"]="Наведение"
russian["M1 Trading"]="Ответные M1"
russian["Auto Escape"]="Автоуклонение"
russian["M1 Trading Bind"]="Клавиша ответных M1"
russian["Auto Escape Bind"]="Клавиша автоуклонения"
russian["Enable M1 Trading"]="Включить ответные M1"
russian["Enable Auto Escape"]="Включить автоуклонение"
russian["M1 Trading reacts to enabled enemy animations; it is not continuous auto-clicking."]="Ответные M1 срабатывают на включённые анимации врага. Это не непрерывный автокликер."
russian["First M1 distance"]="Дальность первого M1"
russian["Follow-up M1 distance"]="Дальность продолжения M1"
russian["Reaction animation"]="Анимация для реакции"
russian["React after (sec)"]="Среагировать через (сек)"
russian["After animation ends"]="После окончания анимации"
russian["Clicks"]="Количество ударов"
russian["Time between clicks (sec)"]="Интервал между ударами (сек)"
russian["Hold each click (sec)"]="Удерживать каждый удар (сек)"
russian["Allow second escape key"]="Разрешить вторую клавишу уклонения"
russian["New reaction animation"]="Новая анимация для реакции"
russian["Save reaction animation"]="Сохранить анимацию для реакции"
russian["Delete reaction animation"]="Удалить анимацию для реакции"
russian["Reaction animation saved."]="Анимация для реакции сохранена."
russian["Reaction animation deleted."]="Анимация для реакции удалена."
russian["Assign your evade skill keys. Aim the escape direction yourself."]="Укажи клавиши навыков уклонения. Направление уклонения выбирай сам."
russian["Stand: %s | Escape preset: %s"]="Стенд: %s | Пресет уклонения: %s"
russian["Escape preset"]="Пресет уклонения"
russian["Escape skill key"]="Клавиша навыка уклонения"
russian["Second escape skill key"]="Вторая клавиша уклонения"
russian["Escape cooldown (sec)"]="Перезарядка уклонения (сек)"
russian["Second escape cooldown (sec)"]="Перезарядка второго навыка (сек)"
russian["Second key within (studs)"]="Только вторая клавиша вблизи (studs)"
russian["New escape preset"]="Создать пресет уклонения"
russian["Delete escape preset"]="Удалить пресет уклонения"
russian["Use escape preset for current stand"]="Привязать уклонение к текущему стенду"
russian["Clear escape stand assignment"]="Убрать привязку уклонения к стенду"
russian["Aim Version"]="Версия аима"
russian["Aim activation source"]="Источник активации аима"
russian["Hold key"]="По клавише"
russian["My moves"]="Мои приёмы"
russian["Hold key or my moves"]="Клавиша или мои приёмы"
russian["Always"]="Всегда"
russian["Aim target selection"]="Выбор цели аима"
russian["Closest to mouse"]="Ближайшая к курсору"
russian["Closest to me"]="Ближайшая ко мне"
russian["Aim at"]="Наводить на"
russian["Chest"]="Грудь"
russian["Head"]="Голова"
russian["Root"]="Центр персонажа"
russian["Aim smoothness"]="Плавность аима"
russian["Turn my character too"]="Поворачивать моего персонажа"
russian["Stay on one target"]="Удерживать одну цель"
russian["Aim FOV radius"]="Радиус круга аима"
russian["Show FOV circle"]="Показывать круг аима"
russian["Highlight target"]="Подсвечивать цель"
russian["Aim max distance"]="Максимальная дальность аима"
russian["Aim prediction"]="Упреждение аима"
russian["Predict vertical movement"]="Учитывать движение по высоте"
russian["Prediction ping compensation"]="Учитывать пинг в упреждении"
russian["Prediction strength"]="Сила упреждения"
russian["Base lead time (sec)"]="Базовое упреждение (сек)"
russian["Max prediction lead (studs)"]="Предел упреждения (студы)"
russian["Distance lead steps"]="Упреждение по расстоянию"
russian["Step format: distance / lead seconds / height offset."]="Формат: расстояние / упреждение в секундах / сдвиг по высоте."
russian["Projectile animation"]="Анимация снаряда"
russian["Start after (sec)"]="Начать через (сек)"
russian["Aim for (sec)"]="Наводить в течение (сек)"
russian["Projectile speed"]="Скорость снаряда"
russian["New projectile animation"]="Новая анимация снаряда"
russian["Save projectile animation"]="Сохранить анимацию снаряда"
russian["Delete projectile animation"]="Удалить анимацию снаряда"
russian["Projectile animation saved."]="Анимация снаряда сохранена."
russian["Projectile animation deleted."]="Анимация снаряда удалена."
russian["Enable Visual Optimization"]="Включить оптимизацию графики"
russian["Hide visual effects"]="Скрывать визуальные эффекты"
russian["Simplify materials and decals"]="Упростить материалы и декали"
russian["Hides particles, trails and post effects. This can hide combat cues."]="Скрывает частицы, следы и постэффекты, включая визуальные подсказки в бою."
russian["Low graphics removes part shadows, reflections and decals. Turn off to restore."]="Убирает тени деталей, отражения и декали. Выключи, чтобы восстановить."
]====]},
{At=618289,Old=[====[]====],New=[====[			m1Trading = Library:CreateFunctionTab(tab_functions, "M1 Trading"),
			autoEscape = Library:CreateFunctionTab(tab_functions, "Auto Escape"),
]====]},
{At=770494,Old=[====[]====],New=[====[sources.AimFrame=function(__TheBestAimContext)
    return function(m)
        if not __TheBestAimContext.L[5][__TheBestAimContext.L[4]]then
            return;
        end;
        local L,e,H=workspace.CurrentCamera,__TheBestAimContext.c:GetMouseLocation(),__TheBestAimContext.settings.aim and __TheBestAimContext.settings.aimShowFov and __TheBestAimContext.settings.aimTarget~="Closest to me";
        __TheBestAimContext.K.Visible=H;
        if H then
            __TheBestAimContext.K.Size=UDim2.fromOffset(__TheBestAimContext.settings.aimFov*2,__TheBestAimContext.settings.aimFov*2);
            __TheBestAimContext.K.Position=UDim2.fromOffset(e.X,e.Y);
        end;
        if __TheBestAimContext.settings.aim and __TheBestAimContext.settings.aimPredictOn then
            H=__TheBestAimContext.T();
            if H then
                local K,_=ipairs,__TheBestAimContext.runtime[68](__TheBestAimContext.w:GetPlayers());
                for w,w in K(__TheBestAimContext.runtime:ny(_))do
                    e=w~=__TheBestAimContext.i and w.Character and w.Character:FindFirstChild("HumanoidRootPart");
                    if e then
                        if(e.Position-H).Magnitude<=__TheBestAimContext.settings.aimMaxDist+20 then
                            __TheBestAimContext.j(w,e);
                        end;
                    end;
                end;
            end;
        end;
        H=__TheBestAimContext.g();
        if not H then
            if __TheBestAimContext.O[5][__TheBestAimContext.O[4]]then
                __TheBestAimContext.O[5][__TheBestAimContext.O[4]],__TheBestAimContext.S[5][__TheBestAimContext.S[4]]=false,nil;
                __TheBestAimContext.l[5][__TheBestAimContext.l[4]]();
            end;
            __TheBestAimContext.s.Color=__TheBestAimContext.y[5][__TheBestAimContext.y[4]].blue;
            __TheBestAimContext.X.Visible=false;
            __TheBestAimContext.k.Enabled=false;
            return;
        end;
        __TheBestAimContext.O[5][__TheBestAimContext.O[4]]=true;
        e=__TheBestAimContext.T();
        if not e then
            return;
        end;
        if __TheBestAimContext.settings.aimSticky then
            if not(__TheBestAimContext.M(__TheBestAimContext.S[5][__TheBestAimContext.S[4]],e))then
                __TheBestAimContext.S[5][__TheBestAimContext.S[4]]=__TheBestAimContext.x();
            end;
        else
            __TheBestAimContext.S[5][__TheBestAimContext.S[4]]=__TheBestAimContext.x();
        end;
        local u,K,T,w;
        if __TheBestAimContext.S[5][__TheBestAimContext.S[4]]then
            u,K,T,w=__TheBestAimContext.Y(__TheBestAimContext.S[5][__TheBestAimContext.S[4]]);
        else end;
        if if u then not L else not u then
            __TheBestAimContext.s.Color=__TheBestAimContext.y[5][__TheBestAimContext.y[4]].blue;
            __TheBestAimContext.X.Visible=false;
            __TheBestAimContext.k.Enabled=false;
            __TheBestAimContext.l[5][__TheBestAimContext.l[4]]();
            return;
        end;
        __TheBestAimContext.s.Color=__TheBestAimContext.y[5][__TheBestAimContext.y[4]].good;
        __TheBestAimContext.k.Adornee=__TheBestAimContext.S[5][__TheBestAimContext.S[4]].Character;
        __TheBestAimContext.k.Enabled=__TheBestAimContext.settings.aimShowTarget;
        H=L.CFrame;
        e=__TheBestAimContext.F(H,u);
        e=if e.Magnitude<0.1 then H.LookVector else e;
        local j,g=CFrame.lookAt(H.Position,H.Position+e.Unit),math.clamp(__TheBestAimContext.settings.aimSmooth,0,0.95);
        e=1-(if math.deg(math.acos(math.clamp(H.LookVector:Dot(j.LookVector),-1,1)))<4 then g*0.35 else g)^(m*60);
        L.CFrame=H:Lerp(j,math.clamp(e,0,1));
        j,H=__TheBestAimContext.i.Character and __TheBestAimContext.i.Character:FindFirstChild("HumanoidRootPart"),__TheBestAimContext.i.Character and __TheBestAimContext.i.Character:FindFirstChildOfClass("Humanoid");
        if __TheBestAimContext.settings.aimTurnChar then
            if j then
                if H then
                    if __TheBestAimContext.c.MouseBehavior~=Enum.MouseBehavior.LockCenter then
                        if __TheBestAimContext.b[5][__TheBestAimContext.b[4]]==nil then
                            __TheBestAimContext.b[5][__TheBestAimContext.b[4]]=H.AutoRotate;
                            H.AutoRotate=false;
                        end;
                        e=Vector3.new(u.X,j.Position.Y,u.Z);
                        if(e-j.Position).Magnitude>0.5 then
                            j.CFrame=CFrame.lookAt(j.Position,e);
                        end;
                    else
                        __TheBestAimContext.l[5][__TheBestAimContext.l[4]]();
                    end;
                else
                    __TheBestAimContext.l[5][__TheBestAimContext.l[4]]();
                end;
            else
                __TheBestAimContext.l[5][__TheBestAimContext.l[4]]();
            end;
        else
            __TheBestAimContext.l[5][__TheBestAimContext.l[4]]();
        end;
        e,H=L:WorldToViewportPoint(u);
        __TheBestAimContext.X.Visible=__TheBestAimContext.settings.aimShowFov and H;
        if H then
            __TheBestAimContext.X.Position=UDim2.fromOffset(e.X,e.Y);
            __TheBestAimContext.J.Text=string.format("%d st  %.2fs  %s",math.floor((K or 0)+0.5),T or 0,w and"proj"or"melee");
        end;
    end
end

sources.AimSelect=function(__TheBestAimContext)
    return function()
        local m,i=__TheBestAimContext.L(),workspace.CurrentCamera;
        if m then
            if not(i)then
                return nil;
            end;
        else
            return nil;
        end;
        local L,j,g,O,S=__TheBestAimContext.c:GetMouseLocation(),ipairs,__TheBestAimContext.runtime[68](__TheBestAimContext.o:GetPlayers()),1/0;
        for c,o in j(__TheBestAimContext.runtime:ny(g))do
            if __TheBestAimContext.K(o,m)then
                c=__TheBestAimContext.T(o);
                local u;
                if __TheBestAimContext.settings.aimTarget=="Closest to me"then
                    u=(c.Position-m).Magnitude;
                else
                    local m,K=i:WorldToViewportPoint(c.Position);
                    if K then
                        local c=(Vector2.new(m.X,m.Y)-L).Magnitude;
                        u=if c<=__TheBestAimContext.settings.aimFov then c else u;
                    else end;
                end;
                if u then
                    if u<O then
                        O,S=u,o;
                    else end;
                else end;
            else end;
        end;
        return S;
    end
end

sources.AimEligible=function(__TheBestAimContext)
    return function(u,K)
        if u then
            if u==__TheBestAimContext.m then
                return false;
            elseif not(u.Parent)then
                return false;
            end;
        else
            return false;
        end;
        if __TheBestAimContext.settings.friendNoAim then
            if __TheBestAimContext.c.has(u)then
                return false;
            end;
        end;
        local m=__TheBestAimContext.o(u);
        if not(m)then
            return false;
        end;
        local u,c=(m.Position-K).Magnitude,__TheBestAimContext.settings.aimMaxDist;
        return u<=c;
    end
end

sources.AimPart=function(__TheBestAimContext)
    return function(u)
        local o=u and u.Character;
        if not(o)then
            return nil;
        end;
        u=o:FindFirstChildOfClass("Humanoid");
        if u then
            if u.Health<=0 then
                return nil;
            elseif __TheBestAimContext.m.downed[o]then
                return nil;
            end;
        else
            return nil;
        end;
        u=o:FindFirstChild(__TheBestAimContext.L[__TheBestAimContext.settings.aimPart]or"HumanoidRootPart")or o:FindFirstChild("Torso")or o:FindFirstChild("HumanoidRootPart");
        return u,o;
    end
end

sources.AimActivation=function(__TheBestAimContext)
    return function()
        if not(__TheBestAimContext.settings.aim)then
            return false;
        end;
        local u=__TheBestAimContext.settings.aimMode;
        local m,o=__TheBestAimContext.L[5][__TheBestAimContext.L[4]]and(u=="Hold key"or u=="Hold key or my moves"),os.clock()<__TheBestAimContext.c[5][__TheBestAimContext.c[4]]and(u=="My moves"or u=="Hold key or my moves");
        return u=="Always"or m or o;
    end
end

sources.AimPredict=function(__TheBestAimContext)
    return function(u)
        local O,S=__TheBestAimContext.m(u);
        if not(O)then
            return nil;
        end;
        local m,l=__TheBestAimContext.L(O),__TheBestAimContext.c();
        if not(l)then
            return m,0,0;
        end;
        local L,c=(m-l).Magnitude,S:FindFirstChild("HumanoidRootPart")or O;
        if __TheBestAimContext.settings.aimPredictY then else
            O=__TheBestAimContext.K(u,S,c);
            m=Vector3.new(m.X,m.Y-c.Position.Y+O,m.Z);
            L=(m-l).Magnitude;
        end;
        O=__TheBestAimContext.T(u,c);
        O=if __TheBestAimContext.settings.aimPredictY then O else Vector3.new(O.X,0,O.Z);
        O=(if O.Magnitude<3 then Vector3.new(0.0,0.0,0.0)else if __TheBestAimContext.settings.aimPredictOn then O else Vector3.new(0.0,0.0,0.0))*math.max(__TheBestAimContext.settings.aimStrength,0);
        S=__TheBestAimContext.settings.aimPredictPing and __TheBestAimContext.w()*0.5 or 0;
        local function K(T,w)
            if T.Magnitude>w then
                return T.Unit*w;
            end;
            return T;
        end;
        c=os.clock()<__TheBestAimContext.i[5][__TheBestAimContext.i[4]]and __TheBestAimContext.j[5][__TheBestAimContext.j[4]]or nil;
        u=c and tonumber(c.projSpeed)or 0;
        if u and u>0 then
            c=l+Vector3.new(0,1.5,0);
            local T,w=(m-c).Magnitude/u,m;
            for i=1,5,1 do
                w=m+K(O*(T+S),math.max(L*0.36,1));
                T=(w-c).Magnitude/u;
            end;
            return w,L,T+S,true;
        end;
        l,c=__TheBestAimContext.settings.aimPredict,ipairs;
        u=0;
        for T,T in c(__TheBestAimContext.g())do
            if L>=T[1]then
                l,u=T[2],T[3];
            else end;
        end;
        c=l+S;
        S=m+K(O*c,math.min(__TheBestAimContext.settings.aimMaxLead,L*0.21));
        return S+Vector3.new(0,u,0),L,c,false;
    end
end

sources.AimDirection=function(__TheBestAimContext)
    return function(u,K)
        local T=__TheBestAimContext.m();
        if T then
            if __TheBestAimContext.L.MouseBehavior==Enum.MouseBehavior.LockCenter then
                local m=__TheBestAimContext.c(u,__TheBestAimContext.o.pilot and __TheBestAimContext.o.pilot.root.Position or T+Vector3.new(0,1.5,0),K);
                return K-m;
            end;
        end;
        return K-u.Position;
    end
end

sources.AimGround=function(__TheBestAimContext)
    return function(u,K,T)
        local w,i=T.Position.Y,__TheBestAimContext.m[u];
        if i then else
            i={y=w};
            __TheBestAimContext.m[u]=i;
        end;
        u={K,__TheBestAimContext.L};
        if __TheBestAimContext.c.Character then
            table.insert(u,__TheBestAimContext.c.Character);
        end;
        __TheBestAimContext.o.FilterDescendantsInstances=u;
        u,K=workspace:Raycast(T.Position,Vector3.new(0,-6,0),__TheBestAimContext.o),os.clock();
        if u then
            if w-u.Position.Y<=3.6 then
                i.y=w;
                i.air=nil;
                return w;
            end;
        end;
        i.air=i.air or K;
        if K-i.air>1.2 then
            i.y=w;
            return w;
        end;
        return i.y;
    end
end

sources.AimSteps=function(__TheBestAimContext)
    return function()
        local u=__TheBestAimContext.m[5][__TheBestAimContext.m[4]];
        if u==__TheBestAimContext.settings.aimSteps then
            local o=__TheBestAimContext.c[5][__TheBestAimContext.c[4]];
            return o;
        end;
        __TheBestAimContext.m[5][__TheBestAimContext.m[4]]=__TheBestAimContext.settings.aimSteps;
        __TheBestAimContext.c[5][__TheBestAimContext.c[4]]={};
        u=tostring(__TheBestAimContext.settings.aimSteps or"");
        for m in u:gmatch("[^,]+")do
            local L,o,K=m:match("^%s*([%d%.]+)%s*/%s*([%d%.]+)%s*/?%s*([%-%d%.]*)%s*$");
            L,o,K=tonumber(L),tonumber(o),tonumber(K)or 0;
            if L then
                if o then
                    table.insert(__TheBestAimContext.c[5][__TheBestAimContext.c[4]],{L,o,K});
                end;
            end;
        end;
        table.sort(__TheBestAimContext.c[5][__TheBestAimContext.c[4]],function(m,L)
            return m[1]<L[1];
        end);
        u=__TheBestAimContext.c[5][__TheBestAimContext.c[4]];
        return u;
    end
end

sources.AimOffset=function(__TheBestAimContext)
    return function(u,m,L)
        local c,o=math.abs(u:PointToObjectSpace(m).X),Vector3.new(L.X-m.X,0,L.Z-m.Z).Magnitude;
        return m+(u.Position-m)*math.clamp(o-c-1,0,1);
    end
end

 for _,name in ipairs({"m1TradingSettings","autoEscapeSettings","aimV2","visualOptimizationSettings"})do
  if type(_G.Config[name])~="table"then _G.Config[name]={}end
 end
]====]},
{At=798434,OldBytes=3345,Prefix=[====[            settings.counterDist,settings.counterAngle,settings.]====],Suffix=[====[n return api.Start()end
        api.Stop();return false
    end
]====],New=[====[            if deps.GetCounterUntil then state.counterUntil=math.max(state.counterUntil,deps.GetCounterUntil())end
            settings.counterDist,settings.counterAngle,settings.counterSharp=config.range,anti.angle,anti.sharpness
            state.pilot=deps.MovementBusy and deps.MovementBusy()or false
            state.anti.list=anti.animations;context.S.list=deps.AttackList()
        end
        local function connect(signal,callback)
            local connection=signal:Connect(callback);table.insert(current.connections,connection);return connection
        end
        local function observe(animator,track)
            if session~=current or not flag[5][1]or input:GetFocusedTextBox()then return end
            sync();if state.pilot then return end
            local now=os.clock();if current.seen[track]and now-current.seen[track]<.05 then return end
            current.seen[track]=now
            task.spawn(function()
                if session~=current then return end
                sync()
                local ok,reason=pcall(handler,animator,track)
                if not ok and deps.OnError then deps.OnError(tostring(reason))end
            end)
        end
        local function bind(object)
            if session~=current or current.bound[object]then return end
            if object:IsA("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
                if object.Parent and current.bound[object.Parent]then current.bound[object.Parent]:Disconnect();current.bound[object.Parent]=nil end
            elseif object:IsA("Humanoid")and not object:FindFirstChildOfClass("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
        end
        if settings.antiCounter then run:BindToRenderStep("TheBest_AntiCounter",Enum.RenderPriority.Camera.Value+1,function(delta)
            if session~=current then return end
            sync()
            local human=humanoid();current.humanoid=human
            if not settings.antiCounter or not world.CurrentCamera or input:GetFocusedTextBox()
                or not human or human.Health<=0 or state.pilot then pcall(cleanup,human);return end
            local ok,reason=pcall(frame,delta)
            if not ok then pcall(cleanup,human);if not current.frameWarned and deps.OnError then current.frameWarned=true;deps.OnError(tostring(reason))end end
        end)end
        connect(input.InputBegan,function(event,processed)
            if not processed and event.UserInputType==Enum.UserInputType.MouseButton1 then state.clickAt=os.clock()end
        end)
        connect(world.DescendantAdded,bind)
        for _,object in ipairs((world:FindFirstChild("Living")or world):GetDescendants())do bind(object)end
        connect(player.CharacterRemoving,function()
            api.Stop();local token=generation
            respawn=player.CharacterAdded:Connect(function()
                if respawn then respawn:Disconnect();respawn=nil end
                task.defer(function()if generation==token and not destroyed then api.Start()end end)
            end)
        end)
        return true
    end
    function api.Refresh()
        local mask=(deps.AutoEnabled()and 1 or 0)+(deps.AntiEnabled()and 2 or 0)
        if session and session.mask~=mask then api.Stop()end
        if mask~=0 then return api.Start()end
        api.Stop();return false
    end
    function api.IsTurning()return session~=nil and session.rotation[5][1]~=nil end
]====]},
{At=808718,Old=[====[]====],New=[====[        if value and _G.TheBestAimV2 and _G.TheBestAimV2.ReleaseRotation then _G.TheBestAimV2.ReleaseRotation()end
]====]},
{At=814242,OldBytes=1000,Prefix=[====[  AutoEnabled=function()return _G.Config.autoCounterEnabled==tru]====],Suffix=[====[nputService"),GetKey=function(action)return getKey(action)end})
]====],New=[====[  GetCounterUntil=function()return AutoParry._counterUntil or 0 end,
  AutoEnabled=function()return _G.Config.autoCounterEnabled==true end,AntiEnabled=function()return _G.Config.antiCounterEnabled==true end,
  AttackList=function()return _G.Config.autoParryV2.animations end,
  MovementBusy=function()return _G.Config.enableFly==true or _G.Config.standPilotEnabled==true or _G.Config.classicPilotEnabled==true end,
  PrepareCounter=function(untilTime)return AutoParry.PrepareCounter(untilTime)end,
  OnError=function(reason)warn("[TheBest Counters] "..reason)end})
 local previousCounterDestroy=AutoParry.Destroy
 AutoParry.Destroy=function()counters.Destroy();return previousCounterDestroy()end
 createCountersControls({Library=Library,RootConfig=_G.Config,Config=_G.Config.autoCounterSettings,AntiConfig=_G.Config.antiCounterSettings,Backend=counters,
  AutoSection=_G.TheBestFunctionSections.autoCounter,AntiSection=_G.TheBestFunctionSections.antiCounter,Save=SaveConfig,
  Input=game:GetService("UserInputService"),GetKey=function(action)return getKey(action)end})

 local createTradingBackend=(function()
return function(deps)
    local sources,config,escape,services=deps.Sources,deps.Config,deps.EscapeConfig,deps.Services
    local players,input,world,run=services.Players,services.UserInputService,services.Workspace,services.RunService
    local player=players.LocalPlayer
    local session,respawn,destroyed,generation=nil,nil,false,0
    local escapeReady={}
    local api={}
    local function copy(value)
        if type(value)~="table"then return value end
        local result={};for key,item in pairs(value)do result[key]=copy(item)end;return result
    end
    local function finite(value,default,min,max)
        value=tonumber(value);if not value or value~=value then value=default end
        return math.clamp(value,min,max)
    end
    if type(config.animations)~="table"then config.animations=copy(deps.Defaults.m1)end
    if type(escape.animations)~="table"then escape.animations=copy(deps.Defaults.escape)end
    for _,pair in ipairs({{config.animations,{after=false,clicks=1,every=.35,hold=.1}},{escape.animations,{second=true}}})do
        for _,entry in ipairs(pair[1])do
            for key,value in pairs({enabled=true,delay=0,distance=15,facing=false,facingAngle=60})do if entry[key]==nil then entry[key]=value end end
            for key,value in pairs(pair[2])do if entry[key]==nil then entry[key]=value end end
        end
    end
    config.range=finite(config.range,6,1,100);config.firstRange=finite(config.firstRange,9,1,100)
    if type(escape.pingAdapt)~="boolean"then escape.pingAdapt=true end
    escape.pingMul=finite(escape.pingMul,1,0,3)
    function api.EmptyPreset()return {key="None",key2="None",cd=10,cd2=10,near=0}end
    if type(escape.presets)~="table"then escape.presets={}end
    if type(escape.presets.Default)~="table"then escape.presets.Default=api.EmptyPreset()end
    if not escape.presets[escape.activePreset]then escape.activePreset="Default"end
    if type(escape.standPresets)~="table"then escape.standPresets={}end
    function api.GetStand()
        local stats=player:FindFirstChild("PlayerStats");local stand=stats and stats:FindFirstChild("Stand")
        return stand and tostring(stand.Value)or"None"
    end
    function api.ResolvedPreset()
        local name=escape.standPresets[api.GetStand()]or escape.activePreset
        return escape.presets[name]and name or"Default"
    end
    local function active(current)
        if session~=current or not current.flag[5][1]or input:GetFocusedTextBox()
            or _G.TheBestCapturingKeybind or _G.TheBestBuildingUI or deps.MovementBusy and deps.MovementBusy()then return false end
        local character=player.Character;local human=character and character:FindFirstChildOfClass("Humanoid")
        return character~=nil and human~=nil and human.Health>0
    end
    local function releaseSkill(current,key)
        local remote=current.skills[key];current.skills[key]=nil
        if remote and not input:IsKeyDown(key)then pcall(function()remote:FireServer("InputEnded",{Input=key})end)end
    end
    local function releaseM1(current)
        local remote=current.m1Remote;current.m1Remote=nil
        if remote and not input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)then
            pcall(function()remote:FireServer("HoldAttack",{Bool=false,Type="m1"})end)
        end
    end
    function api.Stop()
        generation+=1;if respawn then respawn:Disconnect();respawn=nil end
        local previous=session;session=nil;if not previous then return end
        previous.flag[5][1]=false;previous.settings.m1Trade=false;previous.settings.autoEscape=false
        for _,connection in ipairs(previous.connections)do connection:Disconnect()end
        releaseM1(previous)
        for key in pairs(previous.skills)do releaseSkill(previous,key)end
    end
    function api.Start()
        if destroyed or session then return session~=nil end
        if not(deps.TradingEnabled()or deps.EscapeEnabled())then return false end
        generation+=1
        local flag={[4]=1,[5]={[1]=true}}
        local settings={m1Trade=deps.TradingEnabled(),autoEscape=deps.EscapeEnabled(),m1Range=config.range,m1FirstRange=config.firstRange,
            pingAdapt=escape.pingAdapt,pingMul=escape.pingMul,escapePresets={},ap=false,barrage=false,autoCounter=false,antiCounter=false,
            m1Aim=false,logger=false,friendNoAp=false,lag=false,antiTS=false,aim=false,holdMoves=false}
        local state={pilotOwn={},blocks={},counterUntil=0,m1Until=0,clickAt=-math.huge,escapeReady=escapeReady,
            m1={list=config.animations},escape={list=escape.animations}}
        state.aimSwing=deps.AimAnimation
        local current={flag=flag,settings=settings,state=state,skills={},connections={},
            mask=(settings.m1Trade and 1 or 0)+(settings.autoEscape and 2 or 0),
            bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session=current
        local function pause()
            if not active(current)then return false end
            return deps.PrepareCounter(math.max(state.counterUntil,state.m1Until))
        end
        state.letGoF=pause
        state.myStand=api.GetStand
        state.presetFor=function()return escape.presets[api.ResolvedPreset()]end
        state.presetDefault=function()return escape.presets.Default end
        state.ESCAPE={}
        local function tap(key)
            if not key or key==Enum.KeyCode.Unknown or not deps.EscapeEnabled()or not active(current)or input:IsKeyDown(key)then return end
            local character=player.Character;local remote=character and character:FindFirstChild("RemoteEvent")
            if not remote or current.skills[key]then return end
            current.skills[key]=remote
            local ok,reason=pcall(function()remote:FireServer("InputBegan",{Input=key})end)
            if not ok then current.skills[key]=nil;if deps.OnError then deps.OnError(tostring(reason))end;return end
            task.wait(.05)
            if session==current then releaseSkill(current,key)end
        end
        -- The original VM1033 skip body is damaged. This explicit host adapter
        -- invokes the player's assigned evade skills without position spoofing.
        state.skip=function(_,first,second)
            if not active(current)or not deps.EscapeEnabled()then return end
            releaseM1(current);pause()
            if first then tap(first)end
            if second and second~=first then tap(second)end
        end
        local proxyRemote={}
        function proxyRemote:FireServer(action,details)
            if action~="HoldAttack"then return end
            if details.Bool then
                if not active(current)or not deps.TradingEnabled()or current.m1Remote
                    or input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)then return end
                if deps.GetCounterUntil and os.clock()<deps.GetCounterUntil()and state.m1Until<deps.GetCounterUntil()then return end
                local character=player.Character;local remote=character and character:FindFirstChild("RemoteEvent")
                if not remote then return end
                current.m1Remote=remote;remote:FireServer(action,details)
            elseif session==current then releaseM1(current)end
        end
        local playerProxy={}
        local rootOf=sources[1480]({})
        local context={L=flag,settings=settings,o=state,l=playerProxy,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),K={[4]=1,[5]={[1]=0}},
            T={mine={},others={}},i={[4]=1,[5]={}},w="",j={},S={list={}},H={list={}},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),k=sources[1479]({m=players}),F=rootOf,
            b=sources[1481]({m=rootOf,L=player,settings=settings,o=sources[1512]({m=player})}),
            J=sources[1378]({u={services.Stats,player}}),m={[24]=run},runtime=sources.Tuple}
        local handler=sources[1316](context)
        local function sync()
            local character=player.Character
            playerProxy.Character=character and {FindFirstChild=function(_,name)
                if name=="RemoteEvent"then return proxyRemote end;return character:FindFirstChild(name)
            end}or nil
            local deadline=deps.GetCounterUntil and deps.GetCounterUntil()or 0
            state.counterUntil=math.max(state.counterUntil,deadline)
            local busy=os.clock()<deadline
            settings.m1Trade=deps.TradingEnabled()and not busy
            settings.autoEscape=deps.EscapeEnabled()and not busy
            settings.m1Range,settings.m1FirstRange=config.range,config.firstRange
            settings.pingAdapt,settings.pingMul=escape.pingAdapt,escape.pingMul
            state.m1.list,state.escape.list=config.animations,escape.animations
        end
        local function connect(signal,callback)
            local connection=signal:Connect(callback);table.insert(current.connections,connection);return connection
        end
        local function observe(animator,track)
            if not active(current)then return end
            local now=os.clock();if current.seen[track]and now-current.seen[track]<.05 then return end
            current.seen[track]=now
            task.spawn(function()
                if not active(current)then return end
                sync()
                local ok,reason=pcall(handler,animator,track)
                if not ok and deps.OnError then deps.OnError(tostring(reason))end
            end)
        end
        local function bind(object)
            if session~=current or current.bound[object]then return end
            if object:IsA("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
                if object.Parent and current.bound[object.Parent]then current.bound[object.Parent]:Disconnect();current.bound[object.Parent]=nil end
            elseif object:IsA("Humanoid")and not object:FindFirstChildOfClass("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
        end
        connect(input.InputBegan,function(event,processed)
            if processed or input:GetFocusedTextBox()then return end
            if event.UserInputType==Enum.UserInputType.MouseButton1 then state.clickAt=os.clock();return end
            if event.UserInputType~=Enum.UserInputType.Keyboard then return end
            local preset=escape.presets[api.ResolvedPreset()]
            for index,field in ipairs({"key","key2"})do
                if event.KeyCode.Name==preset[field]then
                    local cd=field=="key"and preset.cd or preset.cd2
                    escapeReady[preset[field]]=math.max(escapeReady[preset[field]]or 0,os.clock()+finite(cd,10,0,600))
                end
            end
        end)
        connect(world.DescendantAdded,bind)
        connect(run.Heartbeat,function()
            if session~=current then return end
            local deadline=deps.GetCounterUntil and deps.GetCounterUntil()or 0
            if not active(current)or deadline>state.m1Until and os.clock()<deadline then releaseM1(current)end
            if not active(current)then for key in pairs(current.skills)do releaseSkill(current,key)end end
        end)
        for _,object in ipairs((world:FindFirstChild("Living")or world):GetDescendants())do bind(object)end
        connect(player.CharacterRemoving,function()
            api.Stop();local token=generation
            respawn=player.CharacterAdded:Connect(function()
                if respawn then respawn:Disconnect();respawn=nil end
                task.defer(function()if generation==token and not destroyed then api.Start()end end)
            end)
        end)
        return true
    end
    function api.Refresh()
        local mask=(deps.TradingEnabled()and 1 or 0)+(deps.EscapeEnabled()and 2 or 0)
        if session and session.mask~=mask then api.Stop()end
        if mask~=0 then return api.Start()end;api.Stop();return false
    end
    function api.Restart()api.Stop();return api.Refresh()end
    function api.Destroy()api.Stop();destroyed=true end
    return api
end

end)()
 local createTradingControls=(function()
return function(deps)
    local Library,root,config,escape,backend,save=deps.Library,deps.RootConfig,deps.Config,deps.EscapeConfig,deps.Backend,deps.Save
    local function copy(value)if type(value)~="table"then return value end;local out={};for k,v in pairs(value)do out[k]=copy(v)end;return out end
    local function advanced(section)
        local rows,expanded,button={},false,nil
        local function apply()
            local dropdown=_G.currentOpenDropdown
            if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then dropdown.close();_G.currentOpenDropdown=nil end
            for _,frame in ipairs(rows)do frame.Visible=expanded end
            button.SetText(expanded and"Hide Advanced Settings"or"Advanced Settings");Library:LayoutFunctionTabs(section.classLabel)
        end
        button=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;apply()end)
        local first=#section.elements+1
        return function()for index,frame in ipairs(section.elements)do frame.LayoutOrder=index;if index>=first then table.insert(rows,frame)end end;apply()end
    end
    local function editor(section,settings,kind)
        local current,draft,updating=1,{},false
        local inputs,toggles,labels,indexOf={},{},{},{}
        local status=Library:CreateStatusLabel(section,"")
        local function sync()
            updating=true
            draft=copy(settings.animations[current]or(kind=="m1"and{id="",name="",enabled=true,after=false,delay=0,clicks=1,every=.35,hold=.1,distance=10,facing=false,facingAngle=60}
                or{id="",name="",enabled=true,delay=0,distance=20,second=true,facing=false,facingAngle=60}))
            for key,control in pairs(inputs)do control.SetValue(tostring(draft[key]==nil and""or draft[key]))end
            for key,control in pairs(toggles)do control.SetState((key=="enabled"or key=="second")and draft[key]~=false or draft[key]==true,false)end
            updating=false
        end
        local function names()
            table.clear(labels);table.clear(indexOf)
            for index,entry in ipairs(settings.animations)do local label=index..". "..tostring(entry.name or entry.id);table.insert(labels,label);indexOf[label]=index end
        end
        names()
        local list=Library:CreateDropdown(section,"Reaction animation",labels,labels[1],false,function(value)current=indexOf[value]or 0;sync()end,true,true)
        local function text(key,label,placeholder)
            inputs[key]=Library:CreateTextInput(section,label,"",placeholder,function(value)if not updating then draft[key]=value end end)
        end
        local function toggle(key,label)
            toggles[key]=Library:CreateToggle(section,label,false,function(value)if not updating then draft[key]=value end end)
        end
        text("id","Animation ID","123456789");text("name","Animation name","Name")
        text("delay","React after (sec)","0");text("distance","Max reaction distance","15")
        if kind=="m1"then
            toggle("after","After animation ends");text("clicks","Clicks","1");text("every","Time between clicks (sec)","0.35");text("hold","Hold each click (sec)","0.1")
        else toggle("second","Allow second escape key")end
        toggle("facing","Only when facing me");text("facingAngle","Facing angle (deg)","60");toggle("enabled","Animation enabled")
        Library:CreateButton(section,"New reaction animation",function()current=0;sync();status.SetText("Enter animation settings, then save.")end)
        Library:CreateButton(section,"Save reaction animation",function()
            local entry=copy(draft)
            local id=tostring(entry.id):match("%d+");if not id then status.SetText("Enter a valid animation ID.");return end
            entry.id=id;entry.name=tostring(entry.name or"");if entry.name==""then entry.name=id end
            local fields=kind=="m1"and{delay={0,10},distance={1,100},facingAngle={0,180},clicks={1,10},every={.03,5},hold={.03,2}}
                or{delay={0,10},distance={1,100},facingAngle={0,180}}
            for key,limits in pairs(fields)do
                local number=tonumber(entry[key]);if not number or number~=number then status.SetText("Enter valid numbers.");return end
                entry[key]=math.clamp(number,limits[1],limits[2])
            end
            if kind=="m1"then entry.clicks=math.floor(entry.clicks)end
            if current==0 then table.insert(settings.animations,entry);current=#settings.animations else settings.animations[current]=entry end
            names();list.Update(labels);list.SetValue(labels[current]);save();backend.Restart();status.SetText("Reaction animation saved.")
        end)
        Library:CreateButton(section,"Delete reaction animation",function()
            if current<1 or not settings.animations[current]then return end
            table.remove(settings.animations,current);current=math.min(current,#settings.animations)
            names();list.Update(labels);if labels[current]then list.SetValue(labels[current])else current=0;sync()end
            save();backend.Restart();status.SetText("Reaction animation deleted.")
        end)
        sync()
    end
    local m1Section,escapeSection=deps.TradingSection,deps.EscapeSection
    local m1Toggle=Library:CreateToggle(m1Section,"Enable M1 Trading",root.m1TradingEnabled==true,function(value)root.m1TradingEnabled=value;save();backend.Refresh()end)
    local finishM1=advanced(m1Section)
    Library:CreateStatusLabel(m1Section,"M1 Trading reacts to enabled enemy animations; it is not continuous auto-clicking.")
    Library:CreateSlider(m1Section,"First M1 distance",config.firstRange,1,100,function(value)config.firstRange=value;save()end)
    Library:CreateSlider(m1Section,"Follow-up M1 distance",config.range,1,100,function(value)config.range=value;save()end)
    editor(m1Section,config,"m1");finishM1()
    local escapeToggle=Library:CreateToggle(escapeSection,"Enable Auto Escape",root.autoEscapeEnabled==true,function(value)root.autoEscapeEnabled=value;save();backend.Refresh()end)
    local finishEscape=advanced(escapeSection)
    Library:CreateStatusLabel(escapeSection,"Assign your evade skill keys. Aim the escape direction yourself.")
    Library:CreateToggle(escapeSection,"Ping compensation",escape.pingAdapt,function(value)escape.pingAdapt=value;save()end)
    Library:CreateSlider(escapeSection,"Ping multiplier",escape.pingMul,0,3,function(value)escape.pingMul=value;save()end)
    local keys={"None"};for _,key in ipairs(Enum.KeyCode:GetEnumItems())do if key~=Enum.KeyCode.Unknown then table.insert(keys,key.Name)end end
    table.sort(keys,function(a,b)if a==b then return false elseif a=="None"then return true elseif b=="None"then return false end;return a<b end)
    local fields,ready,syncing={},false,false
    local status=Library:CreateStatusLabel(escapeSection,"")
    local function preset()return escape.presets[escape.activePreset]end
    local function inUse()status.SetText(string.format(Library.Localization.Translate("Stand: %s | Escape preset: %s"),backend.GetStand(),backend.ResolvedPreset()))end
    local function sync()
        syncing=true;for key,control in pairs(fields)do control.SetValue(tostring(preset()[key]or(key:sub(1,2)=="cd"and 10 or key=="near"and 0 or"None")))end
        syncing=false;inUse()
    end
    local names={};local function presetNames()table.clear(names);for name in pairs(escape.presets)do table.insert(names,name)end;table.sort(names)end
    presetNames()
    local presets=Library:CreateDropdown(escapeSection,"Escape preset",names,escape.activePreset,false,function(value)
        if not escape.presets[value]then return end;escape.activePreset=value;sync();if ready then save();backend.Restart()end
    end,true,true)
    for _,field in ipairs({{"key","Escape skill key"},{"key2","Second escape skill key"}})do
        fields[field[1]]=Library:CreateDropdown(escapeSection,field[2],keys,preset()[field[1]],false,function(value)
            if syncing then return end;preset()[field[1]]=value;if ready then save();backend.Restart()end
        end,true,true)
    end
    for _,field in ipairs({{"cd","Escape cooldown (sec)",600},{"cd2","Second escape cooldown (sec)",600},{"near","Second key within (studs)",100}})do
        fields[field[1]]=Library:CreateTextInput(escapeSection,field[2],tostring(preset()[field[1]]),"0",function(value)
            if syncing then return end;local number=tonumber(value)
            if not number or number~=number then status.SetText("Enter valid numbers.");return end
            preset()[field[1]]=math.clamp(number,0,field[3]);if ready then save();backend.Restart()end
        end)
    end
    local newName=""
    Library:CreateTextInput(escapeSection,"New preset name","","Name",function(value)newName=tostring(value):match("^%s*(.-)%s*$")end)
    Library:CreateButton(escapeSection,"New escape preset",function()
        if newName==""or #newName>80 or escape.presets[newName]then status.SetText("Enter a unique preset name.");return end
        escape.presets[newName]=copy(preset());presetNames();presets.Update(names);presets.SetValue(newName)
    end)
    Library:CreateButton(escapeSection,"Delete escape preset",function()
        local name=escape.activePreset;if name=="Default"then status.SetText("The default preset cannot be deleted.");return end
        escape.presets[name]=nil;for stand,value in pairs(escape.standPresets)do if value==name then escape.standPresets[stand]=nil end end
        presetNames();presets.Update(names);presets.SetValue("Default")
    end)
    Library:CreateButton(escapeSection,"Use escape preset for current stand",function()
        local stand=backend.GetStand();if stand=="None"or stand==""then status.SetText("Current stand or style is unavailable.");return end
        escape.standPresets[stand]=escape.activePreset;save();backend.Restart();inUse()
    end)
    Library:CreateButton(escapeSection,"Clear escape stand assignment",function()escape.standPresets[backend.GetStand()]=nil;save();backend.Restart();inUse()end)
    sync();ready=true;Library.Localization.Register(inUse)
    editor(escapeSection,escape,"escape");finishEscape()
    table.insert(Library.RuntimeConnections,deps.Input.InputBegan:Connect(function(event)
        if _G.TheBestCapturingKeybind or _G.TheBestBuildingUI or deps.Input:GetFocusedTextBox()
            or event.UserInputType~=Enum.UserInputType.Keyboard then return end
        for action,control in pairs({m1Trading=m1Toggle,autoEscape=escapeToggle})do
            local key=deps.GetKey(action);if key and key~=Enum.KeyCode.Unknown and key==event.KeyCode then control.SetState(not control.GetState(),true)end
        end
    end))
    return {TradingToggle=m1Toggle,EscapeToggle=escapeToggle}
end

end)()
 local tradingDefaults=(function()
return {["m1"]={{["enabled"]=false,["after"]=false,["id"]="4095589649",["distance"]=10,["name"]="Plain M1 1/5",["clicks"]=1,["every"]=0.35,["delay"]=0,["hold"]=0.1},{["enabled"]=false,["clicks"]=2,["facingAngle"]=60,["id"]="4095590714",["distance"]=16,["name"]="Plain M1 2/5",["after"]=true,["every"]=0.1,["delay"]=0,["hold"]=0.3},{["enabled"]=false,["after"]=false,["id"]="4095591763",["distance"]=16,["name"]="Plain M1 3/5",["clicks"]=2,["every"]=0.1,["delay"]=0,["hold"]=0.3},{["enabled"]=false,["after"]=false,["id"]="4095592767",["distance"]=13,["name"]="Plain M1 4/5",["clicks"]=1,["every"]=0.35,["delay"]=0,["hold"]=0.1},{["enabled"]=true,["after"]=false,["id"]="4095593647",["distance"]=6,["name"]="Plain M1 5/5",["clicks"]=2,["every"]=0.32,["delay"]=0.47,["hold"]=0.05},{["enabled"]=false,["clicks"]=2,["facingAngle"]=60,["id"]="4211801059",["distance"]=16,["name"]="Box M1 2/5",["hold"]=0.3,["every"]=0.1,["delay"]=0,["after"]=false},{["enabled"]=true,["clicks"]=2,["facingAngle"]=60,["id"]="4133367942",["distance"]=6,["name"]="Pluck M1 5/5",["after"]=false,["every"]=0.32,["delay"]=0.47,["hold"]=0.05},{["enabled"]=true,["clicks"]=2,["facingAngle"]=60,["id"]="4211802698",["distance"]=6,["name"]="Box M1 5/5",["after"]=false,["every"]=0.32,["delay"]=0.47,["hold"]=0.05}},["escape"]={{["enabled"]=true,["name"]="TW_RoadRoller",["facingAngle"]=80,["id"]="6043588366",["distance"]=20,["delay"]=0},{["enabled"]=true,["name"]="GE_TreeSummon",["facingAngle"]=80,["id"]="6780982308",["distance"]=7,["delay"]=0,["second"]=false},{["enabled"]=true,["name"]="KickBarrage",["facing"]=true,["id"]="5227552992",["distance"]=8,["delay"]=0,["facingAngle"]=80},{["enabled"]=true,["name"]="JonathanHamon_ScarletOverdrive",["facing"]=true,["id"]="12020154554",["distance"]=15,["delay"]=0,["facingAngle"]=80},{["enabled"]=true,["name"]="JonathanHamon_BarrageStart",["facing"]=true,["id"]="12020161283",["distance"]=14,["delay"]=0,["facingAngle"]=80},{["enabled"]=true,["name"]="JonathanHamon_LuckPluck",["facing"]=true,["id"]="12020158219",["distance"]=14,["delay"]=0,["facingAngle"]=80},{["enabled"]=true,["name"]="Anubis_CursedBlade",["facing"]=false,["id"]="6701277902",["distance"]=10,["delay"]=0,["facingAngle"]=80},{["enabled"]=true,["name"]="Pluck_MortalShash",["facing"]=true,["id"]="10443020851",["distance"]=30,["delay"]=0.1,["facingAngle"]=80},{["enabled"]=true,["name"]="KickBarrage3",["facing"]=true,["id"]="6048575522",["distance"]=20,["delay"]=0.1,["facingAngle"]=80},{["enabled"]=true,["name"]="SM_DinoDash",["facingAngle"]=60,["id"]="13819646949",["distance"]=30,["delay"]=0.1,["second"]=true},{["enabled"]=true,["name"]="SP_Inhale",["facingAngle"]=60,["id"]="4222451716",["distance"]=20,["delay"]=0,["second"]=true},{["enabled"]=true,["name"]="Revolver",["facingAngle"]=60,["id"]="5232933086",["distance"]=40,["delay"]=0,["second"]=false},{["enabled"]=true,["name"]="RHCP_PinkySlash",["facingAngle"]=60,["id"]="6780937804",["distance"]=13,["delay"]=0,["second"]=true},{["enabled"]=true,["name"]="RHCP_ElectricFlash",["facingAngle"]=60,["id"]="6780927892",["distance"]=16,["delay"]=0,["second"]=true},{["enabled"]=true,["name"]="S&W_ShowelBarrage",["facingAngle"]=60,["id"]="12292885889",["distance"]=10,["delay"]=0,["second"]=true},{["enabled"]=true,["name"]="KCR_DimensionSlash",["facingAngle"]=60,["id"]="4681476881",["distance"]=40,["delay"]=0.3,["second"]=true},{["enabled"]=true,["name"]="HP_DoubleVine",["facingAngle"]=80,["id"]="5100003193",["distance"]=17,["delay"]=0.8,["second"]=true},{["enabled"]=true,["facingAngle"]=90,["name"]="KQ_FirstBomb",["facing"]=true,["id"]="7189005773",["distance"]=10,["delay"]=0,["second"]=false},{["enabled"]=true,["facingAngle"]=90,["name"]="KQ_CoinBomb",["facing"]=false,["id"]="7189004232",["distance"]=15,["delay"]=0,["second"]=false},{["enabled"]=true,["name"]="Cream",["facingAngle"]=90,["id"]="4497027865",["distance"]=20,["delay"]=0,["second"]=true},{["enabled"]=true,["facingAngle"]=90,["name"]="BB",["facing"]=true,["id"]="4884445717",["distance"]=30,["delay"]=0,["second"]=true},{["enabled"]=true,["facingAngle"]=90,["name"]="CD_CrazyWall",["facing"]=true,["id"]="10726618791",["distance"]=18,["delay"]=0,["second"]=true}}}

end)()
 local trading=createTradingBackend({Sources=sources,Config=_G.Config.m1TradingSettings,EscapeConfig=_G.Config.autoEscapeSettings,Defaults=tradingDefaults,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),Workspace=game:GetService("Workspace"),RunService=game:GetService("RunService"),Stats=game:GetService("Stats")},
  TradingEnabled=function()return _G.Config.m1TradingEnabled==true end,EscapeEnabled=function()return _G.Config.autoEscapeEnabled==true end,
  GetCounterUntil=function()return AutoParry._counterUntil or 0 end,
  MovementBusy=function()return _G.Config.enableFly==true or _G.Config.standPilotEnabled==true or _G.Config.classicPilotEnabled==true end,
  PrepareCounter=function(untilTime)return AutoParry.PrepareCounter(untilTime)end,
  OnError=function(reason)warn("[TheBest Combat] "..reason)end})
 local previousTradingDestroy=AutoParry.Destroy
 AutoParry.Destroy=function()trading.Destroy();return previousTradingDestroy()end
 createTradingControls({Library=Library,RootConfig=_G.Config,Config=_G.Config.m1TradingSettings,EscapeConfig=_G.Config.autoEscapeSettings,Backend=trading,
  TradingSection=_G.TheBestFunctionSections.m1Trading,EscapeSection=_G.TheBestFunctionSections.autoEscape,Save=SaveConfig,
  Input=game:GetService("UserInputService"),GetKey=function(action)return getKey(action)end})
 local createAimBackend=(function()
return function(deps)
    local sources,config,services=deps.Sources,deps.Config,deps.Services
    local players,input,world=services.Players,services.UserInputService,services.Workspace
    local player=players.LocalPlayer
    local defaults={aimTarget="Closest to mouse",aimPart="Chest",aimSmooth=.2,aimTurnChar=false,aimSticky=false,
        aimFov=361,aimShowFov=false,aimShowTarget=false,aimMaxDist=101,aimPredictOn=false,
        aimPredictY=false,aimPredictPing=true,aimStrength=1,aimPredict=0,aimMaxLead=3,aimSteps="",aimMode="Hold key"}
    for key,value in pairs(defaults)do if type(config[key])~=type(value)then config[key]=value end end
    local function copy(value)if type(value)~="table"then return value end;local out={};for k,v in pairs(value)do out[k]=copy(v)end;return out end
    if type(config.animations)~="table"then config.animations=copy(deps.DefaultAnimations or{})end
    local function box(value)return {[4]=1,[5]={[1]=value}}end
    local enabled,target,rotating,activeFlag,projectileUntil,projectile,manual=box(true),box(nil),box(nil),box(false),box(0),box(nil),box(false)
    local state={downed={}};local pin,active,destroyed,currentTarget=nil,false,false,nil
    local rotatedHuman,gui,highlight=nil,nil,nil
    local connections,characterConnections={},{}
    local tracks=setmetatable({},{__mode="k"});local sequence=0
    local api={}
    local function ownRoot()
        local character=player.Character
        return character and character:FindFirstChild("HumanoidRootPart")
    end
    local function ownPosition()local root=ownRoot();return root and root.Position end
    local function human()
        local character=player.Character
        return character and character:FindFirstChildOfClass("Humanoid")
    end
    local function restoreRotation()
        if rotating[5][1]~=nil then
            if rotatedHuman then pcall(function()rotatedHuman.AutoRotate=rotating[5][1]end)end
            rotating[5][1]=nil
        end
        rotatedHuman=nil
    end
    api.ReleaseRotation=restoreRotation
    local circle,marker,outline,label
    if deps.ParentGui then
        gui=Instance.new("Frame");gui.Name="TheBestAimV2Overlay";gui.BackgroundTransparency=1
        gui.Size=UDim2.fromScale(1,1);gui.Parent=deps.ParentGui
        circle=Instance.new("Frame");circle.Name="FOV";circle.BackgroundTransparency=1;circle.AnchorPoint=Vector2.new(.5,.5);circle.Visible=false;circle.Parent=gui
        local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(1,0);corner.Parent=circle
        outline=Instance.new("UIStroke");outline.Thickness=1;outline.Color=Color3.fromRGB(90,145,255);outline.Parent=circle
        marker=Instance.new("Frame");marker.Name="Target";marker.BackgroundColor3=Color3.fromRGB(95,235,150);marker.BorderSizePixel=0
        marker.Size=UDim2.fromOffset(5,5);marker.AnchorPoint=Vector2.new(.5,.5);marker.Visible=false;marker.Parent=gui
        label=Instance.new("TextLabel");label.BackgroundTransparency=1;label.Position=UDim2.fromOffset(8,-9);label.Size=UDim2.fromOffset(170,20)
        label.TextSize=12;label.TextColor3=Color3.fromRGB(240,240,240);label.TextXAlignment=Enum.TextXAlignment.Left;label.Text="";label.Parent=marker
        highlight=Instance.new("Highlight");highlight.Name="TheBestAimV2Target";highlight.FillTransparency=.8;highlight.OutlineTransparency=0
        highlight.FillColor=Color3.fromRGB(95,235,150);highlight.OutlineColor=highlight.FillColor;highlight.Enabled=false;highlight.Parent=world
    else
        circle,marker,outline,label,highlight={Visible=false},{Visible=false},{},{},{Enabled=false}
    end
    local part=sources.AimPart({m=state,L={Head="Head",Chest="UpperTorso",Root="HumanoidRootPart"},settings=config})
    local eligible=sources.AimEligible({m=player,settings=config,c={has=function(targetPlayer)return deps.IsFriend and deps.IsFriend(targetPlayer)or false end},o=part})
    local select=sources.AimSelect({L=ownPosition,c=input,o=players,K=eligible,T=part,settings=config,runtime=sources.Tuple})
    local rayParams=RaycastParams.new();rayParams.FilterType=Enum.RaycastFilterType.Exclude
    local ground=sources.AimGround({m=setmetatable({},{__mode="k"}),L=world:FindFirstChild("IgnoreInstances")or world.Terrain,c=player,o=rayParams})
    local leadSteps=sources.AimSteps({m=box(nil),c=box({}),settings=config})
    local ping=function()
        local ok,value=pcall(function()return player:GetNetworkPing()end)
        return ok and math.max(0,tonumber(value)or 0)or 0
    end
    local predict=sources.AimPredict({m=part,L=function(body)return body.Position end,c=ownPosition,settings=config,
        K=ground,T=function(_,root)return root.AssemblyLinearVelocity or Vector3.zero end,w=ping,i=projectileUntil,j=projectile,g=leadSteps})
    local direction=sources.AimDirection({m=ownPosition,L=input,c=sources.AimOffset({}),o=state})
    local activation=sources.AimActivation({settings=config,L=manual,c=projectileUntil})
    local autoActivation=sources.AimActivation({settings=config,L=box(false),c=projectileUntil})
    local frame=sources.AimFrame({L=enabled,c=input,settings=config,K=circle,T=ownPosition,runtime=sources.Tuple,w=players,i=player,
        j=function()end,g=activation,O=activeFlag,S=target,l=box(restoreRotation),s=outline,
        y=box({blue=Color3.fromRGB(90,145,255),good=Color3.fromRGB(95,235,150)}),X=marker,k=highlight,M=eligible,
        x=function()return currentTarget end,Y=predict,F=direction,b=rotating,J=label})
    function api.GetTarget()
        if destroyed or not deps.Enabled()then return nil end
        local position=ownPosition();if not position then return nil end
        if pin then return eligible(pin,position)and pin or nil end
        if config.aimSticky and active and eligible(target[5][1],position)then return target[5][1]end
        return select()
    end
    function api.PinTarget(value)pin=value;target[5][1]=value end
    function api.IsWindowActive()
        config.aim=not destroyed and deps.Enabled()
        return config.aim and autoActivation()
    end
    function api.ObserveAnimation(id,track)
        if destroyed or not deps.Enabled()then return end
        if track and tracks[track]and os.clock()-tracks[track]<.05 then return end
        if track then tracks[track]=os.clock()end
        id=tostring(id):match("%d+")
        for _,entry in ipairs(config.animations)do
            if entry.enabled~=false and tostring(entry.id):match("%d+")==id then
                local token=sequence
                task.delay(math.clamp(tonumber(entry.delay)or 0,0,10),function()
                    if destroyed or token~=sequence or not deps.Enabled()then return end
                    projectile[5][1]=entry
                    projectileUntil[5][1]=math.max(projectileUntil[5][1],os.clock()+math.clamp(tonumber(entry.lockTime)or 1,.05,30))
                end)
                return
            end
        end
    end
    local function disconnect(list)for _,connection in ipairs(list)do connection:Disconnect()end;table.clear(list)end
    local function bindCharacter(character)
        disconnect(characterConnections);sequence+=1;projectileUntil[5][1]=0;projectile[5][1]=nil
        local bound=setmetatable({},{__mode="k"})
        local function bind(object)
            if object:IsA("Animator")and not bound[object]then
                bound[object]=true;table.insert(characterConnections,object.AnimationPlayed:Connect(function(track)
                    api.ObserveAnimation(track.Animation and track.Animation.AnimationId or"",track)
                end))
            end
        end
        if character then
            for _,object in ipairs(character:GetDescendants())do bind(object)end
            table.insert(characterConnections,character.DescendantAdded:Connect(bind))
        end
    end
    function api.Reset()
        active=false;manual[5][1]=false;currentTarget=nil;pin=nil;target[5][1]=nil;activeFlag[5][1]=false
        sequence+=1;projectileUntil[5][1]=0;projectile[5][1]=nil
        restoreRotation();circle.Visible=false;marker.Visible=false;highlight.Enabled=false;highlight.Adornee=nil
    end
    function api.Idle()
        active=false;manual[5][1]=false;currentTarget=nil;pin=nil;target[5][1]=nil;activeFlag[5][1]=false
        restoreRotation();marker.Visible=false;highlight.Enabled=false;highlight.Adornee=nil
        outline.Color=Color3.fromRGB(90,145,255)
        local camera=world.CurrentCamera
        circle.Visible=not destroyed and deps.Enabled()and camera~=nil and config.aimShowFov and config.aimTarget~="Closest to me"
        if circle.Visible then local mouse=input:GetMouseLocation();circle.Size=UDim2.fromOffset(config.aimFov*2,config.aimFov*2);circle.Position=UDim2.fromOffset(mouse.X,mouse.Y)end
    end
    function api.Aim(value,delta,manualHolding)
        local h=human()
        if destroyed or not deps.Enabled()or not world.CurrentCamera or not h or h.Health<=0 or input:GetFocusedTextBox()
            or deps.MovementBusy and deps.MovementBusy()then api.Reset();return false end
        if rotatedHuman and rotatedHuman~=h then restoreRotation()end
        rotatedHuman=h;currentTarget=value;config.aim=true;manual[5][1]=manualHolding~=false;active=activation()
        local turn=config.aimTurnChar
        if deps.IsRotationBusy and deps.IsRotationBusy()then config.aimTurnChar=false end
        local ok,reason=pcall(frame,math.clamp(tonumber(delta)or 1/60,.001,.1))
        config.aimTurnChar=turn
        if not ok then api.Reset();if deps.OnError then deps.OnError(tostring(reason))end;return false end
        return target[5][1]~=nil
    end
    function api.Destroy()
        api.Reset();destroyed=true;enabled[5][1]=false;disconnect(connections);disconnect(characterConnections)
        if gui then gui:Destroy();highlight:Destroy()end
    end
    bindCharacter(player.Character)
    table.insert(connections,player.CharacterRemoving:Connect(function()api.Reset();disconnect(characterConnections)end))
    table.insert(connections,player.CharacterAdded:Connect(function(character)api.Reset();bindCharacter(character)end))
    return api
end

end)()
 local createAimControls=(function()
return function(deps)
    local Library,section,root,config,backend=deps.Library,deps.Section,deps.RootConfig,deps.Config,deps.Backend
    local save,ready=deps.Save,false
    root.aimVersion=root.aimVersion=="V2"and"V2"or"V1"
    local rows,expanded,button={},false,nil
    local function layout()
        local useV2=root.aimVersion=="V2"
        for _,frame in ipairs(deps.V1Rows or{})do frame.Visible=not useV2 end
        for _,frame in ipairs(rows)do frame.Visible=useV2 and expanded end
        if button then button.Frame.Visible=useV2;button.SetText(expanded and"Hide Advanced Settings"or"Advanced Settings")end
        local dropdown=_G.currentOpenDropdown
        if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then dropdown.close();_G.currentOpenDropdown=nil end
        Library:LayoutFunctionTabs(section.classLabel)
    end
    Library:CreateDropdown(section,"Aim Version",{"V1","V2"},root.aimVersion,false,function(value)
        root.aimVersion=value=="V2"and"V2"or"V1"
        if ready then backend.Reset();if deps.Reset then deps.Reset()end;save()end
        layout()
    end,true,true)
    button=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;layout()end)
    -- Library button objects expose Frame; fall back to the just-created row.
    button.Frame=button.Frame or section.elements[#section.elements]
    local first=#section.elements+1
    local function changed()if ready then backend.Reset();save()end end
    local function toggle(key,label)
        Library:CreateToggle(section,label,config[key],function(value)config[key]=value;changed()end)
    end
    local function slider(key,label,min,max)
        Library:CreateSlider(section,label,config[key],min,max,function(value)config[key]=value;changed()end)
    end
    local function dropdown(key,label,values)
        Library:CreateDropdown(section,label,values,config[key],false,function(value)config[key]=value;changed()end,true,true)
    end
    local function number(key,label,min,max)
        Library:CreateTextInput(section,label,tostring(config[key]),tostring(config[key]),function(value)
            local n=tonumber((tostring(value):gsub(",",".")))
            if n and n==n and math.abs(n)<math.huge then config[key]=math.clamp(n,min,max);changed()end
        end)
    end
    dropdown("aimMode","Aim activation source",{"Hold key","My moves","Hold key or my moves","Always"})
    dropdown("aimTarget","Aim target selection",{"Closest to mouse","Closest to me"})
    dropdown("aimPart","Aim at",{"Chest","Head","Root"})
    slider("aimSmooth","Aim smoothness",0,.95)
    toggle("aimTurnChar","Turn my character too")
    toggle("aimSticky","Stay on one target")
    slider("aimFov","Aim FOV radius",10,1000)
    toggle("aimShowFov","Show FOV circle")
    toggle("aimShowTarget","Highlight target")
    slider("aimMaxDist","Aim max distance",1,1000)
    toggle("aimPredictOn","Aim prediction")
    toggle("aimPredictY","Predict vertical movement")
    toggle("aimPredictPing","Prediction ping compensation")
    slider("aimStrength","Prediction strength",0,3)
    number("aimPredict","Base lead time (sec)",0,3)
    number("aimMaxLead","Max prediction lead (studs)",0,100)
    Library:CreateTextInput(section,"Distance lead steps",config.aimSteps,"20/0.1/0, 40/0.2/0",function(value)
        config.aimSteps=tostring(value);changed()
    end)
    Library:CreateStatusLabel(section,"Step format: distance / lead seconds / height offset.")
    local selected,draft,syncing=1,{},false
    local fields,toggles,labels,indexOf={},{},{},{}
    local function copy(source)local out={};for key,value in pairs(source)do out[key]=value end;return out end
    local function names()
        table.clear(labels);table.clear(indexOf)
        for index,entry in ipairs(config.animations)do local label=index..". "..tostring(entry.name or entry.id);labels[index]=label;indexOf[label]=index end
    end
    local function sync()
        syncing=true
        draft=copy(config.animations[selected]or{id="",name="",delay=0,lockTime=1,projSpeed=0,enabled=true})
        for key,control in pairs(fields)do control.SetValue(tostring(draft[key]or""))end
        if toggles.enabled then toggles.enabled.SetState(draft.enabled~=false,false)end
        syncing=false
    end
    names()
    local selector=Library:CreateDropdown(section,"Projectile animation",labels,labels[1],false,function(value)selected=indexOf[value]or 0;sync()end,true,true)
    for _,field in ipairs({{"id","Animation ID","123456789"},{"name","Animation name","Name"},{"delay","Start after (sec)","0"},
        {"lockTime","Aim for (sec)","1"},{"projSpeed","Projectile speed","0"}})do
        local key=field[1]
        fields[key]=Library:CreateTextInput(section,field[2],"",field[3],function(value)if not syncing then draft[key]=value end end)
    end
    toggles.enabled=Library:CreateToggle(section,"Animation enabled",true,function(value)if not syncing then draft.enabled=value end end)
    local status=Library:CreateStatusLabel(section,"")
    Library:CreateButton(section,"New projectile animation",function()selected=0;sync();status.SetText("Enter animation settings, then save.")end)
    Library:CreateButton(section,"Save projectile animation",function()
        local entry=copy(draft)
        if not tostring(entry.id):match("%d+")then status.SetText("Enter a valid animation ID.");return end
        entry.id=tostring(entry.id);entry.name=tostring(entry.name or"");if entry.name==""then entry.name=entry.id end
        for key,maximum in pairs({delay=10,lockTime=30,projSpeed=10000})do
            local n=tonumber(entry[key]);if not n or n~=n or math.abs(n)==math.huge then status.SetText("Enter valid numbers.");return end
            entry[key]=math.clamp(n,key=="lockTime"and .05 or 0,maximum)
        end
        if selected==0 then table.insert(config.animations,entry);selected=#config.animations else config.animations[selected]=entry end
        names();selector.Update(labels);selector.SetValue(labels[selected]);changed();status.SetText("Projectile animation saved.")
    end)
    Library:CreateButton(section,"Delete projectile animation",function()
        if selected<1 or not config.animations[selected]then return end
        table.remove(config.animations,selected);selected=math.min(selected,#config.animations)
        names();selector.Update(labels);if labels[selected]then selector.SetValue(labels[selected])else selected=0;sync()end
        changed();status.SetText("Projectile animation deleted.")
    end)
    sync()
    for index=1,#section.elements do section.elements[index].LayoutOrder=index end
    for index=first,#section.elements do table.insert(rows,section.elements[index])end
    ready=true;layout()
    return {Apply=layout}
end

end)()
 if type(_G.TheBestAimV2Cleanup)=="function"then pcall(_G.TheBestAimV2Cleanup)end
 local aim=createAimBackend({Sources=sources,Config=_G.Config.aimV2,DefaultAnimations=(function()
return {{["enabled"]=true,["name"]="Tusk",["id"]="5303792071",["delay"]=0,["lockTime"]=1,["projSpeed"]=130},{["enabled"]=true,["name"]="Spin_DoubleThrow",["id"]="11835659609",["projSpeed"]=22,["delay"]=0.35,["lockTime"]=1},{["enabled"]=true,["name"]="Spin_BallThrow",["id"]="11835661536",["projSpeed"]=23,["delay"]=0.35,["lockTime"]=0.4},{["enabled"]=true,["name"]="Spin_TwistingPunch",["id"]="11835662089",["projSpeed"]=0,["delay"]=0.2,["lockTime"]=0.8},{["enabled"]=true,["name"]="Beatdown",["id"]="7250792726",["projSpeed"]=0,["delay"]=0.35,["lockTime"]=0.4},{["enabled"]=true,["name"]="Revolver",["id"]="5232933086",["delay"]=0.2,["lockTime"]=0.6,["projSpeed"]=294},{["enabled"]=true,["name"]="Spin_StellBallFloor",["id"]="11835655817",["projSpeed"]=53,["lockTime"]=0.35,["delay"]=0.3},{["enabled"]=true,["name"]="GER",["id"]="4637718549",["lockTime"]=0.6,["delay"]=0,["projSpeed"]=300},{["enabled"]=true,["name"]="Knifes",["id"]="5248128116",["projSpeed"]=230,["lockTime"]=0.55,["delay"]=0},{["enabled"]=true,["name"]="KCR_DimensionSlash",["id"]="4681476881",["lockTime"]=1.45,["delay"]=0,["projSpeed"]=255},{["enabled"]=true,["name"]="Vamp_ObvilionOfDeath",["id"]="12733014191",["lockTime"]=1.4,["delay"]=0,["projSpeed"]=0}}

end)(),
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),Workspace=game:GetService("Workspace")},
  ParentGui=activeMainUI.ScreenGui,
  Enabled=function()return _G.Config.enableAimbot==true and _G.Config.aimVersion=="V2"end,
  MovementBusy=function()return _G.Config.enableFly==true or _G.Config.standPilotEnabled==true or _G.Config.classicPilotEnabled==true end,
  IsRotationBusy=function()return _G.Config.antiCounterEnabled==true end,OnError=function(reason)warn("[TheBest Aim] "..reason)end})
 _G.TheBestAimV2=aim
 _G.TheBestAimV2CreateControls=createAimControls
 _G.TheBestAimV2Cleanup=function()
  aim.Destroy()
  if _G.TheBestAimV2==aim then _G.TheBestAimV2=nil;_G.TheBestAimV2CreateControls=nil;_G.TheBestAimV2Cleanup=nil end
 end
 table.insert(Library.RuntimeConnections,activeMainUI.ScreenGui.Destroying:Connect(_G.TheBestAimV2Cleanup))
]====]},
{At=833682,OldBytes=1994,Prefix=[====[		local miscSection = Library:CreateFunctionTab(tab_functions, "]====],Suffix=[====[ function(v)
			_G.Config.prediction = v
			SaveConfig()
		end)
]====],New=[====[		do (function()
		local miscSection = Library:CreateFunctionTab(tab_functions, "Aim")
		local v1Rows={}
		Library:CreateToggle(miscSection, "Enable Aimbot", _G.Config.enableAimbot, function(v)
			resetAimbotInput()
			_G.Config.enableAimbot = v
			if v and _G.Config.aimbotMode == "Silent" then
				installSilentAimbot()
			elseif not v and type(uninstallSilentAimbot) == "function" then
				uninstallSilentAimbot()
			end
			SaveConfig()
		end)
		Library:CreateDropdown(miscSection, "Aimbot Mode", { "Target Lock" }, _G.Config.aimbotMode, false, function(v)
			resetAimbotInput()
			_G.Config.aimbotMode = v
			if _G.Config.enableAimbot and v == "Silent" then
				installSilentAimbot()
			elseif type(uninstallSilentAimbot) == "function" then
				uninstallSilentAimbot()
			end
			SaveConfig()
		end)
		table.insert(v1Rows,miscSection.elements[#miscSection.elements])
		do
			local customDurationInput
			Library:CreateDropdown(
				miscSection,
				"Aimbot Activation",
				{ "Hold", "Toggle", "Custom" },
				_G.Config.aimbotActivation,
				false,
				function(v)
					resetAimbotInput()
					_G.Config.aimbotActivation = (v == "Toggle" or v == "Custom") and v or "Hold"
					if customDurationInput then customDurationInput.SetVisible(_G.Config.aimbotActivation == "Custom") end
					SaveConfig()
				end,
				true
			)
			customDurationInput = Library:CreateTextInput(miscSection, "Custom Duration (Seconds)", _G.Config.aimbotDuration, "2.5", function(value)
				local duration = tonumber((tostring(value):gsub(",", ".")))
				if not duration or duration ~= duration or duration <= 0 or duration == math.huge then
					if customDurationInput then customDurationInput.SetValue(tostring(_G.Config.aimbotDuration), false) end
					return
				end
				resetAimbotInput()
				_G.Config.aimbotDuration = duration
				SaveConfig()
			end)
			if customDurationInput then customDurationInput.SetVisible(_G.Config.aimbotActivation == "Custom") end
		end
		Library:CreateSlider(miscSection, "Prediction", _G.Config.prediction, 0.01, 1.00, function(v)
			_G.Config.prediction = v
			SaveConfig()
		end)
        table.insert(v1Rows,miscSection.elements[#miscSection.elements])
        _G.TheBestAimV2CreateControls({Library=Library,Section=miscSection,RootConfig=_G.Config,Config=_G.Config.aimV2,
            Backend=_G.TheBestAimV2,Save=SaveConfig,Reset=resetAimbotInput,V1Rows=v1Rows})
        end)()end
]====]},
{At=998500,Old=[====[]====],New="\n"..[====[
         if type(_G.TheBestVisualOptimizationCleanup)=="function"then pcall(_G.TheBestVisualOptimizationCleanup)end
         local visual=(function()
return function(deps)
    local config,services,factories=deps.Config,deps.Services,deps.Factories
    local world,lighting,run=services.Workspace,services.Lighting,services.RunService
    local session,destroyed=nil,false
    local api={}
    if type(config.noEffects)~="boolean"then config.noEffects=true end
    if type(config.lowGraphics)~="boolean"then config.lowGraphics=false end
    local function eligible(object)
        return object and (object:IsDescendantOf(world)or object:IsDescendantOf(lighting))
    end
    local function equal(a,b)
        if a==b then return true end
        local kind=typeof(a)
        if kind~=typeof(b)then return false end
        if kind=="NumberRange"then return a.Min==b.Min and a.Max==b.Max end
        if kind=="NumberSequence"then
            local x,y=a.Keypoints,b.Keypoints
            if #x~=#y then return false end
            for index,point in ipairs(x)do
                local other=y[index]
                if point.Time~=other.Time or point.Value~=other.Value or point.Envelope~=other.Envelope then return false end
            end
            return true
        end
        return false
    end
    function api.Stop()
        local current=session;session=nil
        if not current then return end
        current.settings.optNoEffects,current.settings.optLowGfx=false,false
        for _,connection in ipairs(current.connections)do connection:Disconnect()end
        for _,connection in pairs(current.watches[5][1])do connection:Disconnect()end
        table.clear(current.watches[5][1])
        for object,properties in pairs(current.saved)do
            for property,record in pairs(properties)do
                pcall(function()
                    -- Restore only values still owned by this activation.
                    if equal(object[property],record.last)then object[property]=record.before end
                end)
            end
        end
        table.clear(current.saved);table.clear(current.queue);table.clear(current.pending)
    end
    function api.Start()
        if destroyed or session or not deps.Enabled()then return false end
        local flags={optNoEffects=config.noEffects,optLowGfx=config.lowGraphics}
        local current={settings=flags,connections={},saved=setmetatable({},{__mode="k"}),
            watches={[4]=1,[5]={[1]={}}},queue={},pending=setmetatable({},{__mode="k"}),head=1}
        session=current
        local function set(group,object,property,value)
            if session~=current or not deps.Enabled()or not eligible(object)
                or(group=="fx"and not flags.optNoEffects)or(group=="gfx"and not flags.optLowGfx)then return end
            local ok,reason=pcall(function()
                local previous=object[property]
                if previous==value then return end
                local properties=current.saved[object]
                if not properties then properties={};current.saved[object]=properties end
                if not properties[property]then properties[property]={before=previous}end
                object[property]=value;properties[property].last=value
            end)
            if not ok and not current.warned and deps.OnError then current.warned=true;deps.OnError(tostring(reason))end
        end
        local rawEffects=factories.Effects({m=set,L=NumberRange.new(0),c=NumberSequence.new(1),
            o=current.watches,u={[5]=flags}})
        local function effects(object)
            if session==current and flags.optNoEffects and deps.Enabled()and eligible(object)then rawEffects(object)end
        end
        local apply=factories.Apply({m=function(object)return not eligible(object)end,L=flags,c=effects,
            o=factories.Graphics({m=set})})
        local function enqueue(object)
            if session~=current or current.pending[object]or not eligible(object)then return end
            current.pending[object]=true;table.insert(current.queue,object)
        end
        local function connect(signal,callback)
            local connection=signal:Connect(callback);table.insert(current.connections,connection)
        end
        for _,root in ipairs({world,lighting})do
            connect(root.DescendantAdded,enqueue)
            for _,object in ipairs(root:GetDescendants())do enqueue(object)end
        end
        connect(run.Heartbeat,function()
            if session~=current then return end
            if not deps.Enabled()then api.Stop();return end
            local stop=math.min(#current.queue,current.head+159)
            for index=current.head,stop do
                local object=current.queue[index];current.pending[object]=nil
                if eligible(object)then
                    local ok,reason=pcall(apply,object)
                    if not ok and not current.warned and deps.OnError then current.warned=true;deps.OnError(tostring(reason))end
                end
            end
            current.head=stop+1
            if current.head>#current.queue then table.clear(current.queue);current.head=1 end
        end)
        return true
    end
    function api.Refresh()
        api.Stop()
        if deps.Enabled()then return api.Start()end
        return false
    end
    function api.Destroy()api.Stop();destroyed=true end
    function api.IsActive()return session~=nil end
    return api
end

end)()({Config=_G.Config.visualOptimizationSettings,Factories=(function()
local factories={}
factories.Graphics=function(__TheBestOptimizationContext)
    return function(u)
        if u:IsA("BasePart")then
            __TheBestOptimizationContext.m("gfx",u,"Material",Enum.Material.SmoothPlastic);
            __TheBestOptimizationContext.m("gfx",u,"Reflectance",0);
            __TheBestOptimizationContext.m("gfx",u,"CastShadow",false);
        elseif u:IsA("Decal")then
            __TheBestOptimizationContext.m("gfx",u,"Transparency",1);
        end;
    end
end

factories.Effects=function(__TheBestOptimizationContext)
    return function(K)
        if K:IsA("ParticleEmitter")then
            __TheBestOptimizationContext.m("fx",K,"Enabled",false);
            __TheBestOptimizationContext.m("fx",K,"Lifetime",__TheBestOptimizationContext.L);
        elseif K:IsA("Trail")or K:IsA("Beam")then
            __TheBestOptimizationContext.m("fx",K,"Enabled",false);
            __TheBestOptimizationContext.m("fx",K,"Transparency",__TheBestOptimizationContext.c);
        elseif K:IsA("Smoke")then
            __TheBestOptimizationContext.m("fx",K,"Enabled",false);
        elseif K:IsA("Fire")then
            __TheBestOptimizationContext.m("fx",K,"Enabled",false);
        elseif K:IsA("Sparkles")then
            __TheBestOptimizationContext.m("fx",K,"Enabled",false);
        elseif K:IsA("Explosion")then
            __TheBestOptimizationContext.m("fx",K,"Visible",false);
        elseif K:IsA("PostEffect")then
            __TheBestOptimizationContext.m("fx",K,"Enabled",false);
            __TheBestOptimizationContext.o[5][__TheBestOptimizationContext.o[4]][K]=__TheBestOptimizationContext.o[5][__TheBestOptimizationContext.o[4]][K]or K:GetPropertyChangedSignal("Enabled"):Connect(function()
                if __TheBestOptimizationContext.u[5].optNoEffects then
                    if K.Enabled then
                        K.Enabled=false;
                    end;
                end;
            end);
        end;
    end
end

factories.Apply=function(__TheBestOptimizationContext)
    return function(u)
        if __TheBestOptimizationContext.m(u)then
            return;
        end;
        if __TheBestOptimizationContext.L.optNoEffects then
            __TheBestOptimizationContext.c(u);
            if u:IsA("ParticleEmitter")then
                task.defer(__TheBestOptimizationContext.c,u);
            elseif u:IsA("Beam")then
                task.defer(__TheBestOptimizationContext.c,u);
            elseif u:IsA("Trail")then
                task.defer(__TheBestOptimizationContext.c,u);
            end;
        end;
        if __TheBestOptimizationContext.L.optLowGfx then
            __TheBestOptimizationContext.o(u);
        end;
    end
end

return factories

end)(),
          Enabled=function()return _G.Config.visualOptimizationEnabled==true end,
          Services={Workspace=game:GetService("Workspace"),Lighting=game:GetService("Lighting"),RunService=game:GetService("RunService")},
          OnError=function(reason)warn("[TheBest Optimization] "..reason)end})
         ;(function()
return function(deps)
    local Library,section,root,config,backend=deps.Library,deps.Section,deps.RootConfig,deps.Config,deps.Backend
    local ready=false
    local enabled=Library:CreateToggle(section,"Enable Visual Optimization",root.visualOptimizationEnabled==true,function(value)
        root.visualOptimizationEnabled=value
        if ready then deps.Save();backend.Refresh()end
    end)
    local rows,expanded,button={},false,nil
    local function update()
        local dropdown=_G.currentOpenDropdown
        if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then dropdown.close();_G.currentOpenDropdown=nil end
        for _,row in ipairs(rows)do row.Visible=expanded end
        button.SetText(expanded and"Hide Advanced Settings"or"Advanced Settings")
        Library:LayoutFunctionTabs(section.classLabel)
    end
    button=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;update()end)
    local first=#section.elements+1
    Library:CreateToggle(section,"Hide visual effects",config.noEffects,function(value)
        config.noEffects=value;if ready then deps.Save();backend.Refresh()end
    end)
    Library:CreateToggle(section,"Simplify materials and decals",config.lowGraphics,function(value)
        config.lowGraphics=value;if ready then deps.Save();backend.Refresh()end
    end)
    Library:CreateStatusLabel(section,"Hides particles, trails and post effects. This can hide combat cues.")
    Library:CreateStatusLabel(section,"Low graphics removes part shadows, reflections and decals. Turn off to restore.")
    for index=1,#section.elements do section.elements[index].LayoutOrder=index end
    for index=first,#section.elements do table.insert(rows,section.elements[index])end
    ready=true;update();backend.Refresh()
    return enabled
end

end)()({Library=Library,Section=section,RootConfig=_G.Config,Config=_G.Config.visualOptimizationSettings,Backend=visual,Save=SaveConfig})
         _G.TheBestVisualOptimizationCleanup=function()visual.Destroy()end
         table.insert(Library.RuntimeConnections,activeMainUI.ScreenGui.Destroying:Connect(_G.TheBestVisualOptimizationCleanup))

]====]},
{At=1301302,OldBytes=489,Prefix=[====[					selectTarget = "Select Target Bind",
					speedhack = "Spee]====],Suffix=[====[ry",
					"blockReset",
					"autoCounter",
					"antiCounter",
]====],New=[====[					m1Trading = "M1 Trading Bind",
					autoEscape = "Auto Escape Bind",
					selectTarget = "Select Target Bind",
					speedhack = "Speedhack Bind",
					fly = "Fly Bind",
					aimbot = "Aimbot Bind",
					standPilot = "Stand Pilot Bind",
					invisibility = "Invisibility Bind",
					classicPilot = "Classic Pilot Bind",
					tpToTrgt = "TP To Target Bind",
					tpToDioOverHeaven = "TP To Dio OH Bind",
				}
				local keybindOrder = {
					"safeZone",
					"OpenMenu",
					"esp",
					"autoParry",
					"blockReset",
					"autoCounter",
					"antiCounter",
					"m1Trading",
					"autoEscape",
]====]},
{At=3166660,OldBytes=3000,Prefix=[====[						"colosseumSpawnMarkers", "unlockTimeSkip", "enableBoxModif]====],Suffix=[====[estToolsCleanup", "TheBestClockCleanup", "TheBestWaterCleanup",
]====],New=[====[						"colosseumSpawnMarkers", "unlockTimeSkip", "enableBoxModify", "autoParryEnabled", "autoBarrageEnabled", "autoCounterEnabled", "antiCounterEnabled", "m1TradingEnabled", "autoEscapeEnabled", "visualOptimizationEnabled", "autoParryShowRadius", "enableAntiTS",
						"enableAimbot", "circle", "standPilotEnabled",
						"invisibilityEnabled", "classicPilotEnabled",
						"xenonItemEsp", "xenonItemNotify", "xenonItemFarm", "xenonArrowPityFarm",
						"xenonRibPityFarm", "xenonStandFarm", "xenonRibFarm", "xenonShinyFarm",
						"xenonRibShinyFarm", "xenonNpcFarm",
						"xenonAutoSell", "xenonNoFog", "xenonAlwaysNight", "xenonAlwaysDay",
						"xenonNoClip", "xenonStealMoney", "xenonHideOwnName", "xenonHideAllNames",
						"webPullEnabled", "xenonAutoArcade", "xenonAutoPrestige", "playerListIdentityEnabled",
						"xenonStandAttach", "xenonFollowStand", "xenonViewStand",
						"xenonDestroyMap", "xenonSbrAuto", "xenonSbrBarrierNoclip",
						"playerOutfitEnabled", "playerStandOutfitEnabled", "playerNpcOutfitEnabled",
						"loadingScreenBoxEnabled", "loadingScreenCameraEnabled", "skillTreeSceneEnabled",
						"skillTreeCameraEnabled", "poseEnabled", "enableFovChanger", "changeMap",
						"removeBarrage", "skyboxEnabled", "OldWaterTexture", "OldMapTextures", "oldYbaMapEnabled",
						"oldSoundsAndAnimations", "standAuraEnabled", "standAuraRgb",
					}
					for _, key in ipairs(runtimeConfigKeys) do
						if _G.Config[key] ~= nil then
							_G.Config[key] = false
						end
					end
					_G.Config.xenonSpawnpoint = false
					_G.Config.xenonSpawnpointName = false
					_G.Config.Finisher = "None"
					if _G.Config.Finisher2 ~= nil then
						_G.Config.Finisher2 = "None"
					end

					if type(_G.TheBestInvisibilitySetEnabled) == "function" then
						pcall(_G.TheBestInvisibilitySetEnabled, false, false, false)
					end
					if type(_G.TheBestClassicPilotSetEnabled) == "function" then
						pcall(_G.TheBestClassicPilotSetEnabled, false, false, false)
					end
					-- Destroy GUI deliberately preserves TP/Fly bypass state and the shared namecall dispatcher.

					local cleanupNames = {
						"TheBestGoldaFinisherCleanup", "TheBestHomelanderFinisherCleanup",
						"TheBestSpectateCleanup", "TheBestLoadingScreenBoxCleanup",
						"TheBestSkillTreeSceneCleanup", "TheBestFovCleanup", "TheBestOldYbaMapCleanup",
						"TheBestOldMapTexturesCleanup", "TheBestOldPoseCleanup", "TheBestNpcOutfitCleanup",
						"TheBestPlayerOutfitCleanup", "TheBestCharacterToolsCleanup",
						"TheBestColosseumMarkersCleanup", "TheBestAutoParryRadiusCleanup", "TheBestAutoPlayerCleanup", "TheBestMiscTeleportCleanup", "TheBestHitboxManagerCleanup",
						"TheBestVantaSafeZoneCleanup", "TheBestAvatarCatalogCleanup", "TheBestSkyboxCleanup",
						"TheBestAllEmotesCleanup", "TheBestCoordinatesCleanup", "TheBestWebPullCleanup", "TheBestSkinAuraCleanup",
						"TheBestPlayerListIdentityCleanup", "TheBestCapturedHUDCleanup", "TheBestXenonIntegrationCleanup", "TheBestOptimizationCleanup", "TheBestVisualOptimizationCleanup", "TheBestAimV2Cleanup", "TheBestToolsCleanup", "TheBestClockCleanup", "TheBestWaterCleanup",
]====]},
{At=3296734,OldBytes=352,Prefix=[====[  Labels={esp="ESP",autoParry="Auto Parry",autoCounter="Auto Cou]====],Suffix=[====[get",tpToTrgt="TP To Target",tpToDioOverHeaven="TP To Dio OH"},
]====],New=[====[  Labels={esp="ESP",autoParry="Auto Parry",autoCounter="Auto Counter",antiCounter="Anti Counter",m1Trading="M1 Trading",autoEscape="Auto Escape",aimbot="Aimbot",speedhack="Speedhack",fly="Fly",standPilot="Stand Pilot",invisibility="Invisibility",classicPilot="Classic Pilot",OpenMenu="Menu",safeZone="Safe Zone",selectTarget="Select Target",tpToTrgt="TP To Target",tpToDioOverHeaven="TP To Dio OH"},
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyRemainingCombatPatch(main)
local function applyCombatPriorityPatch(source)
 assert(#source==3383344,"TheBest parry patch: unexpected source size")
 local edits={{At=63604,Old=[====[ local runtime={Build="v016.47 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.48 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=792082,Old=[====[ function AutoParry.PrepareCounter(untilTime)
]====],New=[====[ function AutoParry.PrepareCounter(untilTime,kind)
  if kind~="m1"then AutoParry._counterPriorityUntil=math.max(AutoParry._counterPriorityUntil or 0,tonumber(untilTime)or os.clock())end
]====]},
{At=835305,Old=[====[  GetCounterUntil=function()return AutoParry._counterUntil or 0 end,
]====],New=[====[  GetCounterUntil=function()return AutoParry._counterPriorityUntil or 0 end,
]====]},
{At=841310,OldBytes=6278,Prefix=[====[        local function pause()
            if not active(current]====],Suffix=[====[tate.m1Until and os.clock()<deadline then releaseM1(current)end
]====],New=[====[        local function pause(kind)
            if not active(current)then return false end
            return deps.PrepareCounter(math.max(state.counterUntil,state.m1Until),kind or"m1")
        end
        state.letGoF=pause
        state.myStand=api.GetStand
        state.presetFor=function()return escape.presets[api.ResolvedPreset()]end
        state.presetDefault=function()return escape.presets.Default end
        state.ESCAPE={}
        local function tap(key)
            if not key or key==Enum.KeyCode.Unknown or not deps.EscapeEnabled()or not active(current)or input:IsKeyDown(key)then return end
            local character=player.Character;local remote=character and character:FindFirstChild("RemoteEvent")
            if not remote or current.skills[key]then return end
            current.skills[key]=remote
            local ok,reason=pcall(function()remote:FireServer("InputBegan",{Input=key})end)
            if not ok then current.skills[key]=nil;if deps.OnError then deps.OnError(tostring(reason))end;return end
            task.wait(.05)
            if session==current then releaseSkill(current,key)end
        end
        -- The original VM1033 skip body is damaged. This explicit host adapter
        -- invokes the player's assigned evade skills without position spoofing.
        state.skip=function(_,first,second)
            if not active(current)or not deps.EscapeEnabled()then return end
            releaseM1(current);pause("escape")
            if first then tap(first)end
            if second and second~=first then tap(second)end
        end
        local proxyRemote={}
        function proxyRemote:FireServer(action,details)
            if action~="HoldAttack"then return end
            if details.Bool then
                if not active(current)or not deps.TradingEnabled()or current.m1Remote
                    or input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)then return end
                if deps.GetPriorityUntil and os.clock()<deps.GetPriorityUntil()or not deps.GetPriorityUntil and deps.GetCounterUntil and os.clock()<deps.GetCounterUntil()and state.m1Until<deps.GetCounterUntil()then return end
                local character=player.Character;local remote=character and character:FindFirstChild("RemoteEvent")
                if not remote then return end
                current.m1Remote=remote;remote:FireServer(action,details)
            elseif session==current then releaseM1(current)end
        end
        local playerProxy={}
        local rootOf=sources[1480]({})
        local context={L=flag,settings=settings,o=state,l=playerProxy,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),K={[4]=1,[5]={[1]=0}},
            T={mine={},others={}},i={[4]=1,[5]={}},w="",j={},S={list={}},H={list={}},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),k=sources[1479]({m=players}),F=rootOf,
            b=sources[1481]({m=rootOf,L=player,settings=settings,o=sources[1512]({m=player})}),
            J=sources[1378]({u={services.Stats,player}}),m={[24]=run},runtime=sources.Tuple}
        local handler=sources[1316](context)
        local function sync()
            local character=player.Character
            playerProxy.Character=character and {FindFirstChild=function(_,name)
                if name=="RemoteEvent"then return proxyRemote end;return character:FindFirstChild(name)
            end}or nil
            local deadline=deps.GetCounterUntil and deps.GetCounterUntil()or 0
            state.counterUntil=math.max(state.counterUntil,deadline)
            local busy=deps.GetPriorityUntil and os.clock()<deps.GetPriorityUntil()or not deps.GetPriorityUntil and os.clock()<deadline and deadline>state.m1Until
            settings.m1Trade=deps.TradingEnabled()and not busy
            settings.autoEscape=deps.EscapeEnabled()and not busy
            settings.m1Range,settings.m1FirstRange=config.range,config.firstRange
            settings.pingAdapt,settings.pingMul=escape.pingAdapt,escape.pingMul
            state.m1.list,state.escape.list=config.animations,escape.animations
        end
        local function connect(signal,callback)
            local connection=signal:Connect(callback);table.insert(current.connections,connection);return connection
        end
        local function observe(animator,track)
            if not active(current)then return end
            local now=os.clock();if current.seen[track]and now-current.seen[track]<.05 then return end
            current.seen[track]=now
            task.spawn(function()
                if not active(current)then return end
                sync()
                local ok,reason=pcall(handler,animator,track)
                if not ok and deps.OnError then deps.OnError(tostring(reason))end
            end)
        end
        local function bind(object)
            if session~=current or current.bound[object]then return end
            if object:IsA("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
                if object.Parent and current.bound[object.Parent]then current.bound[object.Parent]:Disconnect();current.bound[object.Parent]=nil end
            elseif object:IsA("Humanoid")and not object:FindFirstChildOfClass("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
        end
        connect(input.InputBegan,function(event,processed)
            if processed or input:GetFocusedTextBox()then return end
            if event.UserInputType==Enum.UserInputType.MouseButton1 then state.clickAt=os.clock();return end
            if event.UserInputType~=Enum.UserInputType.Keyboard then return end
            local preset=escape.presets[api.ResolvedPreset()]
            for index,field in ipairs({"key","key2"})do
                if event.KeyCode.Name==preset[field]then
                    local cd=field=="key"and preset.cd or preset.cd2
                    escapeReady[preset[field]]=math.max(escapeReady[preset[field]]or 0,os.clock()+finite(cd,10,0,600))
                end
            end
        end)
        connect(world.DescendantAdded,bind)
        connect(run.Heartbeat,function()
            if session~=current then return end
            local deadline=deps.GetCounterUntil and deps.GetCounterUntil()or 0
            if not active(current)or deps.GetPriorityUntil and os.clock()<deps.GetPriorityUntil()or not deps.GetPriorityUntil and deadline>state.m1Until and os.clock()<deadline then releaseM1(current)end
]====]},
{At=864263,Old=[====[  MovementBusy=function()return _G.Config.enableFly==true or _G.Config.standPilotEnabled==true or _G.Config.classicPilotEnabled==true end,
  PrepareCounter=function(untilTime)return AutoParry.PrepareCounter(untilTime)end,
]====],New=[====[  GetPriorityUntil=function()return AutoParry._counterPriorityUntil or 0 end,
  MovementBusy=function()return _G.Config.enableFly==true or _G.Config.standPilotEnabled==true or _G.Config.classicPilotEnabled==true end,
  PrepareCounter=function(untilTime,kind)return AutoParry.PrepareCounter(untilTime,kind)end,
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyCombatPriorityPatch(main)
local function applySimpleControlsPatch(source)
 assert(#source==3383910,"TheBest parry patch: unexpected source size")
 local edits={{At=63604,Old=[====[ local runtime={Build="v016.48 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.49 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=138197,OldBytes=806,Prefix=[====[			if _G.Config.aimVersion=="V2"and _G.TheBestAimV2 then return ]====],Suffix=[====[2"and _G.TheBestAimV2 and _G.TheBestAimV2.IsWindowActive())then
]====],New=[====[			return findTargetByName(_G.Config.input_TargetSurvName)
		end
		function targetHead(target)
			local char = getTargetCharacter(target)
			if not char then
				return nil
			end
			return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
		end
		function resetAimbotInput()
			if _G.TheBestAimV2 then _G.TheBestAimV2.Reset()end
			holdingAimbot = false
			aimbotPressedKey = nil
			aimbotCustomSession = nil
		end
		function aimAtTarget(deltaTime)
			if not _G.Config.enableAimbot or _G.Config.aimbotMode ~= "Target Lock" then
				resetAimbotInput()
				return
			end
			if not holdingAimbot then
]====]},
{At=329526,Old=[====[]====],New=[====[russian["Ready timings are used automatically."]="Готовые тайминги применяются автоматически."
russian["Adjust for ping automatically"]="Автоматически учитывать пинг"
russian["Only block attacks facing me"]="Блокировать только атаки в мою сторону"
russian["Uses your barrage when the enemy starts one."]="Включает твой барраж в ответ на барраж врага."
russian["Your barrage key"]="Твоя клавиша барража"
russian["Barrage distance"]="Дальность автобарража"
russian["Barrage duration (seconds)"]="Длительность барража (секунды)"
russian["Set the same key as your barrage in the game."]="Укажи ту же клавишу, что стоит у барража в игре."
russian["Choose your counter skill in Advanced Settings once."]="Один раз укажи свой контрприём в дополнительных настройках."
russian["Configure counter for"]="Настроить контрприём для"
russian["Stand"]="Стенд"
russian["Style"]="Стиль"
russian["Your counter key"]="Твоя клавиша контрприёма"
russian["Extra counter 2 key (optional)"]="Доп. контрприём 2 (необязательно)"
russian["Extra counter 3 key (optional)"]="Доп. контрприём 3 (необязательно)"
russian["Counter 1 cooldown (seconds)"]="Перезарядка контрприёма 1 (секунды)"
russian["Counter 2 cooldown (seconds)"]="Перезарядка контрприёма 2 (секунды)"
russian["Counter 3 cooldown (seconds)"]="Перезарядка контрприёма 3 (секунды)"
russian["Cooldown means the skill recharge time in seconds."]="Перезарядка — сколько секунд приём восстанавливается после применения."
russian["Turns you away from an enemy counter, then restores control."]="Отворачивает от контрприёма врага и возвращает управление."
russian["Only during my attack"]="Только во время моей атаки"
russian["Ready counter animations and turn timings are used."]="Используются готовые реакции и время разворота."
russian["Answers known enemy moves with normal attacks."]="Отвечает обычными ударами на известные приёмы врага."
russian["First hit distance"]="Дальность первого удара"
russian["Following hits distance"]="Дальность следующих ударов"
russian["Your saved attack responses remain unchanged."]="Твои сохранённые реакции на атаки не меняются."
russian["Choose an escape skill below once; aim its direction yourself."]="Один раз укажи навык ухода в настройках; направление выбираешь ты."
russian["Your escape skill key"]="Твоя клавиша навыка ухода"
russian["Escape cooldown (seconds)"]="Перезарядка ухода (секунды)"
russian["Second escape key (optional)"]="Второй навык ухода (необязательно)"
russian["Second escape cooldown (seconds)"]="Перезарядка второго навыка (секунды)"
russian["Example: Time Skip on X, recharge 10 seconds: choose X and 10."]="Пример: Time Skip на X, перезарядка 10 секунд — укажи X и 10."
russian["None means no skill is assigned. Automatic direction is not used."]="None — навык не назначен. Направление автоматически не выбирается."
russian["Lowers visual detail. Turn off to restore it."]="Упрощает картинку. Выключи, чтобы вернуть её обратно."
russian["Hide particles and visual effects"]="Скрыть частицы и визуальные эффекты"
russian["Simplify map appearance"]="Упростить внешний вид карты"
russian["Hiding effects can also hide attack cues."]="Вместе с эффектами могут исчезнуть визуальные подсказки атак."
russian["Aim Version"]="Версия аима"
russian["Select a target, then press your aim bind."]="Выбери цель, затем нажми клавишу аима."
russian["Aim smoothness"]="Плавность наведения"
russian["Aim at"]="Наводить на"
russian["Movement prediction"]="Упреждение движения"
russian["Chest"]="Грудь"
russian["Head"]="Голова"
russian["Root"]="Центр персонажа"
]====]},
{At=700669,Old=[====[            c=__TheBestParryContext.settings.pingAdapt and __TheBestParryContext.J()*__TheBestParryContext.settings.pingMul or 0;
]====],New=[====[            c=__TheBestParryContext.settings.pingAdapt and __TheBestParryContext.J(math.min(table.unpack(K)))*__TheBestParryContext.settings.pingMul or 0;
]====]},
{At=751050,OldBytes=16592,Prefix=[====[    config.pingMul = math.clamp(tonumber(config.pingMul) or 1, 0]====],Suffix=[====[      ready=true;visibility()
    end
    api.Selector=selector
]====],New=[====[    -- The saved multiplier is retained for profile compatibility, but unused.
    local automaticPing=(function(deps)
    local clock=deps.Clock or os.clock
    local sampledAt,estimate,lastSample=-math.huge,nil,0
    local source="unavailable"
    local api={}
    local function valid(value)
        value=tonumber(value)
        return value and value==value and value>=0 and value<math.huge and value or nil
    end
    local function read()
        local ok,value=pcall(function()return deps.Player:GetNetworkPing()end)
        value=ok and valid(value)or nil
        if value then return value,"player"end
        ok,value=pcall(function()return deps.Stats.Network.ServerStatsItem["Data Ping"]:GetValue()end)
        value=ok and valid(value)or nil
        if value then return value/2000,"stats"end
        return 0,"unavailable"
    end
    function api.Sample()
        local now=clock()
        if now>=sampledAt and now-sampledAt<.2-1e-6 then return estimate or 0 end
        local sample,kind=read()
        local elapsed=sampledAt==-math.huge and .2 or math.clamp(now-sampledAt,0,1)
        sampledAt,lastSample,source=now,sample,kind
        if estimate==nil or sample<=estimate then
            -- A drop should not leave a stale large correction behind.
            estimate=sample
        else
            -- Smooth rising latency and avoid a large advance after one spike.
            local alpha=1-math.exp(-elapsed/.75)
            estimate+=math.min((sample-estimate)*alpha,.025*elapsed)
        end
        return estimate
    end
    function api.ForDelay(delay)
        delay=valid(delay)
        if not delay or delay==0 then return 0 end
        -- Native timings remain the baseline. Never consume the entire delay,
        -- even at high ping; no manual multiplier is read from saved settings.
        return math.min(api.Sample(),.08,delay*.5)
    end
    function api.Snapshot()
        return {oneWay=estimate or 0,sample=lastSample,source=source,maxAdvance=.08}
    end
    return api
end
)({Player=player,Stats=services.Stats,Clock=os.clock})

    local function warnOnce(state, reason)
        if not state.warned then
            state.warned = true
            if deps.OnError then deps.OnError(tostring(reason)) end
        end
    end
    function api.Stop()
        generation+=1
        if respawnConnection then respawnConnection:Disconnect();respawnConnection=nil end
        local previous = session
        session = nil
        if not previous then return end
        -- Every activation has its own flag and capture objects. A later Start
        -- cannot resurrect delayed callbacks from an earlier activation.
        previous.flag[5][1] = false
        previous.settings.ap = false
        previous.pressContext.upv3 = false
        previous.block.gen += 1
        for _, connection in pairs(previous.connections) do connection:Disconnect() end
        table.clear(previous.connections)
        if previous.block.down and not previous.block.mine then
            pcall(previous.state.sendF, false)
        end
        table.clear(previous.holds)
    end
    function api.Start()
        if destroyed or session then return session ~= nil end
        if deps.IsEnabled and not deps.IsEnabled() then return false end
        generation+=1
        local flag = {[4]=1,[5]={[1]=true}}
        local settings = {
            ap=true, facingEnabled=config.facingEnabled, pingAdapt=config.pingAdapt,
            pingMul=1, logger=false, friendNoAp=false, lag=false,
            autoEscape=false, autoCounter=false, m1Trade=false, antiTS=false,
            antiCounter=false, barrage=false, aim=false, holdMoves=false,
        }
        local manualF = input:IsKeyDown(Enum.KeyCode.F)
        local block = {gen=0,down=manualF,mine=manualF,upAt=-math.huge,sent={[true]=-math.huge,[false]=-math.huge}}
        local holds, history = {}, {[true]={},[false]={}}
        local state = {pilotOwn={},blocks={},downed={},counterUntil=deps.GetCounterUntil and deps.GetCounterUntil()or 0,m1Until=0,
            guardUntil=0,clickAt=0,F_GAP=0.06}
        -- Use The Best's existing game block transport. No synthetic F events
        -- are injected into InputBegan, so physical F retains its ownership.
        local transport={SendKeyEvent=function(_,down,key)
            assert(key==Enum.KeyCode.F,"Unexpected parry input")
            local character=player.Character
            local remote=character and character:FindFirstChild("RemoteEvent")
            if down and deps.BeforeParry then
                local ok,reason=pcall(deps.BeforeParry,math.max(state.parryUntil or 0,os.clock()+.1))
                if not ok then warnOnce(session or{},reason)end
            end
            if remote then remote:FireServer(down and "StartBlocking" or "StopBlocking",nil)end
        end}
        local sendContext = {upv1=block,upv2=function(down)
            local list = history[down]
            if #list >= 32 then table.remove(list,1) end
            return list
        end,upv3=transport,upv4=Enum.KeyCode.F}
        state.sendF = sources[1050](sendContext)
        state.ownF = sources[1049]({upv1=block,upv2=holds,upv3=Enum.KeyCode.F})
        state.letGoF = sources[1047]({upv1=block,upv2=holds,upv3=Enum.KeyCode.F,upv4=state})
        local pressContext = {upv1=block,upv2=state.F_GAP,upv3=true,
            upv4=holds,upv5=Enum.KeyCode.F,upv6=state}
        local nativePress=sources[1046](pressContext)
        state.pressF=function(untilTime)state.parryUntil=untilTime;return nativePress(untilTime)end
        local positionRoot = sources[1480]({})
        local context = {
            L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),
            K={[4]=1,[5]={[1]=0}},T={mine={},others={}},i={[4]=1,[5]={}},
            w="",j={},S={list=config.animations},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),
            k=sources[1479]({m=players}),F=positionRoot,
            b=sources[1481]({m=positionRoot,L=player,settings=settings,o=sources[1512]({m=player})}),
            J=automaticPing.ForDelay,
            e=sources[1482]({m=sources[1513]({})}),runtime=sources.Tuple,
        }
        local handler = sources[1316](context)
        local current = {flag=flag,settings=settings,block=block,holds=holds,
            state=state,pressContext=pressContext,connections={},
            bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session = current
        local function connect(signal, callback)
            local connection = signal:Connect(callback)
            table.insert(current.connections,connection)
            return connection
        end
        local function observe(animator, track)
            if session ~= current or not flag[5][1] then return end
            if deps.IsEnabled and not deps.IsEnabled() then api.Stop(); return end
            if input:GetFocusedTextBox() then return end
            local now = os.clock()
            if current.seen[track] and now-current.seen[track] < 0.05 then return end
            current.seen[track] = now
            settings.facingEnabled,settings.pingAdapt,settings.pingMul = config.facingEnabled,config.pingAdapt,1
            context.S.list = config.animations
            task.spawn(function()
                if session ~= current then return end
                local ok,reason = pcall(handler,animator,track)
                if not ok then warnOnce(current,reason) end
            end)
        end
        local function bind(object)
            if session~=current or not flag[5][1] then return end
            if current.bound[object] then return end
            if object:IsA("Animator") then
                current.bound[object] = connect(object.AnimationPlayed,function(track)observe(object,track)end)
            elseif object:IsA("Humanoid") and not object:FindFirstChildOfClass("Animator") then
                current.bound[object] = connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
            if object:IsA("Animator") and object.Parent and current.bound[object.Parent] then
                current.bound[object.Parent]:Disconnect()
                current.bound[object.Parent]=nil
            end
        end
        -- Listen at Workspace so new characters, stands and Living containers
        -- are covered after respawn. Scan only Living when it already exists.
        connect(world.DescendantAdded,bind)
        for _,object in ipairs((world:FindFirstChild("Living") or world):GetDescendants()) do bind(object) end
        connect(input.InputBegan,function(event,processed)
            if event.KeyCode==Enum.KeyCode.F and not processed and not input:GetFocusedTextBox() then
                block.mine,block.down=true,true
            end
        end)
        connect(input.InputEnded,function(event)
            if event.KeyCode==Enum.KeyCode.F then
                block.mine,block.down,block.upAt=false,false,os.clock()
                if holds[Enum.KeyCode.F] then state.sendF(true)else state.sendF(false)end
            end
        end)
        connect(player.CharacterRemoving,function()
            api.Stop()
            local token=generation
            respawnConnection=player.CharacterAdded:Connect(function()
                if respawnConnection then respawnConnection:Disconnect();respawnConnection=nil end
                task.defer(function()
                    if generation==token and not destroyed and deps.IsEnabled and deps.IsEnabled() then api.Start() end
                end)
            end)
        end)
        return true
    end
    function api.PrepareCounter(untilTime)
        if not session then return false end
        session.state.counterUntil=math.max(session.state.counterUntil,tonumber(untilTime)or os.clock())
        session.state.guardUntil=0
        return session.state.letGoF()
    end
    function api.Refresh()
        local enabled = not deps.IsEnabled or deps.IsEnabled()
        if enabled then return api.Start() end
        api.Stop()
        return false
    end
    function api.IsActive() return session ~= nil end
    function api.Destroy() api.Stop();destroyed=true end
    return api
end

end)()
 local createControls=(function()
return function(deps)
    local Library,section,root=deps.Library,deps.Section,deps.Config
    local original,v2,save=deps.BackendV1,deps.BackendV2,deps.Save
    local oldStart,oldStop,oldDestroy=original.Start,original.Stop,original.Destroy
    local api,rowsV1,rowsV2={},{},{}
    local ready,expanded,button,advancedRow,versionRow=false,false,nil,nil,nil
    root.autoParryVersion=root.autoParryVersion=="V2"and"V2"or"V1"
    function original.Start()
        if root.autoParryVersion=="V2"then oldStop();return v2.Start()end
        v2.Stop();return oldStart()
    end
    function original.Stop()v2.Stop();return oldStop()end
    function original.Destroy()v2.Destroy();return oldDestroy()end
    local function layout()
        local useV2=root.autoParryVersion=="V2"
        local dropdown=_G.currentOpenDropdown
        if (not expanded or not useV2)and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then dropdown.close();_G.currentOpenDropdown=nil end
        versionRow.Visible=true
        if advancedRow then advancedRow.Visible=useV2 end
        for _,row in ipairs(rowsV1)do row.Visible=not useV2 end
        for _,row in ipairs(rowsV2)do row.Visible=useV2 and expanded end
        if button then button.SetText(expanded and"Hide Advanced Settings"or"Advanced Settings")end
        Library:LayoutFunctionTabs(section.classLabel)
    end
    api.Selector=Library:CreateDropdown(section,"Parry implementation",{"V1","V2"},root.autoParryVersion,false,function(value)
        if value~="V1"and value~="V2"or value==root.autoParryVersion then return end
        original.Stop();root.autoParryVersion=value;expanded=false
        if ready then layout()end
        save();if root.autoParryEnabled then original.Start()end
    end,true,true)
    versionRow=section.elements[#section.elements]
    function api.AddControls()
        for index,row in ipairs(section.elements)do if row~=versionRow and index>2 then table.insert(rowsV1,row)end end
        versionRow.LayoutOrder=1
        if section.elements[2]then section.elements[2].LayoutOrder=2 end
        button=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;layout()end)
        advancedRow=section.elements[#section.elements];advancedRow.LayoutOrder=3
        for index,row in ipairs(rowsV1)do row.LayoutOrder=index+3 end
        local first=#section.elements+1
        Library:CreateStatusLabel(section,"Ready timings are used automatically.")
        Library:CreateToggle(section,"Adjust for ping automatically",root.autoParryV2.pingAdapt,function(value)root.autoParryV2.pingAdapt=value;save()end)
        Library:CreateToggle(section,"Only block attacks facing me",root.autoParryV2.facingEnabled,function(value)root.autoParryV2.facingEnabled=value;save()end)
        for index=first,#section.elements do local row=section.elements[index];row.LayoutOrder=index-first+4;table.insert(rowsV2,row)end
        ready=true;layout()
    end
]====]},
{At=791730,OldBytes=18355,Prefix=[====[  Services={Players=game:GetService("Players"),UserInputService=]====],Suffix=[====[or=function(reason)warn("[TheBest Auto Barrage] "..reason)end})
]====],New=[====[  BeforeParry=function(untilTime)if AutoParry._interruptBarrage then AutoParry._interruptBarrage(untilTime)end end,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),
   Workspace=game:GetService("Workspace"),Stats=game:GetService("Stats")},
  IsEnabled=function()return _G.Config.autoParryEnabled==true and _G.Config.autoParryVersion=="V2"end,
  OnError=function(reason)warn("[TheBest Auto Parry V2] "..reason)end})

 function AutoParry.PrepareCounter(untilTime,kind)
  if kind~="m1"then AutoParry._counterPriorityUntil=math.max(AutoParry._counterPriorityUntil or 0,tonumber(untilTime)or os.clock())end
  AutoParry._counterUntil=math.max(AutoParry._counterUntil or 0,tonumber(untilTime)or os.clock())
  if _G.Config.autoParryVersion=="V2"then v2.PrepareCounter(AutoParry._counterUntil)
  else AutoParry._generation+=1;AutoParry._blockingRemote=nil end
  local character=game:GetService("Players").LocalPlayer.Character
  local remote=character and character:FindFirstChild("RemoteEvent")
  if remote then pcall(function()remote:FireServer("StopBlocking",nil)end)end
  return true
 end
 local createBarrageBackend=(function()
return function(deps)
    local sources,config,services=deps.Sources,deps.Config,deps.Services
    local players,input,world=services.Players,services.UserInputService,services.Workspace
    local player=players.LocalPlayer
    local session,respawn,destroyed,generation=nil,nil,false,0
    local api={}
    local pauseUntil=0
    local duration=tonumber(config.fullHold)
    config.fullHold=duration and duration==duration and math.clamp(duration,.2,8)or 6
    local function runtimeAnimations(track)
        local list,found={},false
        local id=track and tostring(track.Animation and track.Animation.AnimationId or""):match("%d+")
        for _,entry in ipairs(config.animations)do
            if tostring(entry.id):match("%d+")==id then found=true end
            table.insert(list,setmetatable({hold=config.fullHold,facing=false},{__index=entry}))
        end
        if id and not found and tostring(track.Name):lower():find("barrage",1,true)then
            table.insert(list,{id=id,enabled=true,delay=.1,hold=config.fullHold,distance=config.range,facing=false})
        end
        return list
    end
    local function unbind(current,key)
        local action=current.actions[key];current.actions[key]=nil
        if action and services.ContextActionService then pcall(function()services.ContextActionService:UnbindAction(action)end)end
    end
    local function copy(value)
        if type(value)~="table"then return value end
        local result={};for key,item in pairs(value)do result[key]=copy(item)end;return result
    end
    if type(config.animations)~="table"then config.animations=copy(deps.DefaultAnimations)end
    if type(config.barrageKey)~="string"then config.barrageKey="E"end
    config.range=math.clamp(tonumber(config.range)or 13,1,100)
    local function releaseOwned(current,key)
        local remote=current.remotes[key]
        current.remotes[key]=nil
        unbind(current,key)
        if remote and not current.manual[key]then
            pcall(function()remote:FireServer("InputEnded",{Input=key})end)
        end
    end
    function api.Stop()
        generation+=1
        if respawn then respawn:Disconnect();respawn=nil end
        local previous=session;session=nil
        if not previous then return end
        previous.flag[5][1]=false;previous.settings.barrage=false
        for _,connection in ipairs(previous.connections)do connection:Disconnect()end
        table.clear(previous.connections)
        for key in pairs(previous.remotes)do releaseOwned(previous,key)end
        table.clear(previous.holds)
    end
    function api.Start()
        if destroyed or session then return session~=nil end
        if not deps.IsEnabled()then return false end
        if os.clock()<pauseUntil then
            local token=generation
            task.delay(pauseUntil-os.clock(),function()
                if generation==token and not destroyed and deps.IsEnabled()then api.Start()end
            end)
            return false
        end
        generation+=1
        local flag={[4]=1,[5]={[1]=true}}
        local settings={ap=false,barrage=true,barrageRange=config.range,barrageKey=config.barrageKey,
            logger=false,friendNoAp=false,lag=false,autoEscape=false,autoCounter=false,
            m1Trade=false,antiTS=false,antiCounter=false,aim=false,holdMoves=false}
        local current={flag=flag,settings=settings,holds={},remotes={},manual={},cancelled={},
            downAt={},actions={},connections={},bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session=current
        local state={pilotOwn={},blocks={},downed=setmetatable({},{__mode="k"}),clickAt=0}
        local transport={SendKeyEvent=function(_,down,key)
            if session~=current or not flag[5][1]then return end
            if down then
                local character=player.Character
                local remote=character and character:FindFirstChild("RemoteEvent")
                if not remote then return end
                current.remotes[key]=remote;current.downAt[key]=os.clock();current.cancelled[key]=nil
                if services.ContextActionService then
                    local action="TheBest_AutoBarrage_"..tostring(key)
                    local bound=pcall(function()
                        services.ContextActionService:BindActionAtPriority(action,function()
                            if session==current and current.remotes[key]then return Enum.ContextActionResult.Sink end
                            return Enum.ContextActionResult.Pass
                        end,false,4000,key)
                    end)
                    if bound then current.actions[key]=action end
                end
                local ok,reason=pcall(function()remote:FireServer("InputBegan",{Input=key})end)
                if not ok then
                    current.remotes[key]=nil;current.holds[key]=nil;unbind(current,key)
                    if deps.OnError then deps.OnError(tostring(reason))end
                end
            else releaseOwned(current,key)end
        end}
        local keyOf=sources[1041]({upv1=settings})
        local release=sources[1053]({upv1=current.holds,upv2=transport})
        local positionRoot=sources[1480]({})
        local context={L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),
            K={[4]=1,[5]={[1]=0}},T={mine={},others={}},i={[4]=1,[5]={}},w="",j={},
            S={list={}},H={list=runtimeAnimations()},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),
            k=sources[1479]({m=players}),F=positionRoot,
            b=sources[1481]({m=positionRoot,L=player,settings=settings,o=sources[1512]({m=player})}),
            runtime=sources.Tuple,m={}}
        local canReact=context.b
        context.b=function(model,root,entry,kind)
            if next(current.remotes)then return true end
            return canReact(model,root,entry,kind)
        end
        context.m[27]=function()
            if session~=current or not flag[5][1]or not deps.IsEnabled()or input:GetFocusedTextBox()then return nil end
            settings.barrageKey=config.barrageKey
            local key=keyOf()
            if not key or key==Enum.KeyCode.Unknown or current.remotes[key]or current.manual[key]or input:IsKeyDown(key)then return nil end
            local character=player.Character
            local remote=character and character:FindFirstChild("RemoteEvent")
            return remote and key or nil
        end
        -- The native reaction used E as a cancel button. Automatic holds now
        -- reserve that one key until their timer ends; other keys are untouched.
        context.m[28]={InputBegan={Connect=function(_,callback)
            return input.InputBegan:Connect(function(event,...)
                if event.KeyCode~=keyOf()then callback(event,...)end
            end)
        end}}
        context.m[29]=function(key)
            if session~=current or not flag[5][1]then return end
            current.holds[key]=(current.holds[key]or 0)+1
            if current.holds[key]==1 then transport:SendKeyEvent(true,key,false,game)end
        end
        context.m[30]=function(key)
            -- A late release from a stopped activation must never affect its successor.
            if session==current and flag[5][1]and current.holds[key]then release(key)end
        end
        local handler=sources[1316](context)
        local function connect(signal,callback)
            local connection=signal:Connect(callback);table.insert(current.connections,connection);return connection
        end
        local function observe(animator,track)
            if session~=current or not flag[5][1]then return end
            if not deps.IsEnabled()then api.Stop();return end
            if input:GetFocusedTextBox()then return end
            local now=os.clock();if current.seen[track]and now-current.seen[track]<.05 then return end
            current.seen[track]=now;settings.barrageRange=config.range;context.H.list=runtimeAnimations(track)
            task.spawn(function()
                if session~=current then return end
                local ok,reason=pcall(handler,animator,track)
                if not ok and deps.OnError then deps.OnError(tostring(reason))end
            end)
        end
        local function bind(object)
            if session~=current or not flag[5][1]or current.bound[object]then return end
            if object:IsA("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
                if object.Parent and current.bound[object.Parent]then current.bound[object.Parent]:Disconnect();current.bound[object.Parent]=nil end
            elseif object:IsA("Humanoid")and not object:FindFirstChildOfClass("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
        end
        connect(input.InputBegan,function(event,processed)
            local key=event.KeyCode
            if current.remotes[key]then return end
            if not processed and not input:GetFocusedTextBox()then current.manual[key]=true end
        end)
        connect(input.InputEnded,function(event,processed)
            local key=event.KeyCode;current.manual[key]=nil
            if current.remotes[key]and not processed and not current.actions[key]then
                task.defer(function()
                    if session==current and current.remotes[key]and current.holds[key]and not current.manual[key]and not current.cancelled[key]then
                        pcall(function()current.remotes[key]:FireServer("InputBegan",{Input=key})end)
                    end
                end)
            end
        end)
        local finisher=sources.FinisherMarker({m=state})
        local function bindEffect(remote)
            if(remote.Name=="ClientFX"or remote.Name=="ClientVFX")and remote:IsA("RemoteEvent")and not current.bound[remote]then
                current.bound[remote]=connect(remote.OnClientEvent,finisher)
            end
        end
        for _,remote in ipairs(services.ReplicatedStorage:GetChildren())do bindEffect(remote)end
        connect(services.ReplicatedStorage.ChildAdded,bindEffect)
        connect(world.DescendantAdded,bind)
        for _,object in ipairs((world:FindFirstChild("Living")or world):GetDescendants())do bind(object)end
        connect(player.CharacterRemoving,function()
            api.Stop();local token=generation
            respawn=player.CharacterAdded:Connect(function()
                if respawn then respawn:Disconnect();respawn=nil end
                task.defer(function()if generation==token and not destroyed and deps.IsEnabled()then api.Start()end end)
            end)
        end)
        return true
    end
    function api.Interrupt(untilTime)
        local owned=session~=nil and next(session.remotes)~=nil
        api.Stop();pauseUntil=math.max(pauseUntil,tonumber(untilTime)or os.clock()+.2)
        api.Start()
        return owned
    end
    function api.Refresh()if deps.IsEnabled()then return api.Start()end;api.Stop();return false end
    function api.Restart()api.Stop();return api.Refresh()end
    function api.IsActive()return session~=nil end
    function api.Destroy()api.Stop();destroyed=true end
    return api
end

end)()
 local createBarrageControls=(function()
return function(deps)
    local Library,section,root,config,backend=deps.Library,deps.Section,deps.RootConfig,deps.Config,deps.Backend
    local ready=false
    Library:CreateToggle(section,"Enable Auto Barrage",root.autoBarrageEnabled==true,function(value)
        root.autoBarrageEnabled=value;if ready then deps.Save();backend.Refresh()end
    end)
    Library:CreateStatusLabel(section,"Uses your barrage when the enemy starts one.")
    local rows,expanded,button={},false,nil
    local function layout()
        local dropdown=_G.currentOpenDropdown
        if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then dropdown.close();_G.currentOpenDropdown=nil end
        for _,row in ipairs(rows)do row.Visible=expanded end
        button.SetText(expanded and"Hide Advanced Settings"or"Advanced Settings");Library:LayoutFunctionTabs(section.classLabel)
    end
    button=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;layout()end)
    local first=#section.elements+1
    local keys={"None"};for _,key in ipairs(Enum.KeyCode:GetEnumItems())do if key~=Enum.KeyCode.Unknown then table.insert(keys,key.Name)end end
    table.sort(keys,function(a,b)if a==b then return false elseif a=="None"then return true elseif b=="None"then return false end;return a<b end)
    Library:CreateDropdown(section,"Your barrage key",keys,config.barrageKey or"E",false,function(value)
        if not ready then return end;config.barrageKey=value;deps.Save();backend.Restart()
    end,true,true)
    Library:CreateSlider(section,"Barrage distance",config.range,1,100,function(value)if ready then config.range=value;deps.Save()end end)
    Library:CreateSlider(section,"Barrage duration (seconds)",tonumber(config.fullHold)or 6,2,8,function(value)if ready then config.fullHold=value;deps.Save()end end)
    Library:CreateStatusLabel(section,"Set the same key as your barrage in the game.")
    for index,row in ipairs(section.elements)do row.LayoutOrder=index;if index>=first then table.insert(rows,row)end end
    ready=true;layout();backend.Refresh()
end

end)()
 local installBlockReset=(function()
return function(deps)
    local ap,Library,section=deps.AutoParry,deps.Library,deps.Section
    function ap.ResetBlock()
        local restore=deps.Config.autoParryEnabled==true
        ap.Stop()
        local generation=ap._generation
        local released=false
        local inputReleased=pcall(function()deps.VirtualInputManager:SendKeyEvent(false,Enum.KeyCode.F,false,game)end)
        released=inputReleased
        local character=deps.Player.Character
        local remote=character and character:FindFirstChild("RemoteEvent")
        if remote then
            local serverReleased=pcall(function()remote:FireServer("StopBlocking",nil)end)
            released=serverReleased or released
        end
        if restore then
            task.defer(function()
                if deps.IsCurrent()and ap._generation==generation and deps.Config.autoParryEnabled==true then ap.Start()end
            end)
        end
        return released
    end
    local status=Library:CreateStatusLabel(section,"Assign a key in Keybinds.")
    local function run()
        local ok,released=pcall(ap.ResetBlock)
        status.SetText(ok and released and "Block reset."or"Could not reset block.")
    end
    Library:CreateButton(section,"Reset Block Now",run)
    table.insert(Library.RuntimeConnections,deps.Input.InputBegan:Connect(function(event,processed)
        if _G.TheBestCapturingKeybind or _G.TheBestBuildingUI
            or deps.Input:GetFocusedTextBox()or event.UserInputType~=Enum.UserInputType.Keyboard then return end
        local key=deps.GetKey()
        if key and key~=Enum.KeyCode.Unknown and event.KeyCode==key then run()end
    end))
    return ap.ResetBlock
end

end)()
 local barrageDefaults=(function()
return {{["enabled"]=true,["name"]="Anubis_barrage",["hold"]=6,["facingAngle"]=90,["id"]="11154840409",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="BarrageSC",["hold"]=7,["facingAngle"]=100,["id"]="6835245845",["distance"]=14,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="SM_barrage",["hold"]=6,["facingAngle"]=90,["id"]="13899359450",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="SMFull_barrage",["hold"]=6,["facingAngle"]=90,["id"]="13897748529",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="Anubis_barrage",["hold"]=6,["facingAngle"]=90,["id"]="6696150108",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="MIH_Barrage",["hold"]=0.6,["facingAngle"]=90,["id"]="6216053394",["distance"]=15,["delay"]=0.1,["facing"]=true},{["enabled"]=true,["name"]="BarrageWA",["hold"]=7,["facingAngle"]=100,["id"]="5030894377",["distance"]=14,["delay"]=0.1,["facing"]=true}}

end)()
 local barrage=createBarrageBackend({Sources=sources,Config=_G.Config.autoBarrageSettings,DefaultAnimations=barrageDefaults,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),
   Workspace=game:GetService("Workspace"),ReplicatedStorage=game:GetService("ReplicatedStorage"),ContextActionService=game:GetService("ContextActionService")},
  IsEnabled=function()return _G.Config.autoBarrageEnabled==true end,
  OnError=function(reason)warn("[TheBest Auto Barrage] "..reason)end})
 AutoParry._interruptBarrage=function(untilTime)
  local automatic=barrage.Interrupt(untilTime)
  local name=_G.Config.autoBarrageSettings.barrageKey
  local ok,key=pcall(function()return Enum.KeyCode[name]end)
  if not ok or not key or key==Enum.KeyCode.Unknown then key=Enum.KeyCode.E end
  local character=game:GetService("Players").LocalPlayer.Character
  local remote=character and character:FindFirstChild("RemoteEvent")
  if not automatic and remote then pcall(function()remote:FireServer("InputEnded",{Input=key})end)end
  pcall(function()game:GetService("VirtualInputManager"):SendKeyEvent(false,key,false,game)end)
 end
]====]},
{At=823075,OldBytes=11259,Prefix=[====[    local Library,root,config,anti,backend,save=deps.Library,dep]====],Suffix=[====[t.KeyCode then control.SetState(not control.GetState(),true)end
]====],New=[====[    local Library,root,config,anti,backend=deps.Library,deps.RootConfig,deps.Config,deps.AntiConfig,deps.Backend
    local ready=false
    local keys={"None"};for _,key in ipairs(Enum.KeyCode:GetEnumItems())do if key~=Enum.KeyCode.Unknown then table.insert(keys,key.Name)end end
    table.sort(keys,function(a,b)if a==b then return false elseif a=="None"then return true elseif b=="None"then return false end;return a<b end)
    local function advanced(section)
        local rows,expanded,button={},false,nil
        local function layout()
            local dropdown=_G.currentOpenDropdown
            if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then dropdown.close();_G.currentOpenDropdown=nil end
            for _,row in ipairs(rows)do row.Visible=expanded end
            button.SetText(expanded and"Hide Advanced Settings"or"Advanced Settings");Library:LayoutFunctionTabs(section.classLabel)
        end
        button=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;layout()end)
        local first=#section.elements+1
        return function()for index,row in ipairs(section.elements)do row.LayoutOrder=index;if index>=first then table.insert(rows,row)end end;layout()end
    end
    local autoSection,antiSection=deps.AutoSection,deps.AntiSection
    local autoToggle=Library:CreateToggle(autoSection,"Enable Auto Counter",root.autoCounterEnabled==true,function(value)
        root.autoCounterEnabled=value;if ready then deps.Save();backend.Refresh()end
    end)
    Library:CreateStatusLabel(autoSection,"Choose your counter skill in Advanced Settings once.")
    local finish=advanced(autoSection)
    local role="Stand";local fields={};local syncing=false
    local function preset()
        local stand,style=backend.ResolvedPresets()
        return config.presets[role=="Style"and style or stand]or config.presets.Default
    end
    local function sync()
        syncing=true
        local p=preset();for key,control in pairs(fields)do control.SetValue(p[key]or(key:sub(1,2)=="cd"and 15 or"None"))end
        syncing=false
    end
    local _,style=backend.ResolvedPresets()
    if style then Library:CreateDropdown(autoSection,"Configure counter for",{"Stand","Style"},role,false,function(value)role=value;sync()end,true,true)end
    for index=1,3 do
        local key,cd="key"..index,"cd"..index
        fields[key]=Library:CreateDropdown(autoSection,index==1 and"Your counter key"or"Extra counter "..index.." key (optional)",keys,preset()[key]or"None",false,function(value)
            if not ready or syncing then return end;preset()[key]=value;deps.Save();backend.Restart()
        end,true,true)
        fields[cd]=Library:CreateTextInput(autoSection,"Counter "..index.." cooldown (seconds)",tostring(preset()[cd]or 15),"15",function(value)
            if not ready or syncing then return end
            local n=tonumber((tostring(value):gsub(",",".")));if not n or n~=n or math.abs(n)==math.huge then return end
            preset()[cd]=math.clamp(n,0,600);deps.Save();backend.Restart()
        end)
    end
    Library:CreateSlider(autoSection,"Counter distance",config.range,1,100,function(value)if ready then config.range=value;deps.Save()end end)
    Library:CreateStatusLabel(autoSection,"Cooldown means the skill recharge time in seconds.")
    finish()
    local antiToggle=Library:CreateToggle(antiSection,"Enable Anti Counter",root.antiCounterEnabled==true,function(value)
        if value and _G.TheBestAimV2 and _G.TheBestAimV2.ReleaseRotation then _G.TheBestAimV2.ReleaseRotation()end
        root.antiCounterEnabled=value;if ready then deps.Save();backend.Refresh()end
    end)
    Library:CreateStatusLabel(antiSection,"Turns you away from an enemy counter, then restores control.")
    local finishAnti=advanced(antiSection)
    Library:CreateToggle(antiSection,"Only during my attack",anti.onlyWhileAttacking,function(value)anti.onlyWhileAttacking=value;if ready then deps.Save()end end)
    Library:CreateStatusLabel(antiSection,"Ready counter animations and turn timings are used.")
    finishAnti();ready=true;backend.Refresh()
    table.insert(Library.RuntimeConnections,deps.Input.InputBegan:Connect(function(event)
        if _G.TheBestCapturingKeybind or _G.TheBestBuildingUI or deps.Input:GetFocusedTextBox()or event.UserInputType~=Enum.UserInputType.Keyboard then return end
        for action,control in pairs({autoCounter=autoToggle,antiCounter=antiToggle})do
            local key=deps.GetKey(action);if key and key~=Enum.KeyCode.Unknown and key==event.KeyCode then control.SetState(not control.GetState(),true)end
]====]},
{At=849140,OldBytes=10779,Prefix=[====[    local Library,root,config,escape,backend,save=deps.Library,d]====],Suffix=[====[)
    return {TradingToggle=m1Toggle,EscapeToggle=escapeToggle}
]====],New=[====[    local Library,root,config,escape,backend=deps.Library,deps.RootConfig,deps.Config,deps.EscapeConfig,deps.Backend
    local ready=false
    local function advanced(section)
        local rows,expanded,button={},false,nil
        local function layout()
            local dropdown=_G.currentOpenDropdown
            if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then dropdown.close();_G.currentOpenDropdown=nil end
            for _,row in ipairs(rows)do row.Visible=expanded end
            button.SetText(expanded and"Hide Advanced Settings"or"Advanced Settings");Library:LayoutFunctionTabs(section.classLabel)
        end
        button=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;layout()end)
        local first=#section.elements+1
        return function()for index,row in ipairs(section.elements)do row.LayoutOrder=index;if index>=first then table.insert(rows,row)end end;layout()end
    end
    local m1Section,escapeSection=deps.TradingSection,deps.EscapeSection
    local tradingToggle=Library:CreateToggle(m1Section,"Enable M1 Trading",root.m1TradingEnabled==true,function(value)
        root.m1TradingEnabled=value;if ready then deps.Save();backend.Refresh()end
    end)
    Library:CreateStatusLabel(m1Section,"Answers known enemy moves with normal attacks.")
    local finishM1=advanced(m1Section)
    Library:CreateSlider(m1Section,"First hit distance",config.firstRange,1,100,function(value)if ready then config.firstRange=value;deps.Save()end end)
    Library:CreateSlider(m1Section,"Following hits distance",config.range,1,100,function(value)if ready then config.range=value;deps.Save()end end)
    Library:CreateStatusLabel(m1Section,"Your saved attack responses remain unchanged.")
    finishM1()
    local escapeToggle=Library:CreateToggle(escapeSection,"Enable Auto Escape",root.autoEscapeEnabled==true,function(value)
        root.autoEscapeEnabled=value;if ready then deps.Save();backend.Refresh()end
    end)
    Library:CreateStatusLabel(escapeSection,"Choose an escape skill below once; aim its direction yourself.")
    local finishEscape=advanced(escapeSection)
    local function preset()return escape.presets[backend.ResolvedPreset()]or escape.presets.Default end
    local keys={"None"};for _,key in ipairs(Enum.KeyCode:GetEnumItems())do if key~=Enum.KeyCode.Unknown then table.insert(keys,key.Name)end end
    table.sort(keys,function(a,b)if a==b then return false elseif a=="None"then return true elseif b=="None"then return false end;return a<b end)
    for _,field in ipairs({{"key","Your escape skill key","cd","Escape cooldown (seconds)"},{"key2","Second escape key (optional)","cd2","Second escape cooldown (seconds)"}})do
        Library:CreateDropdown(escapeSection,field[2],keys,preset()[field[1]]or"None",false,function(value)
            if not ready then return end;preset()[field[1]]=value;deps.Save();backend.Restart()
        end,true,true)
        Library:CreateTextInput(escapeSection,field[4],tostring(preset()[field[3]]or 10),"10",function(value)
            if not ready then return end
            local n=tonumber((tostring(value):gsub(",",".")));if not n or n~=n or math.abs(n)==math.huge then return end
            preset()[field[3]]=math.clamp(n,0,600);deps.Save();backend.Restart()
        end)
    end
    Library:CreateStatusLabel(escapeSection,"Example: Time Skip on X, recharge 10 seconds: choose X and 10.")
    Library:CreateStatusLabel(escapeSection,"None means no skill is assigned. Automatic direction is not used.")
    finishEscape();ready=true;backend.Refresh()
    table.insert(Library.RuntimeConnections,deps.Input.InputBegan:Connect(function(event)
        if _G.TheBestCapturingKeybind or _G.TheBestBuildingUI or deps.Input:GetFocusedTextBox()or event.UserInputType~=Enum.UserInputType.Keyboard then return end
        for action,control in pairs({m1Trading=tradingToggle,autoEscape=escapeToggle})do
            local key=deps.GetKey(action);if key and key~=Enum.KeyCode.Unknown and key==event.KeyCode then control.SetState(not control.GetState(),true)end
        end
    end))
    return {TradingToggle=tradingToggle,EscapeToggle=escapeToggle}
]====]},
{At=866303,OldBytes=16262,Prefix=[====[    local function copy(value)if type(value)~="table"then return]====],Suffix=[====[ction.elements do table.insert(rows,section.elements[index])end
]====],New=[====[    local function copy(value)if type(value)~="table"then return value end;local out={};for key,item in pairs(value)do out[key]=copy(item)end;return out end
    if type(config.animations)~="table"then config.animations=copy(deps.DefaultAnimations or{})end
    -- Preserve stored expert settings, but use the menu's existing target and
    -- Hold/Toggle/Custom input. Hidden automatic modes cannot move the camera.
    local settings=setmetatable({aim=false,aimMode="Hold key",aimSticky=false,aimTurnChar=false,
        aimShowFov=false,aimShowTarget=false,friendNoAim=false},{__index=config})
    local function box(value)return {[4]=1,[5]={[1]=value}}end
    local enabled,target,rotating,activeFlag,projectileUntil,projectile=box(true),box(nil),box(nil),box(false),box(0),box(nil)
    local state={downed={}};local pin,active,destroyed,currentTarget=nil,false,false,nil
    local rotatedHuman=nil
    local connections,characterConnections={},{}
    local tracks,modelTargets=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
    local sequence=0
    local api={}
    local function ownRoot()
        local character=player.Character
        return character and character:FindFirstChild("HumanoidRootPart")
    end
    local function ownPosition()local root=ownRoot();return root and root.Position end
    local function human()
        local character=player.Character
        return character and character:FindFirstChildOfClass("Humanoid")
    end
    local function restoreRotation()
        if rotating[5][1]~=nil then
            if rotatedHuman then pcall(function()rotatedHuman.AutoRotate=rotating[5][1]end)end
            rotating[5][1]=nil
        end
        rotatedHuman=nil
    end
    api.ReleaseRotation=restoreRotation
    local circle,marker,outline,label,highlight={Visible=false},{Visible=false},{},{},{Enabled=false}
    local function asNative(value)
        if value and typeof(value)=="Instance"and value:IsA("Model")then
            local proxy=modelTargets[value]
            if not proxy then proxy={};modelTargets[value]=proxy end
            proxy.Character,proxy.Parent,proxy.Name=value,value.Parent,value.Name
            return proxy
        end
        return value
    end
    local part=sources.AimPart({m=state,L={Head="Head",Chest="UpperTorso",Root="HumanoidRootPart"},settings=settings})
    local function valid(value)
        local native=asNative(value)
        return native and native~=player and native.Parent and native.Character~=player.Character and part(native)~=nil
    end
    local rayParams=RaycastParams.new();rayParams.FilterType=Enum.RaycastFilterType.Exclude
    local ground=sources.AimGround({m=setmetatable({},{__mode="k"}),L=world:FindFirstChild("IgnoreInstances")or world.Terrain,c=player,o=rayParams})
    local leadSteps=sources.AimSteps({m=box(nil),c=box({}),settings=settings})
    local ping=function()
        local ok,value=pcall(function()return player:GetNetworkPing()end)
        return ok and math.max(0,tonumber(value)or 0)or 0
    end
    local predict=sources.AimPredict({m=part,L=function(body)return body.Position end,c=ownPosition,settings=settings,
        K=ground,T=function(_,root)return root.AssemblyLinearVelocity or Vector3.zero end,w=ping,i=projectileUntil,j=projectile,g=leadSteps})
    local direction=sources.AimDirection({m=ownPosition,L=input,c=sources.AimOffset({}),o=state})
    local frame=sources.AimFrame({L=enabled,c=input,settings=settings,K=circle,T=ownPosition,runtime=sources.Tuple,w=players,i=player,
        j=function()end,g=function()return active end,O=activeFlag,S=target,l=box(restoreRotation),s=outline,
        y=box({blue=Color3.fromRGB(90,145,255),good=Color3.fromRGB(95,235,150)}),X=marker,k=highlight,M=valid,
        x=function()return currentTarget end,Y=predict,F=direction,b=rotating,J=label})
    function api.GetTarget()
        if destroyed or not deps.Enabled()then return nil end
        local value=pin or deps.SelectedTarget and deps.SelectedTarget()
        return valid(value)and value or nil
    end
    function api.PinTarget(value)pin=value;target[5][1]=asNative(value)end
    function api.IsWindowActive()return false end
    function api.ObserveAnimation(id,track)
        if destroyed or not deps.Enabled()then return end
        if track and tracks[track]and os.clock()-tracks[track]<.05 then return end
        if track then tracks[track]=os.clock()end
        id=tostring(id):match("%d+")
        for _,entry in ipairs(config.animations)do
            if entry.enabled~=false and tostring(entry.id):match("%d+")==id then
                local token=sequence
                task.delay(math.clamp(tonumber(entry.delay)or 0,0,10),function()
                    if destroyed or token~=sequence or not deps.Enabled()then return end
                    projectile[5][1]=entry
                    projectileUntil[5][1]=math.max(projectileUntil[5][1],os.clock()+math.clamp(tonumber(entry.lockTime)or 1,.05,30))
                end)
                return
            end
        end
    end
    local function disconnect(list)for _,connection in ipairs(list)do connection:Disconnect()end;table.clear(list)end
    local function bindCharacter(character)
        disconnect(characterConnections);sequence+=1;projectileUntil[5][1]=0;projectile[5][1]=nil
        local bound=setmetatable({},{__mode="k"})
        local function bind(object)
            if object:IsA("Animator")and not bound[object]then
                bound[object]=true;table.insert(characterConnections,object.AnimationPlayed:Connect(function(track)
                    api.ObserveAnimation(track.Animation and track.Animation.AnimationId or"",track)
                end))
            end
        end
        if character then
            for _,object in ipairs(character:GetDescendants())do bind(object)end
            table.insert(characterConnections,character.DescendantAdded:Connect(bind))
        end
    end
    function api.Reset()
        active=false;currentTarget=nil;pin=nil;target[5][1]=nil;activeFlag[5][1]=false;settings.aim=false
        sequence+=1;projectileUntil[5][1]=0;projectile[5][1]=nil
        restoreRotation();circle.Visible=false;marker.Visible=false;highlight.Enabled=false;highlight.Adornee=nil
    end
    function api.Idle()
        active=false;currentTarget=nil;pin=nil;target[5][1]=nil;activeFlag[5][1]=false;settings.aim=false
        restoreRotation();circle.Visible=false;marker.Visible=false;highlight.Enabled=false;highlight.Adornee=nil
    end
    function api.Aim(value,delta,manualHolding)
        local h=human()
        if destroyed or not deps.Enabled()or not world.CurrentCamera or not h or h.Health<=0 or input:GetFocusedTextBox()
            or deps.MovementBusy and deps.MovementBusy()then api.Reset();return false end
        if manualHolding==false or not valid(value)then api.Idle();return false end
        if rotatedHuman and rotatedHuman~=h then restoreRotation()end
        rotatedHuman=h;currentTarget=asNative(value);target[5][1]=currentTarget
        settings.aim=true;active=true
        local ok,reason=pcall(frame,math.clamp(tonumber(delta)or 1/60,.001,.1))
        if not ok then api.Reset();if deps.OnError then deps.OnError(tostring(reason))end;return false end
        return target[5][1]~=nil
    end
    function api.Destroy()
        api.Reset();destroyed=true;enabled[5][1]=false;disconnect(connections);disconnect(characterConnections)
    end
    bindCharacter(player.Character)
    table.insert(connections,player.CharacterRemoving:Connect(function()api.Reset();disconnect(characterConnections)end))
    table.insert(connections,player.CharacterAdded:Connect(function(character)api.Reset();bindCharacter(character)end))
    return api
end

end)()
 local createAimControls=(function()
return function(deps)
    local Library,section,root,config=deps.Library,deps.Section,deps.RootConfig,deps.Config
    local ready,expanded=false,false
    local rows,help,button={}
    root.aimVersion=root.aimVersion=="V2"and"V2"or"V1"
    local function layout()
        local v2=root.aimVersion=="V2"
        for _,row in ipairs(deps.V1Rows or{})do row.Visible=not v2 end
        for _,row in ipairs(rows)do row.Visible=v2 and expanded end
        if help then help.Frame.Visible=v2 end
        if button then button.Frame.Visible=v2;button.SetText(expanded and"Hide Advanced Settings"or"Advanced Settings")end
        local dropdown=_G.currentOpenDropdown
        if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then dropdown.close();_G.currentOpenDropdown=nil end
        Library:LayoutFunctionTabs(section.classLabel)
    end
    Library:CreateDropdown(section,"Aim Version",{"V1","V2"},root.aimVersion,false,function(value)
        root.aimVersion=value=="V2"and"V2"or"V1"
        if ready then deps.Backend.Reset();if deps.Reset then deps.Reset()end;deps.Save()end
        layout()
    end,true,true)
    help=Library:CreateStatusLabel(section,"Select a target, then press your aim bind.")
    help.Frame=help.Frame or section.elements[#section.elements]
    button=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;layout()end)
    button.Frame=button.Frame or section.elements[#section.elements]
    local first=#section.elements+1
    local function changed()if ready then deps.Backend.Reset();deps.Save()end end
    Library:CreateSlider(section,"Aim smoothness",config.aimSmooth,0,.95,function(value)config.aimSmooth=value;changed()end)
    Library:CreateDropdown(section,"Aim at",{"Chest","Head","Root"},config.aimPart,false,function(value)config.aimPart=value;changed()end,true,true)
    Library:CreateToggle(section,"Movement prediction",config.aimPredictOn,function(value)config.aimPredictOn=value;changed()end)
    for index,row in ipairs(section.elements)do row.LayoutOrder=index;if index>=first then table.insert(rows,row)end end
]====]},
{At=1077465,OldBytes=1566,Prefix=[====[        root.visualOptimizationEnabled=value
        if ready th]====],Suffix=[====[nd
    ready=true;update();backend.Refresh()
    return enabled
]====],New=[====[        root.visualOptimizationEnabled=value;if ready then deps.Save();backend.Refresh()end
    end)
    Library:CreateStatusLabel(section,"Lowers visual detail. Turn off to restore it.")
    local rows,expanded,button={},false,nil
    local function layout()
        for _,row in ipairs(rows)do row.Visible=expanded end
        button.SetText(expanded and"Hide Advanced Settings"or"Advanced Settings");Library:LayoutFunctionTabs(section.classLabel)
    end
    button=Library:CreateButton(section,"Advanced Settings",function()expanded=not expanded;layout()end)
    local first=#section.elements+1
    Library:CreateToggle(section,"Hide particles and visual effects",config.noEffects,function(value)config.noEffects=value;if ready then deps.Save();backend.Refresh()end end)
    Library:CreateToggle(section,"Simplify map appearance",config.lowGraphics,function(value)config.lowGraphics=value;if ready then deps.Save();backend.Refresh()end end)
    Library:CreateStatusLabel(section,"Hiding effects can also hide attack cues.")
    for index,row in ipairs(section.elements)do row.LayoutOrder=index;if index>=first then table.insert(rows,row)end end
    ready=true;layout();backend.Refresh();return enabled
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applySimpleControlsPatch(main)
local function applyAimRuntimePatch(source)
 assert(#source==3365721,"TheBest parry patch: unexpected source size")
 local edits={{At=63604,Old=[====[ local runtime={Build="v016.49 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.50 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=866486,Old=[====[  MovementBusy=function()return _G.Config.enableFly==true or _G.Config.standPilotEnabled==true or _G.Config.classicPilotEnabled==true end,
]====],New=[====[]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyAimRuntimePatch(main)
local function applyCombatRadiusPatch(source)
 assert(#source==3365582,"TheBest parry patch: unexpected source size")
 local edits={{At=48287,Old=[====[	return keyName and Enum.KeyCode[keyName] or nil
]====],New=[====[	local key=keyName and Enum.KeyCode[keyName]or nil
    if key and _G.TheBestSyntheticKeyUntil and os.clock()<(_G.TheBestSyntheticKeyUntil[key]or 0)then return Enum.KeyCode.Unknown end
    return key
]====]},
{At=63604,Old=[====[ local runtime={Build="v016.50 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.51 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=413457,OldBytes=5354,Prefix=[====[		function Library:CreateSlider(tabData, labelText, currentValue]====],Suffix=[====[ode.RightControl then
					ctrlPressed = false
				end
			end))
]====],New="\n"..[====[
        if type(_G.TheBestAutoParryRadiusCleanup)=="function"then pcall(_G.TheBestAutoParryRadiusCleanup)end
        if type(_G.TheBestDistancePreviewCleanup)=="function"then pcall(_G.TheBestDistancePreviewCleanup)end
        Library.DistancePreview=(function()
-- Transient slider preview. Call only from pointer drag activity, never config loading.
return function(deps)
    local player, runService = deps.Player, deps.RunService
    local clock, tasks = deps.Clock or os.clock, deps.Task or task
    local world = deps.Workspace or workspace

    local function createSphere(root, radius)
        local holder = Instance.new("Part")
        holder.Name = "TheBestSliderRadiusPreview"
        holder:SetAttribute("TheBestOwned", true)
        holder.Anchored, holder.CanCollide, holder.CanTouch, holder.CanQuery = true, false, false, false
        holder.CastShadow, holder.Transparency = false, 1
        holder.Size = Vector3.new(0.05, 0.05, 0.05)
        holder.Parent = world
        local arcs, lastRadius = {}, nil
        local color = ColorSequence.new(Color3.fromRGB(255, 58, 70))
        local quarterHandle = 0.5522847498307936
        local function addArc(center, axisU, axisV, ringRadius, startAngle, endAngle, rim)
            local normal = axisU:Cross(axisV).Unit
            local function frameAt(angle)
                local point = center + (axisU * math.cos(angle) + axisV * math.sin(angle)) * ringRadius
                local tangent = -axisU * math.sin(angle) + axisV * math.cos(angle)
                return CFrame.fromMatrix(point, tangent, normal:Cross(tangent))
            end
            local first, last = Instance.new("Attachment"), Instance.new("Attachment")
            first.Name, last.Name = "RadiusArcStart", "RadiusArcEnd"
            first.Parent, last.Parent = holder, holder
            local beam = Instance.new("Beam")
            beam.Name = rim and "RadiusRim" or "RadiusDomeArc"
            beam.Attachment0, beam.Attachment1 = first, last
            beam.Color = color
            beam.Transparency = NumberSequence.new(rim and 0.15 or 0.45)
            beam.Width0, beam.Width1 = rim and 0.10 or 0.055, rim and 0.10 or 0.055
            beam.FaceCamera, beam.LightEmission, beam.LightInfluence, beam.Segments = true, 1, 0, 16
            beam.Parent = holder
            table.insert(arcs, {first=first, last=last, beam=beam,
                firstFrame=frameAt(startAngle), lastFrame=frameAt(endAngle), handle=ringRadius * quarterHandle})
        end
        -- Reuse the V1 radius sphere: seven latitudes and four complete meridians.
        for level = -3, 3 do
            local elevation = level * math.pi / 8
            for quadrant = 0, 3 do
                addArc(Vector3.new(0, math.sin(elevation), 0), Vector3.xAxis, Vector3.zAxis,
                    math.cos(elevation), quadrant * math.pi / 2, (quadrant + 1) * math.pi / 2, level == 0)
            end
        end
        for meridian = 0, 3 do
            local angle = meridian * math.pi / 4
            for quarter = 0, 3 do
                addArc(Vector3.zero, Vector3.new(math.cos(angle), 0, math.sin(angle)), Vector3.yAxis,
                    1, quarter * math.pi / 2, (quarter + 1) * math.pi / 2, false)
            end
        end
        local renderer = {}
        function renderer.Update(currentRoot, currentRadius)
            if not holder.Parent then return false end
            if currentRadius ~= lastRadius then
                for _, arc in ipairs(arcs) do
                    arc.first.CFrame = CFrame.new(arc.firstFrame.Position * currentRadius) * arc.firstFrame.Rotation
                    arc.last.CFrame = CFrame.new(arc.lastFrame.Position * currentRadius) * arc.lastFrame.Rotation
                    arc.beam.CurveSize0, arc.beam.CurveSize1 = arc.handle * currentRadius, arc.handle * currentRadius
                end
                lastRadius = currentRadius
            end
            holder.CFrame = CFrame.new(currentRoot.Position)
            return true
        end
        function renderer.Destroy()
            holder:Destroy()
            table.clear(arcs)
        end
        renderer.Update(root, radius)
        return renderer
    end

    local newRenderer = deps.CreateRenderer or createSphere
    local api, renderer, frameConnection, shownCharacter = {}, nil, nil, nil
    local pending, generation, radius, deadline = nil, 0, nil, 0
    local dragging, destroyed = false, false
    local function cancelExpiry()
        generation = generation + 1
        if pending and tasks.cancel then pcall(tasks.cancel, pending) end
        pending = nil
    end
    local function currentRoot()
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and (character:FindFirstChild("HumanoidRootPart")
            or character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
        if not root or not root.Parent or (humanoid and humanoid.Health <= 0) then return nil end
        return root, character
    end
    function api.Hide()
        cancelExpiry()
        if frameConnection then frameConnection:Disconnect(); frameConnection = nil end
        if renderer then renderer.Destroy(); renderer = nil end
        dragging, shownCharacter, radius = false, nil, nil
    end
    local function armExpiry()
        cancelExpiry()
        local token = generation
        local function expire()
            if destroyed or token ~= generation or not renderer then return end
            local remaining = deadline - clock()
            if remaining > 0 then
                pending = tasks.delay(remaining, expire)
            else
                pending = nil
                api.Hide()
            end
        end
        pending = tasks.delay(math.max(0, deadline - clock()), expire)
    end
    function api.Show(value)
        if destroyed then return false end
        local number = tonumber(value)
        if not number or number ~= number or number <= 0 or number == math.huge then
            api.Hide()
            return false
        end
        local root, character = currentRoot()
        if not root then api.Hide(); return false end
        radius, deadline = number, clock() + 1
        if renderer and shownCharacter ~= character then api.Hide(); return false end
        if not renderer then
            renderer, shownCharacter = newRenderer(root, radius), character
            frameConnection = runService.RenderStepped:Connect(function()
                local current, currentCharacter = currentRoot()
                if not current or currentCharacter ~= shownCharacter then api.Hide(); return end
                if clock() >= deadline then api.Hide(); return end
                if renderer.Update(current, radius) == false then api.Hide() end
            end)
        else
            if renderer.Update(root, radius) == false then api.Hide(); return false end
        end
        armExpiry()
        return true
    end
    function api.SetDragging(active, value)
        if destroyed then return end
        if active == true then
            dragging = true
            if value ~= nil then api.Show(value) end
        elseif dragging then
            dragging = false
        end
    end
    function api.Destroy()
        if destroyed then return end
        destroyed = true
        api.Hide()
    end
    return api
end

end)()({Player=game:GetService("Players").LocalPlayer,RunService=game:GetService("RunService"),Workspace=game:GetService("Workspace")})
        _G.TheBestDistancePreviewCleanup=function()Library.DistancePreview.Destroy()end
		function Library:CreateSlider(tabData, labelText, currentValue, min, max, callback)
			if not tabData or not tabData.elementContainer then
				return nil
			end
			local function formatSliderValue(value)
				return string.format("%.2f", tonumber(value) or 0)
			end
			local frame = Instance.new("Frame")
			frame.Size = UDim2.new(1, 0, 0, 42)
			frame.BackgroundColor3 = T.surface
			frame.BackgroundTransparency = 0
			frame.BorderSizePixel = 0
			frame.Parent = tabData.elementContainer
			local label = Instance.new("TextLabel")
			label.Size = UDim2.new(0.72, -4, 0, 18)
			label.Position = UDim2.new(0, 4, 0, 0)
			label.BackgroundTransparency = 1
				Library.Localization.SetText(label, labelText)
			label.TextColor3 = T.text
			label.TextSize = 12
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.TextYAlignment = Enum.TextYAlignment.Center
			label.Font = Enum.Font.SourceSans
			label.Parent = frame
			local valueLabel = Instance.new("TextLabel")
			valueLabel.Size = UDim2.new(0.28, -4, 0, 18)
			valueLabel.Position = UDim2.new(0.72, 0, 0, 0)
			valueLabel.BackgroundTransparency = 1
			valueLabel.Text = formatSliderValue(currentValue or min)
			valueLabel.TextColor3 = T.text
			valueLabel.TextSize = 12
			valueLabel.TextXAlignment = Enum.TextXAlignment.Right
			valueLabel.TextYAlignment = Enum.TextYAlignment.Center
			valueLabel.Font = Enum.Font.SourceSans
			valueLabel.Parent = frame
			local sliderHitbox = Instance.new("Frame")
			sliderHitbox.Name = "SliderHitbox"
			sliderHitbox.Size = UDim2.new(1, -8, 0, 20)
			sliderHitbox.Position = UDim2.new(0, 4, 0, 20)
			sliderHitbox.BackgroundTransparency = 1
			sliderHitbox.Active = true
			sliderHitbox.Parent = frame
			local sliderBack = Instance.new("Frame")
			sliderBack.Name = "SliderBack"
			sliderBack.Size = UDim2.new(1, 0, 0, 4)
			sliderBack.Position = UDim2.new(0, 0, 0.5, -2)
			sliderBack.BackgroundColor3 = T.sliderBack
			sliderBack.BackgroundTransparency = 0
			sliderBack.BorderSizePixel = 0
			sliderBack.Parent = sliderHitbox
			local sliderCorner = Instance.new("UICorner")
			sliderCorner.CornerRadius = UDim.new(0, 2)
			sliderCorner.Parent = sliderBack
			local targetScale = math.clamp(((currentValue or min) - min) / (max - min), 0, 1)
			local fill = Instance.new("Frame")
			fill.Name = "Fill"
			fill.Size = UDim2.new(0, 0, 1, 0)
			fill.BackgroundColor3 = T.accent
			fill.BackgroundTransparency = 0
			fill.BorderSizePixel = 0
			fill.Parent = sliderBack
			fill:SetAttribute("TargetScale", targetScale)
			local fillCorner = Instance.new("UICorner")
			fillCorner.CornerRadius = UDim.new(0, 2)
			fillCorner.Parent = fill
			local knob = Instance.new("Frame")
			knob.Size = UDim2.new(0, 12, 0, 12)
			knob.Position = UDim2.new(1, -6, 0.5, -6)
			knob.BackgroundColor3 = T.accent
			knob.BackgroundTransparency = 0
			knob.BorderSizePixel = 0
			knob.Parent = fill
			local knobCorner = Instance.new("UICorner")
			knobCorner.CornerRadius = UDim.new(0, 6)
			knobCorner.Parent = knob
			local handleMotion = nil
			local function animateHandle(size)
				if handleMotion then handleMotion:Cancel() end
				handleMotion = TweenService:Create(knob,TweenInfo.new(.16,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),
					{Size=UDim2.fromOffset(size,size),Position=UDim2.new(1,-size/2,.5,-size/2)})
				handleMotion:Play()
			end
			sliderHitbox.MouseEnter:Connect(function() animateHandle(16) end)
			sliderHitbox.MouseLeave:Connect(function() animateHandle(12) end)
			local lowerLabel=tostring(labelText):lower()
            local distanceSlider=(lowerLabel:find("distance",1,true)or lowerLabel:find("radius",1,true))and not lowerLabel:find("fov",1,true)and not lowerLabel:find("circle",1,true)
            local dragging = false
			local ctrlPressed = false
			local function updateSlider(inputX)
				local rel = math.clamp((inputX - sliderHitbox.AbsolutePosition.X) / sliderHitbox.AbsoluteSize.X, 0, 1)
				local value = min + (max - min) * rel
				if ctrlPressed then
					value = math.floor(value + 0.5)
				end
				value = math.max(min, math.min(max, value))
				local newRel = (value - min) / (max - min)
				fill.Size = UDim2.new(newRel, 0, 1, 0)
				fill:SetAttribute("TargetScale", newRel)
				valueLabel.Text = formatSliderValue(value)
                if distanceSlider and dragging then Library.DistancePreview.Show(value)end
				if callback then
					callback(value)
				end
			end
			local succ, err = pcall(function()
				if callback then
					callback(currentValue or min)
				end
			end)
			if not succ then
				warn("[MENU API] Slider Error: " .. err)
			end
			sliderHitbox.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					dragging = true
                        if distanceSlider then Library.DistancePreview.SetDragging(true)end
					_G.canDrag = false
					updateSlider(input.Position.X)
					input.Changed:Connect(function()
						if input.UserInputState == Enum.UserInputState.End then
							dragging = false
                            if distanceSlider then Library.DistancePreview.SetDragging(false)end
							_G.canDrag = true
						end
					end)
				end
			end)
			table.insert(Library.RuntimeConnections, UserInputService.InputChanged:Connect(function(input)
				if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
					updateSlider(input.Position.X)
				end
			end))
			table.insert(Library.RuntimeConnections, UserInputService.InputBegan:Connect(function(input)
				if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
					ctrlPressed = true
				end
			end))
			table.insert(Library.RuntimeConnections, UserInputService.InputEnded:Connect(function(input)
				if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
					ctrlPressed = false
				end
			end))
			frame.Destroying:Connect(function()if distanceSlider then Library.DistancePreview.Hide()end end)
]====]},
{At=794235,OldBytes=11445,Prefix=[====[ local createBarrageBackend=(function()
return function(deps)
  ]====],Suffix=[====[ api.Destroy()api.Stop();destroyed=true end
    return api
end

]====],New=[====[ local actualVirtualInput=game:GetService("VirtualInputManager")
 local automationVirtualInput={SendKeyEvent=function(_,down,key,repeated,target)
  _G.TheBestSyntheticKeyUntil=_G.TheBestSyntheticKeyUntil or{}
  _G.TheBestSyntheticKeyUntil[key]=os.clock()+.25
  return actualVirtualInput:SendKeyEvent(down,key,repeated,target)
 end}
 local createBarrageBackend=(function()
return function(deps)
    local sources,config,services=deps.Sources,deps.Config,deps.Services
    local players,input,world=services.Players,services.UserInputService,services.Workspace
    local player=players.LocalPlayer
    local session,respawn,destroyed,generation=nil,nil,false,0
    local api={}
    local pauseUntil=0
    local catalog={};local edges={}
    local function namedBarrage(object)
        for _=1,5 do
            if not object then return false end
            if tostring(object.Name):lower():find("barrage",1,true)then return true end
            object=object.Parent
        end
        return false
    end
    local function remember(object)
        if object:IsA("Animation")and namedBarrage(object)then
            local id=tostring(object.AnimationId):match("%d+");if id then catalog[id]=true end
        end
    end
    local duration=tonumber(config.fullHold)
    config.fullHold=duration and duration==duration and math.clamp(duration,.2,8)or 6
    local function runtimeAnimations(track)
        local list,found={},false
        local id=track and tostring(track.Animation and track.Animation.AnimationId or""):match("%d+")
        for _,entry in ipairs(config.animations)do
            if tostring(entry.id):match("%d+")==id then found=true end
            table.insert(list,setmetatable({hold=config.fullHold,distance=config.range,facing=false},{__index=entry}))
        end
        if id and not found and(catalog[id]or namedBarrage(track)or namedBarrage(track.Animation))then
            table.insert(list,{id=id,enabled=true,delay=.1,hold=config.fullHold,distance=config.range,facing=false})
        end
        return list
    end
    local function copy(value)
        if type(value)~="table"then return value end
        local result={};for key,item in pairs(value)do result[key]=copy(item)end;return result
    end
    if type(config.animations)~="table"then config.animations=copy(deps.DefaultAnimations)end
    if type(config.barrageKey)~="string"then config.barrageKey="E"end
    config.range=math.clamp(tonumber(config.range)or 13,1,100)
    local function releaseOwned(current,key)
        if not current.owned[key]then return end
        current.owned[key]=nil
        if current.manual[key]then return end
        current.synthetic[key]=true
        current.edges[key]=current.edges[key]or{};current.edges[key].up=os.clock()
        pcall(function()services.VirtualInputManager:SendKeyEvent(false,key,false,game)end)
        current.synthetic[key]=nil
    end
    function api.Stop()
        generation+=1
        if respawn then respawn:Disconnect();respawn=nil end
        local previous=session;session=nil
        if not previous then return end
        previous.flag[5][1]=false;previous.settings.barrage=false
        for _,connection in ipairs(previous.connections)do connection:Disconnect()end
        table.clear(previous.connections)
        for key in pairs(previous.owned)do releaseOwned(previous,key)end
        table.clear(previous.holds)
    end
    function api.Start()
        if destroyed or session then return session~=nil end
        if not deps.IsEnabled()then return false end
        if os.clock()<pauseUntil then
            local token=generation
            task.delay(pauseUntil-os.clock(),function()
                if generation==token and not destroyed and deps.IsEnabled()then api.Start()end
            end)
            return false
        end
        generation+=1
        local flag={[4]=1,[5]={[1]=true}}
        local settings={ap=false,barrage=true,barrageRange=config.range,barrageKey=config.barrageKey,
            logger=false,friendNoAp=false,lag=false,autoEscape=false,autoCounter=false,
            m1Trade=false,antiTS=false,antiCounter=false,aim=false,holdMoves=false}
        local current={flag=flag,settings=settings,holds={},owned={},manual={},synthetic={},edges=edges,
            downAt={},connections={},bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session=current
        local state={pilotOwn={},blocks={},downed=setmetatable({},{__mode="k"}),clickAt=0}
        local transport={SendKeyEvent=function(_,down,key)
            if session~=current or not flag[5][1]then return end
            if not down then releaseOwned(current,key);return end
            if input:IsKeyDown(key)or current.manual[key]then return end
            current.owned[key]=true;current.downAt[key]=os.clock();current.synthetic[key]=true
            current.edges[key]=current.edges[key]or{};current.edges[key].down=os.clock()
            local ok,reason=pcall(function()services.VirtualInputManager:SendKeyEvent(true,key,false,game)end)
            current.synthetic[key]=nil
            if not ok then current.owned[key]=nil;current.holds[key]=nil;if deps.OnError then deps.OnError(tostring(reason))end end
        end}
        local keyOf=sources[1041]({upv1=settings})
        local release=sources[1053]({upv1=current.holds,upv2=transport})
        local positionRoot=sources[1480]({})
        local context={L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),
            K={[4]=1,[5]={[1]=0}},T={mine={},others={}},i={[4]=1,[5]={}},w="",j={},
            S={list={}},H={list=runtimeAnimations()},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),
            k=sources[1479]({m=players}),F=positionRoot,
            b=sources[1481]({m=positionRoot,L=player,settings=settings,o=sources[1512]({m=player})}),
            runtime=sources.Tuple,m={}}
        local canReact=context.b
        context.b=function(model,root,entry,kind)
            if next(current.owned)then return true end
            return canReact(model,root,entry,kind)
        end
        context.m[27]=function()
            if session~=current or not flag[5][1]or not deps.IsEnabled()or input:GetFocusedTextBox()then return nil end
            settings.barrageKey=config.barrageKey
            local key=keyOf()
            if not key or key==Enum.KeyCode.Unknown or current.owned[key]or current.manual[key]or input:IsKeyDown(key)then return nil end
            local character=player.Character
            local remote=character and character:FindFirstChild("RemoteEvent")
            return remote and key or nil
        end
        -- Physical E is never sunk or captured. The player can take over;
        -- only the native cancellation shortcut is filtered for automation.
        context.m[28]={InputBegan={Connect=function(_,callback)
            return input.InputBegan:Connect(function(event,...)
                if event.KeyCode~=keyOf()then callback(event,...)end
            end)
        end}}
        context.m[29]=function(key)
            if session~=current or not flag[5][1]then return end
            current.holds[key]=(current.holds[key]or 0)+1
            if current.holds[key]==1 then transport:SendKeyEvent(true,key,false,game)end
        end
        context.m[30]=function(key)
            -- A late release from a stopped activation must never affect its successor.
            if session==current and flag[5][1]and current.holds[key]then release(key)end
        end
        local handler=sources[1316](context)
        local function connect(signal,callback)
            local connection=signal:Connect(callback);table.insert(current.connections,connection);return connection
        end
        local function observe(animator,track)
            if session~=current or not flag[5][1]then return end
            if not deps.IsEnabled()then api.Stop();return end
            if input:GetFocusedTextBox()then return end
            local now=os.clock();if current.seen[track]and now-current.seen[track]<.05 then return end
            current.seen[track]=now;settings.barrageRange=config.range
            task.spawn(function()
                if session~=current then return end
                context.H.list=runtimeAnimations(track)
                local ok,reason=pcall(handler,animator,track)
                if not ok and deps.OnError then deps.OnError(tostring(reason))end
            end)
        end
        local function bind(object)
            if session~=current or not flag[5][1]or current.bound[object]then return end
            if object:IsA("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
                if object.Parent and current.bound[object.Parent]then current.bound[object.Parent]:Disconnect();current.bound[object.Parent]=nil end
            elseif object:IsA("Humanoid")and not object:FindFirstChildOfClass("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
        end
        local function synthetic(key,edge)
            local record=current.edges[key];local at=record and record[edge]
            if at then record[edge]=nil;if os.clock()-at<.25 then return true end end
            return current.synthetic[key]==true
        end
        connect(input.InputBegan,function(event,processed)
            local key=event.KeyCode
            if synthetic(key,"down")or processed or input:GetFocusedTextBox()then return end
            current.manual[key]=true
            if current.owned[key]then api.Restart()end
        end)
        connect(input.InputEnded,function(event)
            local key=event.KeyCode
            if synthetic(key,"up")then return end
            current.manual[key]=nil
            -- A physical press/release takes ownership. Never reassert a key
            -- after the player lets it go, or send an extra automatic key-up.
            local automatic=current.owned[key];current.owned[key]=nil;current.holds[key]=nil
            if automatic then api.Restart()end
        end)
        if services.ReplicatedStorage.GetDescendants then
            for _,object in ipairs(services.ReplicatedStorage:GetDescendants())do remember(object)end
        end
        if services.ReplicatedStorage.DescendantAdded then connect(services.ReplicatedStorage.DescendantAdded,remember)end
        local finisher=sources.FinisherMarker({m=state})
        local function bindEffect(remote)
            if(remote.Name=="ClientFX"or remote.Name=="ClientVFX")and remote:IsA("RemoteEvent")and not current.bound[remote]then
                current.bound[remote]=connect(remote.OnClientEvent,finisher)
            end
        end
        for _,remote in ipairs(services.ReplicatedStorage:GetChildren())do bindEffect(remote)end
        connect(services.ReplicatedStorage.ChildAdded,bindEffect)
        connect(world.DescendantAdded,bind)
        for _,object in ipairs((world:FindFirstChild("Living")or world):GetDescendants())do bind(object)end
        connect(player.CharacterRemoving,function()
            api.Stop();local token=generation
            respawn=player.CharacterAdded:Connect(function()
                if respawn then respawn:Disconnect();respawn=nil end
                task.defer(function()if generation==token and not destroyed and deps.IsEnabled()then api.Start()end end)
            end)
        end)
        return true
    end
    function api.Interrupt(untilTime)
        local owned=session~=nil and next(session.owned)~=nil
        api.Stop();pauseUntil=math.max(pauseUntil,tonumber(untilTime)or os.clock()+.2)
        api.Start()
        return owned
    end
    function api.Refresh()if deps.IsEnabled()then return api.Start()end;api.Stop();return false end
    function api.Restart()api.Stop();return api.Refresh()end
    function api.IsActive()return session~=nil end
    function api.Destroy()api.Stop();destroyed=true end
    return api
end


]====]},
{At=810844,OldBytes=9936,Prefix=[====[   Workspace=game:GetService("Workspace"),ReplicatedStorage=game]====],Suffix=[====[r})}),
            m={[23]=tap,[24]=run},runtime=sources.Tuple}
]====],New=[====[   Workspace=game:GetService("Workspace"),ReplicatedStorage=game:GetService("ReplicatedStorage"),VirtualInputManager=automationVirtualInput},
  IsEnabled=function()return _G.Config.autoBarrageEnabled==true end,
  OnError=function(reason)warn("[TheBest Auto Barrage] "..reason)end})
 AutoParry._interruptBarrage=function(untilTime)
  local automatic=barrage.Interrupt(untilTime)
  local name=_G.Config.autoBarrageSettings.barrageKey
  local ok,key=pcall(function()return Enum.KeyCode[name]end)
  if not ok or not key or key==Enum.KeyCode.Unknown then key=Enum.KeyCode.E end
  local character=game:GetService("Players").LocalPlayer.Character
  local remote=character and character:FindFirstChild("RemoteEvent")
  if not automatic and remote then pcall(function()remote:FireServer("InputEnded",{Input=key})end)end
  pcall(function()game:GetService("VirtualInputManager"):SendKeyEvent(false,key,false,game)end)
 end
 local previousDestroy=AutoParry.Destroy
 AutoParry.Destroy=function()
  barrage.Destroy()
  if _G.TheBestAutoBarrageCleanup==barrage.Destroy then _G.TheBestAutoBarrageCleanup=nil end
  return previousDestroy()
 end
 _G.TheBestAutoBarrageCleanup=barrage.Destroy
 createBarrageControls({Library=Library,Section=_G.TheBestFunctionSections.autoBarrage,
  RootConfig=_G.Config,Config=_G.Config.autoBarrageSettings,Backend=barrage,Save=SaveConfig})
 local controls=createControls({Library=Library,Section=autoParrySection,Config=_G.Config,
  BackendV1=AutoParry,BackendV2=v2,Save=SaveConfig})

 local newCooldownReservations=(function()
return function(deps)
    local clock,tasks=deps.Clock or os.clock,deps.Task or task
    local pending,proxies={},setmetatable({},{__mode="k"})
    local api={}
    function api.Drop(key)pending[key]=nil end
    function api.CancelAll()table.clear(pending)end
    function api.ShouldPress(key)
        local item=pending[key]
        return not item or item.raw[item.index]==item.before or(item.raw[item.index]or 0)<=clock()
    end
    function api.Commit(key)
        local item=pending[key];pending[key]=nil
        if item then item.raw[item.index]=item.deadline end
    end
    function api.Wrap(raw,keyFor,lifetime)
        if proxies[raw]then return proxies[raw]end
        local proxy=setmetatable({},{
            __index=function(_,index)
                local key=keyFor(index);local item=key and pending[key]
                if item and item.raw==raw and item.index==index then return math.huge end
                return raw[index]
            end,
            __newindex=function(_,index,deadline)
                local key=keyFor(index)
                if not key then return end
                local item={raw=raw,index=index,before=raw[index],deadline=deadline}
                pending[key]=item
                local ttl=lifetime and lifetime(index,deadline)or 1
                tasks.delay(math.clamp(tonumber(ttl)or 1,.5,12),function()
                    if pending[key]==item then pending[key]=nil end
                end)
            end,
        })
        proxies[raw]=proxy;return proxy
    end
    return api
end

end)()
 local createCountersBackend=(function()
return function(deps)
    local sources,config,anti,services=deps.Sources,deps.Config,deps.AntiConfig,deps.Services
    local players,input,world,run=services.Players,services.UserInputService,services.Workspace,services.RunService
    local player=players.LocalPlayer
    local session,respawn,destroyed,generation=nil,nil,false,0
    local views={};local cooldowns={ready={0,0,0},readyOf=setmetatable({},{__mode="k"})}
    local api={}
    local function copy(value)
        if type(value)~="table"then return value end
        local result={};for key,item in pairs(value)do result[key]=copy(item)end;return result
    end
    local function emptyPreset()return {key1="None",key2="None",key3="None",cd1=15,cd2=15,cd3=15,slot="None",away=.5}end
    api.EmptyPreset=emptyPreset
    if type(config.presets)~="table"then config.presets={}end
    if type(config.presets.Default)~="table"then config.presets.Default=emptyPreset()end
    if not config.presets[config.activePreset]then config.activePreset="Default"end
    if type(config.standPresets)~="table"then config.standPresets={}end
    if type(config.specPresets)~="table"then config.specPresets={}end
    config.range=math.clamp(tonumber(config.range)or 20,1,100)
    if type(anti.animations)~="table"then anti.animations=copy(deps.AntiDefaults)end
    anti.angle=math.clamp(tonumber(anti.angle)or 150,30,180)
    anti.sharpness=math.clamp(tonumber(anti.sharpness)or 10,1,10)
    if type(anti.onlyWhileAttacking)~="boolean"then anti.onlyWhileAttacking=true end
    function api.GetLoadout()
        local stats=player:FindFirstChild("PlayerStats")
        local function value(name)
            local node=stats and stats:FindFirstChild(name)
            return node and tostring(node.Value)or"None"
        end
        return value("Stand"),value("Spec")
    end
    local function resolved()
        local stand,spec=api.GetLoadout()
        local standPreset=config.standPresets[stand]or config.activePreset
        if not config.presets[standPreset]then standPreset="Default"end
        local specPreset=config.specPresets[spec]
        if not config.presets[specPreset]then specPreset=nil end
        return standPreset,specPreset
    end
    api.ResolvedPresets=resolved
    local function view(role,name)
        local id=role..":"..name
        if not views[id]then
            views[id]=setmetatable({name=name,specs=role=="spec"},{__index=function(_,key)
                local preset=config.presets[name]or config.presets.Default
                return preset[key]
            end})
        end
        return views[id]
    end
    local function getRoot()
        local character=player.Character
        return character and character:FindFirstChild("HumanoidRootPart")
    end
    local function humanoid()
        local character=player.Character
        return character and character:FindFirstChildOfClass("Humanoid")
    end
    local function releaseOwned(current,key)
        local record=current.owned[key];current.owned[key]=nil
        if not record then return end
        if record.virtual then pcall(function()services.VirtualInputManager:SendKeyEvent(false,key,false,game)end)
        elseif not input:IsKeyDown(key)then pcall(function()record.remote:FireServer("InputEnded",{Input=key})end)end
    end
    function api.Stop()
        generation+=1
        if respawn then respawn:Disconnect();respawn=nil end
        local previous=session;session=nil
        if not previous then return end
        previous.flag[5][1]=false;previous.reservations.CancelAll()
        previous.settings.autoCounter,previous.settings.antiCounter=false,false
        for _,connection in ipairs(previous.connections)do connection:Disconnect()end
        table.clear(previous.connections)
        pcall(function()run:UnbindFromRenderStep("TheBest_AntiCounter")end)
        pcall(function()run:UnbindFromRenderStep("TheBest_AntiCounterCam")end)
        pcall(previous.cleanup,previous.humanoid or humanoid())
        previous.rotation[5][1]=nil
        for key in pairs(previous.owned)do releaseOwned(previous,key)end
    end
    function api.Start()
        if destroyed or session then return session~=nil end
        if not(deps.AutoEnabled()or deps.AntiEnabled())then return false end
        generation+=1
        local flag={[4]=1,[5]={[1]=true}}
        local settings={ap=false,barrage=false,autoCounter=deps.AutoEnabled(),antiCounter=deps.AntiEnabled(),
            counterDist=config.range,counterAngle=anti.angle,counterSharp=anti.sharpness,
            m1Aim=false,logger=false,friendNoAp=false,lag=false,autoEscape=false,m1Trade=false,
            antiTS=false,aim=false,holdMoves=false}
        local rotation={[4]=1,[5]={}}
        local attackClock={[4]=1,[5]={[1]=-math.huge}}
        local state={pilotOwn={},blocks={},counterUntil=0,clickAt=0,dodgeUntil=0,
            ready=cooldowns.ready,readyOf=cooldowns.readyOf}
        local reservations=deps.NewCooldown({Clock=os.clock,Task=task})
        local rawCounterReady=sources.CounterReady({m=state})
        state.counterReady=function(preset)return reservations.Wrap(rawCounterReady(preset),function(index)return preset["key"..index]end)end
        state.countersNow=function()
            local a,b=resolved();local result={view("stand",a)}
            if b then table.insert(result,view("spec",b))end
            return result
        end
        state.DIGITS={[0]=Enum.KeyCode.Zero,Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,
            Enum.KeyCode.Four,Enum.KeyCode.Five,Enum.KeyCode.Six,Enum.KeyCode.Seven,Enum.KeyCode.Eight,Enum.KeyCode.Nine}
        state.letGoF=function()return deps.PrepareCounter(state.counterUntil)end
        local current={flag=flag,settings=settings,rotation=rotation,owned={},connections={},
            mask=(settings.autoCounter and 1 or 0)+(settings.antiCounter and 2 or 0),
            bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session=current;current.reservations=reservations
        local yaw=sources.CounterYaw({})
        local rawCamera=sources.CounterCamera({m=yaw})
        local function setCamera(a,b)
            local camera=world.CurrentCamera
            if camera and camera.CFrame and camera.Focus then rawCamera(a,b)end
        end
        local cleanup=sources.CounterCleanup({m=rotation,L=getRoot,c=setCamera,o=yaw})
        current.cleanup=cleanup
        local apply=sources.CounterApply({m=flag,L=rotation,c=getRoot,o=setCamera})
        local frame=sources.AntiCounterFrame({m=player,L=state,c=flag,o=cleanup,u={[5]=run},
            K=settings,T=input,w=function()end,i={[4]=1,[5]={[1]=false}},j=rotation,g=attackClock,
            O=function()return anti.onlyWhileAttacking==false end,S=yaw,l=services.UserGameSettings or{},s=apply})
        local function tap(key,duration)
            local keyName=type(key)=="string"and key or key and key.Name or"Unknown"
            if session~=current or not flag[5][1]or not deps.AutoEnabled()or input:GetFocusedTextBox()
                or key==Enum.KeyCode.Unknown or input:IsKeyDown(key)or not reservations.ShouldPress(keyName)then reservations.Drop(keyName);return end
            local character=player.Character
            local human=humanoid();if not character or human and human.Health<=0 then reservations.Drop(keyName);return end
            local virtual=false
            for _,digit in pairs(state.DIGITS)do if key==digit then virtual=true;break end end
            local remote=character:FindFirstChild("RemoteEvent")
            if not virtual and not remote then reservations.Drop(keyName);return end
            local record={remote=remote,virtual=virtual};current.owned[key]=record
            local ok,reason=pcall(function()
                if virtual then services.VirtualInputManager:SendKeyEvent(true,key,false,game)
                else remote:FireServer("InputBegan",{Input=key})end
            end)
            if not ok then reservations.Drop(keyName);current.owned[key]=nil;if deps.OnError then deps.OnError(tostring(reason))end;return end
            reservations.Commit(keyName)
            task.wait(math.clamp(tonumber(duration)or .05,.01,1))
            if session==current and current.owned[key]==record then releaseOwned(current,key)end
        end
        local rootOf=sources[1480]({})
        local context={L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),K=attackClock,
            T={mine=setmetatable({},{__mode="k"}),others=setmetatable({},{__mode="k"})},i={[4]=1,[5]={}},
            w="",j=setmetatable({},{__mode="k"}),S={list=deps.AttackList()},H={list={}},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),k=sources[1479]({m=players}),F=rootOf,
            b=sources[1481]({m=rootOf,L=player,settings=settings,o=sources[1512]({m=player})}),
            m={[23]=tap,[24]=run},runtime=sources.Tuple}
        local match=context.O
        context.O=function(list,id)
            local entry=match(list,id)
            if entry and list==context.S then return setmetatable({counterDist=config.range},{__index=entry})end
            return entry
        end
]====]},
{At=830077,OldBytes=882,Prefix=[====[ local counters=createCountersBackend({Sources=sources,Config=_G]====],Suffix=[====[dPilotEnabled==true or _G.Config.classicPilotEnabled==true end,
]====],New=[====[ local counters=createCountersBackend({NewCooldown=newCooldownReservations,Sources=sources,Config=_G.Config.autoCounterSettings,AntiConfig=_G.Config.antiCounterSettings,AntiDefaults=antiDefaults,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),
   Workspace=game:GetService("Workspace"),RunService=game:GetService("RunService"),VirtualInputManager=automationVirtualInput,
   UserGameSettings=settingsOk and userSettings or{}},
  GetCounterUntil=function()return AutoParry._counterPriorityUntil or 0 end,
  AutoEnabled=function()return _G.Config.autoCounterEnabled==true end,AntiEnabled=function()return _G.Config.antiCounterEnabled==true end,
  AttackList=function()return _G.Config.autoParryV2.animations end,
]====]},
{At=835134,OldBytes=4519,Prefix=[====[        previous.flag[5][1]=false;previous.settings.m1Trade=fals]====],Suffix=[====[u={services.Stats,player}}),m={[24]=run},runtime=sources.Tuple}
]====],New=[====[        previous.flag[5][1]=false;previous.reservations.CancelAll();previous.settings.m1Trade=false;previous.settings.autoEscape=false
        for _,connection in ipairs(previous.connections)do connection:Disconnect()end
        releaseM1(previous)
        for key in pairs(previous.skills)do releaseSkill(previous,key)end
    end
    function api.Start()
        if destroyed or session then return session~=nil end
        if not(deps.TradingEnabled()or deps.EscapeEnabled())then return false end
        generation+=1
        local flag={[4]=1,[5]={[1]=true}}
        local settings={m1Trade=deps.TradingEnabled(),autoEscape=deps.EscapeEnabled(),m1Range=config.range,m1FirstRange=config.firstRange,
            pingAdapt=escape.pingAdapt,pingMul=escape.pingMul,escapePresets={},ap=false,barrage=false,autoCounter=false,antiCounter=false,
            m1Aim=false,logger=false,friendNoAp=false,lag=false,antiTS=false,aim=false,holdMoves=false}
        local reservations=deps.NewCooldown({Clock=os.clock,Task=task})
        local state={pilotOwn={},blocks={},counterUntil=0,m1Until=0,clickAt=-math.huge,escapeReady=escapeReady,
            m1={list=config.animations},escape={list=escape.animations}}
        state.aimSwing=deps.AimAnimation
        local current={flag=flag,settings=settings,state=state,skills={},connections={},
            mask=(settings.m1Trade and 1 or 0)+(settings.autoEscape and 2 or 0),
            bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session=current;current.reservations=reservations
        local function pause(kind)
            if not active(current)then return false end
            return deps.PrepareCounter(math.max(state.counterUntil,state.m1Until),kind or"m1")
        end
        state.letGoF=pause
        state.myStand=api.GetStand
        state.presetFor=function()return escape.presets[api.ResolvedPreset()]end
        state.presetDefault=function()return escape.presets.Default end
        state.ESCAPE={}
        state.escapeReady=reservations.Wrap(escapeReady,function(key)return key end,function(key,deadline)
            local p=escape.presets[api.ResolvedPreset()]
            local cooldown=key==p.key and p.cd or p.cd2
            return deadline-os.clock()-(tonumber(cooldown)or 0)+.5
        end)
        local function tap(key)
            local keyName=type(key)=="string"and key or key and key.Name or"Unknown"
            if not key or key==Enum.KeyCode.Unknown or not deps.EscapeEnabled()or not active(current)or input:IsKeyDown(key)or not reservations.ShouldPress(keyName)then reservations.Drop(keyName);return end
            local character=player.Character;local remote=character and character:FindFirstChild("RemoteEvent")
            if not remote or current.skills[key]then reservations.Drop(keyName);return end
            current.skills[key]=remote
            local ok,reason=pcall(function()remote:FireServer("InputBegan",{Input=key})end)
            if not ok then reservations.Drop(keyName);current.skills[key]=nil;if deps.OnError then deps.OnError(tostring(reason))end;return end
            reservations.Commit(keyName)
            task.wait(.05)
            if session==current then releaseSkill(current,key)end
        end
        -- The original VM1033 skip body is damaged. This explicit host adapter
        -- invokes the player's assigned evade skills without position spoofing.
        state.skip=function(_,first,second)
            if not active(current)or not deps.EscapeEnabled()then return end
            releaseM1(current);pause("escape")
            if first then tap(first)end
            if second and second~=first then tap(second)end
        end
        local proxyRemote={}
        function proxyRemote:FireServer(action,details)
            if action~="HoldAttack"then return end
            if details.Bool then
                if not active(current)or not deps.TradingEnabled()or current.m1Remote
                    or input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)then return end
                if deps.GetPriorityUntil and os.clock()<deps.GetPriorityUntil()or not deps.GetPriorityUntil and deps.GetCounterUntil and os.clock()<deps.GetCounterUntil()and state.m1Until<deps.GetCounterUntil()then return end
                local character=player.Character;local remote=character and character:FindFirstChild("RemoteEvent")
                if not remote then return end
                current.m1Remote=remote;remote:FireServer(action,details)
            elseif session==current then releaseM1(current)end
        end
        local playerProxy={}
        local rootOf=sources[1480]({})
        local context={L=flag,settings=settings,o=state,l=playerProxy,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),K={[4]=1,[5]={[1]=0}},
            T={mine={},others={}},i={[4]=1,[5]={}},w="",j={},S={list={}},H={list={}},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),k=sources[1479]({m=players}),F=rootOf,
            b=sources[1481]({m=rootOf,L=player,settings=settings,o=sources[1512]({m=player})}),
            J=sources[1378]({u={services.Stats,player}}),m={[24]=run},runtime=sources.Tuple}
        local match=context.O
        context.O=function(list,id)
            local entry=match(list,id)
            if entry and list==state.m1 then return setmetatable({distance=math.max(config.range,config.firstRange)},{__index=entry})end
            return entry
        end
]====]},
{At=852693,OldBytes=796,Prefix=[====[ local trading=createTradingBackend({Sources=sources,Config=_G.C]====],Suffix=[====[dPilotEnabled==true or _G.Config.classicPilotEnabled==true end,
]====],New=[====[ local trading=createTradingBackend({NewCooldown=newCooldownReservations,Sources=sources,Config=_G.Config.m1TradingSettings,EscapeConfig=_G.Config.autoEscapeSettings,Defaults=tradingDefaults,
  Services={Players=game:GetService("Players"),UserInputService=game:GetService("UserInputService"),Workspace=game:GetService("Workspace"),RunService=game:GetService("RunService"),Stats=game:GetService("Stats")},
  TradingEnabled=function()return _G.Config.m1TradingEnabled==true end,EscapeEnabled=function()return _G.Config.autoEscapeEnabled==true end,
  GetCounterUntil=function()return AutoParry._counterUntil or 0 end,
  GetPriorityUntil=function()return AutoParry._counterPriorityUntil or 0 end,
]====]},
{At=866486,OldBytes=7471,Prefix=[====[  IsRotationBusy=function()return _G.Config.antiCounterEnabled==]====],Suffix=[====[usGui.Destroying:Connect(cleanup))
			end
			updateDome()
		end
]====],New=[====[  MovementBusy=function()return counters.IsTurning()end,
  IsRotationBusy=function()return _G.Config.antiCounterEnabled==true end,OnError=function(reason)warn("[TheBest Aim] "..reason)end})
 _G.TheBestAimV2=aim
 _G.TheBestAimV2CreateControls=createAimControls
 _G.TheBestAimV2Cleanup=function()
  aim.Destroy()
  if _G.TheBestAimV2==aim then _G.TheBestAimV2=nil;_G.TheBestAimV2CreateControls=nil;_G.TheBestAimV2Cleanup=nil end
 end
 table.insert(Library.RuntimeConnections,activeMainUI.ScreenGui.Destroying:Connect(_G.TheBestAimV2Cleanup))
 installBlockReset({AutoParry=AutoParry,Library=Library,Section=_G.TheBestFunctionSections.blockReset,
  Config=_G.Config,Player=game:GetService("Players").LocalPlayer,Input=game:GetService("UserInputService"),
  VirtualInputManager=automationVirtualInput,GetKey=function()return getKey("blockReset")end,
  IsCurrent=function()return _G.AutoParry==AutoParry end})
 return controls
end)()
		if _G.Config.autoParryEnabled == true then AutoParry.Start() end
		do
		local parryToggleControl = Library:CreateToggle(autoParrySection, "Enable Auto Parry", _G.Config.autoParryEnabled, function(state)
			_G.Config.autoParryEnabled = state
			SaveConfig()
			if state then
				_G.AutoParry.Start()
			else
				_G.AutoParry.Stop()
			end
		end)
			table.insert(Library.RuntimeConnections, UserInputService.InputBegan:Connect(function(input, processed)
				if _G.TheBestBuildingUI or _G.TheBestCapturingKeybind
					or UserInputService:GetFocusedTextBox()
					or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
				local binding = getKey("autoParry")
				if binding == Enum.KeyCode.Unknown or input.KeyCode ~= binding then return end
				parryToggleControl.SetState(not (_G.Config.autoParryEnabled == true), true)
			end))
		end
		Library:CreateToggle(autoParrySection, "Parry Selected Target Only", _G.Config.autoParryTargetOnly, function(state)
			_G.Config.autoParryTargetOnly = state
			SaveConfig()
		end)
		Library:CreateSlider(autoParrySection, "Parry Radius", _G.Config.autoParryRadius, 1, 50, function(val)
			_G.Config.autoParryRadius = math.floor(val)
			PARRY_CONFIG.radius = _G.Config.autoParryRadius
			SaveConfig()
		end)

]====]},
{At=1051204,Old=[====[]====],New=[====[        local node=object
        for _=1,8 do
            if not node then break end
            if type(node.GetAttribute)=="function"and node:GetAttribute("TheBestOwned")==true then return false end
            node=node.Parent
        end
]====]},
{At=1058000,Old=[====[                        K.Enabled=false;
]====],New=[====[                        __TheBestOptimizationContext.m("fx",K,"Enabled",false);
]====]},
{At=3231821,Old=[====[						"TheBestColosseumMarkersCleanup", "TheBestAutoParryRadiusCleanup", "TheBestAutoPlayerCleanup", "TheBestMiscTeleportCleanup", "TheBestHitboxManagerCleanup",
]====],New=[====[						"TheBestColosseumMarkersCleanup", "TheBestAutoParryRadiusCleanup", "TheBestDistancePreviewCleanup", "TheBestAutoPlayerCleanup", "TheBestMiscTeleportCleanup", "TheBestHitboxManagerCleanup",
]====]},
{At=3360406,Old=[====[  if input.UserInputType==Enum.UserInputType.Keyboard then notices.Input(input.KeyCode.Name,processed) end
]====],New=[====[  if input.UserInputType==Enum.UserInputType.Keyboard and(not _G.TheBestSyntheticKeyUntil or os.clock()>=(_G.TheBestSyntheticKeyUntil[input.KeyCode]or 0))then notices.Input(input.KeyCode.Name,processed)end
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyCombatRadiusPatch(main)
local function applyAntiDurationPatch(source)
 assert(#source==3372901,"TheBest parry patch: unexpected source size")
 local edits={{At=63754,Old=[====[ local runtime={Build="v016.51 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.52 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=334325,Old=[====[]====],New=[====[russian["Turn away time (seconds)"]="Время отвода (сек)"
]====]},
{At=824338,Old=[====[]====],New=[====[    local duration=tonumber(anti.duration)
    anti.duration=duration and duration==duration and math.clamp(duration,.2,5)or 1
]====]},
{At=832188,Old=[====[]====],New=[====[            if entry and list==state.anti then return setmetatable({stay=anti.duration},{__index=entry})end
]====]},
{At=840231,Old=[====[    Library:CreateStatusLabel(antiSection,"Ready counter animations and turn timings are used.")
]====],New=[====[    Library:CreateSlider(antiSection,"Turn away time (seconds)",anti.duration,.2,5,function(value)if ready then anti.duration=value;deps.Save()end end)
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyAntiDurationPatch(main)
local function applyAntiTimingPatch(source)
 assert(#source==3373262,"TheBest parry patch: unexpected source size")
 local edits={{At=63754,Old=[====[ local runtime={Build="v016.52 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.53 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=829894,OldBytes=5344,Prefix=[====[            O=function()return anti.onlyWhileAttacking==false en]====],Suffix=[====[rned=true;deps.OnError(tostring(reason))end end
        end)end
]====],New=[====[            O=function()
                if anti.onlyWhileAttacking==false or os.clock()-state.clickAt<.2 then return true end
                for track in pairs(current.mine or {})do
                    if track.IsPlaying then
                        local id=tostring(track.Animation and track.Animation.AnimationId or ""):match("%d+")
                        local name=tostring(track.Name):lower()
                        if id and current.match(current.attackList,id) or name:find("barrage",1,true)then return true end
                    end
                end
                return false
            end,S=yaw,l=services.UserGameSettings or{},s=apply})
        local function tap(key,duration)
            local keyName=type(key)=="string"and key or key and key.Name or"Unknown"
            if session~=current or not flag[5][1]or not deps.AutoEnabled()or input:GetFocusedTextBox()
                or key==Enum.KeyCode.Unknown or input:IsKeyDown(key)or not reservations.ShouldPress(keyName)then reservations.Drop(keyName);return end
            local character=player.Character
            local human=humanoid();if not character or human and human.Health<=0 then reservations.Drop(keyName);return end
            local virtual=false
            for _,digit in pairs(state.DIGITS)do if key==digit then virtual=true;break end end
            local remote=character:FindFirstChild("RemoteEvent")
            if not virtual and not remote then reservations.Drop(keyName);return end
            local record={remote=remote,virtual=virtual};current.owned[key]=record
            local ok,reason=pcall(function()
                if virtual then services.VirtualInputManager:SendKeyEvent(true,key,false,game)
                else remote:FireServer("InputBegan",{Input=key})end
            end)
            if not ok then reservations.Drop(keyName);current.owned[key]=nil;if deps.OnError then deps.OnError(tostring(reason))end;return end
            reservations.Commit(keyName)
            task.wait(math.clamp(tonumber(duration)or .05,.01,1))
            if session==current and current.owned[key]==record then releaseOwned(current,key)end
        end
        local rootOf=sources[1480]({})
        local context={L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),K=attackClock,
            T={mine=setmetatable({},{__mode="k"}),others=setmetatable({},{__mode="k"})},i={[4]=1,[5]={}},
            w="",j=setmetatable({},{__mode="k"}),S={list=deps.AttackList()},H={list={}},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),k=sources[1479]({m=players}),F=rootOf,
            b=sources[1481]({m=rootOf,L=player,settings=settings,o=sources[1512]({m=player})}),
            m={[23]=tap,[24]=run},runtime=sources.Tuple}
        local match=context.O
        context.O=function(list,id)
            local entry=match(list,id)
            if entry and list==context.S then return setmetatable({counterDist=config.range},{__index=entry})end
            if entry and list==state.anti then return setmetatable({stay=anti.duration},{__index=entry})end
            return entry
        end
        state.anti={list=anti.animations}
        current.mine,current.attackList,current.match=context.T.mine,context.S,context.O
        local handler=sources[1316](context)
        local function sync()
            settings.autoCounter,settings.antiCounter=deps.AutoEnabled(),deps.AntiEnabled()
            if deps.GetCounterUntil then state.counterUntil=math.max(state.counterUntil,deps.GetCounterUntil())end
            settings.counterDist,settings.counterAngle,settings.counterSharp=config.range,anti.angle,anti.sharpness
            state.pilot=deps.MovementBusy and deps.MovementBusy()or false
            state.anti.list=anti.animations;context.S.list=deps.AttackList()
        end
        local function connect(signal,callback)
            local connection=signal:Connect(callback);table.insert(current.connections,connection);return connection
        end
        local function turn(delta)
            if session~=current then return end
            sync()
            local human=humanoid();current.humanoid=human
            if not settings.antiCounter or not world.CurrentCamera or input:GetFocusedTextBox()
                or not human or human.Health<=0 or state.pilot then pcall(cleanup,human);return end
            -- A confirmed counter needs its first evasive turn immediately.
            -- Keep any saved smoothing only for subsequent target tracking.
            local sharp=settings.counterSharp
            if not rotation[5][1]then settings.counterSharp=10 end
            local ok,reason=pcall(frame,delta)
            settings.counterSharp=sharp
            if not ok then pcall(cleanup,human);if not current.frameWarned and deps.OnError then current.frameWarned=true;deps.OnError(tostring(reason))end end
        end
        local function observe(animator,track)
            if session~=current or not flag[5][1]or input:GetFocusedTextBox()then return end
            sync();if state.pilot then return end
            local now=os.clock();if current.seen[track]and now-current.seen[track]<.05 then return end
            current.seen[track]=now
            task.spawn(function()
                if session~=current then return end
                sync()
                local ok,reason=pcall(handler,animator,track)
                if not ok and deps.OnError then deps.OnError(tostring(reason))end
                if ok and settings.antiCounter and state.dodgeFrom and os.clock()<state.dodgeUntil then turn(0)end
            end)
        end
        local function bind(object)
            if session~=current or current.bound[object]then return end
            if object:IsA("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
                if object.Parent and current.bound[object.Parent]then current.bound[object.Parent]:Disconnect();current.bound[object.Parent]=nil end
            elseif object:IsA("Humanoid")and not object:FindFirstChildOfClass("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
        end
        if settings.antiCounter then run:BindToRenderStep("TheBest_AntiCounter",Enum.RenderPriority.Camera.Value+1,turn)end
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyAntiTimingPatch(main)
local function applyParryRollbackPatch(source)
 assert(#source==3374344,"TheBest parry patch: unexpected source size")
 local edits={{At=63754,Old=[====[ local runtime={Build="v016.53 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.54 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=713818,Old=[====[            c=__TheBestParryContext.settings.pingAdapt and __TheBestParryContext.J(math.min(table.unpack(K)))*__TheBestParryContext.settings.pingMul or 0;
]====],New=[====[            c=__TheBestParryContext.settings.pingAdapt and __TheBestParryContext.J()*__TheBestParryContext.settings.pingMul or 0;
]====]},
{At=764224,OldBytes=7278,Prefix=[====[    -- The saved multiplier is retained for profile compatibilit]====],Suffix=[====[dapt,settings.pingMul = config.facingEnabled,config.pingAdapt,1
]====],New=[====[    config.pingMul = math.clamp(tonumber(config.pingMul) or 1, 0, 2)

    local function warnOnce(state, reason)
        if not state.warned then
            state.warned = true
            if deps.OnError then deps.OnError(tostring(reason)) end
        end
    end
    function api.Stop()
        generation+=1
        if respawnConnection then respawnConnection:Disconnect();respawnConnection=nil end
        local previous = session
        session = nil
        if not previous then return end
        -- Every activation has its own flag and capture objects. A later Start
        -- cannot resurrect delayed callbacks from an earlier activation.
        previous.flag[5][1] = false
        previous.settings.ap = false
        previous.pressContext.upv3 = false
        previous.block.gen += 1
        for _, connection in pairs(previous.connections) do connection:Disconnect() end
        table.clear(previous.connections)
        if previous.block.down and not previous.block.mine then
            pcall(previous.state.sendF, false)
        end
        table.clear(previous.holds)
    end
    function api.Start()
        if destroyed or session then return session ~= nil end
        if deps.IsEnabled and not deps.IsEnabled() then return false end
        generation+=1
        local flag = {[4]=1,[5]={[1]=true}}
        local settings = {
            ap=true, facingEnabled=config.facingEnabled, pingAdapt=config.pingAdapt,
            pingMul=config.pingMul, logger=false, friendNoAp=false, lag=false,
            autoEscape=false, autoCounter=false, m1Trade=false, antiTS=false,
            antiCounter=false, barrage=false, aim=false, holdMoves=false,
        }
        local manualF = input:IsKeyDown(Enum.KeyCode.F)
        local block = {gen=0,down=manualF,mine=manualF,upAt=-math.huge,sent={[true]=-math.huge,[false]=-math.huge}}
        local holds, history = {}, {[true]={},[false]={}}
        local state = {pilotOwn={},blocks={},downed={},counterUntil=deps.GetCounterUntil and deps.GetCounterUntil()or 0,m1Until=0,
            guardUntil=0,clickAt=0,F_GAP=0.06}
        -- Use The Best's existing game block transport. No synthetic F events
        -- are injected into InputBegan, so physical F retains its ownership.
        local transport={SendKeyEvent=function(_,down,key)
            assert(key==Enum.KeyCode.F,"Unexpected parry input")
            local character=player.Character
            local remote=character and character:FindFirstChild("RemoteEvent")
            if down and deps.BeforeParry then
                local ok,reason=pcall(deps.BeforeParry,math.max(state.parryUntil or 0,os.clock()+.1))
                if not ok then warnOnce(session or{},reason)end
            end
            if remote then remote:FireServer(down and "StartBlocking" or "StopBlocking",nil)end
        end}
        local sendContext = {upv1=block,upv2=function(down)
            local list = history[down]
            if #list >= 32 then table.remove(list,1) end
            return list
        end,upv3=transport,upv4=Enum.KeyCode.F}
        state.sendF = sources[1050](sendContext)
        state.ownF = sources[1049]({upv1=block,upv2=holds,upv3=Enum.KeyCode.F})
        state.letGoF = sources[1047]({upv1=block,upv2=holds,upv3=Enum.KeyCode.F,upv4=state})
        local pressContext = {upv1=block,upv2=state.F_GAP,upv3=true,
            upv4=holds,upv5=Enum.KeyCode.F,upv6=state}
        local nativePress=sources[1046](pressContext)
        state.pressF=function(untilTime)state.parryUntil=untilTime;return nativePress(untilTime)end
        local positionRoot = sources[1480]({})
        local context = {
            L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),
            K={[4]=1,[5]={[1]=0}},T={mine={},others={}},i={[4]=1,[5]={}},
            w="",j={},S={list=config.animations},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),
            k=sources[1479]({m=players}),F=positionRoot,
            b=sources[1481]({m=positionRoot,L=player,settings=settings,o=sources[1512]({m=player})}),
            J=sources[1378]({u={services.Stats,player}}),
            e=sources[1482]({m=sources[1513]({})}),runtime=sources.Tuple,
        }
        local handler = sources[1316](context)
        local current = {flag=flag,settings=settings,block=block,holds=holds,
            state=state,pressContext=pressContext,connections={},
            bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session = current
        local function connect(signal, callback)
            local connection = signal:Connect(callback)
            table.insert(current.connections,connection)
            return connection
        end
        local function observe(animator, track)
            if session ~= current or not flag[5][1] then return end
            if deps.IsEnabled and not deps.IsEnabled() then api.Stop(); return end
            if input:GetFocusedTextBox() then return end
            local now = os.clock()
            if current.seen[track] and now-current.seen[track] < 0.05 then return end
            current.seen[track] = now
            settings.facingEnabled,settings.pingAdapt,settings.pingMul = config.facingEnabled,config.pingAdapt,config.pingMul
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest parry patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyParryRollbackPatch(main)
local function applyPvpHudPatch(source)
 assert(#source==3372356,"TheBest PvP/HUD patch: unexpected source size")
 local edits={{At=63754,Old=[====[ local runtime={Build="v016.54 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.55 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=316497,Old=[====[]====],New=[====[russian["PvP"]="PvP"
russian["Hide settings"]="Скрыть настройки"
]====]},
{At=377945,Old=[====[]====],New=[====[			Library.PvPGroup=nil;Library.PvPGroupLayouts={}
]====]},
{At=392964,Old=[====[]====],New=[====[                local grouped=Library.PvPGroupLayouts and Library.PvPGroupLayouts[functionFrame]
                if grouped then grouped();return end
]====]},
{At=449762,OldBytes=280,Prefix=[====[			return {
				SetText = function(newText)
					Library.Localiz]====],Suffix=[====[:LayoutFunctionTabs(tabData.classLabel)
					end)
				end,
			}
]====],New=[====[            local control
            control = {Frame=frame,Activate=callback,EnglishText=text,
                SetText = function(newText)
                    control.EnglishText=newText
                    Library.Localization.SetText(button, newText)
				end,
				SetVisible = function(visible)
					frame.Visible = visible == true
					task.defer(function()
						Library:LayoutFunctionTabs(tabData.classLabel)
					end)
				end,
			}
            if text=="Advanced Settings"then tabData.AdvancedControl=control end
            return control
]====]},
{At=470066,Old=[====[]====],New=[====[				Library.PvPGroup=nil;Library.PvPGroupLayouts={}
]====]},
{At=638322,OldBytes=507,Prefix=[====[			teleport = Library:CreateFunctionTab(tab_teleports, "Players"]====],Suffix=[====[cape = Library:CreateFunctionTab(tab_functions, "Auto Escape"),
]====],New=[====[            pvp = Library:CreateFunctionTab(tab_functions, "PvP"),
			teleport = Library:CreateFunctionTab(tab_teleports, "Players"),
			autoParry = Library:CreateFunctionTab(tab_functions, "Auto Parry"),
			autoBarrage = Library:CreateFunctionTab(tab_functions, "Auto Barrage"),
			autoCounter = Library:CreateFunctionTab(tab_functions, "Auto Counter"),
			antiCounter = Library:CreateFunctionTab(tab_functions, "Anti Counter"),
			m1Trading = Library:CreateFunctionTab(tab_functions, "M1 Trading"),
			autoEscape = Library:CreateFunctionTab(tab_functions, "Auto Escape"),
            aim = Library:CreateFunctionTab(tab_functions, "Aim"),
]====]},
{At=891786,Old=[====[		local miscSection = Library:CreateFunctionTab(tab_functions, "Aim")
]====],New=[====[		local miscSection = _G.TheBestFunctionSections.aim
]====]},
{At=981627,Old=[====[]====],New=[====[  local modernHUD=gui:FindFirstChild("MainHUD")
  local modernMain=modernHUD and modernHUD:FindFirstChild("Main")
  if modernMain then
   for _,name in ipairs({"Health","Experience","Arrow","Headband","Level"})do
    local part=modernMain:FindFirstChild(name)
    if part and part:IsA("GuiObject")then nativeExtras[part]=true end
   end
  end
]====]},
{At=1163105,OldBytes=1024,Prefix=[====[				local hud = playerGui:FindFirstChild("HUD")
				if not hud t]====],Suffix=[====[dTextObject(row, "PlayerName"), findTextObject(row, "GangName")
]====],New=[====[                local modern=playerGui:FindFirstChild("PlayerListGui")
                local container=modern and modern:FindFirstChild("PlayerListContainer")
                local list=container and container:FindFirstChild("List")
                if list then return list end
				local hud = playerGui:FindFirstChild("HUD")
				if not hud then
					return nil
				end
				local main = hud:FindFirstChild("Main")
				local list = (main and main:FindFirstChild("Playerlist")) or hud:FindFirstChild("Playerlist")
				if list then
					return list
				end
				for _, object in ipairs(hud:GetDescendants()) do
					if object.Name == "Playerlist" then
						return object
					end
				end
				return nil
			end
			local function findLocalRow()
				local playerlist = findPlayerlist()
				if not playerlist then
					return nil, nil, nil
				end
				local row = playerlist:FindFirstChild(localPlayer.Name)
				if not row then
					for _, candidate in ipairs(playerlist:GetChildren()) do
						local nameLabel = findTextObject(candidate, "PlayerName") or findTextObject(candidate, "PlayerText")
						if nameLabel and (nameLabel.Text == localPlayer.Name or nameLabel.Text == localPlayer.DisplayName) then
							row = candidate
							break
						end
					end
				end
				return row, findTextObject(row, "PlayerName") or findTextObject(row, "PlayerText"), findTextObject(row, "GangName") or findTextObject(row, "ClanText")
]====]},
{At=1168684,Old=[====[				if object.Name == localPlayer.Name or object.Name == "PlayerName" or object.Name == "GangName" then
]====],New=[====[				if object.Name == localPlayer.Name or object.Name == "PlayerName" or object.Name == "GangName" or object.Name == "PlayerText" or object.Name == "ClanText" then
]====]},
{At=3321354,Old=[====[]====],New=[====[  if tab.PvPGrouped then continue end
]====]},
{At=3344276,OldBytes=272,Prefix=[====[		if layoutMode=="Classic" then
			layoutClassic(functionTabs,bo]====],Suffix=[====[return
		end
		local y=0
		for _,tab in ipairs(functionTabs) do
]====],New=[====[        if Library.PvPGroup then Library.PvPGroup.Refresh()end
		if layoutMode=="Classic" then
			layoutClassic(functionTabs,body,panelWidth,function(tab)
				return (searching and searchMatches[tab]==true) or (not searching and tab.classLabel==selectedClass)
			end)
			return
		end
		local y=0
		for _,tab in ipairs(functionTabs) do
            if tab.PvPGrouped then continue end
]====]},
{At=3367387,Old=[====[]====],New=[====[				;(function()
local function createPvPGroup(Library,sections)
 local panel=assert(sections.pvp)
 local entries={};local refreshing=false
 local hidden=Instance.new("Frame");hidden.Name="PvPInternalControls";hidden.Visible=false;hidden.Parent=panel.frame
 local specs={{"autoParry","Auto Parry","Parry implementation"},{"autoBarrage","Auto Barrage"},
  {"autoCounter","Auto Counter"},{"antiCounter","Anti Counter"},{"m1Trading","M1 Trading"},
  {"autoEscape","Auto Escape"},{"aim","Aim","Aim Version"}}
 local api={}
 Library.PvPGroupLayouts=Library.PvPGroupLayouts or{}
 function api.Refresh()
  if refreshing then return end;refreshing=true
  for _,entry in ipairs(entries)do
   local section=entry.Section
   if entry.OriginalAdvanced.EnglishText~="Hide Advanced Settings"then entry.OriginalAdvanced.Activate()end
   local height=math.max(entry.Toggle.Size.Y.Offset,entry.Button.Frame.Size.Y.Offset)
   entry.Header.Size=UDim2.new(1,0,0,height)
   entry.Toggle.Position=UDim2.fromOffset(0,0);entry.Toggle.Size=UDim2.new(1,-158,0,entry.Toggle.Size.Y.Offset)
   entry.Button.Frame.Position=UDim2.new(1,-152,0,0);entry.Button.Frame.Size=UDim2.new(0,152,0,entry.Button.Frame.Size.Y.Offset)
   if entry.Version then
    entry.Version.Visible=true;entry.Version.Position=UDim2.fromOffset(0,height+4)
    entry.Version.Size=UDim2.new(1,0,0,entry.Version.Size.Y.Offset)
    height+=entry.Version.Size.Y.Offset+4
   end
   local total,count=0,0
   for _,row in ipairs(section.elementContainer:GetChildren())do
    if row:IsA("GuiObject")and row.Visible then total+=row.Size.Y.Offset;count+=1 end
   end
   total+=math.max(0,count-1)*section.layout.Padding.Offset
   section.elementContainer.Visible=entry.Open
   section.elementContainer.Position=UDim2.fromOffset(0,height+6)
   section.elementContainer.Size=UDim2.new(1,0,0,total)
   section.contentFrame.Visible=false;section.frame.Visible=true
   section.frame.Size=UDim2.new(1,0,0,height+(entry.Open and total+6 or 0))
   entry.Button.SetText(entry.Open and"Hide settings"or"Advanced Settings")
  end
  refreshing=false
 end
 for index,spec in ipairs(specs)do
  local section=assert(sections[spec[1]],"Missing PvP section")
  local toggle,version
  for _,row in ipairs(section.elements)do
   if not toggle and row.Name=="OrbitToggle"then toggle=row end
   if spec[3]then for _,label in ipairs(row:GetDescendants())do
    if label:GetAttribute("TheBestEnglishText")==spec[3]then version=row;break end
   end end
  end
  local original=assert(section.AdvancedControl,"Missing PvP advanced controls")
  assert(toggle,"Missing PvP toggle")
  local header=Instance.new("Frame");header.Name="PvPQuickRow_"..spec[1]
  header.BackgroundTransparency=1;header.Parent=section.frame
  toggle.Parent=header
  local label=toggle:FindFirstChild("OrbitToggleLabel")
  if label then Library.Localization.SetText(label,spec[2])end
  original.Frame.Parent=hidden
  if version then version.Parent=section.frame end
  section.PvPGrouped=true;section.frame.LayoutOrder=index;section.frame.Parent=panel.elementContainer
  local entry={Section=section,Toggle=toggle,Header=header,Version=version,OriginalAdvanced=original,Open=false}
  local proxy={elementContainer=header,elements={},classLabel=panel.classLabel}
  entry.Button=Library:CreateButton(proxy,"Advanced Settings",function()
   local dropdown=_G.currentOpenDropdown
   if dropdown and dropdown.close then dropdown.close();_G.currentOpenDropdown=nil end
   entry.Open=not entry.Open;api.Refresh();Library:LayoutFunctionTabs(panel.classLabel)
  end)
  table.insert(entries,entry)
  Library.PvPGroupLayouts[section.frame]=function()api.Refresh()end
 end
 api.Refresh()
 return api
end

_G.TheBestFunctionSections.pvp.fullWidth=true
Library.PvPGroup=createPvPGroup(Library,_G.TheBestFunctionSections)
end)()
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest PvP/HUD patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyPvpHudPatch(main)
local function applyCombatUiPatch(source)
 assert(#source==3377811,"TheBest PvP/HUD patch: unexpected source size")
 local edits={{At=63754,Old=[====[ local runtime={Build="v016.55 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.56 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=316518,Old=[====[russian["Hide settings"]="Скрыть настройки"
]====],New=[====[russian["Hide settings"]="Скрыть"
russian["Settings"]="Настройки"
russian["Block M1 clicks"]="Блокировать M1-клики"
]====]},
{At=450140,Old=[====[]====],New=[====[                SetExpanded=function(open)
                    for index,line in ipairs(actionArms)do
                        line.Size=UDim2.fromOffset(6,1.5)
                        line.Position=UDim2.new(1,index==1 and -20 or -16,.5,0)
                        line.Rotation=(index==1 and 45 or -45)*(open and -1 or 1)
                    end
                end,
]====]},
{At=764849,OldBytes=11409,Prefix=[====[    if type(config.facingEnabled) ~= "boolean" then config.facin]====],Suffix=[====[table.insert(rowsV2,row)end
        ready=true;layout()
    end
]====],New=[====[    if type(config.blockM1)~="boolean"then config.blockM1=true end
    if type(config.facingEnabled) ~= "boolean" then config.facingEnabled = false end
    config.pingMul = math.clamp(tonumber(config.pingMul) or 1, 0, 2)

    local function warnOnce(state, reason)
        if not state.warned then
            state.warned = true
            if deps.OnError then deps.OnError(tostring(reason)) end
        end
    end
    function api.Stop()
        generation+=1
        if respawnConnection then respawnConnection:Disconnect();respawnConnection=nil end
        local previous = session
        session = nil
        if not previous then return end
        -- Every activation has its own flag and capture objects. A later Start
        -- cannot resurrect delayed callbacks from an earlier activation.
        previous.flag[5][1] = false
        previous.settings.ap = false
        previous.pressContext.upv3 = false
        previous.block.gen += 1
        for _, connection in pairs(previous.connections) do connection:Disconnect() end
        table.clear(previous.connections)
        if previous.block.down and not previous.block.mine then
            pcall(previous.state.sendF, false)
        end
        table.clear(previous.holds)
    end
    function api.Start()
        if destroyed or session then return session ~= nil end
        if deps.IsEnabled and not deps.IsEnabled() then return false end
        generation+=1
        local flag = {[4]=1,[5]={[1]=true}}
        local settings = {
            ap=true, facingEnabled=config.facingEnabled, pingAdapt=config.pingAdapt,
            pingMul=config.pingMul, logger=false, friendNoAp=false, lag=false,
            autoEscape=false, autoCounter=false, m1Trade=false, antiTS=false,
            antiCounter=false, barrage=false, aim=false, holdMoves=false,
        }
        local manualF = input:IsKeyDown(Enum.KeyCode.F)
        local block = {gen=0,down=manualF,mine=manualF,upAt=-math.huge,sent={[true]=-math.huge,[false]=-math.huge}}
        local holds, history = {}, {[true]={},[false]={}}
        local state = {pilotOwn={},blocks={},downed={},counterUntil=deps.GetCounterUntil and deps.GetCounterUntil()or 0,m1Until=0,
            guardUntil=0,clickAt=0,F_GAP=0.06}
        -- Use The Best's existing game block transport. No synthetic F events
        -- are injected into InputBegan, so physical F retains its ownership.
        local transport={SendKeyEvent=function(_,down,key)
            assert(key==Enum.KeyCode.F,"Unexpected parry input")
            local character=player.Character
            local remote=character and character:FindFirstChild("RemoteEvent")
            if down and deps.BeforeParry then
                local ok,reason=pcall(deps.BeforeParry,math.max(state.parryUntil or 0,os.clock()+.1))
                if not ok then warnOnce(session or{},reason)end
            end
            if remote then remote:FireServer(down and "StartBlocking" or "StopBlocking",nil)end
        end}
        local sendContext = {upv1=block,upv2=function(down)
            local list = history[down]
            if #list >= 32 then table.remove(list,1) end
            return list
        end,upv3=transport,upv4=Enum.KeyCode.F}
        local nativeSendF=sources[1050](sendContext)
        state.sendF=function(down)
            if block.down==down or not down and block.mine then return false end
            nativeSendF(down);return true
        end
        state.ownF = sources[1049]({upv1=block,upv2=holds,upv3=Enum.KeyCode.F})
        local nativeLetGoF=sources[1047]({upv1=block,upv2=holds,upv3=Enum.KeyCode.F,upv4=state})
        state.letGoF=function(force)
            -- Manual F belongs to the player. Only an explicit counter can
            -- relinquish it; an incoming animation cannot pulse it repeatedly.
            if block.mine then
                if not force then return false end
                block.gen+=1;holds[Enum.KeyCode.F]=nil
                if block.down then nativeSendF(false);return true end
                return false
            end
            return nativeLetGoF()
        end
        local pressContext = {upv1=block,upv2=state.F_GAP,upv3=true,
            upv4=holds,upv5=Enum.KeyCode.F,upv6=state}
        local nativePress=sources[1046](pressContext)
        state.pressF=function(untilTime)state.parryUntil=untilTime;return nativePress(untilTime)end
        local positionRoot = sources[1480]({})
        local context = {
            L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),
            K={[4]=1,[5]={[1]=0}},T={mine={},others={}},i={[4]=1,[5]={}},
            w="",j={},S={list=config.animations},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),
            k=sources[1479]({m=players}),F=positionRoot,
            b=sources[1481]({m=positionRoot,L=player,settings=settings,o=sources[1512]({m=player})}),
            J=sources[1378]({u={services.Stats,player}}),
            e=sources[1482]({m=sources[1513]({})}),runtime=sources.Tuple,
        }
        local match=context.O
        context.O=function(list,id)
            local entry=match(list,id)
            if entry and list==context.S and config.blockM1==false then
                local name=tostring(entry.name or ""):lower():gsub("[%s_%-]","")
                if name:find("m1",1,true)or name:find("lightattack",1,true)then return nil end
            end
            return entry
        end
        local handler = sources[1316](context)
        local current = {flag=flag,settings=settings,block=block,holds=holds,
            state=state,pressContext=pressContext,connections={},
            bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session = current
        local function connect(signal, callback)
            local connection = signal:Connect(callback)
            table.insert(current.connections,connection)
            return connection
        end
        local function observe(animator, track)
            if session ~= current or not flag[5][1] then return end
            if deps.IsEnabled and not deps.IsEnabled() then api.Stop(); return end
            if input:GetFocusedTextBox() then return end
            context.S.list=config.animations
            local id=tostring(track.Animation and track.Animation.AnimationId or ""):match("%d+")
            if not id or not context.O(context.S,id)then return end
            local model=animator:FindFirstAncestorOfClass("Model")
            local _,mine=context.c(animator,model);if mine then return end
            local now = os.clock()
            if current.seen[track] and now-current.seen[track] < 0.05 then return end
            current.seen[track] = now
            settings.facingEnabled,settings.pingAdapt,settings.pingMul = config.facingEnabled,config.pingAdapt,config.pingMul
            context.S.list = config.animations
            task.spawn(function()
                if session ~= current then return end
                local ok,reason = pcall(handler,animator,track)
                if not ok then warnOnce(current,reason) end
            end)
        end
        local function bind(object)
            if session~=current or not flag[5][1] then return end
            if current.bound[object] then return end
            if object:IsA("Animator") then
                current.bound[object] = connect(object.AnimationPlayed,function(track)observe(object,track)end)
            elseif object:IsA("Humanoid") and not object:FindFirstChildOfClass("Animator") then
                current.bound[object] = connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
            if object:IsA("Animator") and object.Parent and current.bound[object.Parent] then
                current.bound[object.Parent]:Disconnect()
                current.bound[object.Parent]=nil
            end
        end
        -- Listen at Workspace so new characters, stands and Living containers
        -- are covered after respawn. Scan only Living when it already exists.
        connect(world.DescendantAdded,bind)
        for _,object in ipairs((world:FindFirstChild("Living") or world):GetDescendants()) do bind(object) end
        connect(input.InputBegan,function(event,processed)
            if event.KeyCode==Enum.KeyCode.F and not processed and not input:GetFocusedTextBox() then
                block.mine,block.down=true,true
            end
        end)
        connect(input.InputEnded,function(event)
            if event.KeyCode==Enum.KeyCode.F then
                block.mine,block.down,block.upAt=false,false,os.clock()
                if holds[Enum.KeyCode.F] then state.sendF(true)end
            end
        end)
        connect(player.CharacterRemoving,function()
            api.Stop()
            local token=generation
            respawnConnection=player.CharacterAdded:Connect(function()
                if respawnConnection then respawnConnection:Disconnect();respawnConnection=nil end
                task.defer(function()
                    if generation==token and not destroyed and deps.IsEnabled and deps.IsEnabled() then api.Start() end
                end)
            end)
        end)
        return true
    end
    function api.PrepareCounter(untilTime)
        if not session then return false end
        session.state.counterUntil=math.max(session.state.counterUntil,tonumber(untilTime)or os.clock())
        session.state.guardUntil=0
        return session.state.letGoF(true)
    end
    function api.Refresh()
        local enabled = not deps.IsEnabled or deps.IsEnabled()
        if enabled then return api.Start() end
        api.Stop()
        return false
    end
    function api.IsActive() return session ~= nil end
    function api.Destroy() api.Stop();destroyed=true end
    return api
end

end)()
 local createControls=(function()
return function(deps)
    local Library,section,config = deps.Library,deps.Section,deps.Config
    local original,v2,save = deps.BackendV1,deps.BackendV2,deps.Save
    local oldStart,oldStop,oldDestroy = original.Start,original.Stop,original.Destroy
    local api,rowsV1,rowsV2 = {},{},{}
    local ready,expanded,advancedControl,advancedRow,versionRow = false,false,nil,nil,nil
    config.autoParryVersion = config.autoParryVersion=="V2" and "V2" or "V1"
    function original.Start()
        if config.autoParryVersion=="V2" then oldStop();return v2.Start() end
        v2.Stop()
        return oldStart()
    end
    function original.Stop() v2.Stop();return oldStop() end
    function original.Destroy() v2.Destroy();return oldDestroy() end
    local function visibility()
        local useV2 = config.autoParryVersion=="V2"
        local dropdown=_G.currentOpenDropdown
        if not expanded and dropdown and dropdown.main and dropdown.main:IsDescendantOf(section.elementContainer)then
            dropdown.close()
            _G.currentOpenDropdown=nil
        end
        versionRow.Visible=true
        if advancedRow then advancedRow.Visible=useV2 end
        for _,frame in ipairs(rowsV1) do frame.Visible=not useV2 end
        for _,frame in ipairs(rowsV2) do frame.Visible=expanded and useV2 end
        if advancedControl then advancedControl.SetText(expanded and "Hide Advanced Settings" or "Advanced Settings")end
        Library:LayoutFunctionTabs(section.classLabel)
    end
    local selector=Library:CreateDropdown(section,"Parry implementation",{"V1","V2"},config.autoParryVersion,false,function(value)
        if value~="V1" and value~="V2" then return end
        if config.autoParryVersion==value then return end
        original.Stop()
        config.autoParryVersion=value
        expanded=false
        if ready then visibility() end
        save()
        if config.autoParryEnabled then original.Start() end
    end,true,true)
    versionRow=section.elements[#section.elements]
    function api.AddControls()
        -- The original enable toggle is shared by both implementations. The
        -- original three settings rows retain their existing V1 callbacks.
        for index,frame in ipairs(section.elements) do
            if frame~=versionRow and index>2 then table.insert(rowsV1,frame) end
        end
        local enabledRow=section.elements[2]
        if enabledRow then enabledRow.LayoutOrder=2 end
        advancedControl=Library:CreateButton(section,"Advanced Settings",function()
            expanded=not expanded
            visibility()
        end)
        advancedRow=section.elements[#section.elements]
        advancedRow.LayoutOrder=3
        versionRow.LayoutOrder=1
        for index,frame in ipairs(rowsV1)do frame.LayoutOrder=index+3 end
        local firstV2=#section.elements+1
        local vconfig=config.autoParryV2
        Library:CreateStatusLabel(section,"Ready timings are used automatically.")
        Library:CreateToggle(section,"Block M1 clicks",vconfig.blockM1~=false,function(value)vconfig.blockM1=value;save()end)
        Library:CreateToggle(section,"Adjust for ping automatically",vconfig.pingAdapt,function(value)vconfig.pingAdapt=value;save()end)
        Library:CreateToggle(section,"Only block attacks facing me",vconfig.facingEnabled,function(value)vconfig.facingEnabled=value;save()end)
        local current=1
        local draft={}
        local inputs,toggles={},{}
        local syncing=false
        local labels,indexOf={},{}
        local function copy(value)
            if type(value)~="table" then return value end
            local result={};for key,entry in pairs(value)do result[key]=copy(entry)end;return result
        end
        local function sync()
            syncing=true
            draft=copy(vconfig.animations[current] or {id="",name="",enabled=true,startsec=0,hold=0.2,distance=20,facing=false,facingAngle=80,repeats={}})
            for key,control in pairs(inputs)do
                local value=draft[key]
                if key=="repeats" then value=table.concat(type(value)=="table" and value or {},", ")end
                control.SetValue(tostring(value==nil and "" or value))
            end
            for key,control in pairs(toggles)do control.SetState(draft[key]==true,false)end
            syncing=false
        end
        local function refreshLabels()
            table.clear(labels);table.clear(indexOf)
            for index,entry in ipairs(vconfig.animations)do
                local label=tostring(index)..". "..tostring(entry.name or entry.id or "?")
                table.insert(labels,label);indexOf[label]=index
            end
        end
        refreshLabels()
        local list=Library:CreateDropdown(section,"Parry animation",labels,labels[1],false,function(value)
            current=indexOf[value] or 0;sync()
        end,true,true)
        local function input(key,label,placeholder)
            inputs[key]=Library:CreateTextInput(section,label,"",placeholder,function(value)
                if not syncing then draft[key]=value end
            end)
        end
        local function toggle(key,label)
            toggles[key]=Library:CreateToggle(section,label,false,function(value)
                if not syncing then draft[key]=value end
            end)
        end
        input("id","Animation ID","123456789")
        input("name","Animation name","Name")
        input("startsec","Parry after (sec)","0")
        input("hold","Block hold (sec)","0.2")
        input("distance","Max parry distance","20")
        input("repeats","Repeat at (sec)","0.2, 0.5")
        toggle("facing","Animation facing check")
        input("facingAngle","Facing angle (deg)","80")
        toggle("farOn","Distance based timing")
        input("farSteps","Distance / delay steps","5/0.1, 10/0.2")
        toggle("enabled","Animation enabled")
        local status=Library:CreateStatusLabel(section,"")
        Library:CreateButton(section,"New parry animation",function()current=0;sync();status.SetText("Enter animation settings, then save.")end)
        Library:CreateButton(section,"Save parry animation",function()
            local entry=copy(draft)
            if not tostring(entry.id):match("%d+")then status.SetText("Enter a valid animation ID.");return end
            entry.id=tostring(entry.id);entry.name=tostring(entry.name or "")
            if entry.name==""then entry.name=entry.id end
            for key,limit in pairs({startsec=30,hold=10,distance=200,facingAngle=180})do
                local value=tonumber(entry[key])
                if not value or value~=value then status.SetText("Enter valid numbers.");return end
                entry[key]=math.clamp(value,0,limit)
            end
            entry.repeats={}
            if type(draft.repeats)=="table"then
                for _,number in ipairs(draft.repeats)do
                    if #entry.repeats>=32 then break end
                    table.insert(entry.repeats,math.clamp(tonumber(number) or 0,0,30))
                end
            else
                for number in tostring(draft.repeats or ""):gmatch("%d+%.?%d*")do
                    if #entry.repeats>=32 then break end
                    table.insert(entry.repeats,math.clamp(tonumber(number),0,30))
                end
            end
            entry.farSteps=tostring(entry.farSteps or "")
            if current==0 then table.insert(vconfig.animations,entry);current=#vconfig.animations
            else vconfig.animations[current]=entry end
            refreshLabels();list.Update(labels);list.SetValue(labels[current]);save()
            if config.autoParryVersion=="V2" and config.autoParryEnabled then v2.Stop();v2.Start()end
            status.SetText("Parry animation saved.")
        end)
        Library:CreateButton(section,"Delete parry animation",function()
            if current<1 or not vconfig.animations[current]then return end
            table.remove(vconfig.animations,current);current=math.min(current,#vconfig.animations)
            refreshLabels();list.Update(labels)
            if labels[current]then list.SetValue(labels[current])else current=0;sync()end
            save();status.SetText("Parry animation deleted.")
            if config.autoParryVersion=="V2" and config.autoParryEnabled then v2.Stop();v2.Start()end
        end)
        sync()
        for index=firstV2,#section.elements do
            local frame=section.elements[index]
            frame.LayoutOrder=index-firstV2+4
            table.insert(rowsV2,frame)
        end
        ready=true;visibility()
    end
    api.Selector=selector
]====]},
{At=801098,OldBytes=12457,Prefix=[====[  if _G.Config.autoParryVersion=="V2"then v2.PrepareCounter(Auto]====],Suffix=[====[api.Destroy()api.Stop();destroyed=true end
    return api
end


]====],New=[====[  if kind~="m1"and AutoParry._interruptBarrage then AutoParry._interruptBarrage(AutoParry._counterUntil)end
  if _G.Config.autoParryVersion=="V2"and v2.IsActive()then
   v2.PrepareCounter(AutoParry._counterUntil)
  else
   AutoParry._generation+=1;AutoParry._blockingRemote=nil
   local character=game:GetService("Players").LocalPlayer.Character
   local remote=character and character:FindFirstChild("RemoteEvent")
   if remote then pcall(function()remote:FireServer("StopBlocking",nil)end)end
  end
  return true
 end
 local actualVirtualInput=game:GetService("VirtualInputManager")
 local automationVirtualInput={SendKeyEvent=function(_,down,key,repeated,target)
  _G.TheBestSyntheticKeyUntil=_G.TheBestSyntheticKeyUntil or{}
  _G.TheBestSyntheticKeyUntil[key]=os.clock()+.25
  return actualVirtualInput:SendKeyEvent(down,key,repeated,target)
 end}
 local createBarrageBackend=(function()
return function(deps)
    local sources,config,services=deps.Sources,deps.Config,deps.Services
    local players,input,world=services.Players,services.UserInputService,services.Workspace
    local player=players.LocalPlayer
    local session,respawn,destroyed,generation=nil,nil,false,0
    local api={}
    local pauseUntil=0
    local catalog={};local edges={}
    local function namedBarrage(object)
        for _=1,5 do
            if not object then return false end
            if tostring(object.Name):lower():find("barrage",1,true)then return true end
            object=object.Parent
        end
        return false
    end
    local function remember(object)
        if object:IsA("Animation")and namedBarrage(object)then
            local id=tostring(object.AnimationId):match("%d+");if id then catalog[id]=true end
        end
    end
    local duration=tonumber(config.fullHold)
    config.fullHold=duration and duration==duration and math.clamp(duration,.2,8)or 6
    local function runtimeAnimations(track)
        local list,found={},false
        local id=track and tostring(track.Animation and track.Animation.AnimationId or""):match("%d+")
        for _,entry in ipairs(config.animations)do
            if tostring(entry.id):match("%d+")==id then found=true end
            table.insert(list,setmetatable({hold=config.fullHold,distance=config.range,facing=entry.facing~=false},{__index=entry}))
        end
        if id and not found and(catalog[id]or namedBarrage(track)or namedBarrage(track.Animation))then
            table.insert(list,{id=id,enabled=true,delay=.1,hold=config.fullHold,distance=config.range,facing=true})
        end
        return list
    end
    local function copy(value)
        if type(value)~="table"then return value end
        local result={};for key,item in pairs(value)do result[key]=copy(item)end;return result
    end
    if type(config.animations)~="table"then config.animations=copy(deps.DefaultAnimations)end
    if type(config.barrageKey)~="string"then config.barrageKey="E"end
    config.range=math.clamp(tonumber(config.range)or 13,1,100)
    local function releaseOwned(current,key)
        if not current.owned[key]then return end
        current.owned[key]=nil
        if current.manual[key]then return end
        current.synthetic[key]=true
        current.edges[key]=current.edges[key]or{};current.edges[key].up=os.clock()
        pcall(function()services.VirtualInputManager:SendKeyEvent(false,key,false,game)end)
        current.synthetic[key]=nil
    end
    function api.Stop()
        generation+=1
        if respawn then respawn:Disconnect();respawn=nil end
        local previous=session;session=nil
        if not previous then return end
        previous.flag[5][1]=false;previous.settings.barrage=false
        for _,connection in ipairs(previous.connections)do connection:Disconnect()end
        table.clear(previous.connections)
        for key in pairs(previous.owned)do releaseOwned(previous,key)end
        table.clear(previous.holds)
    end
    function api.Start()
        if destroyed or session then return session~=nil end
        if not deps.IsEnabled()then return false end
        if os.clock()<pauseUntil then
            local token=generation
            task.delay(pauseUntil-os.clock(),function()
                if generation==token and not destroyed and deps.IsEnabled()then api.Start()end
            end)
            return false
        end
        generation+=1
        local flag={[4]=1,[5]={[1]=true}}
        local settings={ap=false,barrage=true,barrageRange=config.range,barrageKey=config.barrageKey,
            logger=false,friendNoAp=false,lag=false,autoEscape=false,autoCounter=false,
            m1Trade=false,antiTS=false,antiCounter=false,aim=false,holdMoves=false}
        local current={flag=flag,settings=settings,holds={},owned={},manual={},synthetic={},edges=edges,
            epoch=0,downAt={},connections={},bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session=current
        local state={pilotOwn={},blocks={},downed=setmetatable({},{__mode="k"}),clickAt=0}
        local transport={SendKeyEvent=function(_,down,key)
            if session~=current or not current.flag[5][1]then return end
            if not down then releaseOwned(current,key);return end
            if input:IsKeyDown(key)or current.manual[key]then return end
            current.owned[key]=true;current.downAt[key]=os.clock();current.synthetic[key]=true
            current.edges[key]=current.edges[key]or{};current.edges[key].down=os.clock()
            local ok,reason=pcall(function()services.VirtualInputManager:SendKeyEvent(true,key,false,game)end)
            current.synthetic[key]=nil
            if not ok then current.owned[key]=nil;current.holds[key]=nil;if deps.OnError then deps.OnError(tostring(reason))end end
        end}
        local keyOf=sources[1041]({upv1=settings})
        local release=sources[1053]({upv1=current.holds,upv2=transport})
        local positionRoot=sources[1480]({})
        local context={L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),
            K={[4]=1,[5]={[1]=0}},T={mine={},others={}},i={[4]=1,[5]={}},w="",j={},
            S={list={}},H={list=runtimeAnimations()},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),
            k=sources[1479]({m=players}),F=positionRoot,
            b=sources[1481]({m=positionRoot,L=player,settings=settings,o=sources[1512]({m=player})}),
            runtime=sources.Tuple,m={}}
        local canReact=context.b
        context.b=function(model,root,entry,kind)
            local valid,reason=canReact(model,root,entry,kind)
            if not valid then return false,reason end
            local own=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            local target=positionRoot(model,root)
            if not own or not target then return false,"no target"end
            local delta=target.Position-own.Position
            local look=own.CFrame.LookVector
            local distance=math.sqrt(delta.X*delta.X+delta.Z*delta.Z)
            local length=math.sqrt(look.X*look.X+look.Z*look.Z)
            if distance>.01 and length>.01 and (delta.X*look.X+delta.Z*look.Z)/(distance*length)<.5 then return false,"target behind me"end
            return true
        end
        context.m[27]=function()
            if session~=current or not current.flag[5][1]or not deps.IsEnabled()or input:GetFocusedTextBox()or os.clock()<pauseUntil or deps.CanBarrage and not deps.CanBarrage()then return nil end
            settings.barrageKey=config.barrageKey
            local key=keyOf()
            if not key or key==Enum.KeyCode.Unknown or current.owned[key]or current.manual[key]or input:IsKeyDown(key)then return nil end
            local character=player.Character
            local remote=character and character:FindFirstChild("RemoteEvent")
            return remote and key or nil
        end
        -- Physical E is never sunk or captured. The player can take over;
        -- only the native cancellation shortcut is filtered for automation.
        context.m[28]={InputBegan={Connect=function(_,callback)
            return input.InputBegan:Connect(function(event,...)
                if event.KeyCode~=keyOf()then callback(event,...)end
            end)
        end}}
        context.m[29]=function(key)
            if session~=current or not current.flag[5][1]then return end
            current.holds[key]=(current.holds[key]or 0)+1
            if current.holds[key]==1 then transport:SendKeyEvent(true,key,false,game)end
        end
        context.m[30]=function(key)
            -- A late release from a stopped activation must never affect its successor.
            if session==current and current.flag[5][1]and current.holds[key]then release(key)end
        end
        local function newHandler()
            local epoch=current.epoch
            local actions=setmetatable({},{__index=context.m})
            for _,index in ipairs({29,30})do
                actions[index]=function(key)
                    if session==current and current.epoch==epoch then return context.m[index](key)end
                end
            end
            -- Old delayed handlers keep their disabled flag and input epoch.
            return sources[1316](setmetatable({L=current.flag,m=actions},{__index=context}))
        end
        current.newHandler=newHandler
        current.handler=newHandler()
        local function connect(signal,callback)
            local connection=signal:Connect(callback);table.insert(current.connections,connection);return connection
        end
        local function observe(animator,track)
            if session~=current or not current.flag[5][1]then return end
            if not deps.IsEnabled()then api.Stop();return end
            if input:GetFocusedTextBox()or os.clock()<pauseUntil or deps.CanBarrage and not deps.CanBarrage()then return end
            local id=tostring(track.Animation and track.Animation.AnimationId or ""):match("%d+")
            local list=runtimeAnimations(track)
            if not id or not context.O({list=list},id)then return end
            local model=animator:FindFirstAncestorOfClass("Model")
            local _,mine=context.c(animator,model);if mine then return end
            local now=os.clock();if current.seen[track]and now-current.seen[track]<.05 then return end
            current.seen[track]=now;settings.barrageRange=config.range
            local handler=current.handler
            task.spawn(function()
                if session~=current then return end
                context.H.list=list
                local ok,reason=pcall(handler,animator,track)
                if not ok and deps.OnError then deps.OnError(tostring(reason))end
            end)
        end
        local function bind(object)
            if session~=current or not current.flag[5][1]or current.bound[object]then return end
            if object:IsA("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
                if object.Parent and current.bound[object.Parent]then current.bound[object.Parent]:Disconnect();current.bound[object.Parent]=nil end
            elseif object:IsA("Humanoid")and not object:FindFirstChildOfClass("Animator")then
                current.bound[object]=connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
        end
        local function synthetic(key,edge)
            local record=current.edges[key];local at=record and record[edge]
            if at then record[edge]=nil;if os.clock()-at<.25 then return true end end
            return current.synthetic[key]==true
        end
        connect(input.InputBegan,function(event,processed)
            local key=event.KeyCode
            if synthetic(key,"down")or processed or input:GetFocusedTextBox()then return end
            current.manual[key]=true
            if current.owned[key]then api.Interrupt(os.clock())end
        end)
        connect(input.InputEnded,function(event)
            local key=event.KeyCode
            if synthetic(key,"up")then return end
            current.manual[key]=nil
            -- A physical press/release takes ownership. Never reassert a key
            -- after the player lets it go, or send an extra automatic key-up.
            local automatic=current.owned[key];current.owned[key]=nil;current.holds[key]=nil
            if automatic then api.Interrupt(os.clock())end
        end)
        if services.ReplicatedStorage.GetDescendants then
            for _,object in ipairs(services.ReplicatedStorage:GetDescendants())do remember(object)end
        end
        if services.ReplicatedStorage.DescendantAdded then connect(services.ReplicatedStorage.DescendantAdded,remember)end
        local finisher=sources.FinisherMarker({m=state})
        local function bindEffect(remote)
            if(remote.Name=="ClientFX"or remote.Name=="ClientVFX")and remote:IsA("RemoteEvent")and not current.bound[remote]then
                current.bound[remote]=connect(remote.OnClientEvent,finisher)
            end
        end
        for _,remote in ipairs(services.ReplicatedStorage:GetChildren())do bindEffect(remote)end
        connect(services.ReplicatedStorage.ChildAdded,bindEffect)
        connect(world.DescendantAdded,bind)
        for _,object in ipairs((world:FindFirstChild("Living")or world):GetDescendants())do bind(object)end
        connect(player.CharacterRemoving,function()
            api.Stop();local token=generation
            respawn=player.CharacterAdded:Connect(function()
                if respawn then respawn:Disconnect();respawn=nil end
                task.defer(function()if generation==token and not destroyed and deps.IsEnabled()then api.Start()end end)
            end)
        end)
        return true
    end
    function api.Interrupt(untilTime)
        local current=session
        local owned=current~=nil and next(current.owned)~=nil
        pauseUntil=math.max(pauseUntil,tonumber(untilTime)or os.clock()+.2)
        if current then
            current.flag[5][1]=false;current.epoch+=1
            for key in pairs(current.owned)do releaseOwned(current,key)end
            table.clear(current.holds)
            current.flag={[4]=1,[5]={[1]=true}}
            current.handler=current.newHandler()
        end
        return owned
    end
    function api.Refresh()if deps.IsEnabled()then return api.Start()end;api.Stop();return false end
    function api.Restart()api.Stop();return api.Refresh()end
    function api.IsActive()return session~=nil end
    function api.Destroy()api.Stop();destroyed=true end
    return api
end

]====]},
{At=818861,OldBytes=765,Prefix=[====[  IsEnabled=function()return _G.Config.autoBarrageEnabled==true ]====],Suffix=[====[e("VirtualInputManager"):SendKeyEvent(false,key,false,game)end)
]====],New=[====[  CanBarrage=function()return os.clock()>=(AutoParry._counterUntil or 0)end,
  IsEnabled=function()return _G.Config.autoBarrageEnabled==true end,
  OnError=function(reason)warn("[TheBest Auto Barrage] "..reason)end})
 AutoParry._interruptBarrage=function(untilTime)
  local automatic=barrage.Interrupt(untilTime)
  local name=_G.Config.autoBarrageSettings.barrageKey
  local ok,key=pcall(function()return Enum.KeyCode[name]end)
  if not ok or not key or key==Enum.KeyCode.Unknown then key=Enum.KeyCode.E end
  local input=game:GetService("UserInputService")
  if not automatic and input:IsKeyDown(key)then
   local character=game:GetService("Players").LocalPlayer.Character
   local remote=character and character:FindFirstChild("RemoteEvent")
   if remote then pcall(function()remote:FireServer("InputEnded",{Input=key})end)end
   pcall(function()game:GetService("VirtualInputManager"):SendKeyEvent(false,key,false,game)end)
  end
]====]},
{At=833766,Old=[====[]====],New=[====[            local id=tostring(track.Animation and track.Animation.AnimationId or ""):match("%d+")
            if not id then return end
            local model=animator:FindFirstAncestorOfClass("Model")
            local _,mine=context.c(animator,model)
            if not mine and not context.O(context.S,id)and not context.O(state.anti,id)then return end
]====]},
{At=3370756,OldBytes=1607,Prefix=[====[   section.elementContainer.Position=UDim2.fromOffset(0,height+6]====],Suffix=[====[utton=Library:CreateButton(proxy,"Advanced Settings",function()
]====],New=[====[   entry.Body.Visible=entry.Open
   entry.Body.Position=UDim2.fromOffset(8,height+6)
   entry.Body.Size=UDim2.new(1,-8,0,total+16)
   section.elementContainer.Position=UDim2.fromOffset(12,8)
   section.elementContainer.Size=UDim2.new(1,-24,0,total)
   section.contentFrame.Visible=false;section.frame.Visible=true
   section.frame.Size=UDim2.new(1,0,0,height+(entry.Open and total+30 or 0))
   entry.Button.SetText(entry.Open and"Hide settings"or"Settings")
    if entry.Button.SetExpanded then entry.Button.SetExpanded(entry.Open)end
  end
  refreshing=false
 end
 for index,spec in ipairs(specs)do
  local section=assert(sections[spec[1]],"Missing PvP section")
  local toggle,version
  for _,row in ipairs(section.elements)do
   if not toggle and row.Name=="OrbitToggle"then toggle=row end
   if spec[3]then for _,label in ipairs(row:GetDescendants())do
    if label:GetAttribute("TheBestEnglishText")==spec[3]then version=row;break end
   end end
  end
  local original=assert(section.AdvancedControl,"Missing PvP advanced controls")
  assert(toggle,"Missing PvP toggle")
  local header=Instance.new("Frame");header.Name="PvPQuickRow_"..spec[1]
  header.BackgroundTransparency=1;header.Parent=section.frame
  toggle.Parent=header
  local label=toggle:FindFirstChild("OrbitToggleLabel")
  if label then Library.Localization.SetText(label,spec[2])end
  original.Frame.Parent=hidden
  if version then version.Parent=section.frame end
  section.PvPGrouped=true;section.frame.LayoutOrder=index;section.frame.Parent=panel.elementContainer
  local body=Instance.new("Frame");body.Name="PvPAdvancedBody"
   body.BackgroundColor3=section.frame.BackgroundColor3;body.BackgroundTransparency=.45
   body.BorderSizePixel=0;body.Parent=section.frame
   local outline=Instance.new("UIStroke");outline.Thickness=1;outline.Transparency=.55
   outline.Color=label and label.TextColor3 or section.frame.BorderColor3;outline.Parent=body
   local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,5);corner.Parent=body
   section.elementContainer.Parent=body
   local entry={Body=body,Section=section,Toggle=toggle,Header=header,Version=version,OriginalAdvanced=original,Open=false}
  local proxy={elementContainer=header,elements={},classLabel=panel.classLabel}
  entry.Button=Library:CreateButton(proxy,"Settings",function()
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest PvP/HUD patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyCombatUiPatch(main)
local function applyMenuStabilityPatch(source)
 assert(#source==3388869,"TheBest PvP/HUD patch: unexpected source size")
 local edits={{At=63754,Old=[====[ local runtime={Build="v016.56 · 02.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.57 · 04.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=491739,OldBytes=421,Prefix=[====[			local lastFullItemScan,itemScanInProgress=-math.huge,false
		]====],Suffix=[====[:IsA("ProximityPrompt") then addItemPrompt(object) end
					end
]====],New=[====[			local itemPromptIndex=(function()
return function(world)
    local prompts, seeded, stopped = {}, false, false
    local scans, count = 0, 0
    local api = {}
    function api.Track(object)
        if stopped or prompts[object] or not object:IsA("ProximityPrompt") then return end
        prompts[object] = true
        count += 1
    end
    function api.Remove(object)
        if prompts[object] then prompts[object] = nil; count -= 1 end
    end
    function api.Refresh(callback)
        if stopped then return end
        if not seeded then
            scans += 1
            for _, object in ipairs(world:GetDescendants()) do api.Track(object) end
            seeded = true
        end
        -- Revisit prompts whose text/metadata arrived after DescendantAdded,
        -- without walking map parts, characters or temporary skill effects.
        for object in pairs(prompts) do
            if object:IsDescendantOf(world) then callback(object)
            else api.Remove(object) end
        end
    end
    function api.Cleanup()
        stopped = true
        table.clear(prompts)
        count = 0
    end
    function api.Inspect() return {FullScans=scans, Prompts=count, Stopped=stopped} end
    return api
end
end)()(workspace)
			local lastFullItemScan,itemScanInProgress=-math.huge,false
			local function scanItemPrompts()
				local now=os.clock()
				if itemScanInProgress or now-lastFullItemScan<4 then return false end
				itemScanInProgress=true;lastFullItemScan=now
				local ok,reason=pcall(function()
					itemPromptIndex.Refresh(addItemPrompt)
]====]},
{At=619787,OldBytes=271,Prefix=[====[					task.defer(function()
						if object.Parent and (_G.Config]====],Suffix=[====[nections, workspace.DescendantRemoving:Connect(function(object)
]====],New=[====[					itemPromptIndex.Track(object)
					task.defer(function()
						if object.Parent and (_G.Config.xenonItemEsp or _G.Config.xenonItemFarm) then
							addItemPrompt(object)
						end
					end)
				end
			end))
			table.insert(controller.Connections, workspace.DescendantRemoving:Connect(function(object)
				itemPromptIndex.Remove(object)
]====]},
{At=627231,Old=[====[]====],New=[====[				itemPromptIndex.Cleanup()
]====]},
{At=765304,OldBytes=9551,Prefix=[====[    if type(config.blockM1)~="boolean"then config.blockM1=true e]====],Suffix=[====[on.state.guardUntil=0
        return session.state.letGoF(true)
]====],New=[====[    if type(config.facingEnabled) ~= "boolean" then config.facingEnabled = false end
    config.pingMul = math.clamp(tonumber(config.pingMul) or 1, 0, 2)

    local function warnOnce(state, reason)
        if not state.warned then
            state.warned = true
            if deps.OnError then deps.OnError(tostring(reason)) end
        end
    end
    function api.Stop()
        generation+=1
        if respawnConnection then respawnConnection:Disconnect();respawnConnection=nil end
        local previous = session
        session = nil
        if not previous then return end
        -- Every activation has its own flag and capture objects. A later Start
        -- cannot resurrect delayed callbacks from an earlier activation.
        previous.flag[5][1] = false
        previous.settings.ap = false
        previous.pressContext.upv3 = false
        previous.block.gen += 1
        for _, connection in pairs(previous.connections) do connection:Disconnect() end
        table.clear(previous.connections)
        if previous.block.down and not previous.block.mine then
            pcall(previous.state.sendF, false)
        end
        table.clear(previous.holds)
    end
    function api.Start()
        if destroyed or session then return session ~= nil end
        if deps.IsEnabled and not deps.IsEnabled() then return false end
        generation+=1
        local flag = {[4]=1,[5]={[1]=true}}
        local settings = {
            ap=true, facingEnabled=config.facingEnabled, pingAdapt=config.pingAdapt,
            pingMul=config.pingMul, logger=false, friendNoAp=false, lag=false,
            autoEscape=false, autoCounter=false, m1Trade=false, antiTS=false,
            antiCounter=false, barrage=false, aim=false, holdMoves=false,
        }
        local manualF = input:IsKeyDown(Enum.KeyCode.F)
        local block = {gen=0,down=manualF,mine=manualF,upAt=-math.huge,sent={[true]=-math.huge,[false]=-math.huge}}
        local holds, history = {}, {[true]={},[false]={}}
        local state = {pilotOwn={},blocks={},downed={},counterUntil=0,m1Until=0,
            guardUntil=0,clickAt=0,F_GAP=0.06}
        -- Use The Best's existing game block transport. No synthetic F events
        -- are injected into InputBegan, so physical F retains its ownership.
        local transport={SendKeyEvent=function(_,down,key)
            assert(key==Enum.KeyCode.F,"Unexpected parry input")
            local character=player.Character
            local remote=character and character:FindFirstChild("RemoteEvent")
            if down and deps.BeforeParry then
                local ok,reason=pcall(deps.BeforeParry,math.max(state.parryUntil or 0,os.clock()+.1))
                if not ok then warnOnce(session or{},reason)end
            end
            if remote then remote:FireServer(down and "StartBlocking" or "StopBlocking",nil)end
        end}
        local sendContext = {upv1=block,upv2=function(down)
            local list = history[down]
            if #list >= 32 then table.remove(list,1) end
            return list
        end,upv3=transport,upv4=Enum.KeyCode.F}
        state.sendF = sources[1050](sendContext)
        state.ownF = sources[1049]({upv1=block,upv2=holds,upv3=Enum.KeyCode.F})
        state.letGoF = sources[1047]({upv1=block,upv2=holds,upv3=Enum.KeyCode.F,upv4=state})
        local pressContext = {upv1=block,upv2=state.F_GAP,upv3=true,
            upv4=holds,upv5=Enum.KeyCode.F,upv6=state}
        local nativePress=sources[1046](pressContext)
        state.pressF=function(untilTime)state.parryUntil=untilTime;return nativePress(untilTime)end
        local positionRoot = sources[1480]({})
        local context = {
            L=flag,settings=settings,o=state,l=player,M=players,
            c=sources[1478]({m=player,L=sources[1511]({m=player}),c=players}),
            K={[4]=1,[5]={[1]=0}},T={mine={},others={}},i={[4]=1,[5]={}},
            w="",j={},S={list=config.animations},
            O=sources[1464]({m=sources[1409]({})}),s=sources[1453]({}),
            k=sources[1479]({m=players}),F=positionRoot,
            b=sources[1481]({m=positionRoot,L=player,settings=settings,o=sources[1512]({m=player})}),
            J=sources[1378]({u={services.Stats,player}}),
            e=sources[1482]({m=sources[1513]({})}),runtime=sources.Tuple,
        }
        local match=context.O
        context.O=function(list,id)
            local entry=match(list,id)
            if entry and list==context.S and config.blockM1==false then
                local name=tostring(entry.name or ""):lower():gsub("[%s_%-]","")
                if name:find("m1",1,true)or name:find("lightattack",1,true)then return nil end
            end
            return entry
        end
        local handler = sources[1316](context)
        local current = {flag=flag,settings=settings,block=block,holds=holds,
            state=state,pressContext=pressContext,connections={},
            bound=setmetatable({},{__mode="k"}),seen=setmetatable({},{__mode="k"})}
        session = current
        local function connect(signal, callback)
            local connection = signal:Connect(callback)
            table.insert(current.connections,connection)
            return connection
        end
        local function observe(animator, track)
            if session ~= current or not flag[5][1] then return end
            if deps.IsEnabled and not deps.IsEnabled() then api.Stop(); return end
            if input:GetFocusedTextBox() then return end
            local now = os.clock()
            if current.seen[track] and now-current.seen[track] < 0.05 then return end
            current.seen[track] = now
            settings.facingEnabled,settings.pingAdapt,settings.pingMul = config.facingEnabled,config.pingAdapt,config.pingMul
            context.S.list = config.animations
            task.spawn(function()
                if session ~= current then return end
                local ok,reason = pcall(handler,animator,track)
                if not ok then warnOnce(current,reason) end
            end)
        end
        local function bind(object)
            if session~=current or not flag[5][1] then return end
            if current.bound[object] then return end
            if object:IsA("Animator") then
                current.bound[object] = connect(object.AnimationPlayed,function(track)observe(object,track)end)
            elseif object:IsA("Humanoid") and not object:FindFirstChildOfClass("Animator") then
                current.bound[object] = connect(object.AnimationPlayed,function(track)observe(object,track)end)
            end
            if object:IsA("Animator") and object.Parent and current.bound[object.Parent] then
                current.bound[object.Parent]:Disconnect()
                current.bound[object.Parent]=nil
            end
        end
        -- Listen at Workspace so new characters, stands and Living containers
        -- are covered after respawn. Scan only Living when it already exists.
        connect(world.DescendantAdded,bind)
        for _,object in ipairs((world:FindFirstChild("Living") or world):GetDescendants()) do bind(object) end
        connect(input.InputBegan,function(event,processed)
            if event.KeyCode==Enum.KeyCode.F and not processed and not input:GetFocusedTextBox() then
                block.mine,block.down=true,true
            end
        end)
        connect(input.InputEnded,function(event)
            if event.KeyCode==Enum.KeyCode.F then
                block.mine,block.down,block.upAt=false,false,os.clock()
                if holds[Enum.KeyCode.F] then state.sendF(true)else state.sendF(false)end
            end
        end)
        connect(player.CharacterRemoving,function()
            api.Stop()
            local token=generation
            respawnConnection=player.CharacterAdded:Connect(function()
                if respawnConnection then respawnConnection:Disconnect();respawnConnection=nil end
                task.defer(function()
                    if generation==token and not destroyed and deps.IsEnabled and deps.IsEnabled() then api.Start() end
                end)
            end)
        end)
        return true
    end
    -- Adapter for the existing counter controller; AP timing stays at v45.
    function api.PrepareCounter(untilTime)
        if not session then return false end
        session.state.counterUntil=math.max(session.state.counterUntil,tonumber(untilTime)or os.clock())
        session.state.guardUntil=0
        return session.state.letGoF()
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest PvP/HUD patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyMenuStabilityPatch(main)
local function applyHealthMobilePatch(source)
 assert(#source==3389078,"TheBest PvP/HUD patch: unexpected source size")
 local edits={{At=42669,Old=[====[]====],New=[====[	mobileExploitJump = false,
]====]},
{At=63754,Old=[====[ local runtime={Build="v016.57 · 04.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====],New=[====[ local runtime={Build="v016.58 · 08.12.2026",Measuring=false,Stopped=false,JournalVersion=0,Translate=function(text)return tostring(text or "")end}
]====]},
{At=71136,Old=[====[)({Clock=os.clock,RequireGameHealth=true,Living=function()return workspace:FindFirstChild("Living")end})
]====],New=[====[)({Clock=os.clock,RequireGameHealth=false,Living=function()return workspace:FindFirstChild("Living")end})
]====]},
{At=135992,OldBytes=2097,Prefix=[====[		function stopFly()
			flyActive = false
			if flyConnection th]====],Suffix=[====[rection.Unit * _G.Config.flySpeed or Vector3.zero
			end)
		end
]====],New=[====[local flyHumanoid,flyStates
stopFly=function()
 flyActive=false
 if flyConnection then flyConnection:Disconnect();flyConnection=nil end
 if flyVelocity then flyVelocity:Destroy();flyVelocity=nil end
 local humanoid,states=flyHumanoid,flyStates
 flyHumanoid,flyStates=nil,nil
 -- Restore only settings owned by an actual flight, never enable ragdoll on startup.
 if humanoid and humanoid.Parent and states then
  for state,enabled in pairs(states) do humanoid:SetStateEnabled(state,enabled) end
  if humanoid.Health>0 and humanoid:GetState()==Enum.HumanoidStateType.Flying then
   humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
  end
 end
end
toggleFly=function()
 if not _G.Config.enableFly then return end
 if flyActive then stopFly();return end
 local _,humanoid,root=getCharacterParts()
 if not humanoid or not root or humanoid.Health<=0 then return end
 flyHumanoid=humanoid
 flyStates={
  [Enum.HumanoidStateType.FallingDown]=humanoid:GetStateEnabled(Enum.HumanoidStateType.FallingDown),
  [Enum.HumanoidStateType.Ragdoll]=humanoid:GetStateEnabled(Enum.HumanoidStateType.Ragdoll),
 }
 flyVelocity=Instance.new("BodyVelocity")
 flyVelocity.MaxForce=Vector3.new(math.huge,math.huge,math.huge)
 flyVelocity.Velocity=Vector3.zero;flyVelocity.P=1000;flyVelocity.Parent=root
 flyActive=true
 humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown,false)
 humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,false)
 humanoid:ChangeState(Enum.HumanoidStateType.Flying)
 flyConnection=RunService.Heartbeat:Connect(function()
  local _,currentHumanoid,currentRoot=getCharacterParts()
  if not flyActive or not flyVelocity or not root.Parent or currentHumanoid~=humanoid
   or currentRoot~=root or humanoid.Health<=0 then stopFly();return end
  local state=humanoid:GetState()
  if humanoid.PlatformStand or humanoid.Sit or state==Enum.HumanoidStateType.Physics
   or state==Enum.HumanoidStateType.Ragdoll or state==Enum.HumanoidStateType.FallingDown then
   stopFly();return
  end
  local camera=workspace.CurrentCamera
  if not camera then flyVelocity.Velocity=Vector3.zero;return end
  local direction=Vector3.zero
  if not UserInputService:GetFocusedTextBox() then
   if UserInputService:IsKeyDown(Enum.KeyCode.W) then direction+=camera.CFrame.LookVector end
   if UserInputService:IsKeyDown(Enum.KeyCode.S) then direction-=camera.CFrame.LookVector end
   if UserInputService:IsKeyDown(Enum.KeyCode.A) then direction-=camera.CFrame.RightVector end
   if UserInputService:IsKeyDown(Enum.KeyCode.D) then direction+=camera.CFrame.RightVector end
   if UserInputService:IsKeyDown(Enum.KeyCode.Space) then direction+=Vector3.new(0,1,0) end
   if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then direction-=Vector3.new(0,1,0) end
  end
  flyVelocity.Velocity=direction.Magnitude>0 and direction.Unit*_G.Config.flySpeed or Vector3.zero
 end)
end

]====]},
{At=193802,OldBytes=4992,Prefix=[====[		local succ, err = pcall(function()
			local Players = game:Get]====],Suffix=[====[		if not succ then
			warn("MOBILE EXPLOIT ERR: " .. err)
		end
]====],New=[====[local mobileJumpReady,mobileLastJump=true,-math.huge
local mobileConnection=RunService.RenderStepped:Connect(function()
 if not _G.Config.enableMobileExploit or flyActive or UserInputService:GetFocusedTextBox() then
  mobileExploitState.RestoreAll();return
 end
 local character,humanoid,root=getCharacterParts()
 local camera=workspace.CurrentCamera
 if not character or not root or not humanoid or humanoid.Health<=0 or not camera then
  mobileExploitState.RestoreAll();return
 end
 local state=humanoid:GetState()
 -- Do not rotate or apply strafe velocity during knockdown/physics states.
 if humanoid.PlatformStand or humanoid.Sit
  or state==Enum.HumanoidStateType.Physics or state==Enum.HumanoidStateType.Ragdoll
  or state==Enum.HumanoidStateType.FallingDown or state==Enum.HumanoidStateType.Dead then
  mobileExploitState.RestoreAll();return
 end
 local look,right=camera.CFrame.LookVector,camera.CFrame.RightVector
 local forward=Vector3.new(look.X,0,look.Z)
 if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift) then
  mobileExploitState.Set(humanoid,false)
  if forward.Magnitude>.01 then root.CFrame=CFrame.new(root.Position,root.Position+forward.Unit) end
 else mobileExploitState.RestoreAll() end
 if _G.Config.mobileExploitJump then
  local grounded=(state==Enum.HumanoidStateType.Running or state==Enum.HumanoidStateType.Landed)
   and humanoid.FloorMaterial~=Enum.Material.Air
  local pressed=UserInputService:IsKeyDown(Enum.KeyCode.Space)
  if not grounded or not pressed then mobileJumpReady=true end
  if grounded and pressed and mobileJumpReady and os.clock()-mobileLastJump>.15 then
   local velocity=root.Velocity
   root.Velocity=Vector3.new(velocity.X,50,velocity.Z)
   mobileJumpReady=false;mobileLastJump=os.clock()
  end
 else mobileJumpReady=true end
 if state~=Enum.HumanoidStateType.Freefall and state~=Enum.HumanoidStateType.Jumping then return end
 local direction=Vector3.zero
 if UserInputService:IsKeyDown(Enum.KeyCode.W) then direction+=forward end
 if UserInputService:IsKeyDown(Enum.KeyCode.S) then direction-=forward end
 if UserInputService:IsKeyDown(Enum.KeyCode.A) then direction-=Vector3.new(right.X,0,right.Z) end
 if UserInputService:IsKeyDown(Enum.KeyCode.D) then direction+=Vector3.new(right.X,0,right.Z) end
 if direction.Magnitude==0 then return end
 local velocity=root.Velocity
 local horizontal=Vector3.new(velocity.X,0,velocity.Z)
 local speed=math.max(horizontal.Magnitude,math.clamp(tonumber(_G.Config.meStrafeSpeed) or 16,1,100))
 local target=direction.Unit*speed
 root.Velocity=Vector3.new(horizontal.X+(target.X-horizontal.X)*.15,velocity.Y,horizontal.Z+(target.Z-horizontal.Z)*.15)
end)

addFunctionConnection(mobileConnection)

]====]},
{At=221148,Old=[====[]====],New=[====[["Mobile Exploit: Jump Assist"]="Мобильный эксплойт: усиленный прыжок",
["Hold Shift to turn. Jump Assist is optional; it only boosts jumps from the ground."]="Удерживай Shift для поворота. Усиленный прыжок включается отдельно и работает только с земли.",
]====]},
{At=661779,Old=[====[]====],New=[====[				captureRoot(root)
				if root.CanCollide then root.CanCollide=false end
]====]},
{At=686599,Old=[====[]====],New=[====[Library:CreateToggle(movementSection,"Mobile Exploit: Jump Assist",_G.Config.mobileExploitJump,function(value)
 _G.Config.mobileExploitJump=value==true;SaveConfig()
end)
Library:CreateStatusLabel(movementSection,"Hold Shift to turn. Jump Assist is optional; it only boosts jumps from the ground.")
]====]}}
 local pieces,cursor={},1
 for _,edit in ipairs(edits)do
  local start=edit.At+1
  local oldBytes=edit.OldBytes or #edit.Old
  local previous=source:sub(start,start+oldBytes-1)
  assert(edit.Old and previous==edit.Old or not edit.Old and previous:sub(1,#edit.Prefix)==edit.Prefix and previous:sub(-#edit.Suffix)==edit.Suffix,"TheBest PvP/HUD patch: source mismatch")
  table.insert(pieces,source:sub(cursor,edit.At));table.insert(pieces,edit.New);cursor=start+oldBytes
 end
 table.insert(pieces,source:sub(cursor));return table.concat(pieces)
end
main=applyHealthMobilePatch(main)

if type(_G.TheBestGameUICleanup)=="function" then pcall(_G.TheBestGameUICleanup);_G.TheBestGameUICleanup=nil;_G.TheBestGameUIController=nil;_G.TheBestPlayerListIdentityCleanup=nil end
assert(#main<32*1024*1024,"TheBest: main source exceeds execution limit")
startTheBest(main)
