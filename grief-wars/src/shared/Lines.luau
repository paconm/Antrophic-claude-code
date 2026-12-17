--!strict
-- Kill-feed lines. {K} is the griefer, {V} the one who fell. All original, all about the fall.

local Lines = {}

Lines.byCause = {
	knockback = {
		"{K} sent {V} on a surprise holiday",
		"{V} got yeeted by {K}",
		"{K} gave {V} flying lessons",
		"{V} did not see {K} coming",
	},
	tiles = {
		"{K} deleted {V}'s floor",
		"{V} trusted a tile. {K} did not",
		"{K} opened a trapdoor for {V}",
		"The floor was {K}'s idea, {V}",
	},
	trap = {
		"{V} found {K}'s surprise",
		"{K} left a present for {V}",
		"{V} stepped on it. {K} is laughing",
	},
	debuff = {
		"{K} scrambled {V}'s brain",
		"{V} forgot how legs work, thanks to {K}",
		"{K} turned {V} into a confused noodle",
	},
	ghost = {
		"{K} haunted {V} off the map",
		"Boo! {K} spooked {V} (gently)",
	},
	self = {
		"{V} griefed themselves",
		"{V} forgot the floor is optional",
		"{V} took the express way down",
		"Gravity 1, {V} 0",
	},
}

Lines.multi = { [2] = "DOUBLE GRIEF", [3] = "TRIPLE GRIEF", [4] = "MEGA GRIEF", [5] = "GRIEF GOBLIN" }

function Lines.pick(cause: string, killer: string?, victim: string, rng: Random): string
	local list = Lines.byCause[cause] or Lines.byCause.self
	if not killer then
		list = Lines.byCause.self
	end
	local line = list[rng:NextInteger(1, #list)]
	-- Functions as replacements: a "%" in a player's name must not be read as a pattern.
	line = string.gsub(line, "{V}", function()
		return victim
	end)
	line = string.gsub(line, "{K}", function()
		return killer or ""
	end)
	return line
end

return Lines
