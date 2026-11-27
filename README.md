# Tavern Tales

Tavern Tales is a deterministic, on-chain tavern adventure for Gno.land. Register a hero, embark on generated quests, collect XP and gold, and compare progress on the shared leaderboard. The realm has no administrator key: each wallet controls its own hero, and quest outcomes come from deterministic seed hashing.

Gno.land is a good fit for a small game whose state and rules should be inspectable by anyone. The realm owns hero records and the public tavern views, while ordinary Gno packages keep dice and quest logic reusable and independently testable.

## Architecture

```text
┌──────────────────┐       ┌──────────────────┐
│ p/dice           │       │ p/quests         │
│ deterministic    │◄──────│ quest generation │
│ FNV-1a rolls     │       │ and resolution   │
└────────┬─────────┘       └────────┬─────────┘
         │                           │
         └─────────────┬─────────────┘
                       ▼
             ┌────────────────────┐
             │ r/game             │
             │ heroes, cooldowns, │
             │ feats, leaderboard │
             └─────────┬──────────┘
                       │
             Render / transactions
                       │
                       ▼
                 Gno.land users
```

The package paths are `gno.land/p/taverntales/dice`, `gno.land/p/taverntales/quests`, and `gno.land/r/taverntales/game`. The game stores XP and derives a hero's level from the quest package thresholds. A hero may embark once per block; quest seeds include the caller address, quest count, and chain height.

## How to play

After the packages and realm are deployed, register a hero and embark with your own key. Replace `<CHAIN_ID>`, `<RPC_URL>`, and `<YOUR_KEY>` with your testnet settings and wallet key name.

```sh
CHAIN_ID="<current testnet chain ID>"
RPC_URL="<current testnet RPC URL>"
KEY="<your gnokey key name>"

gnokey maketx call \
  -pkgpath "gno.land/r/taverntales/game" \
  -func "Register" \
  -args "Mira Vale" \
  -gas-fee 4000ugnot \
  -gas-wanted 4000000 \
  -chainid "$CHAIN_ID" \
  -remote "$RPC_URL" \
  -broadcast \
  "$KEY"

gnokey maketx call \
  -pkgpath "gno.land/r/taverntales/game" \
  -func "Embark" \
  -gas-fee 4000ugnot \
  -gas-wanted 4000000 \
  -chainid "$CHAIN_ID" \
  -remote "$RPC_URL" \
  -broadcast \
  "$KEY"
```

The home view and named views are available through `vm/qrender`:

```sh
gnokey query vm/qrender --data "gno.land/r/taverntales/game:" -remote "$RPC_URL"
gnokey query vm/qrender --data "gno.land/r/taverntales/game:heroes" -remote "$RPC_URL"
gnokey query vm/qrender --data "gno.land/r/taverntales/game:feats" -remote "$RPC_URL"
```

See [docs/DEPLOY.md](docs/DEPLOY.md) for package publishing and testnet setup.

## Tests

Run the tests in each code unit with the Gno 0.9 toolchain:

```sh
(cd p/dice && gno test)
(cd p/quests && gno test)
(cd r/game && gno test)
```

Realm tests use Gno's realm-aware test signature and simulate wallet callers and block heights.

## Deployment

Deploy in dependency order: `p/dice`, `p/quests`, then `r/game`. The [deployment guide](docs/DEPLOY.md) walks through wallet creation, testnet funding, publishing, and verification.

## License

Licensed under the MIT License; see [LICENSE](LICENSE).
