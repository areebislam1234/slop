--!strict
-- Co-Op Startups: a team of players in one server. Everybody keeps their own coins, apps and app slots.
-- The numbers and names here are used by the server and shown by the HUD. All numbers are drafts.
local Startup = {
	MaxMembers = 4,
	TeammateBonus = 0.15, -- each teammate makes builds pay this much more
	ComboSeconds = 10, -- two teammates who start builds this close together get a Combo Build
	ComboMult = 2, -- what both of those builds pay
	InviteSeconds = 60,
	MinNameLength = 2,
	MaxNameLength = 20, -- letters
	RenameSeconds = 60, -- between two new names. Roblox asks for this, so names can't be used as a chat
	RetrySeconds = 5, -- after a name that was refused, which nobody saw
}

-- A startup's name as the player typed it, tidied up. Nil if it can't be a name.
-- This checks only the shape: the server also sends every name through Roblox's text filter.
function Startup.CleanName(text: unknown): string?
	if typeof(text) ~= "string" or #text > Startup.MaxNameLength * 8 or not utf8.len(text) then
		return nil
	end
	local name = text:gsub("[%s%c]+", " "):gsub("^ ", ""):gsub(" $", "")
	local letters = utf8.len(name) :: number
	return if letters >= Startup.MinNameLength and letters <= Startup.MaxNameLength then name else nil
end

function Startup.CoinMult(teammates: number): number
	return 1 + teammates * Startup.TeammateBonus
end

return table.freeze(Startup)
