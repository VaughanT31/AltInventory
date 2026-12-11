# Changelog

## 2.3.0

- **Same faction and Same realm:** two new buttons at the bottom of the Search tab's character list, also `/altinv faction` and `/altinv realm`. Same faction only counts characters of the faction you're on, and Same realm only counts characters on your realm or a realm connected to it, the ones you can mail. On WoW Forever, where each ruleset is its own realm, Same realm hides your characters on the other rulesets. They apply to item tooltips, the reagent finder beside the profession window, Search, watch lists and `/altinv count`. The Characters, Gold, Weekly and Play time tabs still show everyone. Both are off until you turn them on. A character's faction is saved when it logs in, so characters you haven't logged into in a long while count until you do. Thanks to the Discord for the idea.

## 2.2.1

- **Fixed on WoW Forever:** Forever has no Warband Bank for players, but Alt Inventory showed one with no gold in it in the minimap tooltip, the gold totals and the Gold tab. The Warband Bank now only shows on Retail. Anything already saved for it on Forever is kept, just left out. Thanks to lansman for the fix.

## 2.2.0

- **Item counts in chat:** `/altinv count` and an item name (or Shift-click an item into it) lists who holds it straight in chat: every character's bags, bank and mail, and the Warband Bank, with the total. Shows the three best matches, so `/altinv count ore` works too.
- **12.1.5 dropped:** patch 12.1.7 is live, so the addon no longer lists 12.1.5 as a supported version.

## 2.1.0

- **New Weekly tab** (`/altinv weekly`): every character's week on one page. The Great Vault's raid, dungeon and world rows as three pips each (gold when unlocked), the Mythic+ keys done this week with the highest on show, and raid lockouts with bosses down and when they reset. Cards on top add up vault rewards waiting, keys this week, raid bosses down and the time to the weekly reset. Hover a character for every vault slot with its reward item level, every key and every lockout. After the reset, characters with vault rewards to collect are marked. On WoW Forever and the Classic versions the raid lockouts show.
- **New Gold tab** (`/altinv gold`): your gold over time as a chart, for all your gold, the Warband Bank or any one character, over 30 days, 90 days or a year (by week). Hover a bar for that day's gold and the change, and the list under it shows each character's gold now and how much it changed. Gold is noted each day a character's gold is read, starting now.
- Ready for patch 12.1.7.

## 2.0.3

- **Fixed on WoW Forever:** since the latest WoW Forever update the game no longer gives addons your realm's name, so nothing was saved and your characters stopped updating. Characters save again: each one keeps the realm it was listed under before, and characters on a server with nothing saved yet are listed under "Forever". Log in on each character once to bring it up to date.

## 2.0.2

- **More reliable login:** each thing Alt Inventory does when you log in now runs on its own, so if one part hits a problem the rest (saving your bags, gold, play time and so on) still happens.
- **New `/altinv debug`:** if your characters aren't showing up or saving, type it and paste the lines it prints into a comment. It shows the addon and game version, what the game reports for your character's name and realm, what's saved, and any error at login.

## 2.0.1

- **Surnames on WoW Forever:** characters are now saved under their full name, first name and surname, so two characters with the same first name each get their own line in tooltips, search, the bag viewer and every tab instead of sharing one. Each character moves over the next time you log in on it, keeping its gold, play time and the rest. If two of yours shared a first name, open the bank and mailbox once on each so their counts are their own again. Nothing changes on Retail or the Classic versions.

## 2.0.0

**A new look.** The Alt Inventory window has been redesigned from the ground up: wider, darker and easier to read, with the same look on Retail, WoW Forever and every Classic version.

- **Search:** your characters now sit down the left, grouped by realm with their class colour and item level. Results are cards: the item in its quality colour, the total, a bar showing who holds most of it, and every holder underneath. Filter by place with one click, and sort by name or most held.
- **See any character's bags:** click a character on the left to see their bags, bank, mail and the warband bank as icon grids, without logging in. Hover an item for its tooltip, shift-click to link it.
- **Characters:** summary cards for your total gold, characters seen, highest item level and profession cooldowns ready, then a table you can sort by item level, gold, bag space, reagent bag or last played. Hover a character for concentration, Moxie, cooldowns and this patch's currencies; click for their bags.
- **Play time:** the same bars, in the new look, with your total on top.
- **Watch lists (was Lumber):** built-in lists for Lumber (Retail, with your Essence of Lumber on top), Consumables and Trade goods, plus your own lists. Make one with New list, drop items on it to add them, right-click a card to take one off. `/altinv watch` opens them, and `/altinv lumber` still opens the Lumber list.
- **Last played** is saved from now on, so each character fills it in the next time you log in on them.

## 1.13.0

- **Expiring mail warning:** when you log in, Alt Inventory warns you about mail with items or gold that expires within 3 days, on any of your characters, so nothing gets returned or deleted while you're on another alt. Item tooltips and search show it too, for example "Mail: 3 (expires in 1d 4h)". `/altinv mail` lists it any time, and `/altinv mailwarn` turns the login warning off or on. Times are as of the last time each character opened its mailbox.

## 1.12.0

