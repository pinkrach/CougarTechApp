# Cougar Tech Repair

The BYU Cougar Tech repair desk takes in customers' computers, fixes them, and hands them back. This app replaces its paper work orders and pin board.

## Language

**Work Order**:
One repair job for one customer's device, from intake until the device goes back. It replaces the paper form.
_Avoid_: ticket, job, form, card (a card is just how a Work Order looks on the Board)

**Device Type**:
The kind of device a Work Order is for: exactly one of Phone, Tablet, Laptop or Earbuds. It is chosen at intake.
_Avoid_: category, AirPods (AirPods are one brand of Earbuds)

**Board**:
The view of every Work Order that isn't Archived, each one showing its Lane. It can be narrowed to one or more Lanes.
_Avoid_: pin board, kanban

**Lane**:
Where a Work Order stands. There are exactly four: **Ready**, **In Progress**, **Contact Owner**, **Complete**. Any Lane can move to any other Lane.
**Complete** means the device has been handed back to the customer. A repaired device waiting for pickup is still in **Contact Owner**. Complete orders are history: they show only on their own tab, not in All.
_Avoid_: status, column, stage

**Technician**:
A person who works the repair desk. They create their own account in the app and sign in with it: Jordan (Front desk), Alex and Sam (Technicians), Morgan (Apple-certified). Every Log Entry and lane move is stamped with the signed-in Technician.
_Avoid_: tech, user, employee, acting technician

**Role**:
What a Technician does at the desk: **Front desk**, **Technician** or **Apple-certified**. A label only: it doesn't lock any action.
_Avoid_: permission, access level

**On Shift**:
A Technician who has started their shift and hasn't ended it. Signing in does not put you On Shift; starting a shift does.
_Avoid_: online, active, logged in

**Assigned Technician**:
The Technician a Work Order is assigned to right now: the name on the label stuck to the computer. A Work Order has at most one. Shown as "Assigned to" in the app.
_Avoid_: owner (in this shop "owner" means the customer, as in the Contact Owner Lane), assignee, worker

**Queue**:
The open Work Orders (anything not Complete) with no Assigned Technician. Any Technician can **Claim** one, which assigns it to them.
_Avoid_: backlog, pool, unassigned list

**Hand-off**:
What happens to a Technician's assigned open Work Orders when they end their shift. Each one is handed to another On Shift Technician, released to the Queue, or kept.
_Avoid_: transfer, reassignment

**Escalated**:
A Work Order flagged for the Apple-certified Technician (Morgan). Escalated Work Orders make up Morgan's Apple queue. Escalating changes nothing else: Lane and Assigned Technician stay as they were.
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
