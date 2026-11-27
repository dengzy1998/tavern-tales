package dice

import "strconv"

// Roll hashes seed with FNV-1a and returns a value in [1, sides].
// FNV-1a is implemented inline because the Gno standard library provides no hash/fnv package.
func Roll(seed string, sides int) int {
	if sides < 2 {
		panic("dice: sides must be at least 2")
	}
	return int(fnv1a64(seed)%uint64(sides)) + 1
}

// RollRange hashes seed and salt with FNV-1a and returns a value in [1, sides].
func RollRange(seed string, salt uint64, sides int) int {
	return Roll(seed+"#"+strconv.FormatUint(salt, 10), sides)
}

// Rolls returns n consecutive rolls using salts from zero through n-1.
func Rolls(seed string, n, sides int) []int {
	if n < 0 {
		panic("dice: n must not be negative")
	}
	if sides < 2 {
		panic("dice: sides must be at least 2")
	}
	rolls := make([]int, n)
	for i := 0; i < n; i++ {
		rolls[i] = RollRange(seed, uint64(i), sides)
	}
	return rolls
}

func fnv1a64(seed string) uint64 {
	h := uint64(14695981039346656037)
	for i := 0; i < len(seed); i++ {
		h ^= uint64(seed[i])
		h *= 1099511628211
	}
	return h
}
