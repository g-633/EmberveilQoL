local EVQ = {}
EmberveilQoL = EVQ

EVQ.name = "EmberveilQoL"
EVQ.version = "0.4.0"
EVQ.modules = {}
EVQ.locales = {}
EVQ.initialized = false

local SCHEMA_VERSION = 4

local DEFAULTS = {
  vendor = false,
  repair = false,
}

local VALID_QUEST_MODES = {
  off = true,
  instant = true,
  auto = true,
}

local function BoolLabel(value)
  return value and EVQ:T("state.on") or EVQ:T("state.off")
end

function EVQ:Print(message)
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
    DEFAULT_CHAT_FRAME:AddMessage("|cffeda55fEmberveilQoL:|r " .. tostring(message))
  end
end

function EVQ:RegisterLocale(locale, strings)
  if type(locale) ~= "string" or type(strings) ~= "table" then return end
  self.locales[locale] = strings
end

function EVQ:ResolveLocaleName(value)
  if type(value) ~= "string" or value == "" then return nil end
  if string.lower(value) == "auto" then return "auto" end

  local key
  for key in pairs(self.locales) do
    if string.lower(key) == string.lower(value) then return key end
  end
  return nil
end

function EVQ:ActiveLocale()
  local configured = self.db and self.db.locale or "auto"
  if configured ~= "auto" and self.locales[configured] then
    return configured
  end

  if type(GetLocale) == "function" then
    local ok, detected = pcall(GetLocale)
    if ok and type(detected) == "string" and self.locales[detected] then
      return detected
    end
  end

  return "enUS"
end

function EVQ:T(key, a, b, c, d)
  local locale = self:ActiveLocale()
  local dictionary = self.locales[locale] or self.locales.enUS or {}
  local fallback = self.locales.enUS or {}
  local text = dictionary[key] or fallback[key] or key

  if a ~= nil and type(text) == "string" then
    local ok, formatted = pcall(string.format, text, a, b, c, d)
    if ok then return formatted end
  end
  return text
end

function EVQ:EnsureDB()
  if type(EmberveilQoLDB) ~= "table" then
    EmberveilQoLDB = {}
  end

  local schema = tonumber(EmberveilQoLDB._schemaVersion) or 0

  if schema == 0 then
    EmberveilQoLDB.quest = false
    EmberveilQoLDB.questMode = "off"
    EmberveilQoLDB.vendor = false
    EmberveilQoLDB.repair = false
    EmberveilQoLDB.locale = "auto"
  end

  if schema < 4 then
    local oldMode = EmberveilQoLDB.questMode
    if type(oldMode) ~= "string" or not VALID_QUEST_MODES[string.lower(oldMode)] then
      EmberveilQoLDB.questMode = EmberveilQoLDB.quest == true and "auto" or "off"
    end
  end

  local key, value
  for key, value in pairs(DEFAULTS) do
    if type(EmberveilQoLDB[key]) ~= "boolean" then
      EmberveilQoLDB[key] = value
    end
  end

  if type(EmberveilQoLDB.questMode) ~= "string" or
     not VALID_QUEST_MODES[string.lower(EmberveilQoLDB.questMode)] then
    EmberveilQoLDB.questMode = "off"
  else
    EmberveilQoLDB.questMode = string.lower(EmberveilQoLDB.questMode)
  end

  EmberveilQoLDB.quest = EmberveilQoLDB.questMode == "auto"

  if not self:ResolveLocaleName(EmberveilQoLDB.locale) then
    EmberveilQoLDB.locale = "auto"
  end

  EmberveilQoLDB._schemaVersion = SCHEMA_VERSION
  self.db = EmberveilQoLDB
  return self.db
end

function EVQ:RegisterModule(name, module)
  if type(name) ~= "string" or type(module) ~= "table" then return end
  self.modules[name] = module
end

local function ModuleReason(owner, module, keyField, argField, textField, fallbackKey)
  if module and type(module[keyField]) == "string" then
    return owner:T(module[keyField], module[argField])
  end
  if module and type(module[textField]) == "string" then
    return module[textField]
  end
  return owner:T(fallbackKey)
end

