# PLAN: Cougar Tech Repair Work Order App

IS 543 Final Exam · SwiftUI + Supabase · iOS Simulator

## Problem

The Cougar Tech repair desk tracks every repair on a handwritten form pinned to a four-lane board. Contact info is hard to read. The board can only be seen from the desk. Technicians hand off work at shift change by reading each other's handwriting. And nothing warns anyone when a customer hasn't heard from the shop in days. This app replaces the form and the board. Each Work Order is recorded with required fields and sits in one of four Lanes that anyone can see. It carries a timestamped log of who did what, and it shows a green/amber/red Follow-up Timer, so no customer goes 48 hours without contact.

Terms used in this plan (Work Order, Board, Lane, Technician, Role, On Shift, Assigned Technician, Queue, Hand-off, Escalated, Log Entry, Contact, Follow-up Timer, Device Type, Archived) are defined in `CONTEXT.md`.

> **Final-build note:** this plan was updated at the end of the project to describe the app as built. The original plan had no login, an "Acting as" picker and RLS off. Every change from that plan, and why, is in **Deviations** at the bottom.

## Stack & persistence

- **SwiftUI** for iOS 18, run in the iOS Simulator.
- **Supabase** (Postgres + Auth), called through a small URLSession wrapper over its REST API (`SupabaseAPI.swift`, `AuthAPI.swift`), with no SDK package.
- **Login:** Supabase Auth email + password. The session is kept with a refresh token, so relaunching the app keeps you signed in.
- **Security:** RLS is **on** for all three tables. Only signed-in users (`authenticated`) can read or write, so the publishable key alone can't see customer data. The key lives in a gitignored `Secrets.swift`.
- **Why:** I built Harmony on SwiftUI + Supabase, so the setup is familiar. Data lives in a real database, so it survives restarts and every staff member sees the same Board. That matches the brief's goal of "visible to everyone".
- **Why it fits the time:** two tables and a thin REST wrapper. The original estimate was about 12 minutes of setup against about 3 for SwiftData. The risk I accepted was a network or key problem mid-demo, with SwiftData as the fallback. It wasn't needed.
- **SQL, run in order:** `schema_and_seed.sql` → `002_login_and_shifts.sql` → `003_device_type.sql` → `004_more_test_orders.sql` → `005_emily_picked_up.sql`.

## Data model

**`work_orders`**

| Field | Type | Notes |
|---|---|---|
| id | uuid PK | |
| customer_name | text | required |
| phone | text, nullable | phone or email required (check constraint) |
| email | text, nullable | |
| device_make | text | required |
| device_model | text | required |
| device_type | text | `phone` · `tablet` · `laptop` · `earbuds`; default `laptop`; picks the card icon |
| problem | text | required, multi-line |
| under_warranty | bool | toggle at intake, shown on card |
| lane | text | `ready` · `in_progress` · `contact_owner` · `complete`; starts at `ready` |
| last_contacted_at | timestamptz | set at intake; reset by Record contact |
| is_archived | bool | default false; "delete" sets it to true |
| needs_apple_tech | bool | Escalated to Morgan (Bonus) |
| assigned_to | text, nullable | Assigned Technician's name; null = in the Queue (Bonus) |
| created_at | timestamptz | default now() |

**`log_entries`**

| Field | Type | Notes |
|---|---|---|
| id | uuid PK | |
| work_order_id | uuid FK → work_orders.id | cascade delete; one Work Order has many Log Entries |
| technician | text | defaults to the signed-in person; can be changed in the Add entry sheet |
| note | text | |
| created_at | timestamptz | default now() |

**`technicians`** (the staff list)

| Field | Type | Notes |
|---|---|---|
| email | text PK | matches the Supabase Auth login |
| name | text, unique | what cards and the log show |
| role | text | `front_desk` · `technician` · `apple_technician`; a label only |
| on_shift | bool | Start shift / End shift |
| shift_started_at | timestamptz, nullable | |

**Relationships:** one Work Order has many Log Entries. `assigned_to` and `log_entries.technician` hold a staff member's *name*, not a foreign key, so the log keeps its history even if someone leaves.

**Computed in the app, not stored:** the timer color (from `last_contacted_at` and `lane`) and whether a Log Entry is automatic (a lane move, contact or claim) or a written note.

