# Tradekeeper

I got tired of my bags filling up with dust I outgrew three zones ago, so I made this. Open the bank and Tradekeeper sorts your crafting mats for you: whatever your recipes still use comes to your bags, and the stuff you've outgrown (or aren't high enough for yet) goes to the bank.

It works for every profession: Enchanting, Tailoring, Leatherworking, Blacksmithing, Alchemy, Engineering, Cooking and First Aid, plus the gathering ones, since Mining, Herbalism, Skinning and Fishing have recipes on Forever too. It reads your recipes, so it knows what's useful to *you* right now, not just a big list of item names.

## What it does

*   **Simple or Advanced.** A quick setup asks how much you want to see. Simple just works with good defaults, Advanced shows every option. There's a short tour too (/tk tour)
*   **Sorts on bank open.** Useful mats out, outgrown and too-high mats in. Formulas, patterns and plans you can't learn yet go to the bank too
*   **Every profession has its own settings, on every character.** Pick a profession's tab in the menu and set how it sorts. "Apply to all" copies them to the rest, "Copy from" takes another character's
*   **Only your professions show up.** The menu has tabs just for what your character knows, Cooking, First Aid and Fishing included (there's a setting to show them all)
*   **Camping ready.** Blueprints count as recipe items, your campfire wood (Simple Wood, Star Wood, Thick Logs) stays in your bags, and camp objects like the Mana Well, Camp Tent or Fish Bowl are never moved
*   **Tools can go in the bank.** Forever doesn't need them in your bags, so there's a setting to bank them (off by default)
*   **Layout for your bank and bags.** Paint where things go: areas for each profession (as many as you want, in any bags or bank bags), areas for a list of items, areas kept clear for your own stuff, and pins that keep one item in one exact slot. It can also rearrange what's already in there. You paint right on your open bags (the bag button in the menu, or /tk paint), whatever bag addon you use. Areas can hold other stuff too: potions, food, scrolls, quest items, gear, gray junk
*   **Get Mats** button on recipes: type how many you want to make and it pulls the reagents out of your bank (or the guild bank tab you have open)
*   **Stock targets** in the Keeper's Ledger: "always keep 20 Strange Dust in my bags" and it tops you up every bank visit
*   **Keeper's Ledger:** your mats across all your characters, with a fuzzy search. Item tooltips show who has what
*   **Guild bank:** put your outgrown and too-high mats in the tab you have open, and restock from it. Only when you click, since anything you put in belongs to the guild
*   **Mark junk to sell or to destroy.** Two lists. Click the coin, click items in your bags (works with bag addons). At a vendor Tradekeeper offers to sell the one list and destroy the other, and only does it when you click
*   **Ctrl + Alt + right-click** any item in your bags for a quick menu: mark it to sell or destroy, keep some in your bags, or put it in one of your bank areas
*   Uses your reagent bag first, keeps some normal bag slots free, stacks half stacks, and lets you pick which bank bags mats go in
*   Enchanting extras: keep your max-level mats, and bank old runed rods once you have the next one
*   **BetterBags?** It sorts by category instead of by slot, so Tradekeeper gives it categories: one per profession ("Tailoring mats"), plus "To sell" and "To destroy"
*   **Modules.** Don't use the Ledger, marks, Layout, Get Mats or the guild bank stuff? Switch it off in Settings and it's gone
*   Two looks: Classic and Modern
*   A blacklist for anything you never want touched
*   Tells you when a newer version is out. The only thing it sends to other players is its version number

## How to use it

Open your bank and look for the Tradekeeper tab on the right side. Click it for the menu. The same tab is on your profession windows and the guild bank, so you can change settings anywhere.

Open each profession window once so Tradekeeper can read your recipes.

## Commands

*   `/tk` sorts your mats at the bank, or opens the menu anywhere else (on the profession you picked last)
*   `/tk ledger` opens the Keeper's Ledger
*   `/tk layout` opens the layout, `/tk paint` paints on your open bags, `/tk tidy` puts your bags (and bank, when it's open) in order
*   `/tk marks` shows what you marked to sell or destroy
*   `/tk setup` runs the setup again, `/tk tour` shows you around
*   `/tk why <item>` tells you where an item goes and why
*   `/tk bug` if something breaks, then paste it on GitHub
*   `/tk help all` for the rest

## Found a bug?

Type `/tk bug` in game and paste it in an issue on [GitHub](https://github.com/generalwrex/Tradekeeper/issues). Thanks!
