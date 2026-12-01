-- An officer's lock on a plan member in Unplaced or Leaving (D045): "keep them
-- here when the plan is sorted again". Fill clubs leaves them out of the deal,
-- and Redo projection / Match chrono carry them into the rebuilt plan where
-- they were. Only ever 1 while circle_id is NULL; moving the member clears it.
-- Per plan, unlike a club lock (member_pins, D021). Additive.

ALTER TABLE roster_plan_entries ADD COLUMN held INTEGER NOT NULL DEFAULT 0;
