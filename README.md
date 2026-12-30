[![Lint](https://github.com/10Shepherd/shepherd-hud/actions/workflows/lint.yml/badge.svg)](https://github.com/10Shepherd/shepherd-hud/actions/workflows/lint.yml)

# shepherd-hud

Location and vehicle HUD for FiveM. Postals are built in, and notifications use [ox_lib](https://github.com/overextended/ox_lib).

On foot, the minimap is hidden and the HUD sits in its place, showing your direction, postal, street, area, time, voice range, health and armour. Get in a vehicle and it slides over to make room for the map, then adds speed, gear, speed limit and fuel.

The speed turns red when you're over the limit and the fuel bar flashes when it's low. An oxygen bar appears while you're underwater.

## Install

1. Drop `shepherd-hud` into your `resources` folder.
2. Install the release zip of [ox_lib](https://github.com/overextended/ox_lib), then add `ensure ox_lib` and `ensure shepherd-hud` to `server.cfg`, in that order.
3. Set `postalMap` at the top of `fxmanifest.lua` to match your postal map. The new, old and OCRP maps are included.
4. Remove `nearest-postal` if you have it, otherwise `/postal` runs twice.

The voice range needs [pma-voice](https://github.com/AvarianKnight/pma-voice). Everything else works without it.

## Commands

| Command | |
| --- | --- |
| `/shud` | Toggle the HUD and minimap |
| `/postal <code>` | Set a route to a postal and show the distance to it, or clear it if you leave the code out |
| `/cinematic` | Hide the HUD and add black bars |
| `/aop` | Show the current AOP |
| `/setaop <area>` | Change the AOP and notify everyone. Changes are logged in the server console |

`/setaop` needs an ace:

```cfg
add_ace group.admin command.setaop allow
```

To also post AOP changes to a staff-only Discord channel, add a webhook to `server.cfg`, above the `ensure` lines. Use `set`, not `setr` or `sets`:

```cfg
set shepherd_hud_log_webhook "https://discord.com/api/webhooks/..."
```

## Config

Everything is in `config.lua`, apart from the postal map (`fxmanifest.lua`) and colours (top of `html/style.css`).

GTA has no speed limit data, so the limits come from the street list in the config. Names have to match what the HUD shows, and any street not listed uses the default.

Already have an AOP script? Set `Config.Aop.enabled` to `false`.

## Fuel

If your fuel script sets the native fuel level, there's nothing to do. If not, set the gauge yourself:

```lua
exports['shepherd-hud']:setFuel(75)  -- 0 to 100
exports['shepherd-hud']:setFuel(nil) -- back to native fuel

TriggerClientEvent('shepherd-hud:setFuel', source, 75) -- from the server
```

Call it while the player is in the vehicle. It resets when they get out, and only changes the gauge, not the actual fuel.

## Other exports

```lua
-- client
exports['shepherd-hud']:setVisible(false)
exports['shepherd-hud']:isVisible()
exports['shepherd-hud']:getAop() -- nil when Config.Aop.enabled is false
exports['shepherd-hud']:getPostal()
exports['shepherd-hud']:getDistance()
exports['shepherd-hud']:getNearest() -- { code, dist }

-- server
exports['shepherd-hud']:getPostalServer(coords) -- { code, dist }
```

`shepherd-hud:setVisible` also works as a client event. It's separate from `/shud`, so `setVisible(true)` won't bring the HUD back for a player who turned it off.

To follow the AOP, listen for the client event it fires on every change:

```lua
AddEventHandler('shepherd-hud:aopChanged', function(aop) end)
```

The postal exports match nearest-postal's, so scripts using it only need the resource name changed. The `nearest-postal:arrivedAtPostal` and `nearest-postal:removedPostalBlip` events still fire under those names.

## Changelog

Changes between releases are in [CHANGELOG.md](CHANGELOG.md).

## License

MIT with the Commons Clause, see [LICENSE](LICENSE). Use it, edit it and share it for free, but don't sell it, edited or not. Keep the license and credit with any copy you share. The nearest-postal code and data and the font keep their own licenses, listed below.

Running this on a server that takes donations is allowed. Selling the script itself, or a modified version of it, is not.

## Credits

Postal code and data come from [nearest-postal](https://github.com/DevBlocky/nearest-postal) by DevBlocky (MIT, see `postals/LICENSE`). The font is Barlow Condensed (OFL, see `html/fonts/OFL.txt`).
