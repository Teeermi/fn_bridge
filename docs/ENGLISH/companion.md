# Companion bridge

The companion bridge lets a trusted web backend (a Discord bot dashboard, a community site) read a character's state and run a short list of economic actions while the player is away from the game. It is an HTTP endpoint on the FXServer port, signed with a shared secret. Browsers never talk to it directly: your backend signs each request and forwards it.

It is off by default.

## Setup

1. Import the two tables from `sql/install.sql` (`fn_bridge_nonces`, `fn_companion_actions`). fn_bridge never creates tables at start.
2. Add to `server.cfg` (or a file it executes), with `set`, never `setr` or `sets`:

```
set fn_bridge:companion true
set fn_bridge:companion_secret "at-least-32-random-characters-here"
# optional
set fn_bridge:companion_kill false
set fn_bridge:companion_transfer_daily 50000
```

A missing secret, or one shorter than 32 characters, keeps the bridge off and prints a warning in the console. Generate one with `openssl rand -hex 32`.

3. Restart fn_bridge, or run `fnb_companion reload` after changing convars.

The console command `fnb_companion off` turns on the kill switch: every request gets 503 until `fnb_companion on`. The command needs `command.fnb_companion` ACE, so only the console and admins with that ACE can use it. `set fn_bridge:companion_kill true` does the same from config.

## Signing

Every request is `POST http://<server>:<port>/fn_bridge/<path>` with a JSON body and three headers:

| Header | Value |
| --- | --- |
| `X-Fn-Timestamp` | Unix time in seconds. Must be within 60 seconds of the server clock. |
| `X-Fn-Nonce` | 16 to 64 characters of `A-Z a-z 0-9 - _`, never reused. |
| `X-Fn-Signature` | Hex HMAC-SHA256 of the string below, keyed with the secret. |

The signed string joins five parts with `\n`: timestamp, method, path, nonce, body. The path starts at `/v1/` and has no query string.

```js
import { createHmac, randomUUID } from 'node:crypto'

async function companion(base, secret, path, payload) {
  const body = JSON.stringify(payload)
  const ts = Math.floor(Date.now() / 1000)
  const nonce = randomUUID()
  const sig = createHmac('sha256', secret).update(`${ts}\nPOST\n${path}\n${nonce}\n${body}`).digest('hex')
  const res = await fetch(`${base}/fn_bridge${path}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'X-Fn-Timestamp': String(ts), 'X-Fn-Nonce': nonce, 'X-Fn-Signature': sig },
    body,
  })
  return { status: res.status, data: await res.json() }
}

