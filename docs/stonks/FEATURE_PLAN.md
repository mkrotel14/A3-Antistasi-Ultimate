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

### Respawn, population, and economy seams

The current respawn path places players around `respawnTeamPlayer`, the central
HQ marker. Death handling and existing HR loss are in
`core/functions/Revive/fn_respawn.sqf` and
`core/functions/proxy/fn_onPlayerRespawn.sqf`.

City population and rebel support are stored in `A3A_townData` and consumed by
`fn_resourceCheck_cities.sqf`. Existing economy production counts owned
factories, but their effect is currently a fixed resource boost. Stonks should
add an adapter rather than replace those global variables.

`fn_rebuildAssets.sqf` is the delivery reference for factory logistics. It
creates a supply crate at HQ, enables rope/logistics interaction, creates a
task, waits for the crate to reach the target, handles destruction or movement
failure, and then calls the appropriate rebuild function. Factory supply can
reuse this lifecycle with a distinct task prefix and completion callback.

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
service radius
minimum separation radius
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
   zones, surface, maximum FOB count, enemy proximity, and separation from the
   central HQ and every existing FOB.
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

### FOB spacing and radius

There can be multiple active FOBs. To prevent a stack of overlapping bases, the
server must enforce a configurable `STK_fobMinimumSeparation` from:

- the central HQ service area;
- every active or deploying FOB;
- optionally, selected cities and other protected locations.

The placement UI should draw the existing FOB exclusion circles and reject a
candidate if the candidate's center is inside another FOB's exclusion radius.
The server repeats this check at deployment time, because client placement
 previews are not authoritative. A destroyed FOB may continue reserving its
 location until rebuilt or explicitly removed, according to the campaign
setting, so repeated destruction cannot be used to create overlapping bases.

`STK_fobMinimumSeparation` is separate from `STK_fobServiceRadius`. The first
controls how far apart FOB centers must be; the second controls where the FOB's
arsenal, Bazaar, laptop, respawn, defense, and local services are considered
available. The default should be large enough that service circles do not
meaningfully overlap, while remaining configurable in the mission parameters.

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

## Feature 4: city and FOB respawn network

### Goal

Add a deliberate respawn network after the FOB lifecycle works. Initially,
players can respawn at eligible cities. Active HQ/FOBs and later connected
factory sites can become additional destinations through the same network.
Respawn is a campaign resource decision, not a free teleport.

### Respawn rules

The first version should use these rules:

- The server presents only valid, friendly, active destinations.
- City respawn costs a configurable amount of HR.
- If the faction has insufficient HR, the server may charge the selected
  city's population instead, using a configurable population cost.
- Population is charged atomically with the respawn request. A failed or
  cancelled request must not consume either resource.
- If a city's population reaches the configured death threshold, the city is
  marked dead, removed from the city-respawn list, and receives the intended
  campaign consequence: loss of its respawn support and the normal city-loss
  state/notification. The integration with `destroyedSites` and `A3A_townData`
  must be tested so it does not falsely trigger a rebuild or victory/loss
  condition.
- HQ remains available as the fallback central destination. FOB respawn is
  available only while its core is active.

The default values are mission parameters, not hard-coded gameplay constants.
The initial configuration should include at least:

```text
initial HR
HR cost per city respawn
population cost when HR is unavailable
city population death threshold
remote respawn HR cost
remote respawn resource cost
```

They should be visible in the Antistasi mission-parameter menu when creating a
campaign and follow the existing save-lock behavior. A later admin/debug menu
can expose live tuning, but changing values mid-campaign must be deliberate and
server-authorized.

### Implementation shape

1. Add a Stonks respawn destination selector around the existing respawn flow;
   do not create independent engine respawn markers for every city.
2. Have the client request a destination and the server validate ownership,
   city population, FOB state, enemy proximity, and available funds.
3. Charge HR first for a city. If the configured fallback is enabled and HR is
   insufficient, charge population instead. Remote destinations require the
   configured HR plus resource cost.
4. Store Stonks population deltas, dead-city state, and remote-respawn unlocks
   in a versioned `STK_respawnSaveData` payload alongside `STK_fobSaveData`.
5. On respawn, place the player at a validated position inside the destination
   service area and clear stale disguise/captive state.

The server must use one transaction function for validation and charging so two
players cannot spend the same HR, population, or resources concurrently. The
UI should show the destination, price, fallback price, and the consequence of
exhausting city population before confirmation.

### FOB relationship

FOBs provide a safe forward respawn destination once active. Their core must be
alive, registered, and not in a disabled/defense-failed state. The basic FOB
feature does not require factories yet; this keeps placement, persistence,
defense, and respawn independently testable.

