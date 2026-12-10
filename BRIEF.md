Cougar Tech Repair: Work Order Mobile App
IS 543 – Mobile Platforms  ·  Final Exam  ·  Thursday, December 10, 2026  ·  7:00 – 9:00 AM
The one-sentence version
In two hours, plan and build a working mobile app that replaces Cougar Tech’s paper work orders and pin board, then record a silent walkthrough of it. Full AI use is allowed and encouraged. You’re graded on three things: your plan, a working app, and the demo video that shows it. A strong first hour of planning makes the build and the demo go smoothly.
1. Executive summary
The BYU Cougar Tech repair desk runs on paper. Every repair begins as a handwritten form, lives on a pin board with four lanes, and is handed between technicians at shift change by reading each other’s handwriting. Computers sit for days without anyone calling the customer, Apple repairs wait for the one Apple-certified technician, and nobody can answer “where is my laptop?” without walking to the board.
Your job is to architect and build a mobile app (iOS or Android) that turns this into a digital work order system: intake, a four-lane board, a technician log that survives shift changes, and a follow-up queue that makes it impossible to forget a customer. You will not finish everything here, and that is expected. A clean plan plus the core features earns full marks. Everything beyond that is bonus.
2. The business case
How it works today
	•	A customer walks up to the front desk and explains the problem: a broken OS, a cracked screen, a memory upgrade, and so on.
	•	The technician fills out a paper form by hand: customer name and contact info, computer make and model, and whether it’s under warranty.
	•	The technician runs a diagnosis and writes it on the form.
	•	The form is pinned to a board with four lanes: Ready, In Progress, Contact Owner and Complete.
	•	Apple repairs are escalated to the shop’s single Apple-certified technician.
	•	Each technician writes in the form’s log, and the computer is labeled with the name of the person working on it in the back.
	•	At shift change, the next technician picks up the In Progress forms, reads where the last person left off, and continues.
What it costs them
Pain point
Business impact
What software can do
Handwritten intake forms
Illegible contact info, missing serials, slow intake line
Structured intake form with required fields
Physical pin board
Only visible at the desk; forms fall off or get misfiled
Digital 4-lane board visible to everyone
Paper log handoff at shift change
Work gets repeated or lost; customers hear different stories
Timestamped, per-technician log on every work order
No follow-up tracking
Computers sit 3+ days with no customer contact, which leads to complaints and bad reviews
Follow-up timer queue: amber at 24h, red at 48h
One Apple-certified technician
Apple jobs bottleneck and nobody can see that queue
Escalation flag with its own queue for the Apple technician
Warranty checked by hand
Warranty work billed by mistake, or not claimed
Warranty status captured at intake and visible on the card
What success looks like
	•	No computer goes more than 48 hours without customer contact. This is the shop’s own rule (1–2 days).
	•	Any technician can pick up any work order and know exactly where it stands within 30 seconds.
	•	The front desk can answer “where is my computer?” without leaving the desk.
