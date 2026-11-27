# Deploy Tavern Tales

This guide publishes the two packages and the game realm to a Gno.land testnet. You need a Gno wallet with testnet funds and a local checkout of this repository. Package paths below use `taverntales`; if the testnet requires an account-bound namespace, replace that path segment consistently in each `--pkgpath`, in the matching `gnomod.toml` files, and in the realm imports before publishing.

## 1. Install gnokey and choose the current testnet

Install `gnokey` using the current Gno.land developer documentation. Verify the executable is on your `PATH`:

```sh
gnokey version
```

The hackathon targets the current testnet, **Onyx** (verified 2026-11-27
against docs.gno.land "Gno networks"): chain ID `onyx-1`, RPC
`https://rpc.onyx.testnets.gno.land:443`, web explorer
`https://onyx.testnets.gno.land`, faucet `https://onyx.testnets.gno.land/faucet`.
Testnets are occasionally reset or replaced, so re-confirm these values on
the official networks page immediately before deployment, then set:

```sh
CHAIN_ID="onyx-1"
RPC_URL="https://rpc.onyx.testnets.gno.land:443"
```

## 2. Create a wallet and request testnet funds

Create a local key. Keep its password and recovery phrase private:

```sh
gnokey add tavern
```

Copy the displayed `g1...` address and request testnet funds for it from the
Onyx faucet (`https://onyx.testnets.gno.land/faucet`). Wait for the funding
transaction to appear before publishing packages.

## 3. Publish packages and realm

From the repository root, publish in dependency order. The package paths must match the imports in `p/quests/quests.gno` and `r/game/game.gno`.

```sh
gnokey maketx addpkg \
  -pkgpath "gno.land/p/taverntales/dice" \
  -pkgdir "p/dice" \
  -gas-fee 4000ugnot \
  -gas-wanted 4000000 \
  -chainid "$CHAIN_ID" \
  -remote "$RPC_URL" \
  -broadcast \
  tavern

gnokey maketx addpkg \
  -pkgpath "gno.land/p/taverntales/quests" \
  -pkgdir "p/quests" \
  -gas-fee 4000ugnot \
  -gas-wanted 4000000 \
  -chainid "$CHAIN_ID" \
  -remote "$RPC_URL" \
  -broadcast \
  tavern

gnokey maketx addpkg \
  -pkgpath "gno.land/r/taverntales/game" \
  -pkgdir "r/game" \
  -gas-fee 4000ugnot \
  -gas-wanted 6000000 \
  -chainid "$CHAIN_ID" \
  -remote "$RPC_URL" \
  -broadcast \
  tavern
```

Confirm each transaction succeeds before sending the next one. The `quests` package imports `dice`, and the realm imports both packages.

## 4. Verify the realm

Read the rendered home page and its named views without sending a transaction:

```sh
gnokey query vm/qrender --data "gno.land/r/taverntales/game:" -remote "$RPC_URL"
gnokey query vm/qrender --data "gno.land/r/taverntales/game:heroes" -remote "$RPC_URL"
gnokey query vm/qrender --data "gno.land/r/taverntales/game:feats" -remote "$RPC_URL"
```

Register and play with the deployment wallet (or another funded wallet):

```sh
gnokey maketx call \
  -pkgpath "gno.land/r/taverntales/game" \
  -func "Register" \
  -args "Mira Vale" \
  -gas-fee 4000ugnot \
  -gas-wanted 4000000 \
  -chainid "$CHAIN_ID" \
  -remote "$RPC_URL" \
  -broadcast \
  tavern

gnokey maketx call \
  -pkgpath "gno.land/r/taverntales/game" \
  -func "Embark" \
  -gas-fee 4000ugnot \
  -gas-wanted 4000000 \
  -chainid "$CHAIN_ID" \
  -remote "$RPC_URL" \
  -broadcast \
  tavern
```

Embark is limited to one quest per hero per block. If the second transaction is submitted in the same block, wait for the next block and retry. Refresh the home page to see the stats, feats, and leaderboard update.
