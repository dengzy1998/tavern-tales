# Tavern Tales demo script (under 3 minutes)

**Target length:** about 2 minutes 30 seconds. Use a funded testnet wallet, the deployed realm path, and the current testnet RPC and chain ID. Keep the terminal text large enough to read, and hide wallet passwords and recovery phrases.

| Time | Shot | Narration |
| --- | --- | --- |
| 0:00–0:20 | Open `gno.land/r/taverntales/game` or run `gnokey query vm/qrender --data "gno.land/r/taverntales/game:" -remote "$RPC_URL"`. Show the title, stats, leaderboard, feats, and play instructions. | “This is Tavern Tales, a deterministic adventure game running as a Gno.land realm. The page is rendered directly from public on-chain state.” |
| 0:20–0:50 | In a terminal, register a hero: `gnokey maketx call -pkgpath "gno.land/r/taverntales/game" -func "Register" -args "Mira Vale" -gas-fee 4000ugnot -gas-wanted 4000000 -chainid "$CHAIN_ID" -remote "$RPC_URL" tavern`. Show the successful transaction. | “Each wallet registers one hero. Names are validated, and the caller's address owns that hero.” |
| 0:50–1:25 | Call `Embark` with `gnokey maketx call -pkgpath "gno.land/r/taverntales/game" -func "Embark" -gas-fee 4000ugnot -gas-wanted 4000000 -chainid "$CHAIN_ID" -remote "$RPC_URL" tavern`. Show the quest report and outcome. | “A quest is generated from the hero, quest count, and chain height. The game reports the roll and success chance, then updates XP and gold on success.” |
| 1:25–1:55 | Wait until the next block, submit the same `Embark` command again, and show the next report. | “The realm allows one quest per hero per block. Advancing one block makes another quest available, with a new deterministic seed.” |
| 1:55–2:20 | Refresh the home render, then query `gnokey query vm/qrender --data "gno.land/r/taverntales/game:heroes" -remote "$RPC_URL"`. Show the hero and leaderboard row. | “The public leaderboard ranks heroes by XP, then wins, and preserves registration order for ties. Anyone can inspect the state without a transaction.” |
| 2:20–2:30 | Briefly show the repository README and package layout. | “Dice, quest rules, and realm state are separated into small Gno code units, with tests alongside each one.” |

Before recording, replace `$CHAIN_ID` and `$RPC_URL` with the current network settings, ensure both calls are funded, and check that a new block arrives between the two quest calls.
