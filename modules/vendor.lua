local EVQ = EmberveilQoL
if not EVQ then return end

local Vendor = {
  available = true,
  active = false,
  repairAvailable = true,
  repairActive = false,
}

local BAG_IDS = { 0, 1, 2, 3, 4 }
local SELL_INTERVAL = 0.15
local MONEY_SETTLE_SECONDS = 1.25

local frame = nil
local eventsRegistered = false
local merchantOpen = false
local selling = false
local settling = false
local processed = {}
local startGold = 0
local bestEarned = 0
local soldCount = 0
local nextTick = 0
local settleDeadline = 0
local repairAttempted = false
local repairSuppressed = false
local TryRepair

local sellRequired = {
  { name = "GetContainerNumSlots", value = GetContainerNumSlots },
  { name = "GetContainerItemLink", value = GetContainerItemLink },
  { name = "GetContainerItemInfo", value = GetContainerItemInfo },
  { name = "UseContainerItem", value = UseContainerItem },
  { name = "ClearCursor", value = ClearCursor },
  { name = "GetMoney", value = GetMoney },
  { name = "GetTime", value = GetTime },
}

local repairRequired = {
  { name = "CanMerchantRepair", value = CanMerchantRepair },
  { name = "GetRepairAllCost", value = GetRepairAllCost },
  { name = "RepairAllItems", value = RepairAllItems },
  { name = "GetMoney", value = GetMoney },
}

local function MissingNames(required)
  local missing = {}
  local i
  for i = 1, table.getn(required) do
    if type(required[i].value) ~= "function" then
      table.insert(missing, required[i].name)
    end
  end
  return missing
end

local missingSell = MissingNames(sellRequired)
if table.getn(missingSell) > 0 then
  Vendor.available = false
  Vendor.reasonKey = "reason.missingApi"
  Vendor.reasonArg = table.concat(missingSell, ", ")
end

local missingRepair = MissingNames(repairRequired)
if table.getn(missingRepair) > 0 then
  Vendor.repairAvailable = false
  Vendor.repairReasonKey = "reason.missingApi"
  Vendor.repairReasonArg = table.concat(missingRepair, ", ")
end

local function ResolveEvent(a, b)
  if type(a) == "string" then return a end
  if type(b) == "string" then return b end
  if type(event) == "string" then return event end
  return nil
end

local function Now()
  local ok, value = pcall(GetTime)
  return (ok and tonumber(value)) or 0
end

local function FormatMoney(amount)
  amount = tonumber(amount) or 0
  if amount < 0 then amount = 0 end

  local gold = math.floor(amount / 10000)
  local silver = math.floor(math.mod(amount, 10000) / 100)
  local copper = math.mod(amount, 100)
  return EVQ:T("money.format", gold, silver, copper)
end

local function IsShiftDown()
  if type(IsShiftKeyDown) ~= "function" then return false end
  local ok, down = pcall(IsShiftKeyDown)
  return ok and down and true or false
end

local function UpdateEarned()
  local ok, currentGold = pcall(GetMoney)
  currentGold = (ok and tonumber(currentGold)) or startGold

  local earned = currentGold - startGold
  if earned < 0 then earned = 0 end
  if earned > bestEarned then bestEarned = earned end
  return bestEarned
end

local function IsGreyItem(bag, slot)
  local linkOk, link = pcall(GetContainerItemLink, bag, slot)
  if not linkOk or type(link) ~= "string" or link == "" then
    return false
  end

  local infoOk, texture, count, locked, quality =
    pcall(GetContainerItemInfo, bag, slot)
  if not infoOk or locked then return false end

  -- Emberveil empty slots can return a truthy empty texture string and quality
  -- 0, so link occupancy is mandatory. Quality 0 is the only sell criterion.
  return tonumber(quality) == 0
end

local function NextGreyItem()
  local bagIndex
  for bagIndex = 1, table.getn(BAG_IDS) do
    local bag = BAG_IDS[bagIndex]
    local ok, slots = pcall(GetContainerNumSlots, bag)
    slots = (ok and tonumber(slots)) or 0

    local slot
    for slot = 1, slots do
      local key = bag .. ":" .. slot
      if not processed[key] and IsGreyItem(bag, slot) then
        processed[key] = true
        return bag, slot
      end
    end
  end

  return nil, nil
end

local function ResetSelling()
  if frame then frame:SetScript("OnUpdate", nil) end

  selling = false
  settling = false
  processed = {}
  soldCount = 0
  startGold = 0
  bestEarned = 0
  nextTick = 0
  settleDeadline = 0
end

local function FinishSelling(announce, continueToRepair)
  if announce and soldCount > 0 then
    UpdateEarned()
    EVQ:Print(EVQ:T("vendor.sold", soldCount, FormatMoney(bestEarned)))
  end

  ResetSelling()

  if continueToRepair and merchantOpen and TryRepair then
    TryRepair()
  end
end

local function BeginMoneySettle()
  if soldCount <= 0 then
    FinishSelling(false, true)
    return
  end

  selling = false
  settling = true
  settleDeadline = Now() + MONEY_SETTLE_SECONDS
  UpdateEarned()
end

local function ProcessSelling()
  if not Vendor.active then
    FinishSelling(false, true)
    return
  end

  local now = Now()
  UpdateEarned()

  if settling then
    if now >= settleDeadline then
      FinishSelling(true, true)
    end
    return
  end

  if not selling then
    FinishSelling(false, true)
    return
  end

  -- If the player closes the merchant while the last sale packet is still
  -- settling, stop destructive actions but keep the bounded money-settle phase
  -- alive long enough to read the actual updated wallet value.
  if not merchantOpen then
    BeginMoneySettle()
    return
  end

  if now < nextTick then return end
  nextTick = now + SELL_INTERVAL

  local bag, slot = NextGreyItem()
  if bag == nil or slot == nil then
    BeginMoneySettle()
    return
  end

  -- Revalidate immediately before the destructive vendor action. Never sell a
  -- slot that stopped being occupied grey quality while the queue was running.
  if not IsGreyItem(bag, slot) then return end

  pcall(ClearCursor)
  local soldOk = pcall(UseContainerItem, bag, slot)
  if soldOk then soldCount = soldCount + 1 end
