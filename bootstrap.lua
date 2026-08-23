local EVQ = EmberveilQoL
if not EVQ or type(EVQ.Initialize) ~= "function" then return end

-- SavedVariables are restored after addon Lua files execute. Initializing from
-- the TOC directly can therefore apply defaults while the saved DB has not yet
-- been restored, leaving UI state and runtime module state out of sync.
local frame = CreateFrame("Frame", "EmberveilQoLBootstrapFrame", UIParent)
frame:RegisterEvent("VARIABLES_LOADED")
frame:SetScript("OnEvent", function(a, b)
  local eventName
  if type(a) == "string" then
    eventName = a
  elseif type(b) == "string" then
    eventName = b
  elseif type(event) == "string" then
    eventName = event
  end

  if eventName ~= "VARIABLES_LOADED" then return end
  frame:UnregisterEvent("VARIABLES_LOADED")
  EVQ:Initialize()
end)
