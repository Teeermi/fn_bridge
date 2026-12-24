# Installing fn_bridge

Takes about five minutes. Most servers don't need to change a single setting.

## 1. Requirements

- `oxmysql`
- `ox_lib`
- One framework: **ESX Legacy 1.9+** (`es_extended`), **QBCore** (`qb-core`), **QBox** (`qbx_core`), **ox_core** or **vRP** (`vrp`). With none of them running, fn_bridge runs in standalone mode: players are known by their license and money features are off.

Older ESX versions won't work.

## 2. Add it to your server

Download the newest release from https://github.com/Teeermi/fn_bridge/releases/latest and put the `fn_bridge` folder in your resources. Don't rename it, our scripts look for it by name.

Import `sql/install.sql` from the `fn_bridge` folder into your server's database (HeidiSQL, phpMyAdmin or `mysql < sql/install.sql`). It creates the `fn_logs` table for logs, the `fn_society` table for job and gang money on servers without a society resource, and the `fn_vehicle_holds` table for cars that cannot be sold yet. Running it twice is safe.

fn_bridge has no config file. To update, replace the whole folder and move `photos` over from the old one if you have it: nothing else you set lives in it.

## 3. Start order

fn_bridge looks at what's already running when it starts, so it has to come **after** your framework, inventory and target, and **before** any FIVENUTS script:

```cfg
ensure oxmysql
ensure ox_lib

ensure es_extended        # or qb-core, or qbx_core
ensure ox_inventory       # your inventory
ensure ox_target          # your target

ensure fn_bridge

ensure fn_phone          # FIVENUTS scripts go after the bridge
```

## 4. Check it worked

When it's ready, fn_bridge prints what it found:

```
FIVENUTS.DEV  fn_bridge 1.0.0
----------------------------------------
  framework   esx
  inventory   ox_inventory
  notify      okok
  help text   framework
```

If something there isn't what you expected, that's usually the cause of any problem. The F8 console shows the same block, plus your target resource.

Need more detail? Type `fnb_doctor` in the server console. It shows what fn_bridge picked for each part and why, the hooks you added, your framework's player object and table columns, running resources it has no adapter for, and an anticheat include your resources have but ours don't. It ends with the `fn_bridge_custom` blocks for whatever is missing, ready to paste.

`setr fn_bridge:debug true` in `server.cfg` logs each choice as it's made. Remove it afterwards, it's noisy.

## 5. Settings

fn_bridge detects everything on its own. Settings live in two places, and neither is inside fn_bridge, so updates never touch them.

### Server-wide: `server.cfg`

Only add a line if the banner picked the wrong resource. Use `setr`, the client needs the value too.

```cfg
setr fn_bridge:framework "qbx"
setr fn_bridge:inventory "ox_inventory"
```

