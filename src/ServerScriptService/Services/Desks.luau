--!strict
-- Gives each player a desk by setting OwnerUserId on it (0 = free).
-- If every desk is taken the player gets none, but can still build from the HUD.
local Desks = {}

local desks = workspace.Office.Desks:GetChildren()
table.sort(desks, function(a, b)
	return a.Name < b.Name
end)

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
		end
	end
end

-- The rebirth-only cosmetic: a shiny monitor that everyone in the office can see (drawn by MonitorSkins on the client).
function Desks.ShowRebirths(player: Player, rebirths: number)
	for _, desk in desks do
		if desk:GetAttribute("OwnerUserId") == player.UserId then
			desk:SetAttribute("Rebirths", rebirths)
		end
	end
end

return Desks