3. Exam rules
Rule
Detail
Time
2 hours, 7:00 – 9:00 AM. The only deadline is 9:00 AM, when everything must be submitted. The instructor calls out the time along the way as reminders.
AI
Full AI use is allowed and encouraged: Claude Code, Cursor, Copilot, ChatGPT, anything.
Work alone
No collaboration with classmates. Everyone is in the same room, so stay quiet and keep your eyes on your own screen.
Platform
Mobile only. Native iOS (SwiftUI/UIKit), native Android (Kotlin/Compose), or cross-platform (React Native/Expo, Flutter). A web app is accepted only if it’s served inside a native WebView (e.g., WKWebView, Capacitor). A website opened in a desktop browser does not count. Pick the stack you’re fastest in.
Persistence
Data must still be there after a refresh or restart. Any persistence counts. A real database is recommended: SwiftData (the minimum for Apple apps), Core Data, Room, SQLite, Realm, or a hosted backend such as Supabase or Firebase. AsyncStorage or UserDefaults also counts.
Starter code
Your own templates and boilerplate prepared before the exam are fine. Code specific to this problem is not, since you are seeing it for the first time now.
Running it
The iOS Simulator, Android Emulator, Expo Go or your own phone are all fine. A shipped build is bonus points: TestFlight, an Expo share link, or an installable APK.
Have fun
Seriously. This exam is graded generously. Take a swing at something ambitious. A good plan helps you build faster, and the 80-point floor protects your grade if the build fights you.
4. Exam schedule
These times are a suggested pace, not deadlines. Move on whenever you’re ready. The instructor will call out each time as a reminder.
Suggested time
Phase
What you do
Reminder called
7:00 – 8:00
1. Plan (up to 60 min)
Plan mode + grill-me. Settle the data model, screens, lane rules and scope. Write PLAN.md. Done early? Start building.
8:00: “Your plan should be done. Start building.”
8:00 – 8:45
2. Build (about 45 min)
Build from your plan with the build prompt. Log any changes in PLAN.md → Deviations.
8:45: “Stop building and start recording.”
8:45 – 8:55
3. Record (about 10 min)
Silent, captioned walkthrough of the demo script (Section 7).
8:55: “Five minutes left. Submit now.”
8:55 – 9:00
4. Submit
Upload PLAN.md and your video. Double-check both are in Learning Suite.
9:00: Deadline. Submissions close.
5. Features
Features are tiered. The Required tier alone earns full credit for the app section. Tiers 2 and 3 earn bonus points. Your plan should say which tier each feature belongs to and why.
Required: for full credit
#
Feature
User story
Done when…
R1
Create work order
As a front-desk tech, I record a customer’s problem and device so nothing is lost.
Form captures customer name, phone and/or email, device make & model, problem description and warranty status. Saves to persistent storage.
R2
4-lane board
As any tech, I see every job and where it stands at a glance.
Work orders appear as cards in Ready, In Progress, Contact Owner and Complete. On a phone, columns you swipe between, a horizontal scroller or segmented tabs all count.
R3
Edit & move
As a tech, I update a job and move it between lanes.
Any field can be edited, and a card can be moved to another lane. Changes persist.
R4
Delete
As a tech, I can remove a work order created by mistake.
A work order can be removed (deleting or archiving both count).
R5
Technician log
As a tech starting my shift, I read where the last person left off and add my own notes.
Each work order has a list of log entries, each with technician name, timestamp and note. New entries can be added.
R6
Follow-up timer
As the shift lead, I see who needs a call before the 48-hour rule is broken.
Each order tracks when the customer was last contacted. Cards are color coded: green < 24h, amber 24–48h, red > 48h. There is a way to record a contact. Seed or backdate data so the colors can be shown.
Tier 2: bonus (+2 each)
	•	Apple escalation. Flag a work order for the Apple-certified technician, who sees their own queue.
	•	Assigned technician. Each order shows who currently owns it, so the label on the computer matches the app.
	•	Shift handoff view. Open an order and see the latest log entry front and center: “where did the last person leave off?”
	•	Follow-up queue view. A dedicated list sorted by most overdue, not just colors on cards.
	•	Swipe or drag a card to move it between lanes.
Tier 3: stretch (+2 each)
	•	Login and roles (front desk, tech, Apple-certified tech)
	•	Search and filter by customer, device or technician
	•	Local push notification when an order is about to pass 48 hours without contact
	•	Customer notification by email or SMS (a mock is fine)
	•	Camera: photo of the damage at intake, or scan a QR label on the device
	•	Simple metrics: average time per lane, overdue count
6. The planning hour: Plan mode + grill-me
A “grill-me” session flips the usual AI workflow. Instead of telling the AI what to build, you ask it to interview you until every decision in the design is made. It finds the questions you didn’t know you had. Many students find that the grill session essentially becomes their plan.
If you use Claude Code
	•	Press Shift+Tab until you’re in Plan mode, so Claude asks questions but doesn’t write code yet.
	•	Save this brief as BRIEF.md in your project folder (or paste it in), then paste the prompt below.
	•	Claude asks each question as clickable options. Click one, or choose Other and type your own answer.
	•	Plan mode can’t save files. When the grilling is done, press Shift+Tab to leave Plan mode and type “write the plan” so Claude saves PLAN.md. Then paste the build prompt and build.
Any other AI tool
Paste the brief, then the same prompt. Tools without clickable options will list lettered choices instead; reply with something like “1A, 2C, 3: my own answer”.
The grill-me prompt (copy and paste)
Read BRIEF.md. I will build this as a mobile app, and it only
has to work well enough for a recorded demo. Interview me
relentlessly until every design decision is made. Do not write
any code yet. My instructor calls out the time, so you do not
need to track it.
 
How points work (from the brief):
- The required features R1-R6 working = full credit for the app.
- Each extra feature shown working: +2 (max +6).
- Each edge case my plan identifies and decides: +2 (max +6).
 
