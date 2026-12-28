# Stonks gameplay plan

Status: design and code reconnaissance only. No gameplay code has been changed
for these features yet.

This document describes how to implement the three requested Stonks features
while keeping them isolated from Antistasi Ultimate and mergeable with future
upstream updates.

## Design principles

1. Stonks behavior lives in `A3A/addons/stonks/` and uses the `STK_` namespace.
2. Existing Antistasi systems are integrated through CBA events and public
   functions wherever possible.
3. Bazaar is an existing addon. Stonks will not copy or replace Bazaar; it will
   expose FOB context to it through a small adapter only if required.
4. The server owns persistent FOB state, object creation, destruction, costs,
   missions, and teleport validation. Clients only request actions and render
   local UI/icons.
5. Every feature must work in multiplayer, survive save/load where appropriate,
   and be testable on a separate server before Green Sea is touched.

## Current code map

### Central HQ and Petros

The current game has one central HQ represented by the marker `Synd_HQ` and
global objects `boxX`, `mapX`, `flagX`, and `vehicleBox`. Petros is created by
`A3A_fnc_createPetros` and initialized by `A3A_fnc_initPetros`.

Relevant code:

- `A3A/addons/core/functions/Base/fn_moveHQ.sqf` moves the HQ and clears its
  garrison.
- `fn_buildHQ.sqf` stops Petros and calls `fn_relocateHQObjects.sqf`.
- `fn_relocateHQObjects.sqf` moves the global HQ objects and `Synd_HQ` marker.
- `fn_attackHQ.sqf` creates the existing Defend HQ mission.
- `fn_missionRequest.sqf` uses Petros as the mission origin and message source.
- `fn_saveLoop.sqf` persists the HQ position and object positions.

The requested behavior should therefore leave `Synd_HQ`, Petros, and the
original HQ objects as the permanent central HQ. The existing Move HQ action
must be hidden, disabled, or repurposed for the central HQ rather than allowing
Petros to become mobile again.

### Commander menu and deployable actions

The commander menu is in `A3A/addons/scrt/`:

- `UI/fn_ui_populateCommanderMenu.sqf` fills the support and garrison combo
  boxes.
- `UI/fn_ui_setOutpostCost.sqf` calculates costs for watchposts, AA, AT, and
  HMG emplacements.
- `UI/fn_ui_establishOutpostEventHandler.sqf` handles map placement and sends a
  server request.
- `Outpost/fn_outpost_create*.sqf` creates the server-side deployment task and
  resulting outpost.

An FOB should follow this same request/task/placement pattern, but it is a
Stonks deployment rather than an Antistasi outpost. The initial UX can add
`FOB` to the existing garrison/deployment selector. A dedicated Stonks tab can
come later if the FOB controls grow beyond placement and management.

### Fast travel and rally points

The broad fast-travel implementation is
`A3A/addons/core/functions/Dialogs/fn_fastTravelRadio.sqf`. It currently rejects
the call when the initiating player is a vehicle passenger:

```sqf
if (!_esHC && {!isNull objectParent player && {driver objectParent player != player}}) exitWith { ... };
```

It then moves each group member and moves a vehicle when iterating its driver.
The rally-specific path is `scrt/Rally/fn_rally_travelToRallyPoint.sqf`, which
currently rejects any player in a vehicle. Both paths need one shared Stonks
vehicle/group movement helper so passengers can initiate travel and a vehicle
is moved exactly once with all eligible occupants preserved.

### Undercover and civilian behavior

The existing undercover implementation is in:

- `core/functions/Undercover/fn_canGoUndercover.sqf`
- `core/functions/Undercover/fn_goUndercover.sqf`
- `core/functions/AI/fn_undercoverAI.sqf`

It uses `setCaptive true`, civilian uniforms, and a loop that breaks cover on
reported state, suspicious clothing, suspicious vehicles, restricted areas,
or other detection conditions. It does not actually change the player's Arma
side to `civilian`; that is intentional, because changing sides would damage
group ownership, network behavior, and rebel systems. Stonks disguise should
use a separate `STK_disguised` state built on the same safe `setCaptive`
mechanism.