await companion('http://127.0.0.1:30120', process.env.FN_COMPANION_SECRET, '/v1/state', { char: 'ABC12345', discord: '123456789012345678' })
```

Sign the exact bytes you send. Re-serialising the JSON after signing breaks the signature.

## Identity

Each request except `/v1/actions` names a character and the Discord account of the person behind it:

- `char`: citizenid (Qbox, QBCore), identifier (ESX) or SSN, as `CHARACTERS.Find` accepts it.
- `discord`: Discord user id, with or without the `discord:` prefix.

Your backend must take the Discord id from its own login (OAuth), never from the browser.

The bridge checks that the character belongs to that Discord account:

- Player online: the Discord identifier of the connected player.
- Player offline on Qbox: `players.userId` joined to `users.discord`.
- Otherwise: `fn_admin_ids` (filled by fn_admin), matched by the character's license.

If none of these confirms it, the answer is 403 `owner`.

## Responses

The body is always JSON. Refusals carry only a short `code`.

| Status | Code | Meaning |
| --- | --- | --- |
| 200 | | Success. |
| 400 | `bad` | Body over 8 KB, invalid JSON, bad request id or action arguments. |
| 401 | `sig` | Missing or wrong headers or signature. |
| 401 | `time` | Timestamp outside the 60 second window. |
| 403 | `owner` | Unknown character, or it does not belong to that Discord. |
| 403 | `perm` | The action's permission check refused. |
| 404 | `off` | Bridge is off. |
| 404 | `path`, `action` | Unknown path or action id. |
| 409 | `replay` | Nonce already used. |
| 409 | `duplicate` | Request id already used. Includes `status` and `result` of the first run when it was the same character. |
| 422 | action result | The action ran and refused, for example `funds` or `limit`. |
| 423 | `busy` | Qbox is loading or saving one of the characters. Nothing moved. Retry later with a new request id. |
| 429 | `rate`, `busy` | Rate limit hit, or another action for this character is still running. |
| 500 | `db`, `error` | Database or script error. |
| 503 | `kill` | Kill switch is on. |

Bad signatures, replays and rate limit floods are logged on the `anticheat` channel, at most once a minute per address.

Rate limits per 60 seconds: 120 requests per address, 600 for the whole key, 30 per character and 10 actions per character.

## Endpoints

| Path | Body | Returns |
| --- | --- | --- |
| `/v1/actions` | `{}` | `{ actions: ["bank.transfer", ...] }` |
| `/v1/state` | `char`, `discord`, optional `items`, `page` | `online` and every section below. `market` only with `items`, `auctions` only with `page`. |
| `/v1/accounts` | `char`, `discord` | `{ accounts: { cash, bank } }` |
| `/v1/business` | `char`, `discord` | `{ business: [{ job, label, grade, boss, balance }] }` from fn_business. `balance` only for the boss. |
| `/v1/market` | `char`, `discord`, `items` (up to 50 item names) | `{ market: [{ item, price, index }] }` from fn_market. |
| `/v1/auctions` | `char`, `discord`, `page` | `{ auctions: ... }` from fn_gov `GetAuctions(page)`. |
| `/v1/org` | `char`, `discord` | `{ org: { id, name, grade, rank, members, ... } }` from fn_crime. |
| `/v1/loans` | `char`, `discord` | `{ loans: { loans, requests, queue, max, principal, limits, ... } }` from fn_repo. `queue` only for a banker. |
| `/v1/action` | `char`, `discord`, `id`, `action`, `args` | `{ ok, code }` |

A section whose script isn't running is empty.

## Actions

`/v1/action` needs a request id in `id` (8 to 64 characters of `A-Z a-z 0-9 - _`). Each id runs once. Retrying a request after a timeout with the same id is safe: you get 409 `duplicate` with the first result instead of a second run. Every run is stored in `fn_companion_actions`.

The server checks the arguments, permission and balances again on every run. It never trusts what the dashboard showed.

### bank.transfer (fn_bridge)

`args`: `{ to: "<char>", amount: <integer 1..1000000000> }`

Moves bank money from the requesting character to another one. Works offline on Qbox. On other frameworks both characters must be online. Results: `done`, `funds` (not enough money, nothing moved), `limit` (over `fn_bridge:companion_transfer_daily` for today), `failed` (receiver could not be paid, the sender is refunded; when Qbox is saving the sender at that moment, the refund waits in `fn_companion_actions` and lands within 5 minutes), `busy` (423: either character is being loaded or saved by Qbox, or its account sits in character selection). Each transfer is logged as `companion.transfer` on the `economy` channel.

### crime.member (fn_crime)

`args`: `{ identifier: "<member char>", op: "kick" | "grade", grade: <grade id, for grade> }`

Removes a member or changes their grade. It needs the same rank permission as in the tablet (`members_remove` or `members_manage`). The target and the new grade must rank below the requester. Results: `done`, `perm`, `not_member`, `rank_too_high`, `bad_grade`.

### business.order (fn_business)

`args`: `{ to: "<firm job>", side: "buy" | "sell", kind: "item" | "service" (default item), item: "<item>", label: "<service name>", qty: <integer>, price: <integer per unit>, days: <1..60, optional> }`

Proposes a supply contract to another firm on behalf of the requester's firm, the same as in the business tablet. It needs the `contracts` permission of the requester's grade. A buy order needs the full total in the firm account now. Money moves later, at delivery: the buyer is debited first, then the seller is paid. Results: `done`, `funds`, `firm` (unknown firm or own firm), `price` (outside the item's price band), `supply_item`, `supply_limit`, `off`, `bad`. Logged as `business.order` and `contract.created` on the `economy` channel.

### loan.request, loan.repay, loan.approve, loan.deny (fn_repo)

`loan.request` args: `{ amount: <integer>, collateral: "vehicle" | "property", ref: "<plate or property id>" }`. `collateral` and `ref` are optional and go together.

Asks the bank for a loan. The request waits for a banker, and the money comes only after approval. Results: `done`, `pending` (a request already waits), `wait` (cooldown), `closed`, and the loan errors from fn_repo (`amount`, `limit`, `max`, `arrears`, `pool`, `not_owner`, `lien`, `value`).

`loan.repay` args: `{ loan: <loan id>, amount: <integer 1..Companion.RepayCap> }`

Pays from the bank account. Paying more than the balance pays the balance. Results: `done`, `paid` (loan closed), `money` (not enough in the bank, nothing moved), `busy` (423), `not_found`, `closed`, `wait`.

`loan.approve` and `loan.deny` args: `{ loan: <request id> }`

Only for a banker (`Banker.Jobs` in the fn_repo config, checked online and offline), otherwise 403. Approval pays the loan out of the bank pool with the same rules as in the phone. A banker can't approve their own request. Results: `done`, `not_found` (no such request waiting), `self`, `busy`, and the loan errors above.

Logged as `repo.loan_requested`, `repo.loan_approved`, `repo.loan_denied`, `repo.loan_issued` and `repo.installment` on the `economy` channel.

## Online and offline

- Reads work for offline characters. Balances on Qbox come from the database.
- `bank.transfer` works offline on Qbox and needs both players online elsewhere.
- `crime.member` works offline: permissions come from the organization's grade table.
- `business.order` works offline: the firm and grade come from the framework's offline job.
- Loan actions work offline on Qbox: money goes through `CharacterBank` and the banker's job comes from the framework's offline job.
- Nothing in the bridge spawns, teleports or gives items. Actions that need the player in the world don't belong here.

## Registering an action

Any resource can add an action with the `CompanionAction` export. Register it after fn_bridge starts and again when fn_bridge restarts. Actions of a stopped resource are removed.

```lua
local ACTION = {
    id = 'myscript.pay_rent',
    args = function(a, ctx)
        local id = math.tointeger(a.house)
        if not id or id < 1 then return nil end
        return { house = id }
    end,
    perm = function(ctx, args)
        return MyScript.ownsHouse(ctx.char, args.house)
    end,
    run = function(ctx, args)
        local paid = MyScript.payRent(ctx.char, args.house)
        if not paid then return false, 'funds' end
        return true, 'done', paid
    end,
}