function EVQ:QuestModeAvailability(mode)
  mode = type(mode) == "string" and string.lower(mode) or "off"
  if mode == "off" then return true end

  local quest = self.modules.quest
  if not quest then return false, self:T("reason.moduleMissing") end

  if type(quest.CanSetMode) == "function" then
    local ok, reasonKey, reasonArg = quest:CanSetMode(mode)
    if ok then return true end
    if type(reasonKey) == "string" then
      return false, self:T(reasonKey, reasonArg)
    end
    return false, self:T("reason.notAvailable")
  end

  if quest.available == false then
    return false, ModuleReason(self, quest, "reasonKey", "reasonArg", "reason",
      "reason.notAvailable")
  end
  return true
end

function EVQ:FeatureAvailability(name)
  if name == "quest" then
    return self:QuestModeAvailability("instant")
  end

  if name == "repair" then
    local vendor = self.modules.vendor
    if not vendor then return false, self:T("reason.vendorModuleMissing") end
    if vendor.repairAvailable then return true end
    return false, ModuleReason(self, vendor, "repairReasonKey", "repairReasonArg",
      "repairReason", "reason.repairUnknown")
  end

  local module = self.modules[name]
  if not module then return false, self:T("reason.moduleMissing") end
  if module.available == false then
    return false, ModuleReason(self, module, "reasonKey", "reasonArg", "reason",
      "reason.notAvailable")
  end
  return true
end

function EVQ:ApplyFeature(name)
  if name == "quest" then
    local quest = self.modules.quest
    local mode = self.db and self.db.questMode or "off"
    if quest and type(quest.SetMode) == "function" then
      return quest:SetMode(mode)
    end
    return mode == "off"
  end

  local enabled = self.db and self.db[name] and true or false

  if name == "repair" then
    local vendor = self.modules.vendor
    if vendor and type(vendor.SetRepairEnabled) == "function" then
      return vendor:SetRepairEnabled(enabled)
    end
    return false
  end

  local module = self.modules[name]
  if module and type(module.SetEnabled) == "function" then
    return module:SetEnabled(enabled)
  end
  return false
end

function EVQ:QuestModeLabel(mode)
  mode = type(mode) == "string" and string.lower(mode) or "off"
  return self:T("quest.mode." .. mode)
end

function EVQ:SetQuestMode(mode, silent)
  self:EnsureDB()

  mode = type(mode) == "string" and string.lower(mode) or ""
  if mode == "on" then mode = "auto" end

  if not VALID_QUEST_MODES[mode] then
    if not silent then self:Print(self:T("error.expectedQuestMode")) end
    return false
  end

  local available, reason = self:QuestModeAvailability(mode)
  if mode ~= "off" and not available then
    if not silent then self:Print(self:T("error.cannotEnable", "quest", tostring(reason))) end
    return false
  end

  local previousMode = self.db.questMode or "off"
  local quest = self.modules.quest

  if quest and type(quest.SetMode) == "function" then
    local applied = quest:SetMode(mode)
    if applied == false then
      pcall(quest.SetMode, quest, previousMode)
      local _, freshReason = self:QuestModeAvailability(mode)
      if not silent then
        self:Print(self:T("error.cannotEnable", "quest", tostring(freshReason or reason)))
      end
      return false
    end
  elseif mode ~= "off" then
    if not silent then
      self:Print(self:T("error.cannotEnable", "quest", self:T("reason.moduleMissing")))
    end
    return false
  end

  self.db.questMode = mode
  self.db.quest = mode == "auto"
  if not silent then self:Print(self:T("quest.changed", self:QuestModeLabel(mode))) end
  return true
end

function EVQ:SetFeature(name, enabled, silent)
  self:EnsureDB()

  if name == "quest" then
    return self:SetQuestMode(enabled and "auto" or "off", silent)
  end

  local available, reason = self:FeatureAvailability(name)
  if enabled and not available then
    self.db[name] = false
    if not silent then self:Print(self:T("error.cannotEnable", name, tostring(reason))) end
    return false
  end

  self.db[name] = enabled and true or false
  local applied = self:ApplyFeature(name)

  if enabled and applied == false then
    self.db[name] = false
    local _, freshReason = self:FeatureAvailability(name)
    if not silent then self:Print(self:T("error.cannotEnable", name, tostring(freshReason))) end
    return false
  end

  if not silent then self:Print(self:T("status.changed", name, BoolLabel(self.db[name]))) end
  return true
