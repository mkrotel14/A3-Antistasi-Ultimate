# Establish a FOB from the Commander Menu

Use a disposable LAN campaign, not the Green Sea campaign or Workshop installation.

1. As commander, open **Commander Menu → Garrison Management → Establish Outpost**. Select **FOB Standard** (€2,500 and 10 HR) or **FOB Fortified** (€4,150 and 10 HR by default, with movable, uncrewed static AA and AT; requires War Level 5). Press **Establish**, then click the site on the map. There is no separate Battle Options button.
2. Pick flat, dry, clear terrain at least 500 m from HQ and away from hostile sites and units. The server validates the location and balance, spawns a deployment crate at HQ, then charges once. An accepted site gets an orange marker and an establishment task.
3. **Any rebel** can carry, load, or sling the crate. Unload it within 35 m of the marked site, then stand within 8 m of it on foot. The FOB builds automatically if the site is clear and the faction still meets the War Level and FOB-cap requirements. The commander does not need to come along and there is no second charge.
4. To cancel voluntarily, return the intact crate to HQ and set it down, then cancel in **Garrison Management** as commander. The purchase is refunded, or historical credit is retained if the price was unknown. Pending plans survive a save and restart. The crate returns at its latest saved dry-ground checkpoint, not attached to the previous vehicle or player.

**Confiscation:** Outside HQ, the unloaded crate must be within 25 m of a fighting hostile infantry unit, with no fighting rebel within 30 m. The faction is warned when the 60-second countdown starts. Contest the crate, load it up, or drive off the hostile infantry to reset the timer. If it expires, or the crate is destroyed, the plan and purchase are lost with no refund. Being spotted while carrying or driving with the crate does not start confiscation.

## Using an active FOB

- **Flag:** Fast Travel, Central HQ, Rally Point if active, Buy Static Weapons, and Garrison for the commander. The Ultimate map context menu also offers **Fast Travel** and **Garrison**. No standalone map board or Bazaar service.
- **Buy Static Weapons:** The flag offers the same faction statics, War Level unlocks, and prices as HQ, with no vehicle or utility tabs. The commander spends faction funds if available; otherwise the buyer uses personal funds. Purchased weapons are uncrewed and appear near the flag. They use normal static-weapon actions and save rules, with active FOBs qualifying as friendly areas for ordinary rebel statics.
- **Garrison:** The flag and map open the normal Ultimate Garrison Manager with standard unit types, prices, and the campaign's outpost roster limit. Use **Station Nearby Squad AI** at the flag to transfer eligible squad members. Recruited units use stock building defense, patrols, and static-weapon crewing. They spawn when friendly players are nearby or when the FOB is under raid. Use **Disband Units or Posts** on the commander map to remove the FOB without a refund.
- **Fortified AA/AT:** The package starts with weapons only. Recruit riflemen to crew static weapons that are enabled for AI. Use the normal static weapon actions to prevent AI use and move an empty weapon. Leave the weapon on dry ground inside the FOB's service radius before saving. Its position is saved separately from the garrison roster.
- **Services:** The arsenal shares HQ inventory. The commander can use **Move This Asset** on the FOB arsenal; its placed position inside the FOB is saved. The laptop can be carried with its table, which returns to its default placement on reload. Laptop requests use the FOB as their origin; in **Supply Run**, pick up the crate at the FOB, not at HQ. Rejected requests show a hint and log to the RPT. Mission-specific turn-ins that already require HQ still do.
- **HQ:** **Move HQ** and carrying HQ assets remain optional. An existing FOB stays in place when HQ moves.

The active FOB cap follows War Level from **1 to 10**, with one pending plan at a time. If War Level falls, existing FOBs stay but additional construction must wait for capacity. Destroying the core withdraws the services, defenders, and travel marker, and reserves the old site by default; deliberate disbanding releases it.

## Defend FOB

By default, automatic raids can start at War Level 3 after 15 minutes of server
mission time. An active FOB needs a rebel player within 350 m and a hostile
outpost, military base, or airfield within 4 km on the same road network. Only
one Stonks raid runs at a time; the next cannot start until at least 30 minutes
after the last one began. This does not block Defend Petros. The defaults are
in `STK_Settings.hpp` under `FOB >> Raids`.

The task gives two minutes of warning. The live War Level at launch determines
what the attacking faction can field:

- **War Level 3:** infantry only; infantry squad count also scales with War Level and active players.
- **War Level 4:** adds one armed light vehicle, such as an MRAP if the faction has one.
- **War Level 6:** prefers an APC or IFV for that escort slot, falling back to an armed light vehicle.
- **War Level 7:** adds one attack helicopter if the faction has one.
- **War Level 9:** a CAS plane takes the helicopter slot if the faction has one and controls an intact airfield. Factions marked as having limited air power get both air escalations one level later.

There is at most one ground escort and one aircraft. Unsupported vehicle types
or unsafe spawn positions are skipped. Break the infantry and disable any
remaining escorts, or hold the command building for ten minutes.

**Loss conditions:** The core can be destroyed in combat. Outside an active
capture countdown, three fighting raid infantry within 35 m also gradually
damage it. Separately, if at least two fighting enemy infantry are within 60 m
of the core and no fighting rebel is within that same perimeter, the faction
is warned and a 60-second capture countdown starts. Downed and surrendered
units do not contest it. Returning to contest or removing enough attackers
resets it. While capture is underway, the hold timer cannot award a win. If
capture completes, the core is demolished with a visible blast and the normal
FOB loss rules apply (no refund). Disbanding cancels the task without a blast.
Raids in progress and partial damage to a surviving core are not saved;
destroyed FOB records are saved under the existing format.