- **Other characters panel no longer covers the profession tabs (WoW Forever):** the side panels now start past the tabs on the right edge of the profession window. You can also move them: Shift-drag a panel by its title to move the whole column, and Shift-right-click one to put it back. The spot is remembered.

## 1.11.0

- **New Lumber tab (Retail):** every type of lumber and your Essence of Lumber in one list, with how much each character and the warband bank holds. Handy for finding which characters have Essence to trade at the neighborhood lumberjack: each one trades for 20 lumber of any type, and the line at the bottom says how much lumber yours is worth. The character, place and sort filters work here too. `/altinv lumber` opens it.

## 1.10.2

- **Update checks in addon managers:** the addon now carries its CurseForge project ID, so addon managers that read it can match it to CurseForge and tell you when an update is out.

## 1.10.1

- **Renamed characters no longer show twice:** Alt Inventory now spots a rename when you log in on that character and drops the old name. For a character renamed before this version, type `/altinv remove OldName` once.

## 1.10.0

- **Reagent finder stacks with the other side panels:** it no longer covers Patron Planner's order queue or Auction Coach's Cheapest materials. They stack beside the profession window, the order queue on top, and a panel that doesn't fit starts a new column.
- **A button beside the profession window's tabs** turns the reagent finder (Other characters) on and off, the same as `/altinv reagents`. A gold line means it's on.

## 1.9.0

- **Characters tab, only who's been on:** characters you haven't logged into since the tab came in no longer show as empty entries. They join the list after their next login, and the bottom line says how many are waiting.
- **Fold characters away:** click a character's name to fold them down to one line, and again to open them. Shift-click folds or opens every character at once. Alt Inventory remembers which ones you folded.

## 1.8.0

- **A new Characters tab:** every character at a glance: item level, free bag and reagent bag slots, concentration, Moxie, profession cooldowns and this patch's currencies. Open it from the window or with `/altinv characters`. Everything is as of the last time each character was on.
- **Concentration keeps counting:** it fills while you're away, so the tab works out where it should be by now and marks that as an estimate. Concentration and cooldowns appear once you've opened that profession on that character.
- **Reagent finder:** beside the profession window, a small panel shows which of your other characters and your Warband Bank hold the materials for the recipe or crafting order on screen. Materials the customer brings are left out, and it only shows when someone else has something. `/altinv reagents` turns it off and on. Retail and WoW Forever only.

## 1.7.1

- **Classic currencies:** they're now saved on Mists of Pandaria Classic, Burning Crusade Anniversary and Classic Era. 1.7.0 looked for each currency's ID in the wrong place there and saved none.
- Shift-clicking a result in the search window puts its link in chat the current way, so it keeps working when the game removes the old way.

## 1.7.0

- **Every version of WoW:** the same addon now runs on Retail, WoW Forever, Mists of Pandaria Classic, Burning Crusade Anniversary and Classic Era (Hardcore and Season of Discovery too). Tooltips, search, gold and play time work on all of them.
- **Classic:** your keyring is counted on Classic Era and Burning Crusade, and every currency counts per character, since Classic has none shared across your account (Badges of Justice, Justice and Valor Points and so on). The Warband Bank only shows where the game has one (Retail and WoW Forever), and play time groups by character, class and faction on Classic Era, which has no specs.
- **WoW Forever:** its larger character and Warband Bank (up to nine tabs each) are counted in full.

## 1.6.1

- Fixed: an error at logout ("attempt to concatenate a nil value") while saving your play time. The game sometimes no longer knows your realm name by then, so the character is now remembered from login.

## 1.6.0

- **Play time:** a new tab in the Alt Inventory window shows how long you've played, by character, class, role or faction, as bars with each one's share and the total. Hover a bar for the time and how many characters it counts.
- Each character's time is read when you log into it, without the usual /played lines in chat, and kept up to date while you play. Characters you haven't logged into since updating show as not recorded yet.

## 1.5.0

- **Gold on every character:** hover the minimap button for each character's gold, the Warband Bank's and the total. `/altinv` lists it too.
- **Currencies you can transfer:** hover a currency that can be moved between characters (in the currency tab or a link) to see how much each character has, with the total. The search window finds them by name as well, with a *Currencies* filter, so you can see who has the most before using the game's Transfer.
- Characters' gold and currencies update the next time you log into each one.

## 1.4.0

- **Minimap button:** click it to open the search window. Drag it around the minimap to move it, or hide it with `/altinv minimap`.
- **Addon list:** Alt Inventory is also in the minimap's addon list button, which opens the search too.

## 1.3.0

- **Search all your characters:** a new search window finds any item by name across every character's bags, bank and mail, and the Warband Bank, with a count per character. Filter by character or place, sort by name or total, shift-click to link an item. Open it from the magnifier in your bags' search box (it brings along what you typed there) or with `/altinv search` and `/altinv find <text>`.
- **Mail is tracked:** items attached to letters in each character's mailbox now count, in tooltips and in search, with the same "(3d ago)" age note as banks.
- `/altinv` also says when each character's mailbox was last opened.

## 1.1.0

- `/altinv` lists tracked characters, `/altinv remove Name` forgets one.
- Bank and Warband Bank counts more than a day old show their age.