end

local function StartSelling()
  if not Vendor.active or not merchantOpen or not frame then return end

  local ok, money = pcall(GetMoney)
  startGold = (ok and tonumber(money)) or 0
  bestEarned = 0
  processed = {}
  soldCount = 0
  nextTick = 0
  settleDeadline = 0
  selling = true
  settling = false
  frame:SetScript("OnUpdate", ProcessSelling)
end

TryRepair = function()
  if not Vendor.repairActive or repairAttempted or repairSuppressed or not merchantOpen then
    return
  end

  repairAttempted = true

  local canMerchantOk, canMerchant = pcall(CanMerchantRepair)
  if not canMerchantOk or not canMerchant then return end

  local costOk, cost, canRepair = pcall(GetRepairAllCost)
  cost = (costOk and tonumber(cost)) or 0
  if not costOk or cost <= 0 or not canRepair then return end

  local moneyOk, money = pcall(GetMoney)
  money = (moneyOk and tonumber(money)) or 0
  if not moneyOk or money < cost then return end

  local callOk = pcall(RepairAllItems)
  if not callOk then return end

  -- The pre-call GetRepairAllCost quote is the authoritative amount requested
  -- by the native repair action. Emberveil runtime testing confirmed that one
  -- guarded RepairAllItems() call deducts exactly that amount and repairs gear.
  EVQ:Print(EVQ:T("vendor.repaired", FormatMoney(cost)))
end

local function HandleEvent(eventName)
  if eventName == "MERCHANT_SHOW" then
    merchantOpen = true
    repairAttempted = false
    repairSuppressed = Vendor.repairActive and IsShiftDown() or false

    if Vendor.active then
      StartSelling()
    else
      TryRepair()
    end
  elseif eventName == "MERCHANT_CLOSED" then
    merchantOpen = false
    repairAttempted = false
    repairSuppressed = false

    if selling then
      BeginMoneySettle()
    end
  end
end

local function EnsureFrame()
  if frame then return true end

  local ok, created = pcall(CreateFrame, "Frame", "EmberveilQoLVendorFrame", UIParent)
  if not ok or not created then
    Vendor.available = false
    Vendor.reasonKey = "reason.vendorFrame"
    Vendor.reasonArg = nil
    Vendor.repairAvailable = false
    Vendor.repairReasonKey = "reason.vendorFrame"
    Vendor.repairReasonArg = nil
    return false
  end

  frame = created
  frame:SetScript("OnEvent", function(a, b)
    HandleEvent(ResolveEvent(a, b))
  end)
  return true
end

local VENDOR_EVENTS = { "MERCHANT_SHOW", "MERCHANT_CLOSED" }

local function RegisterEvents()
  if eventsRegistered then return true end
  if not EnsureFrame() then return false end

  local index
  for index = 1, table.getn(VENDOR_EVENTS) do
    local name = VENDOR_EVENTS[index]
    local ok = pcall(frame.RegisterEvent, frame, name)
    if not ok then
      Vendor.available = false
      Vendor.reasonKey = "reason.vendorEventRegister"
      Vendor.reasonArg = name
      Vendor.repairAvailable = false
      Vendor.repairReasonKey = "reason.vendorEventRegister"
      Vendor.repairReasonArg = name

      local undo
      for undo = 1, index - 1 do
        pcall(frame.UnregisterEvent, frame, VENDOR_EVENTS[undo])
      end
      return false
    end
  end

  eventsRegistered = true
  return true
end

local function UnregisterEvents()
  if not frame or not eventsRegistered then return end
  local index
  for index = 1, table.getn(VENDOR_EVENTS) do
    pcall(frame.UnregisterEvent, frame, VENDOR_EVENTS[index])
  end
  eventsRegistered = false
end

local function AnyServiceActive()
  return Vendor.active or Vendor.repairActive
end

local function ReconcileEvents()
  if AnyServiceActive() then
    return RegisterEvents()
  end

  UnregisterEvents()
  merchantOpen = false
  repairAttempted = false
  repairSuppressed = false
  FinishSelling(false, false)
  return true
end

function Vendor:SetEnabled(enabled)
  enabled = enabled and true or false

  if not enabled then
    self.active = false
    if selling or settling then FinishSelling(false, true) end
    ReconcileEvents()
    return true
  end

  if not self.available then
    self.active = false
    return false
  end

  if self.active then return true end
  self.active = true

  if not ReconcileEvents() then
    self.active = false
    return false
  end

  if merchantOpen and not selling and not settling then
    StartSelling()
  end
  return true
end

function Vendor:SetRepairEnabled(enabled)
  enabled = enabled and true or false

  if not enabled then
    self.repairActive = false
    repairAttempted = false
    repairSuppressed = false
    ReconcileEvents()
    return true
  end

  if not self.repairAvailable then
    self.repairActive = false
    return false
  end

  if self.repairActive then return true end
  self.repairActive = true

  if not ReconcileEvents() then
    self.repairActive = false
    return false
  end

  if merchantOpen and not selling and not settling then
    repairAttempted = false
    repairSuppressed = IsShiftDown()
    TryRepair()
  end
  return true
end

EVQ:RegisterModule("vendor", Vendor)
