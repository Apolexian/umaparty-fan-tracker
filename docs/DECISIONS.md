# Decision log

Append-only. Every assumption and rule this project runs on, with who decided it
and why. If one turns out to be wrong, point at its number — say "D016 is wrong"
— and it can be traced to everything that depends on it.

**Never edit a decision in place.** Add a new entry that supersedes it and mark
the old one `SUPERSEDED BY Dxxx`, so the reasoning trail survives.

Statuses: `ACTIVE` · `SUPERSEDED BY Dxxx` · `OPEN` (not yet decided)

---

## D001 — API auth is `Authorization: <raw-token>`, no `Bearer`
**2026-08-07 · verified against the live API · ACTIVE**

`Authorization: <token>` works. `Authorization: Bearer <token>` returns 403.
No header at all returns 422 `{"detail":"Error"}`. A browser `User-Agent`
header is also required. Spec is public at `/openapi.json`.

Token lives in the `CHRONO_TOKEN` Worker secret. Never in this repo.

Do **not** call `GET /rotate` — the name implies it invalidates the key.

---

## D002 — "Average Daily Fans" is derived, not the API's `daily_average`
**2026-08-07 · verified against the 08/06 sheet · ACTIVE**
**Superseded in part by [D016](#d016) — see there for the denominator.**

The tracking sheet's "Average Daily Fans" column is **not** the API's
`daily_average` field. It is derived from `club_friend_history`:

```
mtd_avg = adjusted_fan_gain_cumulative / days_active_in_current_club
```

The API's own `daily_average` uses a different, longer window and produces a
**different ordering**, so using it would silently yield a wrong leaderboard and
a wrong promotion list.

---

## D003 — Compute day-over-day change ourselves; `daily_diff` is dead
**2026-08-07 · verified · ACTIVE**

The sheet's "Change since Prev Day" = today's `mtd_avg` − yesterday's.
The API returns `daily_diff = 0` for every single member. Unusable.

---

## D004 — Identity is `friend_viewer_id`; names are display-only
**2026-08-07 · verified · ACTIVE**

Players rename, and the sheet has already lost people to it. In the 08/06
screenshot: `yp loves curren` is now **YPurren Chan**, `Lumi@UrWall` is now
**P＠Ball** (five past names on record), `Aclone` is now **FineMo＠Aclone**.

Every name ever seen is kept in `member_names` and stays searchable, so a
member who renamed can still find themselves.

---

## D005 — Promotion sorts on MTD average daily fans
**2026-08-07 · ACTIVE**

Not total monthly gain (punishes anyone who joined late) and not lifetime
`fan_count` (favours veterans regardless of current activity).

---

## D006 — Leaders are pinned to their club but still occupy their rank
**2026-08-07 · ACTIVE — generalised by [D021](#d021)**

Leaders keep their seat through the reshuffle. They are **not** removed from the
sorted list first — they count against their club's 30 slots, so a low-ranked
leader displaces someone who earned the slot, and that person cascades down.

The displacement mechanic here is unchanged; D021 extends it to non-leaders.

---

## D007 — Club slot order and capacity
**2026-08-07 · from the sheet, left to right · SUPERSEDED BY [D020](#d020)**

The order below was the starting point. It is no longer fixed in code: clubs,
their order, their capacity and their pool membership are officer-editable data
(D020). カック・サドル's slot has since moved (see D020); its place in the pool
at all is still unresolved.

| slot | circle_id | name |
|---|---|---|
| 1 | 665160774 | UmaParty |
| 2 | 720848953 | TwomaParty |
| 3 | 928261417 | UmaPaThree |
| 4 | 877539742 | カック・サドル |
| 5 | 201002484 | UmaFourty |

30 slots each (150 total). Current membership is 30/30/30/29/28 = 147.
Capacity of 30 confirmed — see [D018](#d018).

---

## D008 — The promotion projection is live and public
**2026-08-07 · ACTIVE**

Every member sees where they would land if the reshuffle happened today,
updated daily — not officer-only, not a month-end snapshot.

The site **projects**; it never executes. Real moves happen in-game.

---

## D009 — `member_day` is keyed `(friend_viewer_id, ymd)`, not by club
**2026-08-07 · verified · ACTIVE**

Chrono re-attributes a member's **entire month** to whichever club they are in
now. Nine members who joined UmaParty on Aug 2–3 all carry rows for days 1–6.
A club-keyed table would therefore grow duplicate rows for the same day when
someone moves. `circle_id` is an attribute: the club observed that day.

---

## D010 — We record `club_stint` ourselves
**2026-08-07 · verified · ACTIVE**

Zero of 273 distinct viewer ids appear in more than one club's
`club_friend_profile`: a member who moves is **purged** from their old club's
records. Combined with D009, chronogenesis retains no record of cross-club
movement whatsoever.

Our daily snapshot is the only place that history can exist. Movement detection
must run **every day** or a reshuffle is lost permanently.

---

## D011 — Cloudflare Worker, not Pages
**2026-08-07 · ACTIVE**

Pages does not support Cron Triggers and this project needs scheduled
ingestion. One Worker serves static assets, the API, and the cron.

---

## D012 — Members unauthenticated; officers use username + password
**2026-08-07 · ACTIVE**

Member-facing pages are fully public with no gate. Anyone with the URL sees
every member name and fan count — the same data chronogenesis.net already
exposes, but the link will travel beyond the clubs' Discord.

Officers authenticate with a username and password stored in D1 (PBKDF2-SHA256,
per-user salt). No self-signup; admins create accounts.

---

## D013 — React here, though `umaguide` is Vue/VitePress
**2026-08-07 · ACTIVE**

Standalone app, no shared code. Chart stack still mirrors `umaguide`
(chart.js + `chartjs-plugin-crosshair`) to keep one charting idiom.

---

## D014 — Commits carry no Claude co-author trailer
**2026-08-07 · ACTIVE**

Conventional Commits, no trailers.

---

## D015 — Backfill from the API only
**2026-08-07 · ACTIVE**

`month_filter` exposes 14 months per club via `club_data_by_month`, which
predates the sheet. No Google Sheets import.

---

## D016 — The MTD denominator is days active in the club <a id="d016"></a>
**2026-08-07 · KoYu1 (Discord), relayed from Discord · verified · ACTIVE**

> "It counts from the day the data start… it runs a check to see where the
> first entry is, and last entry, and takes that as the date range."
> "\[If they moved on day 3\] their count is reset… only their time in threema
> counts towards our metric. So if they were in threema for 20 days, then their
> avg is taken over a 20 day period." — KoYu1

So the denominator is **days active in the current club**, not day-of-month.
A mid-month move resets that month's count.

Validated across all 30 UmaParty members against the 08/06 sheet:

| denominator | mean | p90 | worst |
|---|---|---|---|
| ÷ day-of-month | 6.46% | 18.97% | 20.61% |
| ÷ days active | **3.23%** | **6.57%** | 13.97% |

Per-mover, the difference is stark: cluegi 2.9% vs 19.1%, rennnnnnnnnnnko 4.7%
vs 20.6%, vae 0.7% vs 16.1%, spadez 0.0% vs 16.6%, Lia 0.3% vs 16.9%.

The residual ~3% is chrono re-interpolating since the snapshot and affects
movers and non-movers alike. The 13.97% worst case is **FineMo＠Aclone, who is
equally wrong under both denominators** — chrono revised their day-6 figure
after the sheet snapshot, so that member carries no signal about the formula.
`tests/derive.test.ts` therefore bounds mean and p90 rather than max.

This matters because the wrong divisor is **correct for 25 of 30 members** and
wrong only for the five who moved clubs — it would have passed a casual eyeball
check while mis-ranking exactly the people the promotion feature exists for.

---

## D017 — Keep both the official and the originally-observed daily gain
**2026-08-07 · ACTIVE**

When a member moves, chrono rewrites their earlier days to `0`. If we
snapshotted the real value the day before, ours is the only surviving copy.

`member_day.fan_gain` holds the official (post-wipe) number used for ranking.
`member_day.fan_gain_observed` holds the first non-zero we ever saw and is
**never overwritten by a later zero**.

Secondary reason: the wipe is **not uniform** — P＠Ball (8.1M), Universeman42
(3.4M) and Laco (0.29M) all joined 08-02 but kept a non-zero day 1, while six
others were zeroed. So leading zeros alone cannot distinguish a mover from a
genuinely inactive member, and `club_stint` (D010) is the authoritative source
for `days_active` once we have history. First-non-zero is only the bootstrap
heuristic for backfilled months.

---

## D018 — Club capacity is 30 <a id="d018"></a>
**2026-08-07 · CONFIRMED**

Confirmed: 30 slots per club. Current counts are 30/30/30/29/28 = 147
against 150.

Still stored as a per-club column rather than a constant, so officers can
resize a club without a deploy, but 30 is the answer rather than an assumption.
Anything past total capacity is routed to a flagged waitlist rather than
dropped.

---

## D019 — No minimum-days guard
**2026-08-07 · DECIDED — no guard**

Dividing by days-active (D016) means someone who joined yesterday with one
strong day can outrank a member who has ground all month.

Decision: **leave it.** No minimum-days threshold, no provisional flag, no
fallback to last month's average. A member is ranked on the rate they have
actually achieved in their current club, however few days that covers.

Do not add one later "for fairness" without asking — it was considered and
declined, not overlooked.

---

## D020 — Clubs are data, not code: officers add, reorder and resize them <a id="d020"></a>
**2026-08-07 · ACTIVE**

The `clubs` table is the source of truth for which clubs exist, their running
order, their capacity, and whether they take part in the reshuffle at all
(`in_pool`). The ingest iterates that table; nothing hardcodes the club list.
Officers can add a club ad-hoc by circle id.

**カック・サドル's position is not final.** Evidence that it may not belong in
the reshuffle pool at all:

- its members span overall ranks **3–147** with no banding, while the other
  four band cleanly at medians 22 / 50 / 86 / 116 — which is what a
  fans-sorted reshuffle actually produces
- its top member (oxateu) ranks **#3 of 147**, sitting in the bottom club
- its club rank (1016) beats UmaFourty's (1385) despite sitting below it
- it was created 2025-08-03, a day *before* UmaFourty, so it is not simply the
  most recent addition

With it in the pool, 72 of 147 members (49%) would change club; with it out,
42 of 119 (35%). Seeded in the pool at slot 5, then moved to slot 4 by
officers on 2026-08-14 (between UmaPaThree and UmaFourty) pending a decision
on whether it belongs in the pool at all.

**This question answers itself at the next reshuffle.** `club_stint` records
every cross-club move from go-live onward, so after the first reshuffle we
observe, a single query settles it: if members move between カック・サドル and the
UmaPa clubs, it is in the pool; if movement only ever happens among the four,
it is not. Until then the evidence above is circumstantial, and the seeded
value is a guess that officers can change in the admin area at any time.

---

## D021 — Officers can pin any member, not just leaders <a id="d021"></a>
**2026-08-07 · ACTIVE**

Leaders were a special case of a more general need: holding a member in a club
through the reshuffle regardless of rank — someone who asked to stay put, an
alt account, a member mid-negotiation.

One `member_pins` table with `kind` of `leader` or `manual`. Both behave
identically: the pin consumes a slot in its club and therefore displaces
someone who out-ranked them, who cascades down (D006). Pins are excluded from
a club's entry threshold, since a pinned member did not earn their place by
rank and their average says nothing about what it takes to get in.

Kept as history (`unset_at`) so past projections stay reproducible.


---

## D022 — Officers hand-edit the roster; the algorithm only proposes <a id="d022"></a>
**2026-08-07 · ACTIVE**

The promotion projection is a **proposal**, not a verdict. Officers get a
drag-and-drop roster editor and can move any member into any club before the
reshuffle is executed in-game.

- A `roster_plans` row per month, seeded from `projectPromotion`, then edited.
- `roster_plan_entries.source` records `projected` vs `manual`, and
  `projected_circle_id` keeps the algorithm's original choice, so the UI can
  always show exactly what a human changed and offer a reset.
- Hand edits persist across the nightly re-projection — re-running the
  algorithm must never silently undo an officer's decision.
- Capacity is enforced as a *warning*, not a hard block: officers are allowed
  to knowingly overfill a club, since the game is the real constraint and they
  may be mid-negotiation.
- A plan is `draft` until finalised, then frozen as the record of what was
  actually done that month.

This differs from pinning (D021): a pin is a standing rule that survives into
future months' projections, whereas a plan edit is a one-off override for a
single month. Both exist because they answer different questions — "always keep
this person here" versus "this month, do it differently".

---

## D023 — Stints start from the API's `join_time`, not first observation
**2026-08-07 · verified · ACTIVE**

When a member is first seen, their `club_stint.start_ymd` is taken from
`club_friend_profile.join_time` where it parses and is not in the future,
falling back to the day we observed them.

Without this, the first ever ingest dates all 147 stints to deploy day, which
would be plainly false and would corrupt the `days_active` denominator (D016)
for anyone who joined earlier in the month.

It recovered far more than expected. Start dates cluster hard on the 2nd and
3rd of each month — 19 on 2 Aug, 36 on 3 Aug, 7 on 2 Jun, 7 on 2 May, 6 on
2 Jul, 6 on 3 Jul — which is the signature of past reshuffles. D010 assumed
cross-club movement before deploy day was unrecoverable; the *dates* of past
moves turn out to be partially recoverable this way, though not which club
someone moved from.

---

## D024 — Rank against the newest day held, not today's date
**2026-08-07 · found by running it · ACTIVE**

Chronogenesis publishes a day in arrears: on the 7th, the newest member data is
for the 6th. `rank_overall` was being computed for the wall-clock date, so it
updated a day with no rows and left the column null for every member.

Anything that ranks or reads "the current standings" resolves the day with
`SELECT MAX(ymd) FROM member_day` rather than `new Date()`.

---

## D025 — Officers can overfill a club; capacity is a warning
**2026-08-07 · ACTIVE**

The roster editor (D022) shows a club's count against its capacity and marks it
red when over, but does not block the drop.

The game is the real constraint, not this site, and officers are often
mid-negotiation when they arrange a roster. A hard block would make the tool
lie about what they intend to do.

---

## D026 — Backfilled months use the heuristic denominator; live days use stints
**2026-08-07 · ACTIVE — known limitation**

`days_active` (D016) comes from our own `club_stint` records where we have them,
and otherwise from the leading-zeros heuristic in `derive.ts`.

Backfilled history predates any stint records, so every month before go-live
uses the heuristic. That is correct for genuine mid-month movers — the zeros are
exactly the signal — but wrong by one day for a member who was in the club all
month and happened to gain nothing on the 1st: their denominator shrinks and
their average is slightly overstated.

Not worth correcting: the affected case is rare, the error is one day out of a
month, and historical months are read-only context rather than anything the
reshuffle acts on. Live data, which *is* what the reshuffle acts on, uses stints
and is exact.

Worth knowing before treating a pre-go-live month as ground truth.

**Heuristic accuracy, measured 2026-08-07:** on the current August data the
leading-zeros heuristic flags exactly six members as mid-month movers — cluegi,
rennnnnnnnnnnko, YPurren Chan, vae, spadez and Lia — and all six genuinely
joined in August according to `join_time`. Zero false positives. So the
backfill's denominator is accurate in practice today; the stint path guards a
case that has not yet occurred rather than one currently going wrong.

---

## D027 — Historical club views show the current roster, not the historical one
**2026-08-07 · verified · ACTIVE — known limitation**

`member_day.circle_id` for any backfilled day is the club the member is in
**now**, not the club they were in on that day.

This falls straight out of D009: chronogenesis re-attributes a member's whole
month to their current club, so backfilling UmaParty's July writes
`circle_id = UmaParty` for the July days of everyone currently in UmaParty —
including days they actually spent elsewhere.

Measured on 15 July 2026: each club's row count for that day equals its
*current* member count (30 / 30 / 30 / 29), not its July roster.

Not fixable from the API — chronogenesis holds no historical roster either, and
its own month view behaves the same way. `club_stint` will make it correct for
every day from go-live onward, but nothing can recover it for earlier months.

Consequence for the UI: the club page's month picker must not claim to show who
was in the club that month. It shows today's members with that month's numbers,
and says so.

Member pages are unaffected — a member's own history is theirs regardless of
which club it is attributed to, and `club_stint` gives them a real club timeline
from go-live.

---

## D028 — Club history is hidden until we have observed a real move
**2026-08-07 · ACTIVE**

The member page had a "Club history" section from day one. With a fresh
database every member has exactly one stint, seeded from the API's `join_time`
(D023), so it rendered as e.g. "UmaParty · 2 September 2025 → now".

That is an assertion of unbroken membership since that date, which
chronogenesis does not actually know and which is often wrong in practice —
`join_time` is the club's own record and does not survive the moves we care
about. \*"club history seems to just be incorrect or incomplete… if we
can't derive this from chrono then no point having it."*

The section now renders only when a member has **more than one** stint, i.e.
when our own daily snapshots have recorded an actual transfer.

`club_stint` keeps being written every day regardless. The data collection is
the valuable part (D010 — chronogenesis retains no movement history at all, so
if we stop recording, nothing anywhere will have it) and it costs nothing. What
changed is only that we no longer display a single inferred stint as though it
were history.

Expect the section to start appearing after the first reshuffle we observe.

---

## D027 — Chrono owns who leads a club; an officer's lead pick is a proposal <a id="d027"></a>
**2026-08-07 · ACTIVE — inverts part of [D006](#d006)/[D021](#d021)**

A leader keeps their seat through the reshuffle (D006), but until now the
projection only knew about leaders an officer had explicitly pinned. Nobody had
pinned any, so every club lead was being projected as a normal member and shown
a demotion that would never happen — the site said the UmaParty lead drops to
TwomaParty while chrono had them leading UmaParty all along.

Chronogenesis reports the leader in `club_friend_profile`, stored as
`clubs.leader_viewer_id_api`. That is the game's own record, so it is now the
source the projection pins on. A lead keeps their seat whether or not an
officer got round to recording it.

- `buildPins()` synthesises a `leader` pin per club from
  `clubs.leader_viewer_id_api`, then adds `manual` pins from `member_pins`.
  Chrono wins a collision: a lead cannot also be manually pinned elsewhere.
- `member_pins` rows with `kind = 'leader'` no longer hold anyone. They are
  **proposals** — who the officers intend to make lead at the next reshuffle —
  and are shown as such in the officers area.
- `kind = 'manual'` pins are unchanged and still hold (D021).
- The clubs API returns chrono's lead as `leader_viewer_id` / `leader_name`,
  and the officers' pick separately as `proposed_leader_*`. It used to
  `COALESCE` them, which made a proposal indistinguishable from a fact.

The known cost is that chrono's leader field lags a real in-game handover by up
to a day, so for that day the projection holds the previous lead. That is
strictly better than holding nobody, which is what it did before.

---

## D029 — "Fill clubs" re-deals the unlocked; hand placements are locked <a id="d029"></a>
**2026-09-03 · ACTIVE**

Officers wanted a button that takes the manual moves they have already made and
fills the remaining seats to capacity by rank. `fillClubs()` is that button.

- **Locked** = anyone an officer has dragged this month
  (`roster_plan_entries.source = 'manual'`) **plus** the standing pins from
  D021/D027. Everyone else is re-dealt by `mtd_avg`.
- A hand placement beats a pin. Moving someone this month is a deliberate
  override of where their pin would otherwise put them.
- Locked members are seated first and stop at capacity, so a club an officer
  has knowingly overfilled (D025) comes back to capacity by spilling its
  lowest-ranked *unlocked* members into the next club down. That is the
  intended way to undo an overfill.
- **Idempotent**: pressing it twice changes nothing, so it is safe to press
  after each round of edits.
- Distinct from *Redo projection* (D022), which discards every hand edit and
  reseeds. Fill preserves them. Both exist because they answer different
  questions — "keep my decisions and tidy the rest" versus "start over".

It shares one placement pass with `projectPromotion`, so capacity, cascade,
thresholds and bubbles cannot drift between the two.

A member added by hand (D030) has no `member_day` row yet, so they enter the
fill with `mtdAvg = 0` and sort last. An unplaced one is anchored to the first
pooled club for the purposes of the run — a club id of `0` would read as
out-of-pool and strand them unplaced permanently.

---

## D030 — Members are added by trainer ID, resolved from ingested data <a id="d030"></a>
**2026-09-03 · ACTIVE**

Officers can add someone to the plan by trainer ID, for a member who has joined
but whom the ingest has not picked up yet.

**Chronogenesis has no working per-member lookup.** `GET /profile?friend_viewer_id=`
is in the public spec and looks like exactly the right call, but it answers
`422 {"detail":"Error"}` for every id — a real live one, a nonexistent one, and
every variation tried — while the same token gets `200` from `club_profile` in
the same session. `GET /friend_search` answers `500`. Verified 2026-09-03
against a real id taken from a live `club_profile` response. So this is not
auth, and not our request shape.

Resolution therefore goes:

1. `members` table — anyone the ingest has ever seen, including ex-members.
2. Otherwise the officer types the name, and the member is added with no
   average until the next ingest picks them up.

If `/profile` is ever fixed, step 2 gains a network fallback and nothing else
about this changes.

Added members are `source = 'manual'`, so a later fill (D029) never quietly
evicts someone an officer just placed. Adding to the plan does **not** write
`member_day`; the daily ingest remains its only writer.

---

## D031 — UmaPark was deactivated while chrono 403'd it <a id="d031"></a>
**2026-09-03 · RESOLVED same day — chrono added the club to our token**

Every ingest call for circle `548045752` (UmaPark) returns
`403 {"detail":"Error"}`, on both `/club_profile` and `/club_data_by_month`.

**It is not the token.** Checked on 2026-09-03: the other five clubs answer
`200` on the same key in the same session, and a deliberately nonexistent
`circle_id` returns exactly the same `403`. On this API a 403 means "no such
club for this key", so chrono has no record of UmaPark yet — plausibly because
it is new. Its leader (`702530333287`) appears in none of the five tracked
clubs, so the club is real; chrono just is not serving it.

- `is_active = 0` drops it from the ingest loop, the projection and the public
  clubs list, which all filter on that column. The row and its `slot_order`
  survive, so re-enabling is a one-line update when chrono catches up.
- Nothing else was affected while it was failing: the ingest already isolates
  each club, so the other five wrote their ~180 rows a day as normal. The only
  real cost was two error rows per day in `ingest_runs`.
- The 403 message used to read "bad token, or a Bearer prefix crept in", which
  sent us looking at auth for a club-availability problem. It now names both
  causes.

**Resolved the same day.** Chrono added circle `548045752` to our token, and
both `/club_profile` and `/club_data_by_month` now return 200. `0007` re-enables
the club and corrects its lead, which chrono reports as `903460475258` rather
than the `702530333287` seeded in `0004`.

`0005` is deliberately left in the migration list rather than edited or
reverted: it had already been pushed, and rewriting an applied migration
desyncs any database that ran it. The pair reads as a record of what happened.

The lasting change is the 403 message, which no longer blames the token for
what turned out to be a club-availability problem.

---

## D032 — Days the month does not have are dropped at ingest <a id="d032"></a>
**2026-09-03 · ACTIVE**

`club_profile` covers a rolling window, so for the first days of a month it
still carries the tail of the previous one. `ingestClubProfile` took the year
and month from *today* and stamped them onto whatever `actual_date` chrono
returned, so on 1 September the row for 31 August was written as **20260931** —
a date September does not have.

That one row poisoned the whole site. "Data as of" and every leaderboard read
`MAX(ymd) FROM member_day`, and 20260931 sorts above every real September day,
so the site served a snapshot taken *before the monthly reshuffle*: the date
read "31 September 2026", and members showed in the clubs they were in during
August. Chrono itself was correct throughout — two members visibly in
UmaPaThree there were shown in UmaParty by us.

- `isImpossibleDay(year, month, day)` rejects any day past the real length of
  that month, leap years included.
- Both writers skip such rows: the `club_day` loop in `ingestClubProfile`, and
  the per-member loop in `deriveMemberDays`.
- Nothing is lost. The genuine 31 August rows are written under 20260831 by the
  month-rollover pass (`backfillPreviousMonth`), which derives its year and
  month from the month being read rather than from today.
- `0006_drop_impossible_days.sql` deletes the rows already stored, in
  `member_day` and `club_day`.

The bug only fires in the first days of a month, which is exactly when the
reshuffle makes the club column matter most.

---

## D033 — A payload's month comes from chrono, not from our clock <a id="d033"></a>
**2026-09-04 · ACTIVE**

`ingestClubProfile` dated rows by `now`, stamping today's year and month onto
whatever `club_profile` returned. On the 1st that is wrong.

Chrono lands the member tables at 10 UTC but the club tables not until 15 UTC,
so the 10:15 run on 1 September still saw **August's** member history — and
wrote all of it again as September. The 10:15 runs wrote 1,026-1,095 rows per
club where a daily run writes ~180.

The result was a phantom 4-30 September, byte-identical to August: viewer
700494191843 held 1,830,883,003 fans on both 20260830 and 20260930. Because the
site takes its day from `MAX(ymd)`, it served that phantom month — the header
read a September date and members appeared in their pre-reshuffle clubs.

- `payloadMonth()` reads `month_filter[0].sdate`, which is chrono's own
  statement of the month a payload covers (newest first, verified). The clock
  is used only if `month_filter` is absent.
- Observation dates keep using `now`: `first_seen_ymd`, `last_seen_ymd`,
  `member_names.first_seen_ymd` and the stint diff all mean "when did we see
  this", which is a different question from "what month is this data".
- `0008` deletes the phantom rows. Verified first: every day from the 4th to
  the 30th matched the same member's August `fan_count` exactly, and the four
  rows without an August twin were mid-August joiners carrying `mtd_avg = 0`.
  The 1st-3rd are genuine and were left alone — their row counts vary
  (167/179/133) the way real ingest days do.

D032 was the same incident seen through a narrower lens: it caught only the
31st, which stood out by being a date September does not have. The days that
exist in both months needed this fix.

**The 3rd was phantom too, and `0008` stopped one day short of it.** Row counts
alone made the 1st-3rd look genuine (167/179/133), so the delete began at the
4th. It should have begun at the 3rd: all 133 of its rows carry a `fan_count`
identical to the same member's 3 August row, pre-reshuffle `circle_id`
included. Viewer 700494191843 holds 1,347,269,148 on both 20260803 and
20260903 — *lower* than its own 20260902 value, which is impossible for a
cumulative count. `0009` removes it. The 1st and 2nd are genuine: 9 and 7
incidental matches, and chrono still serves exactly days 1 and 2 per club.

The lesson for next month: verify a suspect day against the previous month's
same day, rather than trusting that varying row counts mean real data.

---

## D034 — Club membership is chrono's roster, stored, not our derived one <a id="d034"></a>
**2026-09-04 · ACTIVE**

`club_profile` returns `circle_user_array`: exactly who is in a club, matching
`member_num`, with nobody in two clubs at once. We used it to gate one loop at
ingest and then discarded it, deriving "who is in this club" from
`member_day.circle_id` instead.

That derivation is wrong the moment somebody leaves. Rows written on earlier
days keep the old `circle_id` and nothing revisits them, so カック・サドル listed
**33 members** on the day four of them left — more than the game permits.

- `club_roster (circle_id, ymd, friend_viewer_id)` stores the array as given,
  one row per club per day, so any past day can be read back.
- The ingest also deletes roster rows for members no longer in the array, since
  someone who leaves during the day is gone from it.
- `/api/clubs`, `/api/club/:id` and `/api/standings` join it instead of trusting
  `member_day.circle_id`. Standings matters most: a departed member was being
  ranked and dealt a seat another member had earned.
- `0011` reconstructs history from `club_stint`. Its fallback arm — for rows no
  stint covers — must also exclude members whose stint *ended*, or the four who
  left come straight back and the club reads 33 again.

`0012` then prunes what the reconstruction over-produced. Two kinds of row:

- Days a member's stint spans but we hold no `member_day` row for. Arm one of
  `0011` expanded every stint across its whole span, so a stint running 3 August
  to 2 September created a roster row for each of those days whether or not the
  ingest ran. Invisible on the leaderboard, which joins `member_day`, but
  `tracked_members` counts `club_roster` directly and read **32** for UmaPaThree
  on 1 September.
- A handful of early days still at 31 afterwards. Those predate all of this: the
  7 August fixture has `circle_user_array` at 28 for カック・サドル while
  `club_friend_history` carries 31, the extra three being members who had
  already left. An early ingest wrote `member_day` rows for all 31. Chrono's
  roster for those days is long gone, so the only recoverable definition is by
  rank — keep `capacity` members by `mtd_avg`, the same order the leaderboard
  shows, and drop the overflow.

The general lesson, and the reason this had to be fixed twice: **when chrono
states a fact, store the fact.** Deriving it and then correcting the derivation
in SQL is how we got a phantom month (D033) and a 33-member club from the same
underlying habit. `member_num`, `circle_user_array` and `month_filter` are all
chrono telling us plainly; each one we ignored became a bug.

---

## D035 — The numerator is cut to the stint, not just the denominator <a id="d035"></a>
**2026-09-05 · reported in Discord · verified against live data · ACTIVE**
**Supersedes in part [D016](#d016) — the denominator stands; the numerator was wrong.**

D016 established that the divisor is days active in the club. It did not say
what the *dividend* covers, and the answer turned out to be a different window:
`adjusted_fan_gain_cumulative` counts from the 1st regardless of club.

For a member who moved mid-month, that cumulative still contains fans earned in
their previous club, divided over a stint that excludes those days. Both halves
of the fraction were individually defensible and together wrong.

Observed on `moo` (211980162466), who moved TwomaParty → UmaParty on 2 Sep:

| day | chrono cumulative | days active | shipped avg | correct avg |
|---|---|---|---|---|
| 2 Sep | 18,897,906 | 1 | 18,897,906 | 11,045,603 |
| 3 Sep | 30,339,146 | 2 | 15,169,573 | 11,243,422 |
| 4 Sep | 42,803,357 | 3 | **14,267,786** | **11,650,351** |

The 7,852,303 gained on 1 Sep was earned in TwomaParty.

**Why D016's evidence did not catch it.** D016 was validated against August,
and chrono normally zeroes a mover's pre-move days — so the cumulative already
started at the stint and the two windows agreed by accident. D017 had already
recorded that this wipe **is not uniform**, naming three members who kept a
non-zero day 1. That was the counterexample, written down a month earlier and
not connected to the divisor. In September chrono did not wipe, and the
assumption failed for 72 of 172 members at once.

Fix: subtract the cumulative as at the day before the stint began
(`stintCumulative` in `derive.ts`), so numerator and denominator cover the same
window. Where chrono did wipe, the baseline is 0 and nothing changes — the
August sheet-parity guard is untouched, which is the point.

**Scale.** 72 of 172 members affected, 12 of the top 20, averages overstated by
up to ~33%, and 161 of 172 overall ranks wrong. It ranked movers above members
who had ground the whole month — exactly the population the promotion feature
exists to order fairly.

**Two secondary consequences.**

1. Pre-stint `member_day` rows are now deleted. `derive` skips days before the
   stint, so the upsert could never revise them; they sat at their stale value
   under the *new* club's id, misattributing another club's day. This is the
   stray 1 Sep bar in the reported screenshot.
2. Ingest counts un-wiped movers per run and writes the count to
   `ingest_runs.error` as a note. The assumption this decision corrects is one
   chrono can flip silently at any reshuffle; now a flip is visible in the run
   log instead of in Discord a month later.

**Repair.** `npm run repair:month -- --month YYYY-MM [--remote]` re-derives a
month with real stint data and recomputes both ranks. `npm run backfill` cannot
do this job: it derives without stints and falls back to the leading-zeros
heuristic (D026), which for an un-wiped mover returns day 1 and reproduces the
bug it is meant to repair.

**The general lesson.** A ratio has two windows, and D016 only ever pinned one
of them. When a metric divides one API field by a locally-derived count, the
field's own window is an assumption too — state it, and assert it.

---

## D036 — The join day is dropped, not just the days before it <a id="d036"></a>
**2026-09-05 · KoYu1 (Discord) · ACTIVE**
**Extends [D035](#d035).**

D035 cut the metric's window to the stint. The day the stint *begins* is still
split: the member spent part of it in their old club and part in the new one,
and chrono publishes no intra-day breakdown, so counting it whole credits the
new club with fans earned elsewhere.

> "i'd say it's more fair to drop first day for everyone who had a club join
> date within the current month" — KoYu1

So the average now starts the day *after* the join day. moo, 4 September:
42,803,357 − 18,897,906 = 23,905,451 over 2 days = **11,952,726**.

**Only when the join date is real.** `firstCountedDay` takes a `known` flag and
the derive path only drops a day when `club_stint` supplied the start. The
leading-zeros heuristic (D026) is not a join date — it marks the first day
chrono reported a gain, which for a settled member is just their first active
day. Dropping that deletes real history, and for a member with a single day of
history erases them from the month entirely. That is not hypothetical: it broke
the D032 day-31 test on the first attempt, and cascaded into six promotion
tests.

**The effect is not a uniform haircut.** Across the 72 September movers it
ranges from −8.6% to +24.6%: dropping a weak join day *raises* an average.
moo 14.27M → 11.65M → 11.95M across the two fixes; Boros +24.6% because he
joined on the 3rd and now has one counted day.

**Known cost.** Movers who joined late in the reshuffle window are ranked on
very few days early in the month — Boros on one. This leans harder on D019's
decision to have no minimum-days guard. If that ever becomes unfair in
practice, D019 is the decision to revisit, not this one.

**Why chrono's own zeroing cannot carry this.** Checked all 72 September
movers: only 6 kept a non-zero day before their stint. Join times in that group
run 00:10 to 20:49 and the zeroed group covers the same span — GigamaxReborn
joined four seconds after moo and *was* zeroed. There is no boundary rule to
infer; the wipe is simply unreliable, as D017 said. `join_time` is the only
dependable signal, which is why the sheet cannot reproduce this and we can.

---

## D037 — Roster members with no counted day are listed, not hidden <a id="d037"></a>
**2026-09-06 · reported in Discord · ACTIVE**

The club page joined `member_day` to `club_roster` (D034) and listed only the
result, so a member on chrono's roster with no row for that day simply vanished.
The club header shows chrono's `member_num` while the table counts our rows, and
the two disagreed: UmaFourty read 26 in chrono and 25 on the site.

Nishinoes joined UmaFourty at 2026-09-05T23:22, after that day's 10:15 ingest.
Chrono's roster is live; our `member_day` is a daily snapshot. Under D035/D036
they also have no *counted* day yet — their day 4 predates the stint and day 5
is the split join day — so even after the next ingest they stay absent until
the 6th.

Both causes are correct behaviour. Hiding the member is not: they are really in
the club, and a table that silently omits them makes the site look wrong in
exactly the place people check first.

The club response now carries a `pending` list — on the roster, no counted day —
rendered under the leaderboard with a dash for rank and "joined 5 Sep" in place
of an average. They have no number yet, so they are not ranked and not included
in the club total.

This is a display decision only. It changes no metric and no projection: a
member with no counted days has no average to rank on, and D019 still stands.

**2026-10-04 — extended to the home board.** The standings response carries the
same `pending` list. After the 3 Oct reshuffle every mover sat on their join
day, and the board — built only from placements — dropped 33 of them from both
their old and new clubs.

---

## D038 — The site's day is the newest day every club has <a id="d038"></a>
**2026-10-24 · reported in Discord · ACTIVE**

**Refines [D024](#d024).** D024 resolved "the current day" as `MAX(ymd)` over all
of `member_day`. Chrono does not land every club at once: on 23 Oct four clubs
had the 23rd by the 15:15 run and UmaFourty did not until that night. Its rows
and its `club_roster` were stored under the 22nd, so every query pinned to the
23rd found nothing — the club page and home board rendered "no data yet", and
its members would have been absent from the reshuffle.

The day is now the minimum over active clubs of each club's newest `member_day`
(`latestDataYmd`). The slowest club sets the day, so the site goes a day stale
for everyone instead of blank for one club, and standings always rank the same
day across clubs. It catches up on the first ingest after the late club lands.

Clubs with no rows at all are ignored, so a newly added club does not pin the
site to day 0; deactivated clubs (D031) are ignored too.

---

## D039 — Clubs are ordered by fans per day, on an officer's Save <a id="d039"></a>
**2026-11-24 · requested by officers · ACTIVE**
**Extends [D020](#d020).**

D020 made the running order officer-editable data but gave officers no way to
edit it, so it stayed at the seed: カック・サドル above UmaPaThree and UmaPark
below UmaFourty, although both pairs were the other way round on any measure.
On 22 Nov: カック・サドル 144M fans/day (chrono rank 433) vs UmaPaThree 133M
(545); UmaPark 52M (1222) vs UmaFourty 25M (2250).

- **The measure is the club's own daily fan gain, averaged over the month so
  far** — `club_day.fan_gain`, chrono's figure, not a sum of our member rows
  (D034: when chrono states a fact, store the fact). Chrono's club rank is shown
  beside it as a cross-check; the two agreed on every club when this shipped.
- **Officers press "Sort by fans/day" and then Save.** The order is never
  re-sorted automatically. It decides where every member is projected, so a
  club edging past another on one good day must not silently reshuffle the
  whole proposal. Manual up/down is there for when officers know better.
- **A save renumbers every club 1..n in one batch.** Placement finds "the club
  above" as `slotOrder - 1`, so a gap or a duplicate would break the cascade.
- **Club tints follow the slot, not the club** — the colour means "tier".

The public API's cache key now also carries the newest `audit_log` id, so a
reorder (or a lock, D021) reaches the public standings at once instead of after
the hour-long edge cache.

---

## D040 — A plan can start from chrono's current clubs; rebuilds are atomic <a id="d040"></a>
**2026-11-24 · requested by officers · ACTIVE**
**Extends [D022](#d022).**

"Redo projection" resets a plan to what the algorithm proposes. Officers also
need to reset it to **what is true now**: after the in-game reshuffle, to line
the plan up with reality and see who has and has not moved; or to throw away a
round of mistaken drags without the projection reshuffling everyone again.

- **"Match chrono"** rebuilds the plan from `club_roster` for the site's day
  (D034, D038): every member in the club chrono has them in, ordered by rank.
  Locks are not applied — this is the current state, not a proposal. "Fill
  clubs" afterwards applies them as usual.
- `roster_plans.baseline` records which of the two a plan was built from, so
  the editor can say so. `projected_circle_id` holds the baseline's club either
  way, which keeps "moved by hand" meaning "moved from where the plan started".
- Like Redo, it discards every hand edit, and asks first when there are any.

**Both rebuilds now run as one D1 batch** (one transaction). Redo was four
separate statements — delete plan, delete orphaned entries, insert plan, insert
entries — reading the new plan id back in between. Interrupted between the last
two (observed locally on 2026-11-24 when a dev-server reload landed mid-click),
it left an empty plan beside 177 entries pointing at a deleted one, and the
editor showed nothing. Entries now find their plan by `year_month`, which is
unique, and the same transaction sweeps any orphans an earlier run left behind.

Placement inputs and the plan's averages also now read the site's day
(`latestDataYmd`, D038) instead of `MAX(ymd)`, which on a day one club landed
late dropped that club's members from a freshly built plan.

---

## D041 — Finalising generates each club's kick and invite list <a id="d041"></a>
**2026-11-24 · requested by officers · ACTIVE**
**Extends [D022](#d022).**

A finalised plan used to be only a record. Officers still had to work out by
eye, club by club, who had to leave and who had to be invited — and the
reshuffle is executed by different officers in different clubs.

Finalise now diffs the plan against chrono's roster for the site's day
(`club_roster`, D034, D038) and stores the result as `roster_plans.report_json`:

- **Per club, a Kick list and an Invite list,** each with name and trainer ID.
  A move A → B is a kick in A and an invite in B; someone in none of our clubs
  (added by hand, D030) is an invite only. Each club's list copies as plain
  text for pasting to that club's officer.
- **Stored, not recomputed.** It is the instruction list officers were handed,
  so it must not shrink or shift as chrono's roster changes underneath it.
  "Finalise again" regenerates it, after a confirm.
- **It is a checklist.** Officers tick each line as they do it; ticks are
  stored in `roster_report_checks`, so every officer sees the same progress,
  and a rebuilt plan drops them. A line also ticks itself once chrono shows the
  member out of (kick) or in (invite) the club — that one cannot be unticked,
  and lags the game by up to a day.
- **It replaces the "x of y are not where the plan puts them" banner** and the
  red off-plan cards. Before the reshuffle every planned move read as an error,
  and after it the checklist says the same thing as a to-do list.
- **Never a kick for an unfinished decision.** Members the plan leaves
  unplaced, and members on chrono's roster missing from the plan (joined after
  it was built), are listed separately with no action. An incomplete plan must
  not tell anyone to remove a member.

The editor's "chrono has them in" column now also reads `club_roster` instead
of `member_day.circle_id`, which stays stale for anyone who left (D034).

---

## D042 — "Leaving club" is a decided kick; removal only happens from there <a id="d042"></a>
**2026-11-24 · requested by officers · ACTIVE**
**Extends [D022](#d022), [D041](#d041).**

The roster editor had one place for members without a club, "Unplaced", which
means *not decided yet*. Officers also need *decided: this person goes* — and a
way to take someone out of the plan altogether, which must not be one slip of a
drag away for a member who is staying.

- **A "Leaving club" column** next to Unplaced. `roster_plan_entries.leaving =
  1`, with `circle_id` NULL. Dropping someone there is the whole action;
  dragging them out undoes it.
- **Leavers are kicks** in the finalise checklist (D041), with "→ leaving" as
  their destination. Unplaced members still are not — the report only turns
  decisions into instructions.
- **"Fill clubs" leaves them out entirely** — not seated, not locked, not
  rewritten — or a fill would quietly put them back in a club.
- **Remove from plan is only offered in Leaving, behind a second click, and the
  server refuses it for anyone not in Leaving.** So deleting a staying member
  takes two separate deliberate steps. A removed member who is still on chrono's
  roster shows in the report as "in a club but not in the plan", which is the
  honest description of that state.
- A leaver's card shows the remove button instead of a padlock; locking someone
  who is leaving means nothing.

---

## D043 — Officers can give an added member a fans/day estimate <a id="d043"></a>
**2026-11-24 · requested by officers · ACTIVE**
**Extends [D029](#d029), [D030](#d030).**

Chrono only serves our own clubs, so a recruit added by trainer ID (D030) has
no data until they join one and the ingest runs. Until then "Fill clubs" dealt
them `mtdAvg = 0` — always last, so always into the bottom club — when the
officers adding them usually know roughly what they do.

- **An optional fans/day on Add member**, and on any card chrono has no data
  for (click the "—"). Typed as officers say it: `12.5M`, `800k`, `12,500,000`.
- **Stored on the plan entry (`roster_plan_entries.est_mtd_avg`), never in
  `member_day`** — the ingest stays its only writer (D030), and nothing public
  ever ranks on an officer's guess.
- **Fill uses it in place of the 0.** It is an input to placement, not a pin:
  the member still goes wherever that rate ranks, and can still be dragged.
- **Chrono's figure wins as soon as there is one.** Cards show the estimate as
  `~12.50M` in italics so it is never mistaken for chrono data.
- Per plan: a rebuild (Redo projection / Match chrono) starts fresh, as it does
  for every other hand edit.

---

## D044 — The editor cannot move a club lead; officers move freely <a id="d044"></a>
**2026-11-24 · requested by officers · ACTIVE**
**Extends [D027](#d027).**

D027 already held each club's lead in the *projection*, but the roster editor
still let anyone drag a lead into another club, or into Leaving.

- **Chrono's role is stored per day on `club_roster.membership`** — from
  `club_friend_profile.membership`: 1 member, 2 officer, 3 leader. It used to
  survive only on `club_stint`, as of the day a stint started, so a handover
  without a move never reached it. `0019` fills existing rows from the open
  stint.
- **A lead (3) cannot be moved:** their card does not drag, shows a "lead"
  badge in place of the padlock, and the right-click menu greys out every
  other destination. **The server refuses the move as well.** They cannot reach
  Leaving, so cannot be removed from the plan either.
- **"Fill clubs" keeps them put even over a stale hand placement.** A lead pin
  is chrono's fact, not an officer's choice, so — unlike a lock — it also beats
  a drag left over from before this rule (D029).
- **Officers (2) are ordinary members here.** They were briefly held the same
  way and that was reverted the same day: officers do move between clubs at a
  reshuffle. Their role is still stored, but nothing acts on it.

To move a lead, hand the lead over in-game; the next ingest moves the hold.

---

## D045 — The padlock also holds members in Unplaced and Leaving <a id="d045"></a>
**2026-12-02 · requested by officers · ACTIVE**
**Extends [D029](#d029), [D040](#d040), [D042](#d042).**

The padlock kept a member in their club however the plan was sorted, but
Unplaced and Leaving had no padlock. "Fill clubs" dealt everyone in Unplaced
back into a club. "Redo projection" and "Match chrono" rebuilt the whole plan
and emptied Leaving as well. So officers had to make those decisions again
after every sort.

- **Unplaced and Leaving cards get a padlock too**, on the card and in the
  right-click menu. It sets `roster_plan_entries.held`.
- **"Fill clubs" leaves held members out of the deal**, the same way it already
  leaves out leavers (D042).
- **"Redo projection" and "Match chrono" put held members back where they were**
  in the new plan, and keep their fans/day estimate (D043). Every other hand
  edit is still discarded. The entry is recorded as `manual`, with the new
  baseline's club as `projected_circle_id`, so it still counts as moved by hand.
- **Per plan, not standing.** A club lock is a `member_pins` row that carries
  into future months and into the public projection (D021). A hold is a
  decision about this month's reshuffle, so it never reaches `member_pins` or
  anything public.
- **Moving the member ends the hold**, whether by drag or by the menu. The
  server refuses a hold on anyone in a club, since the club padlock covers
  them.
- A hold beats a standing club lock for that month, as a hand placement does
  (D029).

---

## D046 — Rebuilds keep added members; kept-out members never take a seat <a id="d046"></a>
**2026-12-02 · requested by officers · ACTIVE**
**Extends [D030](#d030), [D040](#d040), [D045](#d045).**

Two problems with "Redo projection" and "Match chrono".

- **Members locked in Unplaced or Leaving still used up a seat.** The
  projection ran over everyone, and the locked members were taken out only
  afterwards. So the club the projection had put them in came out one short,
  and every placement below it shifted by one. They are now removed *before*
  placing, along with any club lock they hold, so their seat goes to the next
  member down.
- **Members added by trainer ID (D030) disappeared.** A rebuild is built from
  chrono's data, and chrono has nothing on someone outside our clubs. Added
  entries are now marked (`roster_plan_entries.added`, migration `0021`, which
  also backfills existing adds) and carried through:
  - **In a club**, they keep that club. In a projection they're placed there
    the way a lock is, so they take a seat and everyone else fills around them.
    Their fans/day estimate (D043) is kept. Once chrono has data on them, they
    are ranked like anyone else.
  - **In Unplaced or Leaving**, they stay there, out of the projection.
- Members moved by hand who were not added are still reset by a rebuild,
  unless they are locked in Unplaced or Leaving (D045). The confirm message
  counts only the edits it will actually discard.
