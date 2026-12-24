# fn_bridge API

Every function fn_bridge gives your script. New to the bridge? Start with [DEVELOPERS.md](DEVELOPERS.md).

This list is fixed. If a function isn't here, don't build on it, because it can change without notice.

## Basics

- **Nothing throws.** If something isn't found or can't be done, you get `false`. Lists and maps come back as `{}`, never `nil`, so you can loop over them right away.
- The only `nil` you'll see is from client getters (`GetPlayerGroup`, `GetIdentifier`, `GetName`) before the player has loaded.
- **SQL = yes** means the function waits on the database. Fine in events and callbacks, not in a per-frame loop.
- Namespace functions are `PascalCase`. Methods on the player object are `camelCase`.

### Money accounts

Always use these names. The bridge translates them for each framework.

| You use | ESX | QBCore / QBox |
| --- | --- | --- |
| `cash` | `money` | `cash` |
| `bank` | `bank` | `bank` |
| `black_money` | `black_money` | none, always `0` |

QBCore's `crypto` is not mapped to anything.

### Callbacks

Callbacks use `lib.callback` from ox_lib:

```lua
local accounts = lib.callback.await('fn_bridge/server/getAccounts', false)
```

## The player object

Returned by `GetPlayerFromId` and `GetPlayerFromIdentifier`. Every field is always filled, so no nil checks are needed.

```lua
{
    source = 12,
    identifier = 'char1:abc...',
    group = 'user',
    job = {
        name = 'unemployed',
        label = 'Unemployed',
        grade = 0,
        grade_name = 'unemployed',
        grade_label = 'Unemployed',
    },
    char = {
        firstName = 'John',
        lastName = 'Doe',
        sex = 'm',
        badge = '',
    },
}
```

| Method | Args | Returns |
| --- | --- | --- |
| `getName` | `separate` | full name, or `{ firstname, lastname }` when `separate` is true |
| `setJob` | `jobName`, `jobGrade`, `onDuty` | nothing |
| `addAccountMoney` | `accountName`, `amount` | `true`, or `false` if the amount isn't positive |
| `removeAccountMoney` | `accountName`, `amount` | `true`, or `false` if the amount isn't positive |
| `getAccounts` | none | `{ cash, bank, black_money }` |
| `addInventoryItem` | `itemName`, `amount`, `metadata` | nothing |
| `removeInventoryItem` | `itemName`, `amount`, `metadata` | nothing |
| `updateChar` | `key`, `value` | nothing |
| `showNotification` | `message`, `type`, `duration` | nothing |

- `updateChar` takes `firstname` and `lastname` on every framework. Other keys go to the framework unchanged.
- On QBCore and QBox, `grade_name` and `grade_label` hold the same text, because those frameworks have one name per grade.
- `char.badge` is the callsign on QBCore and QBox, and `''` on ESX.

## FN_BRIDGE.FRAMEWORK (server)

| Function | Args | Returns | SQL | ESX | QBCore | QBox |
| --- | --- | --- | --- | --- | --- | --- |
| `GetFrameworkName` | none | `'esx'` / `'qb'` / `'qbx'` / `'ox'` / `'vrp'` / `'standalone'` | no | ✅ | ✅ | ✅ |
| `GetPlayerFromId` | `playerId` | player object, or `false` | no | ✅ | ✅ | ✅ |
| `GetPlayerFromIdentifier` | `identifier` | player object, or `false` | no | ✅ | ✅ | ✅ |
| `GetPlayers` | none | array of server ids | no | ✅ | ✅ | ✅ |
| `GetOfflineCharName` | `identifier`, `separate` | name, `{ firstname, lastname }`, or `false` | yes | ✅ | ✅ | ✅ |
| `SearchCharacters` | `query`, `limit` | array of `{ identifier, charId, firstName, lastName, name, job, grade, lastSeen, dateOfBirth, sex, nationality }` | yes | ✅ | ✅ | ✅ |
| `GetCharId` | `identifier` | character id, or the identifier | yes | ✅ | ✅ | ✅ |
| `GetJobMembers` | `jobName` (string or array), `options` | array of `{ identifier, firstName, lastName, name, job, grade, gradeLabel }` | yes | ✅ | ✅ | ✅ |
| `SetJobOffline` | `identifier`, `jobName`, `jobGrade` | `true` if a row changed | yes | ✅ | ✅ | ✅ |
| `CheckJobDuty` | `playerId` | boolean | no | ✅ | ✅ | ✅ |
| `SetJobDuty` | `playerId`, `dutyStatus` | boolean | no | ✅ | ✅ | ✅ |
| `GetJobs` | none | map of job name to `{ name, label, grades }` | yes | ✅ | ✅ | ✅ |
| `GetCounter` | `'admin'` or a job name | number | no | ✅ | ✅ | ✅ |
| `GetJobPlayers` | `jobName` | array of job entries | no | ✅ | ✅ | ✅ |
| `GetJobPlayerCount` | `jobName` | number | no | ✅ | ✅ | ✅ |
| `GetPlayerJobEntry` | `playerId` | job entry, or `false` | no | ✅ | ✅ | ✅ |
| `CheckPermissions` | `playerId`, `groups` (`{ 'admin' }` or `{ admin = true }`) | boolean | no | ✅ | ✅ | ✅ |
| `RegisterUsableItem` | `itemName`, `callback(player)` | nothing | no | ✅ | ✅ | ✅ |
| `UseItem` | `playerId`, `itemName` | nothing | no | ✅ | ✅ | ✅ |
| `GetItemLabel` | `itemName` | label, or the item name | no | ✅ | ✅ | ✅ |
| `GetVehicleByPlate` | `plate` | `{ owner, plate, vehicle, stored }`, or `false` | yes | ✅ | ✅ | ✅ |
| `GetPlayerVehicles` | `identifier` | array of vehicles | yes | ✅ | ✅ | ✅ |
| `CheckLicense` | `identifier`, `license` | boolean | yes | ✅ | ✅ | ✅ |
| `AddLicense` | `identifier`, `license` | `true` | yes | ✅ | ✅ | ✅ |
| `RemoveLicense` | `identifier`, `license` | `true` | yes | ✅ | ✅ | ✅ |

**Added in 1.1.** These work on every framework fn_bridge supports (ESX, QBCore, QBox, ox_core, vRP, standalone). Where a framework has nothing behind a function, it returns `false`, `0` or `{}`. `Supports(feature)` tells you up front.

| Function | Args | Returns | SQL |
| --- | --- | --- | --- |
| `GetIdentifier` | `playerId` | identifier, or `false` (cheap, no player object) | no |
| `GetMoney` | `playerId`, `account` | number | no |
| `AddMoney` | `playerId`, `account`, `amount`, `reason` | boolean | no |
| `RemoveMoney` | `playerId`, `account`, `amount`, `reason` | boolean, `false` when there isn't enough | no |
| `GetJob` | `playerId` | `{ name, label, grade, grade_name, grade_label, isBoss, onDuty, type }`, or `false`. `type` is `'leo'`, `'ems'`, `'mechanic'` or `nil`, see `fn_bridge:police` | no |
| `SetJob` | `playerId` or `identifier`, `jobName`, `grade` | boolean, online or offline, checks the job exists. An online player's identifier changes the live player. vRP keeps groups in memory, so an offline user there returns `false` | maybe |
| `RemoveJob` | `playerId` or `identifier`, `jobName` | boolean (fires from that job) | maybe |
| `GetGang` | `playerId` | `{ name, label, grade, grade_name, grade_label, isBoss }`, or `false` | no |
| `GetNeeds` | `playerId` | `{ hunger, thirst, stress }`, each 0-100 or missing. 100 hunger and thirst means fed on every framework, ox_core included | no |
| `GetItemList` | none | the framework's own item list by name (QBCore `Shared.Items`), `{}` elsewhere | no |
| `GetPlayTime` | `playerId` | seconds, or `false` | no |
| `GetPhoneNumber` | `playerId` | number as text, or `false` | maybe |
| `SetPhoneNumber` | `playerId`, `number` | boolean | yes |
| `IsPhoneNumberTaken` | `number` | boolean | yes |
| `SetName` | `playerId`, `firstName`, `lastName` | boolean | yes |
| `IsNameTaken` | `firstName`, `lastName` | boolean | yes |
| `GetCharacter` | `identifier` | `{ identifier, firstName, lastName, name, dateOfBirth, sex, nationality, licenses }`, or `false` | yes |
| `GetCharacters` | `license` (`license:abc` or `abc`) | array of `{ identifier, name }` | yes |
| `AddCharacterSlots` | `license`, `amount`, `default`, `max` | boolean (esx_multicharacter) | yes |
| `Supports` | `'phoneNumber'`, `'characterSlots'`, `'needs'`, `'playTime'`, `'gangs'`, `'vehicles'` | boolean | maybe |

- `account` is `cash`, `bank` or `black_money`. On QBCore, QBox, ox_core and vRP `black_money` is an item (`Config.Bridge.dirtyMoney` of the calling script): `markedbills` with a `worth` on QBCore, `black_money` on QBox with ox_inventory or fn_inventory and on ox_core, `dinheirosujo` on vRP. Any other account the player has (QBCore `crypto`) works by its own name. An account the player doesn't have reads `0`, and `AddMoney` and `RemoveMoney` return `false`. `amount` is rounded down and must be above 0.
- `reason` ends up in the framework's money log where it has one.
- `RegisterUsableItem` callbacks get a second argument, `{ name, slot, metadata }`, when the framework passes them. On ox_core point the item at `export = 'fn_bridge.useItem'` in ox_inventory's items.
- `GetJobs` grades carry `isBoss`.

**Duty.** On ESX this uses `job.onDuty`. On an ESX version without it, `CheckJobDuty` returns `true` so nobody gets locked out, and `SetJobDuty` returns `false`.

**Job entries.** fn_bridge keeps one live list of who's online in which job. `GetCounter`, `GetJobPlayers`, `GetJobPlayerCount` and `GetPlayerJobEntry` read it, so they're cheap. Each entry:

| Field | Type | Notes |
| --- | --- | --- |
| `source` | number | server id |
| `identifier` | string | ESX identifier, or citizen id |
| `charId` | string | the character id, or the identifier (see the `fn_bridge:charid` convar) |
| `job` | string | job name |
| `grade` | number | `0` when unknown |
| `grade_name` | string | `'unemployed'` when unknown |
| `grade_label` | string | `'Unemployed'` when unknown |
| `group` | string | `'user'` when none |
| `onDuty` | boolean | |

You get copies, so changing them changes nothing. `GetJobPlayers` lists everyone with the job, on duty or not. `GetCounter('admin')` counts online staff (`admin`, `superadmin`), not a job.

**Vehicles.** `stored` is always `true` / `false`. On QBCore and QBox, `vehicle` holds the vehicle's properties.

**Licences.** `AddLicense` never creates duplicates.

**GetJobMembers** lists everyone with that saved job, online or not. Page it with `options`: `{ limit = 25, offset = 0, search = 'name', identifiers = { ... }, exclude = { ... } }`. `limit` is 1 to 500. There's no total, so ask for `limit + 1` to know if there's another page. It reads the saved job, so combine it with `GetJobPlayers` for players online right now.

**SearchCharacters** finds characters online or offline, by exact identifier, exact character id, or first/last name prefix. Queries under 2 characters return `{}`, and `limit` caps at 10, so call it with a debounce. On ESX, `lastSeen` and `nationality` are always `nil`, and `dateOfBirth` is whatever format your identity resource saves.

On big servers, name searches get faster with this index (ESX):

```sql
ALTER TABLE users ADD INDEX idx_users_name (firstname, lastname);
```

## FN_BRIDGE.VEHICLES (server)

Owned vehicles in the garage table of the running framework: `owned_vehicles` (ESX), `player_vehicles` (QBCore, QBox), `vehicles` (ox_core), `vrp_user_vehicles` (vRP: `Add`, `Remove` with `{ model }`, `Get` and `List`), `fn_vehicles` (standalone, created on first use). jg-advancedgarages and cd_garage columns (`in_garage`, `garage_id`, `impound`) are picked up by themselves.

`owner` is an identifier or an array of them. On QBCore and QBox an entry starting with `license:` matches the `license` column instead of `citizenid`.

| Function | Args | Returns |
| --- | --- | --- |
| `Available` | none | boolean, and a reason or warning |
| `Traits` | none | `{ platePerVehicle, onePerModel }`: vRP keeps one car per model and uses the character's plate for all of them |
| `Get` | `plate` | vehicle, or `false` |
| `List` | `owner` | array of vehicles |
| `IsPlateTaken` | `plate` | boolean |
| `IsStored` | `owner`, `plate` | boolean |
| `Lend` | `entity` | boolean. Marks a car on the map as borrowed: a rental, a test drive, a work car. `false` when the entity is not a vehicle |
| `IsLent` | `entity` | boolean. Ask before you turn a car on the map into an owned one. The mark belongs to the entity, so a changed plate does not remove it, and it goes away with the car |
| `Hold` | `plate`, `minutes`, `playerId` or `license:...` | boolean, error. The car may not be sold until that account has played `minutes` more (1-10080). Minutes standing still do not count. Saved in `fn_vehicle_holds`, so a restart keeps the time left and `SetPlate` moves it to the new plate. On vRP it covers every car of the character, because they share a plate |
| `IsHeld` | `plate` | whole minutes left and `'new'`, or `false`. Since 1.7.40 also `1` and `'washer'` while a portable washer from fn_crime stands on the car: show your own text then, the `1` is not a time. Ask before you buy, sell or scrap a car |
| `GetProps` | `owner`, `plate` | props table, `{}` when not found |
| `Add` | `owner`, `model`, `plate`, `props`, `{ garage, license, vin }` | boolean, error |
| `Remove` | `owner`, `plate`, `{ force, model }` | boolean, error, vehicle (with `row`). `model` picks the car on vRP |
| `SetOwner` | `owner`, `plate`, `newOwner`, `{ onlyStored }` | boolean, error (resets `co_owner`, `co_owner2` and `co_owner3` when the table has them). `newOwner` can be a holder that is not a character: text with a colon, up to 50 characters, such as `fn_repo:bank`. Use the same text as `owner` later. Not on vRP |
| `TransferAll` | `fromOwner`, `toOwner` | number of vehicles moved |
| `SetPlate` | `owner`, `plate`, `newPlate`, `{ onlyStored }` | boolean, error (also renames qb trunk and glovebox stashes) |
| `SetProps` | `owner`, `plate`, `props`, `{ onlyStored }` | boolean, error (merges keys into the saved props) |
| `SetState` | `owner`, `plate`, `'out'` or `'garage'`, `{ garage }` | boolean, error (`'garage'` also clears impound and depot fees) |
| `GarageColumn` | none | the column a garage name goes into, or `false` |

A vehicle:

```lua
{
    owner = 'ABC12345', plate = 'FN 123', model = 1234567890, modelName = 'adder',
    props = {}, vehicle = {}, state = 'garage', stored = true, garage = 'pillboxgarage',
    kind = 'car', fuel = 80, engine = 100, body = 100,
}
```

`state` is `'garage'`, `'out'` or `'impound'`. `fuel`, `engine` and `body` are 0-100, or `nil` when unknown. `Remove` refuses a car that is out unless `force` is set. Errors: `'table_missing'`, `'schema'`, `'not_owned'`, `'not_stored'`, `'plate_taken'`, `'owned'` (vRP: that model is already owned), `'unsupported'`, `'failed'`. `Hold` adds `'invalid'`.

`Config.Bridge.garage` of the calling script sets which column means parked, the parked value, the garage column, and extra columns to fill when a vehicle is added.

## FN_BRIDGE.KEYS (server)

| Function | Arguments | Does |
|---|---|---|
| `Give` | `playerId, vehicle, plate` | Gives the player keys through the key script that runs |
| `Remove` | `playerId, vehicle, plate` | Takes the keys back |
| `SetLocked` | `vehicle, locked` | Locks or unlocks the doors on the server and on the client that owns the car |
| `Has` | `playerId, vehicle, plate` | `true` or `false` when fn_garages, qbx_vehiclekeys or a hook can tell whether the player holds keys, `nil` when nothing can |

