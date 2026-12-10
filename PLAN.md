# PLAN: Cougar Tech Repair Work Order App

IS 543 Final Exam · SwiftUI + Supabase · iOS Simulator

## Problem

The Cougar Tech repair desk tracks every repair on a handwritten form pinned to a four-lane board. Contact info is hard to read. The board can only be seen from the desk. Technicians hand off work at shift change by reading each other's handwriting. And nothing warns anyone when a customer hasn't heard from the shop in days. This app replaces the form and the board. Each Work Order is recorded with required fields and sits in one of four Lanes that anyone can see. It carries a timestamped log of who did what, and it shows a green/amber/red Follow-up Timer, so no customer goes 48 hours without contact.

Terms used in this plan (Work Order, Lane, Board, Technician, Acting Technician, Assigned Technician, Log Entry, Contact, Follow-up Timer, Escalated, Archived) are defined in `CONTEXT.md`.

## Stack & persistence

- **SwiftUI** for iOS, run in the iOS Simulator.
- **Supabase** (Postgres) through the `supabase-swift` client, with the anon key. There's no login, so RLS is off on both tables (or there's an allow-all policy).
- **Why:** I built Harmony on SwiftUI + Supabase, so the setup is familiar. Data lives in a real database, so it survives restarts and can be seen from any device. That matches the brief's goal of "visible to everyone".
- **Risk I accepted:** Supabase setup costs about 12 minutes, compared with about 3 for SwiftData. A network or key problem mid-demo would hurt. If setup goes badly, the fallback is SwiftData with the same fields, logged under Deviations.

## Data model

Technicians are a hard-coded enum in the app, not a table: **Alex** (Tech A), **Sam** (Tech B), **Morgan** (Apple-certified).

**`work_orders`**

| Field | Type | Notes |
|---|---|---|
| id | uuid PK | |
| customer_name | text | required |
| phone | text, nullable | phone or email required (see edge cases) |
| email | text, nullable | |
| device_make | text | required |
| device_model | text | required |
| problem | text | required, multi-line |
| under_warranty | bool | toggle at intake, shown on card |
| lane | text | `ready` · `in_progress` · `contact_owner` · `complete`; starts at `ready` |
| last_contacted_at | timestamptz | set to created_at at intake; reset by Record contact |
| is_archived | bool | default false; "delete" sets it to true |
| needs_apple_tech | bool | default false (Bonus: Apple escalation) |
| assigned_to | text, nullable | technician name (Bonus: Assigned tech) |
| created_at | timestamptz | default now() |

**`log_entries`**

| Field | Type | Notes |
|---|---|---|
| id | uuid PK | |
| work_order_id | uuid FK → work_orders.id | one Work Order has many Log Entries |
| technician | text | defaults to the Acting Technician; can be changed by dropdown |
| note | text | |
| created_at | timestamptz | default now() |

**Relationships:** one `work_orders` row has many `log_entries` rows. Technician is a value on both tables, not a foreign key.

**App-side only (not stored):** the Acting Technician (a toolbar picker), and the timer color, which is computed from `last_contacted_at` and `lane`.

## Screens & user flows

1. **Board (home)**
   - Toolbar: an **Acting as** picker (Alex / Sam / Morgan) and a **+** button.
   - Swipeable paging tabs: **All** (the running stream), **Ready**, **In Progress**, **Contact Owner**, **Complete**. An **Apple** tab is a Bonus. A tab strip at the top and left/right arrow hints show that you can swipe.
   - A **Sort** menu that applies inside every tab: Lane (default), Most overdue, Newest, Customer name.
   - Each card shows the customer, make and model, the lane, a warranty badge and the timer color. A bonus Apple badge and assigned tech appear when set.
   - Archived Work Orders never appear.
2. **Intake / Edit form** (one form, used in both modes)
   - Fields: customer name, phone, email, make, model, problem and a warranty toggle.
   - Save stays disabled until name, make, model and problem are filled in, plus a phone or an email.
   - In create mode, saving makes a Ready Work Order with last_contacted_at = now. In edit mode, the form opens pre-filled and saving updates the order.
3. **Work Order detail**, from top to bottom:
   - **Last left off:** the newest Log Entry, pinned on top (shift handoff view).
   - Customer and device fields, plus an **Edit** button.
   - A **Lane** picker that can move to any Lane.
   - **Record contact.**
   - **Escalate to Morgan** toggle and **Assigned to** dropdown (both Bonus).
   - The **full log**, newest first, with **Add entry**. Each entry has a note field and a technician dropdown that defaults to the Acting Technician.
   - **Archive**, behind a confirm alert.

**A Work Order's journey:**
1. The front desk taps **+** and fills in intake. The order appears in **Ready**, green.
2. A tech opens it, moves it to **In Progress** (auto-logged) and adds a diagnosis Log Entry.
3. At shift change, the next tech opens it, reads **Last left off**, and adds their own entry.
4. When the customer needs a call, someone moves it to **Contact Owner**. After calling, they tap **Record contact**, which resets the timer and logs it.
5. Once the device is handed back, someone moves it to **Complete**. The timer stops.

## Lane & timer rules

