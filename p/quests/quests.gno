package quests

import "gno.land/p/taverntales/dice"

// Quest describes a generated adventure and its base rewards.
type Quest struct {
	Kind       string
	Target     string
	Place      string
	Difficulty int
	RewardXP   int
	RewardGold int
}

var kinds = []string{"Slay", "Rescue", "Gather", "Explore"}
var targets = []string{"a cave troll", "lost villagers", "moon herbs", "a haunted relic", "bandit scouts", "a silver stag"}
var places = []string{"the Sunken Crypt", "Ashenwood", "the Old Quarry", "Moonlit Marsh", "Blackstone Keep", "the Whispering Caves"}

func clamp(v, low, high int) int {
	if v < low {
		return low
	}
	if v > high {
		return high
	}
	return v
}

// Generate deterministically selects a quest and its difficulty and rewards.
func Generate(seed string, heroLevel int) Quest {
	difficulty := clamp(heroLevel+dice.Roll(seed+":difficulty", 3)-2, 1, 5)
	return Quest{
		Kind:       kinds[dice.Roll(seed+":kind", len(kinds))-1],
		Target:     targets[dice.Roll(seed+":target", len(targets))-1],
		Place:      places[dice.Roll(seed+":place", len(places))-1],
		Difficulty: difficulty,
		RewardXP:   20*difficulty + dice.Roll(seed+":xp", 10) - 1,
		RewardGold: 5*difficulty + dice.Roll(seed+":gold", 15) - 1,
	}
}

// SuccessChance returns the level-adjusted chance, clamped to [5, 95].
func SuccessChance(heroLevel, difficulty int) int {
	return clamp(50+10*(heroLevel-difficulty), 5, 95)
}

// Resolve applies critical, fumble, and ordinary success rules to a d100 roll.
func Resolve(q Quest, chance int, d100 int) (bool, int, int) {
	if d100 < 1 || d100 > 100 {
		panic("quests: d100 must be in [1,100]")
	}
	if d100 > 95 {
		return false, 0, 0
	}
	if d100 <= 5 {
		return true, q.RewardXP, q.RewardGold * 2
	}
	if d100 <= chance {
		return true, q.RewardXP, q.RewardGold
	}
	return false, 0, 0
}

var xpThresholds = []int{0, 100, 250, 450, 700, 1000, 1400, 1900, 2500, 3200}

// LevelForXP returns the hero level for cumulative XP, capped at level 10.
func LevelForXP(xp int) int {
	if xp < 0 {
		xp = 0
	}
	level := 1
	for i := 1; i < len(xpThresholds); i++ {
		if xp < xpThresholds[i] {
			break
		}
		level = i + 1
	}
	return level
}

// XPToNextLevel returns the XP remaining to the next level, or zero at cap.
func XPToNextLevel(xp int) int {
	level := LevelForXP(xp)
	if level >= 10 {
		return 0
	}
	if xp < 0 {
		xp = 0
	}
	return xpThresholds[level] - xp
}
