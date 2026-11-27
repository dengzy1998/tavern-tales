package quests

import (
	"strconv"
	"testing"
)

func contains(values []string, value string) bool {
	for _, v := range values {
		if v == value {
			return true
		}
	}
	return false
}

func TestGenerateDeterminismAndRanges(t *testing.T) {
	for _, level := range []int{-2, 0, 1, 2, 3, 4, 5, 6, 10, 12} {
		t.Run(strconv.Itoa(level), func(t *testing.T) {
			for i := 0; i < 512; i++ {
				seed := "quest:" + strconv.Itoa(i)
				a, b := Generate(seed, level), Generate(seed, level)
				if a != b {
					t.Fatalf("generation changed for seed %q, level %d", seed, level)
				}
				if !contains([]string{"Slay", "Rescue", "Gather", "Explore"}, a.Kind) || !contains(targets, a.Target) || !contains(places, a.Place) || a.Target == "" || a.Place == "" {
					t.Fatalf("invalid flavor fields: %+v", a)
				}
				if a.Difficulty < 1 || a.Difficulty > 5 || a.RewardXP < 20*a.Difficulty || a.RewardXP > 20*a.Difficulty+9 || a.RewardGold < 5*a.Difficulty || a.RewardGold > 5*a.Difficulty+14 {
					t.Fatalf("invalid quest ranges: %+v", a)
				}
				if level >= 2 && level <= 4 && (a.Difficulty < level-1 || a.Difficulty > level+1) {
					t.Fatalf("difficulty not within one of hero level: %+v", a)
				}
			}
		})
	}
}

func TestFlavorTables(t *testing.T) {
	cases := []struct {
		name    string
		values  []string
		minimum int
	}{
		{"kinds", kinds, 4}, {"targets", targets, 6}, {"places", places, 6},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			if len(c.values) < c.minimum {
				t.Fatalf("need at least %d entries", c.minimum)
			}
			for i, value := range c.values {
				if value == "" {
					t.Fatal("empty flavor entry")
				}
				for j := 0; j < i; j++ {
					if value == c.values[j] {
						t.Fatal("duplicate flavor entry")
					}
				}
			}
		})
	}
}

func TestGenerateDifficultyClamps(t *testing.T) {
	cases := []struct{ level, low, high int }{
		{-10, 1, 1}, {0, 1, 1}, {1, 1, 2}, {5, 4, 5}, {6, 5, 5}, {10, 5, 5},
	}
	for _, c := range cases {
		t.Run(strconv.Itoa(c.level), func(t *testing.T) {
			seenLow, seenHigh := false, false
			for i := 0; i < 512; i++ {
				d := Generate("clamp:"+strconv.Itoa(i), c.level).Difficulty
				if d < c.low || d > c.high {
					t.Fatalf("level %d difficulty %d outside [%d,%d]", c.level, d, c.low, c.high)
				}
				if d == c.low {
					seenLow = true
				}
				if d == c.high {
					seenHigh = true
				}
			}
			if !seenLow || !seenHigh {
				t.Fatal("difficulty endpoints were not both generated")
			}
		})
	}
}

func TestSuccessChance(t *testing.T) {
	cases := []struct{ level, difficulty, want int }{
		{1, 1, 50}, {1, 5, 10}, {0, 5, 5}, {1, 10, 5}, {5, 1, 90}, {6, 1, 95}, {10, 1, 95}, {3, 3, 50}, {2, 3, 40}, {4, 3, 60},
	}
	for _, c := range cases {
		t.Run(strconv.Itoa(c.level)+"/"+strconv.Itoa(c.difficulty), func(t *testing.T) {
			if got := SuccessChance(c.level, c.difficulty); got != c.want {
				t.Fatalf("got %d, want %d", got, c.want)
			}
		})
	}
}

func TestResolveBoundaries(t *testing.T) {
	q := Quest{RewardXP: 30, RewardGold: 12}
	cases := []struct {
		chance, roll int
		success      bool
		xp, gold     int
	}{
		{55, 1, true, 30, 24}, {55, 5, true, 30, 24}, {55, 6, true, 30, 12},
		{55, 54, true, 30, 12}, {55, 55, true, 30, 12}, {55, 56, false, 0, 0},
		{55, 95, false, 0, 0}, {55, 96, false, 0, 0}, {55, 100, false, 0, 0},
		{0, 1, true, 30, 24}, {0, 5, true, 30, 24}, {0, 6, false, 0, 0},
		{5, 5, true, 30, 24}, {5, 6, false, 0, 0}, {6, 6, true, 30, 12},
		{95, 94, true, 30, 12}, {95, 95, true, 30, 12}, {95, 96, false, 0, 0},
		{100, 95, true, 30, 12}, {100, 96, false, 0, 0}, {100, 100, false, 0, 0},
	}
	for _, c := range cases {
		t.Run(strconv.Itoa(c.chance)+"/"+strconv.Itoa(c.roll), func(t *testing.T) {
			ok, xp, gold := Resolve(q, c.chance, c.roll)
			if ok != c.success || xp != c.xp || gold != c.gold {
				t.Fatalf("got %v,%d,%d; want %v,%d,%d", ok, xp, gold, c.success, c.xp, c.gold)
			}
		})
	}
}

func TestResolvePanics(t *testing.T) {
	for _, roll := range []int{-1, 0, 101, 1000} {
		t.Run(strconv.Itoa(roll), func(t *testing.T) {
			defer func() {
				if recover() == nil {
					t.Fatal("expected invalid d100 panic")
				}
			}()
			Resolve(Quest{}, 50, roll)
		})
	}
}

func TestLevelAndXPThresholds(t *testing.T) {
	cases := []struct{ xp, level, remaining int }{
		{-100, 1, 100}, {-1, 1, 100}, {0, 1, 100}, {1, 1, 99},
		{99, 1, 1}, {100, 2, 150}, {101, 2, 149},
		{249, 2, 1}, {250, 3, 200}, {251, 3, 199},
		{449, 3, 1}, {450, 4, 250}, {451, 4, 249},
		{699, 4, 1}, {700, 5, 300}, {701, 5, 299},
		{999, 5, 1}, {1000, 6, 400}, {1001, 6, 399},
		{1399, 6, 1}, {1400, 7, 500}, {1401, 7, 499},
		{1899, 7, 1}, {1900, 8, 600}, {1901, 8, 599},
		{2499, 8, 1}, {2500, 9, 700}, {2501, 9, 699},
		{3199, 9, 1}, {3200, 10, 0}, {3201, 10, 0}, {99999, 10, 0},
	}
	for _, c := range cases {
		t.Run(strconv.Itoa(c.xp), func(t *testing.T) {
			if got := LevelForXP(c.xp); got != c.level {
				t.Fatalf("level %d, want %d", got, c.level)
			}
			if got := XPToNextLevel(c.xp); got != c.remaining {
				t.Fatalf("remaining XP %d, want %d", got, c.remaining)
			}
		})
	}
}
