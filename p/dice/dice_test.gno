package dice

import (
	"strconv"
	"testing"
)

func TestRollReferenceAndDeterminism(t *testing.T) {
	cases := []struct {
		seed        string
		sides, want int
	}{
		{"", 20, 18},
		{"a", 20, 17},
		{"hello", 100, 92},
		{"tavern", 6, 4},
	}
	for _, c := range cases {
		t.Run(c.seed, func(t *testing.T) {
			for i := 0; i < 10; i++ {
				if got := Roll(c.seed, c.sides); got != c.want {
					t.Fatalf("Roll(%q, %d) = %d, want %d", c.seed, c.sides, got, c.want)
				}
			}
		})
	}
}

func TestRollRangeReferenceAndDeterminism(t *testing.T) {
	cases := []struct {
		salt uint64
		want int
	}{
		{0, 65},
		{1, 76},
		{18446744073709551615, 90},
	}
	for _, c := range cases {
		t.Run(strconv.FormatUint(c.salt, 10), func(t *testing.T) {
			for i := 0; i < 10; i++ {
				if got := RollRange("hello", c.salt, 100); got != c.want {
					t.Fatalf("salt %d: got %d, want %d", c.salt, got, c.want)
				}
			}
		})
	}
}

func TestBoundsManySeeds(t *testing.T) {
	for _, sides := range []int{2, 3, 6, 20, 100, 1000000} {
		t.Run(strconv.Itoa(sides), func(t *testing.T) {
			for i := 0; i < 512; i++ {
				seed := "seed:" + strconv.Itoa(i)
				roll := Roll(seed, sides)
				salted := RollRange(seed, uint64(i), sides)
				if roll < 1 || roll > sides || salted < 1 || salted > sides {
					t.Fatalf("seed %q: roll %d, salted %d, sides %d", seed, roll, salted, sides)
				}
			}
		})
	}
}

func TestDifferentSeedsDiverge(t *testing.T) {
	cases := []struct{ a, b string }{
		{"hello", "a"},
		{"", "tavern"},
		{"hello#0", "hello#1"},
	}
	for _, c := range cases {
		t.Run(c.a+"/"+c.b, func(t *testing.T) {
			if Roll(c.a, 100) == Roll(c.b, 100) {
				t.Fatal("selected distinct seeds should produce different rolls")
			}
		})
	}
}

func TestRolls(t *testing.T) {
	for _, n := range []int{0, 1, 2, 10, 100} {
		t.Run(strconv.Itoa(n), func(t *testing.T) {
			a, b := Rolls("sequence", n, 20), Rolls("sequence", n, 20)
			if a == nil || len(a) != n || len(b) != n {
				t.Fatal("incorrect roll slice")
			}
			for i := range a {
				if a[i] != b[i] || a[i] != RollRange("sequence", uint64(i), 20) || a[i] < 1 || a[i] > 20 {
					t.Fatalf("bad roll at index %d: %d / %d", i, a[i], b[i])
				}
			}
		})
	}
}

func TestPanics(t *testing.T) {
	cases := []struct {
		name string
		call func()
	}{
		{"roll negative sides", func() { Roll("x", -5) }},
		{"roll zero sides", func() { Roll("x", 0) }},
		{"roll one side", func() { Roll("x", 1) }},
		{"salted negative sides", func() { RollRange("x", 0, -5) }},
		{"salted zero sides", func() { RollRange("x", 0, 0) }},
		{"salted one side", func() { RollRange("x", 0, 1) }},
		{"sequence negative count", func() { Rolls("x", -1, 6) }},
		{"sequence negative sides", func() { Rolls("x", 1, -5) }},
		{"sequence zero sides", func() { Rolls("x", 1, 0) }},
		{"sequence one side", func() { Rolls("x", 1, 1) }},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			defer func() {
				if recover() == nil {
					t.Fatal("expected panic")
				}
			}()
			c.call()
		})
	}
}
