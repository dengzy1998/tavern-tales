// PKGPATH: gno.land/r/taverntales/game/filetests/embarkother
package embarkother

import (
	"testing"

	"gno.land/r/taverntales/game"
)

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(address("g1w3shvetjdckkvapdv9047h6lta047h6lvvr2xt")))
	game.Register(cross(cur), "Solo Hero")
	testing.SetRealm(testing.NewUserRealm(address("g1w3shvetjdckkvapdvf047h6lta047h6l0z872t")))
	game.Embark(cross(cur))
}

// Error:
// game: hero is not registered
