# fn_bridge changelog

## 1.7.43 (2026-12-23)

Added
- web/late.js lets a window show "The server is not responding" itself. A HUD notification sits behind the window that has focus, so the player did not see it. Add one line to your page, see Server silence in the API docs.
- set fn_bridge:keep_days "table=days,table=days" deletes old rows from the tables you name, 5000 at a time with a pause, the same way as fn_bridge:logs_days. A table needs a numeric auto-increment id and a column at, sent or created_at. Without it nothing is deleted.
- HELPER.Away on the server keeps the way out of an instanced interior. When a player leaves the game inside, or the server restarts or crashes, the bridge puts them at the door after the next login. fn_garages, fn_crime and fn_housing use it.
- HELPER.Hold on the server remembers money a script took for a task that is still running. If the server crashes in the middle, the player gets it back after the next login. When the balance does not show whether the charge was saved, nothing is paid and the economy log keeps the amount for the staff. See docs/ENGLISH/API.md.
- PREFS has a new key gfx with the graphics mode the player picked: 'high', 'mid' or 'low'. No value means 'high'. Your script can read it to place fewer decorations on a weak PC.
- GAME.SetGraphics, GetFrameCount and GetScreenSize on the client. SetGraphics lowers shadows, far vehicle lights and the model budget, and nil gives the game its own values back.
- HELPER.RestartIn and HELPER.RestartBlocks on the server know the restart announced by txAdmin. A script asks before it starts something long, and the player hears to start it after the restart instead of losing it halfway. Without txAdmin nothing changes.

Changed
- GAME.BlurIn does nothing for a player with gfx set to 'low'.
- When the server does not answer within 10 seconds and the focused window loads web/late.js, the message appears in that window for 4 seconds in the window's accent color. Other windows get the notification as before, never both.

Fixed
- On Qbox with fn_inventory, black money is the item black_money, as with ox_inventory. Before, the bridge paid it out as markedbills and could never take it back, so money laundering always said you had no money. To keep markedbills, set dirtyMoney in Config.Bridge.
- On Qbox and QBCore, a job or gang made in the game and then deleted no longer leaves an empty row in fn_bridge_groups. Rows left by older versions go away at the next start.
- If a script stops while the screen is black, for example in the middle of a teleport, the bridge brings the picture back. This covers every script that fades with GAME.FadeOut.
- If a script stops while the camera shakes, the bridge stops the shaking. This covers every script that uses GAME.ShakeCamera.

## 1.7.42 (2026-12-23)

Added
- GAME.GiveWeapon, SeatPed, SetVehicleLook, SpinWheels, SetAnimSpeed, ShootBetween and PlayParticle on the client, for scenes made of local peds and vehicles. fn_replay uses them.
- Server event fn_bridge/server/playerBanned (playerId, { reason, resource }) tells your scripts about a ban while the player is still on the server. APIAC bans send it too.

Changed
- On Qbox, jobs, ranks, pay and gangs changed in the game are now saved in the table fn_bridge_groups, as on QBCore, and qbx_core/shared/jobs.lua stays as you wrote it. A job saved in the table wins over the same job in the file. The console lists such jobs at every start. To go back to the file, delete the job's row. The table is in sql/install.sql, and the bridge also adds it with the first change.

Fixed
- On Qbox, changing one rank or its pay made qbx_core rewrite jobs.lua without the type of every job. After a restart, scripts that look for the type leo or ems no longer found the police or the medics. If you changed ranks in the game before this update, check that type is still in your qbx_core/shared/jobs.lua.
- On Qbox and QBCore, a rank keeps its bankAuth when you change its pay.

## 1.7.41 (2026-12-23)

Before you update
- Update fn_admin, fn_appearance, fn_bw, fn_chopshop, fn_crafting, fn_inventory, fn_mdt, fn_multichar, fn_pausemenu, fn_phone and fn_quests at the same time. In their older versions a photo or a spot that takes longer than 10 seconds ends without a result.

Added
- web/map has the game map for fivenuts scripts in three color sets. Scripts load it from the bridge and no longer ship their own copy.
- PHOTOS gives one address for photos of cars, weapons, weapon skins and clothes. PHOTOS.Vehicle(model) returns your photo, or the picture from docs.fivem.net when there is none. PHOTOS.Url, Frames, List and Template cover the rest and work on both sides.
- Put photos in the new folder fn_bridge/photos, for example photos/vehicles/sultan.webp. Players download a photo when a screen shows it, so joining takes no longer than before. The bridge needs an https address: web_baseUrl, or convar fn_bridge:photos with your own hosting. Keep the photos folder when you update fn_bridge.
- New library studio.lua takes photos in the game for your own admin tools. It cuts out the background and takes a photo only from an admin who has the studio open. fn_inventory 1.2.0 uses it. The section FN_STUDIO in API.md shows how.
- GAME.SetWeaponTint(ped, weapon, tint), GAME.WeaponTakesComponent(weapon, component) and GAME.SetWeaponComponent(ped, weapon, component, on) on the client, for weapon colours, attachments and skins. fn_inventory 1.2.0 uses them.
- GAME.SpawnWeapon(weapon, coords, opts) on the client makes a gun as an object with its attachments, colour and skin. fn_inventory 1.2.0 uses it for guns on the back.
- GAME.GetClothingCollections, GAME.CountClothing, GAME.ClothingNumber and GAME.WearClothing on the client read and put on clothes by their pack, so the numbers stay the same when you add another clothing pack. fn_appearance 1.2.0 uses them.
- PHOTOS.Kept(part) on the server lists the clothes photos that are already saved for one part, also without an https address.
- RegisterNUICallback takes a third argument in scripts that load callback.lua: how many milliseconds the page waits for the answer. false turns the limit off, and fn_bridge_nui_limit in fxmanifest.lua changes it for the whole script. The default is 10000.

Changed
- Server callbacks no longer get NaN, infinity or tables nested deeper than 20 levels from a player. These values arrive as nil and the other arguments keep their places.

Fixed
- Panels in the right-side column could run off the bottom of the screen when many were open. Now the oldest ones hide until there is room again.
- Player money on ESX, QBCore and Qbox and society money refuse NaN and infinity as an amount.
- On ox_core the member list caps the offset at 100000, as on the other frameworks.
- A callback that the server never answers now ends on the client after ox:callbackTimeout and returns nothing. The code waiting for it used to stop there, so a window could wait forever.
- A window no longer stays locked when the server does not answer or the script fails. After 10 seconds the page gets an empty answer and one short notification appears. An open window can cover the notification. The same click again waits for the first request, so it does not pay twice.
- Languages with a region in the code, such as pt-BR, work on Linux. The texts were in English there.

## 1.7.40 (2026-12-22)

Added
- VEHICLES.IsHeld(plate) returns a second value with the reason: new for a car under VEHICLES.Hold, washer for a car with a portable washer from fn_crime 1.13.0 on its bed. The first value is still the minutes left. For a washer it is 1, so scripts that read only the first value refuse the car too.
- DISCORD.Notify has three new kinds: community_service with the actions left in amount, community_service_end, and comeback with the coins that wait for a returning player in amount. fn_jail 1.8.0 sends the first two, fn_itemshop 1.15.1 the third.
- GAME.IsFighting(ped) and GAME.IsSwimming(ped) on the client. IsFighting is true with any weapon in hand and in a fist fight.
- HELPER.LocalDay(time) on the server gives the number of the calendar day in the server's time zone. Scripts use it for daily limits and streaks, so they change at midnight and not at midnight UTC.
- HELPER.IsoWeek(time, utc) on the server gives the ISO week, for example 2026-W53. It also works on Windows, where os.date gives an error for the week number.
- HELPER.KeyNames() on the client returns the description of every key that a script using the bridge registered, by command name. The key list in fn_pausemenu 1.12.0 shows them.
- LEVELING.AwardShared has a new last argument, part. true means one stop of a longer job: it pays the EXP and does not count towards the goal of the day in fn_leveling 1.4.2.
- web/side.js keeps panels of different scripts on the right side of the screen in one column, so they never cover each other. A page loads it from the bridge and marks its panel with data-side. The section Right-side panels in API.md shows how.
- Convar fn_bridge:logs_days sets how many days of rows stay in fn_logs. Older rows are deleted every 10 minutes, 5000 at a time with a pause between batches. The default 0 keeps everything, as before. A server with 300 players writes about 2.9 million rows in 90 days.

