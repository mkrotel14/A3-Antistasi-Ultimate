# Stonks foundation

`A3A/addons/stonks` is discovered by HEMTT as a regular addon. Its `STK_main`
patch uses Antistasi's campaign save/load events. See [FIRST_FOB.md](FIRST_FOB.md)
for kit deployment and [TRAVEL.md](TRAVEL.md) for personal travel.

## Addon layout

All Stonks features stay under `A3A/addons/stonks/`. `CfgFunctions.hpp` maps each
category to its directory under `functions/`: `FOB/` (including FOB persistence),
`Orbital/`, `Travel/`, and `Foundation/` for shared helpers. New systems should
get their own category and directory instead of adding scripts to a flat list.
The directory split does not rename any `STK_fnc_*` entry point or save key.

## Configuration

Defaults live in `STK_Settings.hpp` and can be overridden by an addon depending
on `STK_main`. These are provisional values, not mission setup menu options yet.

| Setting | Default |
| --- | --- |
| Maximum active FOB count | Current War Level, capped at 10 (or a lower `maxCount` override) |
| Standard FOB | 2,500 faction resources and 10 HR, paid when marking the site |
| Fortified FOB | War Level 5; 4,150 faction resources and 12 HR, paid when marking the site |
| Construction trigger | Commander on foot within 35 m of the marked site |
| Service radius | 75 m |
| Minimum site separation | 500 m |
| Hostile site buffer | 100 m beyond the site radius |
| Destroyed sites reserve their location | Yes |
| Disguise cooldown / rebel proximity | 60 s / 25 m |

The `FOB >> Objects` config names the core, flag, arsenal, and laptop classes.
Placement uses the existing Commander Menu's Establish Outpost flow, with no physical kit.

Set `STK_Settings >> diagnostics` to `1` to enable informational `[STK]` RPT
messages. Invalid object class and persistence errors are always logged.

## Campaign save contract

The server keeps committed records in `STK_fobs`. Version 1 uses the single
Antistasi plugin key `STK_fobSaveData`, with this payload:

```text
[1, [record, ...]]
record = [id, positionATL, direction, state, serviceRadius, minimumSeparation, classes]
classes = [core, flag, arsenal, reserved, reserved, laptop]
```

The two reserved slots are empty in new deployments. Values from older LAN builds are ignored when recreating the FOB. IDs are nonempty unique strings (case-insensitive). Directions are in `[0, 360)` and radii are in metres. States are `active`, `destroyed`, or `disbanded`. A disbanded record reserves only its ID, not the location. Live objects and markers are runtime-only. Server startup recreates services for active records with available classes. Central HQ is not part of this collection.

`STK_fobSupport` version 5 saves `[5, paidPackage, garrisonRows, plan, emplacements, kitCheckpoint]`.
`paidPackage` is `[]` or `[package, aaClass, atClass]`. A roster row is
`[fobId, unitClasses]`, an ordinary Antistasi roster with no fixed slots.
`plan` is `[]` or `[positionATL, heading, moneyPaid, hrPaid]`. The amounts are
`-1` for historic credit. Emplacement rows are `[fobId, [[slot, [class, positionATL, heading]], ...]]`;
they no longer encode a gunner. `kitCheckpoint` is `[]` or `[groundPositionATL, heading]`.
Live cargo attachments and detection state are not persisted. Versions 1–4
remain readable: any infantry is retained, each former crewed emplacement becomes
a weapon plus a rifleman in the roster, and a pending plan without a checkpoint
gains its already-paid crate at HQ.

Loose rebel statics at live FOBs use the stock `staticsX` save path. The optional
server-local `A3A_staticFriendlyAreaHook` adds the FOB service radius to the
stock friendly-area check for static-weapon objects. Fortified weapons are saved
separately to avoid duplicating them in `staticsX`. FOBs register roster, side,
and spawn-state keys for the native Garrison Manager and SDK garrison runner,
but are not added to `markersX` or to any strategic site category.

A pre-Stonks save starts with an empty registry. Invalid or unsupported payloads
are kept unchanged on subsequent saves and leave `STK_fobSaveWritable` false.
Future placement and other FOB state changes must check that flag before making
changes or charging the faction. If an invalid registry is passed to the save
hook, it logs an error and writes the last valid snapshot instead.

## Disposable-server verification

1. Build with `hemtt build` from `A3A/` and load the resulting addon with CBA. Check
   the server RPT for `[STK]` configuration errors.
2. Execute `foundation_smoke.sqf` in the **server** debug console on a disposable
   mission. The script restores its in-memory state and does not write a campaign
   save. Everything in the returned list should be `true`; errors for the
   deliberately invalid snapshots are expected.
3. Start a fresh campaign and load a pre-Stonks campaign in separate tests. Check
   that `STK_fobs` is empty on startup in both cases.
4. Use the real placement, save, restart and destruction checks in
   [FIRST_FOB.md](FIRST_FOB.md). Do not seed the smoke test's synthetic world
   coordinates into a campaign; those records only test serialization.
