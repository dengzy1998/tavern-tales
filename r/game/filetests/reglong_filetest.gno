// PKGPATH: gno.land/r/taverntales/game/filetests/reglong
package reglong

import (
	"testing"

	"gno.land/r/taverntales/game"
)

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(address("g1w3shvetjdckkvapdv9047h6lta047h6lvvr2xt")))
	game.Register(cross(cur), "12345678901234567")
}

// Error:
// game: name must be 3-16 characters using letters, digits, spaces, '-' or '_'
