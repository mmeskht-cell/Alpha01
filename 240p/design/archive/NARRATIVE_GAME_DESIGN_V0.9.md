# 240p — Narrative & Game Design Bible v0.9 (archive)
NULLFORM IX | 2026-12-13 | based on v0.8.1 handoff
Status: historical design candidate, not approved canon. Textual reconstruction of the previous chat design, omitting interactive mockups and decorative illustrations. No game source included.

## Scope and world
10 nights for jam (40–50 min plus shop), 11–21 deferred. 3 new anomalies (SIGN, MIRROR, OPERATOR), 1 new system (ending choice). Existing six anomaly visual rules and economy preserved. English UI, max 60 characters per line, 2–3 lines per group. No cutscenes, video or voice acting.
2087 NEON HARBOR; HALO Mobility operates driverless taxis and a predictive record reconciliation system that favors efficiency and loss reduction over accuracy. REPORT authorizes record correction, KILL contains incidents, TRUST measures compliance, bandwidth restricts observation, SHIFT LOG collects discrepancies. About a month earlier CAB-01 stopped near the HARBOR/INDUSTRIAL boundary; a booked rider vanished from official records without arrival or exit. A surviving 240p recording is CASE 240. Cause (accident, software, reality alteration) remains ambiguous.
THE UNLISTED: erased coat passenger seeks recognition, not revenge; same face, coat, seat, approaching camera. YOU: former temporary record reviewer whose objection to the original case was rejected; name/gender unspecified, memory state unspecified. M. VOSS: dry HQ supervisor; identity/impersonation uncertain. Four authorized viewers: operator, dispatch, safety, archive. Fifth viewer is the erased rider's observation record reconnecting; final feed shows operator room.
Existing anomalies: ROUTE = erased destination; LIGHTS = escaping observation; DOOR = unrecorded boarding; PASSENGER = erased rider returns; EMPTY = manifest/existence mismatch; FIGURE = traces of undelivered passenger. SIGN = erased place; MIRROR = conflicting records; OPERATOR = institutional denial.
Title: low-resolution observation, CASE 240 archive resolution, restricted truth. No new 240p renderer.
Tagline: The more you watch, the less you see.
Character lines: Voss: "A discrepancy is not an incident. Keep working." / "Your report has been received." / "I did not send the previous message." Rider transcripts: "I was here." / "You saw me." / "Can I go home now?"

## Nights (historical draft, uniform 270s proposed; actual alpha durations differ)
ACT I 1–3 Employment; ACT II 4–7 Discrepancy; ACT III 8–10 Correction. Proposed base fleet 2,3,3,4,4,5,5,6,6,6. One primary learning element per night; avoid increasing fleet and anomaly frequency together. Goals are bonus goals, not survival gates. Script initial learning incidents; defer logs during CHECK/REPORT; avoid conflicting introductions.

### 1 FIRST SHIFT — 2 cabs; observation/report; 5 fares; TRAINEE
BRIEF:
HALO Mobility runs itself. Mostly.
The cabs drive. You watch.
The more you watch, the less you see.
NEW:
Open fewer cameras to see more clearly.
Report faults before they become incidents.
HQ:
12s Welcome aboard. Your shift ends at six.
72s Open cameras share the same uplink.
146s CAB-01 logged an unbooked rider last month.
232s Probably a sensor fault. Keep watching.
EPITAPH: Someone sat in the back. Nobody booked them.
First DOOR during driving, not boarding; avoid early tutorial firing.

### 2 CABIN CREW — 3; PASSENGER; catch >=1, zero false reports
BRIEF:
More cabs tonight.
Last night was about machines.
Tonight, count the riders.
NEW:
Compare the cabin with its manifest.
An occupied seat must have a booking.
HQ:
18s Passenger counts must match the manifest.
84s CAB-01 has a booking discrepancy. Again.
157s Same seat. Same face. Different booking.
239s Do not amend the manifest yourself.
EPITAPH: The manifest was certain. The camera was not.
Introduce normal two-person fare before discrepancy; separate UNLISTED from initial tutorial.

### 3 STORMWALL — 3; EMPTY; storm x0.75, PRIVATE; 3 early catches
BRIEF:
Weather is coming in from the harbor.
The uplink will be unstable.
An occupied cab should not be empty.
NEW:
Focus on a cabin to verify its rider.
Do not confuse an empty seat with a dark one.
HQ:
15s Storm interference is within expected limits.
91s Uplink logs show a fifth viewer on your feeds.
169s Ignore it. It is probably you.
235s CAB-01 recorded a rider asking for you by name.
EPITAPH: Someone else was watching the storm.
Avoid PRIVATE on introductory EMPTY; ensure goal opportunities.