### Save/load extension point

Antistasi already exposes the correct plugin mechanism:

- `CBA_EVENT_SERVER_GAME_SAVE` receives a plugin hashmap to write into.
- `CBA_EVENT_SERVER_GAME_LOAD` receives the saved plugin hashmap.
- `CBA_EVENT_SERVER_GAME_SAVED` fires after the namespace save succeeds.

FOB records should be stored under one namespaced key such as
`STK_fobSaveData`. Disguise is transient player state and should not be saved.

## Feature 1: permanent central HQ and FOB network

### Goal

Keep Petros at the central HQ and allow the commander to deploy multiple
forward operating bases. Each FOB should provide a local arsenal, Bazaar access,
flag, map/laptop mission access, and travel links while remaining vulnerable to
an explicit FOB defense mission.

### Proposed data model

The server owns `STK_fobs`, an array or hashmap of records. Each record should
contain at least:

```text
id
position and direction
state: deploying | active | destroyed
service object references
core building reference
marker name
laptop reference
garrison/defense metadata
```

Object references are runtime-only. The save payload stores positions, object
classes, direction, active/destroyed state, and any state needed to rebuild the
FOB after load.

The central HQ is not an entry in this collection initially. That avoids
silently changing the semantics of `Synd_HQ`, Petros death, HQ attacks, and
legacy campaign saves.

### Deployment flow

1. Commander selects `FOB` from the commander deployment menu.
2. The client validates obvious placement rules and shows a placement marker.
3. The server validates commander permission, resources, distance from hostile
   zones, surface, overlap, maximum FOB count, and enemy proximity.
4. A placeable FOB kit is consumed or a deployment task is created. The kit
   should be carried to the selected location, matching the requested physical
   commitment instead of instant remote construction.
5. On placement, the server creates the core building and service objects,
   registers the FOB, creates its marker, and enables its services.
6. The deployment task succeeds only after the core object is built and the
   FOB is registered.

The exact kit implementation should reuse the established placement flow used
by rally points (`HR_GRG_fnc_confirmPlacement`) if that gives us a safe movable
object. It must not silently spawn the FOB at the map click location without a
carrying/deployment step.

### FOB services

Each active FOB gets:

- a flag and Stonks FOB marker;
- a central destructible building/core;
- an arsenal object linked to the same global JNA inventory as the HQ;
- a Bazaar/red purchase object or interaction using the existing Bazaar
  functions, with `STK_fnc_isAtServiceLocation` replacing hard-coded HQ-only
  checks where necessary;
- a map/mission laptop;
- a travel interaction to the central HQ and other active FOBs.

The arsenal must be tested for shared unlocks and shared contents. We should
not maintain a second item database per FOB unless the game design explicitly
changes later.

### Mission laptop

The existing mission generator hard-codes Petros as its origin and message
source. The clean implementation is:

1. Add a small optional origin parameter/seam to the mission request path while
   preserving the current Petros call signature.
2. Let `STK_fnc_requestMissionFromFob` pass the FOB marker/position as the
   mission origin and laptop requester.
3. Keep Petros as the default for all existing mission requests.
4. Reuse the existing mission types and task creation; do not duplicate every
   mission implementation inside Stonks.

If a clean optional parameter cannot be introduced without a core patch, the
fallback is a Stonks adapter that selects the mission origin and calls the
existing generator, with the unavoidable compatibility patch kept to one
small, documented upstream file change.

### Defend Petros and defend FOB

Defend Petros remains the existing `DEF_HQ` behavior and continues to target
the central HQ/Petros.

Each active FOB gets a separate defense mission:

- target is the FOB core, not Petros;
- task ID is namespaced, for example `STK_DEF_FOB_<id>`;
- attack force and timeout can initially reuse the balance logic from
  `fn_attackHQ.sqf`;
