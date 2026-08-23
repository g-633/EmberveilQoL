local EVQ = EmberveilQoL
if not EVQ then return end

local nativeInstantTextAvailable = type(QUEST_FADING_DISABLE) == "string"
local cpsInstantTextAvailable = type(QUEST_DESCRIPTION_GRADIENT_CPS) == "number"

local Quest = {
  available = true,
  active = false,
  mode = "off",
  instantTextAvailable = nativeInstantTextAvailable or cpsInstantTextAvailable,
}

local FAST_QUEST_CPS = 1000000
local previousQuestFade = nil
local ownsQuestFade = false
local previousQuestCPS = nil
local ownsQuestCPS = false
local frame = nil
local registered = false

-- Turn-in state is deliberately event-driven. We do not add QUEST_FINISHED or
-- a timer merely to reset state because that event is not yet in the shared
-- Emberveil event matrix. A new QUEST_DETAIL or QUEST_PROGRESS starts a fresh
-- interaction and clears stale guards.
local turnInPhase = "idle"
local turnInManual = false
local progressHandled = false
local rewardHandled = false
local rewardGuardShown = false

local QUEST_EVENTS = {
  "GOSSIP_SHOW",
  "QUEST_GREETING",
  "QUEST_DETAIL",
  "QUEST_PROGRESS",
  "QUEST_COMPLETE",
}

local requiredAuto = {
  { name = "CreateFrame", value = CreateFrame },
  { name = "GetGossipAvailableQuests", value = GetGossipAvailableQuests },
  { name = "SelectGossipAvailableQuest", value = SelectGossipAvailableQuest },
  { name = "GetNumAvailableQuests", value = GetNumAvailableQuests },
  { name = "SelectAvailableQuest", value = SelectAvailableQuest },
  { name = "AcceptQuest", value = AcceptQuest },
  { name = "IsQuestCompletable", value = IsQuestCompletable },
  { name = "CompleteQuest", value = CompleteQuest },
  { name = "GetNumQuestChoices", value = GetNumQuestChoices },
  { name = "GetQuestReward", value = GetQuestReward },
  { name = "IsShiftKeyDown", value = IsShiftKeyDown },
}

local missingAuto = {}
local i
for i = 1, table.getn(requiredAuto) do
  if type(requiredAuto[i].value) ~= "function" then
    table.insert(missingAuto, requiredAuto[i].name)
  end
end

Quest.autoMissing = table.concat(missingAuto, ", ")
Quest.autoAvailable = Quest.instantTextAvailable and table.getn(missingAuto) == 0

if not Quest.instantTextAvailable then
  Quest.available = false
  Quest.reasonKey = "reason.questInstantUnavailable"
end

local function ShiftBypass()
  local ok, value = pcall(IsShiftKeyDown)
  return ok and value and true or false
end

local function EnableInstantText()
  if not Quest.instantTextAvailable then return false end

  if type(QUEST_FADING_DISABLE) == "string" then
    if not ownsQuestFade then
      previousQuestFade = QUEST_FADING_DISABLE
      ownsQuestFade = true
    end
    QUEST_FADING_DISABLE = "1"
    return true
  end

  if type(QUEST_DESCRIPTION_GRADIENT_CPS) ~= "number" then return false end

  if not ownsQuestCPS then
    previousQuestCPS = QUEST_DESCRIPTION_GRADIENT_CPS
    ownsQuestCPS = true
  end

  QUEST_DESCRIPTION_GRADIENT_CPS = FAST_QUEST_CPS
  return true
end

local function DisableInstantText()
  if ownsQuestFade then
    if QUEST_FADING_DISABLE == "1" and type(previousQuestFade) == "string" then
      QUEST_FADING_DISABLE = previousQuestFade
    end
    ownsQuestFade = false
    previousQuestFade = nil
  end

  if ownsQuestCPS then
    if QUEST_DESCRIPTION_GRADIENT_CPS == FAST_QUEST_CPS and
       type(previousQuestCPS) == "number" then
      QUEST_DESCRIPTION_GRADIENT_CPS = previousQuestCPS
    end
    ownsQuestCPS = false
    previousQuestCPS = nil
  end
end

local function ResolveEvent(a, b)
  if type(a) == "string" then return a end
  if type(b) == "string" then return b end
  if type(event) == "string" then return event end
  return nil
end

local function ResetTurnInState(phase)
  turnInPhase = phase or "idle"
  turnInManual = false
  progressHandled = false
  rewardHandled = false
  rewardGuardShown = false
end

local function BeginOrContinueProgress()
  if turnInPhase ~= "progress" then
    ResetTurnInState("progress")
    turnInManual = ShiftBypass()
  elseif ShiftBypass() then
    turnInManual = true
  end
end

