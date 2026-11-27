package quests

import (
	"strconv"
	"testing"
)

func TestResolveExhaustiveBoundaries(t *testing.T) {
	q := Quest{RewardXP: 30, RewardGold: 12}
	for chance := 0; chance <= 100; chance++ {
		t.Run(strconv.Itoa(chance), func(t *testing.T) {
			for _, roll := range []int{1, 5, 6, 95, 96, 100, chance - 1, chance, chance + 1} {
				if roll < 1 || roll > 100 {
					continue
				}
				wantOK, wantXP, wantGold := false, 0, 0
				if roll > 95 {
					wantOK, wantXP, wantGold = false, 0, 0
				} else if roll <= 5 {
					wantOK, wantXP, wantGold = true, q.RewardXP, q.RewardGold*2
				} else if roll <= chance {
					wantOK, wantXP, wantGold = true, q.RewardXP, q.RewardGold
				}
				ok, xp, gold := Resolve(q, chance, roll)
				if ok != wantOK || xp != wantXP || gold != wantGold {
					t.Fatalf("chance %d, roll %d: got %v,%d,%d; want %v,%d,%d", chance, roll, ok, xp, gold, wantOK, wantXP, wantGold)
				}
			}
		})
	}
}

func TestSuccessChanceExhaustive(t *testing.T) {
	for difficulty := -20; difficulty <= 30; difficulty++ {
		t.Run(strconv.Itoa(difficulty), func(t *testing.T) {
			previous := 0
			for level := -20; level <= 30; level++ {
				want := 50 + 10*(level-difficulty)
				if want < 5 {
					want = 5
				}
				if want > 95 {
					want = 95
				}
				got := SuccessChance(level, difficulty)
				if got != want {
					t.Fatalf("level %d, difficulty %d: got %d, want %d", level, difficulty, got, want)
				}
				if got < 5 || got > 95 {
					t.Fatalf("level %d, difficulty %d: chance %d outside [5,95]", level, difficulty, got)
				}
				if got < previous {
					t.Fatalf("level %d, difficulty %d: chance decreased from %d to %d", level, difficulty, previous, got)
				}
				previous = got
			}
		})
	}
}

func TestLevelMonotonicAndConsistency(t *testing.T) {
	previous := 1
	for xp := -10; xp <= 3300; xp++ {
		level := LevelForXP(xp)
		if level < 1 || level > 10 {
			t.Fatalf("XP %d: level %d outside [1,10]", xp, level)
		}
		if level < previous {
			t.Fatalf("XP %d: level decreased from %d to %d", xp, previous, level)
		}
		previous = level
		remaining := XPToNextLevel(xp)
		if level == 10 {
			if remaining != 0 {
				t.Fatalf("XP %d: remaining XP %d at level cap, want 0", xp, remaining)
			}
			continue
		}
		if remaining <= 0 {
			t.Fatalf("XP %d: remaining XP %d, want positive", xp, remaining)
		}
		// Negative XP is clamped to 0 by both functions (asserted by the
		// original threshold table), so the threshold arithmetic below
		// uses the effective XP rather than the raw value.
		effective := xp
		if effective < 0 {
			effective = 0
		}
		if got := LevelForXP(effective + remaining); got != level+1 {
			t.Fatalf("XP %d, remaining %d: next level %d, want %d", xp, remaining, got, level+1)
		}
		if got := LevelForXP(effective + remaining - 1); got != level {
			t.Fatalf("XP %d, remaining %d: level before threshold %d, want %d", xp, remaining, got, level)
		}
	}
}

func TestGenerateExtremeLevels(t *testing.T) {
	for _, heroLevel := range []int{-1000, -100, 100, 1000} {
		t.Run(strconv.Itoa(heroLevel), func(t *testing.T) {
			for i := 0; i < 256; i++ {
				seed := "fuzz:" + strconv.Itoa(i)
				a, b := Generate(seed, heroLevel), Generate(seed, heroLevel)
				if a != b {
					t.Fatalf("generation changed for seed %q, level %d", seed, heroLevel)
				}
				if a.Difficulty < 1 || a.Difficulty > 5 {
					t.Fatalf("seed %q, level %d: difficulty %d outside [1,5]", seed, heroLevel, a.Difficulty)
				}
				if a.RewardXP < 20*a.Difficulty || a.RewardXP > 20*a.Difficulty+9 {
					t.Fatalf("seed %q, level %d: invalid XP reward: %+v", seed, heroLevel, a)
				}
				if a.RewardGold < 5*a.Difficulty || a.RewardGold > 5*a.Difficulty+14 {
					t.Fatalf("seed %q, level %d: invalid gold reward: %+v", seed, heroLevel, a)
				}
				if !contains(kinds, a.Kind) || !contains(targets, a.Target) || !contains(places, a.Place) {
					t.Fatalf("seed %q, level %d: invalid flavor fields: %+v", seed, heroLevel, a)
				}
			}
		})
	}
}
