local EVQ = EmberveilQoL
if not EVQ then return end

local UI = {
  frame = nil,
  controls = {},
  sections = {},
  rows = {},
}

local QUEST_VALUES = { "off", "instant", "auto" }
local TOGGLE_VALUES = { "off", "on" }

local META = {
  quest = {
    labelKey = "ui.quest",
    descriptionKey = "tooltip.quest",
    valueDescriptionPrefix = "quest.desc.",
  },
  merchant = {
    titleKey = "ui.section.merchant",
    descriptionKey = "tooltip.section.merchant",
  },
  vendor = {
    labelKey = "ui.vendor",
    descriptionKey = "tooltip.vendor",
    valueDescriptionPrefix = "tooltip.vendor.",
  },
  repair = {
    labelKey = "ui.repair",
    descriptionKey = "tooltip.repair",
    valueDescriptionPrefix = "tooltip.repair.",
  },
  general = {
    titleKey = "ui.section.general",
    descriptionKey = "tooltip.section.general",
  },
  locale = {
    labelKey = "ui.locale",
    descriptionKey = "tooltip.locale",
    valueDescriptionPrefix = "tooltip.locale.",
  },
}

local function RegisteredLocaleValues()
  local values = { "auto" }
  local locales = {}
  local locale

  for locale in pairs(EVQ.locales or {}) do
    table.insert(locales, locale)
  end

  table.sort(locales)

  local i
  for i = 1, table.getn(locales) do
    table.insert(values, locales[i])
  end

  return values
end

local function LocaleLabel(value)
  if value == "auto" then return EVQ:T("ui.locale.auto") end

  local key = "ui.locale." .. tostring(value)
  local translated = EVQ:T(key)
  if translated == key then return tostring(value) end
  return translated
end

local function ToggleLabel(value)
  return value == "on" and EVQ:T("ui.toggle.on") or EVQ:T("ui.toggle.off")
end

local function IndexOf(values, value)
  local i
  for i = 1, table.getn(values) do
    if values[i] == value then return i end
  end
  return 1
end

local function StepValue(values, current, delta)
  local count = table.getn(values)
  if count <= 0 then return current end

  local index = IndexOf(values, current) + delta
  if index < 1 then index = count end
  if index > count then index = 1 end
  return values[index]
end

local function LocalizedOrFallback(key, fallbackKey)
  if type(key) ~= "string" or key == "" then return "" end

  local text = EVQ:T(key)
  if text ~= key then return text end

  if type(fallbackKey) == "string" and fallbackKey ~= "" then
    local fallback = EVQ:T(fallbackKey)
    if fallback ~= fallbackKey then return fallback end
  end

  return ""
end

local function TooltipReady()
  return GameTooltip and
    type(GameTooltip.SetOwner) == "function" and
    type(GameTooltip.SetText) == "function" and
    type(GameTooltip.Show) == "function" and
    type(GameTooltip.Hide) == "function"
end

local function HideTooltip()
  if GameTooltip and type(GameTooltip.Hide) == "function" then
    pcall(GameTooltip.Hide, GameTooltip)
  end
end

local function ShowTooltip(owner, title, description)
  if not TooltipReady() or not owner then return end

  title = tostring(title or "")
  description = tostring(description or "")
  if title == "" and description == "" then return end

  local ok = pcall(function()
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 0.82, 0.28)
    if description ~= "" and type(GameTooltip.AddLine) == "function" then
      GameTooltip:AddLine(description, 0.90, 0.90, 0.90, true)
    end
    GameTooltip:Show()
  end)

  if not ok then HideTooltip() end
end

local function ResolveProvider(provider)
  if type(provider) == "function" then
    local ok, value = pcall(provider)
    if ok then return value end
    return ""
  end
  return provider
end

local function AttachTooltip(owner, titleProvider, descriptionProvider)
  if not owner or type(owner.SetScript) ~= "function" then return end

  owner:SetScript("OnEnter", function()
    ShowTooltip(
      owner,
      ResolveProvider(titleProvider),
      ResolveProvider(descriptionProvider)
    )
  end)
  owner:SetScript("OnLeave", HideTooltip)
end

local function ApplyPanelBackdrop(frame)
  frame:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
  })
  frame:SetBackdropColor(0.02, 0.02, 0.02, 1)
  frame:SetBackdropBorderColor(0.20, 0.20, 0.20, 1)
