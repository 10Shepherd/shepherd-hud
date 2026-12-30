# Changelog

All notable changes to shepherd-hud. Versions follow [Semantic Versioning](https://semver.org/).

## 2.3.1

### Changed
- Postal lookups only check nearby postals instead of the whole map.
- Street, area and layout are read less often.

### Fixed
- The health and armour bars are hidden before the minimap appears.

## 2.3.0

### Added
- `getAop` export and the `shepherd-hud:aopChanged` client event.
- Discord log for AOP changes through the `shepherd_hud_log_webhook` convar.

### Changed
- Notifications use ox_lib, which is now required.

## 2.2.0

### Added
- Oxygen bar, low fuel warning and `/cinematic`.
- `/postal` shows the distance to the postal.

### Changed
- The postal map is set in `fxmanifest.lua`.
- The license includes the Commons Clause.