Gatekeep my scope for a demo:
- Never cut R1-R6. If they do not fit, shrink each one to the
  smallest version that still meets the brief.
- First build step: seed data (including one order more than 48
  hours since contact) and a demo caption banner.
- Estimate build minutes for every feature and keep a running
  total. The In list must fit in 35 minutes of a 45-minute build.
- Anything over 35 minutes goes to Bonus (ordered by points per
  minute) or Out. Say so plainly when I try to add too much.
- Prefer the simplest option that demos well. Push back on
  anything that only matters in production.
 
How to ask:
- Use the AskUserQuestion tool for every question so I can click
  an answer. Up to 4 questions per round, 2-4 options each.
- Put your recommended option first with "(Recommended)" in its
  label, and give each option a one-line trade-off with rough
  build minutes.
- Edge cases are different: when you find one the brief does not
  spell out, ask it as an open question with NO recommendation.
  The decision has to be mine.
- If you cannot show buttons, number the questions and letter
  the options (A, B, C) instead.
 
What to cover, in order (only ask what earlier answers unblock):
- Mobile stack and how data is stored
- Data model: entities, fields, relationships
- Lanes: what moves a card, and who can move it
- Follow-up timer: what starts it, what resets it
- Technicians, shift handoff and the work log
- Apple escalation
- Screens and navigation on a phone
- Scope (In / Bonus / Out) and the build order
- How I will record a silent, captioned demo
 
When every branch is settled, or when I say "write the plan",
write PLAN.md with these sections: Problem; Stack &
persistence; Data model; Screens & user flows; Lane & timer
rules; Decisions & edge cases; Scope (In / Bonus / Out, with
minute estimates); Build order; Deviations (empty for now).

The build prompt (paste when you start building)
Leave Plan mode, then paste this so your AI sticks to your plan:
Build the app in PLAN.md, one feature at a time, in the exact
Build order it lists.
- Start with the seed data and the demo caption banner.
- After each feature, tell me it is done and how to check it in
  the simulator, then move to the next one.
- Do not start anything from the Bonus list until every In item
  (R1-R6) works.
- If something takes much longer than planned, suggest a smaller
  version instead of debugging forever.
- Whenever we change the plan, add a line to the Deviations
  section of PLAN.md saying what changed and why.
- When I say "time to record", stop building and help me get
  the app into a clean state for the 8-step demo.

Finished planning early?
Start building whenever your plan is ready. Before you do, consider asking your AI for five more grill questions about edge cases. Each hidden requirement you resolve in your plan is worth +2 bonus.

PLAN.md: required sections
	•	Problem. One paragraph, in your own words.
	•	Stack & persistence. Which mobile stack you chose, how data is stored, and why it fits 45 minutes.
	•	Data model. Entities, key fields, relationships. A diagram or a list is fine.
	•	Screens & user flows. What screens exist, and how a work order travels from intake to complete.
	•	Lane & timer rules. What moves a card between lanes? What resets the follow-up timer?
	•	Decisions & edge cases. Questions the grilling surfaced and how you answered them.
	•	Scope. In (Required) / Bonus I’ll attempt / Explicitly out.
	•	Build order. Your 45-minute plan, in order.
	•	Deviations. While you build, note anything you changed from the plan and why.
7. The demo script
Every video follows the same eight steps, so you know exactly what to show and grading is fair. Below is sample data you can use so you don’t lose time inventing customers. Any data is fine. This is a guide, not a requirement.
Suggested seed data
Who / what
Details
Technicians
Alex (Tech A) · Sam (Tech B) · Morgan (Apple-certified)
Demo customer
Jane Doe · (801) 555-0142 · jane.doe@example.com · MacBook Pro 14" · cracked screen · under warranty
Seed order (amber)
Priya Shah · HP Pavilion 15 · RAM upgrade to 16 GB · last contacted 30 hours ago
Seed order (red)
Tom Nguyen · Dell XPS 13 · Windows won’t boot · last contacted 3 days ago
The eight steps
Step
Show this
Tier
1
Create a work order for Jane Doe’s MacBook Pro 14" (cracked screen, under warranty).
Required
2
Show it on the board in the Ready lane.
Required
3
As Alex (Tech A), move it to In Progress and add a diagnostic log entry.
Required
4
As Sam (Tech B), open the order, read the last entry, and add another: the shift handoff.
Required (handoff view is bonus)
5
Escalate it to Morgan, the Apple-certified tech. If out of scope, show a caption saying so.
Bonus
6
Show the follow-up queue or colors, with at least one red order (> 48h since contact).
Required
7
Move Jane’s order to Contact Owner, record the contact (timer resets), then move it to Complete.
Required
8
Edit a field on any order, then delete an order.
Required