end

local function ApplyControlBackdrop(frame)
  frame:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 8,
    edgeSize = 8,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
  })
end

local function CreateFlatButton(name, parent, width, height)
  local button = CreateFrame("Button", name, parent)
  button:SetWidth(width)
  button:SetHeight(height)
  ApplyControlBackdrop(button)

  button.label = button:CreateFontString(name .. "Text", "OVERLAY", "GameFontHighlightSmall")
  button.label:SetPoint("CENTER", button, "CENTER", 0, 0)
  button.label:SetJustifyH("CENTER")
  return button
end

local function StyleFlatButton(button, active, enabled)
  if enabled then
    button:Enable()
    button:SetAlpha(1)

    if active then
      button:SetBackdropColor(0.20, 0.145, 0.045, 1)
      button:SetBackdropBorderColor(0.60, 0.45, 0.14, 1)
      button.label:SetTextColor(1, 0.82, 0.28)
    else
      button:SetBackdropColor(0.05, 0.05, 0.05, 1)
      button:SetBackdropBorderColor(0.20, 0.20, 0.20, 1)
      button.label:SetTextColor(0.82, 0.82, 0.82)
    end
  else
    button:Disable()
    button:SetAlpha(0.55)
    button:SetBackdropColor(0.04, 0.04, 0.04, 1)
    button:SetBackdropBorderColor(0.13, 0.13, 0.13, 1)
    button.label:SetTextColor(0.48, 0.48, 0.48)
  end
end

local function CreateSection(parent, id, meta, y)
  local section = CreateFrame("Frame", "EmberveilQoL" .. id .. "Section", parent)
  section:SetWidth(372)
  section:SetHeight(20)
  section:SetPoint("TOPLEFT", parent, "TOPLEFT", 24, y)
  section:EnableMouse(true)

  section.title = section:CreateFontString(
    "EmberveilQoL" .. id .. "SectionTitle", "OVERLAY", "GameFontHighlightSmall")
  section.title:SetPoint("TOPLEFT", section, "TOPLEFT", 0, 0)
  section.title:SetTextColor(0.86, 0.70, 0.32)

  section.line = section:CreateTexture("EmberveilQoL" .. id .. "SectionLine", "ARTWORK")
  section.line:SetTexture(0.30, 0.30, 0.30)
  section.line:SetAlpha(0.95)
  section.line:SetHeight(1)
  section.line:SetPoint("BOTTOMLEFT", section, "BOTTOMLEFT", 0, 1)
  section.line:SetPoint("BOTTOMRIGHT", section, "BOTTOMRIGHT", 0, 1)

  AttachTooltip(
    section,
    function() return EVQ:T(meta.titleKey) end,
    function() return LocalizedOrFallback(meta.descriptionKey) end
  )

  UI.sections[id] = { frame = section, meta = meta }
  return section
end

local function CreateSettingRow(parent, id, meta, y, labelWidth)
  local row = CreateFrame("Frame", "EmberveilQoL" .. id .. "Row", parent)
  row:SetWidth(372)
  row:SetHeight(28)
  row:SetPoint("TOPLEFT", parent, "TOPLEFT", 24, y)

  local labelHit = CreateFrame("Frame", "EmberveilQoL" .. id .. "LabelHit", row)
  labelHit:SetWidth(labelWidth or 150)
  labelHit:SetHeight(28)
  labelHit:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
  labelHit:EnableMouse(true)

  local label = labelHit:CreateFontString(
    "EmberveilQoL" .. id .. "Label", "OVERLAY", "GameFontHighlight")
  label:SetPoint("LEFT", labelHit, "LEFT", 0, 0)
  label:SetTextColor(0.90, 0.90, 0.90)

  AttachTooltip(
    labelHit,
    function() return EVQ:T(meta.labelKey) end,
    function() return LocalizedOrFallback(meta.descriptionKey) end
  )

  UI.rows[id] = {
    frame = row,
    labelHit = labelHit,
    label = label,
    meta = meta,
  }
  return row
end

local function CreateSegmentClick(control, value)
  return function()
    control.setValue(value)
    UI:Refresh()
  end
end