| Convar | Default | What it does |
| --- | --- | --- |
| `fn_bridge:framework` | `auto` | Force `esx`, `qb`, `qbx`, `ox`, `vrp` or `standalone` |
| `fn_bridge:inventory` | `auto` | Force an inventory, or `none` to use your framework's own |
| `fn_bridge:target` | `auto` | `ox_target` or `qb-target` |
| `fn_bridge:society` | `auto` | Which resource holds job money. With none installed, fn_bridge keeps it in the `fn_society` table |
| `fn_bridge:notify` | `auto` | Which resource shows notifications |
| `fn_bridge:helptext` | `auto` | Which resource shows help text |
| `fn_bridge:charid` | identifier | The short character id, see below |
| `fn_bridge:setup` | `setup` | Name of the staff coordinate command, `off` removes it |
| `fn_bridge:postal` | `nearest-postal` | Resource with your postal codes map |
| `fn_bridge:dispatch` | `auto` | Which resource gets emergency alerts, `none` turns them off |
| `fn_bridge:phone` | `auto` | Which phone gets notifications, mail and texts from scripts and keeps the numbers scripts change, `none` turns them off |
| `fn_bridge:voice` | `auto` | Which voice script carries phone calls and the radio: `pma-voice`, `saltychat`, `yaca-voice`, `mumble-voip`, or `none` |
| `fn_bridge:radioTalk` | from `fn_bridge:voice` | Push to talk command of a modified voice script, without the `+`. Set it when your pma-voice renamed `+radiotalk` |
| `fn_bridge:weather` | `auto` | Which weather script the WEATHER module reads: `Renewed-Weathersync`, `qb-weathersync`, or `none` |
| `fn_bridge:admins` | `admin,superadmin,god` | Your staff groups, see [Admins](#admins) |
| `fn_bridge:police` | `police,sheriff,lspd,bcso,usms,...` | Jobs scripts treat as police, for example who can open a police lookup. QBCore and QBox jobs with `type = 'leo'` count without being listed. `none` leaves only those |
| `fn_bridge:ems` | `ambulance,ems,lsfd,...` | Same for medics. QBCore and QBox jobs with `type = 'ems'` count on their own |
| `fn_bridge:mechanic` | `mechanic,mechanik,bennys,lscustoms,...` | Same for mechanics, for example who can drive a customer's car without setting off the fn_phone car alarm. QBCore and QBox jobs with `type = 'mechanic'` count on their own |
| `fn_bridge:photos` | from `web_baseUrl` | https address of the photos, see [Photos](#photos) |
| `fn_bridge:debug` | `false` | Shows what was detected and draws target zones |
| `fn_bridge:tunnel` | `off` | `on` when web pages of fivenuts scripts go through a Cloudflare Tunnel or a proxy on this machine, see [PROTECTION.md](PROTECTION.md) |

ox_lib is never picked automatically for notifications or text UI, because it's always running and nothing else would ever get chosen. Set it by hand if you want it:

```cfg
setr fn_bridge:notify "ox"
setr fn_bridge:helptext "ox"
```

### Admins

Every FIVENUTS script asks fn_bridge who is an admin. List the groups your staff have in your framework (`xPlayer.group` on ESX, the permission on QBCore and QBox, the group on ox_core and vRP):

```cfg
setr fn_bridge:admins "owner,management,headadmin,admin"
```

A player with the `fn_bridge.admin` ACE is an admin too, which helps when your staff ranks live in an admin menu instead of the framework: `add_ace group.moderator fn_bridge.admin allow`. Each script also keeps its own ACE (for example `fn_phone.admin`) for when you want someone to manage only that one script. Players get admin rights the next time they join. Framework groups only count once the player has a character loaded, so on the character select screen use the ACE.

### Photo uploads

Scripts with photos (fn_multichar, fn_pausemenu) take the screenshot on the server and upload it from there, so no token or webhook ever reaches a player. They need `screenshot-basic` or `screencapture` running, and a place to store the files: [fivedock.dev](https://fivedock.dev). Either run the `fivedock` agent resource, which uploads with your server's own fivedock connection and needs nothing else, or put a fivedock API token in `server.cfg` once and every script uses it:

If you use `screencapture` with `protocol 'nui'`, keep `images_bps` at 300000 or lower in its `fxmanifest.lua`. FXServer disconnects a player who sends more than 150 latent packets a second ("latent event packet overflow"), and each packet is about 2 KB. Above that value fn_bridge switches to `screenshot-basic` if it is running. Otherwise it prints one warning and caps photo quality at 0.5.

```cfg
set fn_bridge:upload_token "your-fivedock-token"
```

Use `set`, never `setr`: `setr` sends the value to every player. A token in a script's own server config wins over this one. With a token, deleting a photo in a script also deletes the file on fivedock.

**If you run more than one** supported resource of the same kind, the first one in the [supported list](readme.md) wins. For frameworks, QBox is checked before QBCore, since QBox servers often keep a qb-core compatibility resource around.

### Photos

Scripts show photos of cars, weapons, weapon skins and clothes. Cars from the game have pictures on docs.fivem.net, everything else needs yours. Put them in `fn_bridge/photos` as webp with names in lower case, then restart fn_bridge:

```
fn_bridge/photos/vehicles/sultan.webp            car, 960x540
fn_bridge/photos/vehicles/sultan/00.webp         a turn of 24 frames, 00 to 23, 640x360
fn_bridge/photos/weapons/weapon_pistol.webp      weapon, 640x320
fn_bridge/photos/skins/<skin>.webp               weapon skin, 640x320
fn_bridge/photos/clothes/m/jbib/base/15_0.webp   clothes, 320x320
```

Players download a photo only when a screen shows it, so joining takes no longer. The game loads pictures only from an https address. If your server has a `web_baseUrl` (the `.users.cfx.re` address that Cfx gives every server), the bridge uses it and there is nothing to set. For your own domain or hosting:

```cfg
setr fn_bridge:photos "https://play.example.com/fn_bridge/photos"
```

- An address that ends with `/fn_bridge/photos` is this server behind your own proxy.
- Any other address is a hosting with a copy of the folder. Copy it with `index.json`, which the bridge keeps up to date, and copy it again after adding photos.

Without an address scripts show what they showed before, and the console says so when there are photos on the disk.

### Logs and bans

Scripts send their logs through fn_bridge to twelve channels:

| Channel | What goes there |
| --- | --- |
| `economy` | money moving between players, shops and accounts |
| `jobs` | finished and cancelled job orders, payouts |
| `casino` | stakes, results and session totals |
| `admin` | admin actions |
| `anticheat` | bans, honeypot hits and rejected suspicious requests |
| `connections` | joins and drops, with identifiers |
| `deaths` | kills and downed players |
| `inventory` | item transfers, drops and stashes |
| `vehicles` | vehicle purchases, transfers and impounds |
| `store` | the premium store: coins and deliveries |
| `chat` | chat messages and roleplay commands |
| `leveling` | experience and level changes |
| `crime` | player bases, raids and other crime activity |

Give each channel its own Discord webhook in `server.cfg`, and leave out the ones you don't want on Discord:

```cfg
set fn_bridge:webhook_economy "https://discord.com/api/webhooks/..."
set fn_bridge:webhook_jobs ""
set fn_bridge:webhook_casino ""
set fn_bridge:webhook_admin ""
set fn_bridge:webhook_anticheat "https://discord.com/api/webhooks/..."
set fn_bridge:webhook_connections ""
set fn_bridge:webhook_deaths ""
set fn_bridge:webhook_inventory ""
set fn_bridge:webhook_vehicles ""
set fn_bridge:webhook_store ""
set fn_bridge:webhook_chat ""
set fn_bridge:webhook_leveling ""
set fn_bridge:webhook_crime ""
```

Use `set` for these, never `setr` or `sets`. `setr` sends the URL to every player and `sets` shows it in the server list, and anyone who has the URL can post in your channel. A channel with an empty or missing convar sends nothing to Discord, but its logs still go to `fn_logs`. Webhooks in a script's own `config/server.lua` keep working as before.

Every log also becomes a row in the `fn_logs` table. Import `sql/install.sql` from fn_bridge into your database once; fn_bridge never creates tables while the server runs. Until the table exists, fn_bridge prints one warning, keeps the rows in memory and checks again with longer and longer pauses, so importing the file later is enough. `set fn_bridge:logs_db "false"` stops the database writes. `set fn_bridge:logs_days "90"` deletes rows older than 90 days, 5000 at a time with a pause between batches, so the table stops growing. Without it every row stays. Keep at least 30 days if you run fn_quests, because its leaderboards count the last 30 days from this table. `set fn_bridge:keep_days "fn_phone_messages=180,fn_phone_drive_log=60"` does the same for any other table you name, as long as it has an auto-increment `id` and a column `at`, `sent` or `created_at`. Rows deleted this way don't come back, so never list a table with money, purchases or punishments. A webhook value that isn't an `http://` or `https://` URL turns that channel's Discord messages off with one warning. Discord messages go out in the background, about one a second per webhook, and fn_bridge waits as long as Discord asks when it hits a rate limit. Database rows are written every 5 seconds in batches of up to 100. If the database connection drops, the rows wait in memory and fn_bridge tries again. oxmysql doesn't always report a refused connection, so a query with no answer after 15 seconds is treated the same way. A batch the database refuses twice for any other reason is dropped with one warning. Game code never waits on either.

`FN_BRIDGE.HELPER.BanPlayer` picks who bans the player in this order: `ban` hook > `fn_bridge:ban` > APIAC > kick.

1. The `ban` hook, if you set one in `fn_bridge_custom`. This is the way to use any anticheat, see below.
2. `fn_bridge:ban` set to `resource:export`. fn_bridge calls that export with `playerId, reason, details`, so it only fits an anticheat whose export takes the player id first and the reason second. For any other argument order, use the hook.
3. APIAC, found on its own when it is started (the default `auto`). Set `fn_bridge:ban` to `drop` to skip it.
4. With none of these, the player is kicked with a short message in the server's language. A kick is not a ban, so they can join again.

```cfg
set fn_bridge:ban "my_bans:BanPlayer"
```

Every ban also goes to the `anticheat` channel, whichever way it was handled. The entry holds the reason, the details, the player's identifiers and position, and the script that asked for the ban. A ban for a player who already left is still logged, with route `offline` and the identity fn_bridge saw when they dropped. `fnb_selftest` prints the active ban route (the hook too), which channels have a webhook and whether `fn_logs` exists, with the fix when it doesn't.

### Using your own anticheat

fn_bridge finds only APIAC by itself. For any other anticheat, provide the `ban` hook in `fn_bridge_custom` and call your anticheat's ban export there, with the arguments in the order it expects:

```lua
-- server.lua
exports.fn_bridge:Provide('ban', function(playerId, reason, details, duration)
    exports['my_anticheat']:BanPlayer(playerId, reason, json.encode(details), duration or 0)
    return true
end)
```

Return anything but `nil` or `false` once the player is banned. Returning `nil` or `false`, or an error inside the hook, hands the ban on to the next route. A `fn_bridge:ban` export that returns `false` or errors gets the player kicked.

Bans of offline players (an admin bans by SSN or license) go to a separate `banOffline` hook. It gets `{ license, identifiers, tokens, name }` in place of the player id. Without it, fn_bridge uses APIAC when it runs, and otherwise only logs the ban:

```lua
exports.fn_bridge:Provide('banOffline', function(entry, reason, details, duration)
    return exports['my_anticheat']:BanIdentifiers(entry.license, entry.identifiers, reason, duration or 0)
end)
```

Lifting and reading bans go through the `unban` hook (a ban id or `{ identifiers, tokens }`, then who lifted it) and the `bans` hook (`identifiers, tokens`, returns the ban or `false`). The `exempt` hook gets `playerId` and `true`, `false` or seconds, and turns anticheat checks off while an admin menu moves that player. Return `nil` from any of them to hand the call on to APIAC.

### Per script: `Config.Bridge`

Everything else is set per script, in that script's own config, as `Config.Bridge`. Two scripts can differ, and a script update keeps your values like any other setting of that script.

```lua
Config.Bridge = {
    language = 'pl',
    garage = {
        esx = { parkedColumn = 'stored', stored = 1, garageColumn = 'parking' },
        qb = { parkedColumn = 'state', state = 1, garageColumn = 'garage', garage = 'pillboxgarage' },
    },
    dirtyMoney = {
        qb = { item = 'markedbills', worth = 'worth' },
        ox = { item = 'black_money' },
        vrp = { item = 'dinheirosujo' },
    },
}
```

| Key | Default | What it does |
| --- | --- | --- |
| `language` | `ox:locale`, else `en` | Language of the script's `locales/*.json` |
| `garage` | stock garages | Which column means parked (`parkedColumn`, its value when parked, `parkedOut` for its value when out), the garage column, the column that marks an impounded car (`impoundColumn`, `impounded` when the table has it), and extra columns to fill when the script adds a car |
| `dirtyMoney` | `markedbills`, `black_money`, `dinheirosujo` | The item used as black money where the framework has no black money account |
| `admins` | `fn_bridge:admins` | Staff groups for this script only, as a list: `{ 'owner', 'cardev' }` |
| `notify`, `showHelp`, `hideHelp`, `chat`, `revive`, ... | not set | Your own functions for this script only, see `fn_bridge_custom` below |

Leave out what you don't change. fn_bridge reads `Config.Bridge` on its own when the script starts.

### Job counter

fn_bridge counts online players per job, and every FIVENUTS script reads the same number. `police` and `ambulance` always show up, even at `0`. Staff (`admin`, `superadmin`) are counted under `admin`.

### Character id

`setr fn_bridge:charid` picks the short id FIVENUTS scripts show and search by, such as an MDT's citizen ID. Name a column on your players table (`users` on ESX, `players` on QBCore and QBox), or a field inside a JSON column as `column.key`, for example `setr fn_bridge:charid "charinfo.stateid"`.

The value has to be unique per character. fn_bridge checks this once at start. If the column is missing, the setting is malformed, or two characters share a value, it prints a warning and falls back to the player identifier. Player data is always stored under the identifier, so changing this setting never loses anything.

### /setup coordinate tool

A staff command for grabbing coordinates without guessing. Type `/setup` (staff only), aim at a spot and press `E` to copy it.

| Key | Does |
| --- | --- |
| `G` | Switch between point, ped and prop |
| Scroll | Rotate (hold Shift for bigger steps) |
| `E` | Copy to clipboard |
| Backspace | Close |

You get `vector3(...)` for a point, or `vector4(...)` with heading for a ped or prop. Paste it straight into a config. Another resource already uses `/setup`? Rename it with `setr fn_bridge:setup "coords"`, or remove it with `"off"`.

### Using your own resources: `fn_bridge_custom`

Your notifications, ambulance, dispatch or garage aren't on the list? Plug them in once, for every FIVENUTS script, in `fn_bridge_custom`. It's a small resource that belongs to you: fn_bridge updates never touch it.

1. Copy the `fn_bridge_custom` folder out of `fn_bridge` into your resources.
2. Add `ensure fn_bridge_custom` right after `ensure fn_bridge`.
3. Add the hooks you need to its `server.lua` (server side) and `client.lua` (client side), like this:

```lua
-- client.lua
exports.fn_bridge:Provide('notify', function(message, kind, time)
    exports['my_notify']:Send(message, kind, time)
end)

-- server.lua
exports.fn_bridge:Provide('revive', function(playerId)
    TriggerClientEvent('my_ambulance:revive', playerId)
end)
```

| Hook | Side | Takes | Replaces |
| --- | --- | --- | --- |
| `notify` | client | `message, kind, time` | Notifications. `kind` is `"info"`, `"success"` or `"error"` |
| `showHelp`, `hideHelp` | client | `message, position, options` / nothing | Help text in the corner |
| `progress` | client | a function `options` returning `true` when finished, or a table `{ Bar, Cancel, IsActive }` | Progress bars. `options` has the ox_lib fields (`duration`, `label`, `canCancel`, `disable`, `anim`, `prop`) |
| `seatbelt` | client | nothing, returns `true` when buckled | Seatbelt state |
| `revive` | server | `playerId` | Reviving a player |
| `name` | server | `playerId`, returns a string | Character name |
| `job` | server | `playerId`, returns a job table | The player's job |
| `phone` | server | `playerId`, returns a string | Phone number |
| `dispatch` | server | `playerId, alert` | Police and EMS alerts |
| `housing` | server | a function `identifier, playerId` returning homes, or a table `{ list, isLocked, setLocked, forSale, starters, resume, prepare }` | Homes a character owns or has keys to, their locks, homes for sale, starter apartments, spawning back inside. See [API.md](API.md#fn_bridgehousing-server) |
| `giveHome` | server | `playerId, home, identifier`, returns `true` or `false, reason` | Handing a home to a character. `home` is `{ house = id }` or `{ starter = id }`, and the player is online |
| `chat` | server | `playerId, author, message, color` | Chat messages from scripts |
| `garage` | server | a table, not a function | Garage columns, see `Config.Bridge` above |
| `dirtyMoney` | server | a table, not a function | Black money item |
| `gang` | both | `playerId` (on the client your own server id, so one function works on both sides), returns a gang table | The player's gang (organisation) |
| `duty` | server | `playerId`, returns a boolean | On or off duty, for a job core that counts it |
| `setDuty` | server | `playerId, on`, returns `true` when the change worked | Going on or off duty from a script, for a job core that counts it. Return `nil` for jobs your core doesn't track |
| `multijob` | server | `{ list, set, add }` | Several jobs per character |
| `insurance` | server | `identifier`, returns `{ active, plan, expires }` | Health insurance |
| `jail` | server | `{ send, release, get, offline }` | Your prison script. `offline(identifier)` returns minutes left for a character on the select screen |
| `communityService` | server | `playerId, actions, opts` | Community service |
| `impound` | server | `plate, opts, vehicle` | Impounding a car in your garage script |
| `impounds` | server | `{ list, release }`. `list(playerId)` returns rows `{ plate, model, price, reason, depot, depotLabel }`, `release(playerId, plate, depot)` charges the player and returns `true`, or `false` and `'not_enough_money'` | Cars held by your police or impound script, shown in the phone's Garage |
| `gangAccount` | server | `gang`, returns the account name and `true` for dirty money | Where gang money is kept |
| `societyAccount` | server | `job`, returns the account name | A company account with a name of its own |
| `doors` | server | `{ list, isLocked, setLocked, allow }` | Your door lock script |
| `interact` | both | server `{ cuff, escort, bag, ..., is }`, client `{ isCuffed }` | Cuffs, escort and the like in your police or crime script |
| `appearance` | both | client `{ set, restore, apply, creator }`, server `{ skin }` | Wearing an outfit and taking it off, dressing a preview ped from saved data, opening the creator for a new character, reading a skin your clothing script keeps in its own table. See [API.md](API.md#appearance) |
| `spawns` | server | `playerId, identifier, isNew`, returns a list of points and `exclusive` | Extra spawn points on the character select, for a motel script for example |
| `voice` | both | server `{ call, radio, getRadio, radioCount, mute, mumble }`, client `{ radioEnabled, radioTalk, ghost }` | Phone calls and the radio in your voice script. `ghost(on)` lets players who are out of a minigame talk only to each other |
| `radio` | server | `fn(playerId, channel)` returning `true`, `false` or `nil` | Your radio item script joins and leaves channels for fn_bridge, so the phone Radio app shows up in its HUD and follows its access rules. `nil` hands the change to the voice script |
| `ban` | server | `fn(playerId, reason, details, duration)`, returns anything but `nil` or `false` once it has banned the player | Your ban script. `nil` or `false` hands the ban on to `fn_bridge:ban` |
| `weather` | server | a function returning the weather name, or `{ weather, time }` | Your weather script. Return a GTA weather name (`RAIN`, `THUNDER`) or `clear`, `rain`, `storm`, `snow`, `fog`; `time` returns the hour 0 to 23 |
| `phoneNumber` | server | `{ get, taken, set, check, relog }` | Changing a character's phone number in a phone that keeps its own numbers |
| `fuel` | both | `vehicle`, returns 0 to 100 | Fuel level. On the server fn_bridge reads it for parking and garages, so return a number there too or `nil` to use the `fuel` state bag |
| `needs` | client | nothing, returns `{ hunger, thirst, stress }` 0 to 100 | Hunger, thirst and stress for a needs script fn_bridge doesn't know. Put it in `fn_bridge_custom`, then every script and `onNeedsChange` use it. When your values change, run `TriggerEvent('fn_bridge/client/refreshNeeds')` on the client and fn_bridge sends the new values to every HUD |
| `FRAMEWORK.AddMoney`, `INVENTORY.AddItem`, ... | both | same as in [API.md](API.md) | That one function, completely. Any function of any namespace, by its full name |

A reader (`name`, `job`, `phone`, `gang`, `needs`, `duty`) or `setDuty` that returns `nil` falls back to what fn_bridge finds on its own. A full name like `FRAMEWORK.AddMoney` doesn't fall back, it replaces the function, so a server whose core was rewritten can still run every FIVENUTS script without touching fn_bridge. Stopping `fn_bridge_custom` removes its hooks.

**One script needs something different?** The same keys work in that script's `Config.Bridge`, and they win over `fn_bridge_custom` for that script only. Client functions there only work from a config file the script also loads on the client (`shared_scripts` or `client_scripts`).

An inventory fn_bridge has no adapter for goes in the same way, with full names: `INVENTORY.AddItem`, `INVENTORY.RemoveItem`, `INVENTORY.GetItemCount`, `INVENTORY.CanCarry` and `INVENTORY.ItemExists` on the server cover what the scripts need to give and take items. Arguments and results are in [API.md](API.md#fn_bridgeinventory).

## 6. Good to know

- **Some data is read straight from your database:** `users`, `jobs`, `job_grades`, `owned_vehicles` and `user_licenses` on ESX, `players`, `player_vehicles` and `player_groups` on QBCore and QBox, `characters`, `character_groups`, `character_licenses` and `vehicles` on ox_core, and `vrp_user_identities` and `vrp_user_vehicles` on vRP. Renamed columns will break those features. Garages that add `in_garage`, `garage_id` and `impound` (jg-advancedgarages, cd_garage) are read without any setting.
- **In standalone mode** fn_bridge keeps cars in its own `fn_vehicles` table, created the first time a script adds one.
- **On ESX, fn_bridge adds one index** (`fn_bridge_job` on `users.job`) the first time it starts, if `job` has none yet. It speeds up job rosters and changes no data. If your database user isn't allowed to create indexes, it prints a warning and works without it.
- **Don't restart fn_bridge on a live server.** The scripts that use it keep pointing at the old copy. Restart the whole server instead. `ensure fn_bridge` on a running server counts as a restart.
- **Don't edit its files.** Updates overwrite them. Everything you're meant to change is a convar in `server.cfg`, a hook in `fn_bridge_custom`, or `Config.Bridge` in a script's config. If you did, the console lists the changed files on every start (and so does `fnb_doctor`), so you can move the change before you update.
- **New versions.** fn_bridge asks GitHub once on start and prints a line when a newer release is out. A server without internet access just skips it.

## Troubleshooting

| You see | Fix |
| --- | --- |
| Banner says `framework standalone` on a server with a framework | Move `ensure fn_bridge` below your framework |
| `xPlayer.<method> failed on this ESX build` | Your ESX is modified. Run `fnb_doctor` and send us its output |
| `the ... adapter never finished loading` | Your framework didn't respond in 30 seconds. Check its own errors first |
| `found no society resource and no fn_society table` | Import `sql/install.sql` into your database and restart fn_bridge. Until then job and gang accounts stay empty |
| `The fn_vehicle_holds table is missing` | Import `sql/install.sql` into your database. Until then a new player can sell a starter car at once |
| `LOG table fn_logs is missing` | Import `sql/install.sql` into your database. fn_bridge picks the table up on its own, no restart needed |
| `gave up waiting for the bridge` | That script started before fn_bridge. Move `ensure fn_bridge` above it |
| `setr fn_bridge:notify is "x" which nothing here implements` | Typo in `server.cfg`. The message lists valid values |
| `setr fn_bridge:inventory is "x", which fn_bridge does not know` | Typo in `server.cfg`. Same for `framework`, `target` and `society`. fn_bridge detects it on its own until you fix the line, and the message lists valid values |
| `setr fn_bridge:voice is "x" but no resource has that name` | Typo in `server.cfg`. Same for `dispatch`, `phone` and `weather`. That part stays off until you fix the line |
| `TARGET.AddBoxZone is not available` | No target resource is running, or `setr fn_bridge:target` names one that isn't started |
| `needs fn_bridge 1.0.0 or newer` | Download the newest fn_bridge and replace the folder |

Still stuck? https://fivenuts.dev
