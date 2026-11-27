package game

import (
	"chain/runtime"
	"strconv"
	"strings"

	"gno.land/p/taverntales/dice"
	"gno.land/p/taverntales/quests"
)

// Hero is the persistent player state for a registered tavern adventurer.
type Hero struct {
	Name            string
	XP              int
	Gold            int
	QuestsDone      int
	QuestsWon       int
	LastQuestHeight int64
}

// HeroView is a read-only leaderboard entry for a hero.
type HeroView struct {
	Name      string
	Address   address
	Level     int
	XP        int
	Gold      int
	QuestsWon int
}

var heroes = map[address]*Hero{}
var heroOrder []address
var feats []string
var totalQuests int

const maxFeats = 10

func addFeat(feat string) {
	feats = append(feats, feat)
	if len(feats) > maxFeats {
		feats = feats[1:]
	}
}

func appendInt(builder *strings.Builder, value int) {
	builder.WriteString(strconv.Itoa(value))
}

func appendInt64(builder *strings.Builder, value int64) {
	builder.WriteString(strconv.FormatInt(value, 10))
}

func registeredHero(addr address) *Hero {
	hero, found := heroes[addr]
	if !found {
		panic("game: hero is not registered")
	}
	return hero
}

func validName(name string) bool {
	if len(name) < 3 || len(name) > 16 {
		return false
	}
	for _, char := range name {
		if (char >= 'a' && char <= 'z') || (char >= 'A' && char <= 'Z') ||
			(char >= '0' && char <= '9') || char == ' ' || char == '-' || char == '_' {
			continue
		}
		return false
	}
	return true
}

func sortedLeaderboard() []HeroView {
	views := make([]HeroView, 0, len(heroOrder))
	for _, addr := range heroOrder {
		hero := heroes[addr]
		views = append(views, HeroView{
			Name:      hero.Name,
			Address:   addr,
			Level:     quests.LevelForXP(hero.XP),
			XP:        hero.XP,
			Gold:      hero.Gold,
			QuestsWon: hero.QuestsWon,
		})
	}
	for i := 1; i < len(views); i++ {
		current := views[i]
		j := i
		for j > 0 {
			previous := views[j-1]
			if previous.XP > current.XP ||
				(previous.XP == current.XP && previous.QuestsWon >= current.QuestsWon) {
				break
			}
			views[j] = previous
			j--
		}
		views[j] = current
	}
	return views
}

func appendLeaderboard(builder *strings.Builder, limit int) {
	views := sortedLeaderboard()
	if limit > len(views) {
		limit = len(views)
	}
	builder.WriteString("| Rank | Hero | Level | XP | Gold | Wins |\n")
	builder.WriteString("| ---: | --- | ---: | ---: | ---: | ---: |\n")
	for i := 0; i < limit; i++ {
		view := views[i]
		builder.WriteString("| ")
		appendInt(builder, i+1)
		builder.WriteString(" | ")
		builder.WriteString(view.Name)
		builder.WriteString(" | ")
		appendInt(builder, view.Level)
		builder.WriteString(" | ")
		appendInt(builder, view.XP)
		builder.WriteString(" | ")
		appendInt(builder, view.Gold)
		builder.WriteString(" | ")
		appendInt(builder, view.QuestsWon)
		builder.WriteString(" |\n")
	}
}

func appendFeats(builder *strings.Builder) {
	if len(feats) == 0 {
		builder.WriteString("- No feats yet. Register and embark on a quest to make your mark.\n")
		return
	}
	for _, feat := range feats {
		builder.WriteString("- ")
		builder.WriteString(feat)
		builder.WriteString("\n")
	}
}

// Register creates a hero for the caller after validating their name.
func Register(cur realm, name string) {
	caller := cur.Previous().Address()
	cleanName := strings.TrimSpace(name)
	if !validName(cleanName) {
		panic("game: name must be 3-16 characters using letters, digits, spaces, '-' or '_'")
	}
	if _, found := heroes[caller]; found {
		panic("game: caller already has a registered hero")
	}
	for _, addr := range heroOrder {
		if heroes[addr].Name == cleanName {
			panic("game: hero name is already taken")
		}
	}
	heroes[caller] = &Hero{Name: cleanName}
	heroOrder = append(heroOrder, caller)
	addFeat(cleanName + " joined the tavern")
}

