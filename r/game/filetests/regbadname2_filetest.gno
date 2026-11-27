// PKGPATH: gno.land/r/taverntales/game/filetests/regbadname2
package regbadname2

import (
	"testing"

	"gno.land/r/taverntales/game"
)

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(address("g1w3shvetjdckkvapdv9047h6lta047h6lvvr2xt")))
	game.Register(cross(cur), "First Name")
	game.Register(cross(cur), "Bad!Name")
}

// Error:
// game: name must be 3-16 characters using letters, digits, spaces, '-' or '_'