To test without waiting for automatic scheduling, run this with **Server
Exec** on a separate test server. Find the active IDs and positions first:

```sqf
STK_fobs select {(_x # 3) == "active"}
```

Then replace the example ID with the active FOB you want to test:

```sqf
[
    {
        private _started = [_this] call STK_fnc_startFobDefense;
        diag_log format ["[STK] Manual Defend FOB test for %1: %2", _this, _started];
    },
    "STK_fob_1"
] call CBA_fnc_execNextFrame;
```

The next-frame handoff matters: **Server Exec** can still have a remote
execution context, which the raid entry point rejects.

This bypasses the automatic War Level, player-distance, and clock checks. It
still requires a loaded campaign, raids enabled, a live core, an eligible
enemy site, and no other active FOB raid. A `true` result means the raid was
queued; the task can still cancel if the enemy site is lost or no valid spawn
is found. The RPT logs each raid's launch and outcome.

- Win one raid and confirm that the affected FOB and its services stay active.
  A second start while the task is active should be refused. Run at War Levels
  3, 4, 6, 7, and 9 against a faction with those vehicles. Check the RPT for the
  actual unit mix, verify each escort arrives, and check that escorts withdraw
  or are cleaned up when the task ends.
- On a copy of the campaign, leave the FOB with two or more fighting raiders
  at the core and only downed FIA remaining. Check the warning, then the blast
  and failure after 60 seconds of uninterrupted enemy control. Retest by
  contesting before detonation, then withdrawing: it should need a full new
  countdown. A capture in progress at the hold deadline must not award a win.
- Destroy the core in combat on a separate test. In both loss cases verify
  that services and the travel marker disappear, the other FOB stays active,
  and the destroyed FOB does not return after save/reload.
- On another copy, disband during the warning or fighting and check for a
  canceled task, with no new raiders spawning afterward. Verify that an HQ
  defense can run at the same time with its own task and result.
- Check the automatic trigger above and below War Level 3, including on a
  dedicated server with players near one FOB but not the other.

## Multiplayer checklist

- Select Watchpost and verify its existing behavior. Select both FOB types and check the price displayed in Establish Outpost. Non-commanders and underfunded factions must not establish a site.
- Buy a FOB and verify exactly one crate spawns at HQ and resources are charged once. Have a joined rebel load, drive, and unload it and build while the commander stays at HQ. Arriving empty-handed, keeping the kit loaded, or leaving it on a sling must not build. Check that an obstruction keeps the plan and crate until the site is clear.
- Drop the kit outside HQ near enemies on a disposable campaign. Check that contesting it resets the countdown, and that abandoning it for 60 seconds fails the plan with no refund. Repeat with a destroyed crate or loaded vehicle. Verify voluntary cancellation is refused away from HQ and refunds an intact kit unloaded at HQ.
- Save and restart with a pending kit away from HQ: exactly one crate returns near the last dry position with no second charge. Load a Test 12 campaign with a pending plan and verify it gets a crate at HQ without a charge. An old Test 04 credit should still pay for the matching package.
- At War Level 1, check that a second active FOB is refused. At War Level 2, build another, disband it and establish it in the released footprint. Destroy rather than disband the other FOB and check that the default spacing still applies to its old site.
- Build a standard and a fortified FOB. Both should start with an empty roster; only the fortified FOB should start with AA/AT, both uncrewed. Buy more than four units of mixed types through the normal garrison sliders, check the outpost limit, and verify that some riflemen crew enabled statics while the rest defend or patrol. Move an uncrewed fortified weapon on dry ground within the FOB and save/restart; verify the exact weapon and roster come back once.
- Load an older campaign with an existing four-slot roster and crewed AA/AT. Verify existing infantry and paid crews appear as normal troops and the saved weapons still occupy their previous positions. Check that losing a gunner does not delete the weapon. Check that walking away despawns the AI but an active Defend FOB raid keeps its defenders active.
- Open **Buy Static Weapons** at the flag as commander and as a joined rebel. Compare available statics and prices with HQ at the same War Level. Buy a weapon and check the expected wallet, confirm it spawns empty at that FOB, move it, then save/reload and confirm exactly one returns. Confirm the shop refuses purchases far from the flag, under attack, or without enough money.
- Verify fortified placement is rejected without a charge at War Level 4 and allowed at War Level 5; if War Level drops before arrival, the plan should wait without another charge.
- Verify the flag, attached laptop, movable arsenal, instant garrison window, and map travel after joining in progress. Move HQ and verify FOB travel targets the new HQ.
- On a restored two-FOB campaign, use bases with different nearby sites. Request each mission category (including Random) across both laptops as the host and a joined player. Allow active tasks to clear between requests of the same type. Check that the selected target uses the requesting FOB, a Supply Run crate starts at that FOB, and existing HQ turn-ins still point to HQ. If a category has no eligible local target, it should report that instead of starting near HQ.
- Compare with Petros: his Supply Run crate should still start at HQ. On a separate copy of the package and campaign, remove only `a3a_stonks.pbo` and verify that the campaign loads and Petros can still offer missions. Do not save over the original campaign during this test.