Fixed
- HELPER.KeyLabel and GAME.GetControlLabel name Space, Shift, Ctrl, Alt, Tab, Enter, Caps Lock, the arrows and the mouse buttons. They used to give codes such as b_2000, or nothing.
- GAME.IsPlayingAnim, ModelExists, IsModelLoaded, IsInScenario and IsAnimDictLoaded return true also when the game answers 1 instead of true.
- INVENTORY.RegisterUsable(itemName, handler) works without the middle argument. It used to return false and the item did nothing. In fn_buffs that was the poison vial and the blood test, in fn_hangout the board and the skates.
- On Qbox, changing the job or gang of a character who is not on the server could undo a licence or a bank change made right after it, and could bring back a character deleted right after. The bridge now writes only the job or gang, and the change is in the database before the call returns.

## 1.7.39 (2026-12-22)

Added
- GAME.SetVehicleSpeedLimit(vehicle, kmh) on the client caps the top speed of a car or motorcycle and nil lifts the cap. Boats, helicopters, planes and trains are left alone.
- COINS.JobPay(playerId, amount) on the server says how much a player's rank adds to a pay, from the rank perk jobPay. fn_jobs 0.13.0 and fn_business 1.4.39 use it.

## 1.7.38 (2026-12-22)

Added
- JAIL.CommunityService sends community service to fn_jail when your fn_jail has it. Your own communityService hook still goes first and esx_communityservice is the last choice. IsSupported('JAIL', 'CommunityService') now says whether anything on the server can take it.
- CHARACTERS.Bank and the CharacterBank export can add money to a character who is not on the server on ESX, QBCore, ox_core and vRP too. Before, only Qbox could, so a deposit going back to somebody who had left was lost. Taking money from an offline character still works on Qbox only.

Fixed
- CHARACTERS.Bank answers busy for the few seconds in which ESX, QBCore or vRP saves a leaving character. Money added in that moment used to be overwritten.
- INVENTORY.OnStash, INVENTORY.OnGive and INVENTORY.OnShopBuy went silent after a restart of fn_inventory or ox_inventory until the script that used them was restarted too. The bridge now puts them back, once each, together with the stashes your scripts registered.

## 1.7.37 (2026-12-22)

Added
- GROUP on the server: GROUP.Get(player), GROUP.Same(player, other) and GROUP.Befriend(player or account, other). Any script can ask who a player is playing with. Groups come from fn_social 1.1.0 or from your own script through the group hook. Without either, a player is alone in the group.
- LEVELING.AwardShared(players, tier, reason) on the server pays everyone who did a job together. fn_leveling 1.3.0 adds its bonus for playing together. An older version pays the usual EXP.
- The server event fn_bridge/server/groupChanged fires when somebody joins or leaves a group.

## 1.7.36 (2026-12-22)

Before you update
- Import sql/install.sql again. It adds the fn_vehicle_holds table and changes nothing you already have.

Added
- VEHICLES.Hold(plate, minutes, player) and VEHICLES.IsHeld(plate) on the server. A held car cannot be sold or scrapped until its owner has played that many minutes. Standing still does not count, a restart keeps the time left, and new plates do not lift it.

## 1.7.35 (2026-12-21)

Added
- VEHICLES.Lend(entity) and VEHICLES.IsLent(entity) on the server. A rental or a starter car is marked as borrowed, so another script can refuse to turn it into an owned car. The mark belongs to the entity: a fake plate does not remove it, and it goes away with the car.
- The server event fn_bridge/server/arenaChanged fires when a player enters or leaves an arena.
- ox_inventory: the game's weapon wheel is on while a player is in an arena, so ox_inventory does not take away the weapons of the match.

Fixed
- A player stayed marked as in an arena when the arena script stopped in the middle of a match. The mark now goes away with the script that set it.

## 1.7.34 (2026-12-21)

Added
- VEHICLES.SetOwner takes a holder that is not a character: any text with a colon, up to 50 characters, such as fn_repo:bank. Get, List, SetState, Remove and a later SetOwner back to a player accept the same text as the owner.

Fixed
- Qbox: giving a car to a bank or a business failed, because the owner column accepts only characters that exist. A car the bank seized stayed with the debtor. The car now has no character in player_vehicles and the holder is kept in the license column.
- QBCore: a seized car kept the debtor's license, so scripts that search by license still showed it to them.
- ox_core: a car could not be given to a holder at all. The holder is now kept in the car's data column.
- ESX on MySQL 8: storing a car, taking it out and impounding it failed, because the column name stored is a reserved word there.

## 1.7.33 (2026-12-21)

Added
- SOCIETY.Transfer takes a marker: one row of your own table that changes in the same database write as the money. Works with the built-in fn_society accounts. With another society resource the call returns nil and moves nothing.

Changed
- SOCIETY.Transfer between two built-in fn_society accounts is one database write, so a crash in the middle cannot lose the money.

## 1.7.32 (2026-12-21)

Added
- HELPER.SetSprint(id, multiplier) on the client. Every script sets its own run speed bonus and fn_bridge multiplies them, up to the game's limit of 1.49. Before, the last script to set the speed erased the others. A bonus goes away when its script stops.

## 1.7.31 (2026-12-20)

Fixed
- Qbox: SetJobOffline now returns only after qbx_core has saved the offline player. qbx_core writes the whole row from a separate thread, so a license or metadata change made right after SetJobOffline could be overwritten with the old data. The selftest "licenses round trip" failed now and then because of this.

## 1.7.30 (2026-12-20)

Added
- GAME.IsModelLoaded, GAME.IsAnimDictLoaded, GAME.GetBlips(sprite) and GAME.GetBlipCoords(blip). GetBlips lists every blip with that sprite, made by any script; where the platform cannot list blips it returns an empty list.
- GAME.ShakeCamera takes a fourth argument, instant. Pass false to let the shake fade out instead of stopping at once. Without it the shake stops at once, as before.
- GAME.Raycast takes a seventh argument, options, the probe's ignore options. Without it the probe uses 7, as before.
- GAME.SpawnVehicle takes scriptHost in its options, as GAME.SpawnPed does. Without it a networked vehicle is still made as a script host entity, as before.
- GAME.SetTimecycleStrength(strength) changes the strength of the active timecycle modifier without setting it again.
- GAME.LoadAnimDict with a timeout of 0 only requests the dictionary and returns at once, for scripts that load it ahead of time.

Changed
- On AmericasM, each resource registers one platform event handler per event name and fn_bridge calls the script handlers for that name in order, each in its own pcall, then raises the first error. The platform allows 128 handlers per resource and never frees one, so fn_phone, with more than that, stopped at start. Export events are no longer registered with the platform at all, because it has none. FiveM is unchanged.

Fixed
- On AmericasM, fn_bridge picks fn_inventory when it is installed, so setr fn_bridge:inventory fn_inventory is no longer needed. The platform loads fn_inventory after fn_bridge and reports it as missing until then, so detection fell back to the framework inventory and stash hooks failed. Now, when no inventory is found at start, fn_bridge switches to fn_inventory as soon as it starts and tells the other resources through the fn_bridge/onInventoryReady event. FiveM is unchanged.
- On AmericasM, export calls written as exports[res][fn](exports[res], ...) get the right arguments. The platform makes a new export table on every exports[res] and drops the first argument only when it is that same table, so the table reached the export as its first argument. fn_bridge's own inventory calls were hit by this, so ItemExists was always false and crafting recipes were turned off. FiveM is unchanged.
- On AmericasM, INTERVAL with a function call as the amount, such as INTERVAL IF(days > 0, days, ?) DAY, is rewritten whole. Before, only the function name was moved and SQLite refused the statement near iif.

## 1.7.29 (2026-12-19)

