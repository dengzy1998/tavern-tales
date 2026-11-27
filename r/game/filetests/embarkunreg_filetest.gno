// PKGPATH: gno.land/r/taverntales/game/filetests/embarkunreg
package embarkunreg

import (
	"testing"

	"gno.land/r/taverntales/game"
)

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(address("g1w3shvetjdckkvapdv9047h6lta047h6lvvr2xt")))
	game.Embark(cross(cur))
}

// Error:
// game: hero is not registered