- **What moves a card:** any Technician, from the Lane picker on the detail screen. Any Lane can go to any other Lane, with no forward-only rule, so a mis-tap can be undone.
- **Every Lane move writes a Log Entry** automatically ("Moved to In Progress"), stamped with the selected technician.
- **Timer start:** intake counts as the first Contact, so `last_contacted_at = created_at` and a new order starts green.
- **What resets the timer:** only **Record contact**. It sets `last_contacted_at = now` and auto-logs "Contacted customer" by the selected technician.
- **Colors:** green under 24 hours, amber from 24 to 48 hours, red over 48 hours since `last_contacted_at`.
- **Complete stops the timer:** Complete cards show no color and don't count as overdue. The Most overdue sort puts them last.

## Decisions & edge cases

Edge cases the brief doesn't spell out, and how I resolved them:

1. **Does the timer keep running after Complete?** No. It stops at Complete, so there's no color and the order isn't counted as overdue. A finished order shouldn't nag anyone.
2. **Does moving a card into Contact Owner reset the timer?** No. Contact Owner means "this customer *needs* a call." Only a recorded Contact resets the timer, so moving the card can't hide an overdue customer.
3. **What if intake has neither a phone nor an email?** Save is blocked until at least one is entered, because a Work Order you can't follow up on breaks the 48-hour rule from day one.
4. **Does escalating to Morgan change the Lane or owner?** No, it only sets the flag. The order keeps its Lane and Assigned Technician, and Morgan picks it up from the Apple tab manually.
5. **Who wrote a Log Entry when one tech enters work for another?** The entry's technician is a dropdown that defaults to the Acting Technician but can be changed, so the log names the person who did the work.
6. **What does "delete" mean?** Archive. The order is hidden from every tab but kept in the database with its log, so a mistaken delete doesn't destroy history.

Other decisions:

- Technician identity comes from an **Acting as** picker, not a login. Login and roles are Tier 3 and out of scope.
- Edit reuses the intake form instead of inline editing (less save-timing trouble with Supabase).
- The board is swipeable tabs with an **All** stream, not four side-by-side columns, because that reads better at phone width. It still shows all four Lanes for R2.
- **Demo recording:** screen-record the Simulator, then add captions in Google Vids. There's no in-app caption banner.

## Scope

Estimates are AI-assisted build minutes. The In list goes past the 35-minute guideline by choice: I'm keeping every feature I planned and relying on Claude Code's speed and the 80-point floor. If I run long, I cut in this order: Newest and Customer sorts, then swipe paging and arrows (plain tabs still count), then the auto log entry on Lane moves.

**In (Required, R1–R6, plus two cheap Tier 2 features):**

| Feature | Covers | Min |
|---|---|---|
| Supabase project, tables, client, models | all | 12 |
| Seed data (brief's sample data) | demo | 3 |
| Board: swipeable tabs, All stream, cards, arrow hints | R2 | 11 |
| Timer colors on cards | R6 | 3 |
| Sorts: Lane, Most overdue, Newest, Customer | R2 / Tier 2 follow-up queue | 4 |
| Intake form + validation (phone or email) | R1 | 7 |
| Edit (reuse form) | R3 | 2 |
| Lane picker + auto log on move | R3 | 6 |
| Archive with confirm | R4 | 3 |
| Acting as picker + per-entry technician dropdown | R5 | 5 |
| Log list + Add entry + Last left off card | R5 / Tier 2 handoff | 4 |
| Record contact (reset + auto log) | R6 | 3 |
| **Total In** | | **~63** |

**Bonus I'll attempt, after R1–R6 all work, best points per minute first:**

| Feature | Points | Min |
|---|---|---|
| Assigned technician dropdown + shown on card | +2 | 3 |
| Apple escalation: toggle, badge, Apple tab | +2 | 4 |

**Explicitly out:** login and roles, search box, local push notifications, customer email/SMS, camera/QR, metrics, drag-and-drop between lanes, an in-app caption banner, a shipped TestFlight build.

## Build order

1. **Supabase + seed:** create both tables (RLS off), add the Swift client and models. Seed Alex/Sam/Morgan as the enum, plus **Priya Shah**, HP Pavilion 15, RAM upgrade to 16 GB, In Progress, last contacted 30 hours ago (amber), and **Tom Nguyen**, Dell XPS 13, Windows won't boot, In Progress, last contacted 3 days ago (red). Each gets one Log Entry.
2. **Board:** tabs, All stream, cards, timer colors (R2, R6 colors).
3. **Intake form** with validation, saving to Ready (R1).
4. **Detail:** fields, Edit (reused form), Lane picker with auto log, Archive (R3, R4).
5. **Log:** Acting as picker, Add entry with technician dropdown, Last left off card, Record contact (R5, R6 reset).
6. **Sorts + swipe paging and arrows.**
7. **Bonus:** Assigned technician, then Apple escalation.

**Demo (8 steps from the brief):** create Jane Doe's MacBook Pro 14" (cracked screen, under warranty) → show it in Ready → as Alex, move it to In Progress and add a diagnosis entry → as Sam, read Last left off and add an entry → escalate to Morgan (or caption "not built") → show Tom's red card and the Most overdue sort → move Jane's order to Contact Owner, Record contact, then Complete → edit a field, then archive an order. Record the Simulator and caption it in Google Vids, under 5 minutes.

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
