package dice

import (
	"strconv"
	"testing"
)

func TestRollDistributionD6(t *testing.T) {
	const n = 60000
	var counts, repeated [6]int
	for i := 0; i < n; i++ {
		counts[Roll("dist-d6:"+strconv.Itoa(i), 6)-1]++
	}
	for i := 0; i < n; i++ {
		repeated[Roll("dist-d6:"+strconv.Itoa(i), 6)-1]++
	}
	expected := float64(n) / 6
	chi2 := float64(0)
	for i, count := range counts {
		if count != repeated[i] {
			t.Fatalf("face %d: count %d, repeated count %d", i+1, count, repeated[i])
		}
		if count < 9000 || count > 11000 {
			t.Fatalf("face %d: count %d outside [9000,11000]", i+1, count)
		}
		difference := float64(count) - expected
		chi2 += difference * difference / expected
	}
	if chi2 >= 30.0 {
		t.Fatalf("d6 chi-square %f, want less than 30.0", chi2)
	}
}

func TestRollDistributionD100(t *testing.T) {
	const n = 100000
	var counts [100]int
	for i := 0; i < n; i++ {
		counts[RollRange("dist-d100", uint64(i), 100)-1]++
	}
	expected := float64(n) / 100
	chi2 := float64(0)
	for i, count := range counts {
		if count < 750 || count > 1250 {
			t.Fatalf("face %d: count %d outside [750,1250]", i+1, count)
		}
		difference := float64(count) - expected
		chi2 += difference * difference / expected
	}
	if chi2 >= 170.0 {
		t.Fatalf("d100 chi-square %f, want less than 170.0", chi2)
	}
}

func TestRollDistributionD2(t *testing.T) {
	const n = 20000
	var counts [2]int
	for i := 0; i < n; i++ {
		counts[Roll("dist-d2:"+strconv.Itoa(i), 2)-1]++
	}
	for i, count := range counts {
		if count < 9500 || count > 10500 {
			t.Fatalf("face %d: count %d outside [9500,10500]", i+1, count)
		}
	}
}
