Build the app in PLAN.md, one step at a time, in the exact Build order it lists. Use the terms in CONTEXT.md for names in code and UI.

Setup
- SwiftUI iOS app in this folder, Supabase via supabase-swift.
- Put the Supabase URL and anon key in a Secrets file that is gitignored. Never commit keys.
- Create both tables (work_orders, log_entries) exactly as in PLAN.md → Data model, RLS off. Give me the SQL to paste into the Supabase SQL editor.

Order
1. Supabase tables + client + models + seed data (Priya amber at 30h, Tom red at 3 days, both In Progress with one log entry). No in-app caption banner: captions are added in Google Vids.
2. Board: swipeable tabs (All, Ready, In Progress, Contact Owner, Complete) with arrow hints, cards, timer colors.
3. Intake form with validation (name, make, model, problem, and phone OR email).
4. Detail: Edit (reuses the intake form), Lane picker that auto-logs the move, Archive with confirm.
5. Log: Acting as picker, Add entry with technician dropdown, Last left off card, Record contact.
6. Sorts (Lane, Most overdue, Newest, Customer) and swipe paging.
7. Bonus only after R1–R6 all work: Assigned technician, then Apple escalation.

Rules while building
- Follow the Lane & timer rules and the Decisions & edge cases in PLAN.md exactly (timer stops at Complete; only Record contact resets it; escalation only sets the flag; archive, never hard delete).
- After each step, tell me it is done, how to check it in the Simulator, and the time it took against the plan's estimate. Then go to the next step.
- If a step runs well past its estimate, stop and suggest a smaller version instead of debugging forever. Use the cut order in PLAN.md → Scope.
- If Supabase setup fails for more than ~10 minutes, propose switching to SwiftData with the same fields.
- Whenever we change the plan, add a line to PLAN.md → Deviations saying what changed and why.
- Commit after each working step with a short message. Push only when I ask.
- When I say "time to record", stop building and get the app into a clean demo state: reset the seed data, make sure no Jane Doe order exists yet, and list the 8 demo steps with a caption for each that I can paste into Google Vids.
