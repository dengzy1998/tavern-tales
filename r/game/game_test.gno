package game

import (
	"strconv"
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/taverntales/dice"
	"gno.land/p/taverntales/quests"
)

func registerAs(cur realm, addr address, name string) {
	testing.SetRealm(testing.NewUserRealm(addr))
	Register(cross(cur), name)
}

func assertContains(t *testing.T, value, want string) {
	if !strings.Contains(value, want) {
		t.Fatalf("expected %q to contain %q", value, want)
	}
}

func TestRegisterHappyPath(cur realm, t *testing.T) {
	alice := testutils.TestAddress("game-register-happy")
	testing.SetRealm(testing.NewUserRealm(alice))
	Register(cross(cur), "  Mira Vale  ")

	name, level, xp, gold, done, won, found := GetHero(alice)
	if !found || name != "Mira Vale" || level != 1 || xp != 0 || gold != 0 || done != 0 || won != 0 {
		t.Fatalf("unexpected registered hero: %q %d %d %d %d %d %v", name, level, xp, gold, done, won, found)
	}
	if HeroCount() < 1 {
		t.Fatal("registered hero missing from count")
	}
	if last := RecentFeats(); len(last) == 0 || last[len(last)-1] != "Mira Vale joined the tavern" {
		t.Fatalf("unexpected recent feats: %v", last)
	}
}

func TestValidNameRules(cur realm, t *testing.T) {
	cases := []struct {
		name string
		want bool
	}{
		{"", false},
		{"ab", false},
		{"abc", true},
		{"1234567890123456", true},
		{"12345678901234567", false},
		{"Mira!", false},
		{"Mira\nVale", false},
		{"Éowyn", false},
		{"Mira Vale", true},
		{"A B-C_D 9", true},
	}
	for _, c := range cases {
		if got := validName(c.name); got != c.want {
			t.Fatalf("validName(%q) = %v, want %v", c.name, got, c.want)
		}
	}
}

func TestEmbarkCooldown(cur realm, t *testing.T) {
	alice := testutils.TestAddress("game-cooldown")
	registerAs(cur, alice, "Cooldown Hero")
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetHeight(100)
	Embark(cross(cur))
	testing.SkipHeights(1)
	Embark(cross(cur))
	_, _, _, _, done, _, found := GetHero(alice)
	if !found || done != 2 {
		t.Fatalf("height advance did not permit another quest: found=%v done=%d", found, done)
	}
}

func TestEmbarkSuccessUpdatesStats(cur realm, t *testing.T) {
	testing.SetHeight(500)
	var heroAddress address
	foundWinner := false
	for i := 0; i < 200; i++ {
		candidate := testutils.TestAddress("game-success-" + strconv.Itoa(i))
		seed := candidate.String() + ":0:500"
		quest := quests.Generate(seed, 1)
		chance := quests.SuccessChance(1, quest.Difficulty)
		roll := dice.Roll(seed+":resolve", 100)
		success, _, _ := quests.Resolve(quest, chance, roll)
		if success {
			heroAddress = candidate
			foundWinner = true
			break
		}
	}
	if !foundWinner {
		t.Fatal("could not find a deterministic successful quest seed")
	}
	registerAs(cur, heroAddress, "Leveling Hero")
	heroes[heroAddress].XP = 90
	// Recompute the seed after registration state setup; the seed does not depend on XP.
	seed := heroAddress.String() + ":0:500"
	expectedQuest := quests.Generate(seed, quests.LevelForXP(90))
	expectedChance := quests.SuccessChance(quests.LevelForXP(90), expectedQuest.Difficulty)
	expectedRoll := dice.Roll(seed+":resolve", 100)
	success, expectedXP, expectedGold := quests.Resolve(expectedQuest, expectedChance, expectedRoll)
	if !success {
		t.Fatal("selected quest should resolve successfully")
	}
	testing.SetRealm(testing.NewUserRealm(heroAddress))
	report := Embark(cross(cur))
	name, level, xp, gold, done, won, found := GetHero(heroAddress)
	if !found || name != "Leveling Hero" || level != 2 || xp != 90+expectedXP || gold != expectedGold || done != 1 || won != 1 {
		t.Fatalf("unexpected quest stats: %q %d %d %d %d %d %v", name, level, xp, gold, done, won, found)
	}
	assertContains(t, report, "Roll "+strconv.Itoa(expectedRoll)+"/100")
	assertContains(t, report, strconv.Itoa(expectedChance)+"% chance")
	assertContains(t, report, "success")
	assertContains(t, report, "New level: 2")
}

