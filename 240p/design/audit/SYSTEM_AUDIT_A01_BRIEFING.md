# 240p v0.8.1 — System Audit A01 and briefing contract
2026-12-13 | NULLFORM IX | read-only audit; no implementation authorization
Source: original 240p-v0.8.1.zip/index.html, SHA-256 92480a63c2305aeeddac4031d8fba58060d66d6c7190804b3c124976a2023ace. 2,382 lines, 146,496 bytes. DEV_UNLOCK_ALL true. No source uploaded. Prior initial review and R1 narrative candidate preserved.
Method: inspect original HTML; evaluate original game modules before boot in Node VM with localStorage stub and no-op audio, synthetic snapshot buffer for non-visual rule tests. 15 initial targeted probes + 3 additional checks (40-node signal enumeration, tutorial, log timer); not full playthrough, not rendering/audio tests, not comprehensive regression. Priority proposed by planner, not accepted.

## A. Reproduced rule defects and policy issues
| ID | priority | original code | observation |
|---|---|---|---|
| A01 | P0 | 87,799–802 | 40/40 nodes have no traffic light; hash final signed bitwise XOR yields negative values and upper bound below 0.5. Exact grid hashes min -0.481313643977046 max 0.4246321143582463, threshold >0.45, zero lights. Local arithmetic-only unsigned-final candidate gives 25/40, not a recommended untested patch (hash affects all visuals); review other callsites. |
| A02 | P0 | 839,860–873,933–951 | assign free car to pickup at same position -> TO_PICKUP, empty path, still stuck after City.update(1). RouteTo same-node transitions require review incl drop/rejoin. |
| A03 | P0 | 1124,1136,1510–1523 | after night 3 end, saved zero-based nightIdx 3 (night 4); buy codec in END shop overwrites to 2 (night 3). Can break chronology on restart. |
| A04 | P0 | 1188–1193,1253–1256,2053 | select CAB-02 with no opened feed -> selected camera remains CAB-01. REPORT uses selected car, FOCUS selected feed. Map dispatch also sets car directly. |
| A05 | P0 | 963–965,1296 | TRUST 4 -> 0 via expired call, state remains SHIFT. Zero TRUST rule not uniformly enforced. |
| A06 | P0 | 1336–1337,1658–1665 | HQ story msg timer expires while CHECK panel active; reproduced msg empty with check still active. |
| A07 | P0 | 1077–1083,250–264 | initial tutorial forces DOOR on IDLE CAB-01 (eligible false); ordinary rule says moving only. PC K can also terminate tutorial anomaly despite KILL hidden (static). |
| A08 | P1 | 1235,1375–1385 | UNLISTED curse exceeds maxConcurrent=2 (observed 3). |
| A09 | P1 | 1375–1385,1038 | existing anomaly at curse expiry consumes scheduled UNLISTED anomaly (observed zero after clearing); quick completion clears curse too (static). Text says always follows; clarify whether risk or guarantee. |
| A10 | P1 | 1510–1523 | endShift clears active anomaly without report/incident (observed missed=0). Need fair handoff semantics, not necessarily automatic failure. |
| A11 | P1 | 1257–1261,1284–1293,1957–1969 | incident shows REVEAL but no saved snapshot (observed missed=1 snapshot=false). SHIFT LOG only one selected success, 8p/64p reconstructed, not actual observed feed or complete history. |
| A12 | P1 | 833,1366–1373 | CHARGING battery 40% manually assignable, AUTO excludes; contradicts tutorial. Decide policy or clarify manual override. |
| A13 | P1 | 1121–1125 | resetProgress retains maxUnlocked=5; developer unlock persisted in same save key. Need clean release save / explicit reset policy. |
| A14 | P2 policy | 1276–1282 | KILL retains streak 3; decide intended. |
| A15 | P2 policy | 282,1017,1284 | EMPTY incident at destination calls endAnomaly, restores rider, ALIGHTING proceeds. Potential story/accounting mismatch; no inferred death. |
| A16 | P2 | 1299–1303 | paused update advances g.t by dt but not elapsed. Affects signals/visuals after resume. |
| A17 | policy | 1500–1508 | no caught/missed etc with TRUST=100 returns B before fare performance. No-anomaly case catchRate=1; review grading. |
| A18 | release | 1519–1523,1979 | night 6 end saves night 7 (WIP), NEXT NIGHT leads to WIP. Fine for alpha only. |

