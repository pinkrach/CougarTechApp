# Decision log (raw notes for PLAN.md)

Running build-minute total is at the bottom.

| # | Decision | Minutes |
|---|----------|---------|
| 1 | Stack: SwiftUI + Supabase (user chose it over the recommended SwiftData; familiar from Harmony) | 12 |
| 2 | Who's acting: an "Acting as" picker in the toolbar. Each log entry's technician is a dropdown that defaults to the Acting Technician but can be changed (for recording work on someone else's behalf) | 5 |
| 3 | Lane moves: free, any lane to any lane | 3 |
| 4 | Delete = archive (an isArchived flag hides it from the Board) | 3 |

| 5 | Supabase: 2 tables, work_orders + log_entries (FK work_order_id). Technicians are a hard-coded enum (Alex, Sam, Morgan). RLS off or allow-all for the anon key | 5 |
| 6 | A lane move auto-writes a Log Entry ("Moved to X") stamped with the selected technician | 3 |
| 7 | Intake counts as contact: last_contacted_at = created_at | 1 |
| 8 | EDGE: the timer stops at Complete (no color, not counted as overdue) | 0 |

| 9 | Keep Supabase despite the budget warning: user has done it before (Harmony) and planning is early. Risk accepted | 0 |
| 10 | Board: home screen is one stream of all Work Orders, with multi-select Lane filter chips (e.g. Complete, or Complete + Ready) and a sort control | 8 |
| 11 | "Record contact" button: sets last_contacted_at = now and auto-logs "Contacted customer" by the selected tech | 3 |
| 12 | EDGE: moving into Contact Owner does NOT reset the timer. Only a recorded Contact does | 0 |

| 10b | CHANGED #10: the Board is swipeable paging tabs: All (the running stream), Ready, In Progress, Contact Owner, Complete. A tab strip at the top plus left/right arrow hints show that you can swipe. Replaces the filter chips (+3 min over #10) | +3 |
| 13 | Sorts: Lane, Most overdue, Newest, Customer name (apply inside every tab). "Most overdue" is the claim for the Tier 2 follow-up queue | 4 |
| 14 | Intake form = the brief's fields exactly: customer name, phone, email, make, model, problem (multi-line), warranty toggle. New orders start in Ready | 6 |
| 15 | EDGE: Save is blocked until a phone OR an email is entered | 1 |

| 16 | Filter chips dropped. The tabs replace them | 0 |
| 17 | Detail screen: a "Last left off" card (latest Log Entry) pinned on top, then the lane picker, Record contact, the full log and Add entry. Tier 2 handoff view | 4 |
| 18 | Edit reuses the intake form, pre-filled | 2 |
| 19 | Scope: user keeps everything In despite the ~70-min estimate. Relies on Claude Code speed and the 80-point floor. Risk accepted | 0 |
| — | Still to count: R6 timer colors (3), seed data + caption banner (4) | 7 |

| 20 | BONUS: Apple escalation = a needs_apple_tech flag (toggle on detail), an Apple badge on cards, and an extra "Apple" swipe tab | 4 |
| 21 | BONUS: Assigned technician = optional assigned_to, set from a dropdown on detail, shown on the card | 3 |
| 22 | EDGE: escalating changes only the flag. Lane and assigned tech stay the same; Morgan picks it up manually | 0 |
| 23 | Demo: record the screen and add captions in Google Vids. No in-app caption banner (saves ~2 min off the seed step) | -2 |

| 24 | Build order, data-first: 1 Supabase tables + seed → 2 Board tabs + cards + colors → 3 Intake (R1) → 4 Detail: lane picker, archive, edit (R3, R4) → 5 Log + Last-left-off + Record contact (R5, R6) → 6 Sorts + swipe arrows → Bonus: Apple tab, Assigned tech | 0 |
| 25 | Seed = the brief's sample data: techs Alex/Sam/Morgan. Priya Shah HP Pavilion 15 (30h, amber) and Tom Nguyen Dell XPS 13 (3 days, red), both In Progress with one log entry each. Jane is created live in the demo | 3 |

**Running total: ~71 min In, ~7 min Bonus** (budget 35; user accepted the risk)
