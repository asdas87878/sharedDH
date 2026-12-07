--!strict
-- Every tuning number for the dive, from docs/design/riding-feel.md (to tune in play). Going fish to fish is Movement
-- v3.1: the hop and glide (the reference's, measured from the user's recordings: docs/reference/ride-a-dino.md) with
-- the lock-on, the window and the spring camera (Jump, Lock, Camera). Stronger fish need more Oxygen (OxygenBase).
-- Speeds in studs a second, times in seconds, angles in degrees.

-- In this file, in order:
--   Rarities and fish stats: TierOrder, Tiers, Speed, BaseScale, FishStats: rarities, each kind's speed and size
--   Archetypes and variants: Archetype, ArchetypeFeel, Variant: the passive powers, how they show, colour odds
--   Sizes: SizeOrder, SizeChance, SizeScale, SizeLimit, Grand, SizeGrow, SizeLarge, SizeSmall: the size rolls
--   The depth gauge: Depth: the metres shown for a point under water
--   Oxygen: Oxygen, OxygenBase, RarityOxygen, SizeOxygen, VariantOxygen, SpecialOxygen, GrowFrom: meter, fish needs
--   Training, land effects and taming: Train, GroundFx, Tame: the training spot, landing puffs, taming a fish
--   The aquarium and plot: Aquarium, PlotUpgrades, TankRide: the tank and its income, plot upgrades, tank rides
--   Angry mode: Angry, AngryTier: the ridden fish slows and pulses red when the meter runs low
--   On foot and land riding: Dock, Hold, Equip, LandRide: the hub on foot, holding a fish, riding it on land
--   Riding: Ride: a ridden fish's speed-up, steering, banking, seat height and startle
--   The jump, hook and lock: Jump, Wild, Stride, Long, Hook, Lock: the hop, the stride, the hook and the lock-on
--   The herd, shakes and wakes: Herd, Pace, SizePace, LandPace, Layer, Shake, Wake, FishPace: wild fish, trails
--   Crashes, walls, props and landings: Crash, Wall, Props, BigFade, Switch, Burst: bumps, the wall ride, breaking props, big fish see-through
--   Drowning and failing: Death, Fail: running out of Oxygen, the drown, and what each fish does at zero
--   The sandbox and admin: FeelLog, Sandbox, Admin: the Studio test tools and the playtest admin panel
--   Server leeway: Net: how much lag and reach the server allows when it judges a grab or a landing
--   The camera, look and animation: Camera, Look, Animation, Pose, Feel, AimHud: view, light, motion, the reticle
--   Spawning and the dive-in: Spawn, Endless, Dive: where wild fish are made, the endless Underworld, stepping off the dock
--   The leaderboards: Boards: the hub's boards, where they stand, what they list and how often they ask Roblox's store
--   The auras: Aura: their prices, the stall, and how the flame is drawn
--   The submarine: Sub, SubTitles: the bought ride to deeper lands, its prices, and the land titles on the way
--   The Index: Index: what a new kind and a finished land pay, and how the server watches for catches (DRAFT)
--   Fusing: Fuse: three fish of a kind made one, a size bigger, at the Fuse machine
--   Spawn mix and the roster list: ZoneMix, ReachWeight, Fish, FishById: rarity odds per land, every fish kind
--   Helper functions: no tables; the sums worked out from the tables above, the roster build and Config.refresh
--   (metresAt, landStyleOf, longOf and failOf sit beside their own tables, not with the helper functions.)

export type Tier = {
	Idle: number, -- (not used since the herd: a wild fish swims at Herd.SpeedShare of its ridden speed)
	Colour: Color3, -- the tier's colour on markers
}

export type FishType = {
	Id: string,
	Name: string,
	Tier: string,
	Home: number, -- home zone index
	Reach: number, -- how many zones past home it can still turn up in
	Required: number, -- what a Normal plain one needs (Config.requiredOf); each fish its own, by its size and colour
	IdleSpeed: number,
	RiddenSpeed: number, -- this species, no variant: its own number in Config.FishStats (Config.refresh); one fish's own: Config.speedOf
	Archetype: string, -- its passive archetypes (Config.FishStats): "" for none, more than one comma-separated ("Predator,Breaker")
	Size: Vector3, -- width, height, length (it faces -Z); one fish's own: Config.bodyOf
	Shape: string, -- placeholder body: "Fish" (tall, flat), "Round", "Shark", "Flat" (a ray), "Eel"
	Body: Color3,
	Belly: Color3,
	Fin: Color3,
	Pattern: string?, -- "Stripes", "Bands" or "Tips"
	PatternColour: Color3?,
	PatternCount: number?,
}

local Creatures = require(script.Parent.Creatures)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Config = {}

----------------------------------------------------------------------------------------------------------------------
-- Rarities and fish stats: the rarities and each fish kind's own speed, size and archetypes

Config.TierOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" }

Config.Tiers = {
	Common = { Idle = 14, Colour = rgb(200, 200, 200) },
	Uncommon = { Idle = 16, Colour = rgb(90, 220, 90) },
	Rare = { Idle = 18, Colour = rgb(70, 150, 255) },
	Epic = { Idle = 20, Colour = rgb(180, 90, 255) },
	Legendary = { Idle = 22, Colour = rgb(255, 190, 40) },
	Mythic = { Idle = 24, Colour = rgb(255, 70, 90) },
	Secret = { Idle = 26, Colour = rgb(20, 20, 20) },
} :: { [string]: Tier }

-- Speed per fish (Hugo, 2026-11-12, the reset): every fish has ONE speed, set by hand in Config.FishStats below. No
-- rarity formula and no home-land factor (TierMult, SpeciesSpeed, AreaStep and AreaGrow are gone): a deeper or a rarer
-- fish is faster only because its own number says so. The one thing on top is the variant's, the same for every fish.
-- Worked out the same way on the server and on every client (Config.speedOf); the server's is the one that counts
-- (the herd, the speed check). There is no size roll (Hugo, 2026-11-12: "dont do the sizing yet").
Config.Speed = {
	Base = 45, -- studs a second: only for a fish that FishStats doesn't list (it warns), and the fallback with no fish
	Gold = 1.1, -- a Gold fish's speed, times (Hugo, 2026-11-12: "rainbow and gold 1.1x and 1.2x"; read as the rarer
	Rainbow = 1.2, -- Rainbow getting the bigger one. To flip them, swap these two numbers)
	Silver = 1.05, -- (2026-11-13: Silver is new and sits under Gold; a stand-in until fish speed is set)
	-- The first speed pass (2026-11-16; the user: "riding feels too slow", "every fish feels alike", "the herd looks
	-- wrong"; docs/design/dive-in.md, part 2). Two dials over Hugo's table (Config.FishStats), which is not touched:
	Ride = 1.6, -- every fish's ridden speed, times. 1: Hugo's table as written. (1.15 for a day; then the user, 2026-11-17: "Everything needs to be faster. Everything. It needs to feel a lot more wild and a lot more like a rodeo")
	Spread = 2, -- how far a fish's speed is from its land's pace (Config.LandPace of its home), times: a slow kind slower, a quick kind quicker, in the order the table has them. 1: as the table has it. (1.5 for a day; the user, 2026-11-17: "needs more variety in speed")
}

-- Each creature's own size, times what the creature chat exported it at (Shared.Creatures; a fish not listed is 1).
-- The user, 2026-11-13: more difference between kinds, most of all in the first lands ("turtle should be a bit bigger
-- and some fish should be smaller and larger"); and then, having seen the first go (0.85 to 1.6): "overall the fish
-- are too small across the board", and too alike at the start. So every kind is bigger (1.2 to 2.6, about 1.75 on
-- average) and the first land's kinds are spread widest: its seven Commons run from 12 to 23 studs long, where they
-- were 8 to 13. The numbers are Claude's, to be judged by eye. A fish's length sets a good deal else: the room it
-- wants in the herd, how high it swims, whether it breaks props (Config.Herd, Config.Spawn), so a change here shows
-- there too.
-- (2026-11-17, the user: "we need an overall size reduction mainly for these common fish in these starter lands,
-- basic fish shouldnt get as big as they are getting ... This applies to the turtle aswell. There should still be
-- variety in size but that variety should be intentional and thought through as to not make basic models look
-- inflated". A plain Sergeant Major was 20 studs long and 13 tall, beside a rider 5 tall; a Sea Turtle 41 wide. The
-- first three lands' Commons, Uncommons and Rares are smaller by a fifth to a third, in a set order: in the Shallows
-- a Blue Chromis 10 long, then Clownfish, Butterflyfish, Boxfish, Sergeant Major and Yellow Tang 13.5, a Pufferfish
-- 15, a Flying Fish 16, a Cuttlefish 19, a Sea Turtle 25, a Stingray 27. The predators and the Legendaries keep
-- their size: they are meant to look big. docs/design/sizes.md.)
-- (Blue Chromis, Butterflyfish, Boxfish and Flying Fish were cut from the game 2026-11-19: docs/design/fish-values.md.)
-- stylua: ignore
Config.BaseScale = {
	-- land 1: Shallows
	Clownfish = 1.05, SergeantMajor = 1.05, YellowTang = 1.4, Pufferfish = 1.5,
	Stingray = 1.15, Cuttlefish = 1.45, SeaTurtle = 1.75, Seahorse = 1.3, ReefShark = 2.1, Archelon = 1.7, PearlSerpent = 1.8,
	-- land 2: Coral Reef
	Angelfish = 1.1, Lionfish = 1.3, Parrotfish = 1.45, MorayEel = 1.5, Octopus = 1.45, HumpheadWrasse = 1.8, Dunkleosteus = 2, CoralDragon = 1.8,
	-- land 3
	Garibaldi = 1.1, SeaLion = 1.5, GiantSeaBass = 1.65, LeopardShark = 1.5, GreatWhite = 2, StellersSeaCow = 2, WhaleShark = 1.5, Dakosaurus = 1.7, KelpWyrm = 1.8,
	-- land 4
	Barracuda = 1.4, HammerheadShark = 1.8, Sawfish = 1.7, ElectricRay = 1.6, GoliathGrouper = 2, Xiphactinus = 1.7, GalleonWhale = 1.9,
	-- land 5
	Dolphin = 1.7, Swordfish = 1.6, MantaRay = 2.1, Orca = 1.9, Elasmosaurus = 1.6, Helicoprion = 1.7, GinsuShark = 1.35, BlueWhale = 2.2, StormSerpent = 1.8,
	-- land 6
	Viperfish = 1.3, GiantSquid = 1.6, GoblinShark = 1.6, Liopleurodon = 1.7, Shonisaurus = 1.8, Otodus = 1.4, LanternLeviathan = 1.7, AuroraJelly = 1.7,
	-- land 7
	Anglerfish = 1.6, FrilledShark = 1.4, Basilosaurus = 1.7, Livyatan = 1.8, Mosasaurus = 1.8, Kraken = 1.9, VoidWhale = 2,
	-- land 8
	GiantIsopod = 1.3, SeaScorpion = 1.6, Anomalocaris = 1.6, BobbitWorm = 1.4, Kronosaurus = 1.7, Megalodon = 1.9, MoltenMegalodon = 2, EmberSerpent = 1.8,
	-- land 9
	GraveRay = 2, GraveTurtle = 1.8, SkullAngler = 1.6, WraithEel = 1.7, BoneLeviathan = 1.8, HalfboneMegalodon = 2, PhantomWhale = 2,
	-- land 10
	BrimstoneEel = 1.7, CinderRay = 2, HellfinShark = 1.8, InfernalAngler = 1.7, AbyssalWatcher = 1.9, Hellmaw = 1.9, Ringbearer = 1.6, Totality = 1.7, TheDevourer = 2.1,
	-- lands 11-15, the second dive (NULLROOM m2, 2026-12-06; off with Config.SecondDive.On): the 36 new kinds were built
	-- at their full size (the user: "ur scale is far too small. with all. make sure its larger": 50 to 115 studs), so
	-- they are 1 and not listed (64 to 113 studs long, beside the Underworld's 51 to 95). Config.SizeLimit caps a Huge
	-- or Colossal one. Their size by eye is still Hugo's call.
} :: { [string]: number }

export type FishStat = {
	Speed: number, -- studs a second, ridden, no variant
	Archetype: string, -- "" for none; more than one comma-separated; the ids are Config.Archetype's keys
	Breaks: boolean?, -- props: true, a ridden one breaks every prop (slowed by size: Config.propBreak), and a wild one breaks them; false, it breaks only the small ones ridden and none wild; left out: its size (ridden) or Config.breaks (wild) decides
}

-- THE per-fish table (Hugo, 2026-11-12): each creature's ridden speed and its passive archetypes, the single source
-- for both. The why of every row, the rules and the numbers: docs/design/archetypes.md (keep its table in step).
-- Fewer abilities (Hugo, 2026-11-13): one only where it is the real animal's signature; a few have two, none more.
-- Commons and Uncommons have none. More that fit (Hugo, 2026-12-06: "give the fish special traits fitting their
-- archetype if they fit it ... whales being breakers"): the caps of 10 Predators and 8 Breakers are gone; every whale
-- and colossus is a Breaker, every angler and big-jawed hunter a Predator, the rays glide, the armoured and the slow
-- giants are Tanks; a fish with two is never its land's fastest. Check with `python tools/creatures/check_archetypes.py`.
-- The server writes a fish's archetypes on its model as the "Archetype" attribute (FishService).
-- stylua: ignore
Config.FishStats = {
	-- land 1: Shallows
	SergeantMajor = { Speed = 46, Archetype = "" }, -- Common: a bold, busy damselfish: the plain first fish
	YellowTang = { Speed = 45, Archetype = "" }, -- Common: a steady reef cruiser
	Clownfish = { Speed = 43, Archetype = "" }, -- Common: stays by its anemone, a wobbly swimmer
	Pufferfish = { Speed = 40, Archetype = "" }, -- Common: round and slow: the slowest thing in the sea
	Stingray = { Speed = 48, Archetype = "" }, -- Uncommon: glides low over the sand
	Cuttlefish = { Speed = 47, Archetype = "" }, -- Uncommon: hovers on its skirt
	SeaTurtle = { Speed = 44, Archetype = "" }, -- Uncommon: an unhurried glider: slow by its number, no trait
	Seahorse = { Speed = 42, Archetype = "" }, -- Rare: the slowest swimmer there is: the Rare you catch for the tank, not the ride
	ReefShark = { Speed = 70, Archetype = "Predator" }, -- Epic: the Shallows' hunter: the first fish that eats, so the trait is met early
	Archelon = { Speed = 62, Archetype = "Tank" }, -- Legendary: a giant turtle: calm to sit on, and the meter barely moves
	PearlSerpent = { Speed = 100, Archetype = "Fast" }, -- Secret: the first Secret: a long quick serpent: the launch
	-- land 2: Coral Reef
	Parrotfish = { Speed = 50, Archetype = "" }, -- Uncommon: an ordinary grazer
	Angelfish = { Speed = 48, Archetype = "" }, -- Uncommon: tall and showy, not quick
	Lionfish = { Speed = 46, Archetype = "" }, -- Uncommon: drifts with its fins spread
	MorayEel = { Speed = 58, Archetype = "Predator" }, -- Rare: a lunging ambusher with two sets of jaws: it eats
	Octopus = { Speed = 54, Archetype = "" }, -- Rare: jets in pulses: a plain Rare
	HumpheadWrasse = { Speed = 60, Archetype = "Breaker" }, -- Epic: it really does crush coral with the bump on its head
	Dunkleosteus = { Speed = 76, Archetype = "Predator,Tank" }, -- Legendary: a bite that sheared through bone, in a suit of armour: it eats, and the meter barely moves
	CoralDragon = { Speed = 108, Archetype = "Breaker" }, -- Secret: a reef come alive: it goes through the reef
	-- land 3: Kelp Forest
	SeaLion = { Speed = 58, Archetype = "" }, -- Uncommon: agile and playful: quick for an Uncommon, by its number only
	Garibaldi = { Speed = 52, Archetype = "" }, -- Uncommon: an ordinary kelp fish
	LeopardShark = { Speed = 62, Archetype = "" }, -- Rare: a small harmless shark: a plain Rare
	GiantSeaBass = { Speed = 54, Archetype = "Tank" }, -- Rare: a heavy, slow, gentle giant: the meter barely moves
	GreatWhite = { Speed = 82, Archetype = "Predator" }, -- Epic: the shark
	StellersSeaCow = { Speed = 56, Archetype = "Tank" }, -- Epic: a gentle floating giant: slow, and the meter barely moves
	WhaleShark = { Speed = 60, Archetype = "Breaker" }, -- Epic: the gentle giant of the sharks: the mass of a whale, it goes through things
	Dakosaurus = { Speed = 88, Archetype = "Predator" }, -- Legendary: a sea crocodile built for the chase: the Kelp Forest's second eater
	KelpWyrm = { Speed = 112, Archetype = "Fast" }, -- Secret: winds through the kelp: the launch
	-- land 4: Shipwrecks
	Barracuda = { Speed = 64, Archetype = "" }, -- Uncommon: a torpedo: the fastest Uncommon, by its number only
	HammerheadShark = { Speed = 68, Archetype = "" }, -- Rare: a strong schooling shark: a plain Rare
	Sawfish = { Speed = 64, Archetype = "Breaker" }, -- Rare: a saw for a nose
	ElectricRay = { Speed = 62, Archetype = "" }, -- Epic: a sluggish disc that waits: slow by its number, no trait
	GoliathGrouper = { Speed = 60, Archetype = "Predator" }, -- Epic: a heavy lump that gulps fish whole: the slow eater
	Xiphactinus = { Speed = 96, Archetype = "Predator" }, -- Legendary: the "bulldog fish", found with a whole fish inside it: it eats
	GalleonWhale = { Speed = 104, Archetype = "Breaker" }, -- Secret: a whale carrying a ship: it rams through whatever is in the way
	-- land 5: Open Blue
	Swordfish = { Speed = 84, Archetype = "Fast" }, -- Rare: one of the fastest fish alive (the small, fast Rare)
	Dolphin = { Speed = 76, Archetype = "Leaper" }, -- Rare: the leaper: small, quick and loved (a trait on a Rare)
	Orca = { Speed = 90, Archetype = "Predator" }, -- Epic: the top hunter: big enough to eat most of what swims by
	MantaRay = { Speed = 78, Archetype = "Leaper" }, -- Epic: a flier: it breaches, and its hop is a long glide
	Helicoprion = { Speed = 92, Archetype = "Predator" }, -- Legendary: the buzz-saw shark: it eats
	GinsuShark = { Speed = 94, Archetype = "Fast" }, -- Legendary: a fast slicing shark: the launch
	Elasmosaurus = { Speed = 86, Archetype = "" }, -- Legendary: a long-necked, unhurried paddler: a plain Legendary
	BlueWhale = { Speed = 84, Archetype = "Tank,Breaker" }, -- Mythic: the biggest and the calmest: nothing stops it and the meter crawls; the slowest Mythic by far, which is the trade
	StormSerpent = { Speed = 135, Archetype = "Fast" }, -- Secret: lightning: the launch, and nothing else
	-- land 6: Twilight
	Viperfish = { Speed = 70, Archetype = "" }, -- Rare: a deep ambusher, all teeth: a plain Rare
	GiantSquid = { Speed = 86, Archetype = "Fast" }, -- Epic: jet powered
	GoblinShark = { Speed = 78, Archetype = "Predator" }, -- Epic: its jaws shoot out: it eats
	Liopleurodon = { Speed = 98, Archetype = "Predator" }, -- Legendary: the Twilight's big four-flippered hunter
	Shonisaurus = { Speed = 92, Archetype = "Breaker" }, -- Legendary: a whale-sized ichthyosaur with no teeth: the mass to go through things
	Otodus = { Speed = 96, Archetype = "Predator" }, -- Legendary: the Megalodon's older cousin, nearly all jaws: it eats
	LanternLeviathan = { Speed = 108, Archetype = "" }, -- Mythic: a long lit serpent: quick by its number only
	AuroraJelly = { Speed = 96, Archetype = "Tank" }, -- Secret: a drifting jelly: slow for a Secret, and the meter barely moves
	-- land 7: Midnight
	FrilledShark = { Speed = 82, Archetype = "" }, -- Epic: an eel of a shark: a plain Epic
	Anglerfish = { Speed = 74, Archetype = "Predator" }, -- Epic: a lure and a mouth: it eats
	Mosasaurus = { Speed = 110, Archetype = "Predator" }, -- Legendary: the star of the deep: the Midnight's eater
	Livyatan = { Speed = 104, Archetype = "Predator,Breaker" }, -- Legendary: the killer sperm whale: a whale (it goes through things) that eats
	Basilosaurus = { Speed = 102, Archetype = "Breaker" }, -- Legendary: a serpent whale: a whale, it goes through things
	Kraken = { Speed = 104, Archetype = "Breaker" }, -- Mythic: a mass of arms that drags ships down
	VoidWhale = { Speed = 110, Archetype = "Breaker" }, -- Secret: a whale, dark and calm: a whale, it goes through things (Tank until 2026-12-06; it ties the land's fastest, so one only)
	-- land 8: Vents
	SeaScorpion = { Speed = 84, Archetype = "" }, -- Epic: a paddling hunter with claws: a plain Epic
	GiantIsopod = { Speed = 72, Archetype = "Tank" }, -- Epic: an armoured crawler: slow, and it lasts
	Megalodon = { Speed = 112, Archetype = "Predator,Frenzy" }, -- Legendary: the biggest shark that ever was: every bite makes the next one bigger
	Kronosaurus = { Speed = 108, Archetype = "Predator" }, -- Legendary: huge jaws, strong flippers: it eats
	Anomalocaris = { Speed = 96, Archetype = "Leaper" }, -- Legendary: the first big hunter, flying on its side flaps: a glider
	BobbitWorm = { Speed = 90, Archetype = "" }, -- Legendary: bursts out of the sand (not in the herd yet)
	MoltenMegalodon = { Speed = 122, Archetype = "Predator" }, -- Mythic: a Megalodon on fire: it eats, like the Megalodon (no Frenzy: faster than it)
	EmberSerpent = { Speed = 138, Archetype = "Fast" }, -- Secret: a serpent of fire: the fastest fish there is, and the launch
	-- land 9: Bone Graveyard
	WraithEel = { Speed = 114, Archetype = "Fast" }, -- Legendary: a quick ghost
	GraveRay = { Speed = 104, Archetype = "Leaper" }, -- Legendary: a ghostly glider
	SkullAngler = { Speed = 98, Archetype = "Predator" }, -- Legendary: an angler, still: a lure and a mouth: it eats
	GraveTurtle = { Speed = 92, Archetype = "Tank" }, -- Legendary: a turtle, still
	BoneLeviathan = { Speed = 126, Archetype = "" }, -- Mythic: a racing skeleton: the Graveyard's fastest, by its number only
	HalfboneMegalodon = { Speed = 124, Archetype = "Predator" }, -- Mythic: half a Megalodon: still all jaws: it eats
	PhantomWhale = { Speed = 120, Archetype = "Breaker" }, -- Secret: a ghost whale: it goes straight through things
	-- land 10: The Underworld
	HellfinShark = { Speed = 118, Archetype = "Predator" }, -- Legendary: a shark from the Underworld: the last land's eater
	BrimstoneEel = { Speed = 116, Archetype = "Fast" }, -- Legendary: an eel of fire: the launch
	CinderRay = { Speed = 108, Archetype = "Leaper" }, -- Legendary: a burning glider
	InfernalAngler = { Speed = 100, Archetype = "Predator" }, -- Legendary: an angler, still: a lure and a mouth: it eats
	Hellmaw = { Speed = 130, Archetype = "Breaker" }, -- Mythic: the last land's monster: the fastest thing in the Underworld, and nothing stops it
	AbyssalWatcher = { Speed = 112, Archetype = "Tank" }, -- Mythic: it watches; it doesn't hurry
	Ringbearer = { Speed = 110, Archetype = "Tank" }, -- Mythic: a turtle with a planet on its back: the slowest Mythic down there
	Totality = { Speed = 126, Archetype = "Leaper" }, -- Mythic: a manta carrying an eclipse: a glider, like the other rays
	TheDevourer = { Speed = 128, Archetype = "Predator,Frenzy" }, -- Secret: the end of the list: the one that chains bites down there, so it is not also the fastest (was 150)
	-- lands 11-15, the second dive (NULLROOM m2, 2026-12-06; Claude's numbers, a DRAFT for Hugo; off with
	-- Config.SecondDive.On): the 36 new kinds, by hand like the rest, round their land's pace (Config.LandPace). Every
	-- whale/colossus a Breaker, every angler and big-jawed hunter a Predator (Hugo, 2026-12-06, which lifts the old caps;
	-- Pip's list); rays glide (Leaper), the slow armoured ones are Tanks. Two traits: never the land's fastest.
	-- Props: ridden, they go by size as every fish does (Config.propBreak); wild, Config.breaks (Props.GiantVolumeSecond).
	-- land 11: Inside the Beast
	GutLamprey = { Speed = 108, Archetype = "" }, -- Rare: a lamprey: a wriggler, a little under the land's pace
	Hallucigenia = { Speed = 98, Archetype = "" }, -- Epic: fourteen legs paddling: the slowest thing in the Beast
	GulletChimaera = { Speed = 118, Archetype = "" }, -- Legendary: a ghost shark on its wings
	HeartbeatRay = { Speed = 112, Archetype = "Leaper" }, -- Legendary: a manta that is a heart: a glider, like the other rays
	GreatSwallower = { Speed = 124, Archetype = "Predator" }, -- Mythic: all mouth: it eats
	Veilwyrm = { Speed = 128, Archetype = "Fast" }, -- Mythic: a glass wyrm: the Beast's fastest, and the launch
	Deepwhale = { Speed = 106, Archetype = "Breaker" }, -- Mythic: huge and imposing: it goes through things
	-- land 12: Starfall Trench
	StarMinnow = { Speed = 120, Archetype = "Fast" }, -- Rare: a shooting star of a minnow
	MeteorCrab = { Speed = 96, Archetype = "Tank" }, -- Epic: a crab in a boulder: slow, and it lasts
	NebulaOrthocone = { Speed = 114, Archetype = "Predator" }, -- Legendary: a straight shell, jetting: the Ordovician's top hunter
	EclipseManta = { Speed = 116, Archetype = "Leaper" }, -- Legendary: a black disc: a glider, like the other rays
	CometOarfish = { Speed = 132, Archetype = "Fast" }, -- Mythic: a comet: the Trench's fastest
	ConstellationPlesiosaur = { Speed = 120, Archetype = "Predator" }, -- Mythic: four paddles and a long neck of teeth: it eats
	RuneWhale = { Speed = 110, Archetype = "Breaker" }, -- Mythic: a whale written in light: it goes through things
	Tidemare = { Speed = 126, Archetype = "Leaper" }, -- Mythic: a horse of the sea: it leaps
	-- land 13: Glitch Sea
	PixelFish = { Speed = 112, Archetype = "" }, -- Rare: the Glitch Sea's plain first fish
	WireShark = { Speed = 122, Archetype = "Predator" }, -- Epic: the card's Wireframe Shark (a restyled Hellfin): it eats, as the Hellfin does
	LoadingEel = { Speed = 104, Archetype = "" }, -- Epic: still loading: slow, by its number
	BufferingRay = { Speed = 108, Archetype = "Leaper" }, -- Legendary: a ray, still buffering: a glider
	ErrorAngler = { Speed = 102, Archetype = "Predator" }, -- Legendary: an angler: it eats
	WireSerpent = { Speed = 124, Archetype = "Fast" }, -- Legendary: a restyled Ember Serpent in wire: the launch, as Ember's
	GlitchMegalodon = { Speed = 120, Archetype = "Predator,Frenzy" }, -- Legendary: the Missing Megalodon (a restyled Megalodon): it chains bites, as the Megalodon
	GlitchMosasaur = { Speed = 122, Archetype = "Predator" }, -- Legendary: the Missing Mosasaur (a restyled Mosasaurus): it eats, as the Mosasaurus
	MissingWhale = { Speed = 114, Archetype = "Breaker" }, -- Mythic: a whale that has not loaded: it goes through things
	-- land 14: Clockwork Deep
	WindupMinnow = { Speed = 118, Archetype = "Fast" }, -- Rare: wound up tight: a quick little toy
	BrassHorseshoeCrab = { Speed = 98, Archetype = "Tank" }, -- Epic: a brass clock on legs: slow, and it lasts
	ShearjawEdestus = { Speed = 124, Archetype = "Predator" }, -- Legendary: a shark with shears for jaws: it eats
	MainspringNautilus = { Speed = 110, Archetype = "" }, -- Legendary: a coiled spring, jetting
	FurnaceLeedsichthys = { Speed = 106, Archetype = "Tank,Breaker" }, -- Mythic: a boiler of a filter-feeder: slow, it lasts, and it goes through things
	Maelstrom = { Speed = 130, Archetype = "Breaker" }, -- Mythic: a whirlpool serpent: the Deep's fastest, and it goes through things (its uncoil: Config.Uncoil, a stub)
	-- land 15: The Golden Core
	GoldFlakeFish = { Speed = 116, Archetype = "" }, -- Rare: the Core's plain first fish
	IngotCowfish = { Speed = 100, Archetype = "Tank" }, -- Epic: a bar of gold: slow, and it lasts
	SolarThresher = { Speed = 126, Archetype = "Predator" }, -- Legendary: a thresher with a blade of sunlight: it eats
	SunMola = { Speed = 108, Archetype = "Tank" }, -- Mythic: the sun as a sunfish: slow, and it lasts
	MoltenDunkleosteus = { Speed = 118, Archetype = "Predator,Tank" }, -- Mythic: armour with gold in its seams: it eats, and it lasts
	Ruinback = { Speed = 112, Archetype = "Breaker" }, -- Mythic: a city on a dragon's back: the last land's colossus goes through things
} :: { [string]: FishStat }

-- A STUB (NULLROOM m2, 2026-12-06): the Maelstrom uncoils with speed (art/creatures/TrialMaelstrom/voxel.py, `pose` and
-- `story`): one number, 0 coiled right up (at rest, stopped, hit) to Cruise at full speed, eased; each plate's joint in
-- the first turns straightens by that share of its bend. Nothing reads this yet: bending the plates in the game is new
-- code (a per-fish animation, f2's kind of work), not built. Its exported game mesh swims coiled, as the model is drawn.
Config.Uncoil = {
	Maelstrom = { Cruise = 0.75 }, -- voxel.py's CRUISE: 1 would be every joint straight (half uncoiled)
} :: { [string]: { Cruise: number } }

-- How far a kind that uncoils is uncoiled, from its speed as a share of its full speed (0 to 1); 0 for every other
-- kind. The stub's sum only: smoothstep, as voxel.py eases it.
function Config.uncoilOf(id: string, speedShare: number): number
	local u = Config.Uncoil[id]
	if not u then
		return 0
	end
	local t = math.clamp(speedShare, 0, 1)
	return u.Cruise * t * t * (3 - 2 * t)
end

----------------------------------------------------------------------------------------------------------------------
-- Archetypes and variants: the passive archetypes, how each one shows, and the odds of a coloured fish

-- The passive archetypes (Hugo, 2026-11-12; docs/design/archetypes.md). All passive: no button, they just happen
-- while you ride. None takes away steering or the hop. Built 2026-11-12: the server decides the eat, the prop reward,
-- the drain and the hop's longer window (RideService); the rider's client plays the speed (RideController), the hop
-- (JumpController) and the feedback (ArchetypeController, Config.ArchetypeFeel). Each id's table is also reachable as
-- Config.<Id> (Config.Predator, ...), which is how the sandbox's panel names its rows.
Config.Archetype = {
	-- Fast: its speed is its own high number in FishStats. On top, the burst on landing (Ride.Surge, SurgeTime) is
	-- bigger and lasts longer, so hopping onto one feels like a launch.
	Fast = {
		-- (On a landing every fish first dips to Ride.StartleSlow. A plain fish then eases back to its speed and no
		-- further; a Fast one goes on past it to this burst as it recovers, and settles over SurgeTime: the launch.)
		Surge = 1.15, -- Ride.Surge, times (1.25 becomes about 1.44)
		SurgeTime = 2, -- Ride.SurgeTime, times (0.5 s becomes 1 s)
	},
	-- Predator: swimming into a smaller wild fish eats it. The fish is gone in a burst of bubbles (the herd's top-up
	-- puts a new one in within seconds, away from players); the rider gets a short burst of speed and some Oxygen.
	-- Never a fish with a rider, never one a player's hop is reserved on, never while the rider is in the air.
	Predator = {
		Prey = 0.7, -- eats a wild fish no longer than this share of its own length
		Reach = 3, -- studs past the predator's nose and half width that count as a bite
		Burst = 1.25, -- its speed, times, after an eat,
		BurstTime = 1.5, -- for this many seconds (it fades out over the last third)
		Oxygen = 0.1, -- of max Oxygen back per eat
		Cooldown = 2.5, -- seconds between two eats, so a predator can't clear the lane of fish to hop to
	},
	-- Frenzy (always with Predator): eats chain. Each eat inside the window adds a stack; the stacks make the burst
	-- bigger and longer, and the cooldown is shorter.
	Frenzy = {
		Window = 6, -- seconds after an eat in which the next one adds a stack
		Stacks = 3, -- at most
		BurstPer = 0.08, -- added to Predator.Burst per stack (three stacks: x1.49)
		TimePer = 0.5, -- seconds added to Predator.BurstTime per stack
		Cooldown = 1.2, -- in place of Predator.Cooldown
	},
	-- Breaker (Hugo, 2026-11-18): breaks EVERY prop whatever its size, never slowed and never charged (Props.Slow
	-- and Props.Cost don't apply), knocks a wider hole, and each prop broken gives Oxygen to the ride, and a short push.
	Breaker = {
		Reach = 5, -- added to Props.Reach
		Burst = 1.12, -- its speed, times, after breaking a prop,
		BurstTime = 1, -- for this many seconds
		Oxygen = 0.04, -- of max Oxygen back for each prop broken (small ones too: SmallOxygen)
		SmallOxygen = 0.01, -- for each small prop broken (Props.SmallSize: grass, stones), of max Oxygen
		Cooldown = 1.5, -- seconds between two pushes (the breaking and its Oxygen have none)
		Crash = 0.5, -- a crash into a wall costs it this share of the usual speed and Oxygen loss (Crash.Slow, Crash.Cost)
	},
	-- Tank: the calm one. Oxygen drains slower on it, and it never gets angry as early.
	Tank = {
		Drain = 0.65, -- its Oxygen drain, times
		AngryAt = 0.6, -- Oxygen.AngryAt, times (the red part starts at 0.18 of the meter, not 0.3)
	},
	-- Leaper: the hop off it goes higher and further.
	Leaper = {
		Apex = 1.3, -- Jump.Apex, times
		Air = 1.2, -- the speed the hop leaves at (Config.hopFrom), times
		FloatTime = 0.3, -- seconds added to Jump.FloatTime (and to the window, so the drop is as long as it was)
	},
}

for id, numbers in Config.Archetype :: { [string]: any } do
	(Config :: any)[id] = numbers
end

-- What an archetype's moment looks, sounds and feels like (Hugo, 2026-11-12: "make sure it feels good"). All made of
-- what the game already has: the view's kick wider (State.FovPunch), the camera's jolt and shake, speed lines, bubble
-- bursts, the built-in sounds, a word that pops up by the rider, and a line on a fish's tag naming its archetypes.
-- Client only (ArchetypeController, RideController, JumpController); nothing here changes what the server decides.
Config.ArchetypeFeel = {
	-- THE STAND-IN MOTION for a bite and a smash (1 on, 0 off, between: that share): a quick lunge of the nose on a
	-- bite, a shudder on a smash, on the fish's turn spring like Angry.Motion. Set to 0 when the partner's animations
	-- play instead (they hang on the fish's "Bite", "Smash" and "Frenzy" attributes: archetypes.md, Animation hooks).
	Motion = 1,
	Lunge = 9, -- degrees the nose dips and comes back on a bite,
	LungeTime = 0.32, -- over this long
	Shudder = 6, -- degrees it rolls side to side on a smash (three times, dying away),
	ShudderTime = 0.35, -- over this long
	BoostIn = 0.1, -- seconds a burst of speed (an eat's, a smash's) takes to come in: a shove, not a snap
	BoostLines = 0.75, -- speed lines through a burst, 0 to 1 (0 off)
	-- the bite
	EatFov = 6, -- the view kicks this much wider,
	EatKick = 0.3, -- the camera is knocked down this many studs,
	EatBubbles = 28, -- bubbles where the fish was,
	EatReach = 6, -- flying out this far, studs
	EatSound = 0.9, -- how loud the chomp is (0 off)
	FrenzyFov = 2, -- and this much more view for each stack of a Frenzy
	-- the smash (a Breaker's rewarded prop)
	SmashFov = 4,
	SmashShake = 0.7, -- the camera is thrown about this far, studs (the landing's shake, smaller)
	SmashBubbles = 20,
	SmashReach = 8,
	SmashSound = 0.7,
	-- the launch (landing on a Fast fish)
	LaunchFov = 6, -- on top of Feel.BoltFov
	LaunchLines = 1, -- speed lines through the launch
	-- the big hop (off a Leaper)
	LeapFov = 5, -- on top of Feel.PopFov
	LeapBubbles = 16, -- on top of Feel.PopBurst
	-- the word by the rider ("CHOMP!", "SMASH!", "FRENZY x2", "LAUNCH!", "BIG HOP!")
	Words = 1, -- 0: no words
	WordTime = 0.9, -- seconds a word stays
	WordRise = 34, -- and how far it floats up, pixels
	-- the archetypes on a fish's tag and under the ring of the fish you ride
	Tags = 1, -- 0: tags don't name the archetypes
}

-- Variants: the chance that a spawned fish is one, 0 to 1 (the rarest is rolled first). The fish's "Variant" attribute
-- ("", "Silver", "Gold" or "Rainbow"); the look is Shared/Variants; the speed is Config.Speed's (flat for every fish).
-- (2026-11-13, the user: as the reference's Index, which has Normal, Silver, Golden and Rainbow of every dino in six
-- sizes, 24 in all. The chances are the reference's own, worked out from the Index's "1 in N" under each of the 24
-- (the user's screenshot of the Bronto's): every one of them is a size's chance times a colour's, with Silver 1 in 12,
-- Golden 1 in 50 and Rainbow 1 in 250. Hugo's Gold 0.03 and Rainbow 0.008 until then; there was no Silver.)
-- (2026-11-24, the user: "Colours should be rarer and pay more, yes. Especially rainbows": 1 in 20, 100 and 600, were
-- the 1 in 12, 50 and 250; in the first five minutes a Gold was in reach of three players in four, a Rainbow of one in
-- four, now of one in two and one in ten. What they pay: Config.VariantIncome)
Config.Variant = {
	Silver = 1 / 20,
	Gold = 1 / 100,
	Rainbow = 1 / 600,
}

----------------------------------------------------------------------------------------------------------------------
-- Sizes: the six sizes, their odds by rarity, and how much each one grows a fish

-- Sizes (2026-11-13, the user: the reference's six, on every fish, with its odds). A spawned fish is one of six sizes:
-- its "SizeTier" attribute, and "Size", the number its species' size is times (Config.sizeOf, Config.bodyOf: the
-- model, the seat, the lock, the tag and the herd all read that). Rolled apart from the variant, so there are 24 of
-- every fish. The chances are the reference's own, from the same Index page: Tiny 15%, Normal 55%, Big 20%, Giant 7%,
-- Huge 2.5%, Colossal 0.5% (a Rainbow Colossal: 1 in 50,000, as its Index says).
-- The reference's size also raises what a dino needs (measured 2026-11-09: Tiny x0.8, Big x1.2, Giant x1.5), and no
-- doubt what it earns: since task e1 (2026-11-20) Config.SizeOxygen holds those numbers (Huge and Colossal were never
-- seen there: 2 and 3 are ours) and a bigger fish NEEDS more (Config.requiredOf), and earns more with it. (From
-- 2026-11-16 to e1 they were only what a fish earned, Config.SizeWorth, gone.) How much BIGGER each size is can't be read off the reference: SizeScale is ours, to be
-- judged by eye.
-- (Hugo's size roll of 2026-11-12, 0.8 to 1.4 on a curve and speed with it, was taken out the same day. Size does not
-- change speed here: speed is the next thing to be set.)
Config.SizeOrder = { "Tiny", "Normal", "Big", "Giant", "Huge", "Colossal" }
-- (2026-11-17, "the larger sizes should be slightly rarer": Big 0.2, Giant 0.07, Huge 0.025 and Colossal 0.005 until then)
Config.SizeChance = { Tiny = 0.15, Big = 0.17, Giant = 0.055, Huge = 0.018, Colossal = 0.004 } :: { [string]: number } -- Normal: the rest
-- (0.75, 1, 1.25, 1.5, 1.8, 2.2 at first. The user, the same day: the fish looked too alike, and one or two should
-- come through "with a much grander size". The steps are wider, and a Giant is nearly twice its kind.)
Config.SizeScale = { Tiny = 0.7, Normal = 1, Big = 1.35, Giant = 1.8, Huge = 2.3, Colossal = 3 } :: { [string]: number }
-- No fish is longer or wider than this, whatever its size: the biggest kinds' biggest sizes stop here (a Blue Whale
-- is 101 studs long as it is). A lane's neck is about 120 wide.
-- (Width was 130 for one test: a Colossal Sea Turtle came out 124 wide, wider than the first lands' necks.)
Config.SizeLimit = { Length = 200, Width = 96 }
-- Grand fish (the user, 2026-11-13: "there should be 1 or 2 that come through with a much grander size. And that
-- should be coded for to keep there being variety as you walk through the game"). A grand fish is a Giant, a Huge or
-- a Colossal. Left to the odds alone they are one fish in ten, and whole stretches have none. So the stocking counts
-- them: a new fish in a stretch of lane that has fewer than Least grand fish within Span studs IS one (which of the
-- three: by the three shares here, about as the odds have them), and in a stretch that already has Most, a
-- fish that rolls grand is a Big instead. Everywhere you ride there is one or two in sight and never a crowd of them.
-- (It moves the shares off the reference's: measured over 688 fish with the made-grand shares at 0.6, 0.3 and 0.1,
-- one fish in six was grand, where the odds alone give one in ten, and a Colossal was 1 in 75, where they give 1 in
-- 200. So the made-grand shares lean less to the top now. Fewer Normals pay for it.)
-- (The same day, later: one or two in every 400 studs was too many, and too often a Common. Now one in every 800,
-- and a Common is seldom the one made grand: the stretch waits for a rarer fish.)
Config.Grand = {
	Span = 800, -- studs of lane (FishService looks half of it either way; no more than 960)
	Least = 1,
	Most = 1, -- (2 until the user asked for the large sizes to be rarer: with one near, a fish that rolls grand is a Big)
	Common = 0.15, -- the chance that a Common may be the fish made grand, when a stretch wants one
	Giant = 0.72, -- the made-grand fish's size: shares of the three (the odds alone: 0.7, 0.25, 0.05)
	Huge = 0.24,
	Colossal = 0.04,
}
-- How much of a size's growth a fish of each rarity takes (2026-11-17, the user: "basic fish shouldnt get as big as
-- they are getting"). A Giant is 1.8 times its kind and a Colossal 3 times, for every kind: a Colossal Sergeant Major
-- was 59 studs long. Now a basic fish grows by a share of that step: a Common's Big is 1.18, its Giant 1.4, its
-- Colossal 2; a Legendary still takes the whole step. Tiny is the same for all. (1 for every rarity: as it was.)
Config.SizeGrow = {
	Common = 0.5,
	Uncommon = 0.6,
	Rare = 0.75,
	Epic = 0.9,
	Legendary = 1,
	Mythic = 1,
	Secret = 1,
} :: { [string]: number }
-- The sizes' chances by rarity (the user, 2026-11-13, having seen every fish on the reference's odds: big sizes were
-- "over prescribed" on the smaller animals and "should be rarer especially among common folk"; "the fish should tend
-- to cluster around the smaller sizes, larger sizes being rarer but still occurring every now and then"). The chances
-- of Big, Giant, Huge and Colossal are times SizeLarge for the fish's rarity, and Tiny's is times SizeSmall; Normal
-- is the rest. A Common: Tiny 21%, Normal 68.5%, Big 7%, Giant 2.5%, Huge 0.9%, Colossal 0.2%. A Legendary: Tiny
-- 16.5%, Big 14%, Giant 4.9%, Huge 1.75%, Colossal 0.35%. (So the reference's Index numbers, one set for every
-- dino, are no longer ours. The first try left Epic and up on the reference's odds, and the deep lands, which are
-- nearly all Epic and up, still had a grand fish in ten.)
Config.SizeLarge = {
	Common = 0.35,
	Uncommon = 0.5,
	Rare = 0.6,
	Epic = 0.7,
	Legendary = 0.7,
	Mythic = 0.8,
	Secret = 0.8,
} :: { [string]: number }
Config.SizeSmall = {
	Common = 1.4,
	Uncommon = 1.3,
	Rare = 1.2,
	Epic = 1.1,
	Legendary = 1.1,
	Mythic = 1,
	Secret = 1,
} :: { [string]: number }

----------------------------------------------------------------------------------------------------------------------
-- The depth gauge: how deep a point reads, in metres

-- The depth gauge (Hugo, 2026-11-19: "every stud is a meter"): the metres on the land strip, the catch screen, the
-- land intros and your best are how far below the sea's surface you are, one metre a stud. A land's border is the
-- depth of the lane's floor where it starts (Zones). Until 2026-11-19 the gauge showed real-ocean depths spread along
-- the lane (Coral Reef 10 m ... The Underworld 6,000 m, the Challenger Deep 10,935 m at the end): docs/design/the-dive.md.
Config.Depth = {
	SurfaceY = 0, -- the sea's surface (tools/map/greybox.py: y = 0); 0 m
	MetresPerStud = 1,
}

-- How deep a point is on the gauge, in metres (never below 0)
function Config.metresAt(y: number): number
	return math.max(0, (Config.Depth.SurfaceY - y) * Config.Depth.MetresPerStud)
end

----------------------------------------------------------------------------------------------------------------------
-- Oxygen: the riding meter, the strain, and what each fish needs

-- Oxygen is the riding meter, and it is what the design notes call stamina (Decisions, 2026-11-09 and 2026-11-11).
Config.Oxygen = {
	StartMax = 100, -- max Oxygen before any training
	FreeDrain = 4, -- a second while floating off a fish (not in a hop); our guess, so it can't last forever
	FloatSpeed = 6, -- rising while off a fish
	SwimSpeed = 8, -- floating off a fish you drift forward at this, and A and D turn you (never W and S)
	SurfaceY = -3, -- floating stops here
	WaterY = -4, -- below this, a player on the dock counts as in the water
	-- The unit is seconds on a fish (the user, 2026-11-11): your max Oxygen / the fish's drain (Config.drain). A new
	-- player has 5 s on a Shallows Common (RideTime, below), so you have to go fish to fish.
	Refill = 1, -- of max Oxygen, on landing a hop on another fish. 1: every fish starts with the whole meter, as the reference's ring is the time left on this dino (0.25 until 2026-11-11)
	-- What the HUD and a fish's tag show as needed (Config.required): drain x KeepUp / Refill. With Refill 1 that is
	-- the max Oxygen that gives KeepUp seconds on the fish.
	KeepUp = 2, -- seconds on a fish that count as enough (6 until 2026-11-11, when it was the seconds between landings)
	-- A fish too strong for you (the user, 2026-11-12): a landing is never refused. A fish that needs more than your
	-- max Oxygen (Config.required, where you land on it) empties the whole meter in this many seconds, whatever the
	-- fish, and then throws you off. 0: off (the fish's own drain, as before).
	-- (The user, 2026-11-16, from the reference: "you end up getting around 1 second to hop off and get to the next
	-- one. This allows players to sometimes get further than they can handle but they can't get anything real out of
	-- it." So it is a second, and the hop off it is as free as any other (Jump.StrainLock). It is still never tamed,
	-- so nothing is caught there. It was 0.25 with the hop held back for 0.3: a wall.)
	-- (Hugo, 2026-11-18, task r1: "the ticking also goes way too fast when in the red zone". 1 s was 4 ticks at the
	-- 0.25 s floor; now its ticks keep RedTick, below: 1.5 s is three ticks half a second apart, still nothing to
	-- tame and little more than the reference's second.)
	-- (Hugo, 2026-11-19, task o1 of mission 865072de: the red zone "5-7 ticks from entering it to 0", about 2-3 s:
	-- 2.5, so what is left after the 2/3 break-off goes in RedTicks even ticks, as the red zone on any other fish)
	StrainTime = 2.5,
	-- Red fish in a row (the user, 2026-11-22: "if you jump back on its still red. The more you jump back on the less
	-- and less time on the red you have. until its pretty much impossible to hop off in time"; docs/design/progression.md,
	-- "Red fish in a row"): the nth fish too strong for you landed on in a row empties the meter in StrainTime x
	-- RedShrink^(n-1) seconds (0.7: 2.5, 1.75, 1.2, 0.86, 0.6, 0.42, 0.29, 0.2 ...), with no floor but the code's
	-- 0.05 (Config.strainSeconds), so past about the eighth it is under Jump.StrainLock and nobody gets off. A fish you
	-- can hold, or the dock, starts the count again (RideService, RedRun). 1: every red fish StrainTime, as before.
	-- Try 0.5 (sharper) or 0.8 (softer) in the sandbox. (With endless air on no fish is too strong, so it never shrinks.)
	-- (Softer since 2026-12-02, the user: "sometimes they hop on and almost instantly get eaten ... it should be more
	-- forgiving and allow the player to get pretty far with enough skill and timing": the 4th and 5th red fish gave
	-- 0.86 and 0.6 s. 0.85 with RedFloor: 2.5, 2.1, 1.8, 1.5, 1.3, then 1.2 s for every red fish after. 0.7 until then.)
	RedShrink = 0.85,
	-- The least a red fish in a row ever gives, seconds (the user, 2026-12-02: "it shouldnt instantly kill them"): above
	-- a hop's reaction and the server's round trip. 0: no floor but the code's 0.05, as until 2026-12-02.
	RedFloor = 1.2,
	-- The red fish in a row by hand, from the 2nd (the first is StrainTime): the nth one gives RedTimes[n-1] seconds, the
	-- last for every one after (the user, 2026-12-02: "6th and after should be 1.0 every time, 5th should be 1.2, others
	-- stay the same": 2.5, 2.1, 1.8, 1.5, 1.2, then 1.0). Set, it takes the place of RedShrink and RedFloor; {}: those.
	RedTimes = { 2.1, 1.8, 1.5, 1.2, 1.0 },
	-- The low, red part of the meter (Hugo, 2026-11-12: "when the bar turns red"): this share of your max Oxygen and
	-- under. One number for both sides: the ring turns red here (HudController, Rings) and the fish under you turns
	-- angry here (Config.Angry, RideService).
	-- (Hugo, 2026-11-18: "the red zone should be hit at about 1/3 of the total stamina left": 0.3 until then.) The
	-- red zone's mark on the ring goes (Hugo, 2026-11-18, task o1/o2: "remove the red zone indicator"); the angry
	-- mode still starts here. A fish too strong no longer drops the meter to this line: BreakOff, below.
	AngryAt = 1 / 3,
	-- The drain in ticks (Hugo, 2026-11-18: "make the oxygen like this, go down in ticks, the more oxygen you have +
	-- the more oxygen required should be linked to how fast the oxygen drains"). The meter never runs down smoothly:
	-- a piece goes at once now and then (RideService; each told to the client, Ride "OxygenTick"). On a fish the
	-- whole meter lasts the seconds on it (Config.secondsOn): seconds = KeepUp x grow(required) x more(max)
	-- x RideTime x pastCap(max); since task o1 every piece is the same 1 / Ticks of the meter and the seconds only
	-- set the gap between them (Ticks, below).
	--   grow: a fish that needs more is ridden longer, (required / the Shallows Common's)^Grow, at most GrowMost
	--   more: having more than it needs gives a little more time, (max / required)^MaxShare, at most MaxMost (max
	--   counted only up to Cap, below)
	-- So the drain a second grows with your max Oxygen (a trained player no longer sits on a Shallows fish for a
	-- minute) and with what the fish needs. Claude's first numbers, 2026-11-18: a new player on a Shallows Common
	-- 2 s (4 ticks), a land-10 Common at exactly its need about 6 s, a Legendary there about 8.
	-- (Hugo, 2026-11-18: "the Oxygen drain is too fast". RideTime 2.5: every fish lasts 2.5 times as long, so a new
	-- player on a Shallows Common 5 s (10 ticks), a land-10 Common at its need about 15 s, a Legendary there about 20.
	-- It was 1, i.e. the numbers above. Only the seconds on a fish: KeepUp stays 2, so what a fish needs (its tag,
	-- taming, coins) does not change; StrainTime, a fish too strong for you, stays 1 s.)
	RideTime = 2.5, -- times the seconds a full meter lasts on a fish (Config.secondsOn)
	-- Same-size ticks (Hugo, 2026-11-18, task o1: "the fade out ticks should all be the same no matter how much oxygen
	-- you have it should just add an extra bar and then slow down the ticks"). READING (the boss's, not confirmed by
	-- Hugo): every tick takes the same share of the meter, 1 / Ticks of your max, whatever the max and whatever the
	-- fish; more seconds on a fish (Config.secondsOn) means the ticks come further apart, never bigger or more pieces.
	-- So the gap between ticks is secondsOn / Ticks (Config.tickEvery): a new player on a Shallows Common 5 s, 10
	-- ticks half a second apart; a land-10 Legendary at twice its need about 4 s apart. Until then the gap was a fixed
	-- Tick and the piece what the seconds allowed (20 small ones on a 10 s fish).
	-- (Ticks and Tick are set from TickSize, below: one switch)
	Ticks = 10, -- pieces in a full meter
	Tick = 0.5, -- the shortest gap between two ticks, seconds (the white piece's fade fits in it: Kit.RingLook.TickFade, shortened to the gap); 0: the old smooth drain
	-- The red part's calm (Hugo, 2026-11-18, task r1: "the ticking also goes way too fast when in the red zone"). In
	-- the red part (the fish angry: under AngryAt, or a fish too strong) no two ticks come closer than this, seconds.
	-- As under Tick, a longer gap takes a bigger piece (the drain a second x the gap), so the seconds on a fish hold;
	-- the struggle's snap to a thrash (AngryStyles.snapGap) only ever lengthens it further. Claude's pick: 0.5, twice
	-- the 30-tick floor (0.25, "slightly fast"), the o1 ring's own floor, and long enough for the ring's whole fade
	-- (Kit.RingLook.TickFade 0.3) and at least one thrash of most struggles. 0: the red part ticks as the rest.
	-- (0.5 until 2026-11-19; now only where RedTime is 0)
	RedTick = 0.4,
	-- The red zone in even ticks (Hugo, 2026-11-19, task o1: "the red zone shows 5-7 ticks from entering it to 0 ...
	-- about 2-3 s on each fish, with even ticks"). From the tick that takes the meter under the red line (AngryAt, a
	-- Tank's lower) what is left goes in RedTicks equal pieces over RedTime seconds, on every fish (RideService;
	-- Config.redTicks). The seconds on a fish hold: the part above the line drains faster to make room
	-- (Config.drainFor). On a fish so short the red part would be most of it, the red part takes at most RedMost of
	-- its seconds (a new player on a Shallows Common: 2.4 of 5.3 s). A fish too strong ends the same way, after its
	-- break-off (StrainTime). 0: the red part ticks as the rest (RedTick, above).
	-- (2026-11-19, task x2: the ticks a little slower, the red part's too: 6 -> 5, half a second apart)
	RedTime = 2.5,
	RedTicks = 5,
	RedMost = 0.45,
	-- Tick sizes (Hugo, 2026-11-18, task s1: "make the increments smaller there should be way more ticks in a circle,
	-- send different sizes for review"): one number picks a row of TickSizes, the options on
	-- docs/attachments/oxygen-tick-sizes-1.png. The gap is secondsOn / Ticks, so more ticks = faster ticks: a new
	-- player on a Shallows Common has 5.3 s, a land-10 Common at its need 16.5 s. Under Tick (the floor) a fish's
	-- ticks merge into fewer, bigger pieces so its seconds hold (Config.tickOf). Hugo picked 3 (30 ticks), 2026-11-18.
	-- (2026-11-19, task o1: "ticks even SHORTER: smaller, more frequent pieces": 5, 60 ticks with a 0.2 s floor. Above
	-- the red line that is 40 ticks; a new player's Shallows Common ticks a piece of 4.6% of the ring every 0.2 s
	-- (it was 6.6% every 0.35), a land-10 Common at its need 1.7% every 0.35 s (it was 3.3% every 0.55))
	-- (2026-11-19, task x2: "the ticks are fine but a LITTLE slower: a slightly longer gap with the same seconds on a
	-- fish": 6, 50 ticks with a 0.25 s floor, each gap 1.2 times as long and each piece 1.2 times as big; the seconds
	-- on a fish are untouched)
	TickSize = 6,
	TickSizes = {
		{ Ticks = 10, Tick = 0.5 }, -- (the o1 ring)
		{ Ticks = 20, Tick = 0.2 },
		{ Ticks = 30, Tick = 0.35 }, -- Hugo picked 30 (2026-11-18: "30 ticks but slightly fast"): a slower floor than the rest; 0.25 -> 0.35 (later that day: "the ticks for riding in general, they should be a little slower")
		{ Ticks = 40, Tick = 0.2 },
		{ Ticks = 60, Tick = 0.2 },
		{ Ticks = 50, Tick = 0.25 }, -- (task x2: 60's, a little slower)
		{ Ticks = 80, Tick = 0.2 },
		{ Ticks = 100, Tick = 0.2 },
	} :: { { Ticks: number, Tick: number } },
	-- (0.1 until 2026-11-23: 0.035 keeps the seconds on a Common to Rare fish, and its tame, within about 6% of what they
	-- were on the economy draft 2's far bigger needs. The rarer ones are shorter than they were, land 1's too: Epics by
	-- up to 12%, Legendaries 19%, Mythics 20%, Secrets 16% to 29%)
	Grow = 0.035,
	GrowMost = 4,
	MaxShare = 0.25, -- twice what the fish needs: 1.19 times the seconds; ten times: 1.78
	MaxMost = 2,
	-- The cap (Hugo, 2026-11-18, task o1: "when hitting 500k oxygen, make sure the claiming is slower and the breathing
	-- tick is consistent ... The higher oxygen should also make the oxygen drain slower by a very marginal amount after
	-- capping out"). READING (the boss's): the meter counts your max Oxygen up to Cap for the ticks (MaxShare's "more"
	-- stops growing there), so from the cap on the breathing tick keeps one steady pace on a fish; past it, more
	-- Oxygen only stretches the seconds on a fish (and so the gap between ticks) by at most PastMost, diminishing:
	-- 1 + PastMost x (1 - Cap / max) (Config.pastCap): +2.5% at 1M, +4.5% at 5M, never +5%. Taming at or past the
	-- cap takes Tame.CapSlow times longer. Your max itself is not capped: what a fish needs (its tag, Strained) is
	-- still against the whole of it.
	-- (500,000 until 2026-11-23: 50 billion sits at the same place on the economy draft 2's needs, about 11 times land
	-- 10's middle Legendary)
	Cap = 50000000000,
	PastMost = 0.05,
	FreeSeconds = 25, -- floating off a fish empties the meter in at most this long (and FreeDrain a second at least)
	-- Mounting a fish too strong for you (it needs more than your max; Hugo, 2026-11-18, task o1: "when hopping on a
	-- dino that doesnt have the right amount of stamina make sure it just instantly breaks off 2/3rds of the stamina
	-- with the same fade out animation"): this share of the Oxygen you land with goes at once, as one piece (told to
	-- the client as a tick, Ride "OxygenTick" ... "Break", so the ring fades it like any other), and what is left
	-- empties in StrainTime. 0: it empties from where it is. (It was RedDrop: a drop to the red zone's line, AngryAt.)
	BreakOff = 2 / 3,
	-- The HUD's big ring holds this much Oxygen; past it each further BarSize is a thin ring round it, the outermost
	-- draining first (Hugo, 2026-11-18, task h1: "will all be handled in the progression setup later"; Kit.RingLook)
	-- (2026-11-19, task o1: past BarSize ONE thin ring round the big one, never more (RingsMost 2, the big ring
	-- counted; Hugo, the same day: "i only want 1 extra oxygen ring"); the meter shared EVENLY between the two, so both
	-- tick at the same pace, and the thin ring empties first, the big ring after: Config.ringsOf. Until then the big
	-- ring and the extra ring emptied together.)
	-- (2026-11-19, task x2: the red part is the last third of the BIG ring only, Config.redLine; the thin ring is
	-- never red. RingsMost above 2 is ignored: one thin ring, ever.)
	BarSize = 2000,
	RingsMost = 2,
	DockRadius = 165, -- staying surfaced this close (flat) to the dock's spawn puts you back on it (grey-box 15: the spawn is 144 behind the lane's start and the gate's corners are 161 away, so this is the hub, the gate and the first 21 studs of water in the middle; it was 60 studs of water on grey-box 9; grey-box 4 had 120, v4 520)
	DockWait = 2.5, -- seconds at the surface first, so diving in leaves time to hop
	-- Studio only: when above 0, everyone's max Oxygen, to try the deeper zones before training exists. Workspace's
	-- "TestMaxOxygen" attribute overrides it live (0 turns it off).
	StudioMax = 0,
}
do -- the tick size switch (Oxygen.TickSize)
	local size = Config.Oxygen.TickSizes[Config.Oxygen.TickSize]
	if size then
		Config.Oxygen.Ticks = size.Ticks
		Config.Oxygen.Tick = size.Tick
	end
end

-- What a fish needs (Hugo, 2026-11-20, task e1; docs/plans/2026-11-20-oxygen-equip-landride.md, E1): ONE whole number
-- for each fish, from what it is, never from where it is. A Clownfish needs the same in land 1 and land 2, a
-- Legendary the same in land 6 and land 10: the land only decides which fish swim there. The number is
--   ceil(OxygenBase[kind] x RarityOxygen[rarity] x SizeOxygen[size] x VariantOxygen[colour] x SpecialOxygen...)
-- rounded once, at the end (Config.requiredOf). It is the number on the fish's tag, what it takes to hold it
-- (Config.strained), what sets its seconds, its tame and its tank coins (Config.secondsOn, tameTime, incomeOf).
-- (Until then: Config.ZoneDrain, one number a land by the land you were IN, times Config.RarityDrain; a fish needed
-- 4 times more each land deeper. Both are gone.)
-- The bases: one per kind, set by hand from the animal (Claude's first numbers, 2026-11-20, from the plan's samples:
-- Clownfish 80, Yellow Tang 90, Seahorse 52, Reef Shark 120, Dunkleosteus 200, Blue Whale 600, Kraken 900). The
-- rest were drafted on a ladder of about 1.5 times a land deeper (the deeper animals are the stronger ones), spread
-- within a land by the animal's bulk, then written down here: change any one freely, nothing works them out again.
-- Since 2026-11-23 (the user: "Yes, as drafted"; docs/design/progression.md, the economy draft 2): about 7.3 times a
-- land, Ride a Dino's climb. Each base is e1's times its land's factor (tools/balance/rad_economy.py); land 1 as it was.
-- No two kinds share a base, and no two kinds' Normal plain fish need the same (checked by
-- tools/studio/oxygen_check.luau). PROVISIONAL until Hugo plays it.
-- stylua: ignore
Config.OxygenBase = {
	-- land 1 (Shallows, where it lives; it needs the same anywhere)
	Pufferfish = 76, -- Common
	Clownfish = 80, -- Common
	SergeantMajor = 82, -- Common
	YellowTang = 90, -- Common
	Cuttlefish = 68, -- Uncommon
	SeaTurtle = 81, -- Uncommon
	Stingray = 83, -- Uncommon
	Seahorse = 52, -- Rare
	ReefShark = 120, -- Epic
	Archelon = 130, -- Legendary
	PearlSerpent = 105, -- Secret
	-- land 2 (Coral Reef, where it lives; it needs the same anywhere)
	Parrotfish = 420, -- Uncommon
	Angelfish = 470, -- Uncommon
	Lionfish = 490, -- Uncommon
	MorayEel = 390, -- Rare
	Octopus = 530, -- Rare
	HumpheadWrasse = 570, -- Epic
	Dunkleosteus = 850, -- Legendary
	CoralDragon = 780, -- Secret
	-- land 3 (Kelp Forest, where it lives; it needs the same anywhere)
	Garibaldi = 1400, -- Uncommon
	SeaLion = 1600, -- Uncommon
	LeopardShark = 1500, -- Rare
	GiantSeaBass = 1700, -- Rare
	StellersSeaCow = 2000, -- Epic
	WhaleShark = 1900, -- Epic
	GreatWhite = 2200, -- Epic
	Dakosaurus = 2100, -- Legendary
	KelpWyrm = 2300, -- Secret
	-- land 4 (Shipwrecks, where it lives; it needs the same anywhere)
	Barracuda = 12000, -- Uncommon
	Sawfish = 13000, -- Rare
	HammerheadShark = 14000, -- Rare
	ElectricRay = 11000, -- Epic
	GoliathGrouper = 15000, -- Epic
	Xiphactinus = 16000, -- Legendary
	GalleonWhale = 20000, -- Secret
	-- land 5 (Open Blue, where it lives; it needs the same anywhere)
	Swordfish = 42000, -- Rare
	Dolphin = 45000, -- Rare
	MantaRay = 41000, -- Epic
	Orca = 50000, -- Epic
	Elasmosaurus = 49000, -- Legendary
	GinsuShark = 52000, -- Legendary
	Helicoprion = 54000, -- Legendary
	BlueWhale = 70000, -- Mythic
	StormSerpent = 46000, -- Secret
	-- land 6 (Twilight, where it lives; it needs the same anywhere)
	Viperfish = 370000, -- Rare
	GiantSquid = 360000, -- Epic
	GoblinShark = 380000, -- Epic
	Liopleurodon = 510000, -- Legendary
	Otodus = 500000, -- Legendary
	Shonisaurus = 520000, -- Legendary
	LanternLeviathan = 450000, -- Mythic
	AuroraJelly = 640000, -- Secret
	-- land 7 (Midnight, where it lives; it needs the same anywhere)
	FrilledShark = 530000, -- Epic
	Anglerfish = 920000, -- Epic
	Basilosaurus = 770000, -- Legendary
	Livyatan = 810000, -- Legendary
	Mosasaurus = 890000, -- Legendary
	Kraken = 880000, -- Mythic
	VoidWhale = 960000, -- Secret
	-- land 8 (Vents, where it lives; it needs the same anywhere)
	SeaScorpion = 3400000, -- Epic
	GiantIsopod = 3900000, -- Epic
	BobbitWorm = 4000000, -- Legendary
	Anomalocaris = 4800000, -- Legendary
	Kronosaurus = 5900000, -- Legendary
	Megalodon = 6800000, -- Legendary
	MoltenMegalodon = 6900000, -- Mythic
	EmberSerpent = 5400000, -- Secret
	-- land 9 (Bone Graveyard, where it lives; it needs the same anywhere)
	WraithEel = 26000000, -- Legendary
	SkullAngler = 40000000, -- Legendary
	GraveTurtle = 43000000, -- Legendary
	GraveRay = 46000000, -- Legendary
	BoneLeviathan = 42000000, -- Mythic
	HalfboneMegalodon = 52000000, -- Mythic
	PhantomWhale = 44000000, -- Secret
	-- land 10 (Underworld, where it lives; it needs the same anywhere)
	CinderRay = 230000000, -- Legendary
	BrimstoneEel = 300000000, -- Legendary
	HellfinShark = 310000000, -- Legendary
	InfernalAngler = 330000000, -- Legendary
	Hellmaw = 340000000, -- Mythic
	AbyssalWatcher = 370000000, -- Mythic
	Ringbearer = 350000000, -- Mythic
	Totality = 380000000, -- Mythic
	TheDevourer = 390000000, -- Secret
	-- lands 11-15, the second dive (NULLROOM m2, 2026-12-06; a DRAFT; off with Config.SecondDive.On): the Underworld's
	-- level, and Config.LandFactor (in Config.requiredOf, by the kind's Home) makes each land need more. The Legendaries
	-- centre on 310M, the Hellfin Shark's, so a land's usual fish needs the Underworld's 4.65B x the land's factor
	-- (a Rare's and an Epic's base are higher than the Legendaries' here: x2.5 and x4.5 against x15). Since w5
	-- (2026-12-07, Hugo: "these fish earn way too much while not costing enough oxygen"; docs/design/progression-2.md,
	-- "Lands 11-15, retuned") the Rares are about 0.72 of their land's usual fish and the Epics about 0.85 (they were
	-- 0.52 and 0.75), so each land's CHEAPEST fish needs more than the land before's usual (1.4 to 2.5 times; it was
	-- 1.05; lands 7 and 8 have 1.4 and 1.3). The Mythics stay about 4 times the usual, as in lands 9 and 10
	-- land 11 (Inside the Beast)
	GutLamprey = 1380000000, -- Rare
	Hallucigenia = 900000000, -- Epic
	HeartbeatRay = 300000000, -- Legendary
	GulletChimaera = 320000000, -- Legendary
	Veilwyrm = 360000000, -- Mythic
	GreatSwallower = 380000000, -- Mythic
	Deepwhale = 390000000, -- Mythic
	-- land 12 (Starfall Trench)
	StarMinnow = 1390000000, -- Rare
	MeteorCrab = 910000000, -- Epic
	NebulaOrthocone = 310000000, -- Legendary
	EclipseManta = 320000000, -- Legendary
	RuneWhale = 350000000, -- Mythic
	ConstellationPlesiosaur = 360000000, -- Mythic
	CometOarfish = 370000000, -- Mythic
	Tidemare = 380000000, -- Mythic
	-- land 13 (Glitch Sea)
	PixelFish = 1360000000, -- Rare
	WireShark = 880000000, -- Epic
	LoadingEel = 930000000, -- Epic
	BufferingRay = 300000000, -- Legendary
	ErrorAngler = 310000000, -- Legendary
	GlitchMosasaur = 315000000, -- Legendary
	WireSerpent = 320000000, -- Legendary
	GlitchMegalodon = 330000000, -- Legendary
	MissingWhale = 380000000, -- Mythic
	-- land 14 (Clockwork Deep)
	WindupMinnow = 1400000000, -- Rare
	BrassHorseshoeCrab = 920000000, -- Epic
	MainspringNautilus = 300000000, -- Legendary
	ShearjawEdestus = 320000000, -- Legendary
	FurnaceLeedsichthys = 370000000, -- Mythic
	Maelstrom = 390000000, -- Mythic
	-- land 15 (The Golden Core)
	GoldFlakeFish = 1340000000, -- Rare
	IngotCowfish = 890000000, -- Epic
	SolarThresher = 310000000, -- Legendary
	SunMola = 360000000, -- Mythic
	MoltenDunkleosteus = 380000000, -- Mythic
	Ruinback = 390000000, -- Mythic
} :: { [string]: number }

-- Times the base, by the fish's rarity (the old RarityDrain's numbers: gentle at the bottom, steep toward the top)
Config.RarityOxygen = {
	Common = 1,
	Uncommon = 1.25,
	Rare = 2.5,
	Epic = 4.5,
	Legendary = 15,
	Mythic = 50,
	Secret = 150,
} :: { [string]: number }

-- Times the base, by the fish's size (Config.SizeOrder; the reference's measured Tiny x0.8, Big x1.2, Giant x1.5)
Config.SizeOxygen = { Tiny = 0.8, Normal = 1, Big = 1.2, Giant = 1.5, Huge = 2, Colossal = 3 } :: { [string]: number }

-- Times the base, by its colour ("" plain)
Config.VariantOxygen = { [""] = 1, Silver = 1.25, Gold = 1.5, Rainbow = 2 } :: { [string]: number }

-- Times what it earns and sells for, by its colour, over what its need already brings ("rarer and pay more ...
-- especially rainbows", the user, 2026-11-24; agreed with the tuning chat): a Rainbow earns 12 times a plain one (2 x 6)
Config.VariantIncome = { [""] = 1, Silver = 1.2, Gold = 2, Rainbow = 6 } :: { [string]: number }

-- Specials that also change what a fish needs: an archetype id (Config.Archetype) -> times. Only ones listed here
-- count; none yet (a Tank stays a longer ride, Archetype.Tank.Drain, never a smaller need).
Config.SpecialOxygen = {} :: { [string]: number }

-- What the grow of a fish's seconds and tame is counted from (Oxygen.Grow, Config.grow): the first fish's need, a
-- Normal plain Clownfish's 80 (it was the Shallows Common's, 80 too).
Config.GrowFrom = 80

----------------------------------------------------------------------------------------------------------------------
-- Training, land effects and taming: the training spot, the little effects on land, and taming a wild fish

-- Training: the smallest thing that lets the progression be played (the tuning chat's proposal, docs/design/
-- progression.md, "Not built yet"). Standing on the training spot in the hub adds to your max Oxygen every second. Kept
-- for the session only: there are no saves yet. The spot is the map's part named TrainSpot when it has one; until then
-- the server makes a stand-in pad beside the dock's spawn (Right and Ahead of it, in studs, the way the spawn faces).
Config.Train = {
	On = 1, -- 0: no training spot
	Rate = 4, -- whole max Oxygen for each whole second on it, when there is no Levels table (below)
	-- (Share, a share of your max Oxygen on top, went 2026-11-20, task e1: Hugo, "each upgrade gives one set whole
	-- number of oxygen, no decimals". Training gives whole numbers only: Config.trainGain.)
	-- The level's Oxygen a second comes in beats this long, each a "+n" pop (the user, 2026-11-25: twice as often, half
	-- the value each; it was 1, then 0.5; and again the same day: "again ... at twice the rate, with half the value"): a second's beats add up to exactly the level's Oxygen. 1 over a whole number.
	Every = 0.25,
	-- Now and then a beat is worth more, with its own show (the user, 2026-11-25: "a random x2 or x4 multiplier that shows
	-- with a different effect around it"): each beat's chance of each, the server's roll. Together they add 14% to what
	-- is trained. Chance 0: never.
	Bonus = { { Mult = 4, Chance = 0.02 }, { Mult = 2, Chance = 0.08 } },
	Radius = 10, -- studs from the spot's middle that count as on it
	Right = 70, -- the stand-in pad: this far to the right of the dock's spawn,
	Ahead = 24, -- and this far toward the water
	-- The trainer's 12 levels (Hugo, 2026-11-19, task sh1: the seahorse draft m1, built; docs/design/trainer.md).
	-- Each plot's seahorse shows its owner's level (the player's TrainerLevel, 1 to 12, the server's), and riding it
	-- gives that level's Oxygen a second in place of Rate. Name: the level's seahorse (the model's NAMES).
	-- The slower pacing (2026-12-01, NULLROOM retune; ~/Documents/RideAFish/Progression Proposal/slower-pacing.md;
	-- tools/balance/pacing_sim.py): a free player reaches the Underworld in about 5 h of play, not 2.5 h. Levels 10 to
	-- 12 are the endgame, bought after the Underworld (about 7 h, 10 h and 14 h). CoinFallback preserves the
	-- existing Robux product's coin payout when a receipt arrives at the cap. Fixed whole numbers only (no
	-- share of max, no decimals): the Oxygen of a whole second seated (given in beats: Every). Price is in coins.
	Levels = {
		{ Name = "Toy", Oxygen = 24, Price = 0 },
		{ Name = "Painted", Oxygen = 100, Price = 15000 },
		{ Name = "Saddled", Oxygen = 330, Price = 250000 },
		{ Name = "Racer", Oxygen = 1400, Price = 4000000 },
		{ Name = "Iron", Oxygen = 10000, Price = 80000000 },
		{ Name = "Spiked", Oxygen = 45000, Price = 1800000000, CoinFallback = 2500000000 },
		{ Name = "Knight", Oxygen = 120000, Price = 8000000000, CoinFallback = 75000000000 },
		{ Name = "Royal", Oxygen = 240000, Price = 45000000000, CoinFallback = 3000000000000 },
		{ Name = "Golden", Oxygen = 600000, Price = 250000000000, CoinFallback = 60000000000000 },
		{ Name = "Abyssal", Oxygen = 700000, Price = 12000000000000, CoinFallback = 1200000000000000 },
		{ Name = "Starfire", Oxygen = 1000000, Price = 40000000000000, CoinFallback = 25000000000000000 },
		{ Name = "Prismatic", Oxygen = 1600000, Price = 80000000000000, CoinFallback = 500000000000000000 },
	} :: { { Name: string, Oxygen: number, Price: number, CoinFallback: number? } },
	Free = 0, -- 1: every level costs nothing (it was 1 from 2026-11-18, Hugo: "let upgrades be free for now"; 0 since 2026-11-23, the user: "Yes, charge")
	UpgradeNear = 14, -- studs from the coil's axis (flat) inside which the owner can upgrade (a click on the sign)
	SignNear = 12, -- or studs from the upgrade sign's board (flat): standing in front of it to click it (task e2)
	UpAgain = 0.5, -- seconds after an upgrade ask in which another ask is ignored (a double click buys one level)
	-- The next level's price in Robux, shown on the upgrade sign beside the cash price (task s2, after Ride a Dino's
	-- "Upgrade Machine" sign). Index = the level bought; 0 or missing = no Robux block on the sign. Since 2026-11-29
	-- (paid-upgrade) each level is its own developer product, Shared/Products' Upgrades.Seahorse, staged at exactly these
	-- prices (tools/robux/upgrade_test.luau checks they agree); a level whose product has no Id yet says SOON when pressed.
	Robux = { 0, 25, 39, 49, 79, 99, 149, 199, 249, 349, 499, 799 } :: { number },
	-- The upgrade sign: a board on a post beside each plot's seahorse (TrainService puts the parts there when the map
	-- has none; tools/map/hub_kit.py builds the same, its numbers copied from here; Client.UI.UpgradeSign writes on it).
	-- Studs, in the trainer pad's own frame: Side along the plot's front (minus: toward the collect pad), Ahead toward
	-- the hub, from the coil's axis.
	Sign = {
		Side = -12,
		Ahead = 4,
		Wide = 10.8, -- the board (540 by 324 of the layout's pixels at PixelsPerStud: its title about 1.1 studs tall)
		High = 6.48,
		Foot = 2.4, -- the board's underside over the floor
		Post = 0.9, -- the post's thickness
		Thick = 0.5, -- the board's
		PixelsPerStud = 50, -- the layout is 540 by 324 of these pixels: fewer a stud, bigger letters (Wide and High with it)
		Far = 420, -- studs: not drawn past this (the stations' names' own, so no board in the hub is ever a blank one)
	},
}

-- The little effects on land (Hugo, 2026-11-20, task v1; Controllers/GroundFxController), on every machine for every
-- player near the camera, local parts only (nothing replicates, nothing uploaded):
-- the hop off the seahorse trainer: a puff of bubbles and sparkles from the seat and a boing of the spring;
-- a landing on the ground (a jump, the seahorse, a fish): a flat cartoon ring that runs out and fades, with a few
-- round puffs, all sized by the drop. Not under the sea, not on the trainer, not after a small step down.
Config.GroundFx = {
	On = 1, -- 0: neither effect
	-- the hop off
	OffBubbles = 7, -- round bubbles from the seat
	OffSparkles = 6, -- sparkles with them
	OffTime = 0.45, -- seconds the puff lasts
	OffReach = 2.6, -- studs the bubbles fly out
	OffBoing = 1.3, -- the spring's give as the rider leaves, in RideStyles.Trainer.Bounce (it was 0.6)
	-- the landing
	MinDrop = 3.5, -- studs fallen (from the highest point) below which a landing makes nothing (a curb, a stair)
	FullDrop = 18, -- studs at which the ring is its biggest
	Radius = 3.2, -- studs the ring runs out to after the smallest drop that counts
	RadiusMax = 7.5, -- and after FullDrop or more
	Width = 0.55, -- studs: the ring's band
	Edge = 0.18, -- studs: its dark outline each side
	Time = 0.38, -- seconds the ring lasts
	Puffs = 4, -- round dust puffs (more after a big drop: up to twice)
	PuffSize = 1.1, -- studs across at their biggest, after the smallest drop (1.8 x after FullDrop)
	Range = 220, -- studs from the camera: landings further off are not watched
}

-- Taming (the dive, decided 2026-11-09: stay on a wild fish long enough and it is yours). Riding a fish you can hold
-- fills its tame; full, it joins what you carry on this dive, and at the dock the dive's catch is added to what you
-- own. Kept for the session only: there are no saves, no tank and no income yet. A fish too strong for you
-- (Oxygen.StrainTime) is never tamed.
Config.Tame = {
	On = 1, -- 0: no taming (the HUD's tame ring, banner and slots stay hidden)
	-- seconds on a fish to make it yours. The tuning chat's proposal (docs/design/progression.md): the 2 seconds the
	-- game already calls enough (Oxygen.KeepUp), so the number on a fish's tag is exactly the Oxygen that tames it.
	Time = 2,
	-- (Hugo, 2026-11-18: "make sure fishes need longer to be captured as well, the higher stamina ones should have a
	-- longer time since you ride on them for longer"): Time is for a Shallows Common; a fish that needs more takes
	-- longer, by the same grow as the seconds on it (Oxygen.Grow, GrowMost: Config.tameTime). So a player with
	-- exactly what a fish needs still just tames it, at any depth.
	Grow = 1, -- 1: by Oxygen's grow; 0: Time for every fish
	-- (Hugo, 2026-11-18, task o1: "when hitting 500k oxygen, make sure the claiming is slower"): a rider whose max
	-- Oxygen is at or past Oxygen.Cap tames this many times slower (Claude's number; with RideTime 2.5 a fish held at
	-- its need still lasts 5 / 3 of the tame)
	CapSlow = 1.5,
	-- the most fish carried at once (the user, 2026-11-24: "the inventory should harbor up to 100 fish. It shouldn't be
	-- capped at just the inventory bar"; it was the bar's seven); a tame past that is not kept. The bar shows the best
	-- of them (Config.finer, UI.Slots)
	Carry = 100,
	CloseFrom = 0.7, -- leaving a fish this far tamed says "SO CLOSE!" with how far (2026-11-24; 1: never)
}

----------------------------------------------------------------------------------------------------------------------
-- The aquarium and plot: the player's tank, its income and selling, plot upgrades, and riding in the tank

-- The aquarium (the user, 2026-11-16: "catches are for depositing in your aquarium, in which they then earn money").
-- AquariumService; docs/design/aquarium.md. Every number here is Claude's first go.
-- Since 2026-11-22 (Hugo, task b1): the tank is the player's whole inventory and has NO limit; a fish is put in
-- (deposited) and taken out again through the tank's popup, and any fish, in the tank or in the hands, can be sold.
-- Depositing is not equipping: only EQUIPPED fish earn and swim in the tank, and how many may be equipped is Earning
-- plus what the plot's stage adds (Config.PlotUpgrades, Config.earningOf): nothing else changes it.
Config.Aquarium = {
	On = 1, -- 0: no aquariums: a catch is only counted at the dock, as before
	Earning = 7, -- how many of a tank's fish may be equipped (earn) on a plot not yet upgraded (the reference's pen: 7)
	-- WARNING once saving is on: a saved tank holding more than a Hold above 0 is not given back at all
	-- (AquariumService.restore refuses rather than let fish go) and SaveService then sends that player off on every
	-- join. Raise it freely; lower it, or set it from 0, only with a plan for the tanks already saved.
	Hold = 0, -- the most fish a tank keeps, the poorest stored ones let go past it; 0: no limit (Hugo: unlimited)
	AutoEquip = 1, -- 1: a fish put in takes a free earning place by itself; 0: it is always stored until equipped by hand
	-- What a fish sells for: this many seconds of what it would earn (Config.sellOf), at least 1 coin. PROPOSED (b1):
	-- a Normal plain Clownfish 120 coins, a Normal plain Kraken 67,500.
	SellSeconds = 120,
	-- What a fish earns: coins a second for each Oxygen that fish needs (Config.requiredOf: its kind, rarity, size and
	-- colour, never its land), with nothing more for size on top (task e1, the plan's option C default; the colour's own
	-- 1.5 / 3 / 10 went then, and 1.2 / 2 / 6 came in 2026-11-24: Config.VariantIncome). A Normal plain
	-- Clownfish needs 80: 2 coins a second, the reference's first dino. PROVISIONAL.
	PerRequired = 0.025,
	Every = 1, -- seconds between payments
	HomeAtTank = 1, -- 1: a player carrying fish wakes on the dock in front of their own tank; 0: at the dock's spawn
	-- the earning fish, shown swimming in the tank: how many at most (every equipped one of a fully upgraded plot:
	-- 7 + 5 x 2), and how long each is shown (a share of its own length, between two lengths). Since task b4 (Hugo,
	-- 2026-11-22: "fishes are too small in the tank, make sure they retain their original size even if they clip
	-- through") a tank's fish is its real size, its kind's BaseScale and its rolled size in, as in the sea: a big
	-- one goes through the glass. (It was 0.7 of its length, between 7 and 28 studs.)
	Show = 17,
	ShowShare = 1,
	ShowLeast = 0,
	ShowMost = 1000,
	SwimPace = 5, -- studs a second round its lap
	SeeFrom = 450, -- a client moves a tank's fish only when its camera is this near
}

-- Plot upgrades (Hugo, 2026-11-22, task b1): a second sign, in the seahorse sign's own style (UI.UpgradeSign), stands
-- in front of the far-left end of each tank's front and sells the plot's stages. A plot starts at stage 0; each stage
-- bought makes the tank Taller studs taller and lets Slots more fish be equipped (earn) at once. The inventory itself
-- has no limit at any stage. AquariumService decides and charges (Action "Plot", "Up"); the player's "PlotStage"
-- attribute is the stage. For the session only: no saves yet.
-- The prices are coins, the reference's pen upgrades (the economy draft 2; the user, 2026-11-23: "Yes, as drafted").
Config.PlotUpgrades = {
	On = 1, -- 0: no plot upgrades, no sign
	Slots = 2, -- more fish equipped at once, for each stage
	Taller = 12, -- studs the tank's water and posts rise, for each stage (the water is 14 high at stage 0 and 74 at stage 5)
	Grow = 0.6, -- seconds the tank takes to grow when a stage is bought
	Stages = {
		{ Price = 1000000 }, -- stage 1: 9 equipped
		{ Price = 30000000 }, -- 2: 11
		{ Price = 1000000000 }, -- 3: 13
		{ Price = 30000000000 }, -- 4: 15
		{ Price = 300000000000, CoinFallback = 1000000000000 }, -- 5: 17
	} :: { { Price: number, CoinFallback: number? } },
	Free = 0, -- 1: every stage costs nothing (for trying it; the price is still shown)
	-- The stage's price in Robux, shown on the sign beside the cash price exactly as the seahorse's sign shows its
	-- own (Train.Robux). Index = the stage bought; 0 or missing = no Robux block on the sign. Each stage is its own
	-- developer product (Products' Upgrades.Plot, at these prices; paid-upgrade, 2026-11-29).
	Robux = { 29, 59, 99, 199, 399 } :: { number },
	SignNear = 14, -- studs from the sign's board (flat) inside which its owner can buy (a click on the cash block)
	UpAgain = 0.5, -- seconds after an ask in which another is ignored (a double click buys one stage)
	-- The sign: the seahorse sign's board and post (Train.Sign's sizes), standing in front of the far-left end of the
	-- tank's front as you face the tank. AquariumService puts the parts PlotBoard and PlotPost there when the map has
	-- none. Inset: the board's left edge in from the tank's left corner; Ahead: its face in front of the tank's front.
	Sign = {
		Inset = 0.6,
		Ahead = 7,
		Wide = 10.8,
		High = 6.48,
		Foot = 2.4,
		Post = 0.9,
		Thick = 0.5,
		PixelsPerStud = 50,
		Far = 420,
	},
}

-- What a phone or tablet is spared (PhoneController, UI/Portrait, RideController)
Config.Phone = {
	On = 1, -- 0: a phone draws what a PC does
	Shadows = 0, -- 1: the sun's shadows stay on
	Effects = 0, -- 1: the glow, the sun's rays and the blur stay on
	Outline = 4, -- black copies that make a fish picture's outline (a PC: 8; each is the fish drawn again)
	HopLook = 1, -- 1: dragging the thumb that pressed HOP turns the camera too
	AnimFar = 260, -- a wild fish is moved (its joints) only within this many studs of the camera (a PC: 450)
	AnimNear = 90, -- and every second frame past this, every third past twice this (a PC: 150)
	TankSee = 160, -- a tank's fish swim (their joints) only within this many studs (a PC: Aquarium.SeeFrom)
	Sparkles = 0.5, -- a Gold, Silver or Rainbow fish's sparkles come at this share of their rate (1: as on a PC)
	Wakes = 0, -- 1: the wild fish's white streaks (Config.Wake) stay on; 0: off on a phone (2026-12-01, the lag hunt: one camera-facing trail a fish)
	-- The phone layout being tried (2026-12-02, the user: overlaps, pieces too large, pieces under Roblox's own;
	-- docs/design/phone-layout.md, UI.Kit.phoneLayout). 0: as before. 1: smaller. 2: clear of Roblox's buttons. 3: both
	Layout = 0,
	HudMin = 0.8, -- smaller: the HUD's scale on a phone may go down to this (as before: never under 1)
	TagSize = 0.85, -- smaller: the fish's tags drawn at this share of the HUD's scale
	WindowSize = 0.85, -- smaller: the dock's windows at this share of their phone size (not with clear too: keeping clear already shrinks them)
	TopBar = 58, -- clear: Roblox's top bar, when GuiService doesn't say (points)
	HopClear = 114, -- clear: a tag keeps out of the bottom right corner this many HUD points in from the safe area's edges (HOP's reach, 106 x 110, and a gap)
}

-- Performance fixes that must not change the look (NULLROOM perf mission o1, 2026-12-05; docs/perf/benchmark-after.md).
-- Each is a switch: 0 puts back exactly what was there before. Read live, so the perf bench can turn them off one at a
-- time (tools/perf/bench.luau, "cfg:Perf.TankCull=0").
Config.Perf = {
	-- the tanks' fish are put on their lap in the same step as their joints are turned (TankRideController, before
	-- the physics step) instead of in a second loop after it (AquariumController): each fish is moved once a frame
	TankOnePass = 1,
	-- and all their Roots in one workspace:BulkMoveTo
	TankBulk = 1,
	-- a tank's fish whose whole lap is out of the camera's view (its sides widened by CullMargin degrees) is neither
	-- placed nor turned. Its place is worked out from the clock (Lib.TankLap), so nothing is lost; and before every
	-- frame is drawn, one that has come into the real view since is placed at once (no fish is ever drawn stale)
	TankCull = 1,
	CullMargin = 20,
	-- (perf round 2, docs/perf/round2.md) a tank's fish is not moved round its lap by its anchored Root: the Root stays
	-- where it is and the lap goes into the one Motor6D off the Root (its Transform), so the engine moves no anchored
	-- part. Every reader of where a tank fish is asks Lib.TankLap.placeOf. Needs TankOnePass; 0 = round 1 exactly.
	-- Measured: the heavy bench's CPU -10 % (physics step 10 -> 6 ms, 50 -> 59 fps) with the tanks in view, no
	-- visible change in a frozen A/B
	TankRootStill = 1,
	-- (perf round 3, task s2, docs/perf/round3.md "Tank fish and sparkles: the options") Levers that DO change the look,
	-- options for Hugo to pick from: every one 0 = today, none chosen. On this machine only (Lib.TankThin); the server,
	-- the money and the server's laps are untouched.
	-- A1: a tank's fish is at most this many studs long (shrunk on our own copy; its lap and pace as today). 0: real size
	TankFit = 0,
	-- A2: a tank shows at most this many of its fish at once, the rest taken out of the world here; every TankSwap
	-- seconds one fades out and one not shown fades in (TankFade seconds), so all are seen in turn. 0: all of them
	TankCap = 0,
	TankSwap = 6,
	TankFade = 0.5,
	-- A3: a tank further than TankThinFrom studs from the camera shows only this many fish (its biggest, in turn as
	-- in A2); our own tank never. 0: all of them
	TankThin = 0,
	TankThinFrom = 100,
	-- B1: no tank fish's Gold or Rainbow sparkles come faster than this many a second (Variants: 8 to 24). 0: as made
	TankSparkleEach = 0,
	-- B2: a tank's sparkles together at most this many a second, shared evenly by its fish shown. 0: no limit
	TankSparkleTank = 0,
	-- B3: only this many fish in each tank sparkle, its biggest. 0: all of them
	TankSparkleTop = 0,
}

-- Streaming (perf round 3, docs/perf/round3.md). The place switch is Workspace.StreamingEnabled itself (only Studio can
-- set it): tools/perf/stream_map.luau apply | undo sets it with the radii and groups the lane for its stand-ins. These
-- numbers do nothing in a place that doesn't stream.
Config.Streaming = {
	-- the server asks for the map ahead of whoever moves fast (riding, the hop, the dive, a sub): where they will be
	-- this many seconds on, every AheadEvery seconds, while they go at least AheadFrom studs a second
	Ahead = 1,
	AheadEvery = 0.5,
	AheadLead = 2.5,
	AheadFrom = 40,
	AheadWait = 4, -- the longest one ask may take, seconds (RequestStreamAroundAsync's timeout)
	-- the creatures (wild, ridden, tank, seahorses) arrive whole on a machine, never a part at a time (Model Atomic)
	Whole = 1,
	-- a player's machine waits this long at most for the dock (a Persistent model, it comes just after joining) before
	-- its controllers start
	DockWait = 20,
}

-- The boost a pack starts for the whole server (PackService; docs/design/starter-packs.md)
Config.Boost = {
	On = 1, -- 0: a running boost multiplies nothing
	Oxygen = 2, -- what the seahorse trains, times this
	Cash = 2, -- what the tank earns each tick, times this
	Most = 21600, -- seconds: however many are bought, it ends at most this long from now
}

-- Robux upgrades (paid-upgrade, 2026-11-29): the purple block on the seahorse and tank signs buys the next level or
-- stage (Products.Upgrades; PurchaseService). While its prompt is open the same sign's cash block is refused, so a
-- cash upgrade can't slip in before the receipt; a receipt always gives one level up from where the player is then
-- (at the top: the cash price of the level it was bought for, as coins).
Config.PaidUpgrade = {
	Hold = 300, -- seconds a Robux upgrade prompt holds back that sign's cash upgrade; a later receipt is still honoured
}

-- The Great White pack in front of the player (the user, 2026-11-25: "put it to the top. also put an icon in the top right
-- ... that links to this starter pack")
Config.Packs = {
	Card = 1, -- 1: a pack with a fish is the Shop's big card (UI/ShopScreen); 0: a wide card like the others
	Icon = 1, -- 1: its icon at the top right at the dock until it is bought (UI/PackIcon); 0: none
	-- 1: the icon steps 200 px left, out of Roblox's player list's way, while 2+ players are in the server (not on touch);
	-- 0: it stays in its corner (the user, 2026-12-02: it "shifts over towards the middle while they're playing or at
	-- the start for no reason": each join or leave across 1 player, and each switch between touch and mouse, moved it)
	IconDodge = 0,
}

-- Offline rewards (Hugo, 2026-11-25; NULLROOM task o1; docs/design/offline-rewards.md): what the tank earns while its
-- player is away, theirs to claim at the next join (OfflineService; UI/OfflinePanel). Every DRAFT number is for the
-- tuning chat. It pays nothing while saving is off (Lib/SaveParts): nothing then says when they left.
Config.Offline = {
	On = 1, -- 0: nothing is paid for being away and no window shows (what is owed already is kept)
	Least = 300, -- DRAFT. away at least this long, seconds, else nothing
	Share = 0.5, -- DRAFT. of what the tank's equipped fish earned a second on leaving (1: as if they had stayed)
	Most = 28800, -- DRAFT. and at most this long is paid for, seconds (8 h)
	AskGap = 0.3, -- the least seconds between two asks from one player; a faster one is dropped
	Hold = 120, -- Claim x3: what is owed is held this long for Roblox's prompt to be answered, seconds,
	HoldJoin = 60, -- and this long after a join, when it was held as they left
	Settle = 0.8, -- on the dock this long with nothing else on the screen before the window shows by itself, seconds
}

-- What an absence pays, in whole coins, and the seconds it is paid for: 0, 0 when it is too short, runs backwards, or
-- comes to less than a coin
function Config.offlinePay(rate: number, away: number): (number, number)
	local o = Config.Offline
	if o.On == 0 or away ~= away or rate ~= rate or away < o.Least or rate <= 0 or rate == math.huge then
		return 0, 0
	end
	local secs = math.clamp(math.floor(away), 0, o.Most)
	local coins = math.floor(rate * secs * math.max(o.Share, 0) + 1e-6)
	if coins < 1 or coins == math.huge then
		return 0, 0
	end
	return coins, secs
end

-- Riding a fish in your own tank (Hugo, 2026-11-20, task k1: "make fishes in the tank rideable (in the tank)"):
-- practice, nothing at stake. No Oxygen, no fail, no taming, no catch: you stay on the dock as far as the game is
-- concerned. Only the tank's owner rides its fish. The rider's machine moves the fish (TankRideController); the
-- server pulls it back if the rider is ever further out of the water than Slack (TankRideService).
-- Since task b4 (Hugo, 2026-11-22: "make player be able to swim on the fish in the aquarium without oxygen limit
-- while being in full control. This should be done by holding E for a little second while looking at desired
-- fish"): look at a fish in your tank and hold E for Hold seconds (a ring fills on it) to get on; E again gets off.
-- Full control: W swims forward, S backs, nothing held floats on the spot; A and D turn (the view with you) and the
-- fish follows the way the camera looks, up and down too. The fish keeps its real size, so it is the RIDER who is
-- kept inside the water: a big fish goes through the glass, the sand and the surface. The tank's fish, ridden or
-- not, swim with the sea's own keyed swim.
Config.TankRide = {
	On = 1, -- 0: tank fish can't be ridden
	Direct = 1, -- 1: E on a tank fish brings it to the player, equipped and ridden on land; 0: ridden inside the tank
	Hold = 0.5, -- seconds E is held on the fish looked at to get on
	Aim = 3, -- studs: how near the look (the mouse, or the middle of the screen) must pass a fish's body to pick it
	Reach = 44, -- studs from the tank's water within which its fish can be picked (the server: 48)
	Speed = 16, -- studs a second, forward (W, or the stick)
	Back = 0.5, -- backing (S): this share of Speed
	Ease = 5, -- how quickly it comes up to speed and stops (a higher number: sooner)
	Turn = 110, -- degrees a second A and D turn
	Follow = 4, -- how quickly the fish comes round to the way the camera looks
	Level = 14, -- degrees: the camera's usual look down counts as level (Roblox's camera looks down a little)
	Climb = 40, -- the steepest it climbs or dives, degrees
	Margin = 1.5, -- studs kept between the rider's seat and the glass, the sand and the surface
	Slack = 6, -- studs past that before the server pulls the fish back
	View = 1.1, -- the camera stays at least this share of the fish's length away (so it is outside a giant),
	ViewMost = 90, -- but never further than this (studs)
	Bob = 0.3, -- studs the fish rises and sinks while it floats on the spot (none at full speed)
	Swim = 1, -- 1: the tank's fish swim with the sea's keyed swim (their joints move); 0: stiff, as before b4
	-- Riding out through the gate (the user, 2026-11-23: "you should be able to ride a fish out of your tank as if you
	-- took it out"; docs/design/equip.md, "Riding out of the tank"): pushed against the water's front face in the
	-- gate's span, outward, for OutHold seconds, the fish is taken out of the tank into the hands, made the ride fish
	-- and ridden on land from just outside the gate. WRITTEN, NOT PLAYED: 0 in the file until it has been.
	Out = 0, -- 1: riding out is on; 0: the client never asks and the server refuses (nothing else changes)
	OutHold = 0.6, -- seconds the push against the gate must last (a bump does nothing)
	OutGate = 6, -- studs either side of the gate's middle, along the front, that count as the gate (it is 12 wide)
	OutPush = 0.5, -- the share of Speed the fish must be swimming outward to count as pushing
	OutAgain = 1, -- seconds after an ask before the client may ask again (a refused or lost ask)
}

----------------------------------------------------------------------------------------------------------------------
-- Angry mode: the ridden fish's red pulse and slow-down near the end of the meter

-- Angry mode (Hugo, 2026-11-12: "make the fishes pulse red and go into angry mode ... different fishes should have
-- different slowdowns ... when the bar turns red"; the reference's T-rex starts jumping and its bison rocks back and
-- forth: each animal shows in its own way that it wants you off). While you ride with the meter in its red part
-- (Oxygen.AngryAt), or on a fish too strong for you from the touch, the fish under you is angry: it pulses red, for
-- everyone, faster as the Oxygen runs out, and it slows in its body type's own way (Shared/AngryStyles: the shapes
-- and their numbers). The server decides it (RideService: the fish's "Angry" and "AngryStyle" attributes); the
-- slow-down is the ridden speed's own curve (RideController), like the landing's. Steering is untouched and a hop
-- off always works. No authored animation: where a style wants motion it is a sine on the fish's nose, turn and
-- roll (Motion), a stand-in until the partner's animations take its place (they can read "AngryStyle").
Config.Angry = {
	On = 1, -- 0: no angry mode (the ring still turns red at Oxygen.AngryAt)
	-- A fish you have tamed on this dive: 1, it gets angry like any other (taming doesn't change the riding: the
	-- user, 2026-11-10; and it still throws you off at zero); 0, a fish that is yours stays calm.
	Tamed = 1,
	EaseIn = 0.5, -- seconds the slow-down takes to come in,
	EaseOut = 0.4, -- and to go if the Oxygen comes back while you ride
	Floor = 0.3, -- no style, rarity or heat ever slows a fish under this share of its speed: it never stops
	-- How much of a style's slow-down there is where the meter turns red; it is whole when the meter is empty.
	HeatFrom = 0.75,
	GiantLength = 68, -- (40 until the kinds grew, 2026-11-13: the same kinds but for two Secrets) a fish at least this long (studs) is a giant: the slow heavy fade, whatever its body type
	-- The stand-in motion: 1, each style's small rock, nod or wag (a sine, on the fish's turn spring); 0, none (for
	-- when authored animations play instead); between, that share of it.
	Motion = 1,
	-- The red pulse (a Highlight over the whole fish, so its own colours, a Gold's and a Rainbow's are never touched)
	PulseSlow = 1.2, -- pulses a second where the meter turns red,
	PulseFast = 4, -- and when it is empty (and on a fish too strong)
	PulseLow = 0.12, -- how red it is between pulses, 0 to 1,
	PulseHigh = 0.62, -- and at a pulse's top
	PulseEdge = 0.5, -- the red line round it at a pulse's top, 0 to 1 (0: no line)
	PulseFade = 0.3, -- seconds the red takes to come and go
	Colour = rgb(255, 38, 38),
	Tag = "AngryFish", -- the CollectionService tag an angry fish carries (how the clients find it)
	-- Studio only, for judging the styles with the sandbox's endless air on: above 0, every fish you ride is angry,
	-- as if the meter were this far through its red part (0.01: just turned red; 1: empty).
	Test = 0,
}

-- A rarer fish slows harder: its style's loss of speed is times this (never under Angry.Floor)
Config.AngryTier = {
	Common = 1,
	Uncommon = 1.04,
	Rare = 1.08,
	Epic = 1.12,
	Legendary = 1.18,
	Mythic = 1.24,
	Secret = 1.3,
}

----------------------------------------------------------------------------------------------------------------------
-- On foot and land riding: the hub on foot, holding and equipping a fish, and each body type's motion on land

-- On foot in the hub. The reference's players run at about 28 studs a second there (one measurement off its frames, good
-- to about a fifth; Roblox's own speed is 16), which is why its walk to the start is short. The user, 2026-11-10: match it.
Config.Dock = {
	WalkSpeed = 28,
}

-- Holding a fish over your head in the hub (Hugo, 2026-11-20: "make the player be able to hold fishes over the head,
-- when in the hub and only fish that are currently in inventory"; docs/design/holding.md). A click on a caught slot
-- away from the tank holds that fish up like a trophy, both arms up, the fish lying across the top of the head; the
-- same slot again, or an empty one, puts it away. The server checks it (AquariumService, Action "Hold") and builds
-- the fish; every client poses the arms (HoldController).
Config.Hold = {
	On = 1, -- 0: no holding
	-- the fish's length over the head: a share of its own length, kept between two lengths (a Tiny still shows, a
	-- whale is still carryable)
	Share = 0.3,
	Least = 3.5,
	Most = 8,
	Above = 0.1, -- studs between the top of the head (its hats and hair: what sits on the head) and the fish's belly
	HatMost = 2.5, -- a hat counts only this far above the head itself, so a tall hat doesn't lift the fish away
	Turn = 90, -- degrees about the up axis: 90 lies it across the shoulders, head to the player's right
	-- the arms (degrees, in the body's own directions): the shoulders lift the arm up past the head and out to the
	-- side, the elbows bend the forearms in so the hands meet under the fish
	Lift = 175,
	Out = 12,
	Elbow = 5,
	Blend = 10, -- how quickly the arms go up and come down (higher is quicker)
}

-- The ride fish (task e3, Hugo 2026-11-20: "1 should be first inventory slot while q should be a completely seperate
-- slot"; docs/design/equip.md). A number key (1 to 9) or a slot click holds that fish over the head; Q then equips it:
-- it goes into the slot at the far left of the row, the player rides it on land in the hub, and it is the fish they
-- ride after a dive in or the sub. Two separate presses, never a chord. RideService decides (Action "RideEquip",
-- "RideMount", "RideUnequip"), the client is EquipController and UI.Slots.
Config.Equip = {
	On = 1, -- 0: no Q, no equipped slot (the sub's tank fish is still ridden)
	LandSpeed = 32, -- the hub's walk speed while riding the equipped fish on land (studs a second; on foot: Dock.WalkSpeed)
	-- the land fish's length at most (studs; 0: its own size, the plan's default: a Colossal whale is huge in the hub)
	LandMost = 0,
	Again = 0.15, -- seconds between two asks the server takes from one player
	-- the server's check of the pace on the land fish (grade issue 7): every CheckEvery seconds the ground covered may
	-- be LandSpeed x PaceRoom a second plus PaceSlack studs; more, and the rider is put back where they last stood
	CheckEvery = 1,
	PaceRoom = 1.5,
	PaceSlack = 12,
	-- the camera on a big land fish (grade issue 8, EquipController): no closer than this x the fish's largest side,
	-- and that never more than CameraMost studs
	CameraFrom = 0.9,
	CameraMost = 250,
	-- a rider this high on the ride fish (the humanoid's HipHeight, studs) goes through the lip's gate: its beam (54 to 69
	-- over the floor) stopped a Colossal Blue Whale's rider short of the lip (Lib/RiderGate); 0: it stops them, as before
	GateFrom = 48,
}

-- Riding the equipped fish on land (task e4, docs/design/land-motion.md): each body type moves in its own way, all of it
-- seen only, on the creature's own joints (AnimController). The humanoid walks; the fish's Root never moves with it.
-- A cycle is one stride; its parts are timed in fractions of a cycle (Phase, Lag: 0.25 is a quarter of a stride
-- later). Sizes are for a 14-stud animal and grow with its length (Heavy); angles are degrees.
Config.LandRide = {
	On = 1, -- 0: the land fish is held still (and the rider sits as E3 left it)
	Blend = 6, -- how quickly the motion comes and goes as the walk starts and stops (higher: quicker)
	Full = 0.35, -- the whole motion from this share of the land speed up (Equip.LandSpeed)
	Least = 0.4, -- the stride's pace at a crawl, as a share of its pace at full speed
	Heavy = 0.85, -- hops and heaves grow with length / 14 to this power (a giant moves more studs, not as many times)
	BigCalm = 0.6, -- a giant's angles at most this share (eased from 25 to 90 studs long): weight, not a scaled flop
	SlowMost = 0.3, -- a giant's stride at least this share of a small one's
	Keep = 1, -- a roll or a pitch lifts the body by what its low edge would sink (0: it may dip into the floor)
	Idle = 0.06, -- at rest: a breath, studs up and down (x size)
	IdleRate = 0.35, -- breaths a second
	IdleFin = 6, -- and the fins and limbs stirring, degrees
	TurnRoll = 0.12, -- leaning into a turn, degrees of roll for each degree a second of turning
	TurnRollMax = 10, -- at most
	-- The floor under it (grade issue 7, AnimController's groundFit): tilted to the floor's slope from nose to tail, at
	-- most GroundTilt degrees; lifted when its nose, middle or tail would sink into a step, at most GroundLift x its
	-- height; eased (GroundBlend, higher: quicker); the floor looked at every GroundEvery seconds. 0, 0: no fitting
	GroundTilt = 18,
	GroundLift = 0.6,
	GroundBlend = 8,
	GroundEvery = 0.1,
	TurnLead = 0.05, -- the head chain leads into a turn by this, the tail chain trails
	-- The body types. Every field not given is the Base one. Body: Hop (studs, an arc each hop, HopPer a stride,
	-- HopPhase), Heave (a smooth rise on the hop's rhythm), Pitch (nose up, on the hop's rhythm, PitchPhase), Roll,
	-- Yaw (once a stride), Surge (a lunge forward, SurgePer a stride). The spine: Tail (yaw of the whole tail chain
	-- together; TailWave: waves along it, TailGrow: 1 more at the tip, 0 even), TailLift (+ up, on the hop's rhythm),
	-- Head and HeadNod (the head chain, or the body when the head is the first part). Limbs (side fins, flippers,
	-- wings, legs): Limb (sweep, + tip forward), LimbLift (+ up), LimbPress (held down against the floor), LimbPer a
	-- stride, LiftLag (lift after sweep), LimbDown (how much of the down-stroke goes below rest), SideLag (left after
	-- right: 0.5 alternate, 0 together), RearLag (back after front), WaveLag (by place along the body, a crawler's leg
	-- wave), SegLag and SegShare (each segment further out later and this much of the one before). Arms (tentacles, a
	-- jelly's skirt and arms): Arm (open/close, + out and up), ArmSpread (held open), ArmLag (between arms), ArmSeg,
	-- ArmShare, ArmDown (as LimbDown). Jaw (opens on the hop's rhythm), Other (dorsal fins, crests: a lagging nod).
	-- NoLimbs: the roll and yaw times this on a rig without the limbs it wants.
	Base = {
		Rate = 1, -- strides a second at full speed, for a 14-stud animal
		Slow = 0.5, -- longer animals stride slower: x (14 / length) ^ Slow
		Hop = 0,
		HopPer = 1,
		HopPhase = 0,
		Heave = 0,
		Pitch = 0,
		PitchPhase = 0,
		Roll = 0,
		RollPhase = 0,
		Yaw = 0,
		YawPhase = 0,
		Surge = 0,
		SurgePer = 1,
		SurgePhase = 0,
		Tail = 0,
		TailPhase = 0,
		TailWave = 0,
		TailGrow = 1,
		TailLift = 0,
		TailLiftPhase = 0,
		Head = 0,
		HeadNod = 0,
		HeadPhase = 0,
		Limb = 0,
		LimbLift = 0,
		LimbPress = 0,
		LimbPer = 1,
		LimbPhase = 0,
		LiftLag = 0.25,
		SideLag = 0.5,
		RearLag = 0.5,
		WaveLag = 0,
		SegLag = 0.1,
		SegShare = 0.7,
		LimbDown = 1, -- how much of a limb's down-stroke goes below where it rests (0: it only lifts, the floor stops it)
		Arm = 0,
		ArmSpread = 0,
		ArmLag = 0.125,
		ArmSeg = 0.1,
		ArmShare = 0.8,
		ArmDown = 1, -- how much of an arm's closing goes through (a trailing arm closes downward, into the floor)
		Jaw = 0,
		JawPhase = 0,
		Other = 0,
		NoLimbs = 1,
	},
	Profiles = {
		-- side to side onto each flank, a short hop as it rolls through upright, the tail flicking
		Flop = {
			LimbDown = 0.4,
			Rate = 1.5,
			Slow = 0.6,
			Hop = 0.6,
			HopPer = 2,
			HopPhase = 0.25,
			Pitch = 7,
			PitchPhase = 0.25,
			Roll = 30,
			Tail = 55,
			TailPhase = 0.1,
			TailWave = 0.25,
			LimbLift = 15,
			LimbPer = 2,
			SideLag = 0,
			RearLag = 0,
			Jaw = 8,
			Other = 8,
		},
		-- the shell on the floor, pushed by the flippers in a diagonal stroke, a little roll
		Turtle = {
			LimbDown = 0.15,
			Rate = 0.8,
			Slow = 0.4,
			HopPer = 2,
			Pitch = 2,
			PitchPhase = 0.25,
			Roll = 4,
			Surge = 0.25,
			SurgePer = 2,
			Limb = 32,
			LimbLift = 18,
			SegLag = 0.08,
			Head = 6,
			HeadNod = 6,
			HeadPhase = 0.25,
			Tail = 10,
			Jaw = 4,
		},
		-- upright: the tail curls under, then kicks it up into a hop; the head and the fin follow late
		Seahorse = {
			Rate = 1.1,
			Hop = 1.1,
			Surge = 0.3,
			Roll = 3,
			TailLift = 35,
			TailWave = 0.1,
			HeadNod = 10,
			HeadPhase = -0.15,
			Other = 12,
		},
		-- the arms reach and pull one after another round the ring; the mantle rocks forward between pulls
		Tentacle = {
			ArmDown = 0.15,
			Rate = 0.9,
			Slow = 0.4,
			HopPer = 2,
			Heave = 0.2,
			Pitch = 5,
			PitchPhase = 0.25,
			Roll = 3,
			Surge = 0.3,
			SurgePer = 2,
			Arm = 22,
			ArmSpread = 4,
			ArmSeg = 0.12,
			ArmShare = 0.9,
		},
		-- the arms all plant and pull together and the mantle scoots ahead; the fins ripple along their edge
		Squid = {
			LimbDown = 0,
			ArmDown = 0,
			Rate = 1,
			Hop = 0.3,
			HopPhase = 0.05,
			Pitch = -2,
			Surge = 0.6,
			SurgePhase = 0.1,
			Arm = 26,
			ArmLag = 0.02,
			ArmSeg = 0.15,
			ArmShare = 0.9,
			LimbLift = 20,
			LimbPer = 2,
			SideLag = 0,
			RearLag = 0,
			WaveLag = 0.6,
		},
		-- the wing edges press into the floor one side then the other, a wave out to the tips; the tail trails
		Ray = {
			LimbDown = 0,
			Rate = 1.1,
			HopPer = 2,
			Heave = 0.08,
			Roll = 1.5, -- (the wing tips are far out: a big roll would dip one into the floor)
			Surge = 0.25,
			SurgePer = 2,
			LimbLift = 22,
			LimbPress = 6,
			RearLag = 0,
			SegLag = 0.12,
			SegShare = 1,
			Tail = 14,
			TailWave = 0.4,
			TailPhase = -0.2,
			NoLimbs = 3,
		},
		-- an S-wave travelling down the body along the floor, the head leading
		Slither = {
			Rate = 0.9,
			Tail = 110,
			TailWave = 1.1,
			TailGrow = 0.3,
			Head = 10,
			HeadPhase = 0.15,
			Yaw = 4,
			YawPhase = 0.3,
			Limb = 10,
			Jaw = 4,
		},
		-- legs in a wave from the back to the front, one side half a step behind the other; the body low
		Crawler = {
			LimbDown = 0.3,
			Rate = 1.6,
			HopPer = 2,
			Heave = 0.05,
			Roll = 2,
			Surge = 0.1,
			SurgePer = 2,
			Limb = 24,
			LimbLift = 16,
			RearLag = 0,
			WaveLag = 0.8,
			Tail = 10,
			TailLift = 6,
			HeadNod = 4,
			NoLimbs = 2,
		},
		-- a strong sweep of the tail shoves the chest forward in a low lunge each side; the fins brace
		Shark = {
			Rate = 1.2,
			Slow = 0.6,
			Hop = 0.2,
			HopPer = 2,
			HopPhase = 0.25,
			Pitch = 4,
			PitchPhase = 0.25,
			Roll = 6,
			Yaw = 8,
			YawPhase = 0.5,
			Surge = 0.5,
			SurgePer = 2,
			SurgePhase = 0.25,
			Tail = 70,
			TailWave = 0.5,
			Limb = 8,
			LimbPress = 10,
			SideLag = 0,
			Jaw = 10,
			JawPhase = 0.25,
		},
		-- the belly heaves up and settles, the flippers push together, the tail flexes up and down
		Whale = {
			LimbDown = 0.3,
			Rate = 0.7,
			Heave = 0.5,
			Pitch = 4,
			PitchPhase = 0.25,
			Roll = 2,
			Surge = 0.3,
			SurgePhase = 0.1,
			TailLift = 24,
			TailLiftPhase = -0.2,
			TailWave = 0.4,
			Limb = 28,
			LimbLift = 10,
			SideLag = 0,
			RearLag = 0,
			Jaw = 3,
		},
		-- flippers planted in opposed pairs, the torso sliding between them, the tail swinging, the head leading
		Reptile = {
			LimbDown = 0.3,
			Rate = 1,
			HopPer = 2,
			Roll = 3,
			Yaw = 4,
			Surge = 0.25,
			SurgePer = 2,
			Limb = 34,
			LimbLift = 14,
			SegLag = 0.08,
			Tail = 40,
			TailWave = 0.6,
			Head = 8,
			HeadPhase = 0.2,
			Jaw = 6,
		},
		-- rolling from side to side on stubby fins with small round hops; the lure and the crest lag behind
		Bulbous = {
			Rate = 1.5,
			Hop = 0.3,
			HopPer = 2,
			HopPhase = 0.25,
			Pitch = 4,
			PitchPhase = 0.25,
			Roll = 14,
			LimbLift = 20,
			LimbPress = 8,
			RearLag = 0,
			Tail = 25,
			HeadNod = 10,
			HeadPhase = -0.2,
			Other = 10,
			Arm = 10,
			Jaw = 8,
			NoLimbs = 1.4,
		},
		-- the bell squeezes, the skirt and the arms reach to the floor and pull it forward in short scoots
		Jelly = {
			Rate = 0.9,
			Hop = 0.2,
			Heave = 0.15,
			Pitch = 4,
			Surge = 0.5,
			SurgePhase = 0.1,
			Arm = 18,
			ArmLag = 0,
			ArmSeg = 0.1,
			ArmShare = 0.9,
		},
		-- a low, heavy heave and a drag of the body, the tail hauled behind, the jaw working
		Stomp = {
			Rate = 0.55,
			Slow = 0.3,
			Heave = 0.45,
			Pitch = 3,
			PitchPhase = 0.25,
			Roll = 3,
			Yaw = 3,
			Surge = 0.35,
			SurgePhase = 0.1,
			Tail = 16,
			TailWave = 0.3,
			TailPhase = -0.25,
			Jaw = 10,
			JawPhase = 0.25,
		},
	} :: { [string]: { [string]: number } },
	-- Every kind's body type, once each (82; the plan's table, docs/plans/2026-11-20-oxygen-equip-landride.md, E4). A
	-- table is the body type (Body) and the kind's own changes to it.
	Kinds = {
		-- Flop (18)
		BlueChromis = "Flop",
		SergeantMajor = "Flop",
		YellowTang = "Flop",
		Butterflyfish = "Flop",
		Clownfish = "Flop",
		FlyingFish = { Body = "Flop", LimbLift = 45, LiftLag = 0, LimbDown = 0.3 }, -- the wings open on each hop
		Angelfish = "Flop",
		Parrotfish = "Flop",
		Lionfish = { Body = "Flop", LimbLift = 25, LimbDown = 0, Roll = 20 }, -- (its big pectoral fans hang low)
		Garibaldi = "Flop",
		Viperfish = { Body = "Flop", Jaw = 14 },
		HumpheadWrasse = { Body = "Flop", Roll = 20, Hop = 0.45, Rate = 1.2 },
		GiantSeaBass = { Body = "Flop", Roll = 18, Hop = 0.4, Rate = 1.2 },
		GoliathGrouper = { Body = "Flop", Roll = 16, Hop = 0.35, Rate = 1.1, Jaw = 10 },
		Barracuda = { Body = "Flop", Roll = 22, Tail = 70, TailWave = 0.5 },
		Swordfish = { Body = "Flop", Roll = 20, Hop = 0.45 },
		Xiphactinus = { Body = "Flop", Roll = 18, Hop = 0.4, Rate = 1.1, Tail = 70, TailWave = 0.5 },
		Dunkleosteus = { Body = "Flop", Roll = 14, Hop = 0.35, Rate = 1, Jaw = 16 }, -- armoured: a heavier, restrained flop
		-- Turtle (3)
		SeaTurtle = "Turtle",
		Archelon = { Body = "Turtle", Rate = 0.65, SegShare = 0.85 },
		Ringbearer = { Body = "Turtle", Rate = 0.55, SegShare = 0.85 },
		GraveTurtle = { Body = "Turtle", Rate = 0.6, SegShare = 0.85 },
		-- Seahorse (1)
		Seahorse = "Seahorse",
		-- Tentacle (2)
		Octopus = "Tentacle",
		Kraken = { Body = "Tentacle", Rate = 0.6, Arm = 16, Pitch = 4 },
		-- Squid (2)
		GiantSquid = "Squid",
		Cuttlefish = { Body = "Squid", Arm = 18, Rate = 1.2 },
		-- Ray (5)
		Stingray = "Ray",
		MantaRay = { Body = "Ray", Rate = 0.9 },
		Totality = { Body = "Ray", Rate = 0.85 },
		ElectricRay = "Ray", -- (no wings in its rig: its body shuffles and rolls instead)
		CinderRay = "Ray",
		GraveRay = { Body = "Ray", Rate = 0.9 },
		-- Slither (12)
		MorayEel = { Body = "Slither", Rate = 1.1 },
		BrimstoneEel = "Slither",
		WraithEel = "Slither",
		PearlSerpent = "Slither",
		StormSerpent = "Slither",
		EmberSerpent = "Slither",
		CoralDragon = { Body = "Slither", Limb = 18 },
		LanternLeviathan = "Slither",
		BoneLeviathan = "Slither",
		KelpWyrm = "Slither",
		Basilosaurus = { Body = "Slither", Tail = 80, TailWave = 0.8, Limb = 18 },
		BobbitWorm = { Body = "Slither", Tail = 70, TailLift = 25, TailWave = 1.4 }, -- a ripple squeezing along the segments
		-- Crawler (3)
		SeaScorpion = { Body = "Crawler", Limb = 28 },
		GiantIsopod = { Body = "Crawler", TailLift = 10, TailWave = 0.8, Limb = 30, LimbLift = 20 }, -- (antennae only)
		Anomalocaris = { Body = "Crawler", WaveLag = 1.0, SegLag = 0.12 },
		-- Shark (12)
		ReefShark = "Shark",
		LeopardShark = "Shark",
		GreatWhite = { Body = "Shark", Rate = 1 },
		HammerheadShark = "Shark",
		Sawfish = "Shark",
		Helicoprion = { Body = "Shark", Rate = 0.95 },
		GoblinShark = { Body = "Shark", Jaw = 18 },
		FrilledShark = { Body = "Shark", Tail = 90, TailWave = 1, TailGrow = 0.5 }, -- a longer travelling wave
		Megalodon = { Body = "Shark", Rate = 0.9, Surge = 0.4 },
		Otodus = { Body = "Shark", Rate = 0.9, Surge = 0.4 },
		GinsuShark = { Body = "Shark", Rate = 0.95, Surge = 0.4 },
		WhaleShark = { Body = "Shark", Rate = 0.7 },
		MoltenMegalodon = { Body = "Shark", Rate = 0.9, Surge = 0.4 },
		HalfboneMegalodon = { Body = "Shark", Rate = 0.9, Surge = 0.4 },
		HellfinShark = { Body = "Shark", Rate = 0.95 },
		-- Whale (9)
		Dolphin = { Body = "Whale", Rate = 1.3, Hop = 0.35, Heave = 0.4 },
		Orca = { Body = "Whale", Rate = 1 },
		BlueWhale = "Whale",
		GalleonWhale = "Whale",
		Livyatan = { Body = "Whale", Jaw = 6 },
		Shonisaurus = { Body = "Whale", RearLag = 0.5 },
		VoidWhale = "Whale",
		PhantomWhale = "Whale",
		StellersSeaCow = { Body = "Whale", Rate = 0.6 },
		-- Reptile (6)
		Mosasaurus = "Reptile",
		Dakosaurus = "Reptile",
		Elasmosaurus = { Body = "Reptile", Head = 24, HeadNod = 10 }, -- the long neck leads
		Liopleurodon = "Reptile",
		Kronosaurus = "Reptile",
		SeaLion = {
			Body = "Reptile",
			Limb = 40,
			SideLag = 0,
			Heave = 0.35,
			Pitch = 7,
			PitchPhase = 0.25,
			TailLift = 18,
			Tail = 8,
			Rate = 1.4,
		},
		-- Bulbous (7)
		Boxfish = "Bulbous",
		Pufferfish = { Body = "Bulbous", Roll = 16 },
		Anglerfish = "Bulbous",
		InfernalAngler = "Bulbous",
		SkullAngler = "Bulbous",
		AbyssalWatcher = { Body = "Bulbous", Rate = 1.1 },
		Hellmaw = { Body = "Bulbous", Rate = 1, Hop = 0.55, Roll = 10, Jaw = 14 }, -- lands heavily
		-- Jelly (1)
		AuroraJelly = "Jelly",
		-- Stomp (1)
		TheDevourer = "Stomp",
	} :: { [string]: any },
}

export type LandStyle = { [string]: number }
local landStyles: { [string]: LandStyle } = {}
local landNames: { [string]: string } = {}
-- A kind's land motion: its body type's numbers with the kind's own changes on top (worked out once a kind), and
-- the body type's name. A kind with none is a Flop, and says so.
function Config.landStyleOf(id: string): (LandStyle, string)
	local made = landStyles[id]
	if made then
		return made, landNames[id]
	end
	local entry = Config.LandRide.Kinds[id]
	local name = if type(entry) == "string" then entry elseif type(entry) == "table" then entry.Body else nil
	if type(name) ~= "string" or not Config.LandRide.Profiles[name] then
		warn("[Config] " .. id .. " has no Config.LandRide.Kinds body type: it flops")
		name = "Flop"
	end
	local out: LandStyle = table.clone(Config.LandRide.Base)
	for key, value in Config.LandRide.Profiles[name :: string] do
		out[key] = value
	end
	if type(entry) == "table" then
		for key, value in entry do
			if type(key) == "string" and type(value) == "number" then
				out[key] = value
			end
		end
	end
	landStyles[id] = out
	landNames[id] = name :: string
	return out, name :: string
end

----------------------------------------------------------------------------------------------------------------------
-- Riding: a ridden fish's speed, steering and seat

Config.Ride = {
	RampTime = 0.4, -- idle to ridden speed, easing out (1.2 until 2026-11-16: on a 2.5-second ride that was half the ride spent getting going; the wild herd swims at 0.7 of the land's pace now, so this is the kick of a landing)
	Surge = 1.25, -- the burst on mount
	SurgeTime = 0.5,
	SlowDownTime = 2, -- back to idle once nobody rides it
	-- You always go forward. The way you go follows the camera (the user, 2026-11-11, after playing Movement v3.1: "when
	-- you move the camera the movement should follow, alongside A and D; that's what makes the reference feel better"):
	-- A and D turn the camera, a drag, a stick or the mouse in the hop turn it too, and the fish, the hop and the float
	-- come round to it. CameraSteer 0 is Movement v3.1's way: only A and D steer, and the view is free of the heading.
	-- CameraSteer 2 (the user, 2026-11-16: the reference's steering reads as a byproduct of plain code, ours as a
	-- rule made on purpose) is the plain way, how any Roblox character moves: the keys mean a direction as the
	-- camera sees it. No key: forward, where the camera looks. A and D: the camera's left and right (KeyAngle off its
	-- look). You turn to face it at LookRate (on a fish) or SteerRate (the hop, floating). The keys never turn the
	-- camera and the camera never pulls. 1 is the way before it: A and D turn you and the view like a wheel, and a look
	-- pulls you round.
	CameraSteer = 2,
	KeyAngle = 90, -- with CameraSteer 2: how far off the camera's look A and D point, degrees. 90: straight to its side (Roblox's own); 45: forward and to the side
	-- The control pass (Hugo, 2026-11-12: "the left right is kinda too slow and clunky, it should be smooth but you
	-- should be able to turn faster and you should be able to steer better"). What made it clunky was three lags one
	-- after the other: the key's own ease, then the way you go chasing the view the key had turned (it trailed a held
	-- turn by 16 degrees and went on turning that far after the key was let go), then the fish's own turn spring. Now
	-- A and D turn the way you go directly, and the view by as much; only a look (a drag, a stick, the mouse in the
	-- hop) is chased. The same in the hop and floating (RideController.steer). Measured by script in Studio, before
	-- and after: A held for a second turns you 129 degrees (was 73); the first 10 degrees take 0.12 s (was 0.30); let
	-- go, you turn 9 degrees more (was 23).
	SteerEase = 12, -- in the hop and floating: how quickly the way you go comes round to a look (higher is snappier; 6 until 2026-11-12)
	SteerRate = 220, -- and never faster than this, degrees a second (140 until 2026-11-12)
	-- On a fish the look pulls more gently, and a key held against it holds your line with the view left on the fish's
	-- side (the user, 2026-11-16: the camera's hold on the turn was too strong). Until then a fish used the two numbers
	-- above. Keep LookRate at or under YawRate, or one key can no longer hold the look off.
	LookEase = 5, -- on a fish: how quickly the way you go comes round to a look (the pull is the gap times this, a second)
	LookRate = 135, -- and never faster than this, degrees a second: a key at full press cancels it exactly
	YawRate = 135, -- A and D turn you (and the view) at this rate at full press, degrees a second (95 until 2026-11-12)
	TurnEase = 14, -- how quickly a turn comes in and stops (higher is snappier; 10 until 2026-11-12)
	Response = 45, -- how tightly the fish's body follows the way you steer it (its turn spring; 14, the herd's, until 2026-11-12). The limits on its torque and turning speed (Lib/FishModel) are untouched
	LandSteerTime = 0.3, -- after a landing the fish comes round to your look gently: the pull of the view eases in over this long (A and D are at full at once); 0: at once
	MaxPitch = 55, -- the steepest the fish noses up or down by itself to follow the lane
	BankEase = 5, -- response rate for the bank on a fish and in the hop
	Bank = 28, -- roll into turns
	SeatHeight = 1.4, -- the rider's root above the fish's back
	FloorClearance = 3, -- the fish pulls up nearer the floor than this
	Ceiling = 4, -- and stays this far under the surface line
	LaneMargin = -3, -- a ridden fish and a flight stay this far inside the lane's edge (negative: inside). It was 20 past it, but since grey-box 6 the walls are a 1-stud face with a hollow behind, and 20 past the edge is inside that hollow
	SpeedSlack = 1.6, -- the server flags a ridden fish moving faster than its own surge speed (Config.speedOf x Surge) times this
	-- The landing's slow-down (Hugo, 2026-11-12; it came with a rearing "startle", whose look was taken out the same
	-- day on the user's word: every landing plays Animation.LandingMix's reactions again). A fish you land on never
	-- stops: it drops to StartleSlow of its speed for StartleHold seconds, then eases back to full over
	-- StartleRecover. It is the ridden speed's own curve (RideController), never a push: the limits on a fish's force
	-- and torque (Lib/FishModel, 2026-11-12) stay. Only a landing does it, not the sandbox's reset.
	Startle = 1, -- 1: a landing slows the fish for a moment; 0: the old mount (Surge at once)
	StartleBrake = 0.12, -- it comes down to StartleSlow over this long at the touch
	-- (Hugo, 2026-11-12, later: "the startle is too strong make it just slow down by like 0.8x". A wild fish swims at
	-- 0.85 of its speed, so at 0.8 the landing is a short soft dip: 0.9 s in all, was 1.2.)
	StartleSlow = 1, -- its speed for that moment, as a share of its ridden speed (0.6 until 2026-11-12; 0.8 until 2026-11-16, when the dip was taken out: the user wants a landing to feel faster, and a wild fish is at 0.7 already. Below 1 the dip is back)
	StartleHold = 0.12, -- seconds it stays that slow (0.4 until 2026-11-12; 0.3 until 2026-11-16: with no dip there is nothing to hold, and the view's kick and the speed lines that come when it is over now come with the landing)
	StartleRecover = 0.6, -- then it eases back to its ridden speed over this long (0.8 until 2026-11-12)
}

----------------------------------------------------------------------------------------------------------------------
-- The jump, hook and lock: the hop between fish, the stride, the long hook, the hook and the lock-on

-- Going fish to fish, Movement v3.1 (2026-11-11; docs/design/riding-feel.md). The hop is the reference's, as built on
-- 2026-11-10: Space throws you off the fish, up and forward, faster than you rode (the pop); then you glide, flat at
-- the top, swimming at about the herd's pace; then you drop, slowing a little and sinking faster and faster. You always
-- go forward and A and D steer. The whole hop is the window: Window seconds to grab the next fish. The lock-on
-- (Config.Lock) holds the fish you are looking at, which glows; Space, a click or E pulls you onto it (the pull-in).
-- With the window gone and no fish grabbed you have sunk: the short drown.
Config.Jump = {
	-- The window is the hop: the pop, the glide and the drop together. The same at every depth (Hugo, 2026-11-11):
	-- going deeper is paid for in Oxygen (the deeper fish need more: Config.OxygenBase), never in a shorter window.
	-- (Hugo, 2026-11-12: "more airtime (just a little)". The glide is 0.2 s longer, FloatTime below, and the window
	-- grew by the same, so the drop is as long as it was. Still one window for every land.)
	-- (The user, 2026-11-16: "we need a bit more air time and be pushed further by the hop off the fish". 0.3 s more air:
	-- FloatTime 1.5 to 1.8, with Window and StopTime up by the same and SpeedHalf kept at the same share of the hop; and
	-- more push: Launch 1.15 to 1.25, HopBoost 24 to 30. Off a 46 fish the hop leaves at 88 (77), the pull-in starts by
	-- itself 1.94 s after the press (1.64), 154 studs on (116); off a 75 fish 124, 2.2 s and 243 studs (110, 1.9, 190).)
	Window = 3.5, -- seconds from leaving the fish in which to grab the next one (3.0 until 2026-11-12, 3.2 until 2026-11-16)
	Warn = 0.8, -- the HUD's timer turns red and pulses for this last part
	-- (the user, 2026-11-11: the reference feels more automatic; match its hop one to one. There the pull-in starts by
	-- itself about 1.7 s after the press, and a second press only brings it sooner.)
	AutoGrab = 2, -- 2: the locked fish pulls you in by itself when the glide ends, or as soon as one is locked in the drop (the reference); 1: only at the window's end; 0: never, you must press (Movement v3.1)
	MinFlight = 0.15, -- before a second press counts as a grab (so one press can't do both)
	-- The wait between fish (Hugo, 2026-11-13: "really small; it must not last the whole landing animation, only the
	-- gap between the moment you land and the moment the landing animation starts"). You land when the pull-in ends
	-- (the touch, on your own machine); the landing animation starts when the server's word comes back (it mounts you
	-- and tells every machine: the fish's dip and reaction, your brace). Until that word you are still held in the
	-- hop, so no hop is possible; from it on you can hop at once, and the hop cuts the landing animation short. Cooldown
	-- is the least that gap is ever counted as, from the touch (not from the mount, as it was): with a quick answer
	-- from the server it is all that is left of the lock. The server asks half of it after its own mount. It was 0.3
	-- from the mount, most of the landing's reaction. The second hook stays shut by HopGuard (below), not by this.
	Cooldown = 0.08, -- seconds from the touch (the pull-in's end) before the next hop; 0.3 from the mount until 2026-11-13
	-- (A fish too strong for you had the old wait until 2026-11-16, longer than its meter took to empty, so it could
	-- not be hopped off. The user, from the reference: you get about a second and may hop on. So it is the plain wait
	-- now, and the fish is a stepping stone that gives you nothing to keep: Oxygen.StrainTime.)
	StrainLock = 0.08, -- seconds from the mount before a hop off a fish too strong for you (0.3 until 2026-11-16)
	InputGap = 0.2, -- seconds between JumpRequest repeats that count as a new press
	-- The shape, from the user's side-on recording (2026-11-10): a quick pop up (about 0.3 s), then a long flat glide
	-- lying face down, sinking hardly at all.
	LaunchTime = 0.4, -- the pop up (0.3 in the reference, whose pop is half as high)
	-- Leaving the fish (Hugo, 2026-11-13, after playing the three-part air: "the horizontal movement shouldn't carry
	-- over fully when jumping off a fish, you should get a slight speed boost (a little less than right now)... the
	-- speed is generally a bit too quick"): the hop leaves at Launch x the speed the fish had THEN (a slowed fish,
	-- startled, angry or just off a wall, gives less) + HopBoost. So off a slow fish you leave a little faster than you
	-- rode, off a fast one a little slower, and a fast fish still gives the faster hop. (Launch was 1.6 and HopBoost 18:
	-- the hop left at about twice the fish's speed.)
	-- (Hugo, 2026-11-14: "The Player gets way too little speed when jumping off a fish, it should feel like youre moving
	-- fast but in like a slowmo mode, still faster than right now". Launch 0.85 to 1.15 and HopBoost 15 to 24: the hop
	-- leaves about 40% faster (49 to 70 off a 40 fish, 78 to 109 off a 74, 132 to 183 off a 138) and goes about twice
	-- as far. The "slow-mo" is only on your own screen (Slow, below): nobody's time is changed.)
	Launch = 0.8, -- the share of the fish's speed the hop keeps (1.25 until 2026-11-17, the user: "we need the jump into the air to not keep as much momentum from the fish you're currently riding"; 1.15 until 2026-11-16, 0.85 until 2026-11-14, 1.6 until 2026-11-13; the reference: about 1.3 to 1.8)
	HopBoost = 20, -- studs a second on top of that: the kick off the fish (30 until 2026-11-17, with Launch; 24 until 2026-11-16, 15 until 2026-11-14, 18 until 2026-11-13)
	-- (the least a hop off a fish leaves at: off one standing still or badly slowed there is still a hop worth having)
	AirShare = 0.6, -- the hop never leaves slower than this share of the fish's own ridden speed, plus BoostFloor
	BoostFloor = 8, -- studs a second (with AirShare, above)
	-- The air's speed is ONE curve with no knee (Hugo, the same note: "the falloff doesn't feel right... it should ramp
	-- off slowly then come to a slow stop in a logarithmic-like way"): Config.hopSpeed. From the speed you leave at it
	-- eases off slowly at first, loses speed fastest about halfway, and runs out in a long gentle tail to a stop:
	--   speed = leaving speed x (1 - u ^ a) ^ SpeedTail, u = time / the stop's time,
	-- with a worked out so that half the speed is gone at SpeedHalf. The stop's time is StopTime, longer off a fast fish
	-- and shorter off a slow one by the same seconds as the glide and the window (airtime by speed, below), and
	-- SpeedHalf in proportion. Until this the speed held for the whole glide and was then lost in 0.35 s (FastKeep,
	-- FastCurve, StallTime, StallShare: gone); before that the boost was gone 0.75 s after the press.
	-- (Hugo, 2026-11-14: "make the falloff impact speed with a later delay". SpeedHalf 1.5 to 2.1: nine tenths of the
	-- speed is still there 1.1 to 1.4 s after leaving (0.5 to 0.7 s before), half of it at 1.9 to 2.4 s; and since the
	-- fall comes in by the speed lost, it comes later too. StopTime, SpeedTail, FallSpeed and SinkCurve are unchanged.)
	SpeedHalf = 2.3, -- (2.1 until 2026-11-16) seconds after leaving at which half the speed is gone (later: fast for longer, then lost quicker; 1.5 until 2026-11-14)
	SpeedTail = 2.5, -- how long and gentle the run-out to the stop is (1: the speed runs straight into the stop; higher: more of it is lost before the tail, which is then longer and softer)
	StopTime = 3.5, -- (3.2 until 2026-11-16) seconds after leaving at which you have stopped (with the airtime by speed added); the last fifth of it is under a tenth of the speed
	StopShare = 0.5, -- the share of the leaving speed still there at the stop and after (0 until 2026-11-17: a real stop, in a sea that now swims at 48 and more. From about 2.3 seconds into a hop you were slower than the herd, and every fish ahead of you was getting away while the window ran on. At 0.5 you ease down to about the herd's pace. The fall is unchanged: it comes in as before. 0: a real stop; a little keeps A and D steering to the end)
	-- The fall is blended in along the same curve (Hugo, earlier the same day: "sink way quicker, like a fall, after
	-- losing speed"; and now with no switch): you fall at FallSpeed x (the share of your speed that is gone) ^
	-- SinkCurve (Config.hopSink). Hardly at all while you are fast, a real fall once the speed has nearly gone.
	FallSpeed = 80, -- the fastest you fall, studs a second, with all the speed gone (90 until the one curve)
	SinkCurve = 3, -- how late the fall comes in: 1 sinks in step with the speed lost; higher stays level longer and falls later (but harder)
	-- Airtime by speed (Hugo, 2026-11-12: "the less speed, the less airtime"): the glide, and the window with it, are
	-- longer off a fast fish and shorter off a slow or slowed one, by the speed the fish had as you left
	-- (Config.airOf; the server counts the same). Fair at the slow end: the glide is never under AirLeast, the lock's
	-- reach is by your speed (GrabRange), and the pull-in still starts by itself when the glide ends. From floating: 0.
	AirSlowSpeed = 20, -- a fish this slow or slower as you leave it: AirSlow seconds on the glide
	AirFastSpeed = 130, -- one this fast or faster: AirFast. In between, in proportion (no change at 75 studs a second)
	AirSlow = 0, -- seconds on Jump.FloatTime (and the window) off the slowest fish (-0.5 until 2026-11-17, the sling's day: with AirFast a faster fish gave a LONGER hop, 2.4 s to the pull-in off a fast one against 2.1 off a common one, the reverse of quick. A fast fish's hop now goes further, not longer)
	AirFast = 0, -- and off the fastest (0.5 until 2026-11-17)
	AirLeast = 0.6, -- the glide is never shorter than this, whatever the numbers above
	FreeLaunch = 60, -- the speed of a hop from floating, with no fish under you (78 until 2026-11-13: the air a bit slower)
	-- The height (2026-11-10, the user: the reference has flat ground, we don't): the hop rises this far above where
	-- you left, or above the locked fish if that is higher, so there is always a swoop down onto the fish. It never
	-- leaves the water; where the water is too shallow for it the herd swims lower (Config.herdTop).
	Apex = 20,
	Ceiling = 3, -- the hop stays this far under the surface line (Oxygen.SurfaceY)
	SeatRoom = 5, -- a rider sits about this far above the middle of a fish: the hop's rise is counted from the seat
	FloatTime = 1.8, -- (1.5 until 2026-11-16: more air) the glide at the top, swimming (the rise's last part; the fall is by the speed lost, above). With LaunchTime it ends 1.9 s after the press, when the pull-in begins by itself: 12% more air than the reference's 1.7 s (1.3 until 2026-11-12, Hugo: a little more airtime)
	FloatRise = 1, -- still rising this much through the glide
	-- The drop is the rest of the window (Window - LaunchTime - FloatTime: 1.3 s): by then most of the speed has gone
	-- and the fall is well under way (above); the pull-in begins by itself as it starts (AutoGrab).
	DropTime = 0, -- (worked out in Config.refresh)
	Tilt = 78, -- the body lies forward this much through the glide, face down, swimming
	TiltFrom = 0.2, -- it starts to tip at this share of LaunchTime (upright off the fish for a moment)
	TiltTo = 1.2, -- and is flat by this share of it
	DropTilt = 12, -- and noses down this much more in the drop
	DropTiltTime = 0.4, -- over this long
	Bank = 18, -- the body rolls into turns
	FloorClearance = 4, -- the hop stays this far above the sea floor and rocks
	-- The pull-in onto the fish, measured off the reference's distance counter frame by frame (two pull-ins): it takes
	-- 0.33 s over 15 m and 0.47 s over 22 m; it creeps for the first 40% of that time, then accelerates all the way in.
	-- Normalized time is eased (Ease.inOutSine) and raised to ReelCurve, so the moving saddle is met with no snap.
	ReelTime = 0.14, -- the pull-in's time for no distance at all; GrabSpeed adds to it by the distance
	GrabSpeed = 95, -- the pull-in takes this much longer for the distance (studs a second; the reference: about 46 m; 55 until 2026-11-11: snappier)
	ReelMin = 0.05, -- the shortest pull-in, even with the fish beside you
	ReelMax = 0.7, -- the pull-in never takes longer than this, however far the fish
	ReelCurve = 2.3, -- the reference's two pull-ins fit about 1.5 and 2.5; higher creeps longer and arrives faster
	ReelSwoop = 0.9, -- the pull-in comes down later than it comes across (added to ReelCurve for the height): a swoop
	ReelTip = 80, -- the body pitches head first toward the fish, degrees
	ReelTurnEnd = 0.25, -- the share of the pull-in by which the body faces the fish
	ReelSitStart = 0.8, -- the share of the pull-in from which the body settles onto the saddle
	-- The sling (the user, 2026-11-17: "it doesnt feel as snappy, quick, and the selection doesnt feel like it grabs
	-- onto what is proper ... the most smooth sick feeling movement ever"; docs/design/sling.md). The pull-in above
	-- began from the fish's own speed, so a press braked you for its first quarter second, and it eased out onto the
	-- saddle, so you landed slowing. With Sling it keeps your own speed and bends it onto the fish, closing fastest
	-- at the touch, as the reference's does ("no slowing at the end ... then it stops dead on the dino").
	Sling = 1, -- 1: the sling; 0: the pull-in as it was (ReelTime, GrabSpeed, ReelMax, ReelCurve)
	-- (feel review 3, 2026-11-19, the user: "Both A and B"; docs/reviews/feel-review-3.md. 49 of the reference's hooks read
	-- off its distance counter frame by frame: a long pull, the dino ahead, takes 0.50 s and goes 1.95 times riding speed
	-- on average, 2.68 at its peak; a short one, the dino near or under, 0.23 s. Ours went about 3.5 and 6 times: twice the
	-- gap in less time, creeping then rushing. The "creep" read off the counter before was the end of the glide.)
	SlingCurve = 1.3, -- the gap closes as time to this power: faster and faster to the touch (2 until 2026-11-19; the reference's speeds up evenly: 40% of the way in the first half, about 1.3)
	SlingBase = 0.2, -- its time with no gap, seconds (0.14 until 2026-11-19),
	SlingSpeed = 120, -- and the gap over this, studs a second: a fish beside you 0.25 s (the reference's short pull: 0.23), a reference-sized gap (Jump.HoverGap, about 35 studs) 0.5 s (170 until 2026-11-19)
	SlingMax = 0.5, -- never longer than this: the reference's long pull, 0.50 s (0.33-0.57) over 32 measured (0.4 from 2026-11-18 to 2026-11-19, fitted to two of its pull-ins, 0.33 and 0.47 s; the old pull-in took up to 0.7). (0.5 until 2026-11-18, the user: land when the reference lands. With the hook at SlingBy 1.7 the landing came at 2.29 s, median, against its 2.08: most gaps took the whole 0.5 s, and more of them are long since the hook reaches further ahead)
	SlingCarry = 1, -- the share of your own speed carried into it, dying away to nothing by the touch (0: it starts from a standstill)
	-- Sooner (the same day): the hands-off pull-in waited for the glide to end, 2.1 s after the press off a common
	-- fish and 2.4 off a fast one, where the reference's comes at 1.7. With EarlySling the locked fish pulls you in by
	-- itself as soon as it is near enough, from SlingAfter on. The end of the glide is still the latest.
	EarlySling = 1, -- 1: on; 0: only when the glide ends (AutoGrab 2), as before
	-- The reference's airtime (2026-11-18, the user: "study the airtime in ride a dino and replicate it. when you jump
	-- to when you auto hook the next fish"). Measured off the user's 35-second ride, eight hands-off hops: from the jump to
	-- the landing 1.80 to 2.40 s (median 2.08), the pull-in 0.33 to 0.47 s of it, so its hook comes about 1.7 s after the
	-- jump (median 1.68), and no hands-off hop landed sooner than 1.8 s (docs/reference/ride-a-dino.md, "Airtime, hands
	-- off"). Ours hooked at 1.3 s (0.7 under you) and landed at 1.2 to 1.9 s. Now at 1.7 s, whatever the gap, the fish
	-- you just left too: our pull-in is the reference's length, so the landing comes at 2.0 to 2.2 s.
	SlingAfter = 1.7, -- (0.7 until 2026-11-18) not before this, seconds after the press
	SlingNear = 30, -- the locked fish within this many studs ACROSS the water (height not counted: it is the fish under you, as the reference's ring takes the dino under it; a straight-line 38 never came true in a test, as the hop floats 20 to 30 studs over the herd), and within the hook's reach,
	SlingBy = 1.7, -- (1.3 until 2026-11-18) and whatever the distance, by this many seconds after the press (the reference's: 1.7, measured): in a test with the view left alone the lock held fish 50 to 90 studs ahead, which never came under you before the glide's end
	SlingSettle = 0.2, -- either way, only once the lock has been on that fish this long (not one it has only just swung onto). The fish you just left only from SlingBy (until 2026-11-18: only when the glide ended, 2.2 s, or by a press)
	SlingHoldTurn = 90, -- and not while you are turning the view faster than this, degrees a second: you are still choosing (0: never waits)
	-- The camera through a landing, measured between every pair of frames of the side-on recording (four landings):
	-- the picture grows through the pull-in, then in ONE frame shrinks to 0.79 to 0.81 of its size (the view snaps
	-- wider), and comes back over 0.3 to 0.4 s; with it a short up-and-down jolt of 10 to 17 pixels in 720, gone in
	-- about 0.13 s.
	ReelFov = -10, -- the view narrows by this much as the pull-in speeds up (the zoom in)
	-- The throw (feel review 1): at the reference's throw the picture widens to 0.944 of its size in one frame (19 of 21
	-- hops); ours narrowed instead, as the slow-mo's wider hold was let go at once. Now whatever widening the view has
	-- is kept, and it punches this much wider, both easing out as the pull-in narrows it.
	ThrowFov = 5.5, -- degrees (0: none). (3.5 in the first test: the view widened only 1.7 degrees, median, against the reference's 0.944 of the picture, about 3.5, as the pull-in's narrowing comes in at once)
	ThrowFovTime = 0.25, -- seconds the punch takes to ease out
	ReelFovCurve = 1.5, -- how that narrowing comes in over the pull-in
	LandFov = 12, -- then snaps this much wider than usual at the landing (0.8 of the picture's size at a 70 degree view); with LandScale it only sets how fast the snap settles
	-- (feel review 1: the reference's picture shrinks to 0.80 of its size in one frame at the landing; ours jumped from
	-- about 76 to 98 degrees, to 0.68, as the pull-in's narrowing was let go and the snap added on top of it)
	LandScale = 0.8, -- the picture shrinks to this share of its size at the touch, from the view as it was (more on a long hook: Long.LandFov). 0: the fixed LandFov, as before
	LandFovTime = 0.35, -- and settles back over this
	LandKick = 0.45, -- the jolt: the camera is knocked down this many studs
	LandKickRate = 12, -- and springs back, bouncing this many times a second
	LandKickDamp = 0.35, -- dying away (0 never, 1 with no bounce)
	-- The shake as you land on the fish (Hugo, 2026-11-11: a short noticeable shake, not just the dip above). The view
	-- is thrown about, sideways, up and down and a little round its own line, and it dies away over LandShakeTime. A
	-- faster pull-in (a further fish) shakes a little harder.
	LandShake = 0.9, -- how far the camera is thrown, studs, landing at LandShakeAt (0 turns the shake off)
	LandShakeTime = 0.38, -- seconds until it has died away
	LandShakeRate = 16, -- how many times a second it is thrown back and forth
	LandShakeRoll = 2.2, -- and the view rolls this many degrees with it
	LandShakeAt = 80, -- the pull-in's speed (its distance over its time) that gives exactly LandShake
	LandShakeBySpeed = 0.4, -- how much the speed counts: 0 not at all; 0.4 is 1.3 times the shake at 140 st/s, 0.8 at 40
	-- The hook's reach is by your momentum (Hugo, 2026-11-13: a shorter base, and "more horizontal speed = longer
	-- reach, less = shorter"): Config.reachOf, from GrabNear with no speed across the water to GrabRange at
	-- GrabFullSpeed, in proportion between, read every frame of the hop from the speed you really have (a wall that
	-- slows you shortens it; the fall does not lengthen it). So it is longest as you leave and shrinks all the way
	-- down the curve. The lock (and its ring) only ever takes a fish inside the reach you have right then; the ring
	-- thins out as its fish nears the edge of it (RingEdge). The server counts the same rule from its own clock and the
	-- speed it saw the fish leave at (never from what the client says), with Net.RangeSlack and Net.ReachLag for lag.
	-- The numbers are from the herd's spacing, measured again on the partner's new herd and with the slower hop
	-- (docs/playtests/2026-11-13-hop-air-reach.md, "The one curve").
	GrabRange = 90, -- (95 until 2026-11-25: a little too far) the reach while the hop has most of its speed (GrabFullShare), rider to fish: the longest there is. (105 for an hour of 2026-11-17, then the user: "needs more tolerance on how far it can hook onto now".) (150 until 2026-11-17, the user: "we need a lesser distance to grab onto the next fish when in the air".) 180 at every speed until 2026-11-13
	GrabNear = 75, -- (55 until 2026-11-25: the reach shrank as you floated up to a fish, so it stayed just out of it) the reach with no speed at all: what is left when you have stopped (and the least there ever is). (45 for the same hour.) (60 until 2026-11-17, with GrabRange)
	GrabFullShare = 0.75, -- the hop has its whole reach while it still has this share of the speed it left with, and less in proportion below that. The reach used to go by a fixed speed (GrabFullSpeed), so every change to how fast fish are, or to how much of their speed a hop keeps, changed the reach as well without anyone meaning it to: with fish 1.6 times faster, the hop keeping 0.8 of their speed and that fixed speed raised to 190, a hop off a 74 fish began with a reach of 70 studs, not the 105 written above, and ended at 45
	-- Further in front (2026-11-18, the user: "you should still be able to hook further infront of you, especially if
	-- youre just launched forward it feels too short distance"). Straight ahead of you, where the camera looks, the
	-- hook reaches AheadReach times as far as it does to the side; from AheadFull degrees round it reaches less, and
	-- from AheadNone (the lock's Lock.FrontAngle) no further than to the side. In time: all of it for the first AheadFor
	-- seconds of a hop, easing back to none by AheadUntil (about when the glide ends and the pull-in begins by itself).
	-- To the side, behind and late in the hop the reach is as it was (the user, the day before: "we need a lesser
	-- distance to grab onto the next fish when in the air"). The server allows it all round: it can't see the camera.
	AheadReach = 1.25, -- (1.5 until 2026-11-25: 142 studs straight ahead at the launch was a little too far; now 112) 1: no further in front than to the side
	AheadFull = 20, -- degrees round from the camera's look with all of it,
	AheadNone = 60, -- and with none
	AheadFor = 0.9, -- seconds into a hop with all of it,
	AheadUntil = 1.9, -- and with none from here
	-- Hover with your target (feel review 1, the user: "Yes, go ahead"; step 3 of the sling's plan). The reference's rider
	-- floats over its dino at the dino's pace (its distance counter: 72 m a second at the launch, 46 over the dino); ours
	-- glided on at nine tenths of the launch, so fish slid back under us and the pull-in had to bend back. Now, after the
	-- pop, the glide eases from its own speed to the locked fish's, so it keeps its place before us. With no fish locked,
	-- or only the fish just left, the glide keeps its own speed. Not on the dive's or the fling's own hop. The hook's reach still goes by the hop's
	-- own speed, as the server counts it.
	-- (1 until 2026-12-01, feel reviews 1 and 3. The user, after playing the drift below: "the player still gets locked
	-- onto fish and follows their speed way too much". The known cost: fish slide back under us again, and the pull-in
	-- has further to go.)
	Hover = 0.35, -- how much of the locked fish's pace the glide takes (0: off, the glide's own speed as before)
	HoverFrom = 0.4, -- seconds after the press it starts (the pop is seen at full speed first),
	HoverEase = 0.45, -- and takes this long to come in fully,
	HoverFollow = 4, -- how quickly it follows the pace of a new fish when the lock moves (higher is quicker)
	-- And closing in over it (feel review 3, 2026-11-19, the user: "Both A and B"): the reference throws at a dino about
	-- half a second of riding ahead (30 m, 0.52 s, measured over 16 hooks), its rider floating over it; ours hovered at its
	-- locked fish's pace and kept whatever gap it locked at, 69 studs (about a second of riding), so the pull-in crossed
	-- twice the distance. Now the glide also closes on a spot HoverGap seconds of the fish's pace behind its saddle, timed
	-- to arrive at the hook (SlingBy). The lock still reaches far fish: you glide toward them, then drop on. A press
	-- before that still throws from where you are (a long hook).
	HoverClose = 1, -- how much of that closing the glide takes (0: off, it keeps its gap as before)
	HoverGap = 0.45, -- seconds of the fish's pace behind its saddle to arrive at (about 35 studs behind a land-1 Common)
	HoverGapMin = 12, -- but never nearer than this, studs
	HoverCloseMost = 45, -- and never closing faster than this, studs a second over the fish's pace (no lunge)
	HoverCloseTime = 0.3, -- the least time left it plans by, seconds (so the last moments don't rush)
	HoverSide = 0, -- the share of it sideways: 0 closes only along our heading (the reference's gap is along its track), the pull-in takes the rest. (Fully sideways in the first test: beside two fish the lock swung between them and 3 of 28 hooks waited for the glide's end)
	-- Free in the glide (the user, 2026-12-01: "the player doesnt lock onto a fish as strong, they should have more
	-- freedom in the air"). With the hover the glide keeps the locked fish's pace and track, so A and D turned the body
	-- and stepped the lock but hardly moved us. Now A and D (or the stick) also carry us to the camera's left or right,
	-- coming in with the glide as the hover does (Hover From and Ease), fish locked or not (not in the dive's own hop or
	-- the fling: those steer as they always did). No key, no change. The lock still goes by the camera's look from where
	-- we are, and the server checks the hook's reach from where we are, so a drift can't be refused for itself.
	AirSide = 35, -- studs a second A or D at full press carries us sideways in the glide (0: off, as before)
	AirSideEase = 5, -- how quickly it comes in and goes when the key is pressed and let go (higher is snappier)
	-- And A and D turn us less in the hop (the user, after playing it: "the player character turns too much"): on a fish
	-- they point Ride.KeyAngle (90) off the camera's look, so in the air the body swung side-on. Not in the dive's hop.
	AirKeyAngle = 25, -- degrees off the camera's look A and D point in the hop (Ride.KeyAngle's 90 until 2026-12-01)
	GrabFullSpeed = 190, -- (only where the leaving speed isn't known) (120 until 2026-11-17: less bunching: every fish is 1.6 times faster now, so the hop's reach was nearly always at its longest; this puts it back to what it was for a fish of its kind); the speed across the water, studs a second, that gives the whole GrabRange (180 while the hop left at twice the fish's speed)
	AckTime = 1, -- seconds to wait for the server's word on a landing before going back to the hop
	RefusedTime = 0.6, -- a fish the server refused, or that was lost, can't be locked again for this long
	-- The second hook (Hugo, 2026-11-12: "sometimes when you jump onto a fish you are instantly hooked onto ANOTHER
	-- fish"; the cause and the measurements are in docs/design/riding-feel.md, "The second hook").
	RehookGuard = 0.45, -- after a pull-in that was refused or lost, the hands-off pull-in (AutoGrab) waits this long before it may take another fish; a press still grabs at once
	RefuseForgive = 1.5, -- a miss this soon after a refused landing or a given-up grab leaves the rider floating, not drowned (0: drowned, as before 2026-12-01)
	LandWait = 0.5, -- the server gives a landing this long to be seen arriving at the fish before it refuses it (it sees the rider a moment late, most of all after a fast pull-in)
	HopGuard = 0.25, -- Space pressed again DURING a pull-in starts a run of presses that can't hop you off the fish you land on; the run ends at the first gap this long between presses. A hop made on purpose (no press in the pull-in) is untouched. 0: off
	MashMost = 1.5, -- and such a run never holds the hop back longer than this after the landing
	-- A hop pressed a moment too early (the same day): such a press was thrown away, and armed the guard above, so the
	-- next press could be refused too. A press in the second half of a pull-in within Buffer of the touch, or between
	-- the touch and the moment you may hop, is now kept and made the moment you may. Presses early in a pull-in are
	-- still the mash the guard is for.
	Buffer = 0.2, -- seconds (0: dropped, as before)
	GrabBuffer = 0.3, -- and a grab pressed in the hop with nothing in reach yet is kept this long, and takes the first fish that comes into reach (0: dropped, as until 2026-11-25; the user: "you cant instantly hook")
	Slack = 0.6, -- the server waits this long past the window and the pull-in for the landing (lag)
	LandSlack = 20, -- allows the landing this many studs wider; never widens GrabRange (it sees the player a moment late)
	-- The fast fish that threw you off (Hugo, 2026-11-22, task b3: "when you hop onto a fish that is too fast and passes
	-- you too quickly, it kicks you off"). The cause, measured (tools/studio/hook_b3): the server believed a landing only
	-- within half the fish's length + 2 x LandSlack of the fish (45 studs for a small one), but it sees the rider behind
	-- a moving fish by the fish's speed x 0.2 to 0.3 s (in Studio; more with a real connection), for as long as they
	-- sit on it. So no fish over about 180 studs a second could be landed on at all (the deep lands' fast ones swim
	-- 220 to 280): the rider was held on the saddle for LandWait, refused, and dropped back into the hop. 0 of 8 landed
	-- at 220 and 280. LandLag is the fix; the slow-down below is the small help Hugo asked for on top.
	LandLag = 0.4, -- seconds: the landing is believed this much further from the fish, times the fish's speed, and the grab's range check reaches that much further too (0: as before)
	FastEase = 0.92, -- a fast wild fish swims at this share of its speed while it is within FastEaseNear of a player in the hop, or kept for a hop's pull-in (1: never slowed). Small on purpose: it is not what makes the hook land
	FastEaseOver = 150, -- only a fish wanting more than this, studs a second (land 1's fastest swim about 105: untouched), and never slowed to under it
	FastEaseNear = 110, -- studs from the hopping player (the hook's longest reach is GrabRange, 95)
	FastEaseRate = 0.35, -- how fast that share comes and goes, a second (the whole of it in about a quarter second)
	-- (Hugo, 2026-11-11: the camera felt forced. The view is no longer tilted for you in the hop: it stays where you
	-- have it. Camera.AirRest 1 gives the tilt to CameraPitch back, for as long as you don't move the view.)
	CameraPitch = -30, -- with Camera.AirRest on: where the view rests in the hop, looking down on the herd
	CameraZoom = 1.35, -- how far back the camera sits in the hop, times the riding distance (1.2 until 2026-11-14: pulled back a little more for the slow-mo hop)
	-- The slow-mo look (Hugo, 2026-11-14: "feel like youre moving fast but in like a slowmo mode"). Only on the hopping
	-- player's own screen; the hop's real speed and everyone's clock are untouched (co-op). While most of the leaving
	-- speed is still there: the view held wider, the colours drained a little and the contrast up (a ColorCorrection
	-- under the camera), and a slowed-down, stretched whoosh as you leave. Measured as the share of the leaving speed
	-- still there (Config.hopKept): full above SlowFull, nothing at SlowUntil and under.
	SlowFull = 0.85,
	SlowUntil = 0.45,
	SlowIn = 0.2, -- seconds it takes to come in as you leave
	SlowOut = 0.35, -- and to go once the speed has gone, or at the pull-in (the pull-in has its own zoom)
	SlowFov = 6, -- the view held this much wider (on top of the speed's own widening, Camera.SpeedFov)
	-- The view by the keys in the glide (the user, 2026-12-01: "the camera should have a cinematic esque fov changes with
	-- directional keys in the air, not too strong, low-medium strength"): W (the stick forward) widens it, S narrows it,
	-- A or D widen it a little, easing in and out on a spring. Its own share of the view (State.FovAir), so the slow-mo's
	-- widening, the pull-in's zoom and the landing's snap are as they were; it goes at the pull-in. W and S move nothing.
	AirFovAhead = 4, -- degrees wider with W at full press (0: none)
	AirFovBack = 3, -- degrees narrower with S
	AirFovSide = 2, -- degrees wider with A or D
	AirFovMost = 5, -- never more than this either way, degrees (W with A or D: 6, held to 5)
	AirFovTime = 0.3, -- seconds it takes to come in or go (a spring)
	-- And the camera moves with A and D in the glide (the user, after playing it: "not enough cinematic camera movement
	-- on the player side"): it banks into the drift and swings out the other way, so we slide across the picture and it
	-- catches up when we let go. It never turns the look (the lock goes by it). Its own shares (State.CamAirRoll,
	-- CamAirSide), on the same spring and gating as the view's width.
	AirCamRoll = 6, -- degrees the camera banks with A or D at full press (0: none)
	AirCamSwing = 5, -- studs it swings out the other way (0: none)
	AirCamTime = 0.4, -- seconds both take to come in or go (a spring)
	SlowSaturation = -0.22, -- the colours (0: as they are; -1: grey)
	SlowContrast = 0.08,
	SlowTint = rgb(225, 240, 255), -- a faint cold tint (white: none)
	SlowWhoosh = 0.45, -- how loud the stretched whoosh is (0 off),
	SlowWhooshPitch = 0.55, -- how low (the pull-in's is Feel.WhooshPitch 2.2),
	SlowWhooshTime = 1.3, -- and how long, seconds
	TrailDots = 18, -- yellow dots left along the pull-in (made once at the start: not on the sandbox panel)
	TrailEvery = 0.025, -- seconds between them
	TrailLife = 0.4, -- seconds before one has faded
	Glow = rgb(255, 221, 51), -- the ring round the locked fish
	-- the dots of the pull-in: a deeper yellow with no blue in it, so the bloom of the new lighting (Config.Look) leaves
	-- them yellow (in the ring's colour they bloomed to white blobs)
	DotGlow = rgb(255, 185, 0),
	-- The locked fish itself, as the reference marks its dino (the user's recording of 2026-11-10, 22.9 to 23.7 s): the
	-- whole animal one flat, nearly solid yellow-orange, with a thin black outline (ours was a faint yellow wash with a
	-- pale yellow outline until 2026-11-12).
	GlowFill = rgb(247, 190, 62),
	GlowOutline = rgb(0, 0, 0),
	-- The partner's dashed yellow ring (2026-11-10: it lay flat in the water under you, 20 studs in radius) is back as
	-- the mark on the locked fish (Hugo, 2026-11-11): the same dashes, flat in the water round the fish, a quarter
	-- smaller. It is the main mark; the fish's own glow stays, fainter.
	RingRadius = 15, -- studs (the partner's was 20)
	RingGrow = 40, -- further than this from the camera the dashes are drawn thicker, by the distance, so a far ring still shows (60 until the range went to 180)
	RingFar = 1.5, -- and the ring itself is this many times wider round a fish at the full range (growing with the distance from RingGrow on)
	RingFarFace = 0.8, -- RingFace for a fish at the full range: a far ring is turned nearly square on to the camera, or it is seen edge on
	RingFollow = 14, -- how quickly the ring goes from one locked fish to the next (higher is quicker)
	RingSpin = 25, -- the dashes go round, degrees a second (0: still, as the partner's)
	RingFace = 0.35, -- 0: flat in the water, as the partner's; 1: turned to face the camera; between: tipped that much toward it, so a far fish's ring isn't seen edge on
	RingPreview = 0.55, -- how see-through the ring is while you are still on a fish or floating (solid once you have left)
	RingEdge = 0.8, -- the ring thins out as its fish passes this share of the reach you have now, nearly gone at the edge of it (1: never)
	FlyGlow = 0.12, -- how see-through the fish's own glow is in the hop (0.6 until 2026-11-12; the reference's is nearly solid)
	PreviewGlow = 0.85, -- and while you are still on a fish
	GlowFade = 0.3, -- the outline leaves the fish over this, after LandOutline
	LandOutline = 1.5, -- seconds the fish we landed on keeps its black outline, and only the outline: no yellow (the user, 2026-11-17: "when you jump onto a fish the black outline remains from the fish for 1-2 seconds, not the yellow glow. Just the outline". Until then the yellow glow flashed white and faded off in GlowFade)
	FlightTime = 0, -- the longest a hop and its pull-in can last, for the server (worked out in Config.refresh)
}

-- How wild the fish you ride is: its fits and bucking, the rider's whip, and the camera's sway (not the herd's
-- unridden "wild" fish, FishService).
-- The wild ride (the user, 2026-11-17: "making the ride feel proper, like rodeo wild style, because ours is still
-- feeling too tame, even though the speeds is technically correct, the actual feel isn't correct ... really feel
-- more wild, untamed, and interesting, just in the way we manipulate the camera"). Until now a fish was wild for two
-- seconds after a landing and then carried its rider on rails: a still body, a straight line, one speed, a still
-- camera. Amount scales every part of this (0: the ride as it was). In four places:
--   the fish (AnimController): fits while it is ridden, and a bigger beat;
--   the rider (AnimController): one arm up with the rope, the body whipping against the fish's turns;
--   the line and the speed (RideController.drive): it rises, falls and weaves, each beat is a push, a fit checks or
--     bursts the speed;
--   the camera (WildController): a shake for each fit, a loose sway at any riding speed, a roll into turns.
-- The rider being locked to the fish's back is not here: Animation.RiderLock.
Config.Wild = {
	Amount = 1, -- all of it, times (0: off; 2: twice as wild)
	-- the fits: while ridden, the fish throws one of the landing's reactions (a buck, a thrash, a bolt, a wobble, a
	-- shudder, a startle, now and then a barrel roll) again and again. Each client works out the same ones.
	Fits = 1, -- 0: only the landing's own reaction, as before
	FitFirst = 2.6, -- the first comes this long after the landing, seconds,
	FitMin = 2.8, -- and each next one this long after the last began, from
	FitMax = 4.6, -- to
	Fit = 0.75, -- how hard, against the landing's own reaction (Animation.Wild)
	Barrel = 0.3, -- of the barrel rolls drawn, this share are kept (the rest are bucks)
	TameCalm = 0.45, -- your own fish calms by this share as its taming fills: wild when new, steadier when nearly yours
	ByTier = { Common = 0.85, Uncommon = 0.95, Rare = 1.05, Epic = 1.15, Legendary = 1.25, Mythic = 1.3, Secret = 1.35 }, -- the rarer, the wilder
	Body = 1.6, -- a ridden fish's heave, nod, sway and rock each beat, times (Animation.Body is every fish's)
	-- the rider
	Whip = 0.7, -- the rider's body bends against the fish's quick turns by this share of them: the hips are locked to the back, the chest and head are a moment behind (0: stiff)
	WhipEase = 4, -- how quickly the body catches up (lower: it trails longer)
	Rodeo = 1, -- 1: the right arm up, swinging the rope, the left on the fish; 0: both hands down
	RodeoArm = 158, -- how far up, degrees (180: straight up)
	RodeoRate = 0.8, -- the arm circles this many times a second (the hook's own whirl is Hook.RideRate)
	-- the line and the speed (the fish itself moves: the server allows it, Ride.SpeedSlack)
	Porpoise = 3.5, -- its line rises and falls: the nose this far up and down, degrees,
	PorpoiseRate = 0.42, -- this many times a second
	Weave = 2.5, -- and it weaves this far to each side, degrees,
	WeaveRate = 0.27, -- this many times a second
	BeatSurge = 0.035, -- each stroke of the tail is a push: the speed this share up and down
	FitSpeed = 1, -- a fit changes the speed: a bolt gathers (a fifth slower) and lunges (a seventh faster), the others check it by an eighth; 0: not at all
	-- the camera
	Shake = 1, -- each fit's own shake, times (Config.Shake.Presets "Fit...")
	Rumble = 1, -- the loose sway of riding, times ("Ride")
	RumbleFrom = 25, -- it starts at this speed, studs a second,
	RumbleFull = 75, -- and is whole by this
	CamRoll = 4, -- the view leans this far into a full turn, degrees
	CamRollEase = 5, -- how quickly
	BoltFov = 7, -- a bolt kicks the view this much wider, degrees,
	Pull = 0.14, -- and leaves the camera this share further back,
	PullEase = 2.5, -- which it makes up this quickly
	BuckKick = 0.3, -- a buck knocks the view up this far, studs
	BeatKick = 0.03, -- each stroke of the tail knocks it this far (0 off)
	FitBubbles = 10, -- bubbles from the tail at a fit (0 off)
	FitRush = 0.8, -- speed lines at a bolt (0 off)
}

-- The stride: a ridden fish goes in steps, left and right in turn, like an animal running (the user, 2026-11-18:
-- "Ride a dino you feel the feet step from side to side in a rhymic manner, we need something more akin to that").
-- Each stroke of the tail is one step. At the footfall the body is at its lowest; it rises and falls between, and shifts
-- over onto each step's side soon after its footfall, holding there; the rider goes with it and gives at the knees.
-- Measured from Ride a Dino 2026-11-18 (docs/reference/ride-a-dino.md, "The stride while riding"): 2.2 steps a second,
-- the dino and rider bob about a stud in a smooth wave and shift about half a stud side to side, and the camera does
-- not move with the steps at all. So the steps are seen in the fish and the rider; the camera here only takes a faint
-- pulse of them (its numbers below; the first version, before the measuring, moved it about four times as much).
-- Until then the ride's camera moved only by noise (Wild.Rumble), and the beat was one smooth wobble. Seen only: the
-- Root, the Saddle and the server's checks are untouched (AnimController, WildController).
Config.Stride = {
	Amount = 1, -- all of it, times (0: off, the smooth beat and the loose sway as before; 2: twice as much)
	-- the beat: one step each stroke of the tail
	MinRate = 1.2, -- a ridden fish takes at least this many steps a second (a giant's slow, heavy stomp),
	MaxRate = 3.2, -- and at most this many (a small fish's quick patter): its swim beat is kept in this band
	Sharp = 0, -- how hard a footfall lands: 0 a round wave (the reference's), 1 a drop that stops dead (0.65 at first)
	Hold = 0.6, -- the shift to a side: 0 a smooth swing; 1 over quickly after the footfall and held (the reference's is between)
	-- the fish (a mid-sized one; a bigger one moves more, and each kind its own way: RideStyles)
	Drop = 0.5, -- the body drops this far into each footfall and rises between, studs
	Roll = 6, -- it rolls this far onto each step's side, degrees,
	Yaw = 2.5, -- its nose swings this far to that side,
	Nod = 3, -- and dips this far at the footfall
	Style = 0.3, -- its kind's own heave, sway and rock (Animation.Body) still play under the steps, times
	-- the camera: a faint pulse only (the reference's camera doesn't step; at first 0.45, 0.35, 1.6, 0.7, 0.06, 0.25)
	Bob = 0.12, -- the view drops this far at each footfall and rises between, studs,
	Sway = 0.06, -- moves this far to each step's side,
	Lean = 0.4, -- leans this far with it, degrees,
	Dip = 0.15, -- and tips down this far at the footfall
	Kick = 0.02, -- and each footfall jolts it this far, springing back (Jump.LandKickRate)
	Rumble = 0.1, -- the loose sway of riding (Wild.Rumble, noise: the reference has none) is kept this much under the steps
	-- the rider
	Post = 1, -- the rider gives at the knees and back with each footfall and rises between (0: sits still)
	-- the sound
	Sound = 0.2, -- a soft thump at each footfall, its loudness (0: none)
}

-- The long hook (2026-11-18; the user: "add an extra camera feature plus anything else to make hooking onto a far away
-- fish feel really far away and satisfying"). A hook counts as long by the gap at the grab: none of this under From
-- studs, all of it at Full and over, so an ordinary hop is as it was (LongHookController, JumpController).
--   THE LONG SHOT (the camera): as the hook flies out it pulls back and widens, so the gap is seen; as the rider is
--     hauled in it is left behind and the view narrows hard; at the touch it holds still for a beat, then snaps wide,
--     knocked and shaken harder, and swoops in after the rider.
--   The rope's rush rises as you are hauled in, a deep thud at the touch, a bigger splash, and a word for it.
Config.Long = {
	Amount = 1, -- all of it, times (0: off)
	From = 55, -- a hook this long (studs, the gap at the grab) begins to count as long,
	Full = 110, -- and is the longest from this
	-- the long shot
	Back = 0.3, -- the camera this share further back as the hook flies out,
	Wide = 6, -- and the view this much wider, degrees,
	Narrow = 0.4, -- then the pull-in's narrowing (Jump.ReelFov) this much deeper as it hauls you in (0.7 at first: with the snap
	-- it threw the view from 70 to 104 degrees in one frame),
	Hold = 0.07, -- the camera holds still this long at the touch, seconds (0: no hold),
	LandFov = 0.2, -- and the landing's snap wider (Jump.LandFov) is this much bigger (0.5 at first),
	Kick = 0.6, -- its knock (Jump.LandKick) this much harder,
	Shake = 0.5, -- and its shake this much harder
	Leash = 0.5, -- the camera may fall this much further behind in the pull-in (Camera.ReelLeash)
	Lines = 1, -- speed lines through the pull-in, this much more
	Splash = 1, -- the landing's bubbles, this many times more
	-- the sound
	Rush = 0.55, -- the rope's rush rising as you are hauled in, its loudness (0: none)
	Thud = 0.7, -- a deep thud at the touch, its loudness (0: none)
	-- the word, from this long (studs): the longest that fits is shown
	Words = { { 70, "LONG HOOK!" }, { 95, "HUGE HOOK!" }, { 115, "MEGA HOOK!" } },
	WordTime = 1.2, -- seconds it stays
	Best = 1, -- 1: "BEST" under it when it is your longest hook this session
}

-- How long a hook of this gap counts as, 0 to 1 (Config.Long)
function Config.longOf(gap: number): number
	local l = Config.Long
	if l.Amount <= 0 or gap <= l.From then
		return 0
	end
	local u = math.clamp((gap - l.From) / math.max(l.Full - l.From, 1), 0, 1)
	return u * u * (3 - 2 * u) * math.min(l.Amount, 2)
end

-- The hook (HookController; the user, 2026-11-17: "we have the hook mechanic, you can hook onto the next fish, but
-- there's nothing actually doing that ... a harpoon gun or a grappling hook ... something that flails about in the air,
-- something that has very dynamic movements"). A small anchor on a rope in the rider's hand: whirled over the head on
-- a fish, whirled hard in the hop, thrown at the fish as the grab begins, pulled taut for the pull-in. A picture only:
-- nothing here changes the hop, the lock or the grab. Built from plain parts in code, nothing uploaded.
Config.Hook = {
	On = 1, -- 0: no hook at all
	Ride = 1, -- 1: whirled lazily over the head while you ride; 0: put away on a fish, out only in the hop
	-- what it is made of
	Segments = 12, -- cylinders in the rope (more bends smoother and costs a little more)
	Thick = 0.2, -- the rope's thickness, studs (0.45 at first (the user, 2026-11-17: "the model is too bulky and the wire is too bulky ... it flales around in the air too randomly, it should flale but not like a madman"))
	HeadSize = 0.85, -- the anchor's size, times (1: about 2.4 studs long; 1.4 at first, and its pieces were thicker)
	Outline = 1, -- 1: a thin black outline round the anchor, so it reads against the water
	RopeOutline = 0, -- 1: round the rope as well (it was, at first: an outline is as wide on screen however thin the rope, so it was most of the rope's bulk)
	RopeColor = Color3.fromRGB(122, 84, 58), -- (dark, now it has no outline: a pale rope was lost against the pale floors)
	HeadColor = Color3.fromRGB(255, 196, 46),
	HeadDark = Color3.fromRGB(64, 56, 60),
	-- how the rope moves: a chain of points with their own momentum
	Carry = 0.9, -- the rope is carried along with you by this share of your movement; the rest is the water it drags through, so it streams out behind (1: no streaming; 0: it is left behind; 0.8 at first)
	Drag = 5, -- the water takes the rope's own speed away this quickly (higher is calmer, lower whips more; 2.5 at first)
	Sink = 30, -- and it sinks, studs a second gained each second
	Stiff = 9, -- how many times a frame the rope is pulled back to its length (fewer is stretchier; at 5 the hop's rope drew half as long again as its length)
	-- the whirl on a fish
	RideLength = 5.2, -- the rope's length, studs: a little more than from the raised hand to the ring, so it bows without flapping (6.2 with the hand down; 7.5 at first)
	RideRadius = 2.6, -- the ring the anchor goes round, studs across its half (3.4 at first)
	RideRate = 0.8, -- turns a second (1 at first)
	RideLift = 6.5, -- the ring's middle is this far over you, studs (4.5 until the rider's arm went up: Wild.Rodeo)
	-- the whirl in the hop
	HopLength = 8.2, -- (13 at first: half as long again as the ring needed, and all of that spare rope flapped)
	HopRadius = 4.8, -- (7 at first)
	HopRate = 1.6, -- (2.3 at first)
	HopLift = 5,
	Wobble = 0.07, -- the ring breathes in and out by this share, once in about a turn and a half (0: a clean circle; 0.24 at first, and it rocked out of its plane twice a turn as well: that was the madman)
	Tilt = 9, -- the ring's plane is tipped this far, degrees, the tip going slowly round (16 at first)
	HeadSpin = 0.5, -- the anchor rolls about its own length this many times a turn of the whirl (2 at first)
	-- with a fish locked: it winds up
	LockRate = 1.3, -- faster by this (1.4 at first),
	LockRadius = 1.15, -- wider by this,
	LockLean = 24, -- and the ring leans this far toward the fish, degrees
	SpinEase = 5, -- how quickly the whirl changes from one of these to the next (higher is quicker)
	Swish = 0.1, -- a swish each turn in the hop, this loud (0 off)
	-- the throw
	ThrowShare = 0.2, -- the anchor flies to the fish in this share of the pull-in's time (0.4 until 2026-11-19: the reference's rope is on its dino in 0.1 s, 3 frames, and its zip you see lasts 0.37 s; ours took 0.16 s of a 0.4 s pull, leaving 0.24 s),
	ThrowMin = 0.05, -- never quicker than this, seconds,
	ThrowMost = 0.28, -- nor slower than this
	ThrowArc = 0.07, -- it rises this share of the way on its flight
	ThrowSlack = 1.3, -- the rope is this much longer than the straight line as it leaves (it whips out behind the anchor),
	TautSlack = 1.02, -- and this much once the anchor has bitten (1: dead straight)
	BiteBubbles = 12, -- bubbles where it bites (0 off),
	BiteSound = 1, -- and how loud the tick is, times (0 off)
	Retract = 0.22, -- seconds it takes to come back to the hand's whirl after a landing or a refused grab
}

Config.Lock = {
	-- How the lock picks (2026-11-18, the user: "when you hop off a dino it pretty much auto selects the one in front of
	-- you for the most part. it also switches selection often times when you press a or d ... id like to find a way to
	-- implement higher leniancy"). Read off the user's own recording of the reference (docs/reference/ride-a-dino.md,
	-- "How the ring picks"): its ring lies under the rider and takes whichever dino is nearest it, picked again all
	-- the time with no hold. Ours with Pick 2: the fish nearest the line the camera looks along, in front of you, from
	-- anywhere in the hook's reach; A and D step it to the next fish that way.
	-- The same evening, the user: "sometimes the a d function attatches to a fish thats basically behind the player or
	-- just coming up to its peripherals instead of a fish in front or where the a d or camera is aiming". The first
	-- build's line was the way you fly, and A and D turn you up to 90 degrees off the view (Ride.KeyAngle), so the
	-- fish "ahead on your line" could be beside you or behind; and a fish steered onto was held. Now the line is the
	-- camera's look, only fish in front count (FrontAngle), and a key steps across them.
	Pick = 2, -- 2: by the camera's look, in front of you, A and D step it (the reference's auto pick); 1: along the camera's aim, with the rules from Cone to Lead below (until 2026-11-18)
	LineAhead = 0.35, -- being ahead along the line counts this much against being off to its side (lower: a fish far ahead on the line beats a near one beside it; 1: a plain distance, the reference's ring)
	LineBehind = 3, -- and being behind you this much (the user, 2026-11-17: "fish near the bottom of ur screen")
	LineUp = 0.6, -- and being above or below you this much
	LineLead = 0.4, -- judged where it and you will be this many seconds on, by both speeds: a fish you are overtaking falls back, and one coming past is taken where it will be
	LineBody = 0.5, -- a fish counts as nearer by this share of half its length: a big fish is easier to pick
	FrontAngle = 60, -- only fish in front of you count: within this many degrees of where the camera looks, from you, where it is now and where it will be (LineLead), so not one beside you or coming up from behind, nor one you are leaving behind,
	FrontKeep = 20, -- and the locked fish may go this many degrees further round before it loses the lock.
	FrontAside = 110, -- A fish further round than FrontAngle but within this is beside you: taken only when no fish in front is in reach. One further round still is behind you: never newly taken, but in the last chance (LastChance) and when it is the fish you just left (LeftBack); the fish already locked keeps the lock as it slides back past you, as one beside you. (Until the second build, any fish in reach was taken when none was in front: in a test the lock sat on fish behind for a third of the time)
	StrongAside = 15, -- a fish too strong for you counts this many studs further off the line, so one you can hold wins a close call (0: no matter; A and D step to either all the same)
	LineKeep = 12, -- (8 in the first tests: two fish now and then swapped it back and forth with no key pressed) the locked fish keeps the lock until another is this many studs nearer the line (0: the reference: whichever is nearest, every look; its ring swapped two dinos side by side and back within a fifth of a second)
	LineKeepSteer = 0, -- while you turn the view, so the lock follows it at once,
	LineChosen = 200, -- and a fish A or D stepped to, or the view was turned onto, keeps the lock until another is this many studs nearer (200: until you step or turn the view again, or it leaves your reach or your front)
	LineHold = 0.12, -- never sooner than this after the lock was taken, seconds (0.08 in the first tests)
	StepEvery = 0.3, -- A or D: each press steps the lock to the next fish in front that way (the one nearest round from it), and holding steps again this often, seconds
	StepGap = 3, -- a fish must be at least this many degrees further round that way to be the next one
	SteerSeen = 25, -- the view counts as being turned while it turns faster than this, degrees a second,
	SteerKeep = 0.25, -- and for this long after, seconds
	PressAny = 1, -- 1: a press with no fish locked (or the locked one out of reach) takes the fish nearest the line anywhere in reach (one in front first), the one you left last; 0: it only flashes the reticle (until 2026-11-18)
	PressNear = 25, -- and for a press a fish whose body is this near, studs, counts wherever its middle is (a long fish under you, its middle behind: could not be hooked)
	-- The hook's reach is to the fish's whole body, not its middle (2026-11-18, the user: "it should be based on the
	-- whole fish so that large fish dont feel further than they are ... the hitbox for grabbing to the fish in the code
	-- should include the tail/the full length of the fish"). Its body is a box of its length, height and width
	-- (Config.bodyOf) round its middle, turned as it swims: from you to the nearest point of that box (Config.bodyGap),
	-- here and on the server. A 60-stud fish was 30 studs further than it looked, head or tail on.
	WholeBody = 1, -- 1: to the nearest point of the body; 0: to its middle (until 2026-11-18)
	-- The lock-on by the aim (Pick 1; Pick is 2 now). The aim is a thick ray along where the camera looks. Each
	-- free fish within Jump.GrabRange gets an allowance: half of Cone, plus the angle AimRadius (and half its own
	-- length) covers at its distance, plus FarAim by its distance. Inside its allowance it scores AngleWeight x (how
	-- far off the aim) + DistanceWeight x (its distance as a share of the range); the lowest score wins.
	-- Hugo, 2026-11-12: the fish you AIM at, far ones as easy to pick as near ones. So being far counts a third of
	-- what it did, and a far fish, small on the screen, has a margin round it that counts as on it (FarAim).
	Cone = 40, -- full angle round the aim that a far fish must be inside
	AimRadius = 8, -- the aim ray's thickness, studs
	MaxAngle = 80, -- no fish further off the aim than this, however near
	AngleWeight = 1, -- being off the aim
	DistanceWeight = 0.07, -- being far: only close calls go to the nearer fish; 0.07 is a degree and a half of aim over the whole range (0.2 until 2026-11-12, 0.35 before the range went from 85 to 130)
	FarAim = 5, -- degrees round a fish at the full range that count as aimed at it, and that much more allowance (in proportion nearer; 0: a far fish must be aimed at exactly, as before)
	-- The fish you just left swims on right under the middle of the view, so with no penalty it takes nearly every lock.
	LeftPenalty = 2, -- added to its score in the last chance: any other fish in reach wins; with none, a grab takes it back (0.5 until 2026-11-17)
	LeftBack = 1, -- 1: with no other fish to lock, the fish you just left takes the lock, wherever it is round you, so you can hop and hook straight back onto it (the user, 2026-11-17: "its now really hard to hook back onto the previous fish ... a lot of the time you want to hop back onto the same fish to farm the small period of oxygen you have if you have nowhere else to hop"). Any other fish that can be locked takes the lock from it at once; 0: only in the last chance, as before
	LeftBackAfter = 0.4, -- but not in the hop's first moment, seconds: a second press straight after the first doesn't put you back
	LeftBan = 1, -- 1: the fish you just left is not locked at all before the last chance (the user, 2026-11-17: "it still locks onto ur current fish ... too much"); 0: it may be, with LeftPenalty
	Ahead = 8, -- a fish must be this far ahead of you, the way the camera looks across the water, studs: not one under you or behind you (the same day: "or fish near the bottom of ur screen"). Not in the last chance
	AheadLead = 0.6, -- and it is judged where it will be this many seconds on, against you: a slow fish you are about to fly over doesn't count, a fast one coming up from behind does once it will be ahead
	AheadKeep = 25, -- the fish already locked may be this much further back before it is let go, studs
	Assist = 1, -- 1: with no fish under the aim, the lock takes the fish ahead of you nearest to the aim, so there is nearly always a lock while a fish ahead is in reach (2026-11-17: in a thin sea, hops flown without steering the camera found nothing to lock for two seconds and then fell back on the last chance); 0: only a fish you aim at
	AssistAngle = 70, -- and no further off the aim than this, degrees
	AssistPenalty = 1.5, -- added to such a fish's score: any fish that is aimed at beats it
	UpEase = 0.6, -- a fish above the aim counts as this much less off it ("needs to work better for ... ones that are more high up"); 1: up and down alike
	DownHard = 1.8, -- and one below the aim as this much more off it
	Lead = 0.2, -- seconds ahead a fish is aimed at, by its speed against yours ("needs to work better for fish that come by fast"); 0: where it is now
	Linger = 0.6, -- (0.45 until 2026-11-18: more leniency) seconds the locked fish keeps the lock after it has left the reach or the aim ("you keep locked onto it for a small window of time to provide slightly more leeway"); 0: it is dropped at once
	LingerReach = 1.1, -- (1.2 until 2026-11-25: with the rest) (1.12 until 2026-11-18) and in that time a grab may take it from this much further than the hook's reach (the server allows Net.RangeSlack)
	-- so the lock doesn't flicker between two fish
	-- 2026-11-11, the user after playing: the lock switched between too many fish too close together. Steadier now:
	-- Sticky 0.2 to 0.35, MinHold 0.3 to 0.45, KeepCone 1.4 to 1.6, and the two new rows below.
	Sticky = 0.35, -- another fish must score this much better to take the lock (with EdgeAim: 0.35 is 7 degrees of aim),
	MinHold = 0.3, -- and never sooner than this after the lock was taken (0.45 until 2026-11-17: "more locked and responsive"),
	KeepCone = 1.6, -- and the locked fish keeps the lock this much further off the aim than it took to win it,
	SwitchTime = 0.1, -- and the better fish must stay the better one this long first (0: at once; 0.15 until 2026-11-17)
	EdgeAim = 1, -- 1: "off the aim" is measured from the fish's nearest edge in degrees (a fish the aim passes through scores 0); 0: from its middle as a share of its own allowance (until 2026-11-11: near fish off to the side took the lock)
	FallbackRadius = 4, -- assumed fish radius if its type has not replicated
	-- The last chance (2026-11-13, with the reach that shrinks: Hugo's standing rule, a hop must still be able to
	-- reach a fish that is near). Once the fast part of a hop is over the lock takes any fish inside the reach you
	-- still have, all round, the one nearest the aim first (so a fish you do aim at still wins, and the fish you left
	-- comes last: LeftPenalty); hands off, the pull-in then takes it. You are about to sink: a fish off to the side
	-- or behind is better than none. Off a slow fish that is often the fish you left, still close behind; a fast
	-- hop has outrun it.
	LastChance = 1, -- 1: on; 0: off (only a fish you aim at, to the end)
	-- Aim for fish behind or under you (2026-12-01, the user: "if you arent aimed at a fish in front of you and youre
	-- running out of time, it should be easier to drown. you shouldnt just hook onto a fish behind you or directly below
	-- you unless your more aimed at it, slightly more difficult for normal situations but much less forgiving for fish
	-- behind or under you"). With AimBehind on: the last chance above no longer takes fish all round (the glide's rules
	-- hold to the end; the dive's own hop still takes any); the fish you just left is taken back (LeftBack) only where
	-- another fish could be, in front of the view or beside it; and a fish under you (UnderAngle) only while the camera
	-- aims at it (UnderAim). A fish locked in front keeps the lock as it comes under you: the hands-off landing flies you
	-- over it. A locked fish that slides round behind you keeps the lock only while it is under you or aimed at (in a
	-- test with the view turned aside, the throw took such fish in 4 of 9 hooks). Behind you means behind the view's
	-- look, so turning the view onto a fish behind you takes it.
	AimBehind = 1, -- 1: on; 0: as before
	UnderAngle = 55, -- a fish whose middle is more than this many degrees below level from you is under you
	UnderAim = 35, -- and is taken only while the camera's look passes within this many degrees of its middle (from the
	-- camera: at the hop's resting view a fish 25 studs straight under you is about 36 off, looking right down about 9;
	-- 2026-12-01: at 20, hands-off hops at rest landed 6 of 13, as the resting view has the fish you left 21-34 off; at 35,
	-- 12 of 12 landed and with the view turned aside none was taken behind)
	UnderBody = 0.5, -- less the angle this share of half its length covers at its distance (a big fish is easier)
	AimPress = 1, -- 1: a press with nothing locked is held to the same, and PressNear lifts a fish behind you only aimed at (the
	-- user asked 2026-11-17 and 2026-11-25 for hooking back onto the fish you left and onto a long fish under you; now
	-- both need the aim); 0: a press takes them as before
	-- (0 since 2026-11-12: in the reference nothing is marked while you ride, with dinos all round; the mark comes on
	-- once you are in the air)
	Preview = 0, -- 1: the lock shows (a fainter glow) while you ride or float, so you see what you could reach; 0: only after leaving
}

----------------------------------------------------------------------------------------------------------------------
-- The herd, shakes and wakes: how wild fish swim and keep pace, camera shakes, and the trails fish leave

-- Wild fish swim as a herd: all the same way, down the lane, at this share of the speed they are ridden at (the
-- reference: riding about 55 m a second, the herd about 46, measured off its distance counter)
Config.Herd = {
	-- The herd's pace, as a share of the land's ride pace (Config.LandPace). 0.85 of each fish's own ridden speed until
	-- 2026-11-16: slower now, so more of the herd goes past a rider and a landing takes the fish from this to its full
	-- speed under you. 0.85 again since 2026-11-19 (feel review 1, the user: "Yes, go ahead"): at 0.7 a rider was soon at
	-- the front of the fish round them, and 9 to 48% of hops (by run) landed back on the fish just left, which gives no
	-- Oxygen; at 0.85 one run's 48% came to 25%. The reference's herd swims at about 0.85 of riding speed (its counter).
	SpeedShare = 0.85,
	Ahead = 60, -- each fish heads for a point this far down the lane, at its own place across it and above the floor
	RideHeight = 12, -- a ridden fish with no dive or climb held settles at this height above the floor: in the herd
	RideHeightGain = 1.6, -- degrees of pitch for each stud it is off that height
	RideHeightPitch = 35, -- at most
	Turn = 2.5, -- how quickly a fish comes round to the way it should be heading (higher is quicker; 1.4 until 2026-11-13)
	-- The herd's own line (2026-11-13, the user: straighter, less minding of obstacles, not all in one line; the study
	-- of the reference's herd is in docs/reference/ride-a-dino.md, the build in src/server/Lib/Stream.luau). The lane's
	-- middle wanders with every bulge of its walls; the herd swims the lane's middle evened out, in a band worked out
	-- once from the built map. The numbers from here to FloorSmooth are read once, when the server starts.
	Smooth = 240, -- the lane's middle is evened out over about this many studs each way: only its long bends are left
	SpineRoom = 150, -- the herd's middle line keeps this far from the edges where the water is wide enough (else it takes the water's middle)
	EdgeGap = 12, -- the band stays this far inside where the seabed ends (a terrace or a wall)
	NeckAhead = 96, -- the band starts to narrow this far before the lane does
	BandSmooth = 120, -- and its width and its middle change no quicker than over about this many studs
	FloorAhead = 96, -- a fish is already above a step in the floor this far before it,
	FloorSmooth = 72, -- and the floor's steps are rounded off over about this many studs
	-- The big things standing in the lane (the map's BigAssets, all props that break): a wild fish collides with
	-- nothing, so its line is bent round each one, starting a long way before it. Never a swerve: nothing is decided
	-- as it swims. Until 2026-11-13 each fish looked 150 studs ahead and moved its place across at 45 studs a second.
	DodgeShare = 0.85, -- how much of a thing's circle a fish goes round (the circle is drawn round the whole thing)
	DodgeGap = 4, -- and the water it leaves between its side and that
	DodgeLength = 10, -- the bend starts this many times further ahead than it is wide (higher: gentler, earlier)
	-- (the lengths here and in Spawn's Big* are a fish's own: its species' size times its size's, Config.SizeScale.
	-- Raised 2026-11-13 with the bigger base sizes: 40 and 24 before)
	SmashLength = 80, -- (60 before the second, bigger go at the sizes) a wild fish at least this long goes round nothing: straight through, breaking it (the reference's big dinos)
	-- (the user, 2026-11-13, after the first build, where every fish under SmashLength went round: "some gentle bends,
	-- some straight through")
	StraightShare = 0.4, -- of the shorter fish, this share also go straight through (decided when the fish is made)
	BreakLength = 40, -- (32 before) a wild fish going through a thing breaks it only if it is at least this long (and its kind breaks props at all: Config.breaks, Props.WildBreaks); a smaller one swims through and leaves it whole
	-- Passing: fish swim at their own speeds, so one catches another up. Both give way a little, slowly, and drift
	-- back once past.
	GiveSide = 30, -- (18 until 2026-11-17: less bunching); the water kept between two fish side by side (6 at first: the user wanted the fish further apart; 14; then, with the bigger fish crowding, 18)
	GiveAlong = 64, -- (44 until 2026-11-17: less bunching); they start giving way when this far apart nose to tail (20 at first, then 36)
	GiveSweep = 1, -- 1: giving way looks only at fish within reach down the stream (sorted, 2026-12-01: same pushes, fewer pairs); 0: every pair
	GiveRate = 8, -- (5 until 2026-11-17: less bunching); how fast a fish moves aside, studs a second
	GiveEvery = 0.25, -- seconds between looks
	GiveHeight = 24, -- two fish give way to each other when their bodies are within this far of each other in height, studs (2 until 2026-11-17: only fish at one height did, so a slow fish, a fish of the herd and a fast one could sit one over the other: three fish in one place, which is a clump to a rider looking for the next one)
}

-- How a wild fish swims: its pace (the user, 2026-11-13: "we need it to feel like some zoom past, some go slow, some
-- huge predators come in from above and dart past you, some are slow and clunky"). Until then every wild fish swam at
-- Herd.SpeedShare of its own ridden speed and nothing else, so the herd moved as one block. Now each KIND has a
-- character (Config.FishPace), and a wild fish's speed is its own ridden speed times its character's share, times
-- its own little difference (Own), times its size's (Config.SizePace). Only wild fish: a ridden fish goes at its
-- ridden speed as ever. The swim animation needs nothing told: its beat goes by the fish's speed and its swing by
-- how hard it is speeding up, so a burst shows as one (AnimController).
--   Cruise  the herd's pace, Herd.SpeedShare (0.85: the reference's, measured). Most fish.
--   Plod    slow and clunky: a little over half speed, in lurches. You ride past them.
--   Zoom    faster than it is ridden: it comes past you from behind and goes on ahead.
--   Dart    slower than the herd, then a burst of a second or so at half as fast again, every few seconds.
--   Hunt    a big predator. It cruises high over the herd; when a player is near it stoops down into the herd, runs
--           through it at well over its ridden speed, and climbs away again.
--
-- One pace a land, in layers (2026-11-16; measured first: docs/design/herd-revamp.md). A wild fish's speed was a share
-- of its OWN ridden speed, and one land's fish are ridden at 40 to 100: neighbours closed or parted at up to 40 studs
-- a second, so the room a fish was given when it was made was gone in five seconds. Now a wild fish's speed is a share
-- of the LAND's pace (Config.LandPace), the same for every fish of its character, and each character has its own
-- height (Config.Layer): fish in one layer never close on each other, and the layers slide over one another. A
-- fish's own speed is what you get when you ride it. Hunters kept a share of their own speed until 2026-11-17 (now the land's too): they are an
-- event, high over everything.
Config.Pace = {
	Land = 1.5, -- every land's pace, times: the whole herd faster or slower (1 until 2026-11-17: "everything needs to be faster"; the herd's fish still swim at their shares of it)
	LandBlend = 240, -- the pace changes from one land's to the next over this many studs, half each side of the border
	Own = 0, -- each fish is this much faster or slower than its kind, either way (0.06 until 2026-11-16: any difference inside a layer bunches it)
	Ease = 2.6, -- how fast a fish's share of its speed changes, a second (a burst comes on in about a third of a second)
	SendEvery = 1, -- and sent again after this long whatever, seconds (0.5 until 2026-12-01, the lag hunt)
	SendTurn = 0.035, -- or when its way has turned this much (0.017, about a degree, until 2026-12-01; 0.035 is two)
	Send = 1.5, -- a wild fish's speed is sent to the clients again when it has changed this much, studs a second (0.5 before: bursts and lurches would send far more often)
	CruiseSurge = 0.1, -- a fish of the herd swims this much faster and slower than the herd's pace, either way, in a slow beat of its own: it never gains or loses ground, so the layer does not bunch, but no two fish go at quite one speed (0: every fish of the herd at exactly one pace, as from the morning of 2026-11-16, which the user found looked wrong)
	CruiseBeat = 5, -- seconds a surge and its easing take, about (each fish's own is 0.7 to 1.3 of it)
	-- Swift fish (2026-11-17, the user: "needs more variety in speed with more fast fish and some really fast ones").
	-- Until then a fish was fast only if its KIND was (Config.FishPace: few are). Now any fish of the herd may be
	-- born swift: it swims up in the fast layer at the fast ones' pace, and a few of those are bolts, far faster
	-- still. Riding one is faster too, so the fast ones are worth wrangling. Its Swift attribute says how much.
	FastShare = 0.3, -- of the herd's fish, this share are born fast (they swim at Pace.Zoom, in the fast layer). (0.22 at first: measured, 24 in 100 of the herd were, but only 2 of the 58 fish near a rider, since a fast fish soon swims out of sight)
	BoltShare = 0.1, -- and this share are bolts (0.07 at first)
	Bolt = 1.45, -- a bolt's pace, as a share of the land's (the fast ones': Pace.Zoom, 1.3). (1.8 until later on 2026-11-17, the user: "the super fast fish are still too fast. Impossible to grab when theyre that fast". Measured in land 1, whose pace is 69: the herd swims at 48, a common fish is ridden at 66 and its hop leaves at 73; a bolt at 1.8 and FastVary swam at 105 to 143, so it left a hop behind at 32 to 70 studs a second. Now 96 to 105: 23 to 32 faster than the hop. Before that: 2.4 for an hour; the user, 2026-11-17: "some are really darting past insanely quick")
	FastVary = 0.1, -- each fast fish is this much faster or slower than that, either way (0.15 until 2026-11-17: the fastest of them swam at 103 in land 1, as fast as a bolt; now 81 to 99),
	BoltVary = 0.05, -- and each bolt this much (it was FastVary for both: a bolt could come out 15% over an already fast pace)
	FastRide = 1.2, -- a fish born fast is ridden this much faster than its kind,
	BoltRide = 1.5, -- and a bolt this much
	Plod = 0.45, -- (0.58 of its own speed until 2026-11-16)
	PlodLurch = 0.12, -- and this much either way, as it paddles
	PlodBeat = 2.6, -- seconds a lurch
	Zoom = 1.3, -- (1.12 of its own speed until 2026-11-16)
	-- A darter has a place in the herd like any other. It bursts ahead of it, drifts back to it slower than the herd,
	-- and then swims with the herd until its next burst: it never gains or loses ground for good.
	Dart = 0.5, -- drifting back to its place after a burst
	DartBurst = 1.6,
	DartTime = 1, -- seconds a burst lasts
	DartRise = 7, -- and it lifts this far over its place as it bursts, so it goes over the fish ahead of it, not through
	DartEveryMin = 2.5, -- seconds in its place between bursts, from
	DartEveryMax = 6, -- to
	Hunt = 1.05, -- a hunter's pace, as a share of the LAND's pace like every other fish's (the user, 2026-11-17: "some of the fish go quite fast then stop their fast speed randomly usually when passing by a player. Need that to stop. The shark speed is also too fast to catch normally". It was 0.75 of the hunter's own ridden speed: 114 studs a second for the first land's shark after the speed pass, and 243 on its run, against a hop that leaves at 73. Now 72 there)
	HuntRun = 1.05, -- the stoop and the run through the herd: the same pace, so it no longer sprints at a player and drops back once past them (1.6 of its ridden speed until 2026-11-17). It still comes down through the herd and climbs away
	HuntHigh = 46, -- how far over its place in the herd it cruises, studs (and half its own height; never out of the water)
	HuntFall = 42, -- how fast it comes down, studs a second
	HuntClimb = 20, -- and goes back up
	HuntRunTime = 3.5, -- seconds in the herd before it climbs away
	HuntRunMost = 9, -- but with a player just ahead of it, it runs on until it is past them, this long at most
	HuntPast = 60, -- "past": this far ahead of the player, studs
	HuntEveryMin = 8, -- seconds over the herd before it may stoop again, from
	HuntEveryMax = 16, -- to
	HuntRange = 450, -- it stoops only with a player this near
	HuntApart = 900, -- and not while another hunter within this far is in the herd: one at a time
	-- The visit (the user, 2026-11-13: predators are rare where the game starts, by rarity; "some predators can come
	-- past early as a rarer event"). A player in the water with no hunter anywhere in sight is now and then sent one:
	-- a hunter of the land they are in, put in the water high up and well behind them, which stoops at once, runs
	-- past them and swims on. It is a real fish, to be hooked if you can hold it. In the deep lands a hunter is
	-- nearly always in sight, so the visit is a thing of the first lands without a rule saying so.
	VisitEveryMin = 70, -- seconds between a player's visits, from
	VisitEveryMax = 150, -- to
	VisitRetry = 20, -- seconds before the next look when a hunter was already in sight, or there was no room
	VisitBehind = 260, -- how far behind the player it is put in, studs down the lane
	VisitAside = 45, -- and how far to one side of the player's own line it comes past, at most
}
-- A wild fish's speed by its size: the small ones a little quicker, the grand ones heavy
-- (all 1 since 2026-11-16, for the same reason as Pace.Own; they were 1.08, 1, 0.97, 0.92, 0.88, 0.82)
Config.SizePace = { Tiny = 1, Normal = 1, Big = 1, Giant = 1, Huge = 1, Colossal = 1 } :: { [string]: number }
-- Each land's ride pace, studs a second: about what its middling fish is ridden at (Config.FishStats). The herd swims
-- at shares of this (Herd.SpeedShare, Pace.Plod, Pace.Zoom, the darters' bursts). A land past the list has the last.
-- (11-15, the second dive: the Underworld's, as new-lands.md's lengths assume; Config.SecondDive)
Config.LandPace = { 46, 55, 60, 65, 82, 90, 100, 104, 112, 116, 116, 116, 116, 116, 116 } :: { number }
-- The water each character keeps to, studs above the floor in open water, from and to: its whole BODY, belly to
-- back, not its middle. The slow ones low, the herd over them, the fast ones over the herd, with clear water between,
-- so the layers slide over each other without touching. A fish too tall for its layer rests on the layer's floor and
-- stands up out of it. A big fish of the herd or of the fast ones still swims higher by its length (Spawn.BigRise);
-- a plodder doesn't, it would rise into the herd. Hunters have the herd's layer and cruise Pace.HuntHigh over it.
-- (Measured 2026-11-16, with the layers set by the fish's middles and 2 studs between them: no two fish of one layer
-- ever overlapped, and every overlap left was a plodder under a fish of the herd.)
Config.Layer = {
	Plod = { 4, 12 },
	Cruise = { 14, 26 },
	Dart = { 14, 26 },
	Zoom = { 30, 42 },
	Hunt = { 14, 26 },
} :: { [string]: { number } }
export type ShakePreset = {
	Move: { number }, -- right, up, forward: studs at full strength
	Turn: { number }, -- nose, side to side, roll: degrees at full strength
	Rate: number, -- trembles a second: slow reads as heavy, quick as sharp
	In: number, -- seconds coming on,
	Hold: number, -- held,
	Out: number, -- and dying away
	Shape: number, -- how it dies: 1 evenly, 2 quick at first with a long tail
	Knock: { number }?, -- a one-way push that swings back: nose (degrees, + is up), roll (degrees), back (studs)
	KnockRate: number?, -- its swings a second
	KnockDamp: number?, -- how fast it settles (1: no swing back at all)
}

-- Camera shakes (2026-11-16, the user: "professional camera shakes"). Until then there was one shake at a time (a new
-- one replaced the old) and one pattern for all. Now any number run together and add up (src/client/Lib/Shake.luau),
-- and each moment has a character of its own: how far it moves the camera and how far it turns it, how fast it
-- trembles, how it comes on and dies away, and a push one way that swings back (a landing dips the nose). The
-- numbers are Claude's first go, to be judged by playing.
-- stylua: ignore
Config.Shake = {
	Amount = 1, -- every shake, times (0: none)
	Touch = 0.7, -- and on a phone, times this again (the same shake looks harder on a small screen held close)
	MostMove = 2.2, -- all the shakes together never move the camera further than this, studs,
	MostTurn = 5, -- or turn it more than this, degrees
	GrandLength = 60, -- landing on a fish at least this long is the heavy landing (LandBig)
	StrainFrom = 0.35, -- the rumble on a fish too strong for you starts at this strength, and reaches 1 as the meter empties
	SpeedFrom = 78, -- the tremble of speed starts at this many studs a second
	SpeedFull = 135, -- and is at its full by this
	PassRange = 75, -- a hunter or a giant going by within this far of you shakes the water,
	PassSpeed = 22, -- if it is this much faster or slower than you, studs a second,
	PassEvery = 5, -- and the same fish not again for this long, seconds
	Presets = {
		-- a landing: a sharp drop that is over in a third of a second, the nose dipping and coming back
		Land = { Move = { 0.5, 0.75, 0.1 }, Turn = { 0.5, 0.3, 1.2 }, Rate = 15, In = 0, Hold = 0.02, Out = 0.36, Shape = 2, Knock = { -1.2, 0, 0.25 }, KnockRate = 3.2, KnockDamp = 0.5 },
		-- on a giant: bigger, slower, longer: weight
		LandBig = { Move = { 0.7, 1.1, 0.2 }, Turn = { 0.9, 0.4, 1.8 }, Rate = 10, In = 0, Hold = 0.05, Out = 0.6, Shape = 2, Knock = { -2.2, 0, 0.5 }, KnockRate = 2.4, KnockDamp = 0.45 },
		-- the hop off: small and quick, the nose flicking up
		Hop = { Move = { 0.1, 0.18, 0.05 }, Turn = { 0.2, 0.1, 0.4 }, Rate = 22, In = 0, Hold = 0, Out = 0.18, Shape = 2, Knock = { 0.9, 0, -0.2 }, KnockRate = 4, KnockDamp = 0.6 },
		-- running into something: hard, thrown back, rolled
		Crash = { Move = { 1, 0.8, 0.4 }, Turn = { 1.3, 1.2, 2.6 }, Rate = 19, In = 0, Hold = 0.04, Out = 0.5, Shape = 2, Knock = { -1.5, 2.2, 0.8 }, KnockRate = 3, KnockDamp = 0.4 },
		-- thrown off a fish: slow and wide, the world turning over
		Thrown = { Move = { 0.6, 0.6, 0.2 }, Turn = { 1.5, 1, 3.5 }, Rate = 9, In = 0, Hold = 0.08, Out = 0.7, Shape = 1.5, Knock = { 2.5, 3, 0.6 }, KnockRate = 2, KnockDamp = 0.35 },
		-- a hunter or a giant going by: a swell that comes on and goes, low and slow
		Pass = { Move = { 0.3, 0.4, 0.05 }, Turn = { 0.35, 0.25, 0.9 }, Rate = 5.5, In = 0.2, Hold = 0.1, Out = 0.8, Shape = 1.5 },
		-- the fish under you becomes yours: one soft lift
		Tame = { Move = { 0.12, 0.2, 0 }, Turn = { 0.2, 0.1, 0.5 }, Rate = 7, In = 0.08, Hold = 0.05, Out = 0.45, Shape = 1.5, Knock = { 0.6, 0, -0.15 }, KnockRate = 2.5, KnockDamp = 0.5 },
		-- rumbles, held for as long as they last (In, Hold and Out are not used): a fish too strong, and top speed
		Strain = { Move = { 0.14, 0.14, 0.03 }, Turn = { 0.3, 0.25, 0.7 }, Rate = 24, In = 0, Hold = 0, Out = 0.2, Shape = 1 },
		Speed = { Move = { 0.035, 0.035, 0 }, Turn = { 0.06, 0.05, 0.14 }, Rate = 28, In = 0, Hold = 0, Out = 0.2, Shape = 1 },
		-- the wild ride (Config.Wild): one for each fit of the fish under you, and the loose sway of riding
		-- a buck: heavy, up and down, the nose thrown up
		FitBuck = { Move = { 0.25, 0.7, 0.1 }, Turn = { 0.9, 0.3, 0.8 }, Rate = 9, In = 0.05, Hold = 0.12, Out = 0.75, Shape = 1.6, Knock = { 2, 0, 0.3 }, KnockRate = 2.2, KnockDamp = 0.4 },
		-- a startle: a quick flinch
		FitStartle = { Move = { 0.3, 0.4, 0.1 }, Turn = { 0.7, 0.5, 1 }, Rate = 16, In = 0, Hold = 0.1, Out = 0.45, Shape = 2, Knock = { 1.1, 1, 0.2 }, KnockRate = 3, KnockDamp = 0.5 },
		-- a thrash: side to side, rolled over to one side and back
		FitThrash = { Move = { 0.7, 0.2, 0.05 }, Turn = { 0.3, 1.1, 1.6 }, Rate = 11, In = 0.05, Hold = 0.3, Out = 0.8, Shape = 1.4, Knock = { 0, 2.4, 0 }, KnockRate = 2.6, KnockDamp = 0.35 },
		-- a bolt: a buzz, thrown back
		FitBolt = { Move = { 0.15, 0.15, 0.5 }, Turn = { 0.4, 0.3, 0.6 }, Rate = 20, In = 0.1, Hold = 0.25, Out = 0.6, Shape = 1.5, Knock = { 0.8, 0, 0.9 }, KnockRate = 2, KnockDamp = 0.5 },
		-- a wobble (and the barrel roll): slow and wide, the world rocking
		FitWobble = { Move = { 0.4, 0.3, 0 }, Turn = { 0.3, 0.4, 2.2 }, Rate = 4.5, In = 0.15, Hold = 0.5, Out = 0.9, Shape = 1.2, Knock = { 0, 3, 0 }, KnockRate = 1.6, KnockDamp = 0.3 },
		-- a shudder: fine and fast
		FitShudder = { Move = { 0.2, 0.25, 0 }, Turn = { 0.4, 0.3, 0.8 }, Rate = 26, In = 0.05, Hold = 0.5, Out = 0.6, Shape = 1.3 },
		-- riding (a rumble, held): slow and loose, like a camera held by hand on something alive
		Ride = { Move = { 0.16, 0.2, 0.04 }, Turn = { 0.3, 0.26, 0.7 }, Rate = 5, In = 0, Hold = 0, Out = 0.3, Shape = 1 },
		-- the portal (Config.Portal, PortalController): the pull, a rumble grown with the orange, quicker as it grows
		PortalPull = { Move = { 0.9, 0.9, 0.3 }, Turn = { 1.5, 1.1, 3 }, Rate = 15, In = 0, Hold = 0, Out = 0.3, Shape = 1 },
		-- and coming out: one last shake, the nose thrown down and back as the orange fades
		PortalPop = { Move = { 0.8, 1, 0.3 }, Turn = { 1.3, 0.8, 2.6 }, Rate = 12, In = 0, Hold = 0.06, Out = 0.75, Shape = 1.6, Knock = { -2.6, 1.2, 0.6 }, KnockRate = 2.4, KnockDamp = 0.4 },
	} :: { [string]: ShakePreset },
}

-- The trail a fish leaves in the water (2026-11-16): a soft streak from its tail, as long as it is fast, so a fish's
-- speed and its line can be read from behind, and the herd shows as lines going by. On every wild and ridden fish;
-- not on the fish in a tank.
Config.Wake = {
	On = 1, -- 0: none
	Life = 0.8, -- seconds a streak lasts: its length is this times the fish's speed
	Height = 0.55, -- how tall at the tail, as a share of the fish's height (it narrows to a fifth of that)
	See = 0.65, -- how solid at the tail (0 to 1); it fades to nothing along its length (0.25 could not be seen against the bright water)
}
-- Each kind's character (a kind not listed is "Cruise"). Claude's go, by what the animal is: the round and the
-- armoured plod; the streamlined zoom; the small and the jet-propelled dart; and one or two great hunters a land hunt.
-- (The first list had 19 hunters and 23 plodders: the deep lands are nearly all Legendaries, and a quarter of the whole
-- sea was hunting. A hunter is a thing to see, so there are 12 now, and 14 plodders: 15 until the Boxfish's cut.)
-- stylua: ignore
Config.FishPace = {
	-- land 1
	Clownfish = "Dart", Cuttlefish = "Dart", Pufferfish = "Plod", SeaTurtle = "Plod", Seahorse = "Plod",
	Archelon = "Plod", PearlSerpent = "Zoom", ReefShark = "Hunt",
	-- land 2
	MorayEel = "Dart", Octopus = "Dart", CoralDragon = "Zoom", Dunkleosteus = "Hunt",
	-- land 3
	Garibaldi = "Dart", SeaLion = "Zoom", KelpWyrm = "Zoom", Dakosaurus = "Zoom", GiantSeaBass = "Plod", StellersSeaCow = "Plod", WhaleShark = "Plod", GreatWhite = "Hunt",
	-- land 4
	Barracuda = "Zoom", Xiphactinus = "Zoom", GoliathGrouper = "Plod", GalleonWhale = "Plod", HammerheadShark = "Hunt",
	-- land 5
	Dolphin = "Zoom", Swordfish = "Zoom", StormSerpent = "Zoom", GinsuShark = "Zoom", BlueWhale = "Plod", Orca = "Hunt",
	-- land 6
	Viperfish = "Dart", GiantSquid = "Dart", AuroraJelly = "Plod", Liopleurodon = "Hunt",
	-- land 7
	Anglerfish = "Plod", Mosasaurus = "Hunt",
	-- land 8
	GiantIsopod = "Plod", SeaScorpion = "Dart", BobbitWorm = "Dart", EmberSerpent = "Zoom", Megalodon = "Hunt", MoltenMegalodon = "Hunt",
	-- land 9
	GraveTurtle = "Plod", WraithEel = "Dart", HalfboneMegalodon = "Hunt",
	-- land 10
	InfernalAngler = "Plod", BrimstoneEel = "Dart", Hellmaw = "Zoom", Ringbearer = "Plod", HellfinShark = "Hunt", TheDevourer = "Hunt",
	-- lands 11-15, the second dive (NULLROOM m2; off with Config.SecondDive.On)
	-- land 11
	GutLamprey = "Dart", Hallucigenia = "Plod", GulletChimaera = "Hunt", GreatSwallower = "Hunt", Veilwyrm = "Zoom", Deepwhale = "Plod",
	-- land 12
	StarMinnow = "Dart", MeteorCrab = "Plod", CometOarfish = "Zoom", ConstellationPlesiosaur = "Hunt", RuneWhale = "Plod", Tidemare = "Zoom",
	-- land 13
	PixelFish = "Dart", WireShark = "Hunt", LoadingEel = "Plod", ErrorAngler = "Plod", WireSerpent = "Zoom", GlitchMegalodon = "Hunt", GlitchMosasaur = "Hunt", MissingWhale = "Plod",
	-- land 14
	WindupMinnow = "Dart", BrassHorseshoeCrab = "Plod", MainspringNautilus = "Dart", ShearjawEdestus = "Hunt", FurnaceLeedsichthys = "Plod", Maelstrom = "Zoom",
	-- land 15
	GoldFlakeFish = "Dart", IngotCowfish = "Plod", SolarThresher = "Zoom", SunMola = "Plod", MoltenDunkleosteus = "Hunt", Ruinback = "Plod",
} :: { [string]: string }

----------------------------------------------------------------------------------------------------------------------
-- Crashes, walls, props and landings: bumps, the wall ride, breakable props, handing a fish back, landing bubbles

-- Running a ridden fish into something solid (a wall, a step's face, a rock): it never kills (Hugo, 2026-11-11). You
-- lose speed and some Oxygen. The server decides it: a ray along the fish's nose, counted once as the nose comes up
-- against the thing (staying pressed against it costs nothing more).
Config.Crash = {
	Slow = 0.45, -- your speed drops to this share at once,
	Recover = 1.4, -- and comes back over this many seconds
	Cost = 0.1, -- of max Oxygen
	Floor = 1, -- a crash never takes Oxygen below this: it can't be what drowns you
	Cooldown = 1.5, -- seconds before another crash or smash can cost anything
	HeadOn = 0.35, -- how square on it must be (0 any touch, 1 dead straight in): sliding along a wall is not a crash
	MinSpeed = 12, -- slower than this it is a nudge, not a crash
	Reach = 2, -- the nose's ray reaches this far past where the fish's own steering stops it
	Every = 0.1, -- seconds between the server's checks of a ridden fish
	Kick = 0.35, -- the camera's jolt, studs
}

-- The wall ride (Hugo, 2026-11-12; docs/design/riding-feel.md, "The wall ride"): the edge of the map, and any wall,
-- no longer stops you. Steered into one you are turned along it and ride it like a hoverboard pushing off, keeping
-- your speed but for a share that grows with how square on you came: shallow keeps nearly all, steep loses more
-- (Loss, Curve). Dead straight in (inside HeadOn degrees of square on) you don't slide either way: you rock up the
-- wall and back down like a swing, dying away, until you steer off it. On a fish and in the hop alike (Lib/WallRide,
-- on the rider's own machine, as all the steering is); A and D, the look and the hop are untouched. The lane's edge
-- and the floor stay hard limits behind it (Lib/Course), so nothing here can take you out of the map.
Config.Wall = {
	On = 1, -- 0: the old way (slide along a wall at whatever speed is left, stopped dead when square on)
	Loss = 0.5, -- the share of your speed lost riding a wall you are steered square into (just short of the swing)
	Curve = 2, -- how the loss grows with the angle: 2 keeps 97% at 15 degrees, 88% at 30, 75% at 45, 62% at 60
	Ease = 9, -- how quickly your speed takes that share, and gets it back as you steer off (higher is quicker)
	-- The glide starts before the wall (Hugo, 2026-11-13: "approaching the wall should instantly glide you off before
	-- you hit it"). A wall is seen Look seconds of travel ahead and the way you go is bent onto its line from there,
	-- gently at first and wholly by the time you are Gap from it, so you curve along it and never touch.
	Look = 0.5, -- seconds of travel ahead a wall starts to turn you (0.12 until 2026-11-13, and the turn was made at once)
	Gap = 5, -- the water kept between your side and a wall you ride, studs (your nose, facing it square on)
	Soft = 14, -- how quickly a wall's turn and its share of your speed come on and go (higher is quicker): only a wall that is suddenly there is slowed by this, one seen coming is slower already
	Feelers = 45, -- a ray looks for walls this many degrees to each side of the way you steer, as well as along it
	Band = 1.5, -- you ride the lane's own edge this far inside it, studs
	HeadOn = 12, -- inside this many degrees of square on: the swing, no slide
	Blend = 12, -- and over this many degrees past it the slide comes in (so there is no edge between the two)
	SwingKick = 0.55, -- the swing: you go up the wall with this share of your speed,
	SwingMost = 22, -- but never further up than this, studs
	SwingRate = 0.45, -- swings a second
	SwingDamp = 0.2, -- dying away (0 never, 1 with no swing back)
	SwingPitch = 50, -- the fish's nose goes up and down with the swing by up to this, degrees (the stand-in motion)
	Lean = 14, -- and the body rolls this much away from the wall it rides, degrees (the stand-in motion)
	EdgeCost = 0, -- of max Oxygen, for running square into the lane's own edge (0: the edge is a wall ride, never a crash; anything standing in the lane is still Config.Crash)
	EdgeBand = 20, -- the server calls a wall the lane's edge when it is this near it or beyond, studs
}

-- Props (Hugo, 2026-11-13; before it, 2026-11-11: every fish broke them; the map's Lane/Props: each a Model of loose
-- boxes). Three things, all here:
--   WHO BREAKS, RIDDEN (Hugo, 2026-11-18, Config.propBreak; before it a Tank, a Breaker or a giant broke every prop):
--   by size. Small things (SmallSize: grass, stones) break for any fish and cost nothing; a bigger prop breaks for
--   a fish bigger than it, which is slowed a lot when only just bigger and hardly at all when far bigger (Slow,
--   ClearRatio); a Breaker breaks everything, never slowed, and gets Oxygen for each. A row of Config.FishStats can
--   say otherwise for one fish (Breaks = true: every prop, by the size slow-down; false: only the small ones).
--   WILD FISH still go by Config.breaks (a Tank, a Breaker or a giant: GiantVolume) and Herd.BreakLength.
--   A FISH NO BIGGER THAN THE PROP GOES THROUGH IT: stunned first (Stun), then no slow-down, no Oxygen. So does every
--   rider in the hop and the glide. A prop in your way looks solid until you touch it (a shake, and it turns see-through while you are in
--   it); a prop you pass close by is see-through while it is close; on your own screen only (PropController).
--   BREAKING: the server decides which boxes are out (PropService: the tag "PropOut" on each) and when the prop is
--   back; every player's own machine throws the boxes, fades them and takes them away. Nothing of it is solid. The
--   prop comes back when no player has been within RegenRadius of it for RegenDelay seconds.
Config.Props = {
	-- who breaks, wild (ridden: SmallSize and on, below)
	GiantVolume = 12000, -- a WILD fish whose box is this many cubic studs or more breaks props, archetype or not
	-- the same for a kind of the second dive (Home 11 or more; NULLROOM m2): they were built at full size, every one
	-- far over 12,000 (21,000 to 182,000), so only the four biggest count (Sun Mola, Solar Thresher, Missing
	-- Megalodon, Veilwyrm): with the Tanks and Breakers, 10 of 36 break props wild, about as many as in lands 1-10
	GiantVolumeSecond = 165000,
	WildBreaks = 1, -- 1: a wild fish that would break props does, when it is inside one and at least Herd.BreakLength long (0: only ridden fish)
	-- the set pieces (Lane/Set: the later lands' gates over the necks and big lit heroes, both dives; Hugo's playtest,
	-- 2026-12-07: "a lot of bigger objects aren't treated as breakable"; NULLROOM w4) are props too: they break by the
	-- same rules (by size; a Breaker breaks all), nothing steers round them or crashes on them, and they build
	-- themselves back. Every brick of one counts, its glow and smoke too (Shared/PropFolders). 0: solid landmarks that
	-- never break, as built (2026-11-19). The lane's walls, ground, barrier and seabed are never props.
	SetBreaks = 1,
	-- what one hit takes out (the server's)
	Reach = 2, -- boxes this near the fish's nose (past its own half width) are knocked
	Topple = 22, -- boxes of the same prop above the lowest one knocked, and this near across, come down with it
	MaxLoose = 60, -- the most boxes one hit knocks loose
	-- the boxes flying (each player's own machine; nothing here is solid or seen by the riding code)
	Throw = 0.7, -- a box leaves with this share of the fish's speed, along its way (each between half of this and all of it)
	Scatter = 22, -- and this fast outward from where it was hit, studs a second (each between a third and all)
	Pop = 10, -- and up to this fast upward
	Drag = 2.2, -- the water takes its speed away this quickly (higher stops sooner)
	Sink = 26, -- and it sinks, studs a second gained each second
	Spin = 320, -- turning this fast at first, degrees a second
	Hang = 0.5, -- seconds a box is in the water before it starts to fade,
	FadeOut = 0.8, -- and seconds it takes to be gone
	MaxDebris = 160, -- the most flying boxes on one screen at once (the rest just vanish)
	DebrisRange = 500, -- a prop broken further than this from your camera only vanishes, studs
	BreakBubbles = 14, -- bubbles where a prop broke (0 off),
	BreakSound = 0.45, -- and how loud its crunch is (0 off)
	-- the prop coming back (the server's; the fade-in is each machine's)
	RegenRadius = 300, -- no player within this many studs of the prop,
	RegenDelay = 3, -- for this many seconds: then it builds itself back
	RegenEvery = 0.5, -- seconds between the server's looks at the broken props
	RebuildTime = 0.6, -- seconds a box takes to fade back in,
	RebuildStagger = 0.5, -- the boxes starting over this long, not all at once
	-- seeing through props (your own screen only; Hugo, 2026-11-13, in place of the fade from 80 studs off: "it should
	-- stay solid and at full opacity until you collide with the block, at which point the camera shakes and the block
	-- goes transparent", and "when you're passing something it goes transparent if it's close to you")
	FadeTo = 0.65, -- how see-through a prop gets: Roblox Transparency (0.65 = 35% solid: Hugo's pick from the sheet, 2026-11-13; 0.8 before; 0 turns all of it off)
	FadeEase = 9, -- how quickly a prop you pass turns see-through, and how quickly any prop comes back (higher is quicker; it never jumps)
	FadeEvery = 0.1, -- seconds between looks for the props round you
	FadeForBreakers = 0, -- 0: on a fish that breaks props they stay solid-looking (something to smash); 1: they turn see-through for it too
	-- in your way: a prop ahead of you that your body would run into stays SOLID until you touch it
	PathWidth = 2, -- "in your way" is ahead of you and within your body's own half width plus this, studs, each side
	PathSlack = 4, -- and it stays "in your way" until it is this much further out (so it can't flicker at the edge)
	-- the touch: the prop turns see-through quickly while you are in it, with a shake, bubbles and a thud
	TouchEase = 26, -- how quickly the prop you ran into turns see-through (FadeEase brings it back)
	TouchSlack = 3, -- you are out of a prop when your body is this clear of it, studs
	Shake = 0.5, -- the camera is thrown this far, studs, touching a prop at ShakeAt (0 no shake; the landing's is Jump.LandShake 0.9)
	ShakeTime = 0.25, -- seconds until it has died away
	ShakeAt = 60, -- the speed that gives exactly Shake, studs a second,
	ShakeBySpeed = 0.4, -- and how much the speed counts (0 not at all; never under half of Shake nor over 1.6 times it)
	ShakeGap = 0.7, -- seconds before the next shake, so a cluster of props doesn't rattle the camera
	ShakeMin = 10, -- a prop smaller than this across its biggest side gives no shake, bubbles or thud, studs (sea grass, small stones; 0: every prop does)
	TouchBubbles = 8, -- bubbles where you ran into it (0 off),
	TouchSound = 0.5, -- and how loud the thud is (0 off)
	-- the stun (the user, 2026-11-17: "when you run into an object as a smaller fish, instead of the object just fading
	-- out as you ride into it, it needs to stunt you for a moment then fade out"). Riding a fish that doesn't break
	-- props, straight into one that is in your way: the fish is stopped against it, the prop stays solid, and only
	-- then does it turn see-through and let you on. Nothing is taken (no Oxygen). Not in the hop, not for a prop you
	-- were already passing beside (that one was see-through before you touched it), not for small things (ShakeMin).
	Stun = 1, -- 1: on; 0: the prop turns see-through at the touch, as before
	StunTime = 0.4, -- seconds you are held against it, the prop solid,
	StunSlow = 0.05, -- at this share of your speed (0: dead still),
	StunRecover = 0.5, -- and seconds your speed takes to come back after that, as the prop turns see-through
	StunShake = 0.9, -- the crash's shake at this strength, in place of the touch's (0: none)
	StunBubbles = 18, -- bubbles where you hit it (the touch's own are TouchBubbles)
	StunSpeed = 12, -- slower than this it is a nudge: no stun, studs a second
	StunGap = 1.5, -- seconds from one stun before the next can happen, so a cluster of props stops you once
	-- beside you: a prop you pass close to, and not in your way, is see-through while it is close
	SideNear = 12, -- this near your body or nearer, studs,
	SideSlack = 6, -- and it comes back once it is this much further (so it can't flicker at the edge)
	ViewNear = 5, -- a prop this near the line from your camera to you is see-through as well (the one you just went through, now between you and the camera); 0 off
	-- the loose boxes of a broken prop: see-through while they are close to you or between you and the camera
	DebrisNear = 12, -- fully (to FadeTo) this near, studs,
	DebrisFar = 30, -- not at all from this far (0: never)
	-- who breaks what, ridden (Hugo, 2026-11-18; Config.propBreak). A size is the cube root of a box's volume, studs:
	-- a fish's after its kind's BaseScale and its rolled size, a prop's from its bounding box (PropService writes it
	-- on the prop as PropSize). Sizes as measured in Studio (2026-11-18, grey-box 15): floor tiles 3-5, stones 4-7,
	-- sea grass 5-9, table coral 15-21, crates 21-35, anchors, bone pillars and fan corals 22-40, boulders, sea stacks,
	-- pillar and brain corals and tube clusters 26-51, coral trees, anemones, reef walls, masts and kelp 37-91, skulls
	-- and ribs 65-77, the hulls 80-91. Fish, at Normal size (times 0.7 Tiny to 3 Colossal): a
	-- Clownfish 8, a Sawfish 17, a Reef Shark 23, a Great White 30, a Megalodon 52, a Blue Whale 59.
	SmallSize = 12, -- a prop this size or smaller (grass, stones, tiles) breaks for any ridden fish, and slows it not at all
	-- a bigger prop breaks for a fish bigger than it. How much of its speed it keeps: Slow when only just bigger,
	-- easing up to all of it when ClearRatio times the prop's size or more (by SlowCurve: higher keeps more sooner)
	Slow = 0.5, -- the rider's speed drops to this share for a fish only just bigger (it comes back over Crash.Recover)
	ClearRatio = 2.5, -- this many times the prop's size and the fish isn't slowed at all
	SlowCurve = 1.5,
	Cost = 0.03, -- of max Oxygen for a fish only just bigger; less as it is bigger, none at ClearRatio
	-- a fish no bigger than a prop goes through it (the stun first: Stun above); a Breaker breaks every prop, never
	-- slowed and paid Oxygen for each (Archetype.Breaker)
	WildEvery = 0.3, -- seconds between a wild fish's checks while it is inside a big thing's circle
	WildNear = 300, -- a wild fish breaks a prop only with a player within this many studs (RegenRadius: farther, it is rebuilt unseen); 0: anywhere, as before 2026-12-01
}

-- Seeing through big fish (Hugo's playtest, 2026-12-07: "bigger fish such as the Ruinback, when big, completely block
-- the view with the big stuff on their back"; NULLROOM w3). Riding or in the hop, a part of a big fish (ours, wild or
-- someone else's) that is in the way of the view turns see-through on our own screen only, smoothly, and comes back
-- when it is not (BigFadeController; sums Lib/BigFade, checked offline by tools/bigfade/sums_test.luau). In the way:
-- the camera in the part's box or within Near of it, or the box across the line from the camera to our head. A part
-- is a whole piece of the export (the Ruinback's city is in its Body: the whole torso fades).
-- NOT SEEN IN STUDIO: On was 0 until a ride on a Colossal Ruinback had been looked at (the Studio check in the handoff);
-- Hugo turned it on for Update 2 on 2026-12-07 before that check: look at it in the pre-publish Studio try.
Config.BigFade = {
	On = 1, -- 1: on; 0: off, every fish as before (1 for Update 2: Hugo, 2026-12-07, "BigFade ON live")
	MinLength = 45, -- only fish this long or more, studs (the model's longest side as it swims, size included)
	Others = 1, -- 1: wild fish and other players' too; 0: only the fish we ride
	FadeTo = 0.65, -- how see-through: Roblox Transparency (0.65: Props.FadeTo, Hugo's pick for props)
	FadeIn = 0.12, -- seconds for most of the fade in (about 63%; it never jumps)
	FadeOut = 0.3, -- and back out
	Near = 2, -- the camera this near a part's box (or in it) puts it in the way, studs
	Inset = 0.5, -- each box taken this much smaller each side, studs (a mesh's box reaches a little past what shows)
	Short = 2.5, -- the line from the camera stops this far before our head, studs (the part we sit on is not in the way)
}

Config.Switch = {
	HandBack = 1.5, -- the old fish stays with its last rider's client this long, coasting, before the server takes it
}

-- The bubble burst on every landing, for everyone
Config.Burst = {
	Count = 30,
	Time = 0.6,
	Reach = 4, -- studs the bubbles fly out
}

----------------------------------------------------------------------------------------------------------------------
-- Drowning and failing: running out of Oxygen, the drown and the fade home, and what a fish does at zero

-- Out of Oxygen (and a jump that comes down on nothing, until there is a revive): no input, ends at the dock.
-- Failing (Hugo, 2026-11-18: "add failing that fades out and sends you back to the start, with all the animals
-- collected"): the drown fades to black, you wake at the dock (at your own tank with fish in hand), and every fish
-- tamed on the dive is kept, as if you had swum home (RideService toDock; AquariumService puts them in the tank).
-- The drown is shorter than before (Struggle 2.5, DrownFade 0.7 until 2026-11-18), so the fade is what you see.
-- Shorter again 2026-11-24 (the play passes: about 11 s from out of air to moving again; the user: "Fix the others";
-- until then Struggle 1.4, MissStruggle 0.6, Weak 0.9, Still 0.6, Tail 0.2, HoldBlack 0.5, FadeIn 0.8, DrownFade 1.2,
-- Fail.Ragdoll.Time 1.8).
local DROWN = { Throw = 0.8, Struggle = 0.7, MissStruggle = 0.4, Weak = 0.4, Still = 0.35, Tail = 0.1 }
Config.Death = {
	On = 1, -- 0: no failing anywhere: out of Oxygen throws you off and leaves you floating with a full meter (the sandbox's NoFail does this in Studio)
	HoldBlack = 0.25, -- seconds the black holds at the dock before it lifts, so the move home isn't seen
	FadeIn = 0.5, -- seconds the black takes to lift
	-- a jump that sank: the sinking was the struggle, so the drown that follows is short
	MissStruggle = DROWN.MissStruggle,
	MissTime = DROWN.MissStruggle + DROWN.Weak + DROWN.Still + DROWN.Tail,
	-- out of Oxygen: thrown off (when on a fish), then drowning
	Throw = DROWN.Throw,
	ThrowBack = 8, -- studs up and back
	Struggle = DROWN.Struggle, -- flailing, a steady stream of bubbles
	Weak = DROWN.Weak, -- the bubbles thin out
	Still = DROWN.Still, -- still and sinking, the last bubble
	DrownFade = 0.7, -- the fade to black, ending with the drown
	DrownTime = DROWN.Throw + DROWN.Struggle + DROWN.Weak + DROWN.Still + DROWN.Tail, -- less Throw when not thrown
	-- Never drowning above the water (the user, 2026-11-23: "make sure theres no errors where the player floats above
	-- the water"; tools/studio/fail_eat_check.py drown). Client only: the loose body (FailController) and the drown
	-- after it (DeathController). 0: as before (the water held the body up in the air too, and the drown went on
	-- from wherever it lay, above the surface or on the strip)
	UnderWater = 0, -- 0 in the file until its play check passes (tools/studio/fail_eat_check.py sets it in the place)
	-- the loose body: the water holds it up and slows it only under the surface (Depth.SurfaceY), full gravity above
	-- it; it may break the surface by this many studs at most (a soft ceiling: its rise braked to stop there)
	Breach = 2,
	BreachBrake = 120, -- studs a second each second the rise is braked by on the way to that ceiling
	-- near the top the water holds it up less, so it is under Oxygen.SurfaceY by the time its joints are back: the
	-- hold (Fail.Ragdoll.Float) falls to this share of itself at Oxygen.SurfaceY, from TopBand studs under it
	TopHold = 0.5,
	TopBand = 6,
	-- a throw this near the surface (studs under Depth.SurfaceY) goes less up and more back: at the surface it
	-- leaves flat, down by ThrowDown of its speed
	ThrowShape = 25,
	ThrowDown = 0.15,
	-- the drown under the water: its body's root kept this many studs under Oxygen.SurfaceY (so the head is under it
	-- too), eased there over SinkIn seconds from where the joints came back (never a snap)
	UnderBy = 3.5,
	SinkIn = 0.6,
	-- the hand-over from the loose body to the drown: the drown waits for the joints to be back (the "Ragdoll"
	-- attribute gone) at most this many seconds before it moves the body, carries the body's own speed on, dying
	-- away at this rate a second, and turns it upright over Upright seconds
	HandWait = 0.5,
	Carry = 3,
	Upright = 1,
	-- the strip: a body over ground that stands above the water (the dock) is moved out to open water at this many
	-- studs a second, and a body heading for it within StripLook seconds is stopped short of it
	StripOut = 14,
	StripLook = 0.5,
	StripDepth = 6, -- a body more than this many studs under Depth.SurfaceY is never near the strip (no looking)
	WetBand = 1, -- studs over which the water's hold and drag fade out at the surface (centred half a stud over it)
	-- after the move home (RideService.toDock): the body is held home, never read as diving in, until the server sees it
	-- within HomeNear studs of home, or HomeSettle seconds have gone (positions the player's machine sent before the move
	-- can still arrive under lag and put it back in the water: the float after a death, 2026-11-30)
	HomeSettle = 3,
	HomeMin = 1.2, -- and a look at it counts only this long after the move (plus twice the player's ping)
	HomeNear = 12,
}

-- Death looks (NULLROOM f2, 2026-12-06; Hugo picks): three trial looks over a lost run, on the victim's screen only
-- (Controllers/DeathLookController; docs/design/death-looks.md, pictures in ~/Pictures/Ride a Fish/death-anims).
-- 0: today's look. Drown 1 an iris closing on the head with a last bubble; Miss 1 a flash, the colour drained and a
-- "?!" (a hop onto nothing); Eaten 1 jaws of teeth snapping shut over the screen (a Chomp or a Gulp). Read live.
Config.DeathLooks = { Drown = 0, Miss = 0, Eaten = 0 }

-- What a fish does when the meter hits 0 under you (Hugo, 2026-11-19, task e1: "as soon as it hits 0 either getting
-- eaten or thrown off. Be creative for fishes and what they would do. Give low-tier fishes just the throwing off").
-- RideService picks the outcome (Config.failOf), holds the rider on the fish in the "Failing" state for its Time,
-- then ends it: End "Throw" throws you off into the drown above (Config.Death), End "Taken" is the fail itself: you are
-- gone (in a mouth, dragged down, pinned) and it fades to the fail screen and the dock. Every client plays it from the
-- Fx "Fail" (Controllers/FailController): the fish's motion, the rider on it, the camera, and a sound hook (Sound: a
-- name in Lib/Fx's placeholders; Hook: the name the partner's real animation and sound will go by). Stand-ins: the
-- fish's root is moved and the rider slid on its saddle, nothing authored yet. Claude's first numbers, not judged in play.
--   Throw  the low tiers' only one: the plain buck, at once (Time 0), you are flung up and back (Death.Throw)
--   Chomp  turns on you: rears up, you tumble into its mouth, it snaps shut and shakes its head (the jaws close the screen)
--   Gulp   an angler's lure flares and draws the eye, then the mouth opens under it and swallows you
--   Wrap   arms close round you and it dives, dragging you down into the dark
--   Roll   a giant rolls over with a heavy splash and bucks you off its back
--   Flip   a ray flips over and you drop off its back
--   Shell  a turtle tucks in and shakes you off its shell
--   Coil   a serpent coils round itself, faster and faster, and flings you out
--   Pin    a crawler dives to the floor and pins you under it
Config.Fail = {
	On = 1, -- 0: every fish throws you off at once (the old out of Oxygen)
	-- the words on the fail screen (the Bubble letters: Kit.failWords, FailController): the plain run-out's, and the
	-- small line under any of them when the dive's catch comes home with you. An outcome's own are its Text below; a
	-- "Throw" ending shows its Text in place of Breath
	Breath = "OUT OF BREATH!",
	Safe = "YOUR CATCH IS SAFE",
	-- the colour of each line's letters and the deep one its outline and shadow are made from (Hugo's pick, 2026-11-22:
	-- "Use the bubble text option", a colour an outcome, the sheet's own). Breath: the plain run-out; the outcomes by
	-- name; Config.failColours gives them for the words on screen
	Colours = {
		Breath = { Color3.fromRGB(72, 204, 255), Color3.fromRGB(18, 96, 208) },
		Throw = { Color3.fromRGB(255, 170, 60), Color3.fromRGB(214, 82, 16) },
		Chomp = { Color3.fromRGB(255, 86, 86), Color3.fromRGB(150, 14, 34) },
		Gulp = { Color3.fromRGB(206, 120, 255), Color3.fromRGB(98, 30, 170) },
		Wrap = { Color3.fromRGB(132, 120, 255), Color3.fromRGB(44, 30, 140) },
		Roll = { Color3.fromRGB(70, 220, 200), Color3.fromRGB(10, 120, 130) },
		Flip = { Color3.fromRGB(110, 190, 255), Color3.fromRGB(30, 90, 190) },
		Shell = { Color3.fromRGB(120, 226, 96), Color3.fromRGB(24, 122, 52) },
		Coil = { Color3.fromRGB(232, 232, 70), Color3.fromRGB(150, 140, 10) },
		Pin = { Color3.fromRGB(255, 140, 96), Color3.fromRGB(150, 50, 20) },
	} :: { [string]: { Color3 } },
	-- and of the two lines that are no outcome, by their words (DeathController's and HudController's; they were not
	-- on the sheet: pink and silver are Claude's). Any other words take Breath's
	WordColours = {
		["MISSED THE FISH!"] = { Color3.fromRGB(226, 234, 255), Color3.fromRGB(84, 100, 168) },
		["TOO STRONG!"] = { Color3.fromRGB(255, 104, 176), Color3.fromRGB(168, 16, 96) },
	} :: { [string]: { Color3 } },
	-- these tiers only ever throw you off (Hugo: "give low-tier fishes just the throwing off")
	LowTiers = { Common = true, Uncommon = true } :: { [string]: boolean },
	-- (task f3, 2026-11-19: longer, so each reads in full; Loose: seconds in that the rider comes off the fish, a real
	-- ragdoll from then on, Fail.Ragdoll)
	-- stylua: ignore
	Outcomes = {
		--         seconds held  loose          how it ends       on the fail screen         placeholder sound   for the real ones
		Throw = { Time = 0,   Loose = 0,    End = "Throw", Text = "THROWN OFF!",   Sound = "Splash", Hook = "FailThrow" },
		Chomp = { Time = 2.3, Loose = 0.35, End = "Taken", Text = "EATEN!",        Sound = "Chomp",  Hook = "FailChomp" },
		Gulp  = { Time = 2.5, Loose = 0.95, End = "Taken", Text = "GULPED!",       Sound = "Chomp",  Hook = "FailGulp" },
		Wrap  = { Time = 3.0, Loose = 0.25, End = "Taken", Text = "DRAGGED DOWN!", Sound = "Rumble", Hook = "FailWrap" },
		Roll  = { Time = 1.7, Loose = 0.6,  End = "Throw", Text = "ROLLED OFF!",   Sound = "Splash", Hook = "FailRoll" },
		Flip  = { Time = 1.5, Loose = 0.6,  End = "Throw", Text = "FLIPPED OFF!",  Sound = "Splash", Hook = "FailFlip" },
		Shell = { Time = 1.6, Loose = 1.05, End = "Throw", Text = "SHAKEN OFF!",   Sound = "Pop",    Hook = "FailShell" },
		Coil  = { Time = 1.9, Loose = 0.2,  End = "Throw", Text = "FLUNG OFF!",    Sound = "Rumble", Hook = "FailCoil" },
		Pin   = { Time = 2.4, Loose = 0.45, End = "Taken", Text = "PINNED!",       Sound = "Rumble", Hook = "FailPin" },
	} :: { [string]: { Time: number, Loose: number, End: string, Text: string, Sound: string, Hook: string } },
	-- The rider comes off as a real Roblox ragdoll (Hugo, 2026-11-19: "THROW the player FURTHER, and make him RAGDOLL
	-- against objects"): the server swaps the body's joints for BallSocketConstraints (RideService), the rider's own
	-- machine owns its physics: the throw, the water's hold and drag, the fish's grabs (FailController). It collides
	-- with the map, the props and the fish. After a throw it flies Time seconds, then gets its joints back for the drown.
	Ragdoll = {
		On = 1, -- 0: no ragdoll (the old scripted throw)
		Time = 1.3, -- seconds loose before the drown's struggle (an outcome that ends in the throw)
		Throw = 80, -- studs a second the plain throw leaves at (the old one went 8 studs in all)
		Spin = 7, -- radians a second it tumbles as it leaves
		Float = 0.8, -- share of gravity the water holds up
		Drag = 1.1, -- share of its speed the water takes a second (and of its spin)
		Friction = 6, -- the joints' stiffness: a body with some weight, not a doll of string
		Pull = 30, -- how quickly a grab (an arm, a jaw, a coil) pulls the part it holds to its place (Responsiveness)
		PullForce = 900, -- and how hard, per unit of the body's mass (the lag and the weight come from this)
		HitSpeed = 14, -- studs a second against the fish that count as a hit (bubbles, a knock)
	},
	-- The camera of a fail: one smooth move to the outcome's shot (FailController's SHOTS) over this many seconds, then held
	CameraTime = 1.1,
	-- "Taken": the fade to the fail screen after Time, then black for Tail before the dock
	TakenFade = 0.7,
	TakenTail = 0.2,
	-- Eaten for real (the user, 2026-11-23: "make sure theres no un-natural movements and the player ends up in the
	-- right position to get eaten"; offline table tools/studio/fail_mouth_table.py, the check fail_eat_check.py).
	-- Client only (FailController), three dials, each 0: as before.
	-- The mouth (and an angler's lure) found on the fish's own model, from its jaw parts (or its head's, with none)
	-- at rest, in its root's space and at its size; 0: the old guess off its box (0, -0.05 H, -0.47 L), up to 10 studs
	-- inside a big shark's skull
	MouthFromModel = 0, -- 0 in the file until its play check passes (tools/studio/fail_eat_check.py sets it in the place)
	-- The body taken into the mouth by the jaws' pull (never moved there by hand): the pull starts earlier, the fish's
	-- other solid boxes near the way in go off with the mouth's, and the bite and the swallow wait (a little) for the
	-- body to be there
	Arrive = 0, -- 0 in the file until its play check passes (tools/studio/fail_eat_check.py sets it in the place)
	ArriveNear = 1.5, -- studs from the mouth the body's middle must be at the bite (and from the throat, swallowed)
	ArriveWait = 0.35, -- the most seconds the bite and the swallow wait for it, all told
	-- (the wait is the fish's clock slowed, never stopped: from ArriveLead seconds before the bite or the swallow it
	-- eases down to ArriveRate of its pace, at ArriveEase a second, and back up as the wait runs out or the body is there)
	ArriveLead = 0.12,
	ArriveRate = 0.15,
	ArriveEase = 12,
	-- the swallow's hide waits for the body to be in the mouth or down the throat, at most HideLate seconds of the
	-- outcome (inside the server's time: the swallow + ArriveWait + this is under the Chomp's and the Gulp's Time),
	-- and once out of sight it is held there at HidePull (Responsiveness), so the fish's turn away does not leave it
	-- (a Chomp's jaws hold at HidePull from the bite on, so its head shake does not swing the body out of the mouth)
	HideLate = 0.25,
	HidePull = 80,
	ChompGrab = 0.95, -- seconds into a Chomp its jaws' pull begins (1.12 before; Gulp's suction stays at 1.0)
	ChompGrabFrom = 8, -- and how quickly it pulls at first (Responsiveness), growing to the old 22 by 1.12
	ClearAround = 2, -- the fish's solid boxes this near the way from its mouth to its throat (studs past their own size) go off too
	-- The fish's own moves smoothed: the turn round to you eased in and out gently and, for a fish longer than
	-- TurnLength studs, slower (up to TurnStretch times as long: its nose swept round at hundreds of studs a
	-- second); its rise kept under the surface; and after the bite the head shake and the swim on eased in over
	-- these seconds (they began at full speed on the frame it bit)
	Smooth = 0, -- 0 in the file until its play check passes (tools/studio/fail_eat_check.py sets it in the place)
	TurnLength = 40,
	TurnStretch = 1.5,
	ShakeIn = 0.15,
	OnIn = 0.4,
	-- (with MouthFromModel) The mouth of a fish whose model the rule cannot read, put by hand: in its root's space, as
	-- shares of its box (width, height, length), from the painted mouth (tools/studio/fail_mouth_table.py)
	-- stylua: ignore
	MouthAt = {
		TheDevourer = { 0, -0.038, -0.269 }, -- horns hang from its lower jaw inside the Jaw part: the jaw's box ran 11 units down, the mouth 5 studs low
		Helicoprion = { 0, -0.235, -0.386 }, -- no jaw part, and the tooth whorl under the Head part stretches the head's box down: 2.9 studs low and back
		Livyatan = { 0, -0.33, -0.39 }, -- a long thin lower jaw hinged far back, its teeth along the front half: the jaw's middle was 2.8 studs behind
	} :: { [string]: { number } },
	-- An eater too small to take the rider throws them off instead (Config.failOf): a Chomp or Gulp fish of a kind in
	-- EatMin shorter than its row, studs of its own length at its size. 0: off, every eater eats.
	EatSmall = 0, -- 0 until the play check passes (tools/studio/fail_eat_check.py sets it in the place)
	-- (only kinds whose jaw cannot take a rider head first at a size they come in, from
	-- tools/studio/fail_mouth_table.py: the length at which the jaw opens 1 stud and is 2 wide, up to the half stud;
	-- none for the jawless heads, whose room is a guess)
	-- stylua: ignore
	EatMin = {
		MorayEel = 24, -- its jaw is 1.9 wide on a Tiny (22.8 long); 2 wide from 23.6
	} :: { [string]: number },
	-- by creature first (Rare and up; a Common or Uncommon here is thrown off all the same)
	-- stylua: ignore
	ByCreature = {
		-- the eaters: every Predator (by its archetype, below), and these with the teeth for it
		MorayEel = "Chomp", HammerheadShark = "Chomp", Viperfish = "Chomp", GoblinShark = "Chomp", FrilledShark = "Chomp",
		Dakosaurus = "Chomp", Helicoprion = "Chomp", Livyatan = "Chomp", Kronosaurus = "Chomp", MoltenMegalodon = "Chomp",
		HalfboneMegalodon = "Chomp", BobbitWorm = "Chomp", Hellmaw = "Chomp", Otodus = "Chomp", GinsuShark = "Chomp",
		-- the swallowers: a lure, or a mouth that takes things whole
		Anglerfish = "Gulp", SkullAngler = "Gulp", InfernalAngler = "Gulp", GoliathGrouper = "Gulp", Xiphactinus = "Gulp",
		-- arms
		Kraken = "Wrap", Octopus = "Wrap", GiantSquid = "Wrap", AuroraJelly = "Wrap",
		-- giants and whales
		BlueWhale = "Roll", GalleonWhale = "Roll", VoidWhale = "Roll", PhantomWhale = "Roll", StellersSeaCow = "Roll",
		Shonisaurus = "Roll", GiantSeaBass = "Roll", HumpheadWrasse = "Roll", Dolphin = "Roll", AbyssalWatcher = "Roll",
		Elasmosaurus = "Roll", Swordfish = "Roll", LeopardShark = "Roll", WhaleShark = "Roll",
		-- rays
		MantaRay = "Flip", ElectricRay = "Flip", GraveRay = "Flip", CinderRay = "Flip", Totality = "Flip",
		-- the second dive's 36 (docs/design/new-fish-struggles.md; Hugo OKed the table 2026-12-06). The four restyles
		-- (WireShark, WireSerpent, GlitchMegalodon, GlitchMosasaur) have what their base fish gets
		-- (tools/redzone/new_fish_rows.luau checks every row against the note). "Throw" is the plain throw, on purpose:
		-- without the row a giant would Roll and a Predator Chomp
		HeartbeatRay = "Flip", EclipseManta = "Flip", BufferingRay = "Flip",
		GutLamprey = "Chomp", GulletChimaera = "Chomp", ShearjawEdestus = "Chomp", SolarThresher = "Chomp",
		MoltenDunkleosteus = "Chomp", WireShark = "Chomp", GlitchMegalodon = "Chomp", GlitchMosasaur = "Chomp",
		GreatSwallower = "Gulp", ErrorAngler = "Gulp",
		NebulaOrthocone = "Wrap", MainspringNautilus = "Wrap",
		ConstellationPlesiosaur = "Roll", MissingWhale = "Roll", FurnaceLeedsichthys = "Roll", SunMola = "Roll",
		RuneWhale = "Roll", Ruinback = "Roll", Deepwhale = "Roll",
		BrassHorseshoeCrab = "Shell", IngotCowfish = "Shell",
		CometOarfish = "Coil", LoadingEel = "Coil", Maelstrom = "Coil", Veilwyrm = "Coil", WireSerpent = "Coil",
		Hallucigenia = "Pin", MeteorCrab = "Pin",
		StarMinnow = "Throw", PixelFish = "Throw", WindupMinnow = "Throw", GoldFlakeFish = "Throw", Tidemare = "Throw",
		-- shells
		Archelon = "Shell", GraveTurtle = "Shell", Ringbearer = "Shell",
		-- serpents
		PearlSerpent = "Coil", KelpWyrm = "Coil", StormSerpent = "Coil", LanternLeviathan = "Coil", Basilosaurus = "Coil",
		EmberSerpent = "Coil", WraithEel = "Coil", BrimstoneEel = "Coil", BoneLeviathan = "Coil", CoralDragon = "Coil",
		-- crawlers
		Anomalocaris = "Pin", GiantIsopod = "Pin", SeaScorpion = "Pin",
	} :: { [string]: string },
	-- then by archetype, then a giant (Angry.GiantLength) rolls, then by body type (Shared/RideStyles' names)
	ByArchetype = { Predator = "Chomp" } :: { [string]: string },
	ByStyle = { Snake = "Coil", Glider = "Flip", Crawler = "Pin", Jetter = "Wrap" } :: { [string]: string },
	Default = "Throw",
}

-- The colours of a fail line's bubble letters (Config.Fail.Colours), by the words on screen: the letters' own, and
-- the deep one their outline and shadow are made from
function Config.failColours(text: string): (Color3, Color3)
	local f = Config.Fail
	local pair = f.WordColours[text]
	if not pair and text ~= f.Breath then
		for kind, def in f.Outcomes do
			if def.Text == text then
				pair = f.Colours[kind]
				break
			end
		end
	end
	pair = pair or f.Colours.Breath
	return pair[1], pair[2]
end

-- The outcome for a fish (Config.Fail): its name. `style`: its body type's name (RideStyles.nameOf), if known.
-- `length`: the fish's own length at its size, studs (nil: its kind's, at Normal), for Fail.EatMin.
function Config.failOf(fish: FishType, style: string?, length: number?): string
	local f = Config.Fail
	if f.On == 0 or f.LowTiers[fish.Tier] then
		return "Throw"
	end
	local kind = f.ByCreature[fish.Id]
	if not kind then
		for name in string.gmatch(fish.Archetype or "", "[^,%s]+") do
			kind = f.ByArchetype[name]
			if kind then
				break
			end
		end
	end
	if not kind and fish.Size.Z >= Config.Angry.GiantLength then
		kind = "Roll"
	end
	if not kind and style then
		kind = f.ByStyle[style]
	end
	kind = kind or f.Default
	-- (too small to take you: it throws you off, Fail.EatSmall and EatMin)
	local least = f.EatMin[fish.Id]
	if (kind == "Chomp" or kind == "Gulp") and f.EatSmall ~= 0 and least and (length or fish.Size.Z) < least then
		kind = "Throw"
	end
	return if f.Outcomes[kind] then kind else "Throw"
end

----------------------------------------------------------------------------------------------------------------------
-- The sandbox and admin: the Studio test tools (the feel log and the sandbox) and the admin panel

-- The movement sandbox (Studio only; docs/sandbox.md): for play-testing the ride, the jump and the camera. The flags can
-- be switched in its panel (N) while playing.
-- The feel log (Studio only; the user, 2026-11-17: "How can we go about getting you to understand this the best").
-- Every hop is written to the Output as one "[FeelHop]" line: when the lock first took a fish and how often it changed,
-- how the pull-in began and how long it took, the server's answer, every press and what it did. And a black box of the
-- last few seconds: press M and it is written out ("[FeelMark]"), and numbers come up over the fish near you: press the
-- number of the one you WANTED ("[FeelPick]"; 0: none of them). Controllers/FeelLogController; docs/design/sling.md.
Config.FeelLog = {
	On = 1, -- 0: off (it is never on outside Studio)
	BoxTime = 5, -- seconds the black box keeps
	SampleEvery = 0.1, -- seconds between its samples
	PickTime = 6, -- seconds the numbers stay up after a mark
	PickCount = 6, -- how many fish get a number (the nearest; the locked fish always gets one)
}

Config.Sandbox = {
	On = true, -- in Studio, start with the sandbox on
	-- (both off since 2026-11-18, so the ticks and the fail are seen in Studio; N's panel switches them on again)
	NoFail = false, -- a jump that sinks, or a meter that empties, leaves you floating instead of drowning, and floating never sends you to the dock
	EndlessAir = false, -- Oxygen doesn't drain (turn it on to ride anywhere without the drain)
	StartS = 130, -- R puts you back here: studs down the lane from its start, or further down, at the first place
	StartRoom = 34, -- with this much water above the herd, so a jump has room to rise
	Tag = 0, -- 1: the sandbox's two boxes in the top left (its keys, a jump's numbers); 0: none (the user, 2026-11-26: "get rid of the sandbox ui in the top left corner"). The keys and N's panel stay
}

-- The admin panel for playtesting (key P; AdminService, docs/sandbox.md "The admin panel"). Open to everyone in
-- Studio, and in a live server to the place's owner and these user ids. The server checks it on every action.
Config.Admin = {
	On = 0, -- 0: there is no panel and no remote for anyone, in Studio or live (the user, 2026-11-25: not in the main game); 1: on
	Users = {} :: { number }, -- user ids allowed besides the owner
	Owner = 1, -- 1: the place's owner (a user, or a group's owner) is allowed; 0: only the list
	Maxes = { 200, 500, 2000, 4500, 8000 } :: { number }, -- the max Oxygen buttons (past 2000: the extra thin rings)
	Coins = { 1000, 100000 } :: { number }, -- the coin buttons
	-- Hugo's rich playtest (NULLROOM t1, 2026-12-07), STUDIO ONLY: Workspace's "TestRich" 1, set in Edit before Play,
	-- opens this panel (On 1 for that Play) and starts each player rich (AdminService.rich): Oxygen past the most any
	-- fish in lands 1-15 needs (3.744e12, a Colossal Rainbow Ruinback, at 2026-12-07's numbers), these coins and every
	-- sub. Endless air stays the panel's switch. Never with SaveReal (the real save). Nothing here is read live.
	Rich = { Oxygen = 1e13, Coins = 1e15 },
	TestRich = false, -- set below, never by hand
}
-- (Studio only, as Config.SecondDive's switch; pcall'd: the offline Lune checks have no RunService or workspace)
local testRich = pcall(function()
	assert(
		game:GetService("RunService"):IsStudio()
			and workspace:GetAttribute("TestRich") == 1
			and workspace:GetAttribute("SaveReal") ~= true,
		"not a rich playtest"
	)
end)
if testRich then
	Config.Admin.On = 1
	Config.Admin.TestRich = true
end

----------------------------------------------------------------------------------------------------------------------
-- The leaderboards: three boards in the hub, who is on them, and where they stand

-- The hub's leaderboards (Hugo, 2026-11-25: "Make stylised leaderboards in this style, but fitting the aquatic theme";
-- NULLROOM task l1; docs/design/leaderboards.md). LeaderboardService keeps the lists, BoardController builds the boards
-- on each player's own machine from Shared/Boards, UI/BoardPanel writes on them. Read live, except Global, Store and List.
Config.Boards = {
	On = 1, -- 0: no boards, nothing stored, and the old blank slate (Replaces) stays
	Replaces = { "Earners" }, -- stations of the hub that the boards stand in place of: taken out while the game runs (the place keeps them)
	-- where they stand: the middle of the row on the hub's floor (Dock.HubFloor), along the wall right of the dive gate
	X = -78, -- studs from the floor's middle line, the sea ahead of you and minus to the right
	Z = 39, -- studs in from the floor's edge at the sea
	Face = 180, -- which way the whole row faces: 0 the sea, 180 straight into the hub, less: turned towards the hub's middle
	Pitch = 12.9, -- studs from one board's middle to the next; 12.9 is the least (Boards.least), more makes the posts wider
	Scale = 1, -- every size times this
	Hide = 420, -- past this the boards are taken out of the world
	ScrollNear = 24, -- studs within which the list can be scrolled (further off a finger on it turns the camera)
	-- what they list
	Keep = 50, -- places kept on each board (100 is the most Roblox hands over at once)
	Rows = 8, -- places seen at once; the rest is scrolled to
	HideUsers = {} :: { number }, -- user ids never listed and never stored (developers, admins)
	-- the timing and the limits
	Refresh = 60, -- seconds between two looks at the stored lists
	Watch = 5, -- seconds between looks at this server's own players
	WriteEvery = 120, -- a player's new number is stored at most this often, seconds (and as they leave)
	WriteGap = 0.5, -- seconds between two writes of a server
	Reserve = 5, -- a write waits while the game has this few left to spend (Roblox's own limit)
	Backoff = 30, -- seconds a board waits after a failed request; doubled each time, to BackoffMost
	BackoffMost = 600,
	Stale = 600, -- a stored list older than this (the store is down) gives way to this server's own players
	AskGap = 2, -- the least seconds between two asks for the lists from one player
	-- Global 1: a board whose number is saved (its Saved part is on in Lib/SaveParts) lists every player of the game;
	-- while saving is off, and 0: this server's players only, and the board says so
	Global = 1,
	Store = "Boards1_", -- the stored lists' names: this and the board's Id. A new name starts the boards again
	-- Id; Title and Line, what it is called and the small words under it; Attribute, the player attribute it reads
	-- (none: LeaderboardService's own way); Saved, the save part (SaveParts) its number is kept in; Scale, whole steps
	-- to one (10: tenths are kept); Money, written with a $; Unit, the word under each
	-- number; Emblem, the icon at the board's head (Shared/Boards)
	List = {
		{
			Id = "Oxygen",
			Title = "TOP OXYGEN",
			Line = "biggest max Oxygen",
			Unit = "OXYGEN",
			Attribute = "MaxOxygen",
			Saved = "Oxygen",
			Scale = 1,
			Money = 0,
			Emblem = "Bubble",
			On = 1,
		},
		{
			Id = "Collectors",
			Title = "TOP COLLECTORS",
			Line = "fish looks in the Index",
			Unit = "LOOKS",
			Attribute = "",
			Saved = "Index",
			Scale = 1,
			Money = 0,
			Emblem = "Book",
			On = 1,
		},
		{
			Id = "Earners",
			Title = "TOP EARNERS",
			Line = "tank coins a second",
			Unit = "A SECOND",
			Attribute = "Income",
			Saved = "Tank",
			Scale = 10,
			Money = 1,
			Emblem = "Chest",
			On = 1,
		},
		{
			Id = "Deepest",
			Title = "DEEPEST DIVERS",
			Line = "furthest dive, metres",
			Unit = "METRES",
			Attribute = "BestMetres",
			Saved = "Best",
			Scale = 1,
			Money = 0,
			Emblem = "Anchor",
			On = 0, -- a client moves its own character, so this number is the easiest to cheat (docs/reviews/code-audit)
		},
	},
}

----------------------------------------------------------------------------------------------------------------------
-- Analytics: what the game tells Roblox's analytics (docs/design/analytics.md; the user, 2026-11-30)

-- Server/Services/Analytics.luau: coins and Oxygen in and out, the deepest land, fails by land, shop opens, the first sale
-- and purchase. Roblox only counts a published game; in Studio each send prints "[Analytics]". LessonService's onboarding
-- funnel has its own dial (Lesson.Count).
Config.Analytics = {
	On = 1, -- 1: sends; 0: nothing is sent or printed
}

----------------------------------------------------------------------------------------------------------------------
-- The deposit card (the user, 2026-12-01: "add a ui for depositing fish instead of just clicking on the tank, making it
-- way more clear that the player should deposit, showing the rewards of the deposit in their face straight away";
-- docs/design/funnel-2026-12-01.md, section 1): home from a dive with fish in the hands, a card shows them with what
-- each earns, the total a second, and one PUT IN TANK (UI.DepositCard, DepositController; AquariumService's Action
-- "Deposit"). A new player's first deposit pays a bonus (LessonService)
Config.Deposit = {
	Card = 1, -- 1: the card comes up on the dock after a dive that brought fish home (0: only the tank's popup, as before)
	CardMost = 0, -- how many times a session it comes up by itself (0: after every dive with fish in the hands)
	Anywhere = 1, -- 1: the card's PUT IN TANK works anywhere on the dock (0: only near one's own tank, as the popup)
	FirstBonus = 100, -- coins on a new player's first deposit, once an account (the opening lesson's; 0: none). The first aura's price
}

-- The end of a dive (the GREAT DIVE screen counting the fish home), then the deposit card (the user, 2026-12-02: "We
-- need the initial UI that pops up to be quite a lot shorter, maybe about half the time, and then the next UI pops
-- up"). With one fish it was up about 4.4 s and the card came about 0.7 s after; now about 2.3 s and 0.3 s.
Config.DiveEnd = {
	Pace = 1.4, -- the screen plays this many times as fast: its moves, the fish dropping in, the count (1: as before)
	Stay = 0.5, -- seconds it stays once all is in its place, then it fades by itself (2 before; a click still closes it)
	CardAfter = 0.2, -- seconds the dock is clear after it before the deposit card comes (0.6 before)
}

----------------------------------------------------------------------------------------------------------------------
-- The first minutes: the lesson a new player is taken through once (docs/design/first-minutes.md)

-- LessonService (the server keeps the step, the player's "Lesson" attribute) and LessonController (what it shows). The
-- user's yes to the smallest set, 2026-11-23; tried by hand, then cut down. No saves yet: it is every join's. Off in the
-- movement sandbox. In Studio the workspace's "LessonTest" attribute, true before Play, switches it on whatever these say.
Config.Lesson = {
	On = 1, -- 1: on (since 2026-11-24: a new player had nothing telling them what to do); 0: nothing of it runs (the server hooks nothing, the client builds nothing)
	-- the first fish: one the player can hold, Normal and plain, that can't be left or lost until it is theirs
	HoldMost = 60, -- the rule lets go after this long in the water without one, seconds (then a dive is any dive),
	RideMost = 8, -- or this long on one fish with no tame
	PutCount = 2, -- this many are put ahead as they go in, when none is in reach (0: never)
	PutAhead = 45, -- this far down the stream from them, studs,
	PutGap = 16, -- and the next one this much further
	PutShare = 0.12, -- this far to one side and the other of the band's middle (a share of its half)
	PutLift = 16, -- and this high over the floor, studs
	InReachFrom = 12, -- one counts as in reach from this far down the stream from them, studs,
	InReachTo = 80, -- to this far (the dive's hop reaches Dive.Reach),
	InReachWide = 90, -- and within this far of them, studs
	PutEvery = 2.5, -- looked at again this often while they float or hop with none yet, seconds
	PutMost = 12, -- and never more than this many for one player
	-- the goal after the first deposit
	Goal = "Lionfish", -- ride the seahorse until this fish could be held (or until they get off it), then dive again: over
	GoalLand = 2, -- the first of this land's own fish made theirs after that is counted
	-- The seahorse on to the Coral Reef (the user's "Yes, send it", 2026-12-02, in the analytics chat, to its plan:
	-- docs/metrics/ride-a-fish.md; Decisions). Off the seahorse with any Oxygen gained ended the step, so most went
	-- down at about 150 when the reef's fish need about 600, and failed there.
	TrainToGoal = 1, -- 1: the seahorse step lasts until max Oxygen reaches the goal (Goal's need); 0: getting off with any gained ends it, as before
	AfterMost = 3, -- dives after the first deposit the lesson lasts through, at most: the seahorse step, then "Again" (dive to the Coral Reef) until a fish of GoalLand is theirs; 0: it ends on the next dive, as before
	ReefPut = 2, -- in the lesson, the first time they reach GoalLand able to hold its easiest fish, this many of them are put ahead (0: none)
	ReefBefore = 30, -- put once they are this far down the stream short of the land's start, studs,
	ReefAhead = 70, -- this far ahead of them (a rider is faster than PutAhead's floater at a dive's start), studs; PutGap, PutShare and PutLift as the first fish's
	ReefBonus = 0, -- coins for the first fish of GoalLand made theirs after the first deposit, once an account (0: none). A draft for the user: 250 proposed
	HoldCatch = 1, -- 1: in the deposit lesson no fish can be made the ride fish (RIDE FISH hidden, Q refused): it is for the tank (2026-12-01)
	Count = 1, -- 1: each step reached is counted with Roblox's onboarding funnel (in Studio: printed)
}

-- Secret events (the user, 2026-12-03: "id like to add those, and make sure the mobile ui for it works";
-- docs/design/secret-events.md; SecretService, SecretController, UI/SecretNews). Now and then a land's own Secret swims in
-- that land for the whole server, the first to tame it keeps it, and everyone is told: the reference's Secrets
-- (docs/reference/ride-a-dino.md), with the marker it lacks. DRAFT numbers for the user: Every, Chance and Most.
Config.Secrets = {
	On = 1, -- 0: no draws, and the ten Secrets never swim (as before)
	First = 90, -- seconds from the server's start to the first draw
	Every = 300, -- seconds between draws (the reference: a five-minute day). At a draw the last one's untamed Secrets leave
	-- each land's chance at a draw that its Secret comes (Coral Reef first; the deeper, the rarer)
	Chance = { 0.3, 0.3, 0.25, 0.25, 0.2, 0.2, 0.15, 0.15, 0.1, 0.1 },
	Most = 2, -- at most this many Secrets in the sea at once
	News = 7, -- seconds the news line stays on screen (UI/SecretNews)
	Chat = 1, -- 1: the news also as a line in the chat
}

-- Whether a fish may be a player's first (RideService, and the client's lock): Normal, plain, and one they can hold
function Config.firstFish(fish: any, sizeTier: string?, variant: string?, max: number): boolean
	return (sizeTier or "Normal") == "Normal" and (variant or "") == "" and max >= Config.requiredOf(fish, "Normal", "")
end

-- The Oxygen the lesson trains to
function Config.lessonGoal(): number
	local fish = Config.FishById[Config.Lesson.Goal]
	return if fish then Config.requiredOf(fish, "Normal", "") else 0
end

----------------------------------------------------------------------------------------------------------------------
-- The dock's lines and what a fish needs (Hugo's picks off docs/attachments/text-options-2026-11-25.png, B1 and A3)

-- The lines in the middle of the dock's screen (the lesson's, the catch's, the goal's: UI/DockNotes) in the sticker look,
-- B1. Hugo, 2026-11-25: "make sure this text only shows up when you respawn, it should only stay for a couple of seconds
-- before fading out". Once a respawn (Lib/RespawnLine), from when the screen is clear. Seconds, but the last four.
Config.DockLine = {
	Settle = 0.6, -- clear this long before it comes,
	In = 0.25, -- slapped on in this long,
	Hold = 2.5, -- there this long, the slap in it,
	Fade = 0.5, -- and fading this long
	Cut = 0.2, -- what it says is over (into the water, a window up): gone in this long, and that was the line
	Give = 2.5, -- nothing to say this long with the screen clear: no line this time
	Size = 30, -- the letters, points on a screen 720 high (it shrinks to fit a narrow one)
	GoalSize = 21, -- the goal's,
	Least = 17, -- and neither under this many on any screen (a phone's goal was 12.6; 0: no floor)
	Stroke = 0.13, -- the words' outline, a share of the letters
}

-- "Required: n" on a fish's tag (UI/ReqLine): A3, the number green or red, the O2 picture, no red plate, and its outline
-- turned down (Hugo, 2026-11-25: "use A3 but turn down the boldness/thickness of outline"). Points.
Config.ReqLine = {
	Stroke = 0.6, -- the outline and the hard shadow under it: this share of A3's (1: the sheet's own)
	Word = 12.5, -- "Required:", its letters,
	WordStroke = 2.4, -- A3's outline on them
	WordDrop = 1.6, -- and the shadow, this far down
	Number = 19,
	NumberStroke = 3.2,
	NumberDrop = 2.2,
	Picture = 19,
	Shake = 7, -- degrees the number shakes, once, as a fish too strong is locked (0: never)
}

----------------------------------------------------------------------------------------------------------------------
-- The fish that leap out of the sea past the gate, seen from the hub (HubLeapController). Redone 2026-11-25 (the user:
-- "it should use more lesser fish, less exotic fish but still some, it should be in multiple places, smaller fish should
-- be quicker and less pronounced in their splashes").

export type Leaper = { Id: string, Long: number, Weight: number, School: number }
Config.HubLeap = {
	On = 1, -- 0: none
	-- each kind: how long it is drawn, studs (the common ones a little over life, to be seen from the hub), how often it is
	-- picked beside the others, and the most in its school (1: none; Schools says how often). In ReplicatedStorage.FishModels
	Kinds = {
		{ Id = "SergeantMajor", Long = 12, Weight = 10, School = 4 },
		{ Id = "YellowTang", Long = 12, Weight = 10, School = 4 },
		{ Id = "Clownfish", Long = 12, Weight = 10, School = 4 },
		{ Id = "Angelfish", Long = 12, Weight = 8, School = 3 },
		{ Id = "Garibaldi", Long = 13, Weight = 6, School = 3 },
		{ Id = "Parrotfish", Long = 15, Weight = 7, School = 3 },
		{ Id = "Lionfish", Long = 13, Weight = 4, School = 1 },
		{ Id = "Stingray", Long = 16, Weight = 5, School = 2 },
		{ Id = "Barracuda", Long = 21, Weight = 7, School = 2 },
		{ Id = "SeaLion", Long = 20, Weight = 5, School = 2 },
		{ Id = "LeopardShark", Long = 24, Weight = 5, School = 1 },
		{ Id = "Dolphin", Long = 26, Weight = 9, School = 3 },
		{ Id = "Swordfish", Long = 28, Weight = 4, School = 1 },
		{ Id = "MantaRay", Long = 32, Weight = 4, School = 1 },
		{ Id = "HammerheadShark", Long = 34, Weight = 2, School = 1 },
		{ Id = "Orca", Long = 40, Weight = 3, School = 1 },
		{ Id = "GreatWhite", Long = 38, Weight = 2, School = 1 },
		{ Id = "Megalodon", Long = 46, Weight = 1.5, School = 1 },
	} :: { Leaper },
	First = 1, -- seconds after joining
	-- sparser from here (the user, 2026-11-25: "spaced out properly", "a rare school of fish jump but rarely")
	EveryLeast = 1.3, -- and from one leap (or school) to the next, at least this
	EveryMost = 3, -- and at most
	Most = 3, -- fish up at once (a school counts as one)
	Schools = 0.04, -- the share of leaps that are a school (of the kinds that have them): the rest are one fish
	Stagger = 0.22, -- seconds from one of a school to the next, about
	-- by a fish's length, L: how long it is up, how high, how far across, how far under it starts and ends
	TimeBase = 0.75, -- seconds,
	TimeLong = 0.042, -- and this much a stud of L
	High = 0.85, -- of L
	Across = 2.2, -- of L,
	AcrossLeast = 22, -- and no less, studs
	Under = 0.6, -- of L
	Roll = 18, -- degrees it leans at its highest
	-- where: from this far out of the gate (and Across more), to this far (by L), and this far to each side
	OutNear = 45,
	OutFar = 170,
	OutLong = 7, -- (a stud of L adds this: the big ones are further off)
	OutMost = 430,
	Side = 95,
	Apart = 80, -- studs from every leap of the last Remember seconds (how far out counts half: seen from the hub it hardly shows)
	Remember = 6, -- seconds
	Near = 0.04, -- the share of leaps that needn't be Apart
	-- the splash: 1 is a player's own whole one
	Splash = 1.5, -- at a 44 stud fish,
	SplashPower = 1.2, -- and L / 44 to this
	Splashes = 10, -- at once
	Volume = 0.25, -- its sound's, by its splash and how far it is (0: none)
}

----------------------------------------------------------------------------------------------------------------------
-- Sound (SoundController): ids from Roblox's own licensed catalogue, so nothing is uploaded; swap any id freely.
-- Picked by name and length only: nobody has listened to them yet (2026-11-24).

Config.Sounds = {
	On = 1, -- 0: no music, no sea, no moments (the older Fx sounds stay)
	Music = 1844399056, -- "Beach Party" (APM): steel drums, 91 s, looped. Others that load: 1843265752 "Caribbean Party", 1844398749 "Carnival In Trinidad"
	MusicVolume = 0.15, -- (0.2 until 2026-11-24, heard at half that: a SoundGroup's own Volume is 0.5 until it is set)
	MusicUnder = 0.55, -- the music's loudness in the water, as a share,
	CutHigh = -24, -- and its highs and mids cut there, dB
	CutMid = -6,
	Sea = 9126201551, -- waves (Pro Sound Effects), on the hub
	SeaVolume = 0.08,
	Under = 9112889917, -- "Underwater Ambience 1" (Pro Sound Effects), in the water
	UnderVolume = 0.35,
	Ease = 3, -- how quickly one becomes the other (a second)
	CatchStep = 1, -- semitones the catch's chime rises by, a rarity, and for each catch more in the dive (0: one pitch)
	CatchRun = 7, -- and no more than this many for the dive's
	-- Variation (2026-12-01; the user: "we need a satisfyting sound for catching a fish, and there needs to be
	-- variations. The sound design for clicking stuff also needs variations as to not be the same every time", and "can
	-- you not make them based on the ones you have, make variations via code"): every one is made here from the sounds
	-- above and Roblox's own, nothing new is loaded. Noise (the splash, the thump, the bubbles) moves freely; the chime
	-- only in whole notes, since one CatchStep is a note and a free wobble would blur the rarity's rise.
	Jitter = 0.04, -- a moment's speed moves up to this share either way, each time (a moment's own Jitter wins: 0 on the chimes)
	JitterVolume = 0.12, -- and its loudness, this share either way
	CatchSteps = { 4, 7, 12 }, -- the catch's chime has a softer second note this many semitones above, one of these, never the same twice running,
	CatchSecond = 0.45, -- that loud, a share of the first (0: one note, as before); a great catch climbs the other two after it
	CatchGap = 0.09, -- seconds after the first, a third more or less
	-- The hook's touch, our own landing on a fish (it was one splash, the same every time; with the long hook's thud):
	-- three layers, each a little different every time, and the bright one rises a note with each fish more in the dive
	HookOn = 1, -- 0: the older splash (Feel.Splash) and the long hook's thud (Long.Thud) instead
	HookThump = 0.45, -- a low thump (Roblox's own landing, slowed) on every touch, this loud; a long hook adds Long.Thud as before
	HookThumpSpeed = 0.5, -- its speed (0.42 was the long hook's), lower by this share the longer the hook, HookDeeper,
	HookDeeper = 0.15,
	HookSplash = 9120585530, -- the splash (Feel's, Pro Sound Effects), at Feel.Splash's loudness,
	HookSplashSpeed = 1.1, -- this fast,
	HookSpread = 0.1, -- the thump's and splash's speed move up to this share either way, each touch
	HookBloop = 0.32, -- a bright two-note bubble (the Click, high up), this loud (0: none),
	HookBloopSpeed = 1.2, -- its first note's speed,
	HookBloopSteps = { 3, 4, 5, 7 }, -- the second note this many semitones above, one of these, never the same twice running,
	HookBloopGap = 0.06, -- this many seconds later
	HookRise = 1, -- semitones the bloop rises for each fish more in the dive (0: no rise),
	HookRun = 6, -- and no more than this many
	Moments = {
		Hop = { Id = 9113604979, Volume = 0.35, Speed = 1.1, Length = 3 }, -- bubbles rushing by
		Catch = { Id = 9116394876, Volume = 0.6, Speed = 1, Length = 4, Jitter = 0 }, -- a soft chime
		Deposit = { Id = 9113728049, Volume = 0.45, Speed = 1, Length = 3 }, -- a cash register
		-- Roblox's own bubble, one of these semitones up each press, never the same twice running (2026-12-01; above 1,
		-- away from No, Low and Close below, which are the same bubble low down)
		Click = { Id = 17208204604, Volume = 0.3, Speed = 1, Length = 2, Jitter = 0.02, Steps = { 0, 2, 4, 7 } },
		-- (2026-11-24: the same four sounds at other speeds, so nothing new is loaded)
		Up = { Id = 9116394876, Volume = 0.7, Speed = 0.84, Length = 5, Jitter = 0 }, -- a level, a stage or a sub bought: the chime, lower
		Sold = { Id = 9113728049, Volume = 0.45, Speed = 1.12, Length = 3 },
		Claim = { Id = 9116394876, Volume = 0.6, Speed = 1.35, Length = 4, Jitter = 0 }, -- an Index reward
		No = { Id = 17208204604, Volume = 0.4, Speed = 0.5, Length = 2, Jitter = 0.02 }, -- refused
		Low = { Id = 17208204604, Volume = 0.5, Speed = 0.7, Length = 2, Jitter = 0.02 }, -- the air is nearly out
		Close = { Id = 17208204604, Volume = 0.4, Speed = 0.62, Length = 2, Jitter = 0.02 }, -- left a fish nearly tamed
	} :: {
		[string]: {
			Id: number,
			Volume: number,
			Speed: number,
			Length: number,
			Jitter: number?,
			Steps: { number }?,
		},
	},
}

----------------------------------------------------------------------------------------------------------------------
-- Server leeway: the lag and reach the server allows when it judges a grab or a landing

Config.Net = {
	RangeSlack = 1.3, -- the server allows this much more than the hook's reach (1.2 until 2026-11-17: the lock's leeway, Lock.LingerReach, lets a grab reach 1.12 times as far; it sees the player and the fish a moment apart; 1.1 until 2026-11-11: at the faster air speed a grab at the full 130 studs was refused in Studio)
	ReachLag = 0.2, -- and it reads the hop's speed, for that reach, as it was this long before (the reach shrinks as the hop stalls, and the grab's word arrives late)
	-- The delay between what the server sees and what the rider's machine saw, allowed for when it judges a grab or a
	-- landing (2026-11-18; the user: "the player falls off a fish if they hook onto one thats swimming away super fast.
	-- Often you get hook cancelled or the player falls of the fish even if they get onto it for half a second"). The
	-- rider's machine sees a wild fish a moment late, and the server sees the rider a moment late, so a fish going fast
	-- is ahead of where the rider was held to it by its speed times both moments: a grab was refused as out of range
	-- and a landing as not at the fish (the rider sat on the saddle for the half second the server waits, then fell).
	-- So the fish is put back along its own way by up to Lag seconds, and the rider on along theirs by up to
	-- PlayerLag, and the nearest of those places is what is judged.
	Lag = 0.5, -- seconds, and the player's own ping on top (at most PingMost more)
	PlayerLag = 0.15,
	PingMost = 0.5,
}

----------------------------------------------------------------------------------------------------------------------
-- The camera, look and animation: the camera, the light, creature and rider motion, the juice, the aim reticle

Config.Camera = {
	Fov = 70,
	SpeedFov = 16, -- extra field of view at top riding speed (14 until 2026-11-16)
	SpeedFovFrom = 25, -- speed where it starts (20)
	SpeedFovTo = 90, -- speed where it's full (100: the first land's fish got 4 degrees of it; now about 7)
	Distance = 17,
	Height = 5,
	-- The springs: everything the camera does goes through one, so it never snaps between riding, the
	-- swim, the pull-in and the landing. Each number is about how long that spring takes to close a gap (critically
	-- damped: no overshoot); higher is softer.
	FocusTime = 0.12, -- following the rider
	ReelLeash = 22, -- in the hop the camera falls behind us by at most this, studs (a pull-in arrives at up to 400 studs a second: a long hook's left the camera 90 studs behind at the touch, measured 2026-11-18); a long hook allows more (Long.Leash)
	TurnTime = 0.07, -- turning and tilting (your own mouse look goes through it too, so keep it short)
	ZoomTime = 0.3, -- moving in and out (riding to the hop and back, and coming back out from a wall)
	FovTime = 0.2, -- the field of view following speed (the pull-in's zoom and the landing's snap sit on top, unsprung)
	-- Your look wins (Hugo, 2026-11-11: the camera felt forced). The view turns with you when A and D turn you, and
	-- is otherwise left where you put it: nothing pulls it behind the fish after a landing, and nothing tilts it in
	-- the hop. Only after LookBack seconds without you touching it does it drift back behind you, gently.
	AutoRecentre = 1, -- 1: the view drifts back behind you after LookBack seconds left alone; 0: never
	Recentre = 1.2, -- how quickly it drifts back (higher is quicker; 3 until 2026-11-11)
	LookBack = 4, -- seconds after you last moved the view before it does (1.2 until 2026-11-11)
	AirRest = 1, -- 1: in the hop the view tilts to Jump.CameraPitch until you move it, and comes back up at the landing (the reference: the camera lifts to look down from behind; with the lock aimed by the view this is also what puts the near fish under the aim, not ones 100 studs off); 0: it stays (Hugo's feel pass)
	StickSensitivity = 2.6, -- radians of camera look a second with a gamepad's right stick pushed all the way
	MouseSensitivity = 0.004, -- radians of camera look per mouse pixel
	TouchSensitivity = 0.006, -- radians of camera look per touch pixel
	PitchMin = -75, -- lower camera pitch limit, degrees
	PitchMax = 65, -- upper camera pitch limit, degrees
	RestPitch = -12, -- the tilt the view drifts back to with the rest, riding and floating, degrees
	PitchFollow = 1.2, -- how quickly (3 until 2026-11-11)
	AirPitchFollow = 4, -- with AirRest on: how quickly the view tilts in the hop
	FocusHeight = 0.5, -- focus offset as a share of Height
	ArmHeight = 0.3, -- camera arm lift as a share of Height
	WallGap = 0.8, -- camera clearance from solid walls, studs
	WheelStep = 2, -- zoom change per mouse wheel step, studs
	ZoomMin = 8, -- nearest manually selected camera distance, studs
	ZoomMax = 40, -- farthest manually selected camera distance, studs
	AirMouseLook = 1, -- 1: in the hop the mouse aims without a button held (it is locked to the centre); 0: right drag only
	-- The camera stays underwater (Hugo, 2026-11-12: it came out of the water in a hop, most of all in the first land).
	-- Once we have dived, it is kept SurfaceMargin under the water's surface (WaterTop) until we are back on the dock or
	-- respawn: near the surface it swings down behind us instead of rising, and the view gives up SurfaceTilt of the
	-- tilt that costs, so we stay in the picture and the aim hardly moves. The jolt and the shake are held under too.
	Submerge = 1, -- 0: the camera may leave the water, as before
	WaterTop = 0, -- the height of the water's surface (the map's water: tools/map/water_look.luau, Top)
	SurfaceMargin = 3, -- once dived the camera never comes nearer the surface than this, studs,
	-- and it stays under the lit sheet the water hangs below its layers (the surface seen from below, 8.5 under the
	-- surface in tools/map/water_look.luau; read from the map's own part while it is there). Hugo, 2026-11-13: held
	-- 3 under the surface, the camera sat in that band of layers, over the sheet: "stuck on a thin layer of light".
	LightMargin = 1.5, -- the camera stays this far under that sheet, studs
	FloatAbove = 1, -- 1: floating at the surface (off a fish, over that sheet ourselves) the camera stays above the water instead, where it can see us; 0: under the sheet then too
	AirMargin = 1.5, -- and this far above the water, studs
	SurfaceTime = 0.7, -- seconds the camera takes to be brought under (or above) from where it was, setting off and arriving gently
	SurfaceKnee = 4, -- from this far below its line the camera starts giving up its climb, so it meets the line softly (0: it stops dead at it, as until 2026-11-13)
	LightLayer = 8.5, -- how far under WaterTop the sheet's underside is, where the map's water isn't there to ask
	SurfaceTilt = 0.5, -- 0: the view keeps its tilt (we sit high in the picture); 1: it levels out to keep us in the middle
}

-- The look of the light (Shared/Look puts these on Lighting; Controllers/LookController does it live while playing, so
-- each is a row on the N panel; tools/studio/look_install.luau does it in Studio's Edit mode). From the user's lighting
-- tutorial, 2026-11-11 (docs/design/lighting.md): bright, with a cool ambient, a wide bloom, and strong contrast and
-- saturation; then toned down the same day (the user: too blinded by light, textures hard to see). Colours are three numbers, 0 to 255.
Config.Look = {
	On = 1, -- 0: the place's own lighting, untouched (to compare)
	Brightness = 2.8, -- the sun's strength (Roblox's own start is 3; the tutorial's 4 washed the sand and studs out, 2.4 looked washed out to the user, 3 a touch too bright)
	ShadowSoftness = 0.2, -- 0 hard to 1 soft (it was 1: the user's pick A, 2026-11-16; shadows have a shape)
	ClockTime = 14.5, -- the hour: where the sun stands
	Latitude = 0, -- tilts the sun's path
	Exposure = -0.25, -- the whole picture lighter or darker, in stops
	AmbientR = 118, -- the light in shade (indoors, under things); the tutorial's is 124, 155, 184. Nearly grey now:
	AmbientG = 128, -- a blue shade light turned every green to mint and washed the floor's squares out
	AmbientB = 138,
	OutdoorR = 150, -- the light in shade under the open sky; the tutorial's is 157, 178, 255 (as blue as the sky)
	OutdoorG = 158,
	OutdoorB = 170,
	SunR = 215, -- a colour laid on faces turned to the sun (Roblox's ColorShift_Top); 0, 0, 0 is none, as it was until
	SunG = 190, -- 2026-11-16. The tutorials' warm sun, the user's pick A: the floor goes from mint to green and a lit
	SunB = 135, -- wall parts from a shaded one in colour (docs/design/lighting.md, "The look pass"). A paler one: 232, 222, 160
	EnvDiffuse = 0.35, -- how much the sky tints everything (1 laid the sky's blue over every surface)
	EnvSpecular = 0, -- how much the sky shows in shiny things (1, then 0.25: pick A; 0 on 2026-11-22, the user: "get rid of the reflection coming off the ground ... set envspecular for me")
	BloomIntensity = 0.6, -- the glow round bright things: how strong (the tutorial's is 1),
	BloomSize = 48, -- how wide (Roblox's own start is 24, the tutorial's 56),
	BloomThreshold = 2.2, -- and how bright a thing must be to glow (the tutorial's is 2)
	Contrast = 0.25, -- -1 to 1 (the tutorial's is 0.5)
	Saturation = 0.3, -- -1 to 1: how vivid the colours are (the tutorial's is 0.5)
	ColourBrightness = 0, -- -1 to 1, after everything else
	TintR = 245, -- the whole picture is multiplied by this colour (a faint lilac)
	TintG = 234,
	TintB = 255,
	-- The air above the water (2026-11-17, the user: "could we add the fog from ride a dino to an extent ... base fog
	-- as to obscure the far surroundings"). A plain fog, only while the camera is above the surface: under it the
	-- water's own fog takes over. The hub is about 480 across, so it stays clear and what is far fades.
	AirFog = 1, -- 1: a plain fog, which the lowest quality level still draws; 2: an Atmosphere (tried 2026-11-17 for the sky's horizon: at a haze of 2.4 it wiped the clouds out to one flat blue, at 0.6 it left a dark blue band, and its colour can't be made pale); 0: neither
	AirDensity = 0.36, -- (AirFog 2) how thick the air is, 0 to 1
	AirOffset = 0.2, -- (AirFog 2) how much what is far melts into the sky, 0 to 1
	AirHaze = 2.4, -- (AirFog 2) the haze over the sky's horizon, 0 to 10: this is what brings the sky down to the land
	AirFogStart = 180, -- (AirFog 1) studs from the camera where it begins (220 at first; the user: "slightly thicker fog")
	AirFogEnd = 1100, -- (AirFog 1) and where nothing shows through it (1,500 at first)
	AirFogR = 205, -- its colour: a pale sky blue
	AirFogG = 232,
	AirFogB = 255,
	SkyTilt = 14, -- degrees the sky is tipped toward the lane (0: level). The user, 2026-11-17: the skybox "cuts off in a weird way in the distance ... bring that cloud down". The sky's clouds stop well above its own horizon, with a plain band under them; tipped, they sit down on the far land as you look out of the hub. Behind you they rise by as much, where the hub's wall hides it
	Sky = 2, -- which sky of ReplicatedStorage.Skies, in name order: 1 the place's first sky, 2 the Anime Sky (0: whatever Sky is in Lighting)
	-- The far view on low graphics (2026-11-19, the map chat's ask; the user: "Yes, ask them"). The later lands' far view
	-- is real models (Workspace.FarView, 1,300 to 10,000 studs down the lane), and the lowest quality levels draw only
	-- about 500 studs, so there it shows nothing. Then the sky's back face is the painted far view (the sky's
	-- "SkyboxBkVista" attribute) and the models are hidden on this machine, so the two never show at once.
	-- docs/design/props-and-landmarks.md, "The far view in the game".
	VistaLowest = 3, -- a player who set graphics quality 1 to this gets the painted far view (0: never)
	VistaTouch = 1, -- 1: on Automatic, a phone or tablet gets it too (the level Roblox picks can't be read by a game)
	FarUnder = 0, -- 0: the far view's models are hidden while the camera is under the water (2026-11-25, the user: "when youre in the water there are blocks above you that arent placed right"); 1: shown there too
}

-- How creatures and riders move beyond the keyed swim. First built 2026-11-11 (docs/design/animation-study.md), then
-- worked over with the user in the Swim Lab preview and carried here 2026-11-12: these are that preview's "Lively,
-- balanced" numbers. Every layer is seen only: it turns or shifts joints, never the Root, so the Saddle, the lock and
-- the server's checks are untouched. The numbers by body type are in Shared/RideStyles. A row at 0 turns its layer off.
-- Judged by the user in the preview, not yet in play.
Config.Animation = {
	Beat = 1.2, -- every fish's swim beat, times, on top of what its speed already gives it (the beat rises with speed by itself). The user, 2026-11-17: keep the animations for now and make them go faster. 1: as it was
	-- Effort: the fish works harder when it speeds up, is landed on or fights, and eases when it coasts
	Effort = 1, -- 1: the swing follows the effort; 0: every beat the same
	EffortAccel = 0.03, -- effort gained for each stud a second it speeds up in a second (lost when slowing)
	EffortBeat = 0.1, -- how much of the effort goes into a faster beat (little: the user found changes of fin speed too much)
	LandEffort = 0.35, -- the kick at a landing's touch: this much more effort (half of it when a wild reaction follows),
	LandEffortTime = 0.6, -- dying away over this long
	CrashFlinch = 0.35, -- a crash rears and shakes your fish: this share of the buck (0 off)
	-- The turn layer: the head leads into a turn and the tail comes round late; wild fish bank; the side fins answer
	Turn = 1, -- the whole layer's strength (0 off)
	TurnLead = 0.05, -- the head's bend, radians for each radian a second of turning (it follows quickly)
	TurnBend = 0.04, -- each tail joint's bend the other way (it follows slowly, so it trails)
	TurnMax = 5, -- no joint bends further than this, degrees
	TurnTotal = 28, -- and the joints of one chain no further than this together
	WildBank = 0.2, -- a wild fish's roll into a turn, radians for each radian a second (a ridden fish banks for real)
	WildBankMax = 18, -- at most, degrees
	FinTurn = 1, -- the side fins in a turn (tilt, sweep, a wider stroke outside: RideStyles.Fins); 0 off
	-- The body layer: the heave, nod, sway and rock of the creature's style, each beat
	Body = 1.2, -- its strength (0 off); a small fish and a quick beat show less of it
	Cadence = 1, -- 1: the beat's rate by style; 0: by length alone
	Jaw = 1, -- 1: a jaw hangs nearly shut and opens now and then; 0: it chomps every beat, as keyed
	-- The slow wave (RideStyles.Waves): the stroke, the height, the drift to a side and the lean, on one rhythm
	Wave = 0.8, -- its size (0 off); a small fish shows about half
	-- The landing: the touch, then what a wild animal does about it
	LandDip = 1.2, -- the touch: it sinks this far under the rider, studs, for a mid-sized fish of a style whose Dip is 1 (0 off)
	LandNod = 7, -- and noses down this much, degrees
	LandDipTime = 0.7, -- seconds until that is still
	Wild = 1, -- how hard the reaction is (0: only the dip). A small fish fights less, a mid-sized one hardest
	LandingMix = 2, -- 2: a mix of landing types (the user, 2026-11-12): the body type's own most often, its second often, now and then any of the seven; 1: always its own; 0: none
	-- The rider
	RiderFollow = 1, -- 1: the rider moves with the fish's body; 0: sits still over it
	RiderLock = 1, -- 1: the rider is fixed to the very part of the fish they sit on and goes wherever it goes, at once and in full (the user, 2026-11-17: "the character clips into and out of the fish it isnt fully locked onto it": with RiderCalm they took half the body's turning, late, and none of its keyed swim, so the back moved through them); 0: the old way, by RiderCalm
	RiderCalm = 1, -- (with RiderLock 0) 1: they take the body's shift eased and at half its turning, so they aren't shaken; 0: exactly
	Brace = 0.45, -- seconds of the landing's brace: arms up, knees folded, then the grab (0 off)
}

-- The rider's own animation (AnimController): poses made in code on the avatar's joints, R15 or R6, blended from one
-- to the next; Roblox's own animations are stopped while we are in the water. Hugo, 2026-11-12: real swimming, a
-- dash and a riding pose.
Config.Pose = {
	Blend = 16, -- how quickly one pose runs into the next (higher is quicker)
	-- swimming: the glide and the drop of a hop are a front crawl, floating is a slow breaststroke; the body lies flat
	CrawlRate = 1.7, -- arm strokes a second in the hop (each arm)
	CrawlKick = 5.5, -- leg kicks a second
	CrawlRoll = 14, -- the body rolls this far to each stroke, degrees
	BreastRate = 0.75, -- strokes a second while floating
	FloatTilt = 62, -- floating, the body lies this far forward, degrees (0: upright, treading water)
	-- the dash: off the fish (the pop) and onto the next (the pull-in)
	PopTuck = 0.09, -- seconds crouched on the fish before the push off (seen only: the hop itself starts at the press)
	Flip = 1, -- forward flips into the seat at the end of the pull-in (0: none)
	FlipStart = 0.45, -- the share of the pull-in at which the tuck and the flip begin (streamlined until then)
	FlipMin = 0.25, -- no flip in a pull-in shorter than this, seconds (onto a fish right beside us: it would be a blur)
	-- riding
	RideCrouch = 26, -- at full speed the rider leans this far forward over the fish, degrees
	RideLean = 14, -- and this far into a turn
	BraceLean = 24, -- on a startled fish: this far forward against the rearing, arms round its back
}

-- The juice (Hugo, 2026-11-12: more satisfying movement): what is added round the hop, the pull-in, the landing and
-- the bolt. Speed lines are drawn on the screen (Lib/Feel); the sounds are the client's own built-in ones, pitched.
Config.Feel = {
	PopFov = 7, -- the pop: the view kicks this much wider at once and settles (as the landing's snap does)
	PopBurst = 16, -- bubbles kicked off where we left
	PopLines = 0.6, -- speed lines through the pop's extra speed, 0 to 1 (0 off)
	ReelLines = 1, -- and through the pull-in, growing as it speeds up
	BoltLines = 0.85, -- and as a fish picks its speed up again after a landing's slow-down
	BoltFov = 3, -- the view kicks this much wider as it does
	LinesFade = 0.3, -- seconds the lines take to die away
	LinesInner = 0.42, -- how near the middle of the screen they reach, as a share of half its diagonal (1: the corners only)
	Trail = 70, -- bubbles a second left behind us through the pull-in (0 off); not in the glide since 2026-11-14 (Hugo: "remove the trail of balls when gliding")
	Whoosh = 0.5, -- how loud the pull-in's whoosh is (0 off),
	WhooshPitch = 2.2, -- and how high
	Swish = 0.35, -- the pop's swish
	ThrowSound = 0.45, -- the throw's flick (feel review 1: a sound at the throw; a stand-in, the pop's swish, high and short),
	ThrowPitch = 1.9, -- and how high
	Splash = 0.55, -- the landing's splash
	SplashCount = 26, -- bubbles thrown out flat round the fish at our own landing,
	SplashReach = 9, -- this far, studs
}

-- How the lock and the window's timer are drawn.
Config.AimHud = {
	RefusedTime = 0.25, -- seconds the reticle flashes red on an empty grab
	FollowRate = 30, -- response rate of the locked fish's screen bracket
	PreviewTransparency = 0.6, -- bracket transparency while riding or floating
	PulsePeriod = 0.2, -- seconds per warning pulse
	PulseWhiten = 0.4, -- amount of white mixed into the red warning pulse
	PulseScale = 0.12, -- warning pulse grows the timer by this fraction
}

----------------------------------------------------------------------------------------------------------------------
-- Spawning and the dive-in: where and how many wild fish are made, and the first hop off the dock

Config.Spawn = {
	-- Round 2 spreads fish evenly along the lane's path: cut into Slice-stud slices, every slice keeps at least one fish
	-- (the dive board's keeps BoardSlice), and new fish go into the emptiest slice. The spec's 8 per 1,000 would make
	-- fewer fish than v3 had; the user asked for more in all, so 12 (to tune).
	-- (2026-11-13: 30, from 24. The 1,000 studs are now real studs down the herd's stream, not the lane's own s, which
	-- runs 28% long on grey-box 15: 30 keeps about as many fish in the sea as 24 did.)
	-- (2026-11-13, later, the user: crowded in places. The fish are far bigger now, and the first lands' band is a
	-- third as wide as the deep lands' for the same number of fish. So where the herd's band is narrower than FullBand
	-- a stretch gets fewer, in proportion, down to ThinLeast of this.)
	FullBand = 300, -- a stretch whose band is at least this wide gets all of PerThousand
	ThinLeast = 0.65, -- and the narrowest gets this share of it
	PerThousand = 20, -- (38 until 2026-11-17: less bunching; 28 was tried first and measured: the fish in reach hardly fell); (2026-11-16, later: 44 until the user, seeing the herd begin at the gate: "decrease the spawn rate a bit". Fewer fish in the sea is the only way fewer come in: what comes in is what swims away.)
	-- before that: wild fish per 1,000 studs of lane (doubled 2026-11-10: a jump needs a fish within its flight; 30 until 2026-11-16. The still sea woke as a rider came and bunched up ahead of them, about twice as thick as it was stocked; the flowing sea is as thick near a rider as anywhere, so it is stocked nearer what a rider used to see)
	Min = 20,
	Max = 170, -- per zone (110 until 2026-11-16)
	-- Fish go in every zone along the whole lane that has a roster (a fish type that can turn up there: today zones 1
	-- to 6, the four homes plus two zones of reach); zones with none stay empty until their fish exist. 12 a 1,000 over
	-- zones 1 to 6 makes about 171; all ten zones would make about 290, so the cap sits above that.
	-- (2026-11-11: the whole ten-land lane is 30,000 studs, which wants about 720. At 480 the deep lands took the lot,
	-- the Shallows were left with 11 fish 90 studs apart, and a jump in a deep land found nothing to land on.)
	MaxTotal = 1100, -- (800 until 2026-11-16)
	Slice = 120,
	BoardSlice = 6, -- (5 for one test of 2026-11-17: the first room was empty before the dive); (2 until 2026-11-16: the first room held about four fish; the user: "fish spawn too far away initially". 8 for an hour, then "decrease the spawn rate a bit". docs/design/dive-in.md)
	TopUpEvery = 2,
	PerTopUp = 14, -- (6 until 2026-11-16: the whole sea flows now, so each land's first stretches are making fish all the time)
	-- The herd keeps to one layer above the lane's floor (2026-11-10, from 10 to 60): the reference's dinos are all on
	-- the ground, and a jump has to find a fish at about its own depth.
	-- (2026-11-10: lowered from 16 to 30, so that even in the shallows there is water above the herd to jump up into)
	-- (2026-11-13, the user: a little more spread in height, and the bigger fish given room to be seen. The layer is
	-- 8 to 20, and a big fish swims above it by its size: the hop already rises over a higher fish and swoops down.)
	HeightMin = 8, -- above the lane's floor
	HeightMax = 20, -- (16 until 2026-11-13)
	HeightFloor = 6, -- in shallow water the herd is pressed down to leave room for a jump, but never lower than this
	BigLength = 26, -- a fish longer than this swims higher than the layer, (16 and 44 before the bigger sizes of 2026-11-13; 20 and 80 between)
	BigFull = 110, -- by its length, up to this long,
	-- Kinds (the user, 2026-11-13: the fish looked too alike; variety is to be kept up all the way down). A new fish's
	-- kind is the least seen nearby of this many draws from its rarity's kinds. The rarities' shares are untouched.
	KindTries = 3,
	LiveReach = 1500, -- the fish of a land swim on out of sight only while a player is in it or within this far of it along the lane; a land nobody is near stands still
	WrapShare = 20, -- "plain" for WrapHome: a fish of an ordinary size and colour whose rarity is at least this share (of 100) of its own land's fish
	WrapHome = 1, -- 1: a plain fish that swims out of its lands, out of sight, comes in again at the start of its own (the same fish, not a new one made); 0: every such fish is taken away and a new one made
	StrayMost = 0.25, -- of a stretch of water, at most this share may be fish of the lands before it (2026-11-25, the user: "the lesser fish go into the furthr areas and then the fish from that area dont spawn enough"; measured: 2 in 100 of land 2's fish were its own, as the herd of land 1 swam on into it and filled it). One over that, out of sight, goes back to the start of its own land (or away, if it is not plain), and the land's own are made in its place. 1: as before
	-- A later land's own fish round a rider (FishService.comeUp; 2026-11-25, the user: the pink land's fish not spawning
	-- as they should: the herd swims at a rider's pace, so land 1's fish went along with them right through land 2)
	Come = 1, -- 1: the land's own come up past the rider from behind, and the earlier lands' fish over StrayMost hang back; 0: neither
	ComeSoon = 350, -- it begins this far before a land's start, studs
	ComeAhead = 350, -- the water this far ahead is to hold the land's share of its own
	ComeFill = 1, -- and as many fish in all as this times what that water should hold (1.2 until 2026-11-25, the user: "the fish pile up in later zones ... wayyy to many")
	ComeNear = 50, -- and each goes somewhere from this far ahead to there
	ComeSide = 0.3, -- they pass at least this far to one side (a share of the band's half width)
	ComeEvery = 0.4, -- seconds between them
	ComeOver = 50, -- they pass a rider this much faster than the rider goes, studs a second,
	ComeMost = 170, -- but never faster than this
	ComeTime = 14, -- seconds until one gives up catching its place
	ComeLeast = 30, -- only for a rider going down the lane at least this fast
	ComeFast = 120, -- and not one faster than this: they come to the land's own by themselves
	BackClear = 170, -- this far behind a rider who is going on counts as out of sight (0: SightClear, as everywhere)
	StrayLag = 0.5, -- the share of its pace an earlier land's fish over StrayMost swims at near a rider
	BigRise = 14, -- by up to this much (each fish between 0.4 and 1 of what its length gives)
	Belly = 4, -- and no fish's belly is nearer the floor than this, whatever its size
	RoofGap = 10, -- under a roof (the map's Path c), fish stay this far below it
	-- Where a new fish goes (2026-11-13: balanced, not bunched and not in a line). Of Tries places in its slice of the
	-- lane, the one with the most room round it, counted in the room each fish wants: Space studs and SpaceByLength of
	-- its own length. So a big fish gets clear water round it and small fish fill in between.
	-- (the user, 2026-11-13, after the first build: "separate the fish from each other a bit more, some to the sides".
	-- More tries and more room wanted; the band wider, BandMax, and nearer the lane's edges, Herd.EdgeGap.)
	Tries = 24, -- (14 until 2026-11-17: less bunching: more places tried, so the emptiest is found); (10 at first)
	Space = 56, -- (32 until 2026-11-17: less bunching: each fish wants more clear water round it); (22 at first)
	LiftRoom = 0.5, -- how much a difference in height counts for, when a new fish's room is measured (2 until 2026-11-17: a place right over another fish counted as far from it)
	SpaceByLength = 1.6, -- (1.2 until 2026-11-17: less bunching); (1 at first)
	LaneFill = 0.95, -- fraction of the open water's half width fish use, inside Herd.EdgeGap (0.7 of the lane's whole half width until 2026-11-13; 0.9 at first)
	-- The herd is never wider than this, however wide the lane (2026-11-11: the lane now widens to 980). Spread over a
	-- lane that wide the fish were too far apart to jump between; kept to a band down the middle, a jump finds one in
	-- every land the way it does in the Shallows.
	-- (2026-11-13: 300, from 200. The hook reaches 180 since 2026-11-12, and at 200 the herd read as one line.)
	-- (the same day, the user: some fish to the sides. 400. A rider in the middle still has every fish inside the hook.)
	BandMax = 400,
	StreamRadius = 700, -- fish further than this from every player are parked (out of Workspace, not simulated)
	ParkSlack = 100, -- and one in the water is parked only this much further out, so a fish at the edge is not sent again and again (2026-12-01, the lag hunt: 0 as before)
	WakeMost = 10, -- at most this many parked fish come back into the water each top-up, the rest the next (0: no limit, as before); each one is sent whole to every player
	WakeNear = 0.5, -- but a parked fish within this share of StreamRadius of a player always wakes (2026-12-01)
	AppearClear = 160, -- a new fish is put this far from every player when its slice of the lane has such a place
	-- No fish out of nothing (2026-11-16; measured: 56 new fish within 500 studs of a rider in 58 seconds, the nearest
	-- 76 studs away). The whole sea swims on now, in sight or not, so a stretch near a player is filled by the fish
	-- coming down from upstream, and a new fish is made only where nobody can see it. The one place that can't be so
	-- is the lane's very start, where the herd begins: fish come in there at the gate.
	SightClear = 500, -- no fish is made, and none is taken away, within this far along the lane of a player
	EntryAt = 120, -- at the lane's start, in sight, a new fish comes in within this far of its stretch's start (30 until 2026-11-16: every fish came out of one spot at the gate; the user: "fish spawn point needs to be spread out instead of a fixed singular point")
	EntrySlices = 2, -- and in this many of the lane's first stretches (1 until then): with EntryAt 120, anywhere in the first 240 studs
	Window = 2, -- a stretch is short of fish, or over, by the count of itself and this many stretches each side
	OverBy = 0.2, -- that many are over by this share of what they should hold before one is taken away (and at least two) (0.3 until 2026-11-25: the pile-up in later lands)
	OverBehind = 1, -- 1: one too many that a rider going on has left behind (Spawn.BackClear) goes, as an earlier land's fish does; 0: only SightClear from everyone (2026-11-25, the user: "the fish persist for too long")
	SpawnAtDock = true, -- characters spawn at the dock's Spawn marker when there is one
}

-- The endless Underworld (Hugo, 2026-11-25: "i only want the last part to loop"; docs/design/endless.md, Shared/Endless).
-- The map's stretch from z = From to z = To goes on again and again, one shift further each lap. Each player's machine
-- shows its own copy of those same parts at the lap nearest its camera, out in the fog where nothing can be seen; the
-- server moves nothing. From, To and the shift are the saved place's own (measured with tools/endless/loop.py): they
-- belong to this map, and on another the loop stays off by itself (Near). Read when a server starts.
Config.Endless = {
	On = 1, -- 1: the Underworld goes on; 0: off, the map ends where it is built (1 for Hugo to try, 2026-11-25: not played or tested yet)
	From = 20628, -- the stretch begins here down the map (the Underworld's first neck)
	To = 23068, -- and ends here, at the same kind of neck
	ShiftX = -224, -- each lap is this far over to the side,
	ShiftY = -354.1, -- and this far lower: the same slope goes on (To - From is how far on it is)
	Laps = 44, -- at most this many laps, 107,360 studs, ten minutes at full pace: past it numbers as big as the places' begin to shake (131,072), and the lane ends as it does today
	Spare = 400, -- and none nearer than this to Workspace.FallenPartsDestroyHeight
	Near = 80, -- the loop stays off if its end and its start are further off each other than this (another map)
	Blend = 400, -- the lane's middle comes over from a lap's end to the next one's start in this many studs
	-- which things of the map go with the stretch: those whose middle is this far before From or past To, by folder
	Over = { Seabed = { 48, 32 }, Ground = { 64, 64 }, Walls = { 8, 8 }, Barrier = { 8, 8 } } :: { [string]: { number } },
	Gate = 60, -- the Underworld's own gate of flags stands across From: flags nearer its start than this aren't shown again
	Slab = 16, -- parts change laps together in slices of the map this thick
	Long = 32, -- a part that reaches further than this down the map either way is shown twice (a copy has the odd laps)
	Ready = 1500, -- a player's machine gets its parts in order when its camera is within this far of From,
	Batch = 400, -- this many things of the map a frame
	Hold = 4000, -- in a place that streams: a player this far before From is sent the stretch's parts, and keeps them
	Stream = 1, -- 1: the Underworld goes on in a place that streams too; 0: it stays off there
	-- the odds of the better sizes and of the colours, a hair better with distance (Hugo: "just very very slightly")
	OddsMinute = 0.01, -- by this share of themselves for each minute of riding past the built map's end,
	OddsPace = 175, -- at this pace, studs a second
	OddsMost = 0.1, -- and never by more than this share
}

-- The Underworld's end portal, B (Hugo's pick, 2026-12-06: the coral and bone arch round a deep swirl of orange and
-- blue-purple), and the way through it (Controllers/PortalController; docs/design/portal.md). All on the player's own
-- machine: built, moved and drawn there, nothing on the server. OFF until the lands past it are in (NULLROOM g2).
-- On is 1 on branch update2-release (NULLROOM u1, 2026-12-07: Update 2, The Second Dive, Hugo's "push update"): on for
-- the live game in the file, not by Studio's PortalOn. A publish from main (0) turns it off for everyone again
Config.Portal = {
	On = 1, -- 1: the portal stands at the end of lap Lap's first neck and riding into it takes you through; 0: nothing
	Lap = 2, -- it stands in this lap's copy of the Underworld's first neck (Config.Endless)
	Near = 1400, -- drawn only while the camera is nearer than this, studs (the Underworld's fog is whole at 1,200)
	Leave = 150, -- and taken out only once the camera is this much further than Near (a camera hovering at Near would re-add ~870 parts a frame)
	BuildAt = 2600, -- and built, a few parts a frame, once the camera first comes this near
	BuildBatch = 40, -- parts made a frame while building
	-- where you come out: nil is a stand-in until land 11 (Starfall Trench) is built: the same place two laps back (lap
	-- 0's copy of the neck), the same height and heading, so the ride and the herd go on as they were. g2 puts land 11's
	-- start here (its CFrame: where, and the way on)
	To = nil :: CFrame?,
	-- the pull: from when you are this many seconds from the portal's face (or this near, Close studs), the screen fills
	-- with light orange and the camera shakes harder and harder; then the cut, and you come out
	Lead = 2, -- seconds (at your speed toward it) before the face that it begins
	Close = 60, -- or this near the face, whatever your speed
	Pull = 2, -- the most it lasts, seconds: a slow fish comes out after this long, before it reaches the face
	Least = 1.5, -- the least it lasts: a fast fish's pull is stretched to this (it reaches the face first, all orange)
	Turned = 0.35, -- turned away (heading off it) before this share of the pull: it fades back; after it, you go through
	TurnedFor = 0.25, -- and only once turned away this long, seconds, and never within Close of the face (a hop's first frame or a fish's swing is not a turn)
	HoldMost = 1.5, -- full orange is held at most this long for the place you come out at to arrive
	HopMost = 8, -- and at most this long for a hop to land (the hop moves us): longer than a whole hop (Jump.Window 3.5 s, the leap and the reel), so a hop through the face always comes out
	-- the net: crossing the dam's face in the canyon, in the water, always takes you through (PortalController/Gate),
	-- whatever the pull missed; a move of more than this many studs in one frame is a teleport, not a crossing
	Jump = 600,
	FadeOut = 0.8, -- the orange fades out over this long as you come out, seconds
	Colour = Color3.fromRGB(255, 196, 140), -- the light orange
	Tint = Color3.fromRGB(255, 210, 160), -- the world turning warm under it (Lighting's own colour correction)
	Shake = 1, -- the pull's rumble at full (Shake.Presets.PortalPull), times; 0: none
	PopShake = 1, -- the one last shake as you come out (Shake.Presets.PortalPop), times; 0: none
	Again = 6, -- not again for this long, seconds
	-- What the server sees of it (NULLROOM u1, 2026-12-07: a client could say "PortalStream" from anywhere, and put its
	-- character in the second dive to raise its best depth and the board). The hole's middle in the place's own map,
	-- lap 0 (PortalController/Build's centre; tools/portal/pass_test.luau checks they agree); lap Lap's is this plus
	-- Endless.shift() x Lap.
	Site = Vector3.new(2951.82, -1767.8, 21268.79),
	-- The server counts a player as through the portal for the session (BestService.passed: from then on the second
	-- dive's depth counts for their best and the boards) once it sees them in the water this near the hole's middle,
	-- studs; and it takes "PortalStream" only from this near, or from someone already in the second dive
	SeenNear = 1400,
	-- what it may cost (docs/perf): the builder refuses more
	MostParts = 950,
	MostMoving = 330,
	MostLights = 3,
	MostParticles = 16, -- a second
}

-- The second dive (the partner's map, 2026-12-06; NULLROOM m1; docs/design/portal-areas.md, docs/design/second-dive.md):
-- one long dive behind the portal, built by tools/studio/areas/second/*.luau as Workspace.PortalAreas.SecondDive at
-- x -12,000, its five areas in HIS order as lands 11 to 15: Inside the Beast (its Beast's Mouth marker is the same
-- land), Starfall Trench, Glitch Sea, Clockwork Deep, The Golden Core. Hugo, 2026-12-06: his map and order as is.
-- The game sees it as more of the same dive: FishService builds its own lane and stream and keeps them at s past
-- Offset (Shared/Dives), the lands are published after the main ten (each Zone has its Dive), the HUD, the best depth
-- and the client's Course pick the dive by where you are. OFF (0) on main: nothing is read, built or published, and
-- the game is the one dive as before. Read when a server starts (and by the clients when they read the lands).
-- On is 1 on branch update2-release (NULLROOM u1, 2026-12-07: Update 2 live; the place must hold Workspace.PortalAreas
-- and the combined water: tools/studio/prepublish.luau checks). A publish from main (0) turns lands 11-15 off again
Config.SecondDive = {
	On = 1, -- 1: the second dive is read off the map (if it is there) and swum, its lands 11-15; 0: off, today's game
	Offset = 1000000, -- its stream's s (and its lane's) start here: far past the main stream with every endless lap
	SplitX = -6000, -- a place further toward -x than this is in the second dive (the main map is x -1,000 to 7,000)
	FirstLand = 11, -- its first land's number: its lands follow the main dive's ten
	-- marker names that are part of the land before them (the Beast's Mouth is the start of Inside the Beast)
	Merge = { ["BEAST'S MOUTH"] = true } :: { [string]: boolean },
	-- the depth gauge goes on from the portal: the Underworld's end portal is at 2,668 m (progression-2, "The end
	-- point"), land 11 starts 32 deeper (new-lands.md, "Depths"), and the Beast's Mouth's floor is 46 studs down: so
	-- metres there = 2,700 + (46 - 46). Metres in the second dive = studs below the surface + this
	MetresAdd = 2654,
	-- where the portal puts you (Config.Portal.To when On is 1): the ridden fish's root, so in the water at riding
	-- height, facing down the lane (+z). The room's PortalLanding marker (-12000, 1, -100) is on its dry floor, the
	-- player's spot on foot; a fish comes out past the room's strip instead: the lane starts at z 0 with its floor 46
	-- down (art/map/areas/second/path.json, local x 0), so 50 into the water and 22 over the floor
	Landing = Vector3.new(-12000, -24, 50),
	Ahead = 0, -- studs further down the lane (+z) than Landing
	-- a land with none of its own kinds yet (Config.Fish Home = that land) swims this land's: the Underworld's, as b1
	-- planned (progression-2, "Lands 11-15"). Aki's (m2) new kinds take over a land as soon as it has some.
	Roster = 10,
	-- a place is in the second dive only nearer the start than this, too (z): past it the main dive's endless laps,
	-- which go over toward -x by 224 a lap, are the only thing there (they pass SplitX at lap 40, z 118,000; the
	-- second dive's last lap ends by z 92,000)
	SplitZ = 100000,
	-- The Golden Core's last segment goes on for ever (Hugo, 2026-12-07: "add infinite loop to last segment"), as the
	-- main dive's Underworld does (Config.Endless: the same fields, the same sums in Shared/Endless as Endless.Second,
	-- each player's own machine showing the stretch's parts at the lap nearest its camera; the fish and the Oxygen as
	-- they are, the sizes' and colours' odds a hair better with distance). The map is built for it (tools/map/areas.py,
	-- "Loop": the stretch's end is its start moved on), and From, To and the shift are the map's own, written by
	-- tools/map/greybox.py into art/map/areas/second/path.json ("Loop"): copy them here after a rebuild
	-- (tools/creatures/second_loop_check.luau checks they agree). Off with the second dive, or with On 0.
	Loop = {
		On = 1, -- 1: the Golden Core goes on (when the second dive is on); 0: it ends where it is built
		From = 13226.7, -- the stretch's first line across the lane, z (30 studs before its first neck)
		To = 14956, -- and its last (30 before the neck a lap on)
		ShiftX = -61.6, -- each lap is this far over (toward -x, away from the main map),
		ShiftY = -279.2, -- and this far lower
		Laps = 44, -- at most (76,000 studs, about 7 minutes at full pace; its last lap ends before z 92,000: SplitZ)
		Spare = 400,
		Near = 80,
		Blend = 400,
		Over = { Seabed = { 48, 32 }, Ground = { 64, 64 }, Walls = { 8, 8 }, Barrier = { 8, 8 } } :: { [string]: { number } },
		Gate = 0, -- (no gate of flags at From: the flags at its first neck are the stretch's own, shown every lap)
		Slab = 16,
		Long = 32,
		Ready = 1500,
		Batch = 400,
		Hold = 4000,
		Stream = 1,
		OddsMinute = 0.01,
		OddsPace = 175,
		OddsMost = 0.1,
	},
}
-- (Studio only: Workspace's "SecondDiveOn" 1 switches it on for a test, nothing changed here; never in a live game.
-- With On 1 in the file, as on update2-release, it changes nothing)
-- (pcall'd: the offline Lune checks load this file with a RunService and a workspace that have neither)
local studioOn = pcall(function()
	assert(
		game:GetService("RunService"):IsStudio() and workspace:GetAttribute("SecondDiveOn") == 1,
		"not switched on in Studio"
	)
end)
if studioOn then
	Config.SecondDive.On = 1
end
if Config.SecondDive.On == 1 then
	local sd = Config.SecondDive
	local at = sd.Landing + Vector3.new(0, 0, sd.Ahead)
	Config.Portal.To = CFrame.lookAt(at, at + Vector3.new(0, 0, 1))
end

-- The dive-in (2026-11-16, the user: "make the dive in feel the best possible ... fish spawn too far away initially",
-- and, asked whether stepping off the start strip should itself be the first hop onto a fish: "Yes, aim for that".
-- docs/design/dive-in.md). Until then you dropped into 46 studs of water with about four fish in the first room, all
-- swimming away at the herd's pace 17 to 40 studs under you, and floated until you found the button. Now the sea
-- gathers at the gate (slower and higher there, picking up to its pace over the first stretch), stepping in is a hop
-- that takes the nearest fish by itself, and nothing sends a player who has not yet ridden back to the dock or
-- drowns them for missing. Every number is Claude's first go: unmeasured and unplayed.
Config.Dive = {
	AutoHop = 1, -- 1: dropping off the dock into the water starts a hop by itself; 0: you float, as before
	HopDelay = 0.15, -- seconds in the water first: the splash, and the server's word that we are in
	Reach = 110, -- that hop's reach, at least, studs: the dive must find a fish, however short the hop's own reach is made (Jump.GrabRange, GrabNear)
	AutoGrab = 1, -- 1: that hop takes the nearest fish in reach by itself; 0: it waits for a press or the glide's end, as any hop
	GrabAfter = 0.5, -- seconds into the hop before it may (the pop is seen first)
	GateShare = 0.5, -- (0.45 until 2026-11-17; 0.6 was tried and left the first room empty); the sea's pace at the gate, as a share of the land's: fish gather there. 1: no gathering
	RampTo = 220, -- and it is back to the whole pace this far down the stream, studs (0: no gathering, no rise)
	Rise = 0, -- at the gate fish swim this much higher than their place in the herd, studs, sinking to it by RampTo (12 until 2026-11-17, the user: "I don't like how far up you are in the first zone after you dive in". The first fish you land on is now down in the herd, 20 to 30 studs under the surface)
	-- The plunge (the same day: "when you first dive in, some VFX, a few bubbles, your camera follows a certain
	-- direction just for the dive in so that it feels and looks better"). As the dive's hop begins:
	Plunge = 10, -- the dive's hop goes down, not up: this much deeper than where it began, studs. An ordinary hop from floating rises Jump.Apex (20), which took the dive back up to the surface: measured, in at 21 studs under, then up to 12 before the pull-in. That was the "far up"
	PlungeTime = 0.6, -- over this long, seconds
	Splash = 46, -- bubbles thrown out where you went in (0: none),
	SplashReach = 13, -- this far, studs,
	SplashSound = 0.7, -- with a splash this loud
	Trail = 1, -- 1: bubbles stream off you all the way down (an ordinary hop leaves none in its glide)
	Shake = 0.8, -- the landing's shake at this strength, as you hit the water (0: none)
	Fov = 9, -- the view kicks this much wider, degrees
	Camera = 1, -- 1: the view turns to look the way you are going, down the lane, and tips down at the fish below; 0: it stays where you had it
	CameraPitch = -34, -- how far down it tips, degrees (a hop rests at Jump.CameraPitch, -30; riding at Camera.RestPitch, -12)
	-- The leap (2026-11-23, the user: "make a sick dive animation for when the player jumps into the water initially
	-- from the dive stand. We need nice camera angles, a splash and stuff. leave sound fx for now. We will need to make
	-- sure it looks good and natural and dynamic"). Running off the start strip's lip is a dive: a crouch, a high arc out
	-- over the water turning head first, a splash, and in, while the camera swings round to watch it, and then the
	-- dive's hop above takes over under the water. DiveController (on our own screen; the others see the arc, the pose and
	-- the splash). Claude's numbers, measured by script (tools/studio/dive_leap_check.py), switched on by the user.
	Leap = 1, -- 1: running off the lip is the dive; 0: you drop in as before (nothing of the leap runs). On for everyone on the user's word, 2026-11-23
	LeapCam = 1, -- 1: the camera films the dive; 0: the view is left as it is
	Flip = 0, -- 1: a forward somersault in the air, tucked
	LeapAhead = 2.5, -- the line that starts it is this far in from the lip, studs, the whole width of it: the same for a runner and a rider
	LeapMinSpeed = 8, -- crossed going out at least this fast, studs a second (slower: it starts as you go over the edge)
	LeapCone = 40, -- the dive goes out within this many degrees of straight out from the dock, whichever way you ran,
	LeapRefuse = 75, -- but running more than this far off straight out (along the edge) does not start it (going over the edge does)
	LeapCrouch = 0.1, -- the crouch at the edge, seconds (none when you are over the water already)
	LeapHigh = 11, -- the arc's top over where you left, studs
	LeapFar = 24, -- and where it meets the water, studs out
	LeapTime = 0.85, -- from leaving the edge to the water, seconds
	LeapDepth = 16, -- on in a straight line, easing to a stop this far under the surface, studs (never nearer the seabed than 8)
	LeapSink = 0.45, -- over this long, seconds
	LeapHold = 1.2, -- in the water this long and the hop above has not begun (still on the dock to the server): the dive lets go, seconds
	LeapBlend = 0.45, -- as the hop takes over, the body turns from the dive's angle to the hop's over this long, seconds
	LeapLean = 12, -- leaning forward this much in the crouch, degrees
	-- the camera's moves (the side it goes to is the side it is on already)
	LeapCamSide = 10, -- first low beside the edge, this far to the side, studs,
	LeapCamBack = 7, -- this far back from the edge,
	LeapCamLow = 1.2, -- this high over the floor, looking up as you take off
	LeapCamCraneSide = 8, -- then craning up and over with you: at the top this far to the side,
	LeapCamCraneBack = 7, -- this far behind,
	LeapCamCraneUp = 5, -- and this far over you
	LeapCamHighBack = 13, -- then high behind where you go in: this far back from it,
	LeapCamHigh = 9, -- this high over the water, looking down at the splash
	LeapCamOver = 0.15, -- then just over the water behind the splash until this long after you went in, seconds (0: no stop there),
	LeapCamOverHigh = 2.5, -- this high over it
	LeapCamThrough = 0.25, -- then through the surface after you, quickly (between the surface and the riding camera's line the view is inside the water's lit layers, all white): under it this long after you, seconds
	LeapCamFollow = 12, -- following this far straight back from you, studs (9 up your line until 2026-11-23: 4 to 6 studs off you, through the surface inside the splash),
	LeapCamFollowUp = 3, -- and this far over you
	LeapCamHandBack = 0.5, -- and handing over to the riding camera over this long, seconds
	LeapCamWide = 12, -- the view widens by this much at the top, degrees
	LeapCamBank = 4, -- and banks this much through it, degrees
	LeapCamLead = 0.12, -- it looks where you will be this far ahead, seconds,
	LeapCamLeadMost = 3, -- but never more than this many studs ahead (unheld, 9 studs into the water put you at the top edge of the view)
	LeapCamKeep = 0.33, -- and turns to keep you within this middle share of the view's height (1/3: the middle third; 1: no keeping)
	LeapLookOff = 40, -- the mouse or stick moved this much (pixels; a stick counts 400 a second pushed right over) gives the view back at once
	-- the splash (every screen, for anyone going in fast)
	LeapCrown = 10, -- big blocks (1.5 to 3 studs) thrown up and out in a wide crown (0: none; 16 smaller ones until 2026-11-23 read as specks)
	LeapCrownHigh = 9, -- this high, studs (by how fast they went in)
	LeapColumn = 5, -- the mound of water that heaves up in the middle and drops back, this high, studs (0: none; a thin 14 stud column until 2026-11-23)
	LeapRing = 14, -- the foam ring spreads this far out from where they went in, studs (0: none)
	LeapSplashFrom = 20, -- going in faster than this makes a splash, studs a second,
	LeapSplashFull = 60, -- the whole splash at this fast
	LeapSplashMost = 4, -- at most this many splashes at once
	LeapSplashFar = 300, -- none further from the camera than this, studs
	LeapSplashNear = 8, -- a splash's blocks fade out nearer the camera than this, studs (gone at a third of it): the view never goes white inside one
	-- the leap on the ride fish (2026-11-23, the user: "if you are on a fish and you dive into the water you should have
	-- a slightly different but similar dive animation"). Riding the equipped fish on land (Equip), running off the lip is
	-- the fish's own dive: a lower, longer arc, nose up, over and nosing in, the rider tucked down on its back, the
	-- camera further back. A bigger fish leaps higher, further and slower, and splashes bigger. Every fish dives (2026-11-24;
	-- until then one that would hit anything on the way dropped in: 46 of 78 kinds at their own size). Claude's numbers,
	-- checked offline (tools/dive/fish_dive_check.luau) and by script in Studio (2026-11-25), not played by hand
	LeapMounted = 1, -- 1: on the ride fish, running off the lip is its dive; 0: it drops in as before (nothing of it runs). 1 on branch fish-dive since 2026-11-24 (Hugo: "make sure each fish gets a diving animation just like the player does"), not played by hand
	LeapMountedHigh = 4, -- the arc's top over where it left, studs (for a fish LeapMountedSize long),
	LeapMountedFar = 34, -- where it meets the water, studs out,
	LeapMountedTime = 1.1, -- and from leaving the edge to the water, seconds
	LeapMountedSize = 12, -- a fish this long (studs) leaps as above; the high and the far go as the square root of its length over this, the time as its 0.35th power,
	LeapMountedLeast = 0.75, -- that share never under this,
	LeapMountedMost = 8, -- nor over this: a longer leap takes a long fish's tail clear of the dock before it sinks (2 until 2026-11-24: an 80 stud fish's leap ended with half of it on the dock; at 4 a 200 stud one's last 61 studs went down through it, at 8 40, for half a second more; and the pace never over the server's land pace check, Equip.PaceRoom)
	LeapMountedRise = 0.1, -- the arc's top is this share of the fish's length over where it left, at least: room for its nose to come up with its tail still over the floor
	LeapMountedTail = 30, -- in the air its nose never tips so far down that its tail would stand this much over its saddle, studs (the arch's beam is 54 over the floor)
	LeapMountedCam = 1.25, -- the camera's distances (its moves and the chase) times this, times that share (2 at most) to the 0.7th power,
	LeapMountedFrame = 0.7, -- or, for a bigger fish, as far back at the top of the arc as this times the fish's length (or 1.6 times its width or height): the whole of it and the rider in the view
	LeapMountedSide = 24, -- but never this far to the side, studs: what is left goes back instead (the gate's walls are 48 from its middle)
	LeapMountedSwim = 1, -- how much of its own motion the fish has in the leap: its keyed swim, its fins out over the top and swept back going in, its tail up, a short one's back arched (0: rigid but for the tilt)
	LeapMountedRoom = 8, -- the camera rises over the fish's back this far out from its sides and ends, studs (more for a bigger fish), so it never goes through it
	LeapMountedAloft = 3, -- from this many times the diver's distances up, the camera is not pulled in before the water to what is between it and the rider (the gate's arch, for a moment: pulling in was a jump of up to 196 studs); it goes under after the fish whatever its size, if there is room (DiveController, placeCamera)
	LeapMountedThrough = 0.6, -- the camera stays over the water behind the splash this long after the fish goes in, seconds (the server swaps the land fish for the water fish meanwhile)
	LeapMountedLevel = 0, -- under the water the fish levels to this many degrees nose down (the water fish it is swapped for is level; 10 until 2026-11-24)
	FirstDockWait = 20, -- seconds floating at the surface by the dock before a player who has not ridden yet this dive is put back on it (Oxygen.DockWait once they have)
	ForgiveMiss = 1, -- 1: a hop from floating that lands on nothing, before the first ride of a dive, leaves you floating; 0: it drowns you as any miss does
}

----------------------------------------------------------------------------------------------------------------------
-- The auras: their prices, the stall, and how the flame is drawn

-- The twelve auras (Shared/Auras: names, colours, what each multiplies; docs/design/auras.md). Bought one after another
-- at the Auras stall, AuraService. The multiplier is on what the seahorse gives (TrainService), nothing else.
Config.Aura = {
	On = 1, -- 0: no aura can be bought (the stall says SOON); those worn stay
	-- Early prices keep the original ladder. Tiers 7 to 12: the slower pacing (2026-12-01, slower-pacing.md); 11
	-- and 12 are the endgame, bought after the Underworld. Each stays under the seahorse level of its number.
	Prices = {
		100,
		2000,
		40000,
		800000,
		15000000,
		300000000,
		1500000000,
		40000000000,
		100000000000,
		350000000000,
		15000000000000,
		50000000000000,
	} :: { number },
	-- Tiers 13 Hadal and 14 Maelstrom (NULLROOM a1, 2026-12-06; numbers from docs/design/progression-2.md). OFF until
	-- Hugo picks: 1 sells them (Shared/Auras puts them after Leviathan, and MorePrices after Prices). Read once, when the
	-- game starts, by server and client alike
	More = 0,
	MorePrices = { 120000000000000, 400000000000000 } :: { number }, -- $120T, $400T
	-- which version of each is drawn (Shared/AuraVolume.more), both as big as Leviathan (Hugo picks one each): 1 two-tone
	-- (its colour and an accent: Hadal emerald and chartreuse, Maelstrom deep gold and platinum); 2 a pattern (Hadal:
	-- two emerald serpents coiled opposite ways, a double helix; Maelstrom: every ribbon whirls one way, faster, to
	-- white-hot heads). Read when an aura is put on
	Look13 = 1,
	Look14 = 1,
	Near = 30, -- the stall sells within this many studs of its ring (Dock.Stations.Auras), as the sub's stand
	BuyAgain = 0.5, -- one ask at a time: a second press within this many seconds is the same click, seconds
	Look = 2, -- 2: round the body in 3D (Shared/AuraVolume); 1: the flame (draft 4); 0: draft 2's particles. Read live
	-- Look 2, when it shows (Hugo, 2026-11-25: "it should also fade out when moving and fade in when standing still, this
	-- shouldnt apply to riding, always seeing the aura"). Everyone's by their own movement, on every machine
	FadeIn = 0.5, -- standing still on foot: seen over this long, seconds
	FadeOut = 0.25, -- moving on foot (swimming always): gone over this long, seconds
	MoveAt = 2, -- over this speed is moving, studs a second (walking is 16 and up),
	StillAt = 0.8, -- and under this,
	StillFor = 0.12, -- for this long, is standing still, seconds
	SpeedOver = 0.08, -- the speed is smoothed over this long (another player's place comes in steps), seconds
	Hop = 1, -- 1: the hop from fish to fish is part of the ride, seen; 0: it is moving
	-- Look 2, how it stands round a rider and what they ride, studs
	RideWide = 12, -- never further than this out to its sides,
	RideLong = 20, -- and to its ends, however big the fish is
	RideDeep = 12, -- from no more than this under the rider, to this over them
	RideGrow = 2.2, -- its pictures are up to this many times as big
	RideMore = 1.5, -- and up to this many times as many
	RideWisps = 18, -- at least this many wisps a second round a fish (the first tiers' few would be lost round it)
	EyeCalm = 0, -- 0: our own is as everyone else sees it, whole. 1: a calmer one to steer through, no haze and no pillar:
	EyeShare = 0.5, -- it reaches to this share of the way to our camera (RideController's, some 17 studs),
	EyeGrow = 1.5, -- its pictures are up to this many times as big,
	EyeStrength = 0.6, -- and tier 12's is this strong (tier 1's whole, those between in between)
	RideLean = 0.5, -- the share of the fish's pitch it follows (0: always upright; never its roll)
	-- Look 2, smaller and less apparent (Hugo, 2026-11-25: "make auras less apparent and especially not as big( cover
	-- player especially ) when riding on fish, should be way smaller in general when riding a fish"). One switch, read live:
	-- 0: as it was built, round the whole fish; 1, 2, 3: version A, B or C of Smalls. With one of them the Ride dials over
	-- this one (but RideLean) and EyeCalm say nothing: riding it is round the rider only, whatever the fish is, and every
	-- piece of it is drawn behind the rider's own body, for the wearer and for everyone else
	Small = 1, -- Hugo chose A on 2026-11-25
	-- A (small), B (smaller), C (tiniest). On foot: Strength (how solid all of it is), Reach, Tall and Pictures (how wide,
	-- how tall and how big its pictures are), each a share of what it was, and Foot: the share of one piece on top of that
	-- (a piece not named is 1). Riding, from tier 1's to tier 12's: Wide (out from the rider, studs: the arms end at 2), High
	-- (studs) and Wisp (a wisp's size, studs; every other picture in step with it); Solid (how solid all of it is) and Ride: the
	-- share of each piece (a piece not named is not drawn at all). Its foot is Lift over the fish's back, its near side is drawn Back
	-- studs behind the rider's middle or more, but the pieces in Low: those really go round the rider, no higher over its
	-- foot than this, studs. Wisps: at least this many a second (tier 1 must be seen too)
	Smalls = {
		{
			Name = "A",
			Strength = 0.8,
			Reach = 0.92,
			Tall = 0.85,
			Pictures = 0.88,
			Foot = {
				Haze = 0.3,
				Arcs = 0.7,
				Flames = 0.9,
				Pillar = 0.35,
				Ring = 0.6,
				Pool = 0.4,
				Light = 0.5,
				Shock = 0.6,
				Serpent1 = 0.75,
				Serpent2 = 0.75,
			},
			Wide = { 2.7, 3.5 },
			High = { 2.8, 4.2 },
			Wisp = { 2.5, 2.65 },
			Solid = 0.95,
			Back = 0.8,
			Lift = 0.9,
			Low = { Ribbon = 1.5 },
			Wisps = 18,
			Ride = {
				Wisps = 1,
				Flames = 0.7,
				Shafts = 0.3,
				Embers = 0.9,
				Spray = 0.4,
				Arcs = 0.6,
				Crown = 0.6,
				Ribbon = 0.7,
				Ribbon2 = 0.7,
				Serpent1 = 0.6,
				Serpent2 = 0.6,
			},
		},
		{
			Name = "B",
			Strength = 0.66,
			Reach = 0.85,
			Tall = 0.74,
			Pictures = 0.8,
			Foot = {
				Haze = 0.15,
				Arcs = 0.55,
				Flames = 0.85,
				Pillar = 0.25,
				Ring = 0.45,
				Pool = 0.3,
				Light = 0.3,
				Shock = 0.5,
				Serpent1 = 0.65,
				Serpent2 = 0.65,
			},
			Wide = { 2.5, 3.1 },
			High = { 2.6, 3.7 },
			Wisp = { 2.2, 2.3 },
			Solid = 0.9,
			Back = 0.8,
			Lift = 0.8,
			Low = { Ribbon = 1.3 },
			Wisps = 18,
			Ride = {
				Wisps = 1,
				Flames = 0.5,
				Embers = 0.8,
				Arcs = 0.45,
				Crown = 0.5,
				Ribbon = 0.7,
				Ribbon2 = 0.55,
				Serpent1 = 0.5,
				Serpent2 = 0.5,
			},
		},
		{
			Name = "C",
			Strength = 0.55,
			Reach = 0.78,
			Tall = 0.64,
			Pictures = 0.72,
			Foot = {
				Haze = 0.1,
				Arcs = 0.4,
				Flames = 0.8,
				Pillar = 0.2,
				Ring = 0.35,
				Pool = 0.2,
				Light = 0,
				Shock = 0.4,
				Serpent1 = 0.55,
				Serpent2 = 0.55,
			},
			Wide = { 2.4, 2.7 },
			High = { 2.4, 3.2 },
			Wisp = { 1.95, 2 },
			Solid = 0.85,
			Back = 0.8,
			Lift = 0.7,
			Low = { Ribbon = 1.1 },
			Wisps = 18,
			Ride = {
				Wisps = 0.9,
				Flames = 0.35,
				Embers = 0.7,
				Arcs = 0.3,
				Crown = 0.4,
				Ribbon = 0.7,
				Serpent1 = 0.45,
			},
		},
	} :: { { [string]: any } },
	-- Look 2, what is drawn (Shared/AuraVolume.detail: 3 all of it, 2 about two thirds, 1 a few pieces)
	WholeTo = 70, -- all of it to this far from the camera (then about two thirds), studs,
	FewFrom = 130, -- and a few pieces from here to Auras.DrawRange
	Full = 3, -- others' auras drawn whole at once, the nearest,
	Half = 4, -- and the next ones at two thirds
	PhoneOwn = 2, -- on a phone: our own,
	PhoneMost = 1, -- and the most anyone else's is
	Lights = 4, -- this many auras at most give light: our own, then the nearest (0: none)
	-- How Roblox draws the pictures, found in Studio (2026-11-25: 2 and -1 are the right way up, joined). Read live
	Turn = 2, -- quarter turns clockwise of the Beams' pictures, 0 to 3
	Scroll = -1, -- which way the flame's picture runs along its Beams
	Behind = 1, -- the Beams' and particles' push behind the wearer, times this (-1: the engine's sign is the other way)
	SeatEase = 0.25, -- from the seated flame to the standing one and back over this long, seconds
	FlareGap = 0.3, -- flares nearer together than this are one, seconds
	PutOnOver = 0.95, -- the burst and the rise are over after this long, seconds
}
if Config.Aura.More ~= 0 then
	for _, price in Config.Aura.MorePrices do
		table.insert(Config.Aura.Prices, price)
	end
end

----------------------------------------------------------------------------------------------------------------------
-- The submarine: the bought ride to deeper lands, its prices, and the land titles on the way

-- The submarine (Hugo, 2026-11-17: "you should jump in the water start swimming while the submarine swims in and
-- picks you up, then swims really fast to your destination"; docs/design/submarine.md). Bought tier by tier at the hub:
-- tier N carries you to land N + 1 or any land before it. Every number is a first go, unplayed; the prices are guesses.
Config.Sub = {
	On = 1, -- 0: no sub; stepping off the dock is always the dive-in
	-- tier 1 (to land 2) .. tier 9 (to land 10). The user, 2026-11-24: "Price subs with the tuning chat, they should be
	-- fairly pricey": the tuning chat's, 23 to 41 min of income each for tiers 1 to 6 (docs/design/progression.md)
	Prices = { 75000, 500000, 5000000, 50000000, 500000000, 5000000000, 8000000000, 200000000000, 4000000000000 } :: { number },
	Free = 0, -- 1: every sub costs nothing (Hugo, 2026-11-18: "let upgrades be free for now", until 2026-11-24)
	Near = 30, -- the stand's shop works within this many studs of its ring (Dock.Stations.Sub), studs
	-- (task f2, Hugo 2026-11-20: "make animation and travelling slightly faster, make travelling faster the further
	-- away the destination too". The phases are about a fifth shorter than the first go's, in brackets)
	-- (2026-11-24, Hugo: "make it a little shorter and speed it up (just the animation getting onto it (at most 2-3
	-- secs)": getting on is 1.95 s, was 2.56; the same swim, scoop and camera move, played quicker)
	Approach = 1.2, -- seconds swimming at the surface while the sub swims in (1.6; 2.0 at first)
	Pickup = 0.75, -- the scoop onto its seat (0.96; 1.2 at first)
	SwimOut = 12.8, -- you swim this far out to where it takes you, studs (however long Approach is: nearer, the dock's wall pulls the camera in)
	Speed = 620, -- its top speed down the lane for a trip of no length, studs a second (520 before task f2: then the top for every land up to MaxRide)
	SpeedPer = 0.17, -- and this much more a second for every stud of the trip: about 960 to land 2, 2,200 to land 5, 4,300 to land 10
	UpShare = 0.2, -- the run's share spent picking up to the top speed (1.2 s whatever the run before task f2)
	DownShare = 0.25, -- and slowing from it to DropSpeed (1.6 s before): shares, so a far land's faster run has as big a burst
	MinRide = 3.2, -- the run takes at least this long, seconds (4): a short trip at a lower top speed
	MaxRide = 7, -- and at most this long (10, the reference's flight): a far land past it is reached at a higher top speed still
	Stock = 6, -- herd fish put in the water just ahead of the drop point before you arrive, so the fling always has fish to hook
	StockAt = 2.5, -- seconds before the drop
	Arrive = 0.64, -- seconds at DropSpeed with "NOW ARRIVING" before the drop (0.8)
	DropSpeed = 90, -- its speed as it lets you go: the fling's hop leaves at this (Config.hopFrom)
	Drop = 0.8, -- the fling: the nose comes up and you are thrown (1.0)
	FishIn = 1.12, -- your fish's swim up beside the sub, seconds (1.4; it begins before Arrive)
	Kick = 0.48, -- the kick off the sub onto your fish, seconds (0.6)
	Into = 150, -- you are dropped this far into the land, studs
	Lift = 34, -- the sub runs this high over the floor, studs (kept under the surface)
	Sample = 60, -- the path's points, this far apart, studs
	FishSide = 16, -- your fish swims this far beside the sub, studs
	Under = 17, -- the sub comes up this far under the surface to take you (its seat is 7 over its middle: you swim about 9 under)
	LandSlack = 40, -- the kick's landing: how far from the fish the server still believes us, studs
	Late = 2.5, -- seconds past the drop with no word from the player's machine before the server lets them go itself
	Shake = 1, -- the pick-up's and the kick's shakes, at this strength (0: none)
	Fov = 18, -- the run's view, this much wider at full speed, degrees
	FovFar = 10, -- and up to this much wider again the faster a far land's run goes, degrees,
	FovFarAt = 4000, -- all of it at this speed, studs a second (none at Speed)
	Distance = 30, -- the camera's distance behind the sub on the run, studs
	-- the propeller's turn (docs/design/sub-props.md, "The turn rule"; Hugo, 2026-11-24: "screw for submarine propeller")
	PropIdle = 4, -- radians a second with the sub standing, and on the shop's cards (4 before too)
	PropPerSpeed = 0.04, -- and this much more for every stud a second (0.12)
	PropStepMost = 30, -- but never further than this in one frame, degrees (no cap before: at speed it stood still or ran backwards)
	PropBlurFrom = 150, -- the blur disc in the blades starts to show at this speed, studs a second
	PropBlurFull = 450, -- and shows the most from this speed
	PropBlurMost = 0.2, -- how solid it gets (0: no disc)
	-- the bubble trail behind the screw (Hugo, 2026-11-24: "add a bubble trail right behind the propeller";
	-- docs/design/sub-props.md, "The bubble trail"; Shared/SubModels makes it, SubController sets how many).
	-- The bubbles travel with the sub and stream back from the screw's end, so the trail is WakeSpeed x WakeLife
	-- studs long whatever the sub's speed: about 10. Tuned in Studio on trips of tiers 1, 8 and 9 (task s2,
	-- 2026-11-24): at 70 a second with a 12 degree cone the rings lay over one another and the screw's middle was one
	-- white glare (the camera looks along the trail); fewer, bigger and fanned wider they read as rings.
	-- Too thin or too thick: WakeMost first, then WakeSize, then WakeBright (under about 3 the faint picture is gone).
	WakeLeast = 6, -- bubbles a second with the sub standing: a lazy dribble (0: none until it moves)
	WakePerSpeed = 0.25, -- and this many more for every stud a second: 28 a second at the drop's 90
	WakeMost = 36, -- but never more than this (from 120 studs a second: every run's fast part). About 14 in the trail at once (70: a white glare)
	WakeSpeed = 26, -- how fast they stream back from the screw, studs a second
	WakeLife = 0.4, -- and how long one lasts, seconds
	WakeSpread = 24, -- the stream's cone, degrees either side of straight back (12: the rings lie over one another from behind)
	-- (the bubble's picture is a soft ring a little over half as wide as the size given: 2 draws a ring 1.1 across)
	WakeSize = 2.6, -- a bubble just behind the screw, studs (each a quarter bigger or smaller, by chance) (2)
	WakeSizeEnd = 1.4, -- shrinking to this at the trail's end, the end nearer the camera (tier 9's passes close under it) (0.6: the rings were gone before they were seen apart)
	WakeSee = 0.1, -- how see-through a bubble is at its clearest, just behind the screw (0: solid); it comes in faint and fades out along the trail (0.15)
	WakeBright = 3.5, -- the bubbles' brightness (the aura shop's bubbles: 3.5; the picture itself is faint)
	WakeRise = 3, -- they rise a little as they go, studs a second squared
	-- the escort (Hugo, 2026-11-24: "you should also hop from fish to submarine while seeing the fish swim off next to
	-- you looping left and right then come back once you arrive"; docs/design/submarine.md, "From the fish onto the
	-- sub"): the rider who went in on their ride fish. Where it swims is Shared/SubTrip (escort); check a change with
	-- tools/subs/escort_check.luau. Played by script in Studio (2026-11-25), not by hand
	Escort = 1, -- 0: the ride fish only swims up at the end, as for a rider who went in on foot
	EscortOut = 40, -- the fish carries you this far out to the sub, studs (and 0.6 of what it has behind its saddle,
	EscortOutMost = 140, -- but never further than this), all in Approach's seconds
	EscortStart = 45, -- it sets off at this pace (the dive's, as it hands over), studs a second
	EscortFrom = 170, -- the sub comes in from this far behind where it takes you, studs (further for a long fish: from behind its tail),
	EscortWait = 0.1, -- setting off at this share of Approach,
	EscortAside = 0.6, -- and by this one the fish has drawn aside, off the sub's line
	EscortGate = 45, -- the sub comes in through the gate: half its width (48: tools/map/greybox.py, GATE), less 3 for the lane not being dead straight past it, studs
	EscortBack = 130, -- on its back the camera is behind its tail, but never further behind you than this, studs (90: in the tail of one 200 long)
	EscortThin = 0.8, -- and while the camera is in its body all the same (or this near it: EscortThinRoom, studs) it is this see-through on its rider's screen (0: solid)
	EscortThinRoom = 2,
	EscortUnder = 20, -- the sub takes you off it this far under the surface, studs (Under, for a swimmer: room for the view over its back)
	EscortOver = 1, -- its saddle is this far over the sub's seat as you hop, studs
	EscortHopFrom = 0.12, -- you leave the saddle at this share of Pickup,
	EscortHopTo = 0.8, -- and are on the seat at this one
	EscortHopUp = 6, -- the hop's top over the straight line, studs
	EscortDip = 1.6, -- the fish dips this far as you push off it, studs
	EscortGap = 4, -- it keeps this far off the hull (as banked as it gets) and the lane's sides, studs
	EscortOpen = 1100, -- studs of the run (0.15 of a short one) with the fish in its place beside the sub as far as the water's sides go: the sub eases onto its line after it
	EscortPeel = 0.9, -- seconds it takes to swing off its place beside the sub into the sweeps (over 30 long, up to 1.6 times it)
	EscortPeriod = 2.4, -- one sweep left and right again takes at least this long, seconds, for a fish up to 20 long (a longer one up to 1.7 times it; whole sweeps fill the run: 1 to lands 2 to 4, 2 further down)
	EscortWide = 8, -- it swims out this far past the point where it is clear of the hull, studs
	EscortLead = 8, -- beside the hull it is this far (and half of half its own length) ahead of the sub's middle; crossing ahead of the nose, this far past clear of it, studs
	EscortLoopLong = 75, -- a fish longer than this never goes over or under the hull, but round its nose, studs
	EscortAhead = 9, -- ahead of the nose it swims this far over the sub's middle (seen over the hull), kept under the surface, studs
	EscortRise = 5, -- and rises and falls this much as it does, studs
	EscortYaw = 34, -- it turns its nose at most this far into a sweep, degrees,
	EscortSwing = 14, -- and a long one less: its ends never swing out further than this, studs
	EscortTip = 17, -- it tips up or down at most this far going over and under, degrees
	EscortBank = 38, -- it banks at most this far into each turn, degrees
	EscortBankAt = 130, -- most of it at this much push to the side, studs a second squared
	EscortPace = 75, -- how it turns and tips goes against this pace, and its tail beats to it, studs a second
	EscortReturn = 0.9, -- seconds it takes to come back to its place beside the sub (over 30 long, up to 1.6 times it),
	EscortSettle = 0.2, -- and it is there this long before the kick, seconds
	EscortKickLead = 24, -- a long fish waits this far ahead for the kick (its tail out of the camera's way), studs at most
	EscortFade = 0.5, -- a fish given up in the middle (unequipped) swims off and fades for this long, seconds
	-- the air hop (Hugo, 2026-11-25: "make the player jump off the fish mid air then instantly hopping on the submarine
	-- that should fly in then splash into the water, the animation should be fast enough to where the player has fun";
	-- docs/design/submarine.md, "The air hop"). Where everything is in it: Shared/SubAir. Check a change with
	-- tools/subs/air_check.luau. None of it played yet. Every Escort number above is still in use: the swim to the sub
	-- and the hop under water (EscortOut to EscortAside, EscortBack to EscortDip) are the old hop's, which AirHop 0
	-- brings back exactly, and which still runs when a leap gets no air hop (a step off the lip with no leap, a lost
	-- message); the rest are the swim beside the sub, the same for both. Made shorter, the camera steadier and the
	-- trail weaker the same day (Hugo: "a little slow, can you make it shorter without making it awkward"; task f1):
	-- what each number was before is in the note
	AirHop = 1, -- 1: on the ride fish with a trip set, the hop onto the sub is in the air; 0: under water, as on 2026-11-24
	AirAt = 0.6, -- you jump off at this share of the way to the top of the fish's arc,
	AirAtLeast = 0.3, -- but not sooner than this after the leap began, seconds (the server's word has to be back),
	AirAtMost = 0.48, -- nor later than this
	AirCrouch = 0.12, -- the anticipation: you crouch on its back for this long before, seconds
	AirPush = 1.6, -- the fish dips this far as you push off it, studs
	AirHopTime = 0.35, -- from the saddle to the seat, seconds
	AirClimb = 25, -- up to a seat more than this far over the saddle (a big fish), studs,
	AirClimbSlow = 0.003, -- it takes this much longer for each stud,
	AirClimbMost = 0.1, -- at most this much, seconds (and you jump half of that sooner)
	AirOver = 12, -- the hop's top is about this far over the seat, studs (over the sub's tower as it goes by under you)
	AirDown = 75, -- and you come down onto the seat at this speed, studs a second
	AirAhead = 23, -- the seat meets you this far ahead of where you left the saddle, studs
	AirAheadLong = 0.35, -- or this share of what the fish has ahead of its saddle,
	AirAheadMost = 45, -- at most this far
	AirLater = 0.4, -- where the fish's nose comes up in the sub's way, you jump later by up to this much, seconds
	AirLate = 0.25, -- word of the trip coming after the moment to jump: you still get at least this long in the air, seconds
	AirSquash = 1, -- the squash as you land on the seat (0: none)
	AirDip = 1.6, -- and the sub dips this far under you, studs,
	AirNod = 5, -- its nose this much, degrees,
	AirDipTime = 0.3, -- for this long, seconds
	AirSpeed = 95, -- the sub's speed as its seat meets you, studs a second,
	AirRush = 1500, -- faster by this much for every second before it (studs a second squared),
	AirRushFrom = 0.18, -- up to this long before it, seconds (from here on it is level with you)
	AirSeen = 1.1, -- it is there this long before it meets you, seconds
	AirFrom = 200, -- and in sight from this far back on its way in, studs
	AirSwoopFrom = 75, -- further back than this it comes swooping down, over the hub's stands, studs:
	AirSwoop = 0.005, -- higher by this much for every stud of that squared
	AirGap = 2, -- its hull passes this far over the fish's box (and off the gate's arch), studs
	AirRiseMost = 90, -- at most this much higher for that, studs
	AirSlopes = { 0, 10, 16, 20, 24, 28, 32, 36, 40, 44 } :: { number }, -- the slopes it may come in down, degrees: level, under the gate's beam; else over the arch
	AirArch = 88, -- the lip is this far in front of the dock's spawn, studs (tools/map/greybox.py); the gate's arch against the lip:
	AirBeam = { 68, 54.5, 70, -21, -7 } :: { number }, -- the beam and the sign: half the width, from this high, to this high, from this far behind the lip, to this
	AirCrest = { 46, 70, 80, -21, -7 } :: { number }, -- and the wave on it (tools/map/hub_kit.py, arch)
	AirFall = 0.4, -- from the seat to the sub's middle in the water, seconds at least (longer from high up: the fish that leap highest)
	AirFallPace = 520, -- but never faster over the water than this, studs a second,
	AirFallDrop = 460, -- nor going down at more than this
	AirOutMost = 320, -- as it reaches the water it goes out at most this fast, studs a second,
	AirDownMost = 280, -- and down at most this fast
	AirFallLeast = 45, -- it comes down at least this far out, studs; further past a long fish's nose,
	AirFallMost = 380, -- at most this far
	AirNose = 30, -- its nose goes down at most this far, degrees
	AirSoon = 1.5, -- a fall that ends later than this after the fish left the lip: other ways in are tried for a sooner one, seconds
	AirUnder = 0.3, -- from the splash to the run, seconds
	AirBankIn = 0.4, -- it banks into the run's first bend over this long, seconds
	AirRun = 150, -- the run begins at this speed, studs a second (no stop)
	AirCam = 34, -- the camera this far behind you in the leap, studs, and more for a big fish:
	AirCamLong = 0.15, -- by this much of what it has behind its saddle,
	AirCamMost = 45, -- at most this far
	AirCamUp = 10, -- and this far over you, or
	AirCamClear = 4, -- this far over the fish's back and off the sub's hull
	AirCamNod = 0.65, -- it looks up (and down) after you by this share of the way to you, all of it by the run's start
	AirCamTurn = 3, -- it is put where it turns no more than about this in a 60th of a second, degrees
	AirCamRise = 0.36, -- it rises to over the sub in this long, once that has gone by over it, seconds
	AirCamIn = 0.45, -- seconds it takes from the player's own view to there
	AirCamSub = 32, -- in the sub's fall it is this far behind its middle, studs,
	AirCamSubUp = 14, -- and this far over it,
	AirCamNose = 1.2, -- and as much higher as its tail is over its nose at that distance, times this
	AirFov = 10, -- the view kicks this much wider at the splash, degrees
	AirShake = 1, -- the landing's and the splash's shake, at this strength
	AirSplash = 1, -- the sub's splash, at this strength (0: none)
	AirWake = 0.35, -- the sub's bubble trail from the splash on, times this (none in the air),
	AirWakeIn = 0.8, -- up to the run's own over this long from its start, seconds
	AirSwim = 0.85, -- the fish takes this long from its own splash to its place beside the sub, seconds (over 30 long, up to 1.6 times it)
	AirPace = 60, -- it swims on at about this pace in between, studs a second
	AirPeel = 0.25, -- it begins its sweeps at this share of that
	AirWeave = 1.8, -- a sweep left and right needs at least this long, seconds: with less of the run left it stays beside the sub
	AirSlack = 0.7, -- the server believes a leap begun at most this long before its word came, seconds,
	AirReach = 45, -- and this far from where it has the player, studs
}

-- The land titles on a sub run (task t1, Hugo 2026-11-20: "if title pops up, make sure that the old ones blends out
-- quicker to fit in the next title directly after"; UI/LandStrip). Swimming and riding keep their titles as they were.
Config.SubTitles = {
	Out = 0.18, -- a title still up when the next land's is due blends out in this long, seconds
	Gap = 0.04, -- and the next comes in this long after it is gone, seconds (only the newest land's: none queue up)
	ArriveHold = 1.9, -- NOW ARRIVING (the arrival land's title, in place of its own) stays this long before it fades, seconds
}

----------------------------------------------------------------------------------------------------------------------
-- The Index: what a new kind and a finished land pay, and how the server watches for catches

-- The Index (Hugo, 2026-11-23: "Import index system"; NULLROOM task h2; IndexService, UI/IndexPanel). Every kind a
-- player has caught, land by land, with a reward to claim for each new kind and for each land's whole set.
-- EVERY NUMBER HERE IS A DRAFT: the economy draft 2's (docs/design/progression.md, "The short of it", 5; the same
-- numbers as tools/balance/rad_economy.py's INDEX_ constants), fit to its pace and not played. Hugo has not said yes.
-- The sums are Config.indexFirst and Config.indexLand below; a land's set is Config.indexSet (the kinds that live
-- there and spawn: no Secret, as no land's mix has one, and no kind kept out of the herd).
Config.Index = {
	On = 1, -- 0: no Index: nothing is marked found and no claim is paid
	Look = 1, -- the window: 1 the land banners and big cards (UI/IndexWindow, 2026-11-25), 0 the one before it (UI/IndexOld)
	FirstOxygen = 0.1, -- Hugo's version A (2026-12-07, docs/design/index-rewards.md; 0.2 until then). DRAFT. A kind caught for the first time: this share of what a Normal plain one needs, in max Oxygen,
	FirstLeast = 100, -- DRAFT. and at least this much (a new player's whole start),
	FirstCoinSeconds = 100, -- DRAFT. and this many seconds of what a Normal plain one earns in a tank, in coins
	SetOxygen = 2, -- Hugo's version A (2026-12-07; 5 until then). DRAFT (0.5 until 2026-11-24: a whole land's set paid less than one of its rares). A land's every kind caught: this share of what the land's commonest fish needs (Config.indexGoal), in max Oxygen,
	SetCoinSeconds = 2500, -- DRAFT (600 until then). and this many seconds of what that fish earns, in coins
	-- OPEN (progression.md, "What the user and Hugo pick", 2): does an aura multiply the Index's Oxygen? 0: NO, the
	-- draft's answer and the reference's (an aura multiplies the seahorse only). 1: the Oxygen of every claim is
	-- multiplied by the player's aura (Shared/Auras, their "Aura" attribute); the draft then needs a much slower Index.
	AuraMult = 0,
	-- OPEN: the Secrets cannot be caught yet (no land's mix has one), so the count of kinds found can not be filled
	-- while they are shown. 1: they are shown, dark, as something to come (the reference's way); 0: they are left out
	-- of the Index until they spawn.
	Secrets = 1,
	Watch = 0.25, -- seconds between the server's looks at what each player carries and keeps (how a catch is seen)
	AskGap = 0.2, -- the least seconds between two asks from one player; a faster one is dropped
}

-- Saddles (Hugo, 2026-11-25: "add saddles as a reward in index"; NULLROOM tasks s1, s2; docs/design/saddles.md): a land's
-- whole set claimed in the Index gives that land's saddle, and the one worn sits on every fish its owner rides.
Config.Saddles = {
	On = 1, -- 0: no saddles: none shown, none to put on, nothing about them in the Index
	-- Each land's design, A or B (Shared/Saddles/Designs): Hugo's ten picks (2026-11-25); "" = the land gives none
	Land = { "1A", "2B", "3B", "4B", "5A", "6B", "7B", "8B", "9B", "10B" },
	PartsAFrame = 24, -- how many saddle parts are made at most in one frame, over every fish (these ten are 19 to 165 parts)
	RevealNear = 1.5, -- our own saddle shows once our seat is this near the fish's, studs (made hidden during the pull-in)
	Far = 500, -- a saddle further than this from the camera is not made, and is taken off at 1.2 times it, studs
	Spare = 360, -- how many unused parts are kept for the next saddle (a hop has two on at once: 2 x 165 at most)
} :: {
	On: number,
	Land: { string },
	PartsAFrame: number,
	RevealNear: number,
	Far: number,
	Spare: number,
}

----------------------------------------------------------------------------------------------------------------------
-- The trailer mode (Studio only, TrailerService and TrailerController; docs/design/trailer.md): J plays the shots of
-- the game-page video for a screen recorder. 0 off
Config.Trailer = {
	On = 1,
	Settle = 1.4, -- seconds on a fish before the slate lifts (it gets up to speed, the herd and the land stream in)
	Fog = 1, -- the fog's end, times this, in a shot (1: the game's own)
	Oxygen = 100000, -- max Oxygen meanwhile, so no fish is too strong
	Load = 10, -- at most this many seconds behind the slate for a shot's land to load (0: no waiting)
	Avatar = 165352993, -- whoever films wears this account's avatar (the user's; a place file on a PC has no owner to ask); 0: their own
}

----------------------------------------------------------------------------------------------------------------------
-- Fusing: three fish of a kind made one, a size bigger, at the Fuse machine

-- Fusing (Hugo, 2026-11-25: "the biggest dino grows in size and doesnt inherit traits, but it keeps its own traits when
-- fused"; docs/design/fusing.md; the rules: Shared/Fuse, the server's step: AquariumService.fuse). Not played by hand.
-- What is not Hugo's word is the plan's, to be confirmed: free of charge, the sizes mixed freely, a stored or carried
-- fish only, a Colossal refused, the first put in stays of equals
Config.Fuse = {
	On = 1, -- 0: no fusing: the ring opens nothing, the stall says COMING SOON, the server refuses. Read live
	Price = 0, -- coins one fusing costs
	SameSize = 0, -- 1: the three must be the same size too (0: any three of a kind, as the reference: two Tinies raise a Huge)
	-- how many sizes apart the three may be (Hugo, 2026-12-03: 1, so Big + Big + Giant makes a Huge, and a Giant with two
	-- Tinies is refused; -1: any sizes, as the reference)
	Below = 1,
	Earning = 0, -- 1: a fish earning in the tank may be fused too (0: it must be unequipped first, as for selling)
	SureSize = "Giant", -- a fish used up that is this big or bigger is asked about first, as one with a colour always is
	Near = 30, -- the machine works within this many studs of its ring (Dock.Stations.Fuse), as the sub's stand
	AskGap = 0.5, -- one ask at a time: a second press within this many seconds is the same click, seconds
	-- the show in the window: the two swirl into the middle, the bigger one comes out (a press skips it), seconds
	SwirlTime = 1.1,
	HoldTime = 1.5, -- and the new one stands there this long before the window is ready again
}

----------------------------------------------------------------------------------------------------------------------
-- Spawn mix and the roster list: rarity shares per land, and the list that builds every fish kind

-- Share of spawns by rarity per zone, from the roster's draft weights. A tier with no fish in a zone is skipped.
Config.ZoneMix = {
	{ Common = 74, Uncommon = 22, Rare = 3.2, Epic = 0.6, Legendary = 0.2 },
	{ Common = 10, Uncommon = 60, Rare = 25, Epic = 4, Legendary = 1 },
	{ Uncommon = 40, Rare = 45, Epic = 12, Legendary = 3 },
	{ Uncommon = 15, Rare = 50, Epic = 30, Legendary = 5 },
	{ Uncommon = 3, Rare = 40, Epic = 45, Legendary = 11, Mythic = 1 },
	{ Rare = 20, Epic = 50, Legendary = 28, Mythic = 2 },
	{ Rare = 5, Epic = 42, Legendary = 50, Mythic = 3 },
	{ Epic = 25, Legendary = 70, Mythic = 5 },
	{ Epic = 5, Legendary = 87, Mythic = 8 },
	{ Legendary = 88, Mythic = 12 },
	-- lands 11-15, the second dive (Config.SecondDive; Kip and Aki, m1/m2, 2026-12-06: each new land has a Rare, one or
	-- two Epics, its Legendaries and Mythics; Legendary stays the commonest, so the land's usual fish is still a
	-- Legendary and b1's needs hold). A DRAFT. While a land swims the Underworld's roster (SecondDive.Roster) only its
	-- Legendary and Mythic shares are used
	{ Rare = 4, Epic = 14, Legendary = 72, Mythic = 10 },
	{ Rare = 4, Epic = 14, Legendary = 72, Mythic = 10 },
	{ Rare = 4, Epic = 14, Legendary = 72, Mythic = 10 },
	{ Rare = 4, Epic = 14, Legendary = 72, Mythic = 10 },
	{ Rare = 4, Epic = 14, Legendary = 72, Mythic = 10 },
} :: { { [string]: number } }

-- The land factor (b1, docs/design/progression-2.md "Lands 11-15"; NULLROOM m1): what a kind needs, and so earns,
-- sells for and pays in the Index, is its base x this for the land it lives in (its Home). 1 for lands 1-10 (none
-- listed). Lands 11-15 in the second dive's order (Beast, Starfall, Glitch, Clockwork, Golden Core), by land NUMBER.
-- A DRAFT. w5 (2026-12-07, Hugo: "Calculate for approx 10-12 hours completion time, with fish progressing in oxygen in
-- each area"; progression-2, "Lands 11-15, retuned"): a typical free player who claims the Index (it is on, and its
-- set rewards, Index.SetOxygen, are the main Oxygen past the portal) reaches the Golden Core about 11 h after the
-- Underworld (tools/balance/pacing_sim.py --lands live --index). The steps (x3.4, 2.6, 2.6, 3.2, 2.0) are uneven on
-- purpose: they even out the HOURS per land (1.3 to 2.8 h), since each land's set pays 5 times its usual need and the
-- lands have different sets. A player who never claims the Index takes far longer (the note). It was { 2, 4, 8, 16,
-- 32 } (b1's Moderate), then { 1.85, 3.4, 6.3, 11.7, 21.7 } for the player who never claims (w5's first go)
-- Hugo's version A of the Index (2026-12-07, docs/design/index-rewards.md, "Three versions"): the Index pays less, so
-- the needs come down to keep land 15 at about +11 h (w5's were 3.4, 8.8, 23, 73.5, 147); LandFactor x LandIncome is w5's
Config.LandFactor = { [11] = 2.7, [12] = 6.1, [13] = 12.2, [14] = 30, [15] = 52 } :: { [number]: number }

-- What a land's fish EARN (and so sell for, and pay in the Index's coins), as a share of what their need would bring
-- (Config.incomeOf: need x Aquarium.PerRequired x this, by the kind's Home). 1 for lands 1-10 (none listed). w5
-- (2026-12-07, Hugo: "these fish earn way too much"): the needs climb about x2.7 a land and the earnings only x1.5
-- (each land's fish still earn 1.5 times the land before's of the same rank, so a new catch is always worth
-- equipping). Only a tuning dial in the one income sum: no new reward (Hugo to confirm the new name)
-- (version A, with LandFactor above; w5's were 0.44, 0.26, 0.15, 0.069, 0.052)
Config.LandIncome = { [11] = 0.554, [12] = 0.375, [13] = 0.283, [14] = 0.169, [15] = 0.147 } :: { [number]: number }

-- The same ten tables under plain names, for the sandbox panel: MixShallows.Common is ZoneMix[1].Common, and so on.
-- Not a second copy: the same tables, so a share changed on the panel is the share the next spawn uses.
for i, name in
	{
		"MixShallows",
		"MixCoralReef",
		"MixKelpForest",
		"MixShipwrecks",
		"MixOpenBlue",
		"MixTwilight",
		"MixMidnight",
		"MixVents",
		"MixBoneGraveyard",
		"MixUnderworld",
	}
do
	(Config :: any)[name] = Config.ZoneMix[i]
end

-- Weight of a fish by how far from home it is: home, one zone on, two zones on ({ 1, 1/3, 1/10 } until 2026-11-25: 3 in
-- 10 of a land's new fish were the kinds of the lands before it; with Spawn.StrayMost, below a fifth)
Config.ReachWeight = { 1, 0.12, 0.03 }

type FishSpec = {
	Id: string,
	Name: string,
	Tier: string,
	Home: number,
	Reach: number?,
	Size: Vector3,
	Shape: string,
	Body: Color3,
	Belly: Color3?,
	Fin: Color3?,
	Pattern: string?,
	PatternColour: Color3?,
	PatternCount: number?,
	IdleSpeed: number?,
}

-- stylua: ignore
local FISH: { FishSpec } = {
	-- zone 1: Shallows
	{ Id = "SergeantMajor", Name = "Sergeant Major", Tier = "Common", Home = 1, Reach = 1, Size = Vector3.new(3.4, 5, 9), Shape = "Fish", Body = rgb(236, 232, 190), Belly = rgb(250, 250, 240), Fin = rgb(250, 215, 70), Pattern = "Stripes", PatternColour = rgb(25, 25, 30), PatternCount = 5 },
	{ Id = "YellowTang", Name = "Yellow Tang", Tier = "Common", Home = 1, Reach = 1, Size = Vector3.new(3, 5.6, 8.5), Shape = "Fish", Body = rgb(255, 225, 40), Fin = rgb(255, 235, 90) },
	{ Id = "Clownfish", Name = "Clownfish", Tier = "Common", Home = 1, Reach = 1, Size = Vector3.new(3.4, 4.2, 9), Shape = "Fish", Body = rgb(255, 120, 20), Fin = rgb(255, 140, 40), Pattern = "Bands", PatternColour = rgb(255, 255, 255), PatternCount = 3 },
	{ Id = "Pufferfish", Name = "Pufferfish", Tier = "Common", Home = 1, Reach = 1, Size = Vector3.new(5.5, 5.5, 8), Shape = "Round", Body = rgb(215, 190, 120), Belly = rgb(245, 240, 220), Fin = rgb(190, 160, 90), Pattern = "Spots", PatternColour = rgb(110, 85, 50) },
	{ Id = "Stingray", Name = "Stingray", Tier = "Uncommon", Home = 1, Size = Vector3.new(9, 1.6, 11), Shape = "Flat", Body = rgb(150, 130, 105), Belly = rgb(235, 230, 220), Fin = rgb(130, 110, 90) },
	{ Id = "Seahorse", Name = "Seahorse", Tier = "Rare", Home = 1, Size = Vector3.new(2.6, 7, 6.5), Shape = "Fish", Body = rgb(255, 170, 60), Fin = rgb(255, 210, 120), Pattern = "Stripes", PatternColour = rgb(225, 130, 40), PatternCount = 4 },
	{ Id = "ReefShark", Name = "Reef Shark", Tier = "Epic", Home = 1, Size = Vector3.new(3.6, 4, 16), Shape = "Shark", Body = rgb(130, 140, 150), Belly = rgb(240, 240, 240), Fin = rgb(120, 130, 140), Pattern = "Tips", PatternColour = rgb(20, 20, 25) },
	-- zone 2: Coral Reef
	{ Id = "Parrotfish", Name = "Parrotfish", Tier = "Uncommon", Home = 2, Size = Vector3.new(3.6, 5, 10), Shape = "Fish", Body = rgb(40, 200, 170), Fin = rgb(255, 120, 170), Pattern = "Stripes", PatternColour = rgb(255, 150, 60), PatternCount = 2 },
	{ Id = "Lionfish", Name = "Lionfish", Tier = "Uncommon", Home = 2, Size = Vector3.new(3.2, 5, 9), Shape = "Fish", Body = rgb(240, 240, 235), Fin = rgb(200, 40, 40), Pattern = "Stripes", PatternColour = rgb(200, 40, 40), PatternCount = 6 },
	{ Id = "MorayEel", Name = "Moray Eel", Tier = "Rare", Home = 2, Size = Vector3.new(2.6, 3, 18), Shape = "Eel", Body = rgb(70, 130, 60), Fin = rgb(90, 150, 70) },
	{ Id = "HumpheadWrasse", Name = "Humphead Wrasse", Tier = "Epic", Home = 2, Size = Vector3.new(5, 8, 15), Shape = "Fish", Body = rgb(50, 140, 150), Fin = rgb(70, 170, 160) },
}

-- The modelled creatures (Shared.Creatures, from the creature chat's exports) bring their own name, rarity, land and
-- size. One that is also in the table above keeps only its placeholder colours from there; the rest are added. A
-- creature whose land isn't in the map yet simply never spawns. (The five placeholder fish of lands 3 and 4 went
-- 2026-11-12: each has a model now.)
-- A creature here has its template in the game but is kept out of the herd (Reach -1: no land takes it): the Bobbit
-- Worm is not in the roster yet (the creature chat, 2026-11-12). Secrets need no entry: no land's mix has a Secret.
local NO_SPAWN: { [string]: boolean } = { BobbitWorm = true }
do
	local at: { [string]: number } = {}
	for i, spec in FISH do
		at[spec.Id] = i
	end
	for _, id in Creatures.ids() do
		local rig = Creatures.get(id) :: Creatures.Rig
		if not Config.Tiers[rig.Tier] then
			warn("[Config] " .. id .. ": no such rarity as " .. tostring(rig.Tier) .. "; left out")
			continue
		end
		local size = Vector3.new(rig.Size[1], rig.Size[2], rig.Size[3]) * (Config.BaseScale[id] or 1)
		local i = at[id]
		if i then
			local spec = FISH[i]
			spec.Name = rig.Name
			spec.Tier = rig.Tier
			spec.Home = rig.Zone
			spec.Size = size
		else
			table.insert(FISH, {
				Id = id,
				Name = rig.Name,
				Tier = rig.Tier,
				Home = rig.Zone,
				-- a Common swims only one land on, like the four in the table above (the roster: Commons reach the
				-- start of the Coral Reef); the rest take the usual two
				Reach = if rig.Tier == "Common" then 1 else nil,
				Size = size,
				Shape = "Fish",
				Body = rgb(150, 160, 170),
			})
			i = #FISH
		end
		-- the second dive's kinds (lands 11-15, NULLROOM m2) are in the game only with it: while Config.SecondDive.On is
		-- 0 they are kept out of the herd and the Index like a fish not in the roster yet (their templates and rows stay,
		-- so a Studio check or the sandbox can still make one by its Id)
		local second = (Config :: any).SecondDive
		if NO_SPAWN[id] or (rig.Zone > 10 and not (second and second.On == 1)) then
			FISH[i].Reach = -1
		end
	end
end

Config.Fish = {} :: { FishType }
Config.FishById = {} :: { [string]: FishType }

----------------------------------------------------------------------------------------------------------------------
-- Helper functions: the sums worked out from the tables above, the roster build, and Config.refresh

-- What one fish needs, a whole number (Config.OxygenBase, task e1): its kind's base x its rarity's, size's and
-- colour's numbers x any listed special's (Config.SpecialOxygen; `special`: archetype ids, comma-separated, the
-- kind's own when nil) x the land factor of the land it lives in (Config.LandFactor: 1 for lands 1-10), rounded up
-- once at the end. Never by where it is caught, depth or place. At least 1.
local warnedBase: { [string]: boolean } = {}
function Config.requiredOf(fish: FishType, sizeTier: string?, variant: string?, special: string?): number
	local base = Config.OxygenBase[fish.Id]
	if not base then
		if not warnedBase[fish.Id] then
			warnedBase[fish.Id] = true
			warn("[Config] " .. fish.Id .. " has no Config.OxygenBase: it needs 1")
		end
		return 1
	end
	local need = base
		* (Config.RarityOxygen[fish.Tier] or 1)
		* (Config.SizeOxygen[sizeTier or "Normal"] or 1)
		* (Config.VariantOxygen[variant or ""] or 1)
		* (Config.LandFactor[(Config.FishById[fish.Id] or fish).Home] or 1) -- (the kind's own land: not a stand-in's, FishService)
	if next(Config.SpecialOxygen) ~= nil then
		for _, id in string.split(special or fish.Archetype, ",") do
			local times = Config.SpecialOxygen[id]
			if times then
				need *= times
			end
		end
	end
	-- (a hair under, so 80 x 1.5 = 120.00000001 is still 120)
	return math.max(1, math.ceil(need - 1e-6))
end

-- What the fish model needs (its FishType, SizeTier and Variant attributes, as the server set them): the same number
-- on every machine, wherever the fish swims. nil for a model that is not a fish.
function Config.requiredOfModel(model: Instance): number?
	local id = model:GetAttribute("FishType")
	local fish = if type(id) == "string" then Config.FishById[id] else nil
	if not fish then
		return nil
	end
	local size = model:GetAttribute("SizeTier")
	local variant = model:GetAttribute("Variant")
	return Config.requiredOf(
		fish,
		if type(size) == "string" then size else "Normal",
		if type(variant) == "string" then variant else ""
	)
end

-- Whether a fish that needs `required` is too strong for a rider with this max Oxygen: it needs more than they have
-- (Oxygen.StrainTime)
function Config.strained(required: number, max: number): boolean
	return Config.Oxygen.StrainTime > 0 and max < required
end

-- Whether a meter at `oxygen` of `max` is in its low, red part (Oxygen.AngryAt): where the ring turns red and the fish
-- under you turns angry
-- Where the red part of the meter starts on this fish, as a share of max Oxygen: Oxygen.AngryAt, and lower on a Tank
function Config.angryAt(fish: FishType?): number
	local at = Config.Oxygen.AngryAt
	if fish and Config.hasArchetype(fish, "Tank") then
		at *= Config.Archetype.Tank.AngryAt
	end
	return at
end

-- (`fish`: the fish under the rider, when there is one: a Tank's red part starts lower)
function Config.low(oxygen: number, max: number, fish: FishType?): boolean
	return oxygen <= Config.redLine(max, fish)
end

-- The red line in Oxygen for a rider with this max (Hugo, 2026-11-19, task x2: "the red zone applies ONLY to the last
-- third of the thickest inner (big) ring"): angryAt of what the BIG ring holds (Config.ringsOf: the meter shared
-- evenly, so half of it once the thin ring shows). The thin ring is never red; the ring's colour, the red part's
-- ticks and angry mode all start here. One ring: angryAt of the whole meter, as before.
function Config.redLine(max: number, fish: FishType?): number
	max = math.max(max, 0.001)
	return max / Config.ringsOf(max) * Config.angryAt(fish)
end

function Config.heat(oxygen: number, max: number, fish: FishType?): number
	local from = Config.redLine(max, fish)
	if from <= 0 then
		return if oxygen <= 0 then 1 else 0
	end
	return math.clamp(1 - oxygen / from, 0, 1)
end

-- The burst on getting on this fish, and how long it lasts: Ride.Surge and Ride.SurgeTime, bigger and longer on a
-- Fast one. (After a landing only a Fast fish plays it: see Config.Archetype.Fast.)
function Config.surgeOf(fish: FishType?): (number, number)
	local r = Config.Ride
	if fish and Config.hasArchetype(fish, "Fast") then
		local f = Config.Archetype.Fast
		return r.Surge * f.Surge, r.SurgeTime * f.SurgeTime
	end
	return r.Surge, r.SurgeTime
end

-- How much of a burst of speed (an eat's, a smash's) is left `t` seconds in, 0 to 1: whole for the first two
-- thirds of its `time`, fading out over the last
function Config.burstShare(t: number, time: number): number
	if t < 0 or t >= time then
		return 0
	end
	local fadeFrom = time * 2 / 3
	return if t <= fadeFrom then 1 else 1 - (t - fadeFrom) / math.max(time - fadeFrom, 0.001)
end

-- The hop off this fish (nil: from floating): what Jump.Apex and the glide's speed are times, and the seconds added
-- to Jump.FloatTime and Jump.Window. 1, 1, 0 for all but a Leaper.
function Config.hopOf(fish: FishType?): (number, number, number)
	if fish and Config.hasArchetype(fish, "Leaper") then
		local l = Config.Archetype.Leaper
		return l.Apex, l.Air, l.FloatTime
	end
	return 1, 1, 0
end

-- How many times longer a fish that needs `required` is ridden (and tamed) than the first fish (Config.GrowFrom):
-- Oxygen.Grow
function Config.grow(required: number): number
	local o = Config.Oxygen
	local base = math.max(Config.GrowFrom, 1)
	return math.clamp((math.max(required, base) / base) ^ o.Grow, 1, math.max(o.GrowMost, 1))
end

-- How much longer a fish lasts for a rider past Oxygen.Cap: 1 up to the cap, then 1 + PastMost x (1 - Cap / max),
-- a very marginal, diminishing slowing of the drain (never quite 1 + PastMost)
function Config.pastCap(max: number): number
	local o = Config.Oxygen
	if o.Cap <= 0 or max <= o.Cap then
		return 1
	end
	return 1 + math.max(o.PastMost, 0) * (1 - o.Cap / max)
end

-- Seconds a full meter lasts on a fish that needs `required` (Config.requiredOf), for a rider with this max Oxygen (2026-11-18:
-- the ticks; Oxygen.Ticks). KeepUp x grow(required) x a little more for more max (Oxygen.MaxShare, counted only up
-- to Oxygen.Cap) x RideTime x pastCap(max); longer on a Tank.
-- A fish too strong: StrainTime (from what is left after the break-off, Oxygen.BreakOff).
-- (`fish`: with it, the seconds are this fish's own: longer on a Tank)
function Config.secondsOn(required: number, max: number, fish: FishType?): number
	if Config.strained(required, max) then
		return Config.Oxygen.StrainTime
	end
	local o = Config.Oxygen
	required = math.max(required, 1)
	local counted = if o.Cap > 0 then math.min(max, o.Cap) else max
	local more = math.clamp((math.max(counted, required) / required) ^ o.MaxShare, 1, math.max(o.MaxMost, 1))
	local seconds = o.KeepUp * Config.grow(required) * more * math.max(o.RideTime, 0.01) * Config.pastCap(max)
	if fish and Config.hasArchetype(fish, "Tank") then
		seconds /= math.max(Config.Archetype.Tank.Drain, 0.01)
	end
	return seconds
end

-- Seconds the red part lasts on a fish whose whole meter lasts `seconds` (Oxygen.RedTime, at most RedMost of them);
-- 0: the red part ticks as the rest
function Config.redSeconds(seconds: number): number
	local o = Config.Oxygen
	if o.RedTime <= 0 then
		return 0
	end
	return math.min(o.RedTime, math.max(o.RedMost, 0.05) * seconds)
end

-- The Oxygen a second a rider with this max loses on this fish, that needs `required` (what each tick takes, a second):
-- the whole meter in Config.secondsOn. With Oxygen.RedTime on, this is the drain above the red line: the red part
-- has its own even ticks (Config.redTicks, RideService), and the two together still last Config.secondsOn
function Config.drainFor(required: number, fish: FishType, max: number): number
	local seconds = math.max(Config.secondsOn(required, max, fish), 0.01)
	local red = Config.redSeconds(seconds)
	if red <= 0 or Config.strained(required, max) then
		return max / seconds
	end
	-- (above the red line: what is above it in what the red part leaves, Oxygen.RedTime)
	return (max - Config.redLine(max, fish)) / math.max(seconds - red, 0.01)
end

-- The red part's ticks: `left` Oxygen in `seconds`, in Oxygen.RedTicks even pieces (fewer if their gap would be under
-- the floor, Oxygen.Tick). Returns the piece and the gap.
function Config.redTicks(left: number, seconds: number): (number, number)
	local o = Config.Oxygen
	seconds = math.max(seconds, 0.01)
	local most = math.max(1, math.floor(seconds / math.max(o.Tick, 0.01) + 1e-6))
	local count = math.clamp(math.floor(o.RedTicks + 0.5), 1, most)
	return math.max(left, 0.001) / count, seconds / count
end

-- How many rings the HUD shows for this max Oxygen (Oxygen.BarSize, RingsMost): 1 up to BarSize, then 2 (the big
-- ring and one thin ring), never more whatever the max (Hugo, 2026-11-19: "only ONE extra ring, ever"). The meter is
-- shared evenly between them; the outermost empties first.
function Config.ringsOf(max: number): number
	local o = Config.Oxygen
	local size = o.BarSize or 0
	if size <= 0 then
		return 1
	end
	return math.clamp(math.ceil(max / size - 1e-6), 1, math.clamp(o.RingsMost or 1, 1, 2))
end

-- One tick's piece and the seconds between ticks (Oxygen.Ticks, the reading of 2026-11-18): the piece is always
-- 1 / Ticks of the max; the gap is what the drain a second (`rate`) makes of it. A gap under Oxygen.Tick (the floor,
-- task s1) takes a bigger piece instead, rate x Tick, so the seconds on the fish hold (until s1 the gap was held at the
-- floor and the fish lasted longer; with 10 ticks and the 0.5 floor no fish ever got there)
function Config.tickOf(max: number, rate: number): (number, number)
	local o = Config.Oxygen
	rate = math.max(rate, 0.001)
	local piece = math.max(math.max(max, 0.001) / math.max(o.Ticks, 1), rate * math.max(o.Tick, 0))
	return piece, piece / rate
end

-- The ticks on a fish too strong, after the break-off: `left` Oxygen in StrainTime. With Oxygen.RedTime on, the red
-- part's even ticks (Config.redTicks); else pieces as near 1 / Ticks of the max as the gap (at least Oxygen.Tick, and
-- RedTick) allows. Returns the piece and the gap. (`seconds`: the strain's own time, Config.strainSeconds; StrainTime
-- when left out)
function Config.strainTicks(max: number, left: number, seconds: number?): (number, number)
	local o = Config.Oxygen
	local time = seconds or o.StrainTime
	if o.RedTime > 0 then
		return Config.redTicks(left, time)
	end
	local least = math.max(o.Tick, o.RedTick, 0.01)
	local most = math.max(1, math.floor(time / least + 1e-6))
	local count = math.clamp(math.floor(left / (math.max(max, 0.001) / math.max(o.Ticks, 1)) + 0.5), 1, most)
	return math.max(left, 0.001) / count, math.max(time, 0.01) / count
end

-- Seconds the meter lasts on the `run`th fish too strong for you landed on in a row: Oxygen.RedTimes when set (the 1st
-- StrainTime); else (Oxygen.RedShrink) StrainTime x
-- RedShrink^(run-1), never under Oxygen.RedFloor (nor StrainTime's own, if that is less), nor 0.05 (only so nothing
-- divides by zero)
function Config.strainSeconds(run: number): number
	local o = Config.Oxygen
	local times = o.RedTimes
	if times and #times > 0 and run > 1 then
		return math.max(times[math.min(run - 1, #times)], 0.05)
	end
	local floor = math.min(o.RedFloor or 0, o.StrainTime)
	return math.max(o.StrainTime * (o.RedShrink or 1) ^ math.max(run - 1, 0), floor, 0.05)
end

-- Seconds on a fish that needs `required` to tame it (Config.Tame): Tame.Time, longer for a fish that needs more (Tame.Grow), and
-- Tame.CapSlow times that for a rider at or past Oxygen.Cap (`max`, when known)
function Config.tameTime(required: number, max: number?): number
	local t = Config.Tame
	local time = math.max(t.Time, 0.05)
	if t.Grow ~= 0 then
		time *= Config.grow(required)
	end
	local cap = Config.Oxygen.Cap
	if max and cap > 0 and max >= cap then
		time *= math.max(t.CapSlow, 0.05)
	end
	return time
end

-- Oxygen a second floating off a fish: FreeDrain, or the whole meter in Oxygen.FreeSeconds if that is faster
function Config.freeDrain(max: number): number
	local o = Config.Oxygen
	return math.max(o.FreeDrain, if o.FreeSeconds > 0 then max / o.FreeSeconds else 0)
end

-- Airtime by speed (Config.Jump.AirSlow...): the seconds added to Jump.FloatTime and Jump.Window for a hop off a
-- fish going `speed` studs a second as we leave it (nil: from floating, nothing). The client flies by it and the
-- server's window is counted with it.
function Config.airOf(speed: number?): number
	if not speed or speed ~= speed then
		return 0
	end
	local j = Config.Jump
	local u = math.clamp((speed - j.AirSlowSpeed) / math.max(j.AirFastSpeed - j.AirSlowSpeed, 1), 0, 1)
	return math.max(j.AirSlow + (j.AirFast - j.AirSlow) * u, j.AirLeast - j.FloatTime)
end

-- The hop as it leaves (Config.Jump): its speed off the fish, the seconds added to Jump.FloatTime, Jump.Window and
-- Jump.StopTime, and what Jump.Apex is times. `had` is the speed the fish had as we left it and `ridden` that
-- fish's own ridden speed (Config.riddenOf); both nil from floating. `fish` nil: its kind isn't known here. The
-- client flies by these and the server counts the hook's reach from the same.
function Config.hopFrom(had: number?, fish: FishType?, ridden: number?): (number, number, number)
	local j = Config.Jump
	if not had then
		return j.FreeLaunch, 0, 1
	end
	if had ~= had then
		had = 0
	end
	-- less than the fish's whole speed, and a kick on top (a slowed fish gives less)
	local launch = (had :: number) * j.Launch + j.HopBoost
	-- but never a hop not worth having, off a fish standing still
	if fish and ridden then
		launch = math.max(launch, j.AirShare * ridden + j.BoostFloor)
	end
	-- off a Leaper: higher, faster, and longer
	local leapApex, leapAir, leapTime = Config.hopOf(fish)
	-- airtime by speed: a longer hop off a fast fish, a shorter one off a slow or slowed one
	return launch * leapAir, leapTime + Config.airOf(had), leapApex
end

-- The share of the hop's leaving speed still there `t` seconds after leaving (Jump.SpeedHalf, SpeedTail, StopTime,
-- StopShare), `extra` the hop's extra seconds (Config.hopFrom). One curve with no knee: it eases off slowly, loses
-- speed fastest about halfway and runs out in a long gentle tail to the stop.
function Config.hopKept(t: number, extra: number): number
	local j = Config.Jump
	local stop = math.max(j.StopTime + extra, 0.2)
	local rest = math.clamp(j.StopShare, 0, 1)
	local u = math.max(t, 0) / stop
	if u >= 1 then
		return rest
	end
	local tail = math.max(j.SpeedTail, 1)
	-- (half the speed gone at SpeedHalf, as far through this hop as it is through one of StopTime; never a curve
	-- that begins with a drop: a is at least 1)
	local half = math.clamp(j.SpeedHalf / math.max(j.StopTime, 0.2), 0.05, 0.95)
	local a = math.max(1, math.log(1 - 0.5 ^ (1 / tail)) / math.log(half))
	return rest + (1 - rest) * (1 - u ^ a) ^ tail
end

-- The hop's speed across the water `t` seconds after leaving: `launch` and `extra` from Config.hopFrom. The client
-- flies by it and the server counts the hook's reach by it.
function Config.hopSpeed(t: number, launch: number, extra: number): number
	return launch * Config.hopKept(t, extra)
end

-- And how far it has fallen `t` seconds after leaving: the fall comes in along the same curve, at Jump.FallSpeed x
-- (the share of the speed that is gone) ^ Jump.SinkCurve, summed here (Simpson's rule: the same answer at any frame
-- rate, and at any moment the hop is picked up again)
function Config.hopSink(t: number, extra: number): number
	if t <= 0 then
		return 0
	end
	local j = Config.Jump
	local curve = math.max(j.SinkCurve, 0.1)
	local rest = math.clamp(j.StopShare, 0, 1)
	local function rate(at: number): number
		local gone = if rest < 1 then (1 - Config.hopKept(at, extra)) / (1 - rest) else 1
		return math.clamp(gone, 0, 1) ^ curve
	end
	-- (past the stop the fall is steady: only the curve itself is summed)
	local stop = math.max(j.StopTime + extra, 0.2)
	local to = math.min(t, stop)
	local n = 24
	local h = to / n
	local sum = rate(0) + rate(to)
	for i = 1, n - 1 do
		sum += rate(i * h) * (if i % 2 == 1 then 4 else 2)
	end
	return math.max(j.FallSpeed, 0) * (sum * h / 3 + (t - to))
end

-- The hook's reach at a speed across the water (Jump.GrabNear, GrabRange, GrabFullSpeed): the client's lock and the
-- server's check both ask this
-- How many times its reach the hook has straight in front of you `t` seconds into a hop (Jump.AheadReach): from all of
-- it to 1 between AheadFor and AheadUntil. The client and the server count it from their own clocks.
function Config.aheadOf(t: number): number
	local j = Config.Jump
	if j.AheadReach <= 1 then
		return 1
	end
	local u = math.clamp((t - j.AheadFor) / math.max(j.AheadUntil - j.AheadFor, 0.05), 0, 1)
	return 1 + (j.AheadReach - 1) * (1 - u * u * (3 - 2 * u))
end

function Config.reachOf(speed: number?, launch: number?): number
	local j = Config.Jump
	local near = math.min(j.GrabNear, j.GrabRange)
	if not speed or speed ~= speed then
		return near
	end
	-- (`launch`: the speed this hop left with. The reach is whole while GrabFullShare of that is still there, so it
	-- does not move when the fish's speeds or the hop's are tuned. With no launch given: by a fixed speed, as before.)
	if launch and launch == launch and launch > 0 then
		-- (from the share the hop ends on, Jump.StopShare, where the reach is GrabNear, up to GrabFullShare)
		local rest = math.clamp(j.StopShare, 0, 0.95)
		local share = speed / launch
		local u = (share - rest) / math.max(j.GrabFullShare - rest, 0.05)
		return near + (j.GrabRange - near) * math.clamp(u, 0, 1)
	end
	return near + (j.GrabRange - near) * math.clamp(speed / math.max(j.GrabFullSpeed, 1), 0, 1)
end

-- The wall ride (Config.Wall): the share of our speed kept riding a wall we are steered into, by how square on:
-- `into` is 0 along the wall, 1 dead straight in
function Config.wallKeep(into: number): number
	local w = Config.Wall
	return 1 - math.clamp(w.Loss, 0, 1) * math.clamp(into, 0, 1) ^ math.max(w.Curve, 0.1)
end

-- How big a fish is, for the props: its model's box in cubic studs (width x height x length of the species' one base
-- size, from its mesh.json), and whether that makes it a giant (Props.GiantVolume).
-- (The merge of 2026-11-13: FishType.Size is now that box times the kind's Config.BaseScale. The giants were picked
-- on the exported box (docs/design/archetypes.md: 16 kinds break props), so the scale is taken out again here; left
-- in, 13 more kinds would be giants. Neither BaseScale nor a fish's rolled size changes who breaks.)
function Config.volumeOf(fish: FishType): number
	local k = Config.BaseScale[fish.Id] or 1
	return fish.Size.X * fish.Size.Y * fish.Size.Z / (k * k * k)
end

function Config.giant(fish: FishType): boolean
	local p = Config.Props
	return Config.volumeOf(fish) >= (if fish.Home > 10 then p.GiantVolumeSecond else p.GiantVolume)
end

-- A size, for the props (Props.SmallSize): the cube root of a box's volume, studs. A ridden fish's box is
-- Config.bodyOf (its kind's BaseScale and its rolled size in); a prop's is its bounding box (its PropSize attribute).
function Config.boxSize(box: Vector3): number
	return math.max(box.X * box.Y * box.Z, 0) ^ (1 / 3)
end

-- Whether a ridden fish of size `fish` breaks a prop of size `prop`, and the share of its speed it keeps doing so
-- (Config.Props; Hugo, 2026-11-18). `kind` (the FishType) brings the Breaker archetype and a FishStats Breaks row.
-- The same answer on the server (PropService.hit) and on the rider's own screen (PropController).
function Config.propBreak(kind: FishType, fish: number, prop: number): (boolean, number)
	local p = Config.Props
	if Config.hasArchetype(kind, "Breaker") then
		return true, 1
	end
	if prop <= p.SmallSize then
		return true, 1
	end
	local stat = Config.FishStats[kind.Id]
	local forced = stat and stat.Breaks
	if forced == false or (forced ~= true and fish <= prop) then
		return false, 1
	end
	local clear = math.max(p.ClearRatio, 1.01)
	local near = math.clamp((clear - fish / math.max(prop, 0.01)) / (clear - 1), 0, 1)
	return true, 1 - (1 - math.clamp(p.Slow, 0, 1)) * near ^ math.max(p.SlowCurve, 0.1)
end

-- Whether a WILD fish breaks the props it swims into (FishService; ridden fish go by Config.propBreak): a Tank, a
-- Breaker or a giant; or what its own row of FishStats says (Breaks). The same answer on the server and every client.
function Config.breaks(fish: FishType): boolean
	local stat = Config.FishStats[fish.Id]
	if stat and stat.Breaks ~= nil then
		return stat.Breaks
	end
	return Config.hasArchetype(fish, "Tank") or Config.hasArchetype(fish, "Breaker") or Config.giant(fish)
end

-- A kind's character as a wild fish (Config.FishPace): "Cruise", "Plod", "Zoom", "Dart" or "Hunt"
function Config.paceOf(fish: FishType): string
	local pace = Config.FishPace[fish.Id]
	return if pace == "Plod" or pace == "Zoom" or pace == "Dart" or pace == "Hunt" then pace else "Cruise"
end

-- A spawned fish's variant, from a roll of 0 to 1 (Config.Variant): "", "Silver", "Gold" or "Rainbow". `more`: each
-- chance times this (Endless.odds; none: 1)
function Config.rollVariant(roll: number, more: number?): string
	local v = Config.Variant
	local by = more or 1
	if roll < v.Rainbow * by then
		return "Rainbow"
	elseif roll < (v.Rainbow + v.Gold) * by then
		return "Gold"
	elseif roll < (v.Rainbow + v.Gold + v.Silver) * by then
		return "Silver"
	end
	return ""
end

-- A spawned fish's size, from a roll of 0 to 1 (Config.SizeChance; for a fish of a rarity, by Config.SizeLarge and
-- Config.SizeSmall): one of Config.SizeOrder's names. `more`: the chance of each size over Normal times this
-- (Endless.odds; none: 1)
function Config.rollSize(roll: number, rarity: string?, more: number?): string
	local chance = Config.SizeChance
	local large = (if rarity then Config.SizeLarge[rarity] or 1 else 1) * (more or 1)
	local small = if rarity then Config.SizeSmall[rarity] or 1 else 1
	for _, tier in { "Colossal", "Huge", "Giant", "Big", "Tiny" } do
		roll -= (chance[tier] or 0) * (if tier == "Tiny" then small else large)
		if roll < 0 then
			return tier
		end
	end
	return "Normal"
end

-- What a size is times the species' size (Config.SizeScale). For a fish of a kind: no more than keeps it inside
-- Config.SizeLimit, and never under 1 for a size that is bigger than Normal.
function Config.sizeScale(tier: string, fish: FishType?): number
	local scale = Config.SizeScale[tier] or 1
	if fish and scale > 1 then
		-- (a basic fish takes only a share of a big size's growth: Config.SizeGrow)
		scale = 1 + (scale - 1) * (Config.SizeGrow[fish.Tier] or 1)
		local limit = Config.SizeLimit
		local most = math.min(limit.Length / math.max(fish.Size.Z, 1), limit.Width / math.max(fish.Size.X, 1))
		scale = math.max(1, math.min(scale, most))
	end
	return scale
end

-- What a fish earns in a tank, coins a second (Config.Aquarium): what that fish needs (Config.requiredOf: its size and
-- colour are already in it, so they are not counted again) x PerRequired (task e1, the plan's option C default) x the
-- colour's VariantIncome x its land's Config.LandIncome (lands 11-15 only, w5)
function Config.incomeOf(fish: FishType, sizeTier: string, variant: string): number
	return Config.requiredOf(fish, sizeTier, variant)
		* Config.Aquarium.PerRequired
		* (Config.VariantIncome[variant or ""] or 1)
		* (Config.LandIncome[(Config.FishById[fish.Id] or fish).Home] or 1) -- (the kind's own land, as requiredOf)
end

-- What a fish sells for, whole coins (Aquarium.SellSeconds of what it earns, at least 1): the server pays by this
-- and the popup shows it
function Config.sellOf(fish: FishType, sizeTier: string, variant: string): number
	return math.max(1, math.floor(Config.incomeOf(fish, sizeTier, variant) * Config.Aquarium.SellSeconds + 0.5))
end

-- Is this carried fish better than that one: its rarity, then what it earns (what the bar shows first: the user,
-- 2026-11-24: "a legendary, it should replace a common in the bar, and that logic should follow through")
export type Kept = { Id: string, Size: string?, Variant: string? }
function Config.finer(a: Kept, b: Kept): boolean
	local ka, kb = Config.FishById[a.Id], Config.FishById[b.Id]
	if not ka or not kb then
		return ka ~= nil and kb == nil
	end
	local ta, tb = table.find(Config.TierOrder, ka.Tier) or 0, table.find(Config.TierOrder, kb.Tier) or 0
	if ta ~= tb then
		return ta > tb
	end
	return Config.incomeOf(ka, a.Size or "Normal", a.Variant or "")
		> Config.incomeOf(kb, b.Size or "Normal", b.Variant or "")
end

-- A catch the game makes a fuss of (a longer plate, a harder shake, a second chime): Legendary and up, a Rainbow, or a
-- Colossal
function Config.greatCatch(id: string, size: string?, variant: string?): boolean
	local kind = Config.FishById[id]
	local tier = if kind then table.find(Config.TierOrder, kind.Tier) or 0 else 0
	local from = table.find(Config.TierOrder, "Legendary") or math.huge
	return tier >= from or variant == "Rainbow" or size == "Colossal"
end

-- The places of the best `most` in a list, best first (of two as good, the one caught first: it keeps its slot)
function Config.finest(list: { any }, most: number): { number }
	local order: { number } = {}
	for i = 1, #list do
		order[i] = i
	end
	table.sort(order, function(x, y)
		if Config.finer(list[x], list[y]) then
			return true
		elseif Config.finer(list[y], list[x]) then
			return false
		end
		return x < y
	end)
	for i = #order, most + 1, -1 do
		order[i] = nil
	end
	return order
end

-- How many fish a plot at this stage may have equipped (earning) at once (Config.PlotUpgrades)
function Config.earningOf(stage: number?): number
	local p = Config.PlotUpgrades
	local s = if p.On == 0 then 0 else math.clamp(math.floor(stage or 0), 0, #p.Stages)
	return Config.Aquarium.Earning + p.Slots * s
end

-- The Index (Config.Index). Whether a kind is in the Index at all: not one kept out of the herd (Reach under 0: it
-- is not in the game yet), and a Secret only while Index.Secrets is on
function Config.inIndex(fish: FishType): boolean
	return fish.Reach >= 0 and (fish.Tier ~= "Secret" or Config.Index.Secrets ~= 0)
end

-- Every kind of the Index that lives in a land, in the Index's order: by rarity, then by what a Normal plain one
-- needs, then by name. Only Config.inIndexSet ones count toward the land's set.
function Config.indexKinds(land: number): { FishType }
	local kinds: { FishType } = {}
	for _, fish in Config.Fish do
		if fish.Home == land and Config.inIndex(fish) then
			table.insert(kinds, fish)
		end
	end
	local order = Config.TierOrder
	table.sort(kinds, function(a: FishType, b: FishType): boolean
		local ta, tb = table.find(order, a.Tier) or 0, table.find(order, b.Tier) or 0
		if ta ~= tb then
			return ta < tb
		end
		local na, nb = Config.requiredOf(a, "Normal", ""), Config.requiredOf(b, "Normal", "")
		if na ~= nb then
			return na < nb
		end
		return a.Id < b.Id
	end)
	return kinds
end

-- Whether a kind counts toward its land's set: it spawns somewhere (Reach 0 or more) and is no Secret (no land's mix
-- has one; if they come into the mix, take this line out and they join their land's set)
function Config.inIndexSet(fish: FishType): boolean
	return fish.Reach >= 0 and fish.Tier ~= "Secret"
end

-- A land's set: the kinds to catch for its reward, in the Index's order
function Config.indexSet(land: number): { FishType }
	local set: { FishType } = {}
	for _, fish in Config.indexKinds(land) do
		if Config.inIndexSet(fish) then
			table.insert(set, fish)
		end
	end
	return set
end

-- How many lands the Index has: the furthest land any kind lives in
function Config.indexLands(): number
	local lands = 0
	for _, fish in Config.Fish do
		lands = math.max(lands, fish.Home)
	end
	-- (the second dive's lands only while it is on: Config.SecondDive)
	if Config.SecondDive.On ~= 1 then
		lands = math.min(lands, Config.SecondDive.FirstLand - 1)
	end
	return lands
end

-- What a land's commonest fish needs, as tools/balance/model.py counts it (`commonest`, `required`): the rarity with
-- the biggest share of the land's spawns (of the rarities that have a fish there; a tie goes to the lower one), and
-- of the land's own kinds of that rarity, the middle one's need (a Normal plain one). A land with no kind of that
-- rarity: the middle one of all its kinds. 0 for a land with no kinds.
function Config.indexGoal(land: number): number
	local mix = Config.ZoneMix[land] or {}
	local usual: string? = nil
	local most = 0
	for _, tier in Config.TierOrder do
		local share = mix[tier]
		if share and share > most then
			-- (only a rarity the land's spawner has a fish for: FishService's pool)
			for _, fish in Config.Fish do
				local away = land - fish.Home
				if
					fish.Tier == tier
					and away >= 0
					and away <= fish.Reach
					and (Config.ReachWeight[away + 1] or 0) > 0
				then
					usual, most = tier, share
					break
				end
			end
		end
	end
	local own: { number } = {}
	local all: { number } = {}
	for _, fish in Config.Fish do
		if fish.Home == land then
			local need = Config.requiredOf(fish, "Normal", "")
			table.insert(all, need)
			if fish.Tier == usual then
				table.insert(own, need)
			end
		end
	end
	local needs = if #own > 0 then own else all
	if #needs == 0 then
		return 0
	end
	table.sort(needs)
	return needs[#needs // 2 + 1]
end

-- What a kind's first catch pays: max Oxygen (a whole number) and coins (whole)
function Config.indexFirst(fish: FishType): (number, number)
	local c = Config.Index
	local need = Config.requiredOf(fish, "Normal", "")
	local oxygen = math.max(c.FirstLeast, math.floor(need * c.FirstOxygen + 0.5))
	local coins = math.floor(Config.incomeOf(fish, "Normal", "") * c.FirstCoinSeconds + 0.5)
	return oxygen, coins
end

-- What a land's whole set pays: max Oxygen (a whole number) and coins (whole)
function Config.indexLand(land: number): (number, number)
	local c = Config.Index
	local goal = Config.indexGoal(land)
	local oxygen = math.floor(goal * c.SetOxygen + 0.5)
	local coins =
		math.floor(goal * Config.Aquarium.PerRequired * (Config.LandIncome[land] or 1) * c.SetCoinSeconds + 0.5)
	return oxygen, coins
end

-- How many kinds the Index has, all lands together
function Config.indexCount(): number
	local count = 0
	for _, fish in Config.Fish do
		if Config.inIndex(fish) then
			count += 1
		end
	end
	return count
end

-- How many looks a kind has: every size in every colour (plain and Config.Variant's)
function Config.indexLooks(): number
	local colours = 1
	for _ in Config.Variant do
		colours += 1
	end
	return #Config.SizeOrder * colours
end

-- Training (task e1): `carry` seconds seated so far that have not made a whole one, `dt` more, `each` Oxygen a second (a
-- whole number). Returns the Oxygen of the beats that completes (Train.Every) and the part of a second left over. Whole
-- numbers only, never a share of a frame: a second's beats always add up to exactly `each` (an odd one is split 7 and 8),
-- so the gain is the same at any frame rate.
function Config.trainGain(carry: number, dt: number, each: number): (number, number)
	local beats = math.max(1, math.floor(1 / math.max(Config.Train.Every, 0.05) + 0.5)) -- in a second
	local from = math.max(carry, 0)
	local to = from + math.max(dt, 0)
	local amount = math.floor(math.floor((to + 1e-9) * beats) * each / beats)
		- math.floor(math.floor((from + 1e-9) * beats) * each / beats)
	return amount, math.max(to - math.floor(to + 1e-9), 0)
end

-- A whole number with its thousands grouped: 2,925 (task e1: Oxygen is shown whole, never 2.9K)
function Config.wholeNumber(value: number): string
	local text = tostring(math.floor(math.abs(value) + 0.5))
	local grouped = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1,")))
	grouped = string.gsub(grouped, "^,", "")
	return if value <= -0.5 then "-" .. grouped else grouped
end

-- A number written short: 950, 1.2K, 34M (for signs made on the server; the HUD has its own, Kit.short)
function Config.shortNumber(value: number): string
	local units = { "", "K", "M", "B", "T", "Qa", "Qi" }
	local unit = 1
	while value >= 1000 and unit < #units do
		value /= 1000
		unit += 1
	end
	local text = if value >= 100 or unit == 1 and value == math.floor(value)
		then string.format("%d", math.floor(value + 0.5))
		else string.format("%.1f", value)
	return text .. units[unit]
end

-- What is earned a second, one way everywhere ("2", "1.9", "12.5", "340", "1.2K"): a tenth under 100, never a ".0"
function Config.rate(value: number): string
	local tenth = math.floor(value * 10 + 0.5) / 10
	if tenth < 100 and tenth ~= math.floor(tenth) then
		return string.format("%.1f", tenth)
	end
	return Config.shortNumber(math.floor(value + 0.5))
end

-- Whether a size is a grand one (Config.Grand)
function Config.isGrand(tier: string): boolean
	return tier == "Giant" or tier == "Huge" or tier == "Colossal"
end

-- One fish's ridden speed: its species' own (Config.FishStats: RiddenSpeed), its distance from its home land's pace
-- (Config.LandPace) stretched by Speed.Spread (never under half that pace), then x Speed.Ride for every fish, then by
-- its variant (x Speed.Silver, Speed.Gold or Speed.Rainbow, the same for every fish)
function Config.speedOf(fish: FishType, variant: string?): number
	local s = Config.Speed
	local speed = fish.RiddenSpeed
	-- (the speed pass's two dials: its distance from its home land's pace stretched, then all of it scaled)
	local middle = Config.LandPace[fish.Home]
	if middle and s.Spread ~= 1 then
		speed = math.max(middle + (speed - middle) * s.Spread, middle * 0.5)
	end
	speed *= s.Ride
	if variant == "Gold" then
		speed *= s.Gold
	elseif variant == "Rainbow" then
		speed *= s.Rainbow
	elseif variant == "Silver" then
		speed *= s.Silver
	end
	return speed
end

-- A fish model's size and variant (its attributes). "Size" is the number its species' size is times; "SizeTier" is
-- the size's name (Config.SizeOrder; "Normal" for a model that has none).
function Config.sizeOf(model: Instance): number
	local size = model:GetAttribute("Size")
	return if type(size) == "number" and size > 0 then size else 1
end

function Config.sizeTierOf(model: Instance): string
	local tier = model:GetAttribute("SizeTier")
	return if type(tier) == "string" and Config.SizeScale[tier] then tier else "Normal"
end

function Config.variantOf(model: Instance): string
	local variant = model:GetAttribute("Variant")
	return if type(variant) == "string" then variant else ""
end

-- A fish model's own ridden speed and its body's size (width, height, length), from its type and its attributes
function Config.riddenOf(model: Instance, fish: FishType): number
	-- (a fish born swift is ridden faster than its kind: its Swift attribute, Config.Pace.FastRide and BoltRide)
	local swift = model:GetAttribute("Swift")
	return Config.speedOf(fish, Config.variantOf(model)) * (if type(swift) == "number" then swift else 1)
end

function Config.bodyOf(model: Instance, fish: FishType): Vector3
	return fish.Size * Config.sizeOf(model)
end

-- How far a point is from a fish's body, for the hook's reach (Lock.WholeBody): the body is a box of `body` (width,
-- height and length, Config.bodyOf) round the fish's middle `at`, turned as it is; 0 inside it. With WholeBody 0, the
-- distance to the middle, as before. The client's lock and grab and the server's check all measure it this way.
function Config.bodyGap(at: CFrame, body: Vector3, point: Vector3): number
	if Config.Lock.WholeBody <= 0 then
		return (point - at.Position).Magnitude
	end
	local own = at:PointToObjectSpace(point)
	local half = body / 2
	local near = Vector3.new(
		math.clamp(own.X, -half.X, half.X),
		math.clamp(own.Y, -half.Y, half.Y),
		math.clamp(own.Z, -half.Z, half.Z)
	)
	return (own - near).Magnitude
end

-- The same for a fish model (its type from its "FishType" attribute; a fish whose type hasn't replicated yet is taken
-- as a ball of Lock.FallbackRadius round its middle)
function Config.fishGap(model: Model, point: Vector3): number
	local root = model.PrimaryPart
	if not root then
		return math.huge
	end
	local kind = Config.FishById[model:GetAttribute("FishType") :: string]
	if not kind then
		return math.max((point - root.Position).Magnitude - Config.Lock.FallbackRadius, 0)
	end
	return Config.bodyGap(root.CFrame, Config.bodyOf(model, kind), point)
end

-- A fish's passive archetypes as a list ({} for none), and whether it has one (Config.Archetype's keys)
function Config.archetypesOf(fish: FishType): { string }
	return if fish.Archetype == "" then {} else string.split(fish.Archetype, ",")
end

-- (asked every frame by the riding code: the sets are kept, one for each different row of archetypes)
local archetypeSets: { [string]: { [string]: boolean } } = {}
function Config.hasArchetype(fish: FishType, id: string): boolean
	local set = archetypeSets[fish.Archetype]
	if not set then
		set = {}
		for _, name in Config.archetypesOf(fish) do
			set[name] = true
		end
		archetypeSets[fish.Archetype] = set
	end
	return set[id] == true
end

-- A fish model's archetypes as the server wrote them (its "Archetype" attribute): "" for none
function Config.archetypeOf(model: Instance): string
	local archetype = model:GetAttribute("Archetype")
	return if type(archetype) == "string" then archetype else ""
end

for _, spec in FISH do
	local stat = Config.FishStats[spec.Id]
	if not stat then
		warn("[Config] " .. spec.Id .. " has no row in Config.FishStats: Speed.Base and no archetype")
	else
		for _, id in string.split(stat.Archetype, ",") do
			if id ~= "" and not (Config.Archetype :: { [string]: any })[id] then
				warn("[Config] " .. spec.Id .. ": no such archetype as " .. id)
			end
		end
	end
	local speed = if stat then stat.Speed else Config.Speed.Base
	local fish: FishType = {
		Id = spec.Id,
		Name = spec.Name,
		Tier = spec.Tier,
		Home = spec.Home,
		Reach = spec.Reach or 2,
		Required = 0, -- (below: needs the kind's archetypes)
		IdleSpeed = spec.IdleSpeed or speed * Config.Herd.SpeedShare,
		RiddenSpeed = speed,
		Archetype = if stat then stat.Archetype else "",
		Size = spec.Size,
		Shape = spec.Shape,
		Body = spec.Body,
		Belly = spec.Belly or spec.Body,
		Fin = spec.Fin or spec.Body,
		Pattern = spec.Pattern,
		PatternColour = spec.PatternColour,
		PatternCount = spec.PatternCount,
	}
	table.insert(Config.Fish, fish)
	Config.FishById[fish.Id] = fish
end

-- The highest the herd swims above a floor at floorY: where the water is shallow it is pressed down, so that a jump has
-- its whole rise (Jump.Apex + Jump.FloatRise) above the rider's seat and still stays under the surface.
function Config.herdTop(floorY: number): number
	local j = Config.Jump
	local room = Config.Oxygen.SurfaceY - j.Ceiling - (j.Apex + j.FloatRise) - j.SeatRoom - floorY
	return math.max(room, Config.Spawn.HeightFloor)
end

-- A herd fish's height above a floor at floorY, from its own height in open water. Pressed down in the shallows, the
-- herd keeps a little of its spread (the top fifth of what room there is).
function Config.herdHeight(own: number, floorY: number): number
	local sp = Config.Spawn
	local top = Config.herdTop(floorY)
	-- (the highest any fish swims in open water: the layer's top and a big fish's rise)
	local most = sp.HeightMax + sp.BigRise
	if top >= most then
		return own
	end
	local share = math.clamp((own - sp.HeightMin) / math.max(most - sp.HeightMin, 1), 0, 1)
	return math.min(own, top * (0.8 + 0.2 * share))
end

-- The numbers worked out from other numbers. Called here, and again by the sandbox whenever it changes one.
function Config.refresh()
	local j = Config.Jump
	j.DropTime = math.max(0.1, j.Window - j.LaunchTime - j.FloatTime)
	j.FlightTime = j.Window + j.ReelMax
	-- each fish's own speed and archetypes, from Config.FishStats (the sandbox panel may have changed a number)
	for _, fish in Config.Fish do
		local stat = Config.FishStats[fish.Id]
		fish.RiddenSpeed = if stat then stat.Speed else Config.Speed.Base
		fish.Archetype = if stat then stat.Archetype else ""
		fish.IdleSpeed = fish.RiddenSpeed * Config.Herd.SpeedShare
		fish.Required = Config.requiredOf(fish, "Normal", "") -- (a Normal plain one's; each fish's own: requiredOf)
	end
end

Config.refresh()

return Config