**Seed data:** staff Jordan (Front desk), Alex and Sam (Technicians), Morgan (Apple-certified). Orders: Priya Shah (amber), Tom Nguyen (red), Marcus Lee (iPhone, Ready) and Emily Park (AirPods, Complete, Sam's).

## Screens & user flows

1. **Login**
   - Opens on **Sign in** (email + password). A secondary **New here? Create account** button switches to sign-up: name, email, password and a **Role** dropdown.
2. **Board (home)**
   - Navy header with your profile menu (Start shift / End shift… / Sign out) on the left and **+** on the right.
   - **Team strip:** everyone on staff, with a green dot when On Shift and a count of their assigned orders. Morgan's bubble has the Apple queue. The last bubble is the **Queue** (unassigned orders). Tapping any of them opens that list.
   - An **off-shift banner** ("You're off shift · Start shift") shows until you start your shift.
   - A lane header with the current lane, its count and **Sort** (Lane, Most overdue, Newest, Customer).
   - A **bottom bar** with **All** (open work only) plus the four Lanes, each with a count except Complete. You can also swipe between them.
   - On a Lane tab, cards are grouped **Assigned to you → Unassigned → Assigned to others**. All is one stream.
   - Each card shows the customer, a device-type icon with make and model, the problem, Warranty and Apple chips, "Contacted … ago" in the timer color, the lane (on All), and the Assigned Technician or "Unassigned".
3. **Intake / Edit form** (one form for both)
   - Fields: customer name, phone, email, **device type** (Phone / Tablet / Laptop / Earbuds), make, model, warranty toggle and problem.
   - Save stays disabled until name, make, model and problem are filled in, plus a phone or an email.
4. **Work Order detail**, top to bottom:
   - **Last left off:** the newest *written* note (shift hand-off view).
   - **Status:** Lane picker, timer dot with "Last contact … ago", and **Record contact**.
   - **Who's on it:** **Claim** / **Take over** (top right), Assigned to dropdown (any person, or Release to queue), and **Escalate to Morgan (Apple)**.
   - **Customer & device.**
   - **Technician Log:** a **+ Add entry** button (top right), then the timeline, newest first. Written notes are cards; automatic activity is a small gray line.
   - **Edit** in the nav bar and **Archive** at the bottom, behind a confirm alert.
5. **End shift sheet:** lists your open orders. For each one, hand it to a teammate who is on shift, release it to the Queue, or keep it.

**A Work Order's journey:**
1. Jordan at the front desk signs in, taps **+** and fills in intake. The order appears in **Ready**, green, in the Queue.
2. Alex starts a shift, claims it, moves it to **In Progress** (auto-logged) and adds a diagnosis note.
3. At shift change Alex taps **End shift…** and hands it to Sam. Sam opens it, reads **Last left off** and adds their own note.
4. If it's an Apple device, someone turns on **Escalate to Morgan**, and it shows in Morgan's Apple queue.
5. When the customer needs a call, someone moves it to **Contact Owner**. After calling, they tap **Record contact**, which resets the timer and logs it.
6. Once the customer picks the device up, someone moves it to **Complete**. The timer stops, and the order leaves the All tab.

## Lane & timer rules

- **What moves a card:** anyone signed in, from the Lane picker on the detail screen. Any Lane can go to any other Lane, with no forward-only rule, so a mis-tap can be undone.
- **Every Lane move writes a Log Entry** automatically ("Moved to In Progress"), stamped with the signed-in person.
- **Timer start:** intake counts as the first Contact, so a new order starts green.
- **What resets the timer:** only **Record contact**. It sets `last_contacted_at = now` and auto-logs "Contacted customer".
- **Colors:** green under 24 hours, amber from 24 to 48 hours, red over 48 hours since `last_contacted_at`. Shown on each card's "Contacted … ago" line and the detail screen's timer dot.
- **Complete means handed back.** A fixed device waiting for pickup stays in **Contact Owner** until the customer collects it.
- **Complete stops the timer:** Complete orders show no timer color and don't count as overdue. They're history, so they appear only on the Complete tab: not in All, and with no count badge.

## Decisions & edge cases

Edge cases the brief doesn't spell out, and how I resolved them:

1. **Does the timer keep running after Complete?** No. It stops at Complete, so there's no color and the order isn't counted as overdue. A finished order shouldn't nag anyone.
2. **Does moving a card into Contact Owner reset the timer?** No. Contact Owner means "this customer *needs* a call." Only a recorded Contact resets the timer, so moving the card can't hide an overdue customer.
3. **What if intake has neither a phone nor an email?** Save is blocked until at least one is entered, and the database enforces it too, because an order you can't follow up on breaks the 48-hour rule from day one.
4. **Does escalating to Morgan change the Lane or the assignment?** No, it only sets the flag. The order keeps its Lane and Assigned Technician and shows up in Morgan's Apple queue.
5. **Who wrote a Log Entry when one tech enters work for another?** The Add entry sheet defaults to the signed-in person but can be changed, so the log names whoever did the work.
6. **What does "delete" mean?** Archive. The order is hidden everywhere but kept in the database with its log, so a mistaken delete doesn't destroy history.
7. **What happens to someone's orders when their shift ends?** The End shift sheet makes them decide for each open order: hand it to someone on shift, release it to the Queue, or keep it. Every choice is logged, so nothing is silently orphaned.
8. **What if "Last left off" would only show automatic activity?** It skips lane moves, contacts and claims, and shows the newest *written* note. If there isn't one, it prompts the tech to add one.
9. **What if two people sign up with the same name?** The second sign-up is rejected with a friendly message, because names are how cards and the log identify people.

Other decisions:

- **Roles are labels, not permissions.** Anyone signed in can do anything. A small shop doesn't need locked-down roles, and it kept the build simple.
- **Self sign-up with no approval**, by choice. Confirm email is off so new staff can sign in right away.
- **Shifts are separate from login.** Signing in doesn't put you on shift, so a manager can check the Board without appearing as working.
- **"Assigned to", not "Owner"**, because the Contact Owner Lane already uses "owner" for the customer.
- **Edit reuses the intake form** instead of inline editing, which avoids save-timing trouble with Supabase.
- **The Board is swipeable tabs with an All stream**, not four side-by-side columns, because that reads better at phone width. The bottom bar still shows all four Lanes at once for R2.
- **Burgundy means only Contact Owner.** Other states use neutral grays, so color always carries meaning.
- **Demo recording:** screen-record the Simulator, then add captions in Google Vids. There's no in-app caption banner.

## Scope

**Required (R1–R6), all built:**

Minutes are the AI-assisted estimates from the original plan.

| Feature | Covers | Min |
|---|---|---|
| Supabase tables, REST wrapper, models, seed | all | 15 |
| Intake form + validation (phone or email) | R1 | 7 |
| Board: All + four Lanes, swipe + bottom bar, cards, sort | R2 | 15 |
| Detail: Edit (reused form), Lane picker with auto log | R3 | 8 |
| Archive with confirm | R4 | 3 |
| Technician Log, Add entry, Last left off | R5 | 9 |
| Timer colors + Record contact | R6 | 6 |
| **Total required** | | **~63** |

**Bonus features built:**

The first two were planned. The rest were added in later iterations, with no up-front estimate.

| Feature | Tier | Min |
|---|---|---|
| Assigned Technician: claim, assign, release, shown on every card, grouped lane lists | Tier 2 | 3 planned |
| Apple escalation: toggle, Apple chip, Morgan's Apple queue | Tier 2 | 4 planned |
| Shift hand-off view: Last left off + End shift hand-off sheet | Tier 2 | added |
| Follow-up queue: Most overdue sort + colored timer text | Tier 2 | added |
| Login and roles: Supabase Auth, self sign-up, roles, shifts, RLS on | Tier 3 | added |
| Device type picker with matching icons | extra | added |

**Explicitly out:** search box, local push notifications, customer email/SMS, camera/QR, metrics, drag-and-drop between lanes, role-based permissions, manager approval of sign-ups, an in-app caption banner, a shipped TestFlight build.

## Build order (as built)

1. **Supabase + seed:** `work_orders` and `log_entries`, the REST wrapper and models, and Priya (amber) and Tom (red).
2. **Board, intake, detail, log and Record contact** together, plus the sort menu and the Assigned to and Escalate controls.
3. **Iteration 1:** BYU styling and a clearer Technician Log.
4. **Iteration 2:** bottom nav bar for the lanes, keeping swipe.
5. **Iteration 3:** login, roles, shifts, hand-off, Queue, team strip and RLS (`002`).
6. **Iteration 4:** clarity pass (colors, slimmer header, off-shift banner, written-note hand-off), then device type (`003`), more test orders (`004`, fixed by `005`).

**Demo (8 steps from the brief):**
1. Signed in as **Alex**, on shift: tap **+** and create Jane Doe's MacBook Pro 14" (Laptop, cracked screen, under warranty).
2. Show it on the **Ready** tab, under Unassigned.
3. As Alex: **Claim** it, move it to **In Progress**, and **+ Add entry** with a diagnosis.
4. Sign out, sign in as **Sam**: open the order, read **Last left off** (Alex's note), and add the hand-off entry.
5. Turn on **Escalate to Morgan**. Morgan's Apple badge in the team strip goes up.
6. Show Tom's red "Contacted 3d ago" and **Sort: Most overdue**.
7. Move Jane's order to **Contact Owner**, tap **Record contact** (timer resets to green), then move it to **Complete**.
8. **Edit** a field on any order and save, then **Archive** an order.

Record the Simulator and caption it in Google Vids, under 5 minutes.

## Deviations

- **Supabase client:** used a small URLSession wrapper over Supabase's REST API (`SupabaseAPI.swift`) instead of the `supabase-swift` package. The app only needs five calls, and skipping the package removed package-resolution time and a dependency that could break mid-exam.
- **Build order:** built steps 2–5 together (board, intake, detail, log, Record contact) once the tables were live, and the sort menu and both Bonus controls (Assigned to, Escalate to Morgan) came along cheaply in the same pass. The Apple tab is the last tab on the Board.
- **Seed contact info:** the brief's seed customers have no phone or email, so Priya got a fake 555 number and Tom an example.com email to satisfy the phone-or-email rule.
- **Keyboard:** added a Done button and swipe-to-dismiss on the intake form. Testing showed the keyboard hid the warranty toggle and Problem field.
- **Testing:** driving the Simulator by script was too slow, so every save path (create, move + auto log, assign, escalate, phone-or-email rule, archive) was tested by sending the app's exact requests to Supabase.
- **Iteration 1, styling:** restyled to BYU brand colors (navy #002E5D, royal #0047BA, blue #0072CE, light blue #BDD6E6, burgundy #9E2A2B, from brand.byu.edu) to match the BYU Store's Cougar Tech Repair look. The app now has a navy header, white rounded cards on a light background, and lane colors from the BYU palette. The timer stays green/amber/red because those colors carry meaning.
- **Iteration 1, technician log:** entries now show as a numbered timeline (technician avatar, name, time and note, with the newest highlighted) under a "Technician Log · N entries" header. Adding an entry is now a prominent **Add Log Entry** button that opens its own sheet with a technician picker (defaulting to the Acting Technician), instead of an inline text field that people missed. Lane moves and Record contact are logged under the Acting Technician.
- **Iteration 2, navigation:** moved the lane tabs from a scrolling chip strip at the top to a **bottom nav bar** showing all six (All, Ready, In Progress, Contact Owner, Complete, Apple) at once, each with an icon and a count badge. I built a custom bar because the system tab bar only fits five items before hiding the rest under "More". Swiping between lanes still works, since the bar and the swipeable pages share one selection. A header under the navy bar shows the current lane, its count and a "Swipe" hint, replacing the arrow buttons.
- **Iteration 3, login, roles and shifts (Tier 3 bonus, moved from Out to In):**
  - **Login:** real Supabase Auth email + password, one account per person. A fourth person, Jordan (Front desk), joins Alex, Sam and Morgan. The "Acting as" picker is gone: the signed-in person stamps every lane move, contact and log entry. The login screen opens on Sign in (email + password), with a secondary "New here? Create account" button. Role is chosen from a dropdown at sign-up. The session survives relaunch through a stored refresh token, and expired access tokens refresh automatically.
  - **Self sign-up:** anyone can create their own account on the login screen (name, email, password, role), with no manager approval, by choice. The app creates the Supabase Auth account and adds the person to the `technicians` staff list. This needs "Confirm email" turned off in Supabase so new accounts can sign in right away. Edge cases: a duplicate name is rejected with a friendly message; an email that's already registered gets Supabase's "already registered" error.
  - **Security:** RLS is now ON, with policies that allow only signed-in users (`authenticated`), so the anon key alone can no longer read customer data. This replaces the earlier "RLS off" decision.
  - **Roles** (Front desk, Technician, Apple-certified) are labels only, by choice. They don't lock any action.
  - **Shifts:** separate from login. Start shift / End shift live in the profile menu. A **team strip** under the header shows everyone with a green dot when On Shift, plus how many Work Orders are assigned to each.
  - **Hand-off at end of shift:** ending a shift opens a sheet listing your open Work Orders. Each one is handed to an On Shift teammate, released to the **Queue** (no one assigned), or kept. Each choice is logged.
  - **Assignment:** every card shows the Assigned Technician's avatar or an "Unassigned" pill. The detail screen has Assigned to, Claim / Take over, and Release to queue. The Queue bubble in the team strip lists open orders with no one assigned. The term is "Assigned to," not "Owner," because the Contact Owner Lane already uses "owner" for the customer.
  - **Apple queue:** moved off the bottom bar onto Morgan's bubble in the team strip, with an Apple badge count. The bottom bar is now All + exactly four Lanes.
  - **Lane tabs grouped by assignment:** each Lane tab (not All) shows **Assigned to you** first, then **Unassigned**, then **Assigned to others**, each with a count, and hides empty groups. The chosen sort applies inside each group. All stays one stream.
  - **Sort:** moved from the navy toolbar into the lane header, next to the list it sorts.
  - **New data:** `technicians` table (email, name, role, on_shift, shift_started_at), in `supabase/002_login_and_shifts.sql`. `assigned_to` and log `technician` still hold the person's name.
- **Iteration 4, clarity pass** (a review of the app as a new staff member would see it):
  - **Colors:** burgundy now means only the Contact Owner lane. "Unassigned" is a neutral gray outline, errors use system red, and the card's colored side bar is gone; the "Contacted … ago" text carries the green / amber / red timer color on its own. Team-strip badges use one navy style.
  - **Less above the list:** the team strip is a slim row (small avatars, a green dot means on shift, "You" for yourself).
  - **Off shift is obvious:** a royal "You're off shift · Start shift" banner shows until you start your shift.
  - **Cards:** Warranty and Apple are labeled chips on the device line instead of bare icons. The sort chip reads "Sort: Lane".
  - **Detail:** "Last left off" shows the latest *written* note, not automatic activity like "Moved to In Progress". Status (lane, timer, Record contact) and "Who's on it" (assigned, Claim, Escalate) are now separate cards. In the log, automatic activity is a small gray line and written notes stay as cards. The #numbers are gone. Later: the log's entry-count chip was replaced by a small "+ Add entry" button in the card's top right, and "Claim" (or "Take over") moved to the top right of "Who's on it".
  - **Login:** the disabled Sign in button stays visible (white at partial opacity) instead of disappearing into the navy.
  - **Bug found and fixed:** the first slim team strip caused SwiftUI to rebuild it forever (100% CPU, stuck on the loading spinner). I rebuilt it from the earlier working strip.
- **Device type:** intake and edit forms have a 4-way picker (Phone, Tablet, Laptop, Earbuds). Cards and the detail screen show the matching icon. This needs a new `device_type` column (`supabase/003_device_type.sql`), which defaults to laptop and guesses iPads, phones and AirPods for existing rows. The app still loads rows that have no device type.
- **Security (earlier, now fixed):** RLS was off before login existed; Iteration 3 turned it on for signed-in users only.
- **More test orders:** added Marcus Lee (iPhone, Ready) and Emily Park (AirPods, Complete, assigned to Sam) in `supabase/004_more_test_orders.sql`, so every Lane has an order and all four Device Types appear.
- **End-of-project plan update:** the sections above Deviations were rewritten to describe the final app: login, the technicians table, RLS on, the new screens, three more edge cases (7–9), bonus status and the demo steps as they're done now. The Deviations entries keep the history of each change.
- **Complete = handed back:** decided that Complete means the customer has picked the device up (fixed and waiting for pickup stays in Contact Owner). The All tab now shows only open work (Ready, In Progress, Contact Owner), and the Complete tab has no count badge because it only grows. Emily's test order was reworded to show the pickup (`005_emily_picked_up.sql`).
