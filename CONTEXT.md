# Cougar Tech Repair

The BYU Cougar Tech repair desk takes in customers' computers, fixes them, and hands them back. This app replaces its paper work orders and pin board.

## Language

**Work Order**:
One repair job for one customer's device, from intake until the device goes back. It replaces the paper form.
_Avoid_: ticket, job, form, card (a card is just how a Work Order looks on the Board)

**Board**:
The view of every Work Order that isn't Archived, each one showing its Lane. It can be narrowed to one or more Lanes.
_Avoid_: pin board, kanban

**Lane**:
Where a Work Order stands. There are exactly four: **Ready**, **In Progress**, **Contact Owner**, **Complete**. Any Lane can move to any other Lane.
_Avoid_: status, column, stage

**Technician**:
A person who works the repair desk (for example Alex, Sam, or Morgan, the Apple-certified one).
_Avoid_: tech, user, employee

**Acting Technician**:
The Technician currently using the app. Selected from a list, not by logging in. New Log Entries default to this person but can be changed to another Technician.
_Avoid_: current user, logged-in user

**Assigned Technician**:
The Technician who currently owns a Work Order: the name on the label stuck to the computer. Optional. It isn't the same as the Acting Technician.
_Avoid_: owner, worker

**Escalated**:
A Work Order flagged for the Apple-certified Technician (Morgan). Escalating changes nothing else: Lane and Assigned Technician stay as they were.
_Avoid_: Apple job, transferred

**Log Entry**:
A timestamped note on a Work Order that says who wrote it. Together the Log Entries are how the next Technician learns where the last one left off.
_Avoid_: comment, note (a note is the text inside a Log Entry)

**Contact**:
A recorded moment when a Technician reached the customer about their Work Order. Intake counts as the first Contact.
_Avoid_: call, follow-up (a follow-up is the job of making a Contact)

**Follow-up Timer**:
The time since a Work Order's last Contact, shown as a color: green under 24 hours, amber from 24 to 48 hours, red over 48 hours. It stops for Work Orders in the Complete Lane.
_Avoid_: SLA, age

**Archived**:
A Work Order taken off the Board because it was created by mistake. It is kept, not destroyed. This is what "delete" means in this app.
_Avoid_: deleted, removed
