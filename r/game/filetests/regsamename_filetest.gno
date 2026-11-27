// PKGPATH: gno.land/r/taverntales/game/filetests/regsamename
package regsamename

import (
	"testing"

	"gno.land/r/taverntales/game"
)

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(address("g1w3shvetjdckkvapdv9047h6lta047h6lvvr2xt")))
	game.Register(cross(cur), "First Name")
	game.Register(cross(cur), "First Name")
}

// Error:
// game: caller already has a registered hero
