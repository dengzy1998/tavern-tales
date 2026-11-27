# DoraHacks submission fields

Copy the values below into the DoraHacks project form. Replace the bracketed links with the public repository, demo video, and deployed testnet page after those are available.

**Project name**

Tavern Tales

**One-liner**

A deterministic on-chain tavern adventure where every wallet can register a hero, take quests, earn XP and gold, and climb a public leaderboard.

**Description**

Tavern Tales is a small adventure game built for Gno.land. Players register a named hero and embark on quests generated from deterministic dice rolls. Quest outcomes update public XP, gold, wins, and a shared leaderboard; each hero can take one quest per block. The home page, full leaderboard, and recent feats are rendered from realm state, so anyone can inspect the game without sending a transaction.

The code separates deterministic dice (`p/dice`), quest generation and resolution (`p/quests`), and persistent player state and rendering (`r/game`). The realm has no administrator key. It is designed to be easy to inspect, test, and extend with additional quest content.

**What to link**

- Public source repository: `[repository URL]`
- Demo video (under 3 minutes): `[video URL]`
- Deployed testnet realm: `gno.land/r/taverntales/game` (or the final namespace path)
- Optional: rendered home page: `[testnet realm page URL]`
