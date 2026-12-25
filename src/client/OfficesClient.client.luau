--!strict
-- The VISIT window: the offices of the other players here. During a visit you sit at their desk and see their city, monitor, mug, pet
-- and title, until the window closes. Only the view moves; the server is asked for the list and for giving a star.
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Goals = require(Shared:WaitForChild("Goals"))
local Kit = require(Shared:WaitForChild("UIKit"))
local Looks = require(Shared:WaitForChild("Looks"))
local Ranks = require(Shared:WaitForChild("Ranks"))
local Pets = require(Shared:WaitForChild("Pets"))
local UITheme = require(Shared:WaitForChild("UITheme"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes") :: any

local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TycoonHUD") :: any
local list = hud:WaitForChild("OfficesWindow"):WaitForChild("Body"):WaitForChild("List") :: ScrollingFrame

type Office = {
	UserId: number,
	Name: string,
	StartupName: string,
	City: string,
	Mug: string,
	PetId: string,
	Title: string,
	Rebirths: number,
	Rank: number,
	Apps: number,
	Shiny: number,
	Rainbow: number,
	Stars: number,
	DeskOwned: any, -- the three keys of the save, see Shared.DeskItems
	DeskPaint: any,
	DeskSpots: any,
	Starred: boolean,
}
local offices: { Office } = {}
local visiting: Office? = nil
local busy = false
local show: () -> ()

local function ask(action: string, userId: number?): any
	local ok, result = pcall(Remotes.OfficeAction.InvokeServer, Remotes.OfficeAction, action, userId)
	return if ok and result.Ok then result else nil
end

local function stars(count: number): string
	return string.format("⭐ %d star%s", count, if count == 1 then "" else "s")
end

-- Sits down at that desk, or back at the player's own one. The looks go first, because VisitUserId moves the view.
local function sitAt(office: Office?)
	local moved = (visiting and visiting.UserId) ~= (office and office.UserId)
	visiting = office
	if not moved then
		return
	end
	hud:SetAttribute("VisitCity", office and office.City)
	hud:SetAttribute("VisitMug", office and office.Mug)
	hud:SetAttribute("VisitDesk", office and HttpService:JSONEncode({ DeskOwned = office.DeskOwned, DeskPaint = office.DeskPaint, DeskSpots = office.DeskSpots })) -- for DeskStage
	hud:SetAttribute("VisitTitle", office and office.Title)
	hud:SetAttribute("VisitUserId", office and office.UserId)
	hud:SetAttribute("VisitPet", office and office.PetId)
	if not GuiService.ReducedMotionEnabled then
		local camera = workspace.CurrentCamera
		camera.FieldOfView = 80 -- zooms in, like walking up to the desk
		TweenService:Create(camera, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = 60 }):Play()
	end
end

local function visit(office: Office)
	Kit.Play("RaceStart")
	sitAt(office)
	show()
	list.CanvasPosition = Vector2.zero
end

local function giveStar(office: Office)
	if busy or office.Starred then
		Kit.Play("LockedBump")
		return
	end
	busy = true
	local result = ask("Star", office.UserId)
	busy = false
	if not result then
		Kit.Play("LockedBump")
		return
	end
	office.Starred = true
	office.Stars += 1
	Kit.Celebrate(result.Reward)
	Kit.News(string.format("⭐ You gave %s a star!%s", office.Name, if result.Reward then " You got " .. result.Reward.Text else ""))
	if visiting == office then
		show()
	end
end

local function showOffice(office: Office)
	Kit.Section(list, string.format("%s: %s", office.Name, office.StartupName), 0)
	local star = Kit.Row(list, 1, {
		Icon = "⭐",
		Title = stars(office.Stars),
		Sub = if office.Starred then "You gave one today. Come back tomorrow!" else "Like this office? A star pays you both.",
		Tint = UITheme.Button("Reward"),
		Button = function()
			giveStar(office)
		end,
	})
	Kit.SetButton(star, if office.Starred then "GIVEN" else "GIVE STAR", if office.Starred then "Off" else "Go")

	local nextOffice = offices[(table.find(offices, office) or 0) % #offices + 1]
	local go = Kit.Row(list, 2, {
		Icon = "🚪",
		Title = if nextOffice ~= office then "Next: " .. nextOffice.Name else "Back to the list",
		Sub = "Close the window to go home",
		Button = function()
			if nextOffice ~= office then
				visit(nextOffice)
			else
				Kit.Play("ButtonClick")
				sitAt(nil)
				show()
			end
		end,
	})
	Kit.SetButton(go, if nextOffice ~= office then "NEXT" else "BACK", "Reward")

	local city, mug = Looks.Get(office.City), Looks.Get(office.Mug)
	local title = Goals.TitleName(office.Title)
	local pet = "A pet"
	for _, item in Pets.List do
		if item.Id == office.PetId then
			pet = item.Name
		end
	end
	Kit.Row(list, 3, { Icon = city.Icon, Title = city.Name, Sub = string.format("%s on the desk, and %s says hi!", mug.Name, pet) })
	Kit.Row(list, 4, {
		Icon = "📱",
		Title = string.format("%d app%s shipped", office.Apps, if office.Apps == 1 then "" else "s"),
		Sub = string.format("✨ %d Shiny and 🌈 %d Rainbow", office.Shiny, office.Rainbow),
	})
	Kit.Row(list, 5, {
		Icon = "🏆",
		Title = if title ~= "" then title else "No title yet",
		Sub = string.format("Rebirth %d", office.Rebirths) .. (if office.Rank > 0 then "  •  🎯 " .. Ranks.Name(office.Rank) else ""),
	})
	local gift = Kit.Row(list, 6, {
		Icon = "🎁",
		Title = "Send a gift",
		Sub = "Give away a spare Shiny or Rainbow app",
		Button = function()
			hud.OpenWindow:Fire("Trade")
		end,
	})
	Kit.SetButton(gift, "OPEN", "Go")
end

local function showLobby()
	local data = Kit.Data()
	Kit.Row(list, 0, {
		Icon = "🏠",
		Title = "Your office: " .. stars(if data then data.OfficeStars else 0),
		Sub = "Visitors see your city, monitor, mug, pet and title. Make it yours in LOOKS!",
		Tint = UITheme.Button("Reward"),
	})
	Kit.Section(list, "OFFICES HERE", 1)
	for i, office in offices do
		local title = Goals.TitleName(office.Title)
		local row = Kit.Row(list, 1 + i, {
			Icon = Looks.Get(office.City).Icon,
			Title = office.Name,
			Sub = string.format("%s • %s", stars(office.Stars), if title ~= "" then title else office.StartupName),
			Button = function()
				visit(office)
			end,
		})
		Kit.SetButton(row, "VISIT", "Go")
	end
	if #offices == 0 then
		Kit.Row(list, 2, { Icon = "👀", Title = "Nobody else is here yet", Sub = "Invite a friend, then visit each other" })
	end
end

function show()
	Kit.Clear(list)
	if visiting then
		showOffice(visiting)
	else
		showLobby()
	end
end

-- The visit lasts as long as this window is open.
local function windowChanged()
	if hud:GetAttribute("WindowOpen") ~= "Offices" then
		sitAt(nil)
		return
	end
	show()
	local result = ask("List")
	if result and not visiting then
		offices = result.Offices
		show()
	end
end
hud:GetAttributeChangedSignal("WindowOpen"):Connect(windowChanged)

Players.PlayerRemoving:Connect(function(player)
	for i, office in offices do
		if office.UserId == player.UserId then
			table.remove(offices, i)
			if visiting == office then
				sitAt(nil)
				Kit.News(string.format("👋 %s left, so you're back home", office.Name))
			end
			if hud:GetAttribute("WindowOpen") == "Offices" then
				show()
			end
			return
		end
	end
end)

Remotes:WaitForChild("OfficeStar").OnClientEvent:Connect(function(name: string, reward: any)
	Kit.Celebrate(reward)
	Kit.News(string.format("⭐ %s gave your office a star!%s", name, if reward then " You got " .. reward.Text else ""))
end)