### 4 BLACKOUT — 4; district outages; net $700
BRIEF:
The grid is failing district by district.
Traffic systems may go offline.
The cabs are still expected to operate.
NEW:
Dark streets are not vehicle faults.
Check the cab, not the surrounding lights.
HQ:
20s Downtown has lost municipal power.
96s CAB-01 stopped at an empty crossing.
166s Eleven seconds. No obstacle was recorded.
243s Its previous destination is no longer listed.
EPITAPH: The city went dark. One route remained.
Distinguish street blackout from LIGHTS; no extra anomaly rate increase.

### 5 STANDING STILL — 4; FIGURE; charging; 3 early catches
BRIEF:
Longer routes tonight. Watch your batteries.
Pedestrians have been reported in traffic lanes.
Some of them do not move.
NEW:
A pedestrian should cross or step aside.
Watch those who remain in the lane.
HQ:
14s Unusual pedestrian activity near the harbor.
86s No impacts have been registered.
162s Several cabs recorded the same pedestrian.
238s The images match. The locations do not.
EPITAPH: It stood in every street but occupied none.
Normal jaywalkers move; FIGURE stays until arrival.

### 6 SURGE — 5; AUTO; festival surge; net $1,100
BRIEF:
A festival is ending on the waterfront.
Calls are flooding in.
Efficiency is expected.
NEW:
AUTO handles calls for a 25% commission.
You decide what your attention is worth.
HQ:
16s Demand exceeds manual dispatch capacity.
82s AUTO is recommended, not mandatory.
155s Reports identify the same rider in several cabs.
240s Revenue is up. Please maintain that trend.
EPITAPH: The crowd went home. One rider stayed.
Do not further shorten anomaly intervals while fleet and demand rise.

### 7 GARBLED — 5; SIGN; catch one SIGN
BRIEF:
Several street names have been revised.
Use the approved navigation data.
Report any remaining discrepancies.
NEW:
Focus on signs when their symbols change.
A damaged sign is not always an anomaly.
HQ:
17s Municipal map revisions are now active.
87s An obsolete destination remains on some signs.
164s Do not navigate to that destination.
237s ARCHIVE: CASE 240. Access denied.
EPITAPH: The street was erased. Its sign remained.

### 8 AUDIT — 6; MIRROR; end TRUST >=60
BRIEF:
Your previous reports are under review.
Continue operating as instructed.
Only verified discrepancies should be reported.
NEW:
Compare the rider with the cabin reflection.
A reflection must belong to the current scene.
HQ:
16s Your trust rating is subject to routine review.
93s CASE 240 contains an unresolved objection.
168s The objection carries your employee ID.
236s You were not authorized to retain that record.
EPITAPH: The reflection remembered what the record forgot.
Do not force AUDIT or double penalties; avoid overlapping first MIRROR with other 64p anomalies.

### 9 OPERATOR — 6; false HQ directive; catch one
BRIEF:
Some instructions may contradict your feeds.
Verify the fleet before taking action.
An official message is not proof.
NEW:
Compare HQ instructions with the live map.
Report an instruction that cannot be true.
HQ:
13s All instructions originate from authorized staff.
82s Your original objection was never withdrawn.
158s VOSS: I did not send the previous message.
239s HQ: The operator is not a verified observer.
EPITAPH: The voice of authority was only another signal.
Lower ordinary anomaly frequency; no harmful action needed to report contradiction.

### 10 240p — 6; final authorization; finish shift
BRIEF:
One unresolved fare remains.
Complete the final shift.
Leave no outstanding discrepancies.
NEW:
The final record requires your authorization.
Verify the feed before you submit it.
HQ:
15s CASE 240 has been reopened.
94s Original recording quality: 240p.
175s CAB-01 audio transcript: "You saw me."
228s Viewer 05 is requesting a final response.
EPITAPH: For the first time, the camera looked back.
210s stop new ordinary anomalies; 225s last CAB-01 fare; 235s another CABIN shows operator room; 245s coat rider final view; 255s authorization request; 270s choice. Existing anomalies resolve normally; final scene not fourth reportable anomaly. No timer on choice.