local function BeginOrContinueReward()
  if turnInPhase == "progress" then
    turnInPhase = "complete"
  elseif turnInPhase ~= "complete" then
    ResetTurnInState("complete")
    turnInManual = ShiftBypass()
  end

  if ShiftBypass() then
    turnInManual = true
  end
end

local function HandleGossipShow()
  if ShiftBypass() then return end

  local available = { GetGossipAvailableQuests() }
  local count = math.floor(table.getn(available) / 2)
  if count == 1 then
    SelectGossipAvailableQuest(1)
  end
end

local function HandleQuestGreeting()
  if ShiftBypass() then return end

  local count = tonumber(GetNumAvailableQuests()) or 0
  if count == 1 then
    SelectAvailableQuest(1)
  end
end

local function HandleQuestEvent(eventName)
  if Quest.mode ~= "auto" then return end

  if eventName == "GOSSIP_SHOW" then
    HandleGossipShow()
    return
  end

  if eventName == "QUEST_GREETING" then
    HandleQuestGreeting()
    return
  end

  if eventName == "QUEST_DETAIL" then
    ResetTurnInState("idle")
    if ShiftBypass() then return end
    AcceptQuest()
    return
  end

  if eventName == "QUEST_PROGRESS" then
    BeginOrContinueProgress()
    if turnInManual or progressHandled then return end

    if IsQuestCompletable() then
      progressHandled = true
      CompleteQuest()
    end
    return
  end

  if eventName == "QUEST_COMPLETE" then
    BeginOrContinueReward()
    if turnInManual or rewardHandled then return end

    local choices = tonumber(GetNumQuestChoices()) or 0

    if choices > 1 then
      if not rewardGuardShown then
        EVQ:Print(EVQ:T("quest.multipleRewards"))
        rewardGuardShown = true
      end
      return
    end

    rewardHandled = true
    rewardGuardShown = false

    if choices == 1 then
      GetQuestReward(1)
    else
      GetQuestReward()
    end
  end
end

local function EnsureFrame()
  if frame then return true end

  local ok, created = pcall(CreateFrame, "Frame", "EmberveilQoLQuestFrame", UIParent)
  if not ok or not created then
    Quest.reasonKey = "reason.questFrame"
    Quest.reasonArg = nil
    return false
  end

  frame = created
  frame:SetScript("OnEvent", function(a, b)
    HandleQuestEvent(ResolveEvent(a, b))
  end)
  return true
end

local function RegisterEvents()
  if registered then return true end
  if not EnsureFrame() then return false end

  local index
  for index = 1, table.getn(QUEST_EVENTS) do
    local name = QUEST_EVENTS[index]
    local ok = pcall(frame.RegisterEvent, frame, name)
    if not ok then
      Quest.reasonKey = "reason.questEventRegister"
      Quest.reasonArg = name

      local undo
      for undo = 1, index - 1 do
        pcall(frame.UnregisterEvent, frame, QUEST_EVENTS[undo])
      end
      return false
    end
  end

  registered = true
  return true
end

local function UnregisterEvents()
  if not frame or not registered then return end

  local index
  for index = 1, table.getn(QUEST_EVENTS) do
    pcall(frame.UnregisterEvent, frame, QUEST_EVENTS[index])
  end
  registered = false
end

function Quest:CanSetMode(mode)
  mode = type(mode) == "string" and string.lower(mode) or "off"

  if mode == "off" then return true end

  if not self.instantTextAvailable then
    return false, "reason.questInstantUnavailable"
  end

  if mode == "instant" then return true end

  if mode == "auto" then
    if self.autoAvailable then return true end
    return false, "reason.missingApi", self.autoMissing
  end

  return false, "reason.notAvailable"
end

function Quest:SetMode(mode)
  mode = type(mode) == "string" and string.lower(mode) or "off"

  local canSet, reasonKey, reasonArg = self:CanSetMode(mode)
  if not canSet then
    self.reasonKey = reasonKey
    self.reasonArg = reasonArg
    return false
  end

  if mode == "off" then
    self.mode = "off"
    self.active = false
    ResetTurnInState("idle")
    UnregisterEvents()
    DisableInstantText()
    self.reasonKey = nil
    self.reasonArg = nil
    return true
  end

  if mode == "instant" then
    if not EnableInstantText() then return false end
    self.mode = "instant"
    self.active = true
    ResetTurnInState("idle")
    UnregisterEvents()
    self.reasonKey = nil
    self.reasonArg = nil
    return true
  end

  if not RegisterEvents() then return false end
  if not EnableInstantText() then
    UnregisterEvents()
    return false
  end

  self.mode = "auto"
  self.active = true
  ResetTurnInState("idle")
  self.reasonKey = nil
  self.reasonArg = nil
  return true
end

function Quest:SetEnabled(enabled)
  return self:SetMode(enabled and "auto" or "off")
end

EVQ:RegisterModule("quest", Quest)