Added
- FN_BRIDGE.GAME: game actions without game natives (spawning peds, props and vehicles, clothing by slot, cameras, full-screen scaleforms, blips, waypoints, scenarios and animations, sounds, screen fades, controls, clock and more). Scripts that use it run on FiveM and AmericasM without changes. Peds, props, blips and cameras made through it are removed when the script that made them stops. API.md lists every function.
- setr fn_bridge:game picks the game provider. Leave it on auto.
- GAME.Map() names the map, so scripts can keep coordinates and models per map in their config.
- GAME.GetVehicleHealth(vehicle) on the server returns body and engine health. Where the game cannot read them it logs once and reports an undamaged vehicle.
- On AmericasM, import.lua rewrites MySQL-only SQL before it reaches the platform database: INTERVAL date maths, DATE_ADD and DATE_SUB, GREATEST and LEAST, FROM_UNIXTIME, TIMESTAMPDIFF, CURRENT_TIMESTAMP(3), FLOOR, DATE_FORMAT with a fixed format, the null-safe <=> comparison, DELETE with a joined alias and UPDATE with one JOIN. A SELECT with no table, such as SELECT NOW(), reads one row from a small fn_bridge_dual table, because the platform only runs statements that name a table. A table named players is kept as players_n, but text inside quotes is left alone. Checks on information_schema.tables and information_schema.columns ask the tables themselves: one name or an IN list, with or without backticks, a count, a 1, or table and column names for one or several tables. The database keeps no column details there, so IS_NULLABLE reads YES and COLUMN_DEFAULT, EXTRA and DATA_TYPE read NULL. Any error other than a missing table or column reaches the script, and checks the platform cannot answer (LIKE, indexes, no table name) go through unchanged. Queries are unchanged on FiveM.
- On AmericasM, GlobalState:set and GlobalState:get work, as on FiveM. The platform's GlobalState only had plain field reads and writes, so resources that called set, such as fn_fire and fn_maritime, stopped at start.

