# Tradekeeper

Crafting mats sorted for you in WoW Forever. Open the bank and whatever your recipes still use comes to your bags, while outgrown and too-high mats go to the bank. Works for every profession, gathering ones included (they have recipes on Forever), with settings per profession.

Part of the Keeper family, alongside [Scrollkeeper](https://github.com/generalwrex/Scrollkeeper).

## Features

- **Setup + tour**: first-run setup (`/tk setup`) picks Simple (hides bank bag picks, Copy from, advanced Settings) or Advanced; `/tk tour` walks through the menu (advanced steps only in Advanced).
- **Sorts on bank open** using your real recipes: usable mats to bags, outgrown (gray recipes only) and too-high (unlearned recipes only) to the bank.
- **Bank All / Restore** (`/tk all`, `/tk restore`), and "Always bank all" per profession.
- **Per-profession settings, per character** from the profession tabs in the menu, with "Apply to all" and "Copy from" (another character).
- **Menu anywhere**: beside the bank, profession windows and guild bank, or on its own with `/tk` (draggable).
- **Camping**: Blueprints count as recipe items, campfire wood stays in bags, camp objects are never moved. Optional: bank profession tools.
- **Bag Painter** (optional, recommended): paint where things go in your bags and bank (`/tk paint` or `/bp`). Tradekeeper adds "<Profession> mats" areas, and deposits and withdrawals follow your painted areas and pins.
- **Get Mats** on profession windows: pull a recipe's reagents from the bank or the open guild bank tab.
- **Stock targets** and the **Keeper's Ledger**: keep a set amount in your bags, and see your mats across characters (fuzzy search, tooltip counts).
- **Guild bank tab**: deposit outgrown/too-high mats into the open tab, restock from it and let Get Mats use it, on click only.
- **Ctrl + Alt + right-click item menu** (stock target, Bag Painter area, blacklist) and key bindings (menu, Ledger, item menu).
- **Version check**: says when a newer version is out; the version number is the only thing it sends.
- **BetterBags**: a category per profession ("Tailoring mats").
- **Modules**: switch off the Ledger, Get Mats or the guild bank in Settings.
- Reagent bag first, free slot reserve, stacking, bank bag choice, blacklist, Classic and Modern themes.
- `/tk bug` error grabber for reports.

## Commands

`/tk`, `/tk all`, `/tk restore`, `/tk ledger`, `/tk why <item>`, `/tk keep <item> <n>`, `/tk paint`, `/tk tidy`, `/tk options`, `/tk setup`, `/tk tour`, `/tk bug`, `/tk help all`.

## Help and chat

Come hang out on the [Mortarworks Discord](https://discord.gg/FcyJtQF74K). Tradekeeper has its own #help and #bugs there, and I'm generalwrex (Natop in game). Bugs can still go to [GitHub Issues](https://github.com/generalwrex/Tradekeeper/issues) too.

## Releasing

Push a `v*` tag and the GitHub Action packages it with the BigWigs packager and uploads to CurseForge.
Needs the `CF_API_KEY` repository secret and `## X-Curse-Project-ID` in the TOC.

## License

MIT, see [LICENSE](LICENSE).
