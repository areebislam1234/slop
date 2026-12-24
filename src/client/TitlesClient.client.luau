--!strict
-- The Titles window, and the golden plaque under the monitor with the title the player wears. Show only: the server decides.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Goals = require(Shared:WaitForChild("Goals"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Rewards = require(Shared:WaitForChild("Rewards"))
local UITheme = require(Shared:WaitForChild("UITheme"))

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local window = hud:WaitForChild("TitlesWindow")
local list = window:WaitForChild("Body"):WaitForChild("List")

local busy = false
local rows: { { Goal: Goals.Goal, Row: Kit.Row } } = {}
local count = Kit.Section(list, "", -1000)
Kit.Section(list, "STILL TO EARN", 0)

for i, goal in Goals.Lists.Title do
	local row = Kit.Row(list, i, {
		Icon = goal.Icon :: string,
		Title = goal.Title :: string,
		Sub = "",
		Bar = true,
		Tint = UITheme.Button("Reward"),
		Button = function()
			if busy then
				return
			end
			busy = true
			local data = Kit.Data()
			if data.GoalsClaimed[goal.Id] then
				if Kit.Ask("UseTitle", if data.Title == goal.Id then "" else goal.Id) then
					Kit.Play("ButtonClick")
				end
			else
				local result = Kit.Ask("ClaimGoal", goal.Id)
				if result then
					Kit.Celebrate(result.Reward)
					Kit.News(string.format("🏅 NEW TITLE: %s! +%s", (goal.Title :: string):upper(), Rewards.Short(result.Reward.Coins)))
				end
			end
			busy = false
		end,
	})
	table.insert(rows, { Goal = goal, Row = row })
end

-- The plaque stands on the desk, right under the monitor.
local plaque = Instance.new("Part")
plaque.Name = "TitlePlaque"
plaque.Anchored, plaque.CanCollide, plaque.CanQuery, plaque.CanTouch = true, false, false, false
plaque.Size = Vector3.new(1.75, 0.3, 0.06)
plaque.Color = Color3.fromHex("ffb52e")
plaque.Material = Enum.Material.SmoothPlastic
local face = Instance.new("SurfaceGui")
face.Face = Enum.NormalId.Back
face.CanvasSize = Vector2.new(700, 120)
face.LightInfluence = 0
face.Parent = plaque
local back = Instance.new("Frame")
back.Size = UDim2.fromScale(1, 1)
Kit.Paint(back, UITheme.Button("Reward"))
back.Parent = face
local edge = Instance.new("UIStroke")
edge.Color = Color3.fromHex("fff3b0")
edge.Thickness = 8
edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
edge.BorderStrokePosition = Enum.BorderStrokePosition.Inner
edge.Parent = back
local plaqueText = Kit.Text(back, "", 76, UITheme.Ink)
plaqueText.AnchorPoint = Vector2.new(0.5, 0.5)
plaqueText.Position = UDim2.fromScale(0.5, 0.5)
plaqueText.Size = UDim2.fromScale(0.92, 0.7)

local function showPlaque(title: string)
	local screen = hud.Adornee :: BasePart?
	plaque.Parent = if title ~= "" and screen then screen.Parent else nil
	if screen then
		plaque.CFrame = screen.CFrame * CFrame.new(0, -1.57, 0.24)
	end
	plaqueText.Text = "★ " .. title:upper() .. " ★"
end

Kit.OnData(function(data)
	local earned, waiting = 0, false
	for i, entry in rows do
		local goal, row = entry.Goal, entry.Row
		local owned = data.GoalsClaimed[goal.Id] == true
		local ready = Goals.IsReady(data, goal)
		local worn = data.Title == goal.Id
		waiting = waiting or ready
		if owned then
			earned += 1
		end
		Kit.SetBar(row, Goals.Progress(data, goal), goal.Count)
		row.Sub.Text = goal.Text .. (if owned then "" else ". Reward: " .. Rewards.Text(data, goal.Reward))
		Kit.SetButton(row, if worn then "TAKE OFF" elseif owned then "WEAR" elseif ready then "CLAIM!" else "NOT YET", if worn or not (owned or ready) then "Off" else "Go")
		-- Ready ones first, then the earned ones, then what is still to earn.
		row.Frame.LayoutOrder = i + (if ready then -900 elseif owned then -500 else 0)
	end
	count.Text = string.format("YOURS: %d of %d. The one you wear is on your desk, and your team sees it.", earned, #rows)
	hud:SetAttribute("ReadyTitles", waiting)
	showPlaque(Goals.TitleName(hud:GetAttribute("VisitTitle") or data.Title))
end)
-- On a visit: the title of that office (set by OfficesClient). Deferred, so the view has moved to the other desk.
hud:GetAttributeChangedSignal("VisitUserId"):Connect(function()
	task.defer(function()
		local data = Kit.Data()
		if data then
			showPlaque(Goals.TitleName(hud:GetAttribute("VisitTitle") or data.Title))
		end
	end)
end)