Changed
- Resources that list @fn_bridge/modules/game/gta5/client.lua first in client_scripts run FN_BRIDGE.GAME inside their own resource, so a call made every frame costs the same as the plain native. Each resource removes its own peds, props, blips and cameras when it stops.
- import.lua is now also a shared script of fn_bridge, because AmericasM only lets a resource import shared scripts of another resource. Inside fn_bridge itself the file does nothing.
- import.lua and callback.lua no longer call IsDuplicityVersion while they load, because AmericasM runs shared imports before it installs the FiveM globals. callback.lua tells the server from the client by TriggerClientEvent when IsDuplicityVersion is missing; on FiveM nothing changes.
- Plates, names and search text are trimmed with two plain gsub calls instead of the pattern ^%s*(.-)%s*$, which the AmericasM Lua sandbox refuses.
- A server callback that the platform refuses to register with ox_lib (AmericasM allows 64 per resource) no longer stops the resource. The resource's own client still reaches it through fn_bridge, and the server prints one warning.
- On AmericasM, import.lua lets pcall wait for database answers (the platform's pcall cannot), adds RemoveEventHandler, and lets server scripts read their own files through the new ReadFile export, because the platform has no LoadResourceFile in Lua. None of this runs on FiveM.
- The log module checks resource names with a pattern the AmericasM Lua sandbox accepts. The result is the same on FiveM.
- On AmericasM, scripts get fn_bridge as plain data and call its functions through one BridgeCall export. Before, every script that loaded the bridge took about 600 of the 16384 function references the platform allows fn_bridge, so from the 27th script on, GetBridge failed and the script stopped with a Wait() error at start. FiveM still passes the bridge itself.
- On AmericasM, the trim pattern ^%s*(.-)%s*$ in match and gsub(..., '%1') is answered by import.lua, because the platform's Lua sandbox refuses it and scripts such as fn_phone and fn_pausemenu used it while they load. Other patterns still go to the sandbox.
- On AmericasM, a CREATE TABLE whose columns come after the primary key, or carry MySQL's AFTER column, is put back in order before it reaches the database. The platform's schema import folds ALTER TABLE ADD COLUMN into CREATE TABLE that way, so install.sql of fn_bw, fn_crafting, fn_events and fn_inventory failed on a new database.
- On AmericasM, information_schema checks and table checks retry once the platform's database budget for one turn is used up, instead of giving up.
- On AmericasM, a bound parameter inside FLOOR is passed once for each place the rewritten statement uses it, so such statements no longer fail with more placeholders than parameters.
- On AmericasM, index checks through information_schema.STATISTICS report no index, and ALTER TABLE ... ADD INDEX becomes CREATE INDEX IF NOT EXISTS, so migrations that add an index no longer stop.
- On AmericasM, UPDATE and DELETE with ORDER BY or LIMIT pick their rows by rowid, because SQLite does not accept those clauses there.
- On AmericasM, ALTER TABLE with several ADD COLUMN is sent as one ALTER TABLE per column, because SQLite adds one column at a time. Migrations such as the one adding chem_purity and chem_yield to fn_crime batches no longer leave the columns out.
- On AmericasM, each resource registers one platform callback and fn_bridge routes server callbacks to their handlers by name, so resources with more than 64 callbacks no longer hit the platform limit. A client asking for a callback of another resource is sent to that resource by fn_bridge. FiveM is unchanged.
- On AmericasM, a statement whose last parameters are nil gets NULL in their place, as oxmysql does on FiveM. The platform dropped trailing nil values and refused the statement with "more '?' than the parameters given", so inserts with an empty optional column failed. FiveM is unchanged.
- On AmericasM, JSON_UNQUOTE(JSON_EXTRACT(...)) is sent as JSON_EXTRACT(...), and JSON_UNQUOTE(COALESCE(...)) over JSON_EXTRACT calls as the COALESCE alone, because SQLite has no JSON_UNQUOTE and its JSON_EXTRACT already returns strings without quotes. A JSON null now reads as NULL there, where MySQL gives the text null. FiveM is unchanged.
- On AmericasM, a duplicate column or key name error now reads Duplicate column name 'x' as on MySQL, so migrations that look for Duplicate skip a column that is already there. The platform text stays in the message. FiveM is unchanged.
- On AmericasM, a statement with more than 32 parameters, the platform limit, is sent with its values written into the SQL as quoted literals. Text is quoted the way the platform reads it, so quotes, backslashes and comment marks in a value stay plain text, and infinite or NaN numbers become NULL. A value with a NUL byte, or one that is not text, a number or a boolean, keeps the old behaviour. fn_ledger's economy window with many tracked events no longer fails. FiveM is unchanged.

Fixed
- On AmericasM, xpcall waits for database answers and Wait as pcall does, and its error handler still gets the error. Before, a script that waited inside xpcall stopped with an error.
- On AmericasM, a client asking for a server callback that no resource registered through fn_bridge goes to ox_lib, and each resource still registers its callbacks with ox_lib by name until the platform limit of 64.
- On AmericasM, ReadFile finds resources inside [category] folders. Before, it only looked next to fn_bridge, so files of resources in another category folder could not be read.
- On AmericasM, a SELECT with no table that ends with a semicolon or has WHERE, GROUP BY, HAVING, ORDER BY or LIMIT gets FROM fn_bridge_dual before those clauses.
- On AmericasM, ALTER TABLE with several ADD COLUMN splits only on commas outside quotes, so DEFAULT 'a, b' stays whole. When it runs again, columns that already exist are skipped and the missing ones are added; the duplicate column error still reaches the script, as on MySQL.
- On AmericasM, CREATE TABLE columns named like a key, such as unique_id, check_in or primary_owner, stay columns in their place, and a comma or parenthesis inside a quoted default no longer splits a column.
- On AmericasM, a script that starts more threads than the platform allows (64 per resource, counting pending SetTimeout) no longer stops at load. CreateThread and SetTimeout past the limit run the function on a shared bridge thread with the same Wait and await behaviour; other errors still reach the script. FiveM is unchanged.
- On AmericasM, LoadResourceFile returns files that are not UTF-8 text, such as images and fonts, byte for byte, and finds resources added after fn_bridge started.
- On AmericasM, CONVERT(value USING charset) becomes the value. Outside CREATE and ALTER, a value with COLLATE utf8mb4_..._ci and the value it is compared with are both lowered and stripped of common Latin accents in the query, so name checks such as IsNameTaken in the qb and esx adapters treat Łukasz Żak and łukasz żak, or Jürgen and JURGEN, as the same name. The platform database folds case only for ASCII and has no accent-insensitive collation. COLLATE utf8mb4_bin becomes COLLATE BINARY. A query that would grow past the platform's 16 KB statement limit this way compares ASCII letters without case instead.
- On AmericasM, SetRoutingBucketPopulationEnabled does nothing instead of logging an error on every start. The platform sets population for the whole server in server.toml [world], so a bucket cannot turn its population off there.
- On AmericasM, LoadResourceFile of a file that does not exist returns nil without calling the platform's LoadResourceFile, which only logs that it is not supported.

## 1.7.28 (2026-12-19)

Added
- FN_BRIDGE.INVENTORY.GetTrunkItems(plate) returns the items in a vehicle trunk, for a K9 search or a police check. It works on ox_inventory, qb-inventory and fn_inventory. ox_inventory and qb-inventory only see a trunk loaded since the restart, fn_inventory loads it when asked. A bad plate returns an empty list.
- Discord DM kinds coins_added, jail_sentence, ban_temp and ban_perm, sent every time with no daily limit. FN_BRIDGE.DISCORD.Notify also takes 'discord:<id>' as the target, for a player who was just banned and dropped.

Fixed
- FN_TARGET.RemoveGlobalVehicle on ox_target also takes a list of option names as strings, like RemoveGlobalPed. Before, such a list removed nothing.

## 1.7.27 (2026-12-15)

Added
- FN_BRIDGE.CHARACTERS.Bank(key, delta, reason) adds or takes bank money for a character who may be offline. It is the same code as the CharacterBank export: on Qbox an offline character's row is changed in one query that checks the balance, and a character who is logging in or out gets busy and nothing moves. Frameworks without offline support return false, 'offline' when the character is not in the city.

Fixed
- `fnb_selftest companion` no longer moves money on the first two characters in the database. It creates two test characters, runs the bank checks on them and deletes them at the end.

## 1.7.26 (2026-12-15)

Added
- Discord DM kinds for fn_bases: base_raid (at most once every 30 minutes) and base_upkeep (once a day). FiveBot needs templates for them before players see a message.
- Log channel crime (set fn_bridge:webhook_crime) for player bases, raids and other crime activity. Until now these logs were dropped.

Fixed
- ox_inventory: drops made through CustomDrop (fn_bases loot and bags) came out empty, because items were passed as name and count fields. Items now go in the order ox_inventory reads them.

## 1.7.25 (2026-12-13)

Fixed
- Companion refunds: a refund that threw an error stayed in paying and was never retried, and 50 rows that kept failing could hold back newer ones. Each refund now runs on its own and goes back to the queue when it fails, and the queue is read in id order. A refund left in paying by a restart is not paid again: it is logged once as companion.refund_unknown for a person to check.

## 1.7.19 to 1.7.24 in short

Changes since 1.7.18, the last public release. Details per version are below.

- Companion bridge, off by default. A signed HTTP endpoint lets a web dashboard read a character's money, business, market prices, auctions and org, and run economic actions while the player is offline. Setup is in docs/ENGLISH/companion.md.
- Companion bank transfers work offline on Qbox and between online players on other frameworks. The receiver is checked before the sender pays. If the sender's refund fails, it is retried every 5 minutes until it is paid.
- On Qbox, money for a character that is loading or saving is refused with busy. Logging in or out during an offline transfer can no longer duplicate money.
- New exports: CharacterBank (bank money by citizen id, online or offline), CompanionAction (scripts add their own companion actions) and DiscordNotify (a Discord DM through FiveBot, limited per kind).
- HUD.SetStatus can show a bar in steps from 0 to 10.
- Dispatch alerts from inside the fn_warzone lawless zone are dropped.

To update, import sql/install.sql again. It adds the fn_bridge_nonces and fn_companion_actions tables. Scripts that already use fn_bridge need no changes.

## 1.7.24 (2026-12-13)

Added
- HUD.SetStatus passes steps (0 to 10) on to fn_hud, so a bar can show levels.

Fixed
- Companion bank.transfer: when the receiver could not be paid and the sender's refund failed too, the money was gone and only a log line remained. The refund now waits in fn_companion_actions and is paid within 5 minutes, as soon as Qbox is not saving that character.

## 1.7.23 (2026-12-13)

Added
- FN_BRIDGE.DISCORD.Notify and the DiscordNotify export: send a player a Discord DM by server id or character id, online or offline. Kinds: loan_due, loan_overdue and business_idle. It goes through FiveBot's fivebot_bridge (a version with sendDM). Without it, nothing is sent and nothing breaks. One character gets each kind at most once a day, business_idle once every 3 days.

## 1.7.22 (2026-12-13)

Added
- CharacterBank export: adds or takes bank money for a character by citizen id, online or offline. It returns true, or false with input, busy, funds, offline or failed. On Qbox it uses the bridge's save guard, so a character that is loading or saving gets busy and nothing moves.
- Companion bridge: /v1/loans and a loans section in /v1/state, filled by fn_repo 1.1.0.

Fixed
- Companion logs (companion.transfer, companion.refund_failed and the flood warnings) show fn_bridge in the resource column. Before, they showed oxmysql.
- bank.transfer between online characters works on every framework fn_bridge supports. Before, it worked only on Qbox and ESX.

## 1.7.21 (2026-12-13)

Fixed
- Companion bridge on Qbox: money for a character that Qbox is loading or saving, or whose account sits in character selection, is refused with 423 `busy` instead of being written next to the cached copy. Before, logging in or out during an offline transfer could overwrite the new balance and duplicate money.
- bank.transfer checks the receiver before taking the sender's money. A failed refund is logged as companion.refund_failed on the economy channel.

## 1.7.20 (2026-12-13)

Added
- Companion bridge: a signed HTTP endpoint for a web dashboard to read a character's balances, business, market prices, auctions and org, and to run economic actions while the player is offline. Off by default; it needs fn_bridge:companion true and a secret of at least 32 characters. Setup, signing and endpoints are in docs/ENGLISH/companion.md.
- CompanionAction export: other scripts register actions with argument checks, a permission check and a handler. Each request id runs once and is stored in fn_companion_actions.
- bank.transfer action: bank money between characters, offline on Qbox, with a daily cap (fn_bridge:companion_transfer_daily) and an economy log.
- fnb_companion on, off and reload console command. Off turns every request into 503.
- fnb_selftest companion checks signatures, replays, the time window, the kill switch, rate limits, ownership and the transfer.
- New tables fn_bridge_nonces and fn_companion_actions in sql/install.sql.

## 1.7.19 (2026-12-12)

Added
- DISPATCH.Send drops alerts from inside the fn_warzone lawless zone, for every MDT and dispatch script.

## 1.7.18 (2026-12-12)

Added
- HELPER.CancelledHit(victim) tells APIAC that your script cancelled a weaponDamageEvent, so APIAC doesn't count the blocked hits as godmode. It does nothing when APIAC isn't running.
- INVENTORY.OnGive(cb) runs before a player hands an item to another player on fn_inventory. Return false from cb to block it. fn_jail uses it to stop items passing during a visit.

Fixed
- INTERACT.Is and IsCuffed ask fn_crime through its server export when it runs. Before, they read only the isHandcuffed state bag, which a cheater can clear on their own player, so a cuffed player could open the inventory.

## 1.7.17 (2026-12-12)

Fixed
- T finds keys inside grouped locale files, so T('ui.app') reads {"ui": {"app": "..."}}. Before, players saw the raw key in fn_exchange, fn_repo and fn_transport. Flat keys work as before and win over a group with the same name.

## 1.7.16 (2026-12-11)

Fixed
- fn_inventory: item images load from html/items, where fn_inventory keeps them. Before, scripts showed empty icons.

## 1.7.15 (2026-12-10)

Added
- COINS.Price, COINS.Charge and COINS.Refund let a script sell something for coins by SKU. The price stays in Config.Services of fn_itemshop, one charge per reference, and a refund works after the player left. A whole number works instead of a SKU on servers with another coin shop.

Fixed
- INVENTORY.DefineItems makes an item usable on QBCore when use is a table with a time and an animation, not only when it is true.

## 1.7.14 (2026-12-06)

Added
- COINS.Rank(player) gives the key and label of the player's CoinStore rank. Without a rank or without fn_itemshop it returns nil.
- CRIME has RealPlate, OrgOfPlate, RealDocument, IsFakeDoc, Seize and UnlockTablet, so fn_mdt reads fake plates, forged documents, gang cars, court seizures and gang tablets through fn_bridge. Without fn_crime they return nil or false.
- GOV.RecordIncome and GOV.RecordExpense write to the city ledger of fn_gov. Without it they return false. Another treasury script plugs in with FN_BRIDGE.Provide('gov', { RecordIncome, RecordExpense }).
- GOV passes the name of the calling script, so the fn_gov ledger shows who wrote the entry.

## 1.7.13 (2026-12-06)

Added
- CRIME.Heat(org, kind) adds heat to a criminal organisation for an event like bribe, and CRIME.Orgs() lists the organisations as name, label, tag and colour. Both go to fn_crime when it runs. Without it Heat returns false and Orgs returns nil, so fn_mdt can still record an exposed bribe.
- COINS.HasSubscription(player, sku) tells whether a player has an active CoinStore subscription. Without a coin shop it returns false.
- Another crime script plugs in with FN_BRIDGE.Provide('crime', { Heat = fn(org, kind), Orgs = fn() }).

## 1.7.12 (2026-12-06)

Added
- HUD.SetStatus(id, { value, icon, tone }) and HUD.ClearStatus(id) on the client show a small bar from your script next to hunger and thirst in fn_hud, for things like driver fatigue. value is 0 to 100, icon a Font Awesome name and tone normal, warn, danger or critical. Without fn_hud both return false. Bars come back when fn_hud restarts and go away when your script stops.

## 1.7.11 (2026-12-05)

Added
- COINS.RankPerk(player, perk) reads a perk of the player's CoinStore rank, such as character slots or extra weight. Without fn_itemshop it returns nil, so scripts keep their defaults.
- Server event fn_bridge:rankChanged fires with the playerId when that player's rank starts, changes or runs out, so scripts can apply perks without a relog.

## 1.7.10 (2026-12-05)

Added
- Server event fn_bridge:logged fires after every accepted log with channel, event, playerId, the cleaned data and the resource that sent it. It is local to the server, so clients cannot fire it. fn_quests counts quest goals from it.

## 1.7.9 (2026-12-01)

Added
- JAIL works with fn_jail and picks it before any other prison script, so sentences from fn_mdt land there with nothing to set.
- HOUSING works with fn_housing and picks it first: homes, keys, locks, homes for sale, starter apartments, spawning back inside, and Give for houses and starters, offline too.

Changed
- With fn_dmv running, a new character on QBCore and QBox starts without a driving licence and gets it by passing the test. Without fn_dmv nothing changes.

## 1.7.8 (2026-12-01)

Added
- Job and gang accounts now work on servers that have no society resource, like a plain Qbox. fn_bridge keeps the money in its own fn_society table. Import sql/install.sql again to create it, then restart fn_bridge. esx_addonaccount, qb-management, qb-banking and Renewed-Banking still win when they run.
- HELPER.SetFuel(vehicle, level) on the server sets a vehicle's fuel through the setFuel hook, or through the fuel state bag when there is no hook. fn_fuel provides the hook.

Fixed
- With no society resource and no fn_society table, the society warning now says to import sql/install.sql first.

## 1.7.7 (2026-11-29)

Fixed
- VEHICLES.SetOwner resets the co_owner, co_owner2 and co_owner3 columns when the vehicles table has them. Before, a co-owner (or a seller who made themselves co-owner) still had the car in their garage after the sale.

## 1.7.6 (2026-11-29)

Fixed
- VOICE.AddRadioCheck on pma-voice returned true for ranges wider than 50 channels, but it only checked whole channels there, so a player could still join 101.5. It now returns false and the calling script keeps its own check.
- HELPER.RegisterKey with the old argument order now also recognizes lower case keys like 'f5' and old command names that contain - or .
- The server sees cuffing and uncuffing itself, from qb and Qbox metadata and the cuff state bags, without waiting for the client to ask. fn_bridge:cuffChanged is information only, so check INTERACT.IsCuffed(playerId) before you allow anything.
- The client stopped checking cuffs every 500 ms. It now reacts to framework events, esx_policejob and the cuff state bags.
- When a menu resource stops, the radial entries it hid show up again.

## 1.7.5 (2026-11-29)

Added
- EMOTE.IsPlaying() and EMOTE.Cancel() on the client. They work with fn_emotes, rpemotes-reborn, rpemotes, scully_emotemenu and dpemotes forks that kept the rpemotes exports. Cancel returns true when it stopped an emote.

## 1.7.4 (2026-11-29)

Added
- HELPER.RegisterKey(name, description, defaultKey, onPress, onRelease) takes an optional function for when the key is released. HELPER.KeyLabel(name) returns the key the player bound, for hints like "Press X".
- HELPER.IsCuffed() on the client and INTERACT.IsCuffed(playerId) on the server. The event fn_bridge:cuffChanged fires on the client with (cuffed) and on the server with (playerId, cuffed).
- VOICE.AddRadioCheck(from, to, fn) on the server limits who can join a range of radio channels, for example police only. On pma-voice it also blocks joins through the voice script's own commands.
- RADIAL.Add({ id, icon, label, onSelect }) and RADIAL.Remove(id) on the client add entries to the radial menu of fn_hud, qb-radialmenu or ox_lib.
- PREFS.GetChar(key, default) and PREFS.SetChar(key, value) keep settings per script and per character. The client event fn_bridge:charPrefs(charId) fires when a character is picked.

Changed
- On pma-voice, radio channels can have two decimals, such as 101.5. VOICE.SetRadio, VOICE.GetRadio and fn_bridge:radioChannel pass them on. Other voice scripts stay on whole channels.

Fixed
- HELPER.RegisterKey gave the command a new random name on every restart, so GTA forgot the key the player had set. The name now stays the same. The old argument order still works, and players who had changed the key have to set it again once.
- INTERACT.IsCuffed did not exist on the server and always returned false, so scripts asking the server, like fn_inventory, never saw a cuffed player.

## 1.7.3 (2026-11-28)

Added
- WEATHER.SetWeather(name) and WEATHER.SetTime(hour, minute) on the server. They work with fn_weather, qb-weathersync and a weather hook with setWeather and setTime.
- fn_weather is detected as a weather system, ahead of Renewed-Weathersync and qb-weathersync.
- HELPER.Seatbelt reads the seatbelt from fn_world, so fn_hud shows its icon. A source that gives no answer is skipped, so fn_world with its seatbelt off does not hide the one from qbx_seatbelt.
- HELPER.RegisterCommand takes a function(playerId) as groups, for scripts with their own permission check.
- DOORS works with fn_doors, which is picked ahead of ox_doorlock and qb-doorlock.
- DEATH.Searched(playerId, byId) and the server event fn_bridge:searched(playerId, byId). It fires once the search in fn_inventory finishes or the robbed inventory opens, so a death script can shorten the timer after a search. A search stopped halfway doesn't count.

Fixed
- A callback registered through fn_bridge also answered on the ox_lib route without any limit, so a cheat could call it as often as it liked. Both routes now count toward one limit of 120 calls per second for each player.

## 1.7.2 (2026-11-28)

Added
- HELPER.BanPlayer can ban a player who is offline. Pass { license, identifiers, tokens, name } in place of the player id. The new banOffline hook takes these bans, and without it fn_bridge uses APIAC.
- Admin menus get four staff functions: STAFF.Unban, STAFF.Bans, STAFF.Inventory and STAFF.Exempt. Inventory reads the items of an offline character, and Exempt pauses anticheat checks for a player while an admin teleports or spectates them. Each one asks its own hook first, then APIAC.
- CHARACTERS.Find looks up an online or offline character by key or by the id set in fn_bridge:charid. CHARACTERS.List also returns that id as charId.
- CHARACTERS.Hide hides a character from the framework without deleting any data, so it can be restored later.
- APPEARANCE.LoadSkin and APPEARANCE.SaveSkin on the server read and write the saved look in playerskins or users.skin. Where the framework keeps no look, LoadSkin asks fn_appearance.

Changed
- APPEARANCE.Restore asks fn_appearance first when it runs.
- APPEARANCE.Creator also works with fn_appearance, and returns true only after the player saves the look.

## 1.7.1 (2026-11-27)

Added
- Seven new log channels: connections, deaths, inventory, vehicles, store, chat and leveling. Each has its own webhook convar, set fn_bridge:webhook_<channel>. With the convar empty, entries still go to fn_logs.
- LEVELING module on the server. LEVELING.Award(playerId, tier, reason) and LEVELING.Get(playerId) forward to fn_leveling when it runs, or to a leveling provider hook. Without either, Award returns 0 and Get returns nil, so a script can give EXP without depending on fn_leveling.

Changed
- fnb_selftest now shows the webhook state of all twelve log channels.

Fixed
- fn_bridge/server/onMoneyChange now fires when QBCore, Qbox or ESX set a balance outright, as an admin setmoney does. Until now only add and remove came through, so scripts that follow cash missed these changes. The event gets two more arguments: operation (add, remove or set) and, for a set, the new balance. A set sends delta 0.

## 1.7.0 (2026-11-27)

Added
- FRAMEWORK.GetNeeds() on the client returns hunger, thirst and stress from 0 to 100 on QBCore, Qbox, ESX with esx_status and ox_core, and {} on vRP and standalone. ox_core statuses are turned around, so 100 hunger means fed everywhere.
- fn_bridge/client/onNeedsChange fires with the new needs only when a value really changes.
- FRAMEWORK.GetGang() on the client returns the same table as on the server, or false. ESX reads the hiddenjob, ox_core, vRP and standalone return false.
- needs and gang hooks on the client, so a server with its own needs or gang script can answer both. The client gang hook gets the player's own server id, so one function(playerId) works on both sides.
- fn_bridge/client/refreshNeeds. A needs script fn_bridge doesn't know fires it after a change, and onNeedsChange sends the new values from the needs hook.
- fn_bridge/client/onVoiceChange fires with VOICE.Get() when the talk range changes on pma-voice or SaltyChat.
- HELPER.GetFuel(vehicle) on the server reads the fuel hook or the fuel state bag.
- FRAMEWORK.GetItemList() on the server returns the QBCore item list, and {} on other frameworks.

Fixed
- onNeedsChange now follows the needs hook. Framework events no longer send their own values over it.
- A partial hud:client:UpdateStress on QBCore and Qbox no longer leaves hunger and thirst empty, they come from the player metadata.
- ox_core GetNeeds on the server now counts 100 hunger and thirst as fed, like the client and every other framework, and AddNeeds adds food and drink instead of taking it.
- ESX GetGang on the client returns false without a users.hiddenjob column, the same as the server.

## 1.6.9 (2026-11-26)

Before you update
- Config.Bridge.banWebhook is gone. Put the URL in server.cfg as set fn_bridge:webhook_anticheat "..." and use set, not setr or sets, so players never see it.

Added
- LOG.Send(channel, event, playerId, data) and the Log export write structured logs to the economy, jobs, casino, admin and anticheat channels. fn_bridge adds the server id, license, character id, character name, position and calling resource, and drops wrong input with a single console warning. Long text is cut at a character boundary, so Polish letters and emoji never break in Discord or the database. SendLog cuts its title and description the same way.
- Each channel has its own server-only webhook convar, fn_bridge:webhook_<channel>. A value that isn't an http(s) URL is ignored with one warning. Discord messages queue per webhook, wait out 429 rate limits and drop the oldest entry with a warning when the queue fills up. Game code never waits on them.
- Logs are also stored in a new fn_logs table. Import sql/install.sql once, fn_bridge never creates it on its own. While the table is missing, fn_bridge warns once, keeps the rows and checks again with growing pauses. Rows go in batches of up to 100 every 5 seconds, plus a final write of everything buffered when fn_bridge stops. When the database connection drops, rows wait in memory and fn_bridge retries. A query oxmysql never answers counts as a dropped connection after 15 seconds. A batch the database refuses twice for another reason is dropped with one warning. Set fn_bridge:logs_db to false to turn this off.
- New ban hook and fn_bridge:ban convar. BanPlayer tries the hook first, then the resource:export you name, then APIAC when it is started, and kicks the player when there is no ban resource. The hook works with any anticheat, since you call its export with the arguments it expects. A hook that returns false hands the ban on, an export that returns false ends in a kick. Every ban is logged to the anticheat channel with the reason, details, identifiers, position and the script that asked for it, also when the player already left (route offline).
- fnb_selftest prints the ban route, which log channels have a webhook and whether fn_logs exists, and tells you to import sql/install.sql when it doesn't.

Changed
- SendLog sends through the same Discord queue, so existing calls keep working and now respect rate limits.

Fixed
- Server code no longer reads the character id, ESX character name, hidden job or ox_core user id from player state bags. A client can overwrite its own state bag, so logs, bans and character lists now use values fn_bridge keeps on the server.

## 1.6.8 (2026-11-22)

Added
- GetJob returns type 'mechanic' for mechanic jobs. QBCore and QBox jobs with type = 'mechanic' count on their own, other frameworks use the new fn_bridge:mechanic convar (mechanic, mechanik, bennys, lscustoms and a few more by default). fn_phone uses it so a mechanic on duty can drive a customer's car without setting off the alarm.

## 1.6.7 (2026-11-20)

Added
- PHONE.Has(playerId) tells whether a player carries a phone. With fn_phone it counts every phone model the server sells, so a chat command like /twt can check it instead of one item name.
- New radio hook on the server. A radio item script with its own HUD or access rules takes over SetRadio, so the fn_phone Radio app joins and leaves channels through it.
- The client event fn_bridge:radioChannel fires when the player's radio channel changes, whoever changed it. Works with pma-voice and SaltyChat.

Fixed
- On ESX, AddMoney and RemoveMoney check the balance after the call. A build that refuses the change without an error no longer counts as paid, so a phone transfer cannot go through while the sender keeps the money.

## 1.6.6 (2026-11-18)

Added
- KEYS.Has(playerId, vehicle, plate) tells whether a player holds keys to a car. It asks fn_garages and qbx_vehiclekeys and returns nil when no key script can answer. Servers with their own key items answer it with a KEYS.Has hook in fn_bridge_custom. The FutureRP preset now checks the kluczyki item by plate.

## 1.6.5 (2026-11-17)

Added
- GetJob returns type 'leo' for police jobs and 'ems' for medics. QBCore and Qbox take it from the job's type, other frameworks from the new fn_bridge:police and fn_bridge:ems convars, which already list common names like sheriff, bcso, usms and lsfd. Scripts use it to let every police job into police tools without listing each one in their config.

## 1.6.4 (2026-11-13)

Added
- CHARACTERS.Balance(key, account) reads the bank or cash balance of an offline character. CHARACTERS.Money still returns both added together.

## 1.6.3 (2026-11-10)

Added
- New setDuty hook, the pair of the duty hook. SetJobDuty asks it first, so a job core that keeps its own duty can also switch it. Return nil for jobs your core does not track and fn_bridge uses the framework duty.

## 1.6.2 (2026-11-07)

Before you update
- HOUSING.Give no longer calls GiveHouse in bcs_housing or TransferProperty in nolag_properties. Neither export has public documentation, so a house handover with those scripts needs the giveHome hook in Config.Bridge. nolag_properties still gives starter apartments, with AddStarterApartment and the character identifier.

Added
- A typo in fn_bridge:framework, inventory, target or society prints a message with the valid values at startup. fn_bridge detects that part on its own until you fix the line.
- A typo in fn_bridge:dispatch, phone, voice or weather prints a message when no resource has that name.
- fnb_selftest lists every known script that is running and says if fn_bridge uses it or which script it uses instead.

Changed
- An error inside a script adapter no longer stops the calling script. fn_bridge prints one warning per call and returns a safe value, like 0 for item counts and an empty list for items.

Fixed
- Mail to lb-phone goes to the player's email address. It used to go to the phone number, which lb-phone does not accept.
- vms_notifyv2 notifications use the time you pass. It was sent under the wrong field.
- is_ui and wasabi_notify show the message as the body with an empty title.
- cd_drawtextui hides with its own HideUI event.
- GetItemSlot on ak47_inventory reads the slot from the player's items. It called an export that ak47_inventory does not document.
- CanCarry on codem-inventory returns true without calling an export that does not exist. codem-inventory checks weight in AddItem.
- Engine percent in VEHICLES.Get and List reads a dead engine as 0. Failure scripts keep a broken engine at 100 health, which showed as 10%.
- DEATH.Revive falls back to the hook, the known revive scripts and the bridge revive when the registered death provider has no Revive.
- DEATH.SetFlag also sets the dead state bag, so ox_inventory stays closed while a player is down.
- Help text on QBCore no longer disappears when a script hides it and shows it again within a second.
- Help text on ESX stays on screen until HideHelpText. It uses esx_textui when that runs and the game's help text otherwise, and repeating the same text does nothing.
- RemoveItem returns false when the player has too few items. On ESX and core_inventory it returned true without taking anything.
- AddItem and RemoveItem refuse negative and invalid counts and round fractions down. A negative RemoveItem on qb-inventory added items.
- Players can't open another player's inventory through the qb-inventory and ps-inventory open events. Any client within 3 meters could do it.
- AddMoney and RemoveMoney refuse infinite amounts on every framework.
- An unknown account reads 0 and returns false on ox_core and vRP. It used to go to the bank.
- SetJob and RemoveJob with the identifier of an online player change the live player on ESX, QBCore and ox_core. The change used to reach only the database and was overwritten at the next save.
- SetJob with grade 0 on ox_core gives grade 1. It used to remove the job.
- SetJob and RemoveJob on vRP return false for an offline player. A server id of someone who left could hit another user.
- A command registered with an empty or invalid group list stays closed. It used to be open to everyone.
- Paying an esx_billing bill from an offline player returns false with offline and charges nothing. The buyer used to pay and the money vanished.
- Vehicle reads on ESX, QBCore and Qbox and license calls on ESX return an empty result when the table is missing. They used to throw an error.
- Character search on ox_core and vRP needs 2 characters after wildcards are removed. A search for %% returned the first 10 characters.
- Search through FN_BRIDGE.INTERACT works with fn_inventory and ps-inventory.
- Death checks count a player with 0 ping as online.
- The spoofed event report goes to the webhook once per player, with the reason cut to 64 characters.
- Character delete events are only registered on their own framework, and one player runs one check at a time.

## 1.6.1 (2026-11-06)

Added
- The fn_bridge:radioTalk convar names the push to talk command of a modified voice script. RadioTalk returns false when the voice script has no such command.
- The impounds hook lets a server's impound script list and release cars for other scripts.

Changed
- With screencapture on protocol nui above 300000 images_bps, the bridge uses screenshot-basic when it runs. Otherwise it warns once in the console and lowers photo quality.
- lib.callback calls with large arguments go one after another at a lower rate.

Fixed
- Screenshots upload in parts, one at a time, under the FXServer limit of 150 latent packets a second.
- On ESX, GetNeeds also reads esx_status:update, so forks that keep status elsewhere still report hunger and thirst.

## 1.6.0 (2026-10-29)

Added
- fnInventory support. When fn_inventory is on the server, INVENTORY uses it first, stashes and hooks included, and DefineItems adds script items to it right away.
- FRAMEWORK.GetUsable returns the use callback a script registered for an item, on every framework. An inventory calls it when a player uses that item.
- FRAMEWORK.AddNeeds changes hunger, thirst and stress on ESX, QBCore, Qbox and ox_core.
- PROGRESS module on the client. PROGRESS.Bar shows a progress bar from ox_lib, and a server's own progress script takes over every fivenuts bar with the progress hook.
- FRAMEWORK.InventoryLink tells whether the framework passes its own inventory calls to your inventory script. On ESX it checks Config.CustomInventory and, when it's off, gives the file and line to change.
- On vRP, FRAMEWORK.LinkInventory saves a small file into vrp/modules. After a restart, scripts that call vRP.giveInventoryItem, tryGetInventoryItem, getInventoryItemAmount and getInventory through Proxy reach your inventory script instead of vRP's own. It works on vRP builds that load modules/*, such as vRPex, and needs add_filesystem_permission fn_bridge write vrp in server.cfg. InventoryLink returns that line.
- The InventoryCall export runs AddItem, RemoveItem, GetItemCount and GetPlayerItems from INVENTORY for code that can't load the bridge.

Fixed
- On ESX, FRAMEWORK.GetPlayers threw an error when fn_bridge started before es_extended.
- On ESX, usable items registered before es_extended finished loading threw an error and never worked. They are now registered as soon as ESX is ready.

## 1.5.0 (2026-10-25)

Added
- WEATHER module on the server. WEATHER.Weather returns clear, rain, storm, snow or fog, WEATHER.Time returns the in-game hour, and WEATHER.OnWeather calls you when the weather changes. It reads Renewed-Weathersync and qb-weathersync. Another weather script plugs in with the weather hook, and setr fn_bridge:weather picks one or turns it off.
- DEATH.SetArena and DEATH.InArena mark a player as being in an event arena. A death in the arena fires fn_bridge/server/arenaDied instead of fn_bridge/server/playerDied and fn_bridge:deathChanged, so kill feeds, gang wars and EMS alerts ignore minigame deaths. A client that sets the flag on itself is reverted.
- VOICE.Ghost on the client. With pma-voice, a player out of a minigame then talks only to other players who are out. Other voice scripts plug in with a ghost function in the voice hook.
- INVENTORY.AddLoadout gives an ESX player a weapon back into the loadout when the server has no inventory script.

Fixed
- IsSupported('INVENTORY', 'SetMetadata') returned true on ESX without an inventory script, where item metadata does not exist. Scripts that asked first could lose data they stored on an item.

## 1.4.9 (2026-10-25)

Added
- KEYS.Name returns the key script running on the server, or false.
- With fn_garages started, KEYS.Give, KEYS.Remove and KEYS.SetLocked also go to its key system, so keys handed out by jobs, rentals and other scripts work with fnGarages locks.

## 1.4.8 (2026-10-24)

Fixed
- Callbacks sent while a script is still loading now wait for it. A script started by a loader, such as a license or escrow loader, registers its callbacks a few seconds after it starts. Players who called in those seconds were moved to plain ox_lib callbacks for the rest of their session, and servers that limit ox_lib callbacks dropped those calls, so apps hung on a spinner.
- A callback name that belongs to another resource is checked again after 30 seconds, so one miss no longer lasts the whole session.

## 1.4.7 (2026-10-24)

Added
- CHARACTERS.AwaitCreator waits until a clothing creator opened by another script is closed, for example the one a starter apartment opens. It returns true when a creator opened.

Fixed
- CHARACTERS.Spawn now waits for a new character to save their look on QBCore, Qbox and ox_core as well. It returns once qb-clothing or illenium-appearance closes, the same way it already waited for esx_skin. Before, it returned while the creator was still open, so whatever a script did after the spawn started too early.

## 1.4.6 (2026-10-24)

Added
- VEHICLES.Add and VEHICLES.Remove work on vRP. A car goes into vrp_user_vehicles, and Remove takes { model } to pick which car to take, because every car of a vRP character has the same plate.
- VEHICLES.Traits tells a script how the garage behaves: platePerVehicle is false and onePerModel is true on vRP.
- FRAMEWORK.Supports('salary') says whether the framework keeps a salary per job grade. That's true on ESX, QBCore and Qbox, and false on ox_core and vRP.

Fixed
- HOUSING.IsLocked returns false for an unlocked door. It returned nil, so scripts treated an unlocked home as a home without a lock and fn_phone hid the lock button.
- ox_core and vRP know the unemployed job. Players without a job were reported as unemployed, but GetJobs didn't list it, so scripts refused to set it. Setting it clears the active group on ox_core and the job group on vRP.
- VEHICLES.Available on vRP no longer returns the table name as a second value, which scripts read as a warning about the garage table.
- Callbacks over the limit of 120 a second get an empty answer at once, and the script shows its error. The server used to drop them without a reply, so the screen waiting for them hung for five minutes.

## 1.4.5 (2026-10-18)

Fixed
- MEDIA.Capture works with screenshot-basic. The bridge now takes the picture with its client export and sends it to the server as a latent event. requestClientScreenshot uploaded over plain http, which the https NUI blocks as Mixed Content, so photos were never saved.
- Cars whose impounded column is set count as impounded, so scripts can't take them out of the garage. impoundColumn in the garage settings names another column.

## 1.4.4 (2026-10-18)

Added
- COINS gives scripts one way to charge premium coins. It uses CoinStore (fn_itemshop) when it runs, and any other coin shop can plug in from fn_bridge_custom with FN_BRIDGE.Provide('coins', { Get, Remove, Add }). fnb_doctor shows which one is used.

Fixed
- Callbacks with more than 4 KB of arguments go to the server as latent events, and answers over 64 KB come back the same way. Before, a script that sent a lot through callbacks, like screen sharing in fn_phone, could get the player kicked with Reliable network event size overflow. This needs sv_enableNetEventReassembly, which is on by default.

## 1.4.3 (2026-10-18)

Changed
- INTERACT.IsCuffed and INTERACT.Is with cuff also read the IsHandcuffed, isCuffed and IsCuffed state bags, next to isHandcuffed, handcuffed and cuffed. Police scripts name this flag differently, and the bridge used to miss the capitalised ones.

## 1.4.2 (2026-10-17)

Fixed
- Muting a phone call on pma-voice uses the pma-voice mute. The bridge asked pma-voice for isPlayerMuted, which pma-voice does not have, so it forced the player's volume to zero every frame instead.
- Unmuting no longer turns the call down. It used to set the pma-voice call volume to a hundredth of what it was.
- A muted caller standing next to you sounds like a normal voice, without the phone filter.

## 1.4.1 (2026-10-16)

Before you update
- set fn_bridge:upload "fivemanage" does nothing now. Use a fivedock.dev token in fn_bridge:upload_token or run the fivedock agent.

Added
- KEYS.SetLocked locks or unlocks a car on the server and on the client that owns it, so a lock script running on that client no longer undoes it. A key script that keeps its own lock state replaces KEYS.SetLocked in fn_bridge_custom.

Changed
- MEDIA uploads, deletes and tickets go only to fivedock.dev. The fivemanage provider and the fn_bridge:upload convar are removed.

Fixed
- Phone calls on pma-voice are heard again. VOICE.SetCall called addPlayerToCall on the server, which pma-voice only has on the client, so nobody was put in the call channel. It uses setPlayerCall now, and speakerphone and mute work again with it.

## 1.4.0 (2026-10-15)

Added
- HOUSING.Give hands a home to a character, either a house you already created or a new starter apartment. It works with bcs_housing and nolag_properties, and HOUSING.Giver says up front which of these the running script can do. Any other housing script plugs in with a giveHome function in Config.Bridge. CoinStore 1.0.3 sells properties this way.
- MEDIA.Upload takes videos and voice recordings (data:video/ and data:audio/) as well as images.
- VOICE runs phone calls. The server side has SetCall, GetCall, MuteCall, CallMuted and RadioCount, the client side RadioEnabled and RadioTalk. It works with pma-voice, SaltyChat, YACA and mumble-voip. Another voice script plugs in with the voice hook, and setr fn_bridge:voice picks one when several run.
- HOUSING.List returns the other key holders of each home, and with { keys = true } also the homes a character only holds a key to. New functions IsLocked, SetLocked, ForSale, Starters, Resume and Prepare cover locks, homes for sale, starter apartments and spawning back inside, and the housing hook can be a table with all of them.
- PHONE.SetNumber changes a character's phone number in fn_phone, lb-phone, npwd or the framework field. Numbers, NumberTaken and CanSetNumber check before anything is charged. A phone that keeps numbers its own way plugs in with the phoneNumber hook.
- JAIL.GetOffline says whether a character who is not loaded is in jail. The jail hook takes an offline function for it.
- DOORS.Get finds a door by id or name, DEATH.Ambulances lists the ambulance scripts running, and HELPER.GetFuel reads a car's fuel on the client, with a fuel hook for other fuel scripts.
- The client event fn_bridge:characterSelect fires when the framework sends a player back to character select. The server event fn_bridge:characterLogout fires when a player leaves their character without leaving the server.
- APPEARANCE.Apply dresses any ped from saved illenium-appearance, fivem-appearance, qb-clothing or skinchanger data, and APPEARANCE.Creator opens the creator from the appearance hook. The appearance hook takes apply, creator and, on the server, skin for skins kept in another table. fn_multichar 1.3.1 uses them instead of its own Config.Appearance.
- CHARACTERS.Spawns returns extra spawn points from the new spawns hook, for a motel script for example.
- fnb_doctor shows the voice, phone number and fuel hooks and prints a block to paste for each. fnb_selftest checks HOUSING.Give guards, that dispatch skips the sender, call groups and mute, house locks, the sale list, phone number guards, offline jail and the new hooks.

Changed
- Notifications accept inform as well as info, and ox_lib gets inform. CoinStore 1.0.3 and fn_phone 1.1.10 send their notifications and [E] prompts through NOTIFY now.
- An inventory fn_bridge has no adapter for plugs in with INVENTORY hooks in fn_bridge_custom. CoinStore 1.0.3 drops its own Config.Inventory = 'custom'.
- DISPATCH.Send never hands an alert back to the script that sent it, and DISPATCH.Name takes a resource to leave out. fn_phone 1.1.10 sends 911 calls, SOS and crash alerts through the bridge, so they reach fn_mdt and the dispatch hook.
- APPEARANCE.Restore with esx_skin and skinchanger asks the server for the saved skin when esx_skin has none cached, and puts the freemode model back before loading it. A player who wore another ped model gets the character back.
- APPEARANCE.Restore with fivem-appearance on ESX reads the skin from esx_skin. Before, it waited on a callback that ESX servers don't register.

Fixed
- HOUSING reads qs-housing homes from its own tables. Before, it called an export qs-housing doesn't have, so the list was always empty. qs-housing also has no export for handing out a house, so HOUSING.Give no longer offers it.
- HOUSING lists bcs_housing homes by the character identifier. Before, the arguments were swapped and the list was empty.
- HOUSING.Give with nolag_properties transfers the house to the player. Before, it sent the wrong owner type and the transfer failed.
- INVENTORY.CanCarry asks codem-inventory, tgiann-inventory, origen_inventory and core_inventory. Before, it always said yes there.
- DISPATCH sends cd_dispatch alerts the way Codesign documents for the server side.
- HELPER.GetFuel reads ti_fuel and x-fuel, which name the export getFuel.
- Notifications through lation_ui use its info type.

Scripts that ask for 1.3.2 or older work with this version.

## 1.3.2 (2026-10-14)

Added
- INVENTORY.DefineItems takes an image file name per item. On QBCore a renamed item keeps the icon its script ships, for example an fnBook item called fnbook still shows laptop.png. Without it the image stays <name>.png as before.

No API changes for scripts that don't pass it. Scripts that ask for 1.3.1 or older work with this version.

## 1.3.1 (2026-10-14)

Added
- The console says when a newer fn_bridge is out. fn_bridge asks GitHub once on start, and without internet access it says nothing.
- A script that needs a newer fn_bridge than the one running no longer starts. The console says which script and which version it needs. A script can't stop itself once it has started, so before this it kept running half broken.
- The console lists fn_bridge files you changed, on every start. The release carries checksums.json and the next update replaces those files, so move the change to fn_bridge_custom, a convar or Config.Bridge first. Line endings don't count as a change. fnb_doctor shows the same list under files.

No API changes. Scripts that ask for 1.3.0 or older work with this version.

## 1.3.0 (2026-10-14)

Added
- setr fn_bridge:admins lists your staff groups for every FIVENUTS script at once, for example setr fn_bridge:admins "owner,management,admin". It defaults to admin,superadmin,god. Servers with their own group names (owner, headadmin and so on) no longer need an ACE line per script.
- FN_BRIDGE.HELPER.IsAdmin(playerId) on the server. It is true for the console, for players in one of those groups and for players with the fn_bridge.admin ACE. A script can pass its own list in Config.Bridge.admins.
- The /setup command and the staff counter use the same list.
- fnb_selftest checks IsAdmin.

## 1.2.2 (2026-10-13)

Added
- exports.fn_bridge:RestartSelf() on the server. A script calls it to restart itself: fn_bridge stops and starts the calling resource half a second later. A resource that runs ExecuteCommand('restart ...') on itself takes FXServer down and needs ACE for restart, stop and start. This export needs neither, and it only restarts the resource that called it, one restart at a time.
- fn_phone 1.1.6 uses it for the Restart button in Admin → Server Config.

Scripts that ask for 1.2.0 work with this version.

## 1.2.1 (2026-10-12)

Fixed
- The character dossier on ESX and ox_core no longer fails on MySQL 8, where stored is a reserved word. MariaDB was already fine.
- fn_bridge_groups and the standalone vehicle table use utf8mb4_unicode_ci, the collation oxmysql connects with, so joins with framework tables no longer throw Illegal mix of collations.

No API changes. Scripts that ask for 1.2.0 work with this version.

## 1.2.0 (2026-10-11)

Added
- FN_BRIDGE.HTTP and the fn_bridge:tunnel setting, for scripts that serve web pages on the game port (fnPhone Anywhere, the CoinStore web store and panel). With set fn_bridge:tunnel "on" in server.cfg, fivenuts scripts answer web requests only through a Cloudflare Tunnel or a proxy on the same machine. Requests sent straight to the game port get 403, and scripts see the visitor's real address, so rate limits hit the right person. When the tunnel runs on another machine, put its address instead of on.
- HTTP.Origin, HTTP.Tunnel and HTTP.Header for your own SetHttpHandler code.
- docs/ENGLISH/PROTECTION.md: how to set up the tunnel, and what protects the game port.
- The startup banner shows web direct or web tunnel only, and fnb_selftest checks the new functions.

fn_phone 1.1.6 and CoinStore 1.0.2 need this version.

## 1.1.0 (2026-10-11)

Added
- callback.lua. Add '@fn_bridge/callback.lua' right after '@ox_lib/init.lua' in your shared_scripts and keep using lib.callback as before. Calls from your client to your own server are sent together, one event per frame, so servers with an ox_lib that limits callbacks per player stop dropping them. Details in docs/ENGLISH/DEVELOPERS.md.

No config changes needed.

## 1.0.1 (2026-10-10)

Added
- FN_BRIDGE.PHONE. Scripts can send notifications, mail and texts to whatever phone the server runs (fn_phone, lb-phone, npwd or qb-phone). setr fn_bridge:phone picks one, or turns it off with none. Details in docs/ENGLISH/API.md.

No config changes needed.

## 1.0.0 (2026-10-08)

- First release under the fivenuts name. Runs on ESX, QBCore, Qbox, ox_core, vRP or with no framework at all. Needs ox_lib and oxmysql.
