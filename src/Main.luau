if not plugin then return end
local toolbar = plugin:CreateToolbar("UI Checker")
local toggle = toolbar:CreateButton("UIChecker", "Inspect screen interfaces", "rbxasset://textures/StudioSharedUI/Search.png", "UI Checker")
toggle.ClickableWhenViewportHidden = true
local dock = plugin:CreateDockWidgetPluginGuiAsync("UIChecker_v1",
    DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Right, false, false, 410, 620, 340, 280))
dock.Title = "UI Checker"
toggle.Click:Connect(function() dock.Enabled = not dock.Enabled end)
local function sync() toggle:SetActive(dock.Enabled) end
dock:GetPropertyChangedSignal("Enabled"):Connect(sync)
sync()
require(script.UI)(plugin, dock)