local function CreateSegmentedControl(parent, id, values, x, totalWidth, height,
  getValue, setValue, labelValue, isValueAvailable, valueDescription)

  local control = {
    values = values,
    getValue = getValue,
    setValue = setValue,
    labelValue = labelValue,
    isValueAvailable = isValueAvailable,
    valueDescription = valueDescription,
    buttons = {},
  }

  local count = table.getn(values)
  local gap = 3
  local buttonWidth = math.floor((totalWidth - gap * (count - 1)) / count)
  local offset = x
  local i

  for i = 1, count do
    local value = values[i]
    local button = CreateFlatButton(
      "EmberveilQoL" .. id .. "Segment" .. i, parent, buttonWidth, height)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", offset, -1)
    button:SetScript("OnClick", CreateSegmentClick(control, value))

    AttachTooltip(
      button,
      function() return control.labelValue(value) end,
      function()
        if type(control.valueDescription) == "function" then
          return control.valueDescription(value)
        end
        return ""
      end
    )

    table.insert(control.buttons, { button = button, value = value })
    offset = offset + buttonWidth + gap
  end

  UI.controls[id] = control
  return control
end

local function RefreshSegmentedControl(control)
  local current = control.getValue()
  local i

  for i = 1, table.getn(control.buttons) do
    local entry = control.buttons[i]
    local enabled = true

    if control.isValueAvailable then
      enabled = control.isValueAvailable(entry.value) and true or false
    end

    entry.button.label:SetText(control.labelValue(entry.value))
    StyleFlatButton(entry.button, current == entry.value, enabled)
  end
end

local function CreateCycleSelector(parent, id, values, x, width, height,
  getValue, setValue, labelValue, valueDescription)

  local control = {
    values = values,
    getValue = getValue,
    setValue = setValue,
    labelValue = labelValue,
    valueDescription = valueDescription,
  }

  control.button = CreateFlatButton("EmberveilQoL" .. id .. "Cycle", parent, width, height)
  control.button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -1)
  control.button:SetScript("OnClick", function()
    control.setValue(StepValue(control.values, control.getValue(), 1))
    UI:Refresh()

    local description = ""
    if type(control.valueDescription) == "function" then
      description = control.valueDescription(control.getValue())
    end
    ShowTooltip(control.button, control.labelValue(control.getValue()), description)
  end)

  AttachTooltip(
    control.button,
    function() return control.labelValue(control.getValue()) end,
    function()
      if type(control.valueDescription) == "function" then
        return control.valueDescription(control.getValue())
      end
      return ""
    end
  )

  UI.controls[id] = control
  return control
end

local function RefreshCycleSelector(control)
  control.button.label:SetText(control.labelValue(control.getValue()))
  StyleFlatButton(control.button, true, true)
end

