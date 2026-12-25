--!strict
-- Gives each player a desk by setting OwnerUserId on it (0 = free).
-- If every desk is taken the player gets none, but can still build from the HUD.
local DeskItems = require(game:GetService("ReplicatedStorage").Shared.DeskItems)

local Desks = {}

-- What each desk tier looks like: tabletop, legs and mouse pad. Tier 1 is how the desks are built in Studio.
type Look = { Color: Color3, Material: Enum.Material }
local LOOKS: { { [string]: Look } } = {
	{
		DeskTop = { Color = Color3.fromHex("9a6a43"), Material = Enum.Material.Wood },
		LegLeft = { Color = Color3.fromHex("c49668"), Material = Enum.Material.Wood },
		LegRight = { Color = Color3.fromHex("c49668"), Material = Enum.Material.Wood },
		MousePad = { Color = Color3.fromHex("2a2d3a"), Material = Enum.Material.SmoothPlastic },
	},
	{
		DeskTop = { Color = Color3.fromHex("e9edf7"), Material = Enum.Material.Marble },
		LegLeft = { Color = Color3.fromHex("59607a"), Material = Enum.Material.Metal },
		LegRight = { Color = Color3.fromHex("59607a"), Material = Enum.Material.Metal },
		MousePad = { Color = Color3.fromHex("22c1ff"), Material = Enum.Material.SmoothPlastic },
	},
	{
		DeskTop = { Color = Color3.fromHex("4a22b8"), Material = Enum.Material.Foil },
		LegLeft = { Color = Color3.fromHex("22c1ff"), Material = Enum.Material.Neon },
		LegRight = { Color = Color3.fromHex("22c1ff"), Material = Enum.Material.Neon },
		MousePad = { Color = Color3.fromHex("ff5ad1"), Material = Enum.Material.Neon },
	},
}

local desks = workspace.Office.Desks:GetChildren()
table.sort(desks, function(a, b)
	return a.Name < b.Name
end)

local function dress(desk: Instance, tier: number)
	for partName, look in LOOKS[tier] do
		local part = desk:FindFirstChild(partName, true) :: BasePart
		part.Color = look.Color
		part.Material = look.Material
	end
end

function Desks.Assign(player: Player)
	for _, desk in desks do
		if desk:GetAttribute("OwnerUserId") == 0 then
			desk:SetAttribute("OwnerUserId", player.UserId)
			return
		end
	end
	warn(`No free desk for {player.Name}`)
end

function Desks.Release(player: Player)
	for _, desk in desks do
		if desk:GetAttribute("OwnerUserId") == player.UserId then
			desk:SetAttribute("OwnerUserId", 0)
			desk:SetAttribute("Rebirths", 0)
			dress(desk, 1)
		end
	end
end

-- The rebirth-only cosmetic: a gemstone monitor (drawn by MonitorSkins on the owner's client).
function Desks.ShowRebirths(player: Player, rebirths: number)
	for _, desk in desks do
		if desk:GetAttribute("OwnerUserId") == player.UserId then
			desk:SetAttribute("Rebirths", rebirths)
		end
	end
end

-- paintId: a desk from the desk shop (Shared.DeskItems), which covers the tier's own look.
function Desks.ShowTier(player: Player, tier: number, paintId: string?)
	for _, desk in desks do
		if desk:GetAttribute("OwnerUserId") == player.UserId then
			dress(desk, tier)
			local paint = DeskItems.Find(paintId)
			if paint and paint.Material then
				local colors = paint.Colors :: { Color3 }
				for i, partName in { "DeskTop", "LegLeft", "LegRight" } do
					local part = desk:FindFirstChild(partName) :: BasePart
					part.Color = if i == 1 then colors[1] else colors[2]
					part.Material = paint.Material
				end
			end
		end
	end
end

return Desks