- if the core is destroyed, the FOB becomes `destroyed`, services are disabled,
  the marker is changed/removed, and the travel destination disappears;
- the campaign should not automatically delete the save record, so a future
  rebuild/recovery feature is possible;
- destroyed FOB behavior, recovery cost, and whether its garrison is lost are
  explicit settings rather than accidental side effects.

The first version should use a single core object with a `Killed`/damage
handler. A more elaborate multi-building FOB health model can follow later.

### Travel network

Active FOBs should be valid destinations in both fast travel and rally-style
travel. The travel network should be represented by Stonks records rather than
pretending every FOB is an Antistasi map location. This keeps `markersX` and
enemy-site logic intact.

Rules for the first version:

- origin must be the HQ or an active FOB;
- destination must be the HQ or an active FOB;
- destination cannot be enemy-surrounded or under a forced attack;
- the whole player's group can travel;
- a player passenger may initiate travel if the vehicle and driver are valid;
- a vehicle is moved once and its eligible group occupants stay together;
- incapacitated units follow existing travel safety rules.

## Feature 2: passenger-friendly teleport

### Goal

Remove the unnecessary rule that prevents a player from starting group travel
because another group member is in a vehicle, or because the initiating player
is a passenger.

### Implementation

Create a Stonks helper with these responsibilities:

1. Gather the selected group and identify every vehicle represented by its
   members.
2. Validate each vehicle once: alive, movable, not a boat if that remains an
   intentional restriction, and with a valid driver or allowed player crew.
3. Choose a safe destination for each vehicle.
4. Move the vehicle once; do not teleport each passenger individually.
5. Move on-foot group members normally.
6. Preserve the existing enemy, towing, incapacitated, and AI-control checks
   unless a separate design decision changes them.

The two narrow existing restrictions to remove are the passenger rejection in
`fn_fastTravelRadio.sqf` and the in-vehicle rejection in
`fn_rally_travelToRallyPoint.sqf`. We should not weaken the enemy-zone checks or
allow an AI-controlled group to bypass its current ownership rules.

## Feature 3: civilian disguise

### Goal

Add a second, explicit disguise state for wearing civilian clothing. Enemies
should initially treat the player as non-hostile, but disguise should be
fragile: firing, throwing explosives, drawing/using a weapon where detectable,
or returning too close to rebel forces/FOBs breaks it.

### Why this is not a side switch

Arma 3 side is not a safe per-player disguise toggle. Changing the player's
side would affect group membership, AI ownership, friendly-fire rules, and
mission-side logic. The implementation should instead use:

- `player setCaptive true` while disguised;
- a `STK_disguised` variable replicated to the server as needed;
- visual/status feedback that is local to the disguised player;
- a server-authoritative break event for actions and proximity.

This produces the intended gameplay result without corrupting the rebel side.

### Entry rules

The first version can require:

- a valid civilian uniform from `A3A_faction_civ get "uniforms"`;
- no visible primary, secondary, or handgun weapon;
- no vest, armored headgear, NVG, tow rope, or incompatible vehicle;
- not already undercover or disguised;
- not recently reported and not currently spotted;
- not inside a rebel FOB or too close to the central HQ/rebel formation.

Taking civilian clothes should remain allowed; the system only evaluates the
current loadout when entering or maintaining disguise.

### Break rules

The MVP should break disguise on:

- `Fired` or grenade/explosive use;
- weapon use/raise if a reliable engine event can detect it;
- damage or an explicit report event;
- entering a rebel FOB/core service area or getting too close to rebel troops;
- entering an incompatible vehicle;
- being detected by the existing undercover/detection logic.

“Pointing a gun” is not always exposed as a reliable single Arma event. It
should be implemented only when the engine state can be detected consistently;
otherwise firing is the guaranteed break condition and weapon visibility is
checked by the monitor.

When broken, the player becomes non-captive, receives a clear reason, loses the
disguise icon, and gets a short compromised cooldown to prevent immediate
re-entry.

