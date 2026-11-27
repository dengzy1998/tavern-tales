// PKGPATH: gno.land/r/taverntales/game/filetests/regduptrim
package regduptrim

import (
	"testing"

	"gno.land/r/taverntales/game"
)

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(address("g1w3shvetjdckkvapdv9047h6lta047h6lvvr2xt")))
	game.Register(cross(cur), "Shared Name")
	testing.SetRealm(testing.NewUserRealm(address("g1w3shvetjdckkvapdvf047h6lta047h6l0z872t")))
	game.Register(cross(cur), "  Shared Name  ")
}

// Error:
// game: hero name is already taken