end

function EVQ:SetLocale(value, silent)
  self:EnsureDB()
  local resolved = self:ResolveLocaleName(value)
  if not resolved then
    if not silent then self:Print(self:T("error.unknownLocale", tostring(value))) end
    return false
  end

  self.db.locale = resolved
  if not silent then
    self:Print(self:T("locale.changed", resolved == "auto" and self:ActiveLocale() or resolved))
  end
  return true
end

function EVQ:StatusLine(name)
  local available, reason = self:FeatureAvailability(name)
  local suffix
  if available then
    suffix = self:T("status.ready")
  else
    suffix = self:T("status.unavailable", tostring(reason))
  end

  if name == "quest" then
    return self:T("status.feature", "quest", self:QuestModeLabel(self.db.questMode), suffix)
  end

  local enabled = self.db and self.db[name] and true or false
  return self:T("status.feature", name, BoolLabel(enabled), suffix)
end

function EVQ:PrintStatus()
  self:EnsureDB()
  self:Print(self:T("status.version", self.version))
  self:Print(self:T("status.locale", self:ActiveLocale()))
  self:Print(self:StatusLine("quest"))
  self:Print(self:StatusLine("vendor"))
  self:Print(self:StatusLine("repair"))
end

function EVQ:PrintHelp()
  self:Print(self:T("help.header"))
  self:Print("/evqol - GUI")
  self:Print("/evqol gui")
  self:Print("/evqol status")

  local localeNames = {}
  local locale
  for locale in pairs(self.locales) do
    table.insert(localeNames, locale)
  end
  table.sort(localeNames)
  table.insert(localeNames, 1, "auto")
  self:Print("/evqol locale " .. table.concat(localeNames, "|"))

  self:Print("/evqol quest off|instant|auto")
  self:Print("/evqol vendor on|off")
  self:Print("/evqol repair on|off")
end

local function ParseCommand(message)
  local _, _, command, value = string.find(message or "", "^%s*(%S*)%s*(%S*)")
  command = string.lower(command or "")
  return command, value or ""
end

function EVQ:SlashCommand(message)
  if not self.initialized then self:Initialize() end

  local command, value = ParseCommand(message)
  if command == "" or command == "gui" or command == "config" or command == "settings" then
    if not self:ToggleGUI() then self:PrintHelp() end
    return
  end

  if command == "status" then
    self:PrintStatus()
    return
  end

  if command == "locale" then
    if value == "" then
      self:Print(self:T("status.locale", self:ActiveLocale()))
    else
      self:SetLocale(value)
    end
    return
  end

  if command == "quest" then
    self:SetQuestMode(value)
    return
  end

  if command ~= "vendor" and command ~= "repair" then
    self:PrintHelp()
    return
  end

  local lowered = string.lower(value)
  if lowered == "on" then
    self:SetFeature(command, true)
  elseif lowered == "off" then
    self:SetFeature(command, false)
  else
    self:Print(self:T("error.expectedToggle", command))
  end
end

function EVQ:Initialize()
  if self.initialized then return end
  self:EnsureDB()
  self.initialized = true

  local name
  for name in pairs(self.modules) do
    if name ~= "quest" then
      local applied = self:ApplyFeature(name)
      if self.db[name] and applied == false then
        self.db[name] = false
      end
    end
  end

  if self:ApplyFeature("quest") == false and self.db.questMode ~= "off" then
    self.db.questMode = "off"
    self.db.quest = false
    self:ApplyFeature("quest")
  end

  if self.db.repair and self:ApplyFeature("repair") == false then
    self.db.repair = false
  end
end

if type(SlashCmdList) == "table" then
  SLASH_EMBERVEILQOL1 = "/evqol"
  SlashCmdList["EMBERVEILQOL"] = function(message)
    if type(message) ~= "string" then message = arg1 end
    if type(message) ~= "string" then message = "" end
    EVQ:SlashCommand(message)
  end
end