Broken step? Skip it with a caption (“Step 5: not built, see PLAN.md”) and keep going. Honest gaps are fine.
8. Recording a silent walkthrough
You’ll all be in the same room, so no voice. Your captions do the narrating. Pick one approach:
Option
How
Effort
A. Demo caption banner (recommended)
Ask your AI: “Add a demo-mode caption banner pinned to the top of the app. A Next button steps through captions for my 8 demo steps.” Then screen-record the simulator or your phone while you tap through.
≈ 2 min to build
B. Scripted UI test via Claude
Ask Claude: “Write a Maestro flow (or an XCUITest / Detox test) that performs my 8 demo steps with a pause of about 3 s per step.” Maestro can record the run itself (maestro record); otherwise record with xcrun simctl io booted recordVideo demo.mp4 (iOS) or adb shell screenrecord (Android). Pair it with the caption banner. You get a test and a video in one.
≈ 5–10 min
C. Loom + text overlay
Record the simulator or emulator window with Loom. Keep a large-font sticky note or text window beside it and update it as you go.
Lowest setup

	•	Loom is preferred. Submit the share link. Any recording that can be submitted to Learning Suite works: a Loom link, .mp4, .mov or .webm.
	•	Built-in recorders: iOS Simulator (File → Record Screen), Android Emulator (Extended controls → Record screen), the phone’s own screen recorder, QuickTime, or OBS.
	•	Target 3–5 minutes. Make the caption text large enough to read at 1080p.
9. What you submit (Learning Suite)
Everything is due by 9:00 AM. You can submit any time before then.
Submit
Notes
PLAN.md
Your plan, including the Deviations section you added while building.
Video walkthrough
Loom link preferred, or a video file. Silent, captioned, following the demo script.
GitHub link (optional)
Paste it in your submission comment. It isn’t graded, but it lets the instructor check your code if something in your video is unclear. Make the repo public or add the instructor as a collaborator.

That’s it. Your plan and your video tell the story. No grill-me transcript is required, and the GitHub link is optional.

10. Grading rubric
This exam is graded generously
The floor is 80. If you submit a PLAN.md and a video by 9:00, you get at least 80 / 100, even if your build is broken.
Full credit (100) = a solid plan + the Required features working + a captioned video. Bonus points (up to +15) reward the extra features you build and demo, the edge cases you resolve in your plan, shipping a build, and polish.

Plan & architecture: 35 points
Criterion
Pts
Full credit
Partial credit
Data model
10
Entities, fields and relationships are clear and support every Required feature (including log entries and last-contacted time).
Model exists but misses a Required feature or relationship.
Screens, flows & lane rules
10
A work order’s journey from intake to complete is described, including what moves it between lanes and what resets the timer.
Screens listed but rules are vague.
Scope decisions
10
Clear In / Bonus / Out lists with minute estimates and a build order that fits 45 minutes. Estimates aren’t graded for accuracy.
Scope listed but unrealistic or unordered.
Deviations
5
Changes made while building are noted with a reason, or the plan held.
Noted without reasons.
Working app: 45 points
Criterion
Pts
Full credit
R1  Create work order
8
All intake fields captured and saved.
R2  4-lane board
10
All four lanes visible with cards in the right lanes.
R3  Edit & move
8
Fields editable, cards move between lanes, changes persist across refresh.
R4  Delete
4
Delete or archive works.
R5  Technician log
8
Entries show technician + timestamp + note; two techs shown in the video.
R6  Follow-up timer
7
Green / amber / red shown; recording a contact resets the timer.
Video: 20 points
Criterion
Pts
Full credit
Follows the demo script
10
Steps shown in order. Skipped steps are captioned honestly.
Captions
5
Every step has a readable caption.
Length
5
5 minutes or less.
Bonus: up to +15
Bonus
Pts
How to earn it
Extra features (Tier 2 / Tier 3)
+2 each, max +6
Working and shown in your demo video.
Edge cases from your grilling
+2 each, max +6
Hidden requirements the brief doesn’t spell out, identified and resolved in PLAN.md → Decisions & edge cases.
Shipped
+3
An installable build others can run: TestFlight, an Expo share link, or an APK.
Delight
+3
Instructor’s discretion: polish, creativity, a clever demo, something that made us smile.

Maximum score: 115 / 100.