### Visual feedback

Add a local `drawIcon3D`/HUD indicator for the player while disguised. It should
be a detective/disguise symbol, not a world marker that tells enemies where the
player is. The status should also be visible in the Stonks interaction or hint
layer.

## Delivery phases

### Phase 0 — design and seams

- Create the `stonks` addon skeleton and register it with HEMTT.
- Add configuration values for maximum FOB count, costs, destruction behavior,
  disguise cooldown, and proximity radius.
- Add the save/load plugin handler and a small diagnostics logger.
- Decide exact FOB kit class, core building class, and shared arsenal/Bazaar
  interaction classes.

### Phase 1 — passenger-friendly travel

- Implement the shared vehicle/group travel helper.
- Integrate HQ/rally/FOB destinations through Stonks adapters.
- Test passengers, drivers, multiple vehicles, AI units, incapacitated units,
  towing, enemy proximity, and simultaneous travel requests.

### Phase 2 — fixed Petros and one FOB

- Disable only central-HQ relocation behavior for the Stonks build.
- Add commander-menu FOB placement and one persistent FOB record.
- Spawn the core, flag, map, laptop, arsenal, and purchase interaction.
- Add save/load and restart validation.

### Phase 3 — FOB defense and network

- Add FOB defense tasks and core destruction handling.
- Add multiple FOBs, marker management, active/destroyed state, and HQ/FOB
  travel.
- Add mission laptop requests with FOB origin.
- Verify that Petros defense and FOB defense can coexist without sharing task
  IDs or state variables.

### Phase 4 — disguise MVP

- Add entry checks, `STK_disguised` state, status icon, and break conditions.
- Integrate civilian clothing detection without changing item theft behavior.
- Test interaction with existing undercover, civilians, rebel AI, enemy AI,
  FOB proximity, vehicle use, damage, and reconnects.

### Phase 5 — balancing and release

- Run `hemtt check` and `hemtt build`.
- Test on a disposable server and a fresh campaign.
- Test loading a pre-Stonks campaign with no FOB save data.
- Test repeated saves, server restart, JIP, player disconnect/reconnect, and
  simultaneous FOB use.
- Only then produce a signed build for the live server.

## Acceptance criteria

### FOBs

- Petros remains at the central HQ and is never required to travel with the
  group.
- A commander can deploy a FOB by carrying/placing the approved kit.
- The FOB has working arsenal, purchase, map/laptop, flag, and travel services.
- Arsenal contents/unlocks are shared exactly as designed and do not duplicate
  or reset on FOB creation.
- FOB state survives save/load and JIP.
- Defend Petros still works; Defend FOB is a separate working task.
- Destroying the FOB core disables the FOB and removes it from travel.

### Teleport

- A passenger can initiate group travel when the vehicle is valid.
- A vehicle with multiple group members moves once with its occupants intact.
- Existing enemy and safety restrictions still apply.

### Disguise

- Civilian clothing can enter disguise without disabling clothing acquisition.
- Enemy AI initially treats the disguised player as non-hostile.
- Rebel proximity, firing, damage, or incompatible behavior breaks disguise.
- The status icon is clear to the player and does not leak a marker to enemies.
- Reconnect and respawn cannot leave a stale captive/disguise state.

## Open decisions before implementation

1. What object should be the FOB kit and what building should be its destructible
   core?
2. Should there be a hard FOB limit, and what are the money/human-resource
   costs?
3. When a FOB is destroyed, can it be rebuilt at the same location, or is the
   save record permanently lost?
4. Should missions requested from a FOB target near that FOB, or should some
   mission types remain globally centered on the central HQ?
5. Should FOB purchase access use Bazaar's shared stock and war chest exactly,
   or should FOB purchases be limited by proximity/ownership rules?
6. Should passenger-friendly travel apply to every existing fast-travel route,
   or only HQ/FOB/rally travel?
7. Which exact actions count as “pointing a gun” for disguise purposes if Arma
   does not expose a reliable event for it?