## Feature 5: factory supply and remote production

This feature comes after the FOB system and city respawn are stable.

### Goal

An owned factory can request a supply mission that connects it to the rebel
logistics network. The player gets a red supply box, transports it to HQ or an
active FOB, and gains the configured HR/resource production and remote respawn
capability associated with that connection.

The factory mission can be requested from Petros or any active FOB laptop. It
must choose an owned, active factory and refuse duplicate active deliveries for
the same factory.

### Mission lifecycle

1. The server validates that the selected factory is rebel-owned, active, and
   has no active supply task.
2. It creates a namespaced task such as `STK_FACTORY_SUPPLY_<factory>` and
   spawns a red logistics crate using the same rope/load actions and failure
   handling as `fn_rebuildAssets.sqf`.
3. The crate is delivered to the selected HQ/FOB service radius. It must be
   stationary and unattached for the configured completion timer.
4. Success records the factory connection, enables its remote output, and
   unlocks the corresponding remote respawn destination.
5. If the factory changes ownership or is destroyed, its connection is disabled
   and the remote destination disappears until it is repaired and supplied
   again.

### Production model

Mission-creation parameters should define separate values for:

- base resource production per connected factory and interval;
- base HR production per connected factory and interval;
- optional factory-type multiplier;
- remote respawn HR cost and resource cost;
- delivery cost, cooldown, and failed-delivery refund behavior.

This makes factory ownership more than the current fixed resource multiplier.
The Stonks adapter should subscribe to the existing resource-change cycle or
server economy tick, while preserving normal city/factory income. It must not
apply the same bonus repeatedly on every tick.

### Remote respawn rule

City respawn remains the simple HR-first/population-fallback path. A connected
factory/FOB logistics network unlocks non-city respawn, but those destinations
use both HR and resources as configured. This makes cities the accessible
starting network and logistics a progression system.

The safer MVP destination is the receiving HQ/FOB only. Factory-site respawn
can be added after enemy proximity and factory defense rules are proven.

## Delivery phases

### Phase 0 — design and seams

- Create the `stonks` addon skeleton and register it with HEMTT.
- Add configuration values for maximum FOB count, FOB service radius, minimum
  FOB separation, costs, destruction behavior, disguise cooldown, and
  proximity radius.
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

### Phase 4 — city and FOB respawn

- Add mission parameters and server-side respawn destination validation.
- Implement HR-first city charges and population fallback.
- Implement dead-city threshold/state and save/load migration.
- Add HQ/FOB respawn, safe placement, reconnect handling, and transaction
  tests.

### Phase 5 — factory logistics and production

- Add the laptop/Petros factory selection request.
- Reuse the supply-crate delivery lifecycle with `STK_` tasks and callbacks.
- Add connected-factory state, HR/resource output, cooldowns, and save/load.
- Enable remote respawn only after successful delivery and verify ownership or
  destruction immediately disables it.

### Phase 6 — disguise MVP

- Add entry checks, `STK_disguised` state, status icon, and break conditions.
- Integrate civilian clothing detection without changing item theft behavior.
- Test interaction with existing undercover, civilians, rebel AI, enemy AI,
  FOB proximity, vehicle use, damage, and reconnects.

### Phase 7 — balancing and release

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
- A commander can deploy multiple FOBs by carrying/placing the approved kit.
- FOB placement rejects overlap with HQ and existing active/deploying FOBs
  using the configured minimum separation radius.
- Each FOB has an independent service radius and defense core.
- The FOB has working arsenal, purchase, map/laptop, flag, and travel services.
- Arsenal contents/unlocks are shared exactly as designed and do not duplicate
  or reset on FOB creation.
- FOB state survives save/load and JIP.
- Defend Petros still works; Defend FOB is a separate working task.
- Destroying the FOB core disables the FOB and removes it from travel.

### Respawn and factory logistics

- City destinations charge HR, then use the configured population fallback when
  HR is unavailable.
- Exhausting a city's population removes it from respawn and applies the
  documented dead-city consequence.
- HQ and active FOBs respawn safely and survive save/load.
- A factory supply request creates one delivery task and cannot duplicate it.
- A delivered factory box enables only the configured HR/resource production
  and remote respawn destinations.
- Factory loss, destruction, or failed delivery disables its connection without
  corrupting city or normal Antistasi economy state.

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
8. What are the initial default values for HR respawn cost, population fallback
   cost, city death threshold, remote HR/resource cost, and factory HR/resource
   output?
9. Should factory supply connect the receiving HQ/FOB, the factory itself, or
   both as remote respawn destinations?
