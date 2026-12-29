# Stonks personal fast travel

- On foot, only the caller moves. Squadmates, their vehicles, and the vehicles' occupants are not included in validation or movement.
- In a vehicle, only its driver can start travel. The vehicle moves as one object, keeping players and AI in their current seats. Passengers cannot start it.
- Existing High Command group movement is separate. Rally-point travel starts within 50 m of HQ or inside an active FOB's service radius. It consumes a rally charge only after a successful move.
- Personal travel rechecks the caller, destination, and enemy proximity after the countdown. It cancels if there is no empty dry placement.

## FOB destinations

[FOB deployment](FIRST_FOB.md) creates and publishes a marker for each active FOB
with a live core. Radio travel accepts those markers from its destination map and
rechecks the list before arrival. It also accepts them as origins in the 50 m
friendly-origin mode. The FOB flag offers direct travel to HQ or the rally point,
plus the personal travel picker. The Ultimate map context menu offers Fast Travel
and commander Garrison on the FOB marker. The dedicated FOB
travel list does not add FOBs to Antistasi's `markersX`.

## Disposable multiplayer checks

1. From a shared group, leave one player in a vehicle far away (repeat with an
   AI or player in a driverless or immobilized vehicle). Fast travel from the
   other player on foot using the radio, then repeat using a rally point from HQ.
   Only the on-foot player should move. The rally should spend one charge.
2. In one vehicle, try as passenger first, then as driver. Only the driver
   should be able to initiate it. Verify all seats are preserved and a second
   vehicle and any dismounted group members stay behind.
3. Repeat with towing, nearby enemies, a blocked arrival, a seat change during
   the countdown, zero rally charges, and disabled fast travel. Check that a
   denied trip does not spend a charge or leave input locked. Verify ordinary
   High Command travel still moves the selected AI group.
4. Deploy a FOB on the disposable server. Choose its marker via radio travel,
   including as a JIP client. Destroy its core while a client is counting down;
   they should not arrive at the FOB.

Rally charges still use Antistasi's existing shared variable. Simultaneous
rally use and seat/locality behavior should be checked on a dedicated server.