func TestEmbarkFailureUpdatesStats(cur realm, t *testing.T) {
	testing.SetHeight(700)
	var heroAddress address
	foundLoser := false
	for i := 0; i < 500; i++ {
		candidate := testutils.TestAddress("game-failure-" + strconv.Itoa(i))
		seed := candidate.String() + ":0:700"
		quest := quests.Generate(seed, 1)
		chance := quests.SuccessChance(1, quest.Difficulty)
		roll := dice.Roll(seed+":resolve", 100)
		success, _, _ := quests.Resolve(quest, chance, roll)
		if !success {
			heroAddress = candidate
			foundLoser = true
			break
		}
	}
	if !foundLoser {
		t.Fatal("could not find a deterministic failed quest seed")
	}
	registerAs(cur, heroAddress, "Unlucky Hero")
	testing.SetRealm(testing.NewUserRealm(heroAddress))
	report := Embark(cross(cur))
	_, level, xp, gold, done, won, found := GetHero(heroAddress)
	if !found || level != 1 || xp != 0 || gold != 0 || done != 1 || won != 0 {
		t.Fatalf("unexpected failed quest stats: level=%d xp=%d gold=%d done=%d won=%d found=%v", level, xp, gold, done, won, found)
	}
	assertContains(t, report, "failure; no rewards")
}

func TestLeaderboardOrderingAndTies(cur realm, t *testing.T) {
	first := testutils.TestAddress("game-leader-first")
	second := testutils.TestAddress("game-leader-second")
	third := testutils.TestAddress("game-leader-third")
	fourth := testutils.TestAddress("game-leader-fourth")
	registerAs(cur, first, "Leader First")
	registerAs(cur, second, "Leader Second")
	registerAs(cur, third, "Leader Third")
	registerAs(cur, fourth, "Leader Fourth")
	heroes[first].XP, heroes[first].QuestsWon = 100000, 8
	heroes[second].XP, heroes[second].QuestsWon = 120000, 0
	heroes[third].XP, heroes[third].QuestsWon = 110000, 3
	heroes[fourth].XP, heroes[fourth].QuestsWon = 110000, 3

	views := Leaderboard(0)
	if len(views) < 4 {
		t.Fatalf("leaderboard too short: %d", len(views))
	}
	want := []address{second, third, fourth, first}
	for i, addr := range want {
		if views[i].Address != addr {
			t.Fatalf("rank %d has %v, want %v", i+1, views[i].Address, addr)
		}
	}
	if limited := Leaderboard(2); len(limited) != 2 || limited[0].Address != second || limited[1].Address != third {
		t.Fatalf("unexpected limited leaderboard: %v", limited)
	}
	if clamped := Leaderboard(100000); len(clamped) != HeroCount() {
		t.Fatalf("leaderboard did not clamp to hero count: %d != %d", len(clamped), HeroCount())
	}
}

func TestRecentFeatsRingBufferAndCopy(cur realm, t *testing.T) {
	for i := 0; i < 11; i++ {
		addr := testutils.TestAddress("game-feat-ring-" + strconv.Itoa(i))
		registerAs(cur, addr, "Ring Hero "+strconv.Itoa(i))
	}
	items := RecentFeats()
	if len(items) != 10 || items[0] != "Ring Hero 1 joined the tavern" || items[9] != "Ring Hero 10 joined the tavern" {
		t.Fatalf("unexpected ring buffer contents: %v", items)
	}
	items[0] = "changed by caller"
	if RecentFeats()[0] != "Ring Hero 1 joined the tavern" {
		t.Fatal("RecentFeats returned a mutable reference to internal state")
	}
}

func TestGetHeroUnknownAddress(cur realm, t *testing.T) {
	name, level, xp, gold, done, won, found := GetHero(testutils.TestAddress("game-unknown-get"))
	if found || name != "" || level != 0 || xp != 0 || gold != 0 || done != 0 || won != 0 {
		t.Fatal("unknown address returned a hero")
	}
}

func TestRenderHomeSections(cur realm, t *testing.T) {
	home := Render("")
	for _, section := range []string{"# Tavern Tales", "Tavern stats:", "## Leaderboard", "| Rank | Hero | Level | XP | Gold | Wins |", "## Recent feats", "## How to play", "Register:", "Embark:"} {
		assertContains(t, home, section)
	}
}

func TestRenderHeroesSection(cur realm, t *testing.T) {
	addr := testutils.TestAddress("game-render-heroes")
	registerAs(cur, addr, "Render Hero")
	heroesPage := Render("heroes")
	assertContains(t, heroesPage, "# Tavern Tales Heroes")
	assertContains(t, heroesPage, "| Rank | Hero | Level | XP | Gold | Wins |")
	assertContains(t, heroesPage, "Render Hero")
}

func TestRenderFeatsSection(cur realm, t *testing.T) {
	addr := testutils.TestAddress("game-render-feats")
	registerAs(cur, addr, "Feat Hero")
	featsPage := Render("feats")
	assertContains(t, featsPage, "# Recent Tavern Feats")
	assertContains(t, featsPage, "Feat Hero joined the tavern")
}

func TestRenderUnknownPath(cur realm, t *testing.T) {
	unknown := Render("missing-page")
	assertContains(t, unknown, "Page not found")
	assertContains(t, unknown, "/r/taverntales/game")
}
