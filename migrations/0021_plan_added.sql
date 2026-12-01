-- Marks a plan member an officer added by trainer ID (D030, D046), so Redo
-- projection and Match chrono keep them instead of dropping everyone who is not
-- in chrono's data. Additive.
--
-- Backfill: entries added before this column existed are the hand-made ones
-- with no baseline club (the add sets projected_circle_id NULL and moved_by)
-- for someone chrono has never had on one of our rosters.

ALTER TABLE roster_plan_entries ADD COLUMN added INTEGER NOT NULL DEFAULT 0;

UPDATE roster_plan_entries
   SET added = 1
 WHERE source = 'manual'
   AND projected_circle_id IS NULL
   AND moved_by IS NOT NULL
   AND friend_viewer_id NOT IN (SELECT friend_viewer_id FROM club_roster);