Additional static risks: ROAD CHECK asks current signal and grades current answer (no blackout guard in redAhead, lines 578/1392; original grid has no signals, so latent after repair); CABIN CHECK may become visually unanswerable if EMPTY arises, only fare change voids it; PING displays all CABIN feeds at 16p without privacy penalty (explicitly define as permitted low-res diagnostic, or adjust later); REPORT menu height 44+46*n, y=104 -> 9 types bottom=562>540; keyboard K available night 1; active clock begins after tutorial, which has no timed auto-spawns but City update and controls remain active; fixed log timer 8 sec, 50px message area supports two lines, desktop approx 53 chars per 12px monospace line (not pixel-tested); shift title 2.2s overlay runs with shift timer. Current grading/economy, anomaly minRes are design targets not proof of visual detectability. No global hash change recommended without comparing visuals and night difficulty because traffic, buildings, weather, NPCs etc use hash.

## B. Briefing contract (proposal only)
Reuse existing states TITLE -> BRIEF -> SHIFT -> END -> SHOP (optional) -> BRIEF. FIRED -> retry same brief. Do not add six mandatory screens or a new state machine. CLOCK IN/OUT are presentation labels, not separate mechanics. Existing G.NIGHTS fields brief/newThing/goal/log/epitaph already support data-driven content; add optional personnel/supervisor note/system notice fields only if producer approves.
- BRIEF: actual night title/number, actual fleetSize including upgrades, 2–3 lines narrative, 1–2 lines operational notice, actual goal, one CLOCK IN button. Keep previous controls as optional reference; compact layout on PC/phone.
- Night 1–2: genuine novice contractor, probationary (narrative status only, not new stats). First night normal mechanical practice, subtle last hint; second night passenger count and small discrepancy. Night 3 active status only narrative progression by night number. No new salary/family/debt system. Bank is contractor account/shift settlement, not guaranteed wage. Retain existing 240/270/300/300/300/300s and 2/3/4/4/5/5 fleet, goals; difficulty adjustments separately approved.
- Preserve tutorial functional instructions and ensure every tutorial example obeys its own rules. Training clock can remain --:--; no ordinary calls until tutorial ends. Never grade the player on an invisible or logically impossible condition.
- Fixed lore revealed in briefing/epitaph (not solely timed chat). Runtime claims must either refer to explicitly labeled archive/reports or reflect an actual event; no mandatory observation inferred from RNG. Nonessential logs may remain ephemeral; essential logs need reliable delivery/review.
- END: actual caught/missed/fare/trust stats, optional one archival status line clearly distinct from shift outcomes. Do not claim all faults resolved when outstanding incidents exist. Do not label the log 8p as actual observed resolution. Preserve current progression/retry/replay; chapter-based story, not real calendar unless implemented.
- Final choice remains prospective and separate from ordinary REPORT; neither outcome changes earlier safety rules. No final scene implemented yet.

## C. Narrative consistency corrections to R1 / briefing discussion
1. City district() HARBOR x<1.6 and INDUSTRIAL x>5.4 are not adjacent. Original event should occur at a harbor crossing or on a route from harbor to industrial, not a shared boundary. Recommend harbor crossing (candidate).
2. Voss says "I can see the summary, not your cameras" then "That is your desk." Either later give explicit authorized temporary access or replace final line with "That feed has no registered camera." Recommend latter, no added access mechanics.
3. Initial four viewers should be authorized service channels, not four humans. Assistance session 05 is not yet a implemented feature; tell via archive messages. No actual device-camera access. A literal "1 VIEWER REMAINING" before rules introduced is ambiguous; prefer "CAB-01 / SUPPORT SESSION OPEN" as optional first-night hint (not new system).
4. No fixed elapsed 30 days on night 6; use "PREVIOUS MONTH" or "ARCHIVED SESSION STILL OPEN"; replays/retries do not advance fictional calendar.
5. UNLISTED means unverified booking exception, not identical to historical coat rider; existing flash "NO RECORD OF THIS RIDER" may overstate what is known. No need to assert all random anomalies link to one passenger. Original recording and operator desk are planned story concepts, not existing source assets.
6. No voice acting: HQ transcript only; current mic is synthesized noise. Do not imply audible spoken dialogue. Voss human status provisional.
7. Night 1 proposed brief:
Your application has been approved.
Your training begins tonight.
Two cabs. Keep the riders safe.
Night 2:
Your first shift has been reviewed.
A third cab has been assigned.
Check the manifest before you report.
Fleet count in prose assumes base fleet, so if upgrade accessible, replace with "Your assigned fleet is listed below." Numeric header always dynamic.
8. Story R1 / briefing contract remain candidates. User requested audit and story priority, not source edits or balance changes. Public branch contains planning spoilers.

## D. Acceptance gates
P0: nonzero deterministic signal generation / correct blackout check semantics; same-position pickup and route states terminate; save and purchase preserve correct resume night; report/FOCUS target consistent; TRUST zero terminal state; critical logs readable; tutorial first door valid and no keyboard bypass. Release: DEV_UNLOCK_ALL off and progress reset policy, completed final chapter not WIP. Full input/render tests at 960x540/540x1240, actual browser audio, mobile device, seeded playtests and minimum p validation still required. Do not call this a fix or completed QA.
