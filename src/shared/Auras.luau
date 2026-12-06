--!strict
-- The twelve auras (Hugo, 2026-11-19: "add cool auras that you can buy at the aura stand ... 1.5 2 2.5 3 3.5 4 5 6 7
-- 8 10 12x ... animated and colored, getting cooler with each tier") and the spawn-in effect ("when you spawn in you
-- play a cool little animation around the player"). The look is the 3D one round the body (Hugo, 2026-11-25: "actually
-- surrounding the player"; docs/design/auras.md; its numbers: Shared/AuraVolume), the names and colours draft 3's; the
-- looks before it are kept behind Config.Aura.Look (1 draft 4's flame, Shared/AuraFlame; 0 draft 2's particles).
--
-- The switch: a player's "Aura" attribute (a tier number, 1 to 12, to 14 with Config.Aura.More; 0 or missing is none), set by AuraService when an
-- aura is bought (prices: Config.Aura.Prices); every machine draws every player's aura (Controllers/AuraController).
-- In Studio, `Test` puts a tier on your own player without the server, and a Model tagged "AuraRig" with its own "Aura"
-- attribute shows one too (for captures: tools/studio/aura_capture.py).
-- This table is only what a tier is and its colours, so a shop, a sign or a panel can read them too.

export type Tier = {
	Id: number,
	Name: string,
	Mult: number, -- multiplies the Oxygen the seahorse gives (replaces the one before)
	Main: Color3, -- the aura's own colour (a shop's swatch)
	Second: Color3, -- 40% toward white (the inner flame's)
	Blurb: string, -- what it does on screen, in a few words
	Accent: Color3?, -- tiers 13 and 14: the second colour of their two-tone version
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Auras = {}

Auras.Tiers = {
	{
		Id = 1,
		Name = "Bubble",
		Mult = 1.5,
		Main = rgb(255, 255, 255),
		Second = rgb(255, 255, 255),
		Blurb = "faint wisps at your feet",
	},
	{
		Id = 2,
		Name = "Shell",
		Mult = 2,
		Main = rgb(255, 163, 153),
		Second = rgb(255, 200, 194),
		Blurb = "strokes whip over the ground",
	},
	{
		Id = 3,
		Name = "Tide",
		Mult = 2.5,
		Main = rgb(0, 214, 230),
		Second = rgb(102, 230, 240),
		Blurb = "a ring of light turns round you",
	},
	{
		Id = 4,
		Name = "Current",
		Mult = 3,
		Main = rgb(0, 119, 255),
		Second = rgb(102, 173, 255),
		Blurb = "a ribbon winds up round you",
	},
	{
		Id = 5,
		Name = "Reef",
		Mult = 3.5,
		Main = rgb(255, 77, 166),
		Second = rgb(255, 148, 202),
		Blurb = "an inner glow that breathes",
	},
	{
		Id = 6,
		Name = "Storm",
		Mult = 4,
		Main = rgb(247, 255, 0),
		Second = rgb(250, 255, 102),
		Blurb = "a ring of flames, a second ribbon",
	},
	{
		Id = 7,
		Name = "Moon",
		Mult = 5,
		Main = rgb(201, 153, 255),
		Second = rgb(223, 194, 255),
		Blurb = "tall shafts of light",
	},
	{
		Id = 8,
		Name = "Lantern",
		Mult = 6,
		Main = rgb(255, 110, 0),
		Second = rgb(255, 168, 102),
		Blurb = "embers spiral up round you",
	},
	{
		Id = 9,
		Name = "Ember",
		Mult = 7,
		Main = rgb(230, 23, 23),
		Second = rgb(240, 116, 116),
		Blurb = "spray bursts at its foot",
	},
	{
		Id = 10,
		Name = "Urchin",
		Mult = 8,
		Main = rgb(191, 0, 134),
		Second = rgb(217, 102, 182),
		Blurb = "arcs and shock rings",
	},
	{
		Id = 11,
		Name = "Abyss",
		Mult = 10,
		Main = rgb(34, 0, 255),
		Second = rgb(122, 102, 255),
		Blurb = "a towering pillar of light",
	},
	{
		Id = 12,
		Name = "Leviathan",
		Mult = 12,
		Main = rgb(224, 25, 255),
		Second = rgb(236, 117, 255),
		Blurb = "two great serpents and a crown",
	},
} :: { Tier }

-- Tiers 13 and 14 (NULLROOM a1, 2026-12-06; names, colours and numbers from docs/design/progression-2.md): sold only
-- while Config.Aura.More is 1, which puts them at the end of Tiers (and their prices at the end of Config.Aura.Prices).
-- It is read once, when the game starts. They stand as big as Leviathan (Hugo, 2026-11-25: auras small and less apparent)
-- and outrank it by colour and pattern only: each has two versions, Config.Aura.Look13 / Look14 (Shared/AuraVolume.more).
-- Accent: the second colour of version 1 (two-tone).
Auras.More = {
	{
		Id = 13,
		Name = "Hadal",
		Mult = 14,
		Main = rgb(0, 230, 118), -- emerald #00E676
		Second = rgb(102, 240, 173),
		Accent = rgb(140, 255, 0), -- chartreuse, the trench's glow (aqua was Tide's: AuraVolume.AccentGap)
		Blurb = "a deep green glow wells up from below", -- (progression-2)
	},
	{
		Id = 14,
		Name = "Maelstrom",
		Mult = 16,
		Main = rgb(255, 196, 0), -- gold #FFC400
		Second = rgb(255, 220, 102),
		Accent = rgb(235, 245, 255), -- platinum, a white (a blue was Abyss's and is lost in the water)
		Blurb = "a whirlpool of light turns round you", -- (progression-2)
	},
} :: { Tier }

-- Every tier there is, sold or not (a look can be drawn and checked while the stall doesn't sell it)
Auras.All = table.clone(Auras.Tiers) :: { Tier }
for _, t in Auras.More do
	table.insert(Auras.All, t)
end
do
	local Config = require(script.Parent.Config)
	if (Config.Aura.More or 0) ~= 0 then
		for _, t in Auras.More do
			table.insert(Auras.Tiers, t)
		end
	end
end

-- Which spawn-in plays when a character appears (on every machine, for every player): 1 Splash, 2 Whirlpool,
-- 3 Drop. 0 turns it off. A draft: Hugo picks one.
Auras.SpawnStyle = 2
Auras.SpawnNames = { "Splash", "Whirlpool", "Drop" }

-- Studio only: a tier shown on your own player without the server (0 = off)
Auras.Test = 0

-- The 3D look's pictures, uploaded (art/ui/aura_volume; twelve, the same name in small letters; the user's yes,
-- 2026-11-26, ids in art/ui/aura_volume/uploaded.json). Where one is empty a live game draws an engine picture in its place, or leaves that layer out
-- (Lib/AuraAround.Standin); Studio reads the local copies (python tools/auras/volume_sheets.py --local). A picture that
-- changes needs a new SheetSet: Studio keeps the old one under its name.
Auras.Sheets = {
	Wisp = "rbxassetid://110845302401222", -- 8x8
	Flame = "rbxassetid://106716898005719", -- 8x8
	Ring = "rbxassetid://113561980842584", -- 4x4, as those under it
	Sweep = "rbxassetid://110759904683167",
	Shock = "rbxassetid://132364194906180",
	Jet = "rbxassetid://122085904569147",
	Haze = "rbxassetid://139431646225851",
	Shaft = "rbxassetid://116898788136673",
	Mote = "rbxassetid://127761797667793",
	Arc = "rbxassetid://102570042541411",
	Ribbon = "rbxassetid://122473233974228", -- the Beams'
	Glow = "rbxassetid://97370050870160", -- a still
} :: { [string]: string }
Auras.SheetSet = "v1"

-- Look 1 uses the six uploaded flame pictures from art/ui/aura_flame/upload.
Auras.Pictures = {
	Flame = "rbxassetid://124821179310672",
	Tip = "rbxassetid://80539956547919",
	Streaks = "rbxassetid://106939583053473",
	Lick = "rbxassetid://86325853542441",
	Bubble = "rbxassetid://123139847562727",
	Arc = "rbxassetid://113590203083136",
} :: { [string]: string }
Auras.PictureSet = "f1"

-- Auras further than this from the camera are not animated (their parts are hidden)
Auras.DrawRange = 220

return Auras