// Embark generates and resolves a quest for the caller, updating their hero.
func Embark(cur realm) string {
	caller := cur.Previous().Address()
	hero := registeredHero(caller)
	height := runtime.ChainHeight()
	if hero.LastQuestHeight >= height {
		panic("game: too soon; one quest per hero per block")
	}
	level := quests.LevelForXP(hero.XP)
	seedBuilder := strings.Builder{}
	seedBuilder.WriteString(caller.String())
	seedBuilder.WriteString(":")
	appendInt(&seedBuilder, hero.QuestsDone)
	seedBuilder.WriteString(":")
	appendInt64(&seedBuilder, height)
	seed := seedBuilder.String()
	quest := quests.Generate(seed, level)
	chance := quests.SuccessChance(level, quest.Difficulty)
	roll := dice.Roll(seed+":resolve", 100)
	success, xp, gold := quests.Resolve(quest, chance, roll)

	oldLevel := level
	hero.QuestsDone++
	hero.LastQuestHeight = height
	if success {
		hero.QuestsWon++
		hero.XP += xp
		hero.Gold += gold
	}
	totalQuests++
	newLevel := quests.LevelForXP(hero.XP)
	if newLevel > oldLevel {
		addFeat(hero.Name + " reached level " + strconv.Itoa(newLevel))
	}
	if success {
		featBuilder := strings.Builder{}
		featBuilder.WriteString(hero.Name)
		featBuilder.WriteString(" completed '")
		featBuilder.WriteString(quest.Kind)
		featBuilder.WriteString(": ")
		featBuilder.WriteString(quest.Target)
		featBuilder.WriteString("' (+")
		appendInt(&featBuilder, xp)
		featBuilder.WriteString(" XP)")
		addFeat(featBuilder.String())
	}

	report := strings.Builder{}
	report.WriteString("Quest: ")
	report.WriteString(quest.Kind)
	report.WriteString(" ")
	report.WriteString(quest.Target)
	report.WriteString(" at ")
	report.WriteString(quest.Place)
	report.WriteString(" (difficulty ")
	appendInt(&report, quest.Difficulty)
	report.WriteString("). Roll ")
	appendInt(&report, roll)
	report.WriteString("/100 against ")
	appendInt(&report, chance)
	report.WriteString("% chance: ")
	if success {
		report.WriteString("success, +")
		appendInt(&report, xp)
		report.WriteString(" XP and +")
		appendInt(&report, gold)
		report.WriteString(" gold.")
	} else {
		report.WriteString("failure; no rewards.")
	}
	if newLevel > oldLevel {
		report.WriteString(" New level: ")
		appendInt(&report, newLevel)
		report.WriteString(".")
	}
	return report.String()
}

// HeroCount returns the number of registered heroes.
func HeroCount() int {
	return len(heroOrder)
}

// GetHero returns a hero's public stats, or found=false when the address is unknown.
func GetHero(addr address) (name string, level, xp, gold, done, won int, found bool) {
	hero, found := heroes[addr]
	if !found {
		return "", 0, 0, 0, 0, 0, false
	}
	return hero.Name, quests.LevelForXP(hero.XP), hero.XP, hero.Gold, hero.QuestsDone, hero.QuestsWon, true
}

// Leaderboard returns heroes ordered by XP, wins, then registration order.
func Leaderboard(limit int) []HeroView {
	if limit <= 0 {
		limit = 10
	}
	views := sortedLeaderboard()
	if limit > len(views) {
		limit = len(views)
	}
	return views[:limit]
}

// RecentFeats returns a copy of the most recent notable tavern feats.
func RecentFeats() []string {
	copyOfFeats := make([]string, len(feats))
	copy(copyOfFeats, feats)
	return copyOfFeats
}

// Render returns the tavern home page or one of its named markdown views.
func Render(path string) string {
	builder := strings.Builder{}
	switch path {
	case "":
		builder.WriteString("# Tavern Tales\n\n")
		builder.WriteString("A deterministic on-chain adventure: register a hero, take quests, and earn a place in the tavern.\n\n")
		builder.WriteString("**Tavern stats:** ")
		appendInt(&builder, HeroCount())
		builder.WriteString(" heroes · ")
		appendInt(&builder, totalQuests)
		builder.WriteString(" quests undertaken\n\n")
		builder.WriteString("## Leaderboard\n\n")
		appendLeaderboard(&builder, 10)
		builder.WriteString("\n## Recent feats\n\n")
		appendFeats(&builder)
		builder.WriteString("\n## How to play\n\n")
		builder.WriteString("Register: `gnokey maketx call -pkgpath gno.land/r/taverntales/game -func Register -args \"Mira Vale\" ...`\n\n")
		builder.WriteString("Embark: `gnokey maketx call -pkgpath gno.land/r/taverntales/game -func Embark ...`\n\n")
		builder.WriteString("Browse all heroes with `gnokey query vm/qrender --data gno.land/r/taverntales/game:heroes` or feats with `gnokey query vm/qrender --data gno.land/r/taverntales/game:feats`.\n")
	case "heroes":
		builder.WriteString("# Tavern Tales Heroes\n\n")
		appendLeaderboard(&builder, len(heroOrder))
	case "feats":
		builder.WriteString("# Recent Tavern Feats\n\n")
		appendFeats(&builder)
	default:
		builder.WriteString("Page not found. Return to the [Tavern Tales home page](/r/taverntales/game).\n")
	}
	return builder.String()
}