local function CreateFrameOnce()
  if UI.frame then return UI.frame end

  local frame = CreateFrame("Frame", "EmberveilQoLSettingsFrame", UIParent)
  frame:SetWidth(420)
  frame:SetHeight(292)
  frame:SetPoint("CENTER", UIParent, "CENTER", 0, 24)
  frame:SetFrameStrata("DIALOG")
  ApplyPanelBackdrop(frame)
  frame:EnableMouse(true)
  frame:SetScript("OnHide", HideTooltip)
  frame:Hide()

  UI.frame = frame

  UI.title = frame:CreateFontString(
    "EmberveilQoLSettingsTitle", "OVERLAY", "GameFontNormalLarge")
  UI.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 24, -22)

  UI.version = frame:CreateFontString(
    "EmberveilQoLSettingsVersion", "OVERLAY", "GameFontHighlightSmall")
  UI.version:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -50, -25)
  UI.version:SetTextColor(0.60, 0.60, 0.60)

  local close = CreateFlatButton("EmberveilQoLSettingsClose", frame, 25, 23)
  close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -13, -13)
  close.label:SetText("X")
  StyleFlatButton(close, false, true)
  close:SetScript("OnClick", function() UI:Hide() end)

  local topLine = frame:CreateTexture("EmberveilQoLSettingsTopLine", "ARTWORK")
  topLine:SetTexture(0.24, 0.24, 0.24)
  topLine:SetAlpha(0.95)
  topLine:SetHeight(1)
  topLine:SetPoint("TOPLEFT", frame, "TOPLEFT", 24, -54)
  topLine:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -24, -54)

  local questRow = CreateSettingRow(frame, "Quest", META.quest, -76, 88)
  CreateSegmentedControl(
    questRow,
    "Quest",
    QUEST_VALUES,
    92,
    280,
    26,
    function()
      EVQ:EnsureDB()
      return EVQ.db.questMode or "off"
    end,
    function(value)
      EVQ:SetQuestMode(value, true)
    end,
    function(value)
      return EVQ:QuestModeLabel(value)
    end,
    function(value)
      local available = EVQ:QuestModeAvailability(value)
      return available and true or false
    end,
    function(value)
      return LocalizedOrFallback(META.quest.valueDescriptionPrefix .. tostring(value), META.quest.descriptionKey)
    end
  )

  CreateSection(frame, "Merchant", META.merchant, -118)

  local vendorRow = CreateSettingRow(frame, "Vendor", META.vendor, -147, 170)
  CreateSegmentedControl(
    vendorRow,
    "Vendor",
    TOGGLE_VALUES,
    248,
    124,
    25,
    function()
      EVQ:EnsureDB()
      return EVQ.db.vendor and "on" or "off"
    end,
    function(value)
      EVQ:SetFeature("vendor", value == "on", true)
    end,
    ToggleLabel,
    function(value)
      if value == "off" then return true end
      local available = EVQ:FeatureAvailability("vendor")
      return available and true or false
    end,
    function(value)
      return LocalizedOrFallback(META.vendor.valueDescriptionPrefix .. tostring(value), META.vendor.descriptionKey)
    end
  )

  local repairRow = CreateSettingRow(frame, "Repair", META.repair, -179, 170)
  CreateSegmentedControl(
    repairRow,
    "Repair",
    TOGGLE_VALUES,
    248,
    124,
    25,
    function()
      EVQ:EnsureDB()
      return EVQ.db.repair and "on" or "off"
    end,
    function(value)
      EVQ:SetFeature("repair", value == "on", true)
    end,
    ToggleLabel,
    function(value)
      if value == "off" then return true end
      local available = EVQ:FeatureAvailability("repair")
      return available and true or false
    end,
    function(value)
      return LocalizedOrFallback(META.repair.valueDescriptionPrefix .. tostring(value), META.repair.descriptionKey)
    end
  )

  CreateSection(frame, "General", META.general, -218)

  local localeRow = CreateSettingRow(frame, "Locale", META.locale, -247, 150)
  CreateCycleSelector(
    localeRow,
    "Locale",
    RegisteredLocaleValues(),
    206,
    166,
    25,
    function()
      EVQ:EnsureDB()
      return EVQ.db.locale or "auto"
    end,
    function(value)
      EVQ:SetLocale(value, true)
    end,
    LocaleLabel,
    function(value)
      return LocalizedOrFallback(META.locale.valueDescriptionPrefix .. tostring(value), META.locale.descriptionKey)
    end
  )

  if type(UISpecialFrames) == "table" then
    table.insert(UISpecialFrames, "EmberveilQoLSettingsFrame")
  end

  return frame
end

function UI:Refresh()
  CreateFrameOnce()
  EVQ:EnsureDB()

  self.title:SetText(EVQ:T("ui.title"))
  self.version:SetText(EVQ.version or "")

  local id, section
  for id, section in pairs(self.sections) do
    section.frame.title:SetText(EVQ:T(section.meta.titleKey))
  end

  local rowId, row
  for rowId, row in pairs(self.rows) do
    row.label:SetText(EVQ:T(row.meta.labelKey))
  end

  RefreshSegmentedControl(self.controls.Quest)
  RefreshSegmentedControl(self.controls.Vendor)
  RefreshSegmentedControl(self.controls.Repair)

  self.controls.Locale.values = RegisteredLocaleValues()
  RefreshCycleSelector(self.controls.Locale)
end

function UI:Show()
  local frame = CreateFrameOnce()
  self:Refresh()
  frame:Show()
end

function UI:Hide()
  HideTooltip()
  if self.frame then self.frame:Hide() end
end

function UI:Toggle()
  local frame = CreateFrameOnce()
  if frame:IsVisible() then
    self:Hide()
  else
    self:Show()
  end
end

EVQ.UI = UI

function EVQ:ToggleGUI()
  if self.UI and type(self.UI.Toggle) == "function" then
    self.UI:Toggle()
    return true
  end
  return false
end