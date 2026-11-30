# Tradekeeper

Crafting mats sorted for you in WoW Forever. Open the bank and whatever your recipes still use comes to your bags, while outgrown and too-high mats go to the bank. Works for every profession, gathering ones included (they have recipes on Forever), with settings per profession.

Part of the Keeper family, alongside [Scrollkeeper](https://github.com/generalwrex/Scrollkeeper).

## Features

- **Setup + tour**: first-run setup (`/tk setup`) picks Simple (hides bank bag picks, Layout button, Copy from, advanced Settings) or Advanced; `/tk tour` walks through the menu (advanced steps only in Advanced).
- **Sorts on bank open** using your real recipes: usable mats to bags, outgrown (gray recipes only) and too-high (unlearned recipes only) to the bank.
- **Per-profession settings** from the profession tabs in the menu, with "Apply to all".
- **Layout** (`/tk layout`): painted areas per profession or item list in your bags and bank (any bags, any number), keep-clear areas, pinned slots; deposits and withdrawals follow it, optional rearranging on every sort, Tidy now (bags anywhere, bank when open).
- **Get Mats** on profession windows: pull a recipe's reagents from the bank or the open guild bank tab.
- **Stock targets** and the **Keeper's Ledger**: keep a set amount in your bags, and see your mats across characters (fuzzy search, tooltip counts).
- **Guild bank tab**: deposit outgrown/too-high mats into the open tab and restock from it, on click only.
- **Sell / destroy marks**: two lists (`/tk marks`), click-to-mark mode that works with bag addons, key bindings, tooltip notes; at a vendor the Marked Items window opens with Sell and Destroy (asks first) buttons, bags only.
- Reagent bag first, free slot reserve, stacking, bank bag choice, blacklist, Classic and Modern themes.
- `/tk bug` error grabber for reports.

## Commands

`/tk`, `/tk ledger`, `/tk why <item>`, `/tk keep <item> <n>`, `/tk sell [item]`, `/tk bug`, `/tk help all`.

## Releasing

Push a `v*` tag and the GitHub Action packages it with the BigWigs packager and uploads to CurseForge.
Needs the `CF_API_KEY` repository secret and `## X-Curse-Project-ID` in the TOC.

## License

MIT, see [LICENSE](LICENSE).
