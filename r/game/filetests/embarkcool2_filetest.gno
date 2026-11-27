// PKGPATH: gno.land/r/taverntales/game/filetests/embarkcool2
package embarkcool2

import (
	"testing"

	"gno.land/r/taverntales/game"
)

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(address("g1w3shvetjdckkvapdv9047h6lta047h6lvvr2xt")))
	game.Register(cross(cur), "Cool Hero")
	testing.SetHeight(100)
	game.Embark(cross(cur))
	testing.SetHeight(101)
	game.Embark(cross(cur))
	game.Embark(cross(cur))
}

// Error:
// game: too soon; one quest per hero per block