A key script that keeps its own lock state replaces `KEYS.SetLocked` in `fn_bridge_custom` with a function of the same arguments. A key script that keeps keys as items or in its own table answers `KEYS.Has` the same way, so fnPhone does not raise the car alarm for someone who holds keys.

## FN_BRIDGE.CHARACTERS (server)

Character select and lifecycle, for multicharacter scripts. ESX (with esx_multicharacter's `Config.Multichar`), QBCore, QBox and ox_core. On vRP and standalone `Supported()` is `false` and every call returns `false`, `nil` or `{}`. `key` is the framework's character id (`char1:abc` on ESX, citizenid on QBCore and QBox, charId as a string on ox_core).

| Function | Arguments | Returns |
| --- | --- | --- |
| `Supported` | none | boolean |
| `Owner` | `playerId` | what characters are listed by: ESX identifier, license on QBCore and QBox, `nil` on ox_core |
| `List` | `playerId`, `owner` (optional, ox_core userId) | array of `{ key, charId, num, firstname, lastname, dob, sex, height, nationality, phone, cid, job, jobName, grade, cash, bank, dirty, position, seen, jail, down, inside, property, skin }` (`down` = downed or dead when the player logged out; fields the framework lacks are `nil`) |
| `DeferredLogin` | none | `true` on ox_core: log in only after the spawn, ox acts on login at once |
| `TakeOver` | none | hands character select over to your script (ox_core `ox:characterSelect 0`) |
| `HandsOver` | none | `false` when the framework still runs its own select (ESX `Config.Multichar` off, QBox `useExternalCharacters` off) |
| `Slots` | none | ox_core `ox:characterSlots`, else `nil` |
| `Login` | `playerId`, `key` | boolean, waits until the framework has the player loaded |
| `Create` | `playerId`, `num`, `{ firstname, lastname, dob, dobText, sex, height, nationality }` | new `key`, or `nil` |
| `Delete` | `playerId`, `key` | boolean |
| `Find` | `charId` (the value from `fn_bridge:charid`) or `key` | `{ key, charId, owner, firstname, lastname }` of an online or offline character, or `nil`. `owner` is the license it is listed by |
| `Hide` | `key`, `hidden` | boolean. Hides the character from the framework without deleting anything (ox_core sets `deleted`, the rest need nothing). It does not fire `fn_bridge:characterDeleted` |
| `Logout` | `playerId` | boolean |
| `IsLoaded` | `playerId` | boolean |
| `StarterItems` | `playerId` | array of `{ item, amount, meta }` from the framework's starter list |
| `Money` | `key` | cash + bank of an offline character, or `nil` |
| `Balance` | `key`, `account` (`bank` or `cash`) | one account of an offline character, or `nil` |
| `Bank` | `key`, `delta` (whole number, + adds, - takes), `reason` (optional) | `true`, or `false` and `input`, `funds`, `busy` (the character is logging in or out, try again in a few seconds), `offline` (taking from an offline character works on Qbox only) or `failed`. Adding works for online and offline characters on every framework except standalone. It never takes more than the bank holds. Same as the `CharacterBank` export |
| `Dossier` | `key` | `{ veh, lic, rec, jail }`: vehicles, licences, fines, jail time |
| `Spawns` | `playerId`, `key`, `isNew` | points from the `spawns` hook and `exclusive` (`true` = use only these), `{}, false` without a hook |

## FN_BRIDGE.CHARACTERS (client)

| Function | Arguments | Returns |
| --- | --- | --- |
| `IsLoggedIn` | none | boolean |
| `Prepare` | none | turns off auto spawn and weather sync before your select screen |
| `LoadingOff` | none | closes the loading screen |
| `Spawn` | `coords`, `{ isNew, sex, kind, creator, ready, appearance, login }` | `false` when `login` failed. Places the player the framework's way and fires its loaded events. `ready()` is called right before the screen fades in, `appearance(sex)` opens your creator for a new character and returns once the player saved it (return `false` to try the `appearance` hook's `creator`, then the framework's), `login()` runs the deferred login on ox_core. For a new character it returns after the clothing creator closed: esx_skin calls back, qb-clothing and illenium-appearance are waited out until they let go of the mouse |
| `AwaitCreator` | `ms` (default 10000) | `true` when a clothing creator opened within `ms` and was closed. Use it when another script opens the creator, for example a starter apartment |
| `Loaded` | none | fires the framework's player loaded events, for your own spawn |
| `Done` | none | turns weather sync back on |

## FN_BRIDGE.FRAMEWORK (client)

| Function | Args | Returns | ESX | QBCore | QBox |
| --- | --- | --- | --- | --- | --- |
| `GetFrameworkName` | none | `'esx'` / `'qb'` / `'qbx'` / `'ox'` / `'vrp'` / `'standalone'` | ✅ | ✅ | ✅ |
| `IsPlayerLoaded` | none | boolean | ✅ | ✅ | ✅ |
| `GetPlayerData` | none | raw framework player data | ✅ | ✅ | ✅ |
| `GetPlayerGroup` | none | group, or `nil` before load | ✅ | ✅ | ✅ |
| `GetIdentifier` | none | identifier, or `nil` before load | ✅ | ✅ | ✅ |
| `GetCharId` | none | character id published by the server, or the identifier | ✅ | ✅ | ✅ |
| `GetName` | none | full name, or `nil` before load | ✅ | ✅ | ✅ |
| `GetJob` | none | `{ name, label, grade, grade_label }` | ✅ | ✅ | ✅ |
| `GetGang` | none | `{ name, label, grade, grade_name, grade_label, isBoss }`, or `false`. ESX reads `hiddenjob`, ox_core, vRP and standalone return `false` unless the `gang` hook answers | ✅ | ✅ | ✅ |
| `GetNeeds` | none | `{ hunger, thirst, stress }`, each 0-100 or missing. 100 hunger and thirst means fed. ox_core statuses are turned around to match, vRP and standalone return `{}` unless the `needs` hook answers | ✅ | ✅ | ✅ |
| `GetAccounts` | none | `{ cash, bank, black_money }` | ✅ | ✅ | ✅ |
| `GetMoney` | `accountName` | number | ✅ | ✅ | ✅ |
| `Notify` | `message`, `messageType`, `time` | nothing | ✅ | ✅ | ✅ |
| `ShowHelpText` | `message`, `position`, `options` | nothing | ✅ | ✅ | ✅ |
| `HideHelpText` | none | nothing | ✅ | ✅ | ✅ |

`fn_bridge/client/onNeedsChange` fires with the `GetNeeds` table when a value really changes, from QBCore and Qbox metadata and `hud:client:UpdateNeeds` / `hud:client:UpdateStress`, `esx_status:onTick` on ESX and `ox:statusTick` on ox_core. The table always comes from `GetNeeds`, so a `needs` hook in `fn_bridge_custom` decides what it holds and framework events can't override it. A needs script fn_bridge doesn't know runs `TriggerEvent('fn_bridge/client/refreshNeeds')` after its values change, and fn_bridge reads `GetNeeds` again. There is no event for a gang change, read `GetGang` when you need it. The `gang` hook gets your own server id on the client, the same argument as on the server.

`Notify` and the help text functions here always use the framework's own UI. Use `FN_BRIDGE.NOTIFY` instead, it follows the server owner's choice. `GetPlayerData` differs per framework, so prefer the named getters.

## FN_BRIDGE.HELPER

**Server**

| Function | Args | Returns |
| --- | --- | --- |
| `print` | `...` | nothing, prints with a timestamp |
| `GetLanguage` | none | language code |
| `NumWithCommas` | `num` | `'1,250'` |
| `LocalDay` | `time` (now when missing) | the number of the calendar day in the server's time zone, counted from 1970-01-01. It goes up by one at midnight, also when the clocks change. Use it for daily limits and streaks: `os.time() // 86400` changes at midnight UTC |
| `IsoWeek` | `time` (now when missing), `utc` | the ISO week as `'2026-W53'`, in the server's time zone or in UTC when `utc` is `true`. It changes on Monday at midnight. `os.date('%G-W%V')` gives an error on Windows |
| `SafeCall` | `func`, `...` | the result, or `nil` if it errored |
| `SendLog` | `webhookUrl`, `playerIdOrTitle`, `content`, `scriptName` | `true` once queued, `false` for a bad URL |
| `SetPlayerBucket` | `playerId`, `bucket` | nothing |
| `Away` | `playerId`, `back`, `at` | `true` once saved. Call it when you put a player into an instanced interior: `back` is the spot outside (`x`, `y`, `z`, `w`), `at` a spot inside. If they leave the game in there or the server crashes, the bridge puts them at `back` after the next login. Call `Away(playerId)` when they walk out. `false` when the player is unknown or both spots are within 10 m |
| `Hold` | `playerId`, `account`, `amount` | `true` once saved. Call it after you take money for the length of a task, such as an exam fee, and `Hold(playerId)` when the task is over, however it ended. If the server crashes in between, the player gets the money back about 5 seconds after the next login. One amount per script and player, a new call replaces it. Leaving the game clears it, so your own rules for that still apply. `false` when the player is unknown |
| `RestartIn` | none | seconds left to the restart announced by txAdmin, or `nil` when none is announced. A cancelled restart gives `nil` at once, one that never came gives `nil` two minutes after its time. txAdmin announces a restart 30 minutes ahead, so longer times are never known. Without txAdmin it is always `nil` |
| `RestartBlocks` | `playerId`, `minutes?` | `true` when the server restarts in less than `minutes` (default 15), and the player sees "Restart in 12 min, start after it". Pass the time the task usually takes and call it before you take a fee, a tool or a cooldown. Without `playerId` it only answers, for things the server starts on its own |
| `GetIdentifiers` | `playerId` | map of identifier type to value |
| `GetPlayer` | `playerId` | `{ id, name, identifiers }`, or `nil` |
| `BanPlayer` | `playerId` (or `{ license, identifiers, tokens, name }` for an offline player), `reason`, `details`, `duration` | the route that handled it (`'hook'`, `'APIAC:banPlayer'`, your `'resource:export'` or `'drop'`), or `false` when the player isn't online. An offline ban is still logged with route `offline`. A table returns `'hook'` or `'APIAC:banIdentifiers'` with the ban id, or `false` when no route bans offline players |
| `BanRoute` | none | the route `fn_bridge:ban` points to right now |
| `CancelledHit` | `victim` | `true` when APIAC took it. Call it each time your script cancels a `weaponDamageEvent`, so APIAC doesn't count the blocked hits as godmode. `false` when APIAC isn't running or is too old |
| `IsAdmin` | `playerId` | `true` for the console, players in `fn_bridge:admins` (or `Config.Bridge.admins` of the calling script) and players with the `fn_bridge.admin` ACE |
| `RegisterCommand` | `command`, `groups`, `callback`, `allowConsole`, `suggestions`, `deniedMessage` | nothing |
| `GetNetIdFromEntity` | `entity`, `timeout` | net id, or `false` |
| `GetEntityFromNetId` | `netId`, `timeout` | entity, or `false` |
| `GetFuel` | `vehicle` | fuel level (0 to 100) from the `fuel` hook or the vehicle's `fuel` state bag, or `nil` when neither knows it |
| `SetFuel` | `vehicle`, `level` | `true` when the level (0 to 100) was set through the `setFuel` hook or the vehicle's `fuel` state bag, `false` for a missing vehicle or a bad level |

**Client**

| Function | Args | Returns |
| --- | --- | --- |
| `print` | `...` | nothing, prints with a timestamp |
| `GetLanguage` | none | language code |
| `GetTimeInFormat` | `sec` | `HH:MM`, or `HH:MM:SS` |
| `Seatbelt` | none | `true` buckled, `false` not, `nil` when no seatbelt script is known |
| `Postal` | `coords` | nearest postal code as a string, or `nil` without a postal resource |
| `GetFuel` | `vehicle` | fuel level (0 to 100) on the client, or `nil` for a missing vehicle |
| `NumWithCommas` | `num` | `'1,250'` |
| `SafeCall` | `func`, `...` | the result, or `nil` if it errored |
| `RegisterNetEvent` | `eventName`, `cb`, `safeEvent` | handler, removed when your resource stops |
| `RegisterKey` | `name`, `description`, `defaultKey`, `onPress`, `onRelease` | the command, `'+<resource>_<name>'` |
| `KeyLabel` | `name` | the key the player bound to it, such as `'X'` or `'Space'`, or `nil` |
| `KeyNames` | none | `{ [command] = description }` of every key registered by a script that loads fn_bridge, also through `RegisterKeyMapping` and `lib.addKeybind` |
| `IsCuffed` | none | same as `INTERACT.IsCuffed` on the client |
| `SetSprint` | `id`, `multiplier` | `true`, or `false` for bad arguments. Sets your script's run speed bonus, `1.0` or `nil` clears it. Bonuses from all scripts are multiplied, up to `1.49`. Call it instead of `SetRunSprintMultiplierForPlayer`, which erases the others |
| `GetNetIdFromEntity` | `entity`, `timeout` | net id, or `false` |
| `GetEntityFromNetId` | `netId`, `timeout` | entity, or `false` |

**RegisterKey** keeps the same command name across restarts, so the key a player picks in Settings > Key Bindings > FiveM stays. `name` is letters, digits and `_`, `onRelease` is optional. The old order `(key, command, description, cb)` still works. Scripts that used it get the new name once, and players who changed the key pick it again.

**Seatbelt** asks your script's `Config.Bridge.seatbelt` hook first (a function returning a boolean), then qbx_seatbelt, qb-smallresources, esx_cruisecontrol and finally a `seatbelt` state bag on the player. Using another seatbelt script? Point the hook at it:

```lua
Config.Bridge = {
    seatbelt = function() return exports['my_seatbelt']:IsOn() end,
}
```

**SetFuel** calls the `setFuel` hook (`function(vehicle, level)` returning `true` or `false`) and otherwise writes the `fuel` state bag. fn_fuel provides both hooks.

**GetFuel** asks the `fuel` hook first (`function(vehicle)` returning a number), then the `fuel` state bag on the vehicle (ox_fuel and most newer scripts), then LegacyFuel, cdn-fuel, ps-fuel, lj-fuel, okokGasStation, ti_fuel or x-fuel, and last the game value.

**Postal** reads the postal file of the resource named by `setr fn_bridge:postal` (default `nearest-postal`, file from its `postal_file` metadata).

**RegisterCommand** checks permissions before your code runs.

- `groups`: `{ 'admin' }` or `{ admin = true }`, a `function(playerId)` that returns `true` for allowed players, or `nil` for everyone.
- `callback(playerId, args, rawCommand)` only runs for allowed players.
- `allowConsole = true` lets the server console run it (`playerId` is `0`).
- `suggestions`: `{ help = '...', params = { ... } }` for chat autocomplete.
- `deniedMessage`: your own refusal text, for example `FN_BRIDGE.T('no_access')`.

```lua
FN_BRIDGE.HELPER.RegisterCommand('givecrate', { 'admin' }, function(playerId, args)
    local target = tonumber(args[1])
    if not target then return end

    FN_BRIDGE.INVENTORY.AddItem(target, 'crate', 1)
end, false, { help = 'Give a crate to a player', params = { { name = 'id', help = 'server id' } } })
```

**RegisterNetEvent** with `safeEvent = true` rejects the event if another resource triggered it. Use it for events only the server should send.

**GetNetIdFromEntity / GetEntityFromNetId** retry until the entity is networked (`timeout` in ms, default `1000`). They wait, so call them inside a thread. On the client, `GetNetIdFromEntity` will network a local entity.

**BanPlayer** tries the `ban` hook, then `fn_bridge:ban` (a `resource:export` of yours, or APIAC when it runs), and kicks the player when nothing else can ban. Use the hook for an anticheat whose export takes other arguments. `details` is a table of evidence and `duration` is passed on to APIAC and to the hook. A hook or export that returns `false` counts as failed: the hook hands the ban on, the export ends in a kick. Each ban is logged to the `anticheat` channel with the reason, details, identifiers, position and your resource name. A player who already left is logged too, with route `offline` and the identity from when they dropped. To ban someone who is offline, pass a table instead of the id: the license, identifiers and tokens you saved when they joined. That goes to the `banOffline` hook, then to APIAC `banIdentifiers`. `details.by` becomes the name of the person who banned. See [_INSTALL.md](_INSTALL.md#logs-and-bans).

**SendLog** still takes a webhook URL of your own. It now uses the same queue as `FN_BRIDGE.LOG`, so it never blocks and it waits when Discord rate limits.

## FN_BRIDGE.LOG

**Server**

| Function | Args | Returns |
| --- | --- | --- |
| `Send` | `channel`, `event`, `playerId`, `data` | `true`, or `false` when the input is wrong |

Resources that don't import fn_bridge use the export, which takes the same arguments: `exports.fn_bridge:Log(channel, event, playerId, data)`.

- `channel` is `economy`, `jobs`, `casino`, `admin`, `anticheat`, `connections`, `deaths`, `inventory`, `vehicles`, `store`, `chat`, `leveling` or `crime`. What each one is for is listed in [_INSTALL.md](_INSTALL.md#logs-and-bans).
- `event` is a short name like `shop.buy`, up to 64 letters, digits, `_`, `-` and `.`.
- `playerId` is a server id, or `nil` when no player is involved. fn_bridge adds the license, the character id, the character name and the name of your resource.
- `data` is a flat table with up to 20 keys of up to 32 characters each. Values can be strings (cut at 256 bytes, never inside a UTF-8 character), numbers or booleans.

Wrong input never throws. fn_bridge drops it and prints one warning per resource and problem. Each log becomes a Discord embed with a field per key, sent to that channel's webhook, and a row in `fn_logs`. Webhooks and the database switch are set in [_INSTALL.md](_INSTALL.md#logs-and-bans).

```lua
FN_BRIDGE.LOG.Send('economy', 'shop.buy', playerId, { item = 'bread', count = 2, price = 24 })
```

From 1.7.10 every accepted log also fires the server event `fn_bridge:logged` (`channel`, `event`, `playerId`, `data`, `resource`), with `data` already cleaned. It is a local `TriggerEvent`, never registered as a net event, so a client can't fake it. Listen with `AddEventHandler` to react to what other scripts log, the way fn_quests counts quest goals. Don't call `LOG.Send` from the handler for the same event, or it loops.

`fn_logs` has `id`, `created_at` (`DATETIME(3)`), `resource`, `channel`, `event`, `server_id`, `char_id`, `char_name`, `license`, `x`, `y`, `z` and `data` (JSON), with indexes on `event, created_at` and `char_id, created_at`. The player columns are `NULL` when a log has no player. Create the table with `sql/install.sql`; fn_bridge doesn't create it.

## FN_BRIDGE.NOTIFY

| Function | Side | Args | Returns |
| --- | --- | --- | --- |
| `Notify` | server | `playerId`, `message`, `type`, `time` | nothing (prints to console when `playerId` is `0`) |
| `Notify` | client | `message`, `type`, `time` | nothing |
| `ShowHelpText` | client | `message`, `position`, `options` | nothing |
| `HideHelpText` | client | none | nothing |
| `Chat` | server | `playerId`, `author`, `message`, `color` | nothing |

- `type`: `'info'` (default), `'success'` or `'error'`. `time` in ms, default `5000`. Some resources ignore one or both.
- `options` on `ShowHelpText` (like `icon`) only work on some resources. The message always shows.
- Help text stays on screen until `HideHelpText`.
- `Chat` with `playerId` `-1` or `nil` sends to everyone. `color` is `{ r, g, b }`.

## FN_BRIDGE.PROGRESS (client)

| Function | Args | Returns |
| --- | --- | --- |
| `Bar` | `options` | `true` when the bar finished, `false` when the player cancelled it or another bar is running |
| `Cancel` | none | `true` when a bar was running |
| `IsActive` | none | `true` while a bar runs |
| `Name` | none | the resource that draws bars for the calling script, `'ox_lib'`, or `false` |

`options` takes the ox_lib fields: `duration` (ms), `label`, `canCancel` (default `true`), `useWhileDead` (default `false`), `disable`, `anim`, `prop`, and `circle = true` for a circle instead of a bar. A progress script plugs in with `FN_BRIDGE.Provide('progress', fn)` or `{ Bar = fn, Cancel = fn, IsActive = fn }` on the client, or one script sets `Config.Bridge.progress`. `Bar` gets the same `options` and returns `true` when finished. Without a hook the bar comes from ox_lib.

```lua
exports.fn_bridge:Provide('progress', {
    Bar = function(o) return exports['my_progress']:Start(o.label, o.duration, o.canCancel) end,
    Cancel = function() exports['my_progress']:Stop() end,
})
```

## FN_BRIDGE.TARGET (client)

| Function | Args | Returns |
| --- | --- | --- |
| `AddGlobalPed` | `options` | nothing (every ped, players excluded on ox_target) |
| `RemoveGlobalPed` | `options` or option names | nothing |
| `AddGlobalPlayer` | `options` | nothing |
| `RemoveGlobalPlayer` | none | nothing |
| `AddGlobalVehicle` | `options` | nothing |
| `RemoveGlobalVehicle` | `options` | nothing |
| `AddLocalEntity` | `entities`, `options` | nothing |
| `RemoveLocalEntity` | `entity`, `options` or names (optional) | nothing |
| `AddModel` | `models`, `options` | nothing |
| `RemoveModel` | `model`, `options` or names (optional) | nothing |
| `AddBoxZone` | `name`, `coords`, `size`, `heading`, `options` | zone id (nothing on qb-target) |
| `AddSphereZone` | `name`, `coords`, `radius`, `options` | zone id (nothing on qb-target) |
| `RemoveZone` | `name` | nothing |
| `DisableTargeting` | `bool` | nothing |

Options use the ox_target format on both resources:

```lua
{
    name = 'open_stash',
    label = 'Open stash',
    icon = 'fas fa-box',
    groups = { police = 0 },
    distance = 2.0,
    onSelect = function(entity) end,
}
```

- `onSelect` always receives the entity.
- Remove zones by **name**, since qb-target returns no id.
- `size` on `AddBoxZone` is a `vector3`, with `z` as the height.
- qb-target uses one distance per zone, so the largest option wins (default `1.5`).
- Zones are removed automatically when your resource stops.

## FN_BRIDGE.PICKER (client)

Lets the player aim at a spot in the world and confirm it.

| Function | Args | Returns |
| --- | --- | --- |
| `Start` | `options`, `cb` | `true` if started |
| `Await` | `options` | result, or `false` if cancelled |
| `Stop` | none | `true` if one was running |
| `IsActive` | none | boolean |

Only one picker runs at a time. `Start` calls `cb(result)` or `cb(false)`. `Await` waits and returns the same.

| `mode` | Shows | Adds to result |
| --- | --- | --- |
| `point` (default) | a marker | nothing |
| `box` | a wireframe box | `size` |
| `model` | a see-through preview of `model` | nothing |
| `entity` | an outline on the entity under the crosshair | `entity`, `model` |

| Option | Type | What it does |
| --- | --- | --- |
| `mode` | string | see above |
| `heading` | boolean | allow rotating, returns `w` |
| `zOffset` | boolean | allow raising/lowering, returns `zOffset` |
| `startHeading` | number | starting heading |
| `size` | `{ x, y, z }` | box size, default `2.0` each |
| `resize` | boolean | allow resizing the box |
| `model` | string or hash | preview model |
| `entityType` | `'ped'` or `'object'` | preview type, default object |
| `entityTypes` | number array | which entities `entity` mode accepts |
| `outline` | boolean | `false` hides the outline |
| `flags` | number | raycast flags, default `511` |
| `distance` | number | raycast distance |
| `precision` | number | decimal places |
| `colour` | `{ r, g, b }` | marker colour |
| `hint` / `hintPosition` | string | help text and where it shows |
| `keys` | table | override controls for this call |
| `headingStep` / `headingStepFast` / `zSpeed` / `zSpeedFast` / `sizeStep` | number | override step sizes |
| `disableControls` | number array | extra controls to block |
| `onTick` | function | runs every frame with `{ mode, coords, heading, zOffset, size, entity, axis }` |
| `onInvalid` | function | `entity` mode, called when confirming with nothing aimed at |

Result:

```lua
{
    x = 215.44, y = -810.02, z = 30.79,
    coords = vector3(215.44, -810.02, 30.79),
    w = 90.0,
    zOffset = 0.5,
    size = { x = 2.0, y = 2.0, z = 2.5 },
    entity = 123456,
    model = -1234567890,
}
```

Optional fields only appear when the mode or options ask for them. `coords` is a `vector3`, so send `{ x, y, z }` to NUI instead.

Default controls (pass `keys` in the options to change them for one call): `E` confirm, Backspace cancel, scroll rotate, arrow up/down height, `R` reset height, arrow left/right resize, `G` switch axis, Shift for bigger steps. The picker stops when your resource stops.

## FN_BRIDGE.INVENTORY

Works with ox_inventory, qb-inventory, ps-inventory, qs-inventory, codem-inventory, tgiann-inventory, ak47_inventory, or the framework's own inventory.

Every item comes back like this:

```lua
{
    name = 'water',
    label = 'Water',
    count = 3,
    metadata = {},
    slot = 5,       -- false when the inventory has no slots
}
```

**Server**

| Function | Args | Returns |
| --- | --- | --- |
| `GetPlayerItems` | `playerId` | array of items |
| `AddItem` | `playerId`, `itemName`, `count`, `metadata`, `slot` | boolean |
| `RemoveItem` | `playerId`, `itemName`, `count`, `metadata`, `slot` | boolean |
| `GetItemCount` | `playerId`, `itemName`, `metadata` | number |
| `HasItem` | `playerId`, `itemName`, `metadata` | boolean |
| `GetItemSlot` | `playerId`, `slot` | item, or `false` |
| `SetMetadata` | `playerId`, `slot`, `metadata` | boolean |
| `CanCarry` | `playerId`, `itemName`, `count`, `metadata` | boolean, `true` when the inventory cannot tell |
| `ItemExists` | `itemName` | boolean, `true` when the inventory cannot tell |
| `DefineItems` | array of `{ name, label, weight, unique, use, description, image }` | `{ kind, missing, added, restart }` (registers on QBCore and ESX, lists what ox_inventory and others still need). `image` is the file name QBCore shows, `<name>.png` when left out |
| `GetMaxWeight` | `playerId` | grams, or `false` (ox_inventory) |
| `SetMaxWeight` | `playerId`, `grams` | boolean (ox_inventory) |
| `GetLoadout` | `playerId` | array of `{ name, label, ammo }`: weapons ESX keeps outside the inventory, `{}` everywhere else |
| `RemoveLoadout` | `playerId`, `weaponName` | boolean, `false` when the weapon is not in the ESX loadout |
| `AddLoadout` | `playerId`, `weaponName`, `ammo` | boolean, ESX without an inventory resource only; `false` when the player already has it |

**Client**

| Function | Args | Returns |
| --- | --- | --- |
| `OpenInventory` | `'stash'` / `'shop'` / `'player'`, `data` | nothing. For `'player'` on qb-inventory 2.x and ps-inventory use `INTERACT.Do(playerId, target, 'search')` on the server, the client can't open another player there |
| `GetItemCount` | `itemName`, `metadata` | number |
| `HasItem` | `itemName`, `metadata` | boolean |
| `GetItemData` | `itemName` | `{ name, label, description, image }`, or `false` |

**About the AddItem / RemoveItem result.** `count` must be a whole number from 1 to 1000000000 (a fraction is rounded down, nothing passed means 1), anything else returns `false` and changes nothing. `RemoveItem` also returns `false` when the player has fewer than `count`. ox_inventory and qb-inventory report whether the item really moved, on the others `true` means the call went through.

**About metadata filters.** ox_inventory and ak47_inventory filter properly. The others match simple top-level values only (no nested tables). qb-inventory and codem-inventory remove by slot, so `RemoveItem` returns `false` if nothing matches. qs-inventory ignores the filter on the client. Test before relying on it.

### Support

✅ works, ⚠️ works with limits, ❌ not available (logs and returns `false`).

| Function | ox | qb | ps | qs | codem | tgiann | ak47 | framework |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `GetPlayerItems` | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ⚠️ |
| `AddItem` | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ⚠️ |
| `RemoveItem` | ✅ | ⚠️ | ✅ | ✅ | ⚠️ | ✅ | ✅ | ⚠️ |
| `GetItemCount` | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ⚠️ |
| `HasItem` | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ⚠️ |
| `GetItemSlot` | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ⚠️ |
| `SetMetadata` | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ❌ | ⚠️ QBCore only |
| `OpenInventory` | ✅ | ✅ | ✅ | ✅ | ✅ | ⚠️ | ✅ | ⚠️ |
| `GetItemData` | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ⚠️ |
| `GetItemCount` (client) | ✅ | ✅ | ✅ | ⚠️ | ✅ | ⚠️ | ✅ | ⚠️ |
| `HasItem` (client) | ✅ | ✅ | ✅ | ⚠️ | ✅ | ⚠️ | ✅ | ⚠️ |

- `RemoveItem` on qb-inventory and codem-inventory works by slot only.
- `OpenInventory` does nothing on tgiann-inventory.
- Client `GetItemCount` / `HasItem` on qs-inventory and tgiann-inventory ignore metadata.

### Foreign scripts and the framework's own inventory

Some frameworks call their own inventory code, so scripts written for them miss your inventory resource. `FN_BRIDGE.FRAMEWORK.InventoryLink()` (server) says whether the framework passes those calls on. It returns `nil` when there's nothing to check, `{ ok = true }` when it's linked, or `{ ok = false, file, line?, text?, fix?, restart?, cfg? }`.

- **ESX:** es_extended passes items to ox_inventory when its config has `Config.CustomInventory = "ox"` (or `Config.OxInventory = true` on older versions). ESX 1.10 and newer turn this on by themselves when a resource named `ox_inventory` exists, fnInventory's shim included. When it's off, `file` and `line` point at the setting and `text` is the value to put there.
- **vRP:** `FN_BRIDGE.FRAMEWORK.LinkInventory()` saves `vrp/modules/fn_bridge_inventory.lua`. After a restart, `vRP.giveInventoryItem`, `vRP.tryGetInventoryItem`, `vRP.getInventoryItemAmount` and `vRP.getInventory` go to `INVENTORY` for players who are online, and to vRP's own inventory for everyone else. `fix = true` means fn_bridge can save the file, `restart = true` means it's saved and waits for a restart. FXServer only lets a resource write into another one with a permission line in `server.cfg`, and `cfg` holds that line: `add_filesystem_permission fn_bridge write vrp`. Without it `LinkInventory()` returns `false`. It needs a vRP whose `fxmanifest.lua` loads `modules/*`, as vRPex does. Otherwise copy `modules/framework/vrp/inventory.lua` from fn_bridge into a file vRP loads.

`exports.fn_bridge:InventoryCall(name, ...)` runs `AddItem`, `RemoveItem`, `GetItemCount` or `GetPlayerItems` from `INVENTORY` for code that can't load the bridge. It returns `false` when the server has no inventory resource, otherwise `true` and the result.

### Without an inventory resource

- **ESX:** uses ESX's own inventory. No slots, so `slot` is `false`. Weapons live in the loadout, not in `GetPlayerItems`: read them with `GetLoadout` and take one with `RemoveLoadout`. With an inventory resource weapons are items and `GetLoadout` returns `{}`.
- **QBCore:** uses the player's items, with slots.
- **QBox:** not supported (QBox expects ox_inventory). Calls log a message and return `false`.

`OpenInventory` does nothing in this mode, and `GetItemData` has no image.

## FN_BRIDGE.SOCIETY (server)

| Function | Args | Returns |
| --- | --- | --- |
| `GetMoney` | `societyName` | number |
| `AddMoney` | `societyName`, `amount` | boolean |
| `RemoveMoney` | `societyName`, `amount` | boolean |

Works with esx_addonaccount, qb-management, qb-banking and Renewed-Banking, detected automatically. Pass the account name as your server uses it (esx_addonaccount adds `society_` itself). `amount` must be positive. `RemoveMoney` returns `false` when there isn't enough. With none of them running, fn_bridge keeps the money in its own `fn_society` table (from `sql/install.sql`), gang accounts included. Withdrawals there are a single database update, so two at once can't take an account below zero. Without the table, calls return `false` (or `0` for `GetMoney`). A society resource always wins over the table, and `setr fn_bridge:society "fn_society"` forces the table.

## FN_BRIDGE.DISPATCH (server)

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | `skip` (optional) | the dispatch resource alerts go to, or `false`. `skip` is a resource name to leave out |
| `Send` | `playerId`, `alert` | the resource that took the alert, or `false` |

`alert` fields, all optional: `code` (`'10-52'`), `title`, `message`, `coords` (the player's position when left out), `jobs` (list or one job name, default `police`), `sprite`, `color`, `priority` (`1` high, `2` normal, `3` low), `street`.

Picks the first one running: fn_mdt, fn_phone (its service apps get a report and it forwards to your dispatch), lb-tablet, ps-dispatch, cd_dispatch, qs-dispatch, tk_dispatch, fd_dispatch, wasabi_mdt, origen_police, bub-mdt, kartik-mdt, redutzu-mdt, piotreq_gpt, linden_outlawalert, emergencydispatch. `setr fn_bridge:dispatch` forces one, or `none`. `Send` never hands an alert back to the script that sent it, so fn_phone can send through the bridge and the alert goes on to the next one. When `Send` returns `false`, nobody got the alert, so your script should tell the job its own way.

```lua
local via = FN_BRIDGE.DISPATCH.Send(source, { code = '10-52', title = 'Person down', jobs = { 'ambulance' }, priority = 1 })
if not via then
    -- notify on-duty medics yourself
end
```

## FN_BRIDGE.PHONE (server)

Added in 1.0.1. Sends things to the player's phone, whatever phone the server runs.

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | none | the phone resource in use, or `false` |
| `Supports` | `'notify'`, `'mail'`, `'message'` or `'number'` | boolean for the phone in use |
| `Number` | `playerId` | the phone number as text (from the phone, else the framework), or `false` |
| `Has` | `playerId` | `true` when the player carries a phone. fn_phone counts every phone model it knows, other phones fall back to a `phone` item |
| `Notify` | `playerId`, `{ title, body, app, icon, color }` | the phone resource that showed it, or `false` |
| `Mail` | `playerId` or a character identifier, `{ sender, subject, message }` | the phone resource that got it, or `false` |
| `Message` | `fromNumber`, `playerId` or a number, `text` | the phone resource that sent it, or `false` |
| `Numbers` | none | `{ name, relog }` when phone numbers can be changed, or `false, reason, resource` |
| `NumberTaken` | `number` | `true` when someone has it (and for an empty number) |
| `CanSetNumber` | `playerId` | `true`, or `false, reason` |
| `SetNumber` | `playerId`, `number` | `true, oldNumber`, or `false, reason` |

Picks the first one running: fn_phone, lb-phone, npwd, qb-phone. `setr fn_bridge:phone` forces one, or `none`.
`title` is required for `Notify`, `subject` and `message` for `Mail`. `app` is an app id of that phone (fn_phone,
lb-phone), `icon` a Font Awesome class and `color` a hex colour (qb-phone). A character identifier reaches players
who are offline (the citizenid on QBCore and Qbox, the identifier on ESX).

`SetNumber` changes a character's number where the phone keeps it: fn_phone gives a SIM card with that number,
lb-phone renames the number in every `phone_*` table in one transaction (`relog`: the player sees it after a rejoin),
npwd writes the framework field and loads the character again on QBCore and Qbox, and without a phone script the
framework field changes (`charinfo.phone`, `users.phone_number`). Phones that keep numbers in their own way
(gksphone, qs-smartphone, yseries, okokPhone, roadphone, high-phone, 17mov, jpr) make `Numbers` return
`false, 'unsupported', resource` until you add the `phoneNumber` hook: `{ get = fn(playerId), taken = fn(number),
set = fn(playerId, number, old), check = fn(playerId, current), relog = true }` (only `set` is required). Reasons:
`offline`, `invalid`, `taken`, `nophone` (lb-phone: no phone equipped), `unsupported`, `none`, `failed`.

| | Notify | Mail | Message |
| --- | --- | --- | --- |
| fn_phone | yes | yes, offline too | yes |
| lb-phone | yes | yes, offline too | yes |
| npwd | yes | no | yes |
| qb-phone | yes | yes, offline too | no |

When a function returns `false`, the player did not get it on a phone, so show it your own way:

```lua
if not FN_BRIDGE.PHONE.Notify(source, { title = 'Store', body = 'Your order has arrived' }) then
    FN_BRIDGE.NOTIFY.Notify(source, 'Your order has arrived', 'success')
end
```

## FN_BRIDGE.HOUSING (server)

| Function | Args | Returns |
| --- | --- | --- |
| `Running` | none | housing resources found, in order (`'hook'` first when you added one) |
| `List` | `playerId`, `key` (optional), `{ keys = true }` (optional) | up to 20 homes the character owns: `{ id, label, sub, coords = { x, y, z, w }, enter, owner, keys }`; with `keys = true` also the homes they hold a key to |
| `IsLocked` | `homeId` | boolean, or `nil` when that home has no lock fn_bridge can reach |
| `SetLocked` | `homeId`, `locked`, `playerId` (optional) | the new state, or `nil` |
| `ForSale` | none | homes on the market: `{ id, label, coords, price }` |
| `Starters` | none | starter apartments to pick from: `{ id, label, sub, coords, enter }`, and `true` as a second value when the framework's own character creator picks the apartment |
| `Resume` | a character from `CHARACTERS.List` | `{ event, server, args }` that puts the player back in the home they logged out in, or `nil` |
| `Prepare` | `homeId`, `key`, `coords` | `true`; call it before spawning a player at a home (esx_property needs `last_property` set) |
| `Giver` | none | `{ name, house, starter, offline }` for the script that can hand out homes, or `false` |
| `Give` | `playerId`, `home`, `key` (optional) | `true`, or `false, reason` |

`key` is the character identifier (citizenid on QB/Qbox, the ESX identifier); when left out it comes from `playerId`. Reads fn_housing first, then qb-houses, qb-apartments, qbx_properties, ps-housing, esx_property, qs-housing and bcs_housing. `owner` is `false` for a home the character only has a key to, `keys` lists the identifiers of the other key holders. `enter`, when the resource has one, is `{ event, server, args }` that puts the player inside. `coords` is `nil` when the resource keeps none. Locks work on qb-houses and bcs_housing, homes for sale come from qb-houses, ps-housing, qbx_properties and esx_property, starter apartments from qb-apartments and qbx_properties.

Any other housing script plugs in with the `housing` hook. A function is the list alone; a table can add the rest: `{ list = fn(identifier, playerId), isLocked = fn(homeId), setLocked = fn(homeId, locked, playerId), forSale = fn(), starters = fn(), resume = fn(character), prepare = fn(homeId, key, coords) }`. Return home ids with a prefix of your own so they don't clash with other scripts, and `nil` from `isLocked` for a home that isn't yours.

`Give` hands a home to a character. `home` is `{ house = id }` for a house you already created, or `{ starter = id }` for a new starter apartment in that building, plus an optional `reason` for the housing script's log. On its own it works with fn_housing (`house` and `starter`, offline too) and nolag_properties (`starter` only, offline too, by `key`; nolag gives the starter apartment set in its own config). `key` is the character identifier and comes from `playerId` when left out. `Giver` tells you up front what the running script can do: `house` and `starter` are the modes it takes, `offline` means `playerId` can be `nil`. Reasons: `none` (no script), `invalid`, `unsupported` (that mode), `offline`, `identifier`, `failed`, or what your hook returned. Any other housing script plugs in through the `giveHome` hook in `Config.Bridge`. A house you already created always goes through that hook, also with bcs_housing, nolag_properties and qs-housing, because none of them documents an export for handing a house over.

```lua
local giver = FN_BRIDGE.HOUSING.Giver()
if giver and giver.house then
    local ok, why = FN_BRIDGE.HOUSING.Give(source, { house = 'vinewood_12', reason = 'shop purchase' })
end
```

## FN_BRIDGE.VOICE

| Function | Side | Args | Returns |
| --- | --- | --- | --- |
| `Name` | both | none | `'hook'`, `'pma-voice'`, `'saltychat'`, `'yaca-voice'`, `'mumble-voip'` or `false` |
| `Mumble` | server | none | `true` when the voice runs on FiveM's own Mumble (pma-voice, mumble-voip), so scripts can use the Mumble natives (listening in, volume) |
| `SetCall` | server | `playerId`, `callId` (number or string, `nil` to leave) | boolean |
| `GetCall` | server | `playerId` | the call id, or `nil` |
| `MuteCall` | server | `playerId`, `on` | `true` when the change took |
| `CallMuted` | server | `playerId` | boolean |
| `GetRadio` | server | `playerId` | channel number, `0` or `false` |
| `SetRadio` | server | `playerId`, `channel` | boolean, `0` leaves the radio |
| `RadioCount` | server | `channel` | players on that channel |
| `AddRadioCheck` | server | `from`, `to`, `fn(playerId, channel)` | `true` when the voice script checks every channel in the range, `false` when your script has to check joins too. Channels from `from` to `to` let in only players for whom `fn` returns `true` |
| `GetRadio` | client | none | radio channel as a number, `0` when off, `false` without a voice resource |
| `SetRadio` | client | `channel` | boolean, `0` leaves the radio |
| `RadioEnabled` | client | `on` | `true`; pma-voice only lets a player talk on the radio while this is on |
| `RadioTalk` | client | `on` | `true` when push to talk on the radio started or stopped, `false` when the voice script has no such command. `setr fn_bridge:radioTalk` names the command of a modified voice script |
| `Get` | client | none | `{ name, modes = { { index, distance, name } }, range, distance, custom, cycle, radio, call }` or `nil` |
| `SetRange` | client | `index` | `true` when the talk range is now that mode |
| `SetVolume` | client | `'radio'` or `'call'`, `0..100` | `true` when the voice resource took it |
| `Ghost` | client | `on` | `true` when the change took. With pma-voice the local player then talks only to players whose `fn_ghost` state bag is `true` |

Phone calls: put every player in a call on the same `callId` with `SetCall`. fn_bridge keeps who is in which call and joins them the way the voice script wants it (a call channel on pma-voice and mumble-voip, player pairs on SaltyChat and YACA). `MuteCall` silences a player for the other side only; on pma-voice and mumble-voip the others' clients turn that player down while people standing next to them (4 m) still hear them. A player who drops leaves the call and the radio.

Radio is the primary channel. A radio item script on top (mm_radio, qb-radio) keeps working, it sees the change from the voice resource. `setr fn_bridge:voice` picks the voice script, `none` turns calls and radio off. The local client event `fn_bridge:radioTalking` (`serverId` or `nil` for yourself, `talking`) fires when someone on your channel talks (pma-voice). The local client event `fn_bridge:radioChannel` (`channel`) fires when the player's radio channel changes, whoever changed it (pma-voice, SaltyChat).

Channels can have two decimals (`101.5`) on pma-voice. Other voice scripts only take whole channels, so `SetRadio(101.5)` joins 101 there and `GetRadio` returns whole numbers.

`AddRadioCheck` guards police or EMS channels. On pma-voice it uses `addChannelCheck`, so it also stops joins from the voice script's own commands. pma-voice looks up each exact channel, so fn_bridge adds a check every 0.01 when the range spans up to 50 channels. Above that it covers only whole channels and returns `false`, because a player can still join 101.5. With the `voice` hook it goes to `radioCheck = fn(from, to, allowed)`. On SaltyChat, YACA and mumble-voip it returns `false` and only `SetRadio` checks it. A check is removed when its resource stops.

A radio script that keeps its own state (its own HUD, member list or access rules) takes over `SetRadio` with the `radio` hook on the server: `fn(playerId, channel)` returns `true` when it joined or left, `false` when it refused, or `nil` to let the voice script do it. Other scripts that set the radio (the fn_phone Radio app) then go through the radio script and its rules.

Another voice script plugs in with the `voice` hook: `{ call = fn(playerId, callId), radio = fn(playerId, channel), getRadio = fn(playerId), radioCount = fn(channel), mute = fn(playerId, on), mumble = true }` on the server (`call` and `radio` are the ones that matter, `mute` returns `true` when it muted), and `{ radioEnabled = fn(on), radioTalk = fn(on) }` on the client.

`Get`, `SetRange` and `SetVolume` work with pma-voice and SaltyChat. `custom` is set while a script overrides the range, `SetRange` then returns `false`. `cycle` is `false` when the server turned range cycling off (`voice_enableProximityCycle 0`). SaltyChat modes come from its `config.json` `VoiceRanges` and have no `name`, it has no call volume (`call` is `nil`), and its radio volume above 100% reads as 100. The local client event `fn_bridge/client/onVoiceChange` fires with the new `Get` table when the talk range changes, so a HUD doesn't have to ask every frame.

## FN_BRIDGE.WEATHER (server)

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | none | `'hook'`, `'fn_weather'`, `'Renewed-Weathersync'`, `'qb-weathersync'` or `false` |
| `Weather` | none | `'clear'`, `'rain'`, `'storm'`, `'snow'` or `'fog'`, and the raw GTA name as a second value; `nil` without a weather script |
| `Time` | none | the in-game hour 0 to 23, or `nil` |
| `OnWeather` | `cb` | `true`. `cb(kind, raw)` runs when the weather changes |
| `SetWeather` | `name` | `true` when set. `name` is a GTA weather such as `'RAIN'`. Works with fn_weather, qb-weathersync and a hook with `setWeather` |
| `SetTime` | `hour, minute` | `true` when set. Works with fn_weather, qb-weathersync and a hook with `setTime` |

Rain covers `RAIN`, `CLEARING` and `RAIN_HALLOWEEN`; storm is `THUNDER`; snow covers `SNOW`, `SNOWLIGHT`, `BLIZZARD`, `XMAS` and `SNOW_HALLOWEEN`; fog covers `FOGGY` and `SMOG`. Everything else is clear. esx_weather keeps the weather per zone on each client and has no export, so it cannot be read; plug your own script in with the `weather` hook. `nil` means no weather script, and a script that needs weather then runs its own.

## FN_BRIDGE.PREFS (client)

Player preferences that every fivenuts script shares, kept on the player's PC. A player who switches the language or streamer mode in one script gets it in the others.

| Function | Args | Returns |
| --- | --- | --- |
| `Keys` | none | `{ 'cb', 'clock', 'lang', 'motion', 'streamer', 'units' }` |
| `Get` | `key` | the value, or `nil` when the player never set it |
| `All` | none | every set value |
| `Set` | `key`, `value` | `true` when stored; `nil` clears it |

Values: `lang` (a language code, `''` follows the server), `clock` (`'24'`, `'12'`), `units` (`'auto'`, `'metric'`, `'imperial'`), `streamer`, `motion` (reduce motion), `cb` (colour blind palette) as booleans, `gfx` (graphics mode the player picked: `'high'`, `'mid'`, `'low'`, no value means `'high'`). Each script checks the values it reads. A change fires the local client event `fn_bridge:prefs` (`key`, `value`).

| Function | Args | Returns |
| --- | --- | --- |
| `GetChar` | `key`, `default` | your script's value for the current character, or `default` |
| `SetChar` | `key`, `value` | `true` when stored; `nil` clears it |

`GetChar` and `SetChar` keep values on the player's PC per script and per character (`<resource>:<charId>:<key>`), for things like a radio preset or favourite emotes. `key` is up to 64 letters, digits, `_`, `.` or `-`, and a value up to 4 KB as JSON. Before a character loads they return `default` and `false`. The local client event `fn_bridge:charPrefs` (`charId`) fires when the player picks a character, so read your values again there.

## FN_BRIDGE.RADIAL (client)

| Function | Args | Returns |
| --- | --- | --- |
| `Add` | `{ id, icon, label, onSelect }` | `true` when a radial menu took it |
| `Remove` | `id` | `true` when removed |

Adds an entry to the radial menu the server runs: fn_hud, then qb-radialmenu, then ox_lib. `id` is yours and `Add` with the same `id` replaces the entry. `icon` is a Font Awesome name (`'walkie-talkie'`). Entries come back when the menu restarts and go away when your resource stops.

## FN_BRIDGE.HUD (client)

| Function | Args | Returns |
| --- | --- | --- |
| `SetStatus` | `id`, `{ value, icon, tone, steps }` | `true` when the HUD shows it |
| `ClearStatus` | `id` | `true` when removed |

Shows a small bar next to hunger and thirst in fn_hud, for a status of your script such as driver fatigue. `value` is 0 to 100, `icon` a Font Awesome name (`'bed'`) and `tone` one of `normal`, `warn`, `danger` or `critical` (red and pulsing). `steps` (0 to 10, optional, 1.7.24+) splits the bar into that many levels. `id` is yours, up to 32 letters, digits, `_`, `.` or `-`, and `SetStatus` with the same `id` updates the bar. fn_hud shows up to 4 bars. Bars come back when fn_hud restarts and go away when your resource stops. Without fn_hud both return `false`, so keep your own fallback (a notification). The bar only shows something, so never let a script read it back as a fact.

## FN_BRIDGE.EMOTE (client)

| Function | Args | Returns |
| --- | --- | --- |
| `IsPlaying` | none | `true` while the player plays an emote |
| `Cancel` | none | `true` when it stopped an emote |

Works with fn_emotes, rpemotes-reborn, rpemotes, scully_emotemenu and dpemotes forks that kept the rpemotes exports. Without any of them both return `false`. A hands up key can call `Cancel` first and raise hands only when it returns `false`.

## FN_BRIDGE.GAME (client)

Game actions without game natives, so a script runs on FiveM, on AmericasM and later on another game with only a new provider. `Map()` and `GetVehicleHealth()` work on the server; every other function is client only and logs and returns `false` on the server.

| Function | Args | Returns |
| --- | --- | --- |
| `Map` | none | map key for config tables keyed by map, `'gta5'` today |
| `GetVehicleHealth` | `vehicle` (server only) | `body, engine`, or `nil` without a vehicle. Where the game cannot read them it logs once and returns `1000.0, 1000.0` (undamaged) |
| `ModelExists` | `model` (name or hash) | `true` when the game has it |
| `LoadModel` | `model, timeout?` (ms, default 10000) | hash, or `nil` when it is missing or did not load (the request stays, release it with `ReleaseModel` if you give up) |
| `IsModelLoaded` | `model` (name or hash) | `true` when it is loaded now. Never requests it |
| `ReleaseModel` | `model` | none |
| `GetModelSize` | `model` | `min, max` vectors |
| `SpawnPed` | `model, coords, opts?` | ped handle or `nil` |
| `SpawnObject` | `model, coords, opts?` | object handle or `nil` |
| `GetClothingCollections` | `ped` | the names of the clothing packs this ped can wear. `''` is the first one from the game |
| `CountClothing` | `ped, kind, slot, collection, number?` | how many pieces the pack has in that slot, or how many textures the piece has when you give `number`. `kind` is `'component'` or `'prop'` |
| `ClothingNumber` | `ped, kind, slot, collection, number` | the number the piece has for `SetComponent` and `SetProp`, where all packs are counted together. `nil` when the pack has no such piece |
| `WearClothing` | `ped, kind, slot, collection, number, texture` | `true` when the piece is on. It waits up to 1.5 s for the files. `number` counts from 0 inside the pack, so another pack does not change it |
| `SpawnWeapon` | `weapon, coords, opts?` | A gun as an object, for example on a player's back. `opts.components` (list of components), `opts.tint`, and `opts.body` for a component that is a whole gun and replaces the model. Object handle or `nil` |
| `SpawnVehicle` | `model, coords, opts?` | vehicle handle or `nil` |
| `ClonePed` | `ped, opts?` | ped handle, or `nil` when the source ped or the clone does not exist |
| `DeleteEntity` | `entity` | `true` when it existed |
| `SetEntity` | `entity, opts` | `true` |
| `AttachEntity` | `entity, target, { bone?, boneIndex?, offset?, rot?, detachWhenDead?, soft?, collision?, isPed?, vertex?, fixedRot? }` | none |
| `DetachEntity` | `entity, { dynamic?, collision? }` | none |
| `GetBoneCoords` | `ped, bone, offset?` | vector |
| `GetClothing` | `ped` | `{ components = { [slot] = { drawable, texture, palette } }, props = { [slot] = { drawable, texture } } }` |
| `GetComponent` / `SetComponent` | `ped, slot` / `ped, slot, drawable, texture?, palette?` | `drawable, texture, palette` / none |
| `GetProp` / `SetProp` | `ped, slot` / `ped, slot, index, texture?, attach?` | `drawable, texture` / none. An index below 0 clears the slot |
| `ClearProps`, `ResetClothing` | `ped` | none |
| `RandomClothing` | `ped, props?` | none |
| `PlayScenario` | `ped, name, { coords?, heading?, duration?, enter?, sitting? }` | none |
| `IsInScenario` | `ped` | boolean |
| `LoadAnimDict` | `dict, timeout?` (ms, default 5000; `0` only requests it and returns at once) | `true`, or `false` when it did not load |
| `IsAnimDictLoaded` | `dict` | `true` when it is loaded now. Never requests it |
| `ReleaseAnimDict` | `dict` | none |
| `PlayAnim` | `ped, dict, clip, { flag?, duration?, blendIn?, blendOut?, rate?, timeout?, release? }` | `true`, or `false` when the dictionary did not load. The dictionary stays loaded unless `release = true` |
| `StopAnim` | `ped, dict, clip, blendOut?` | none |
| `IsPlayingAnim` | `ped, dict, clip, flag?` | boolean |
| `IsFighting` | `ped` | `true` with any weapon in hand or in a fist fight |
| `IsSwimming` | `ped` | boolean |
| `SetWeaponTint` | `ped`, `weapon`, `tint` | The colour of a weapon the ped has. `nil` or `0` brings back the normal one |
| `WeaponTakesComponent` | `weapon`, `component` | `true` when the weapon takes this component |
| `SetWeaponComponent` | `ped`, `weapon`, `component`, `on` | Puts the component on a weapon the ped has, `on = false` takes it off |
| `ClearTasks` | `ped, immediately?` | none |
| `LoadClipSet` | `clipset, timeout?` (ms, default 5000) | `true`, or `false` when it did not load |
| `ReleaseClipSet` | `clipset` | none |
| `SetWalkStyle` | `ped, clipset or nil, blend?` | `true` when the walk style is set or reset, `false` when the clipset does not load. `nil` resets it |
| `CreateCamera` | `{ coords?, rot?, fov?, name?, active?, keep? }` plus any `SetCamera` option | camera handle or `nil` |
| `SetCamera` | `cam, { coords?, rot?, fov?, pointAt? (vector or entity), pointOffset?, attach? = { entity, offset?, rot?, hard?, relative? }, active? }` | none |
| `InterpolateCamera` | `to, from, ms, easeCoords?, easeRot?` | none |
| `RenderCameras` | `render, easeMs?, opts?` (`ease` forces the interpolation flag, default `easeMs > 0`; `allThreads = false` lets a stop request respect other script threads, default true) | none |
| `DestroyCamera` | `cam, opts?` (`allThreads = true` destroys it even when another script thread owns it, default false) | none |
| `ShakeCamera` | `cam or nil, name or nil, amplitude?, instant?` | none. `nil` cam shakes the gameplay camera, `nil` name stops it, at once unless `instant` is `false` |
| `SetFocus` | `coords`, `entity` or `nil` | none. `nil` clears it |
| `LoadCollision` | `coords` | none |
| `BlurIn` / `BlurOut` | `ms?` | none. `BlurIn` does nothing when the player picked the `'low'` graphics mode |
| `SetGraphics` | `{ shadows? (0.0 to 1.0, shadow range), near? (objects cast shadows only up close), sampling? (shadow sample type), lights? (`false` drops far vehicle lights), models? (`false` lowers the ped and traffic model budget) }` or `nil` | none. `nil` gives the game its own values back |
| `GetFrameCount` | none | number of the current frame |
| `GetScreenSize` | none | `{ w, h }` in pixels |
| `FadeOut` / `FadeIn` | `ms?, wait?` | none. `wait` blocks until the fade ends |
| `HideHudThisFrame` | none | none, call it every frame |
| `PlayScreenEffect` / `StopScreenEffect` | `name, duration?, loop?` / `name or nil` | none |
| `SetTimecycle` | `name or nil, strength?` | none. `nil` clears it |
| `SetTimecycleStrength` | `strength` | none. Changes the strength of the modifier already set |
| `LoadScaleform` | `name, timeout?` | handle, or `nil` when it does not load in time (default 5000 ms) or the game has no scaleforms |
| `DrawScaleform` | `handle` | none. Draws it full screen for this frame, call it every frame |
| `ReleaseScaleform` | `handle` | none |
| `SetWaypoint` / `GetWaypoint` | `coords or nil` / none | none / vector or `nil` |
| `AddBlip` | `coords or entity, { sprite?, colour?, scale?, display?, shortRange?, alpha?, flash?, route?, routeColour?, radius?, label?, keep? }` | blip handle or `nil` |
| `SetBlip` | `blip, opts` (same keys) | none |
| `RemoveBlip` | `blip` | none |
| `GetBlips` | `sprite` | List of every blip with that sprite, own or not. Empty when the platform cannot list blips |
| `GetBlipCoords` | `blip` | `vector3`, or `nil` when the platform cannot read it |
| `GetStreetName` | `coords` | `street, crossing or nil` |
| `GetZoneName` | `coords` | zone code or `nil` |
| `PlaySound` | `name, set, { coords?, range?, entity?, network?, flag? }` | none |
| `DisableControls` | `{ controls }` or `'all'`, `group?` | none, call it every frame |
| `GetControlLabel` | `control, group?` | `t_` and the name of the key the player has bound, such as `t_E`, `t_Shift`, `t_Space` or `t_LMB`. A button without a name keeps the code from the game, such as `b_130`. `nil` when the platform cannot read it |
| `SetClock` | `hour, minute?, second?`, or `nil` to give the clock back | none |
| `Raycast` | `from, to, flags?, ignore?, radius?, waitMs?, options?` (waitMs runs an async probe and yields up to waitMs for the result; call it from a thread; options are the probe's ignore options, 7 by default) | `hit, coords, normal, entity` |
| `DrawLine` | `from, to, r?, g?, b?, a?` | none |
| `GiveWeapon` | `ped, weapon?` | none. No weapon empties the hands |
| `SeatPed` | `ped, vehicle, seat?` | none. Seat -1 is the driver |
| `SetVehicleLook` | `vehicle, { colors?, rgb?, rgb2?, plate? }` | none |
| `SpinWheels` | `vehicle, speed` in metres per second | none |
| `SetAnimSpeed` | `ped, dict, name, rate` | none |
| `ShootBetween` | `from, to, weapon, shooter?` | `true` when a shot was drawn. It never hurts anyone |
| `PlayParticle` | `coords, asset, name, scale?` | `true` when the effect started. Only this player sees it |
| `SetVehicleSpeedLimit` | `vehicle, kmh or nil` to lift it | `true`, or `false` for boats, aircraft and trains, which keep their own speed. The game drops the limit when the vehicle changes hands, so set it when the driver sits down |

Spawn and entity `opts`: `heading` (else the coords' `w`), `network`, `timeout` for the model, `frozen`, `invincible`, `calm` (ignores the world), `noFlee`, `ragdoll`, `keepTask`, `visible`, `alpha` (`false` resets it), `collision`, `keepPhysics`, `health`, `mission`, `ground`, `rotation`, `offset` (place by the model's corner, not its centre), `scenario` for peds, `scriptHost` for peds and vehicles (a vehicle follows `network` unless it is set). Peds, objects, vehicles, blips and cameras made here are removed when the resource that made them stops; pass `keep = true` to keep one. A model that does not exist or does not load returns `nil`, so check the handle.

`setr fn_bridge:game "auto"` picks the provider; `auto` means `gta5`, which covers FiveM and AmericasM. On AmericasM a few actions have no game function yet (spawning, clothing reads, blur, waypoints, frontend sounds): they log once and do nothing, and spawns return `nil`. Keep coordinates and models in config tables keyed by `GAME.Map()` so another map only needs new data.

## FN_BRIDGE.DEATH

| Function | Side | Args | Returns |
| --- | --- | --- | --- |
| `GetState` | server | `playerId` | `'alive'`, `'down'` (last stand) or `'dead'` |
| `GetState` | client | none | the same for the local player |
| `IsDown` | both | `playerId` on the server | `true` when not `'alive'` |
| `Revive` | server | `playerId` | how the player was revived (`'hook'`, a resource name, `'bridge'`) or `false` |
| `SetFlag` | server | `playerId`, `on` | `true` when the framework flag was written |
| `Reviver` | server | none | the resource `Revive` goes to, or `false` for the built-in revive |
| `Ambulances` | server | none | ambulance scripts running next to yours: a death provider, `'hook'` for a `revive` hook, esx_ambulancejob, qb-ambulancejob, qbx_medical, wasabi_ambulance, ars_ambulancejob, ak47_ambulancejob |
| `Provide` | both | `impl` or `nil` | `true` when registered |
| `SetArena` | server | `playerId`, arena id (number or string) or `false` | `true` when set |
| `InArena` | both | `playerId` on the server | the arena id, or `false` |

Without a provider, `GetState` reads QBCore and Qbox metadata (`inlaststand`, `isdead`), then state bags (`inlaststand`, `laststand`, `isDown`, `down` mean down; `isDead`, `IsDead`, `isdead`, `dead`, `Dead` mean dead), then the ped's health. That covers esx_ambulancejob, qb-ambulancejob, qbx_medical, ox_core and most paid ambulance scripts without an adapter.

`Revive` asks, in order: the provider, the calling script's `Config.Bridge.revive(playerId)` hook, qbx_medical, qb-ambulancejob, esx_ambulancejob, and last a plain resurrect in place. It then clears the framework flag.

`SetFlag` writes the flag other scripts and character screens read: QBCore and Qbox metadata `isdead` (and clears `inlaststand`), ESX `users.is_dead` when the column exists, the `isDead` state bag (ox_core saves it to `characters.isDead`) and the `dead` state bag, which ox_inventory reads to keep its inventory closed.

A player marked with `SetArena` is in a minigame. Their deaths fire the server event `fn_bridge/server/arenaDied` (`playerId`, `{ state, killer, weapon, coords, cause, arena }`) and nothing else: no `fn_bridge/server/playerDied` and no client `fn_bridge:deathChanged`. The client reads the flag from the `fn_arena` state bag; a client that writes that bag itself gets it set back by the server.

The mark belongs to the script that set it and goes away when that script or fn_bridge stops, or when the player leaves. Each change fires the server event `fn_bridge/server/arenaChanged` (`playerId`, arena id or `false`). fn_inventory blocks items for a marked player. On ox_inventory fn_bridge turns the game's weapon wheel on for the match, so ox_inventory does not take away weapons given by your script.

A death script that owns the whole flow registers itself with `Provide({ GetState = fn, Revive = fn })` on the server (`GetState(playerId)`) and `Provide({ GetState = fn })` on the client. Every `GetState`, `IsDown` and `Revive` call then goes to it. The registration ends when that resource stops.

```lua
-- a script with its own revive, for any ambulance resource fn_bridge does not know
Config.Bridge = {
    revive = function(playerId)
        TriggerClientEvent('my_ambulance:revive', playerId)
    end,
}
```

## FN_BRIDGE.MEDIA (server)

| Function | Args | Returns |
| --- | --- | --- |
| `Ready` | `opts` | `true` when a screenshot resource and an upload host are both there |
| `Missing` | `opts` | list of what is missing: `'capture'` and/or `'token'` |
| `Capturer` | none | `'screencapture'`, `'screenshot-basic'` or `false` |
| `Provider` | `opts` | `'fivedock'` (API token), `'fivedock-agent'` (the fivedock resource, no token) or `false` |
| `Capture` | `playerId`, `opts` | the player's screen as a `data:image/...;base64,` string, or `false` |
| `Upload` | `dataUrl`, `opts` | `url, fileId`, or `false`. Takes `data:image/`, `data:video/` and `data:audio/` |
| `Shot` | `playerId`, `opts` | `Capture` then `Upload`: `url, fileId`, or `false, 'capture' or 'upload'` |
| `Delete` | `fileIds`, `opts` | deletes uploaded files (needs a token), returns how many requests went out |
| `IsUrl` | `url` | `true` for a plain `https://` URL that is safe to show in a UI |

Files go to [fivedock.dev](https://fivedock.dev). All fields of `opts` are optional: `token` (falls back to `set fn_bridge:upload_token`; without any token the `fivedock` agent resource uploads, when it runs), `encoding` (`'webp'`, `'jpg'`, `'png'`), `quality` (0 to 1), `name` (file name prefix), `folder`, `timeout` and `uploadTimeout` in ms. The screenshot holds the game picture only, without any NUI, so hide the radar and HUD on the client first. Calls wait for the host, so run them in a thread.

```lua
local opts = { token = Config.Upload.token, name = 'myscript', folder = 'myscript' }
if not FN_BRIDGE.MEDIA.Ready(opts) then return print(table.concat(FN_BRIDGE.MEDIA.Missing(opts), ', ')) end
local url, file = FN_BRIDGE.MEDIA.Shot(source, opts)
if url then
    -- save url, keep file to call Delete later
end
```

## FN_BRIDGE.DISCORD (server)

| Function | Args | Returns |
| --- | --- | --- |
| `Notify` | `target`, `kind`, `data` | `true`, or `false` and `'input'`, `'nobot'`, `'nodiscord'`, `'limit'` or `'failed'` |

- `target`: a server id, a character id or `'discord:<id>'` (for a player who was just dropped). Offline characters work on Qbox (`users.discord`) and with fn_admin.
- `kind`: `'loan_due'`, `'loan_overdue'`, `'business_idle'`, `'base_raid'`, `'base_upkeep'`, `'coins_added'`, `'jail_sentence'`, `'community_service'` (`amount` is the actions left), `'community_service_end'` (needs no `data`), `'comeback'` (`amount` is the coins that wait for a returning player), `'ban_temp'` or `'ban_perm'`. `data`: `amount` (whole number), `at` (unix time)
  and `name` (up to 64 characters). FiveBot writes the message in the player's server language.
- The DM goes through FiveBot (`fivebot_bridge`). Without it, `Notify` returns `false, 'nobot'` and does nothing else.
- One character gets each kind at most once a day, `business_idle` once every 3 days and `base_raid` once every 30 minutes. `coins_added`, `jail_sentence`, `community_service`, `community_service_end`, `ban_temp` and `ban_perm` go out every time. The two community service kinds and `comeback` need fn_bridge 1.7.40. FiveBot adds its own limits
  and a button that turns the DMs off.
- Also an export: `exports.fn_bridge:DiscordNotify(target, kind, data)`.

## FN_BRIDGE.HTTP (server)

For scripts that answer web requests with `SetHttpHandler`. The server owner turns the gate on with
`set fn_bridge:tunnel` (see [PROTECTION.md](PROTECTION.md)), and every script that asks `Origin` follows it.

| Function | Args | Returns |
| --- | --- | --- |
| `Origin` | `address`, `headers` | the caller's address, or `nil` when `fn_bridge:tunnel` is on and the request did not come through the tunnel or a listed proxy. Behind one it reads the last `X-Forwarded-For` entry, then `CF-Connecting-IP` |
| `Tunnel` | none | `true` when `fn_bridge:tunnel` is on |
| `Header` | `headers`, `name` | a header value, ignoring case |

```lua
SetHttpHandler(function(req, res)
    local ip = FN_BRIDGE.HTTP.Origin(req.address, req.headers)
    if not ip then
        res.writeHead(403)
        return res.send('')
    end
    -- rate limit by ip, answer the request
end)
```

Pass `req.address` and `req.headers`, not `req` itself: the request carries functions, and functions are slow to
send to another resource.

## FN_BRIDGE.PHOTOS

One place for photos of everything players can buy. How the owner adds them is in [_INSTALL.md](_INSTALL.md#photos).
A photo has a kind and a key, always in lower case:

| Kind | Key |
| --- | --- |
| `vehicles` | `<model>`, and `<model>/00` to `<model>/23` for a turn of 24 frames |
| `weapons` | `<weapon>`, for example `weapon_pistol` |
| `skins` | `<skin>` |
| `clothes` | `<m or f>/<part>/<collection>/<number>_<texture>`. The number counts within the collection, game clothes are in `base`. Let `Clothes` build it |

Both sides:

| Function | Args | Returns |
| --- | --- | --- |
| `Url` | `kind`, `key` | the address, or `nil` when there is no such photo |
| `Vehicle` | `model` | your photo, or the picture from docs.fivem.net when there is none. A car from a pack has none there either, so the page still needs a placeholder |
| `Frames` | `model` | `24` when the whole turn is there, otherwise `0` |
| `List` | `kind`, `part` | a set `{ [name] = true }` of the photos there are, or `nil` when there are none. `clothes` needs `part`, for example `m/jbib`, and its names are `<collection>/<number>_<texture>` |
| `Template` | `kind` | an address with `{key}` in it, for a page that shows many photos, or `nil` |
| `Key` | `kind`, `key` | the key in lower case, or `nil` when it is not valid |
| `Clothes` | `sex`, `slot`, `id`, `collection`, `number`, `texture` | a clothes key. `slot` is `component` or `prop`, `id` is the game id |

Server only:

| Function | Args | Returns |
| --- | --- | --- |
| `Save` | `kind`, `key`, `base64` | `true` when the webp is on the disk. Check who sent it and what is inside before you call it |
| `Missing` | `kind`, `keys` | the keys from the list that have no photo yet |
| `Kept` | `part` | one string with the names of the clothes photos already saved for that part, for example `m/jbib`, with spaces between them. It also works when the server has no https address |

```lua
local photo = FN_BRIDGE.PHOTOS.Url('weapons', 'weapon_pistol')
local frames = FN_BRIDGE.PHOTOS.Frames('sultan')
for i = 0, frames - 1 do
    local frame = FN_BRIDGE.PHOTOS.Url('vehicles', ('sultan/%02d'):format(i))
end

local have = FN_BRIDGE.PHOTOS.List('clothes', 'm/jbib')
local key = FN_BRIDGE.PHOTOS.Clothes('m', 'component', 11, '', 15, 0)
SendNUIMessage({ action = 'grid', photos = have, template = FN_BRIDGE.PHOTOS.Template('clothes') })
```

On the client the first call for a kind (for clothes: for a part) asks the server for the list and waits for the answer,
so call it in a thread. After that the list is in memory. Until the server has any photo, nothing is asked.
When new photos arrive, the list is read again on the next call.

## FN_STUDIO

A photo studio for admin tools. It puts the camera on an object or a ped, takes the photo on two backgrounds and cuts the background out. Load it in `shared_scripts` after the bridge, and add the script to the page of your resource:

```lua
shared_scripts { '@fn_bridge/import.lua', '@fn_bridge/studio.lua' }
```

```html
<script async src="https://cfx-nui-fn_bridge/web/studio.js"></script>
```

Server. `Open` starts a session for one admin and returns a token. Without an open session no photo is accepted. `may` is checked again with every part, `allow` checks the name, and `save` gets the finished webp file as base64.

```lua
local token = FN_STUDIO.Open(source, {
    may = function(src) return FN_BRIDGE.HELPER.IsAdmin(src) end,
    allow = function(name) return FN_BRIDGE.PHOTOS.Key('clothes', name) == name end,
    save = function(name, b64) return FN_BRIDGE.PHOTOS.Save('clothes', name, b64) end,
})
local result = FN_STUDIO.Part(source, token, name, i, n, part)
local saved = FN_STUDIO.Close(source, token)
```

`Part` returns `{ ok = true }`, or `{ ok = false, err = 'denied' | 'bad' | 'image' | 'upload' }`. A session ends after 15 minutes without a photo and when the admin leaves.

Client. Call these from a thread. `Start` hides the player and moves the camera to `FN_STUDIO.BASE`, `Stop` brings everything back, also when the resource stops.

| Call | Returns |
|---|---|
| `FN_STUDIO.Start()` | nothing |
| `FN_STUDIO.Shoot({ name, centre, eye, size, fov, px, settle, bare, minus })` | the image as base64, or `nil` and the reason, then `true` when the edge of the frame cuts the object |
| `FN_STUDIO.Upload(send, name, b64)` | `true`, or `false` and the reason. `send(name, i, n, part)` passes one part to your server callback |
| `FN_STUDIO.Stop()` | nothing |

`bare = true` only remembers the frame. The next photo with `minus = true` keeps what is new since that frame, for example a jacket without the body.

## Added in 1.9

Everything below came with fn_mdt, fn_business and fn_crime. The same rules hold: nothing throws, missing things come back as `false`, `0` or `{}`, and `FN_BRIDGE.IsSupported(namespace, key)` is `false` where a function is only a stub on this server. Each part says what it reads and which hook replaces it. Hooks are registered with `FN_BRIDGE.Provide(key, value)` (also `exports.fn_bridge:Provide`), a script's own `Config.Bridge[key]` wins over them, and they end when the providing resource stops.

### FRAMEWORK (server)

| Function | Args | Returns | SQL |
| --- | --- | --- | --- |
| `GetJobGrades` | `jobName` | array of `{ grade, name, label, salary, isBoss }` sorted by grade, `{}` for an unknown job | yes |
| `GetJobOffline` | `identifier` | `{ name, label, grade, grade_name, grade_label, isBoss }` saved for that character, online or not, or `false` | yes |
| `CreateJob` | `name`, `label`, `grades`, `opts` | `true, 'live'` or `true, 'restart'` (saved, the framework sees it after a restart), or `false, error` | yes |
| `SetJobGrades` | `name`, `grades`, `opts` | `true, 'live' or 'restart'`, or `false, error` (replaces every grade, salaries included) | yes |
| `DeleteJob` | `name`, `opts` | `true, 'live' or 'restart'`, or `false, error` | yes |
| `GetPlayerJobs` | `playerId` | array of `{ name, label, grade, grade_label, isBoss, active }`; one entry (the current job) where the server has no multijob | maybe |
| `SetActiveJob` | `playerId`, `jobName` | boolean, `false` when the player does not hold that job | maybe |
| `AddPlayerJob` | `playerId` or `identifier`, `jobName`, `grade` | boolean. Adds the job next to the others (Qbox, ps-multijob, `multijob` hook). Without multijob it is `SetJob` | maybe |
| `GetGangs` | none | map of gang name to `{ name, label, grades }`, like `GetJobs` | maybe |
| `GetGangMembers` | `gangName`, `options` | like `GetJobMembers` | yes |
| `SetGang` | `playerId` or `identifier`, `gangName`, `grade` | boolean, online or offline, checks the gang exists | maybe |
| `RemoveGang` | `playerId` or `identifier`, `gangName` (optional) | boolean | maybe |
| `CreateGang` | `name`, `label`, `grades`, `opts` | `true, 'live' or 'restart'`, or `false, error` | yes |
| `DeleteGang` | `name`, `opts` | `true, 'live' or 'restart'`, or `false, error` | yes |
| `GetInsurance` | `identifier` | `{ active, plan, expires, cover }` from the `insurance` hook, or `false`. `cover` (0 to 1, optional) is the share of a hospital bill the plan pays | no |
| `SetCharacter` | `identifier`, `{ dateOfBirth, sex, nationality }` | boolean. Online or offline, any field may be left out, `sex` is `'m'` or `'f'`, `dateOfBirth` is stored as given (the format your framework uses). ESX writes `users.dateofbirth`/`sex` and `nationality` when that column exists; QBCore and Qbox write `charinfo.birthdate`/`gender`/`nationality`. ox_core, vRP and standalone: `IsSupported` is `false` | no |

- `grades` is an array of `{ grade, name, label, salary, isBoss }`. `grade` starts at `0`; ox_core numbers its grades from `1` in the order given, and `GetJobGrades` returns them that way. `SetJob` with grade `0` on ox_core gives grade `1`. `opts` for `CreateJob`: `{ type, defaultDuty, offDutyPay, whitelisted, persist }`, all optional; the others take `{ persist }`. `persist = false` keeps the change in memory only on QBCore and Qbox (ESX and ox_core always save to the database). Errors: `'exists'`, `'unknown'`, `'invalid'`, `'unsupported'`, `'failed'`, or the framework's own message.
- Where jobs live: ESX tables `jobs` and `job_grades` (live when ESX has `RefreshJobs`, else `'restart'`), Qbox `CreateJob`/`RemoveJob` and QBCore `AddJob`/`UpdateJob`/`RemoveJob` in memory plus fn_bridge's own `fn_bridge_groups` table, replayed at every start (a job in this table wins over the same job in `shared/jobs.lua`; delete its row to go back to the file), ox_core groups (`CreateGroup`, grades in `ox_group_grades`). vRP and standalone: `IsSupported` is `false` for the create, grade and delete functions.
- **Gangs.** QBCore and Qbox use their gangs. ESX uses the `hiddenjob` pattern when `users.hiddenjob` exists (a second ESX job on `xPlayer.hiddenjob`, set with `setHiddenJob`): gangs are then ESX jobs and `CreateGang` is `CreateJob`. Anything else: the `gang` hook for reading and `FRAMEWORK.SetGang` / `FRAMEWORK.RemoveGang` overrides for writing. `GetGang` now asks the `gang` hook first. `Supports('gangs')` follows all of this.
- **Duty.** `CheckJobDuty` asks the `duty` hook first (`function(playerId) return boolean end`) and `SetJobDuty` asks the `setDuty` hook first (`function(playerId, on) return boolean end`), for servers where a job core counts duty. Give both, so the change and the check read the same place. A hook that returns `nil` hands that player back to the framework.
- **Multijob.** Qbox natively, ps-multijob when it runs, else the `multijob` hook: `{ list = function(playerId) end, set = function(playerId, job) end, add = function(target, job, grade) end }`. `Supports('multijob')` is `true` only with one of these, so a staff panel knows whether a second job can be added next to the main one. `Supports('gangs')` is also `true` when a `gang` hook is registered. `Supports('salary')` is `true` on ESX, QBCore and Qbox, where each grade keeps a salary the framework pays out; ox_core and vRP grades have none.

Events (server, `AddEventHandler`):

| Event | Args |
| --- | --- |
| `fn_bridge/server/onGangChange` | `playerId`, `gang`, `lastGang` (same shape as `GetGang`, `false` for none) |
| `fn_bridge:characterDeleted` | `identifier`, `playerId` (or `nil`), fired after the row is gone: `CHARACTERS.Delete`, esx_multicharacter, qb-multicharacter, Qbox, ox_core |
| `fn_bridge:nameChanged` | `identifier`, `firstName`, `lastName`, `playerId` (after `FRAMEWORK.SetName`) |

### JAIL (server)

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | none | `'hook'`, the jail resource, or `false` |
| `Send` | `playerId`, `minutes`, `opts` | boolean, error |
| `Release` | `playerId`, `opts` | boolean, error |
| `Get` | `playerId` | `{ minutes, reason }` (minutes left, `reason` may be `nil`), or `false` when free |
| `GetOffline` | character identifier | `{ minutes }` for a character who is not loaded (character select), or `false` |
| `CommunityService` | `playerId`, `actions`, `opts` | boolean, error; `actions = 0` ends it |

`opts`: `{ reason, by }`, `by` is the officer's server id. Reads fn_jail first, then qb-prison, xt-prison (Qbox), pickle_prisons, esx_jail and esx-qalle-jail, community service from fn_jail (when it has the `CommunityService` export), then esx_communityservice. pickle_prisons only takes sentences from an officer's client, so it needs `by`. Errors: `'offline'`, `'none'`, `'officer'`, `'unsupported'` (`Release` on pickle_prisons, which has no release API), `'failed'`. `IsSupported('JAIL', 'Release')` is `false` when the picked adapter cannot release, `IsSupported('JAIL', 'CommunityService')` when nothing on the server takes community service. Hooks: `jail` = `{ send = fn(playerId, minutes, opts), release = fn(playerId, opts), get = fn(playerId), offline = fn(identifier) }`, `communityService` = `function(playerId, actions, opts)`.

### VEHICLES (server)

| Function | Args | Returns |
| --- | --- | --- |
| `Impound` | `plate`, `{ fee, reason, until, depot, by }` | boolean, error. Marks the car impounded in the garage table (qb-garages and Qbox `state = 2`, `depotprice`; jg/cd `impound` columns; ESX `stored`/`pound`), deletes it from the world when it is out. `until` is a unix time |
| `JobColumn` | none | the column that marks a company car (`owned_vehicles.job` on ESX), or `false` |
| `ListJob` | `jobName` | array of vehicles owned by that job, `{}` without a job column |
| `SetJob` | `plate`, `jobName` or `false` | boolean, `false` without a job column |

Release from the impound with `SetState(owner, plate, 'garage')`. The garage tables keep only the fee (and `depot` as the garage where it has a column), so keep `reason` and `until` in your script; the hook gets them. Hook `impound` = `function(plate, opts, vehicle) return boolean end` for a garage script fn_bridge does not read. On ox_core an impounded car reads as `state = 'garage'` with `garage = 'impound'`.

### SOCIETY (server)

| Function | Args | Returns |
| --- | --- | --- |
| `AddMoney`, `RemoveMoney` | `societyName`, `amount`, `reason` | as before, `reason` is new and optional |
| `Transfer` | `from`, `to`, `amount`, `reason`, `marker` | boolean, both sides or neither. `marker` = `{ table, key, id, column, from, to }` changes one row of your own table (`column` from `from` to `to`, where `key` = `id`) in the same write, so a crash can never leave the money moved and the row unchanged. Only the built-in `fn_society` table can do that. With any other society resource a call with `marker` returns `nil` and moves nothing |
| `Watch` | `societyName`, `on` | `true`; while on, changes made by other resources fire `onSocietyChange` with reason `'external'` (checked every 10 s) |
| `GangAccount` | `gangName` | account name, `dirty` (boolean) |
| `GetGangMoney` | `gangName` | number |
| `AddGangMoney`, `RemoveGangMoney` | `gangName`, `amount`, `reason` | boolean |

Event `fn_bridge/server/onSocietyChange` (`societyName`, `delta`, `balance`, `reason`, `resource`, `kind`): every change through fn_bridge, plus watched outside changes. `kind` is `'job'` or `'gang'` (then `societyName` is the gang name). `societyAccount` = `function(job) return accountName end` names a company account that does not follow the default (on esx_addonaccount, an account without the `society_` prefix); a name that already starts with `society_` is used as it is. Gang accounts: qb-management gang accounts, Renewed-Banking and qb-banking accounts named after the gang, esx_addonaccount `society_<gang>`. A qb-management without money exports (newer QBCore keeps the money in qb-banking, Qbox's qbx_management in Renewed-Banking) now falls through to qb-banking or Renewed-Banking, for job and gang accounts alike. Hook `gangAccount` = `function(gang) return accountName, dirty end` (an ESX server that keeps gang money in an addon account named after the gang returns `gang, true`).

### BILLING (server)

One address for invoices from every script.

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | none | where `Send` goes: the providing resource, `'esx_billing'`, or `false` |
| `Send` | `playerId` or `nil` (who issues it), `bill` | bill id as a string, or `false, error` |
| `List` | `identifier` | array of `{ id, from, label, amount, due, status, source }`, every source merged, newest first |
| `Pay` | `playerId`, `id` | boolean, error. `'offline'` when an esx_billing bill came from a player who isn't online, because nobody could receive the money |
| `Provide` | `impl` | `true`; same as `FN_BRIDGE.Provide('billing', impl)` |

`bill`: `{ to = identifier or job, from = job or resource, amount, label, items = { { label, amount, count } }, due }` (`due` is a unix time). `status` is `'unpaid'`, `'overdue'` or `'paid'`. Ids carry their source (`'esx_billing:12'`), so `Pay` finds the right one. A provider is `{ Send = fn(playerId, bill), List = fn(identifier), Pay = fn(playerId, id) }` with its own ids; fn_business registers itself this way. Without a provider esx_billing is used. Errors: `'none'`, `'invalid'`, `'funds'`, `'unknown'`, `'failed'`.

### COINS (server)

Premium coins from the server's coin shop, for scripts that sell something for coins.

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | none | the providing resource, `'fn_itemshop'`, or `false` |
| `Get` | `playerId` | balance, or `nil` |
| `Remove` | `playerId`, `amount`, `reason` | `true`, or `false, error` |
| `Add` | `playerId`, `amount`, `reason` | boolean |
| `Price` | `item`, `step` | price in coins, or `nil`. `item` is a SKU from `Config.Services` of fn_itemshop or a whole number (1.7.15+) |
| `Charge` | `playerId`, `item`, `ref`, `step` | `true, price`, or `false, error` (`'funds'`, `'none'`, `'invalid'`, `'suspended'`...). The same `ref` is charged once for a SKU (1.7.15+) |
| `Refund` | `playerId`, `item`, `ref`, `paid` | boolean. A SKU charge comes back by its `ref`, also when the player left (1.7.15+) |
| `Provide` | `impl` | `true`; same as `FN_BRIDGE.Provide('coins', impl)` |
| `RankPerk` | `playerId` or identifier, `perk` | the perk of the player's rank (`'charSlots'`, `'weightKg'`...), or `nil` without a rank shop (1.7.11+) |
| `JobPay` | `playerId`, `amount` | extra money for this pay from the rank perk `'jobPay'` (a percent, 100 at most), rounded down. `0` without a rank or a rank shop. Pay it next to `amount`, once per job done (1.7.39+) |
| `HasSubscription` | `playerId` or identifier, `sku` | `true` while the subscription is active, otherwise `false` (1.7.13+) |
| `Rank` | `playerId` or identifier | `{ key, label }` of the player's rank, or `nil` without a rank or a rank shop (1.7.14+) |

Without a provider the coins come from CoinStore (fn_itemshop) when it runs. Another coin shop plugs in from fn_bridge_custom with `FN_BRIDGE.Provide('coins', { Get = fn(playerId), Remove = fn(playerId, amount, reason), Add = fn(playerId, amount, reason), RankPerk = fn(player, perk), HasSubscription = fn(player, sku), Rank = fn(player), Price = fn(item, step) })`, where `Remove` returns `true` only when it took the coins. When `Name` is `false`, scripts treat coin prices as switched off. Errors: `'invalid'`, `'none'`, `'funds'`.

### CRIME (server)

Criminal organisations, for scripts that react to crime. Added in 1.7.13.

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | none | the providing resource, `'fn_crime'`, or `false` |
| `Heat` | `org` (name or id), `kind` | the organisation's new heat, `true` when a provider gives no number, or `false` |
| `Orgs` | none | `{ { name, label, tag, color } }`, or `nil` when no crime script runs |
| `Provide` | `impl` | `true`; same as `FN_BRIDGE.Provide('crime', impl)` |
| `RealPlate` | `plate` | the real plate behind a fake one, the same plate when it is not fake, or `nil` (1.7.14+) |
| `OrgOfPlate` | `plate` | label of the organisation whose car has this plate, or `nil` (1.7.14+) |
| `RealDocument` | `doc` (table) | the character id of the real owner of a forged document, or `nil` (1.7.14+) |
| `IsFakeDoc` | `serial` | `true` when the crime script made the document (1.7.14+) |
| `Seize` | `org`, `what` (`'account'`, `'base'` or `'all'`), `caseId` | `true` when the organisation lost it (1.7.14+) |
| `UnlockTablet` | `serial`, `warrant` | table with what the gang tablet holds, or `nil` (1.7.14+) |

`kind` is an event from the crime script's config, so a script never sends an amount. fn_crime has `capture`, `war`, `raid` and `bribe` in `heat.events`, and `Heat` returns `false` for an unknown kind or organisation. fn_mdt calls `Heat(org, 'bribe')` when internal affairs records an exposed bribe, and the other functions for plate readers, document scans, court seizures and cracked gang tablets. Another crime script plugs in with `FN_BRIDGE.Provide('crime', { Heat = fn(org, kind), Orgs = fn(), RealPlate = fn(plate), OrgOfPlate = fn(plate), RealDocument = fn(doc), IsFakeDoc = fn(serial), Seize = fn(org, what, caseId), UnlockTablet = fn(serial, warrant) })`.

### GOV (server)

The city treasury, for scripts that take money on behalf of the city. Added in 1.7.14.

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | none | the providing resource, `'fn_gov'`, or `false` |
| `RecordIncome` | `kind`, `amount`, `{ ref, note }` | an entry id or `true`, or `false, error` |
| `RecordExpense` | `kind`, `amount`, `{ ref, note }` | an entry id, or `false, error` |
| `Provide` | `impl` | `true`; same as `FN_BRIDGE.Provide('gov', impl)` |

`kind` is a ledger kind from the treasury script, such as `fine` for income and `fine_refund` for an expense in fn_gov. The amount is rounded to whole dollars, `ref` is cut to 64 characters and `note` to 128. fn_mdt records speed camera fines that go to another account. Without a treasury script both return `false, 'none'`. Another one plugs in with `FN_BRIDGE.Provide('gov', { RecordIncome = fn(kind, amount, data), RecordExpense = fn(kind, amount, data) })`. Errors: `'invalid'`, `'none'`, `'failed'` or the treasury script's own reason.

### LEVELING (server)

Character level and EXP, for scripts that reward players.

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | none | `'fn_leveling'`, the providing resource, or `false` |
| `Award` | `playerId`, `tier`, `reason` | EXP given (`0` when no leveling script runs or the daily limit is used up), or `false, error` |
| `AwardShared` | `players`, `tier`, `reason`, `part` | `{ [playerId] = EXP given }` for work done together (1.7.37+), or `false, error` |
| `Get` | `playerId` | `{ level, exp, levelExp, nextExp, dailyGained, dailyLimit, pending, boost, cap, vip, now }`, or `nil` |

`tier` is a name from the leveling script's config (fn_leveling has `small`, `medium`, `large`, `mission` and `heist`), so a script never sends an amount. `reason` is a short tag like `taxi:job_done`, made of `a-z 0-9 _ . :`. When fn_leveling runs, the call goes there along with the name of the calling resource. Another leveling script plugs in with `FN_BRIDGE.Provide('leveling', { Award = fn(playerId, tier, reason, resource), Get = fn(playerId) })`, or with a single function, which then only answers `Award`. Errors: `'no_character'`, `'bad_args'`.

Pass `AwardShared` the players who took part in the job, up to 32, and it pays each of them. Your script decides who took part: check it on the server, for example by distance and by what each player did. fn_leveling 1.3.0 adds a bonus for every other person, a bigger one when somebody is new, and does not count two accounts from the same computer. A player who got nothing is missing from the table. An older fn_leveling, or a hook without `AwardShared`, pays everyone the plain `Award`. A hook can answer it with `AwardShared = fn(players, tier, reason, resource, part)`.

Pass `true` as `part` (1.7.40+) for one stop of a longer job. It pays the EXP, and fn_leveling 1.4.2 does not count it towards the goal of the day. Then pay the finished job without `part`, so the whole job counts once.

### GROUP (server)

The group a player is in right now (1.7.37+), such as friends doing a job together. fn_social 1.1.0 runs the groups. Without a group script every player is alone, so you can write one code path for both.

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | none | `'fn_social'`, the providing resource, or `false` |
| `Get` | `playerId` | `{ id, leader, players, size }`, always a table |
| `Same` | `playerId`, `otherId` | `true` when both are in one group. A player online is always in one group with themself |
| `Befriend` | `who`, `other` | `true` when the two are now on each other's friends list, or `false, error` |

`players` holds the server ids of the members who are online, with `playerId` among them. `size` also counts a member who lost connection and still has a place in the group. A player without a group gets `id = false`, themself as `leader` and `size = 1`. A player who is not on the server gets `leader = false`, no `players` and `size = 0`.

`who` and `other` are each a player id or an account (`license:...`), so `Befriend` also works for somebody who is offline. It uses the character each account played last. It skips the invitation, so call it only after both players agreed to something, such as a referral code. Errors from fn_social: `'busy'`, `'unknown'` (no character of that account is known), `'self'`, `'full'`. `'none'` means no group script runs and `'failed'` means its answer was an error.

Another group script plugs in with `FN_BRIDGE.Provide('group', { Get = fn(playerId), Befriend = fn(account, otherAccount) })`. `Get` returns the table above, or `nil` for a player without a group.

```lua
local group = FN_BRIDGE.GROUP.Get(source)
for _, playerId in ipairs(group.players) do
    print(playerId, playerId == group.leader)
end
```

### STAFF (server)

| Function | Args | Returns |
| --- | --- | --- |
| `Host` | `jobName` | the resource that runs staff (hiring, schedule, payroll) for that job, or `nil` |
| `Call` | `jobName`, `exportName`, `...` | what that export returned, or `nil` without a host |

A product registers with `FN_BRIDGE.Provide('staff', function(jobName) return true end)` for the jobs it runs. When two answer `true`, fn_mdt wins. Without a host, fn_phone keeps its own Work and Service apps.

Server staff tools (bans and the admin menu) use these:

| Function | Args | Returns |
| --- | --- | --- |
| `Unban` | a ban id like `'APIAC-AB12'`, or `{ identifiers, tokens }`, then `by` | `true, ids`, or `false, 'not_found'`, `'unavailable'` or `'bad_args'` |
| `Bans` | `identifiers`, `tokens` | the active ban `{ id, name, reason, bannedBy, date, expiresAt }`, `false` when there is none, `nil` when nothing can tell |
| `Inventory` | the character `key` | the items of an offline character, the same shape as `GetInventory`, or `nil` when the inventory can't be read offline |
| `Exempt` | `playerId`, `true`, `false` or seconds | boolean. Turns anticheat checks off for that player while an admin teleports or spectates them |

`Unban`, `Bans` and `Exempt` ask the `unban`, `bans` and `exempt` hooks first, then APIAC. `Inventory` reads the database: ESX, QBCore, Qbox and ox_core with their own inventory, ox_inventory, qb-inventory, ps-inventory and fn_inventory. A timed `Exempt` does nothing while a permanent one is on, so the end of a teleport can't cut a spectate short.

### MEDIA (server)

| Function | Args | Returns |
| --- | --- | --- |
| `Ticket` | `opts` | `{ url, expires, maxSize, field }` for one upload straight from the player's client, or `false, error` |

The server asks the host for a short lived upload link, so the API token never reaches a player. The client sends a `multipart/form-data` POST with the file in `field` (`'file'`) to `url` and gets `{ data = { id, url } }` back. `opts`: `{ kind = 'video' (or 'image', 'audio'), contentType, maxSize (bytes), folder, ttl (seconds, default 900, max 3600), single (default true), token, provider }`. Needs a token (`opts.token` or `set fn_bridge:upload_token`); the fivedock agent alone cannot issue links. Errors: `'token'`, `'host'`.

### INVENTORY (server)

| Function | Args | Returns |
| --- | --- | --- |
| `RegisterStash` | `id`, `{ label, slots, weight, owner, groups }` | boolean |
| `GetStashItems` | `id` | array of items |
| `GetTrunkItems` | `plate` | array of items in the vehicle trunk. ox_inventory, qb-inventory and fn_inventory only. On ox_inventory and qb-inventory only a trunk loaded since restart, fn_inventory loads it on demand |
| `AddStashItem` | `id`, `itemName`, `count`, `metadata` | boolean |
| `RemoveStashItem` | `id`, `itemName`, `count`, `metadata` | boolean |
| `ClearStash` | `id` | boolean |
| `OpenStash` | `playerId`, `id` | boolean, opens it on the player's screen (check access in your script first) |
| `OnStash` | `prefix` (or `nil` for every stash), `cb` | `true` when hooked. `cb({ playerId, stash, action, item, count, metadata })`, `action` is `'put'` or `'take'` |
| `OnShopBuy` | `cb` | `true` when hooked. `cb({ playerId, shop, item, count, price, currency })` |
| `OnGive` | `cb` | `true` when hooked. `cb({ playerId, target, item, count })` runs before a player hands an item to another; return `false` to block it |
| `RegisterUsable` | `itemName`, `predicate`, `onUse` (or `itemName`, `handler`; `itemName`, `resourceName`, `handler` works too) | boolean |

- Stashes: ox_inventory and qb-inventory (2.x exports); elsewhere `IsSupported` is `false`. `weight` in grams. The client can still open one with `OpenInventory('stash', id)`: ox_inventory checks `groups` and `owner` itself, and on qb-inventory and ps-inventory fn_bridge now opens only stashes registered with `RegisterStash` and checks `groups` (job or gang with a minimum grade) and `owner` (a character identifier). `OpenInventory('player', serverId)` there needs the target within 3 m.
- `OnStash` and `OnShopBuy` use ox_inventory hooks; elsewhere they return `false`. `OnGive` works with fn_inventory only and returns `false` elsewhere. Hooks end when your resource stops. After a restart of the inventory fn_bridge puts them back, together with every stash from `RegisterStash`. Return nothing from `cb`, it only watches.
- `RegisterUsable` lets several scripts share one item. fn_bridge registers the item once; on use it asks each script's `predicate(playerId, item)` in the order they registered and runs `onUse(playerId, item)` of the first that says `true`. With the second form, `handler(playerId, item)` does both and returns `true` when it took the use; `false` passes it to the next script. Example: one `tablet` item opens fn_mdt for police, fn_business for a company and fn_crime for a gang. Registering again from the same resource replaces its entry.

### DOORS (server)

| Function | Args | Returns |
| --- | --- | --- |
| `Name` | none | `'hook'`, `'fn_doors'`, `'ox_doorlock'`, `'qb-doorlock'` or `false` |
| `List` | none | array of `{ id, name, locked, coords }` |
| `Get` | `id` | `{ id, name, locked, coords }`, or `nil` when there is no such door |
| `IsLocked` | `id` | boolean |
| `SetLocked` | `id`, `locked`, `playerId` (optional, who acts) | boolean |
| `Allow` | `id`, `{ groups = { police = 0 }, identifiers = { ... } }` | boolean (who may use the door; replaces the lists) |

fn_doors and ox_doorlock do all of it (`id` is the fn_doors id, or the ox_doorlock number or door name; `identifiers` are character ids). qb-doorlock only `SetLocked`. With a hook, `Get` asks `isLocked`, so return `nil` there for a door you don't know. Hook `doors` = `{ list = fn(), isLocked = fn(id), setLocked = fn(id, locked, playerId), allow = fn(id, access) }`.

### APPEARANCE

An outfit is the same everywhere, so it survives a change of clothing script:

```lua
{
    model = `mp_m_freemode_01`,
    components = { { id = 11, drawable = 55, texture = 0 }, ... },
    props = { { id = 0, drawable = -1, texture = 0 }, ... },
}
```

| Function | Side | Args | Returns |
| --- | --- | --- | --- |
| `Name` | both | none | the clothing resource, or `false` |
| `Get` | client | none | the outfit the player wears |
| `Set` | client | `outfit` | boolean, `false` when the model differs |
| `Restore` | client | none | boolean, back to the saved look of the clothing script |
| `Get` | server | `playerId` | outfit, or `false` |
| `Set` | server | `playerId`, `outfit` | boolean |
| `Restore` | server | `playerId` | boolean |
| `FromCode` | server | `code` | outfit from an illenium-appearance outfit code, or `false` |
| `Apply` | client | `ped`, `data` | boolean. Dresses any ped (a preview, a cast) from saved illenium-appearance, fivem-appearance, qb-clothing or skinchanger data |
| `Creator` | client | `sex` (`'m'` or `'f'`) | `true` once the player saved the look in the creator of the `appearance` hook or fn_appearance, `false` when there is none |
| `LoadSkin` | server | `identifier` | `{ model, skin }` from `playerskins` (QBCore, Qbox) or `users.skin` (ESX). When those have no look (vRP, ox_core, standalone), it asks fn_appearance (`fn_appearance_skins`). `false` when nothing is found |
| `SaveSkin` | server | `identifier`, `model`, `skin` (table or JSON) | boolean. Writes the look back to `playerskins` or `users.skin`, so multicharacter previews keep working |

`Set` is for uniforms and gang clothes: it dresses the ped with game natives (the head stays) and does not touch the look the clothing script saved. `Restore` asks fn_appearance, illenium-appearance, fivem-appearance, qb-clothing or esx_skin for that saved look. `Get` on the server asks the player's client. Hook `appearance` on the client = `{ set = fn(outfit), restore = fn(), apply = fn(ped, data), creator = fn(sex) }` (`creator` returns once the player saved the look), on the server `{ skin = fn(identifier) }` returning `{ model, skin }` for `CHARACTERS.List`.

### DEATH (server)

Event `fn_bridge/server/playerDied` (`victim`, `{ state, killer, weapon, coords, cause }`): `state` is `'down'` or `'dead'`, `killer` the server id of the player who dealt the last damage within 10 s (from the server's own `weaponDamageEvent`), or `false`, `weapon` a hash or `false`, `cause` the death cause hash the victim's game reported. Fires once per death.

### INTERACT (server)

Cuffs, bags, escorting and the like belong to the police or crime script the server already has. fn_bridge finds it.

| Function | Args | Returns |
| --- | --- | --- |
| `Has` | `kind` | `'hook'`, the resource that does it, or `false` |
| `Do` | `playerId` (who acts), `target`, `kind`, `on` (`true` / `false`, toggles when `nil`) | boolean, `false` when nobody handles it, so your script does its own |
| `Is` | `target`, `kind` | boolean |
| `IsCuffed` | `playerId` | `true` when cuffed by fn_crime (read from its server export), a known police script or `IsPedHandcuffed` |
| `IsCuffed` (client) | none | `true` when the local player is cuffed: the `interact` hook's `isCuffed`, QBCore and Qbox `ishandcuffed`, the `isHandcuffed`, `IsHandcuffed`, `handcuffed`, `cuffed`, `isCuffed` or `IsCuffed` state bag, else `IsPedCuffed` |

`kind`: `'cuff'`, `'ziptie'`, `'bag'`, `'escort'`, `'trunk'`, `'search'`, `'rob'`. Read: qb-policejob, qbx_police, esx_policejob (cuff, escort, search where they have it), search through the inventory resource. Hook `interact` = `{ cuff = fn(playerId, target, on), ..., is = fn(target, kind) }`, any subset; on the client `{ isCuffed = fn() }`.

### DISPATCH

fn_mdt now comes first in the list, before fn_phone: `exports.fn_mdt:alert(alert, playerId)`.

### Hook keys added in 1.9

`gang`, `duty`, `multijob`, `insurance` (`function(identifier) return { active, plan, expires, cover } end`), `jail`, `communityService`, `impound`, `gangAccount`, `societyAccount`, `billing`, `coins`, `crime` (1.7.13), `gov` (1.7.14), `staff`, `doors`, `interact`, `appearance` (client).

## Right-side panels

`web/side.js` puts panels of different scripts on the right side of the screen in one column, so they never cover each other. Load it in your page and add `data-side` to the element that holds the panel:

```html
<script async src="https://cfx-nui-fn_bridge/web/side.js"></script>
<div class="place" data-side><div class="panel">...</div></div>
```

```css
.place { position: fixed; top: 240px; right: 32px; }
```

Place the element where the panel stands when it is alone, 240 px from the top and 32 px from the right on a 1920 by 1080 screen. The file measures it, tells the pages of other scripts and moves it down when something stands above. The panel that appeared first is on top and the gap is 10 px. When all of them are taller than the screen, the oldest ones hide until there is room again. An empty element takes no room, so leave it in the page and add or hide only what is inside. Put your own animations on the inside as well, because the file sets `transform` on the element.

| `data-side` | Where the panel stands |
| --- | --- |
| no value | in the column, in the order the panels appeared |
| `low` | last in the column. It hides when it would reach the middle of the screen, which suits goals and reminders |
| `mid` | a key hint in the middle of the right edge. It leaves that place only when the column is longer |

The file also sets `--side-u` on the root element, the scale of the screen: 1 at 1920 by 1080, 0.71 at 1366 by 768. A page that draws in plain pixels puts the column in an outer element with `top: calc(240px * var(--side-u, 1))`, `right: calc(32px * var(--side-u, 1))` and `transform: scale(var(--side-u, 1))`. If your page already scales itself, divide by its own scale.

With a bridge older than 1.7.40 the file does not exist and the panel stays where your CSS puts it.

## Server silence

When the server does not answer an NUI callback in time, `callback.lua` ends it with `null` and tells the player "The server is not responding. Try again in a moment." in the server's language. A HUD notification sits behind the window that has focus, so let your page show the message itself:

```html
<script async src="https://cfx-nui-fn_bridge/web/late.js" data-accent="--accent"></script>
```

`data-accent` is the name of the CSS variable that holds your accent color. Without the attribute the file reads `--accent`, and without the variable the message is neutral. It stands at the top in the middle for 4 seconds and never takes a click. A closed window, or a page without this file, gets a notification instead. Bridges older than 1.7.43 do not have the file and always send the notification.

## Other bridge values

| Name | What it is |
| --- | --- |
| `FN_BRIDGE.T(key, vars)` | translated text, or the key if missing |
| `FN_BRIDGE.LOCALES` | your resource's loaded translations |
| `FN_BRIDGE.IsReady()` | whether the bridge finished loading |
| `FN_BRIDGE.IsCallable(value)` | whether a value can be called |
| `FN_BRIDGE.frameworkName` | `'esx'`, `'qb'` or `'qbx'` |
| `FN_BRIDGE.inventoryName` | detected inventory, or `nil` for the framework's own |
| `FN_BRIDGE.societyName` | detected society resource, or `nil` |
| `FN_BRIDGE.version` | fn_bridge version |
| `FN_BRIDGE.IsSupported(namespace, key)` | `false` when that function is only a stub on this server, or when the adapter picked here cannot do it (`JAIL.Release` on pickle_prisons, the gang functions on ESX without `users.hiddenjob`, the vehicle write functions without a garage table) |
| `FN_BRIDGE.Provide(key, value)` | registers a server-wide hook for the calling resource (also `exports.fn_bridge:Provide`), `nil` removes it. Keys and shapes: `_INSTALL.md`, fn_bridge_custom. A key like `FRAMEWORK.AddMoney` replaces that function of the namespace |
| `FN_BRIDGE.Providers()` | `{ [key] = resource }` of every provided hook |
| `FN_BRIDGE.ProvidersOf(key)` | every registration of `key`, oldest first: `{ { resource, value } }` |
| `FN_BRIDGE.Provider(key)` | resource that provided `key`, or `nil` |
| `FN_BRIDGE.Setting(key)` | the calling script's `Config.Bridge[key]`, else the provided hook |
| `exports.fn_bridge:RestartSelf()` | server, 1.2.2: restarts the calling resource half a second later from fn_bridge's side and returns `true`. A resource that restarts itself with `ExecuteCommand` takes FXServer down; this is the safe way. Only the caller can be restarted, once at a time |

All namespaces exist on both sides. One with nothing behind it (like `TARGET` on the server) logs and returns `false`, so you never need a nil check. Load the bridge with `@fn_bridge/import.lua`, see [DEVELOPERS.md](DEVELOPERS.md).

## Server callbacks

| Name | Args | Returns |
| --- | --- | --- |
| `fn_bridge/server/checkPermissions` | `groups` (map) | boolean |
| `fn_bridge/server/getAccounts` | none | `{ cash, bank, black_money }` |

## Events

| Event | Side | Args |
| --- | --- | --- |
| `fn_bridge/client/updatePlayerData` | client | `playerData` |
| `fn_bridge/client/isDead` | client | `isDead` |
| `fn_bridge:deathChanged` | client | `state`, `previous` (`'alive'`, `'down'`, `'dead'`) |
| `fn_bridge/client/notified` | client | `message`, `type`, `resource` |
| `fn_bridge/client/onVehicleEnter` | client | `vehicle`, `isDriver` |
| `fn_bridge/client/onVehicleLeave` | client | `vehicle`, `wasDriver` |
| `fn_bridge:characterSelect` | client | none, the framework sent the player back to character select (QBCore `/logout`, Qbox, ox_core, ESX) |
| `fn_bridge:radioTalking` | client | `serverId` (`nil` for you), `talking` |
| `fn_bridge:radioChannel` | client | `channel`, with decimals on pma-voice |
| `fn_bridge:cuffChanged` | client | `cuffed` |
| `fn_bridge:charPrefs` | client | `charId`, when a character is picked |
| `fn_bridge/client/onNeedsChange` | client | `{ hunger, thirst, stress }`, only when a value changed |
| `fn_bridge/client/refreshNeeds` | client | none. Fire it yourself and fn_bridge reads `GetNeeds` again |
| `fn_bridge/client/onVoiceChange` | client | the `VOICE.Get()` table, when the talk range changes (pma-voice, SaltyChat) |
| `fn_bridge/server/playerLoaded` | server | `playerId`, player object |
| `fn_bridge/server/onJobChange` | server | `playerId`, `job`, `lastJob` |
| `fn_bridge/server/jobCountChanged` | server | `jobName`, `count`, `previous` |
| `fn_bridge/server/onMoneyChange` | server | `playerId`, `account`, `delta`, `reason`, `operation`, `balance` (ESX, QBCore, QBox) |
| `fn_bridge:characterLogout` | server | `playerId`, when the player left their character without leaving the server |
| `fn_bridge:cuffChanged` | server | `playerId`, `cuffed` |
| `fn_bridge/server/groupChanged` | server | `id`, `players`, `reason`, `who`, after a group changed (fn_social, 1.7.37+). `players` are the members left online. `reason` is `joined`, `left`, `kicked`, `leader`, `dropped`, `back` or `expired`, and `who` is the server id it is about, when there is one |
| `fn_bridge:rankChanged` | server | `playerId`, when the player's rank started, changed or ran out (1.7.11+). Read `COINS.RankPerk` again |
| `fn_bridge:logged` | server | `channel`, `event`, `playerId`, `data`, `resource`, after every accepted `LOG.Send` (1.7.10+) |

- `onJobChange` fires on any job or grade change, with the same `job` table shape on every framework. `lastJob` is `nil` on the first change of a session.
- `jobCountChanged` fires when a job's online count changes. A job switch fires it twice: once for the old job, once for the new one.
- `onMoneyChange` has `operation` set to `add`, `remove` or `set`. A `set` replaces the balance, sends `delta` 0 and the new balance in `balance`. Add and remove leave `balance` empty.
- `cuffChanged` follows qb and Qbox metadata, esx_policejob and the cuff state bags. It only informs, so check `INTERACT.IsCuffed(playerId)` before you allow anything.
- `isDead` fires when `GlobalState.fn_isDead` changes.
- `deathChanged` follows `DEATH.GetState()`, checked every 500 ms.
- `notified` fires on the player's client for every `NOTIFY.Notify` (client or server side) and every framework `Notify`, before it is shown. `resource` is the script that sent it, or `nil` when unknown. A notification history can listen here and skip its own resource.

## Shared state

Only fn_bridge writes these. Read them instead of polling natives.

| Key | Type | Updated |
| --- | --- | --- |
| `GlobalState.fn_playerPed` | entity | when it changes (checked every 250 ms) |
| `GlobalState.fn_playerId` | number | at start |
| `GlobalState.fn_serverId` | number | at start |
| `GlobalState.fn_isDead` | boolean | on death and respawn |
| `GlobalState.fn_vehicle` | entity or `false` | on enter and leave |
| `GlobalState.fn_vehicleDriver` | boolean | on enter, leave and seat change |
| `GlobalState.fn_playerCoords` | vector3 | every 250 ms |
| `GlobalState.fn_playerWeapon` | hash | when it changes (checked every 250 ms) |
| `GlobalState.fn_photos` | table or `nil` | address and version of the photos, on both sides. `nil` when there are none |
| `GlobalState.fn_jobCounter` | map | online players per job, on both sides |

```lua
local policeOnline = GlobalState.fn_jobCounter?.police or 0

AddStateBagChangeHandler('fn_jobCounter', 'global', function(bagName, key, value) end)
```

`fn_jobCounter` also holds `admin`, the online staff count. `police` and `ambulance` always appear, even at `0`.