## New anomalies
SIGN: ROAD 64p, stage 1 symbol changes, 2 recurring pattern/pixel displacement, 3 symbol breaches frame. Lookalikes: roadwork, blinking/damaged signs. Hint: The sign changes. Its structure should not. Use symbols not tiny English text; validate downsampling.
MIRROR: CABIN 64p, stage 1 head direction mismatch, 2 impossible reflection position, 3 reflection occupant count mismatch. Lookalikes: passing lights/occlusion. Hint: The reflection does not match the cabin. Permanent mirror/window reflection region, not anomaly-only.
OPERATOR: map + HQ, independent of p; stage 1 "CAB-03 is stationary. Do not inspect it." while moving; 2 "CAB-03 remains stationary. Confirmed."; 3 "Ignore the map. The official record is correct." Stable contradictory state, target vehicle, PING existing rules; normal CHECK distractors excluded. Hint: The instruction contradicts the live fleet.

## Endings
Prompt: The passenger has no valid record. / How should this fare be closed?
A REPORT RIDER — CORRECTED: rider vanishes; operator seat empty.
Passenger record removed.
All discrepancies resolved.
Thank you for your cooperation.

VIEWERS: 4
One operator is missing.

B RELEASE CAB — UNRESOLVED: empty back seat, door closed.
Fare released without correction.
One discrepancy remains.
The original record has been retained.

VIEWERS: 4
Someone has stopped watching.
Choice only; TRUST/money determine grade, not ending. Final authorization separated from ordinary REPORT/KILL.

## Optional CHECK / FIRED
Do open cameras share the same uplink? YES
Should a moving cab have open doors? NO
Does FOCUS sharpen the selected feed? YES
Does every extra rider indicate a fault? NO
Does an occupied manifest prove a rider exists? NO
Does PRIVATE forbid all anomaly reports? NO
Does a dark street prove headlight failure? NO
Are all pedestrians anomalies? NO
Does AUTO take a share of each assigned fare? YES
Should a sign's symbol change without cause? NO
Should a reflection match its passenger? YES
Can an authorized instruction be wrong? YES
Dynamic questions freeze reference state; narrative ambiguity not graded.
FIRED: EMPLOYMENT TERMINATED / Your services are no longer required. / A replacement operator has been assigned.
Night 8+: OPERATOR REMOVED / Your access has been revoked. / The fleet will continue without you.
Retry: RETURN TO SHIFT.

## UX, testing, production (deferred per user)
P0 stable cab color+number, long press FOCUS only, double tap report preserved, hide unlearned controls, unified message position with distinct types. Unlock map/dispatch night 1, REPORT/FOCUS tutorial, KILL/PING/TRUST night 2, PRIVATE 3, AUTO 6. P1 SHIFT LOG actual observed p vs reveal, replay, feedback. Proposed survival targets 90% N1, 80% N2, 65–80% N3, 60–75% N5; first SIGN 70%, ending comprehension 80%; not measured. Test codec breakpoints and spare cab burden, no economy edits. Sound: regular BGM N1–2, muffled storm N3–4, drones N5–6, lingering dissonance N7–8, ordinary HQ alert N9, music stops before choice N10. Schedule Dec 13 design; 14 SIGN/MIRROR; 15 OPERATOR/N7–9; 16 finale; 17 playtest/UI; 18 fixes/freeze; 19 submission. No implementation or balance approval implied.
Additional alpha review revised the UI preference: retain current cyan/magenta, observation-based CHECK rather than knowledge quizzes. Flagged report target mismatch, log visibility timer during CHECK, report overflow for 9 types, mobile controls, successful-only SHIFT LOG, shift-end cleanup, UNLISTED concurrency, key shortcuts, codec thresholds; deferred, not fixed.
Actual alpha durations 240/270/300/300/300/300s and cars 2/3/4/4/5/5. No full playtest.

## Jam description (historical copy)
**240p**
*The more you watch, the less you see.*
Neon Harbor, 2087. You are the lone night operator at HALO Mobility, a company running a fleet of driverless taxis.
Your job is simple: dispatch cabs, monitor their cameras, and report anything that should not be there.
But your bandwidth is limited. Every camera you open makes the others less clear. Focus on one feed and the rest of the city slips into darkness.
Passengers appear without bookings. Occupied seats are empty. Figures stand motionless in traffic. Every missed anomaly costs money, trust, and eventually your job.
Across ten increasingly unsettling shifts, balance profit against vigilance, upgrade your equipment, and uncover a discrepancy that HALO refuses to acknowledge.
Someone keeps boarding CAB-01.
Someone else is watching your feeds.
And one of them knows your name.
240p is a surveillance horror and resource management game featuring procedural pixel art, dynamic audio, and two endings.
Developed by NULLFORM IX.
