# Orbital Drop support

As faction commander, stage within 50 m of central HQ while ready and on foot. Open **Commander Menu → Support → Orbital Drop**, click a clear land position, then launch. No aircraft or owned airfield is required. The default cost is **1 support point, 1 airstrike point, 10 HR, and 10,000 faction money**.

Ready rebels on foot within 50 m of HQ who have the normal **Paradrop** option enabled see a five-second, full-screen boarding countdown. Press **Escape** to stay at HQ. Players who never received the countdown or become ineligible stay behind. Nobody boarding means no charge. Boarded players see **Brace for impact**, then a short ground-side view of the descending pod and a small fire, dust, and sound burst at impact. The effect deals no damage. Players and five veteran faction infantry deploy outside the pod, regardless of its seat count. The infantry group is assigned to the commander in High Command.

If the landing zone becomes obstructed or the insertion can't be completed, the support aborts, clears the blackout, and refunds any charged cost. The default values are in `STK_Settings >> Orbital`. This does not change enemy orbital support or the stock plane paradrop.

## LAN checks

- Launch as commander with two nearby players. Have one wait out the countdown and the other press Escape. Confirm that only the player who did not opt out lands, outside the pod with exactly five faction AI. Check the four deductions and the commander’s High Command list.
- Repeat with everyone opting out, a player boarding a vehicle after accepting, a blocked landing spot, and insufficient balances. Confirm eligibility, no duplicate requests, no stuck blackout, and that aborted launches do not consume points, HR, or money.
- Watch the landing from a separate client. Confirm a visible descending pod, a small harmless impact effect, and that the stock plane paradrop still works independently.