local function register() exports.fn_bridge:CompanionAction(ACTION) end
AddEventHandler('onResourceStart', function(res) if res == 'fn_bridge' then register() end end)
CreateThread(register)
```

- `id`: `script.name`, letters, digits and `_`.
- `args(a, ctx)`: validate the raw `args` table and return a clean copy, or `nil` for 400.
- `perm(ctx, args)`: optional. Return `false` for 403.
- `run(ctx, args)`: return `true, result, amount` or `false, result`. `result` is a short code (64 characters max), `amount` an optional integer stored in the journal.
- `ctx`: `char` (citizenid), `charId`, `src` (server id when online, else `nil`) and `request` (request id).

Check everything again in `run`. Take money before you give anything.

## Money for a character

```lua
local ok, code = exports.fn_bridge:CharacterBank(cid, delta, reason)
```

Adds (`delta > 0`) or takes (`delta < 0`) bank money for a character by citizen id. `delta` is an integer up to 1,000,000,000 either way. Taking never goes below zero. On Qbox it works offline and checks the same save guard as `bank.transfer`. On other frameworks the character must be online.

Returns `true`, or `false` with `input` (bad arguments), `busy` (Qbox is loading or saving the character), `funds`, `offline` or `failed`. Use it from an action's `run` instead of writing to the players table yourself.
