-- December 2026 Supabase Security Advisor review for Pyr.
-- Run as the schema owner. Object signatures match the reported objects.
-- The transaction also makes a missing object or signature mismatch fail safely.
--
-- Browser contracts retained
-- * ew_quest_board supplies display names and quest totals to the quest board
--   and profile. race_the_lab_names supplies completed race cells' nicknames.
-- * claude/quest-celebrations (7b3f058d5) defines ew_player_quests as a
--   lifetime achievement count and calls ew_player_extras from WeeklyRecapPanel.
--   Move the recap behind verified player identity before removing browser EXECUTE.
-- * ChatPanel uses pyr_report_stats for the pinned community counts from
--   September 28, 2026. Its SQL body is absent from this branch. Verify the
--   returned fields and narrow the public reporting period before changing grants.
-- * claude/signal-controller (87c5df0f8) calls signal_board, signal_name,
--   signal_run_begin and signal_run_finish for its account-free game.
-- * leaderboard_board and user_edit_counts read leaderboard_cache with invoker
--   rights. Their browser callers require the cache's SELECT grant.
-- * RLS policies are outside this migration. In particular site_texts blocks
--   a direct client read; its intended read route is ewCommunityData.
-- * If supabase-quest-celebrations.sql from 7b3f058d5 is installed later,
--   carry this search_path into its replacement of ew_community_milestone_at.

-- Apply the permission changes and search paths together.
BEGIN;

-- Apply the caller's base-table privileges and RLS to the existing view.
ALTER VIEW public.proofreading_tests_public SET (security_invoker = true);

-- Blog publishing fires an installed table trigger. Remove default and explicit browser EXECUTE.
REVOKE EXECUTE ON FUNCTION public.ew_announce_blog_post() FROM PUBLIC, anon, authenticated;

-- Retain backend EXECUTE independently of PostgreSQL's default PUBLIC grant.
GRANT EXECUTE ON FUNCTION public.ew_announce_blog_post() TO service_role;

-- Creating a user fires the installed birthday trigger. Browser roles need no direct EXECUTE.
REVOKE EXECUTE ON FUNCTION public.ew_note_birthday() FROM PUBLIC, anon, authenticated;

-- Retain the backend privilege if its previous access came through PUBLIC.
GRANT EXECUTE ON FUNCTION public.ew_note_birthday() TO service_role;

-- Resolve the weekly podium's tables and ranking helper in the application schema.
ALTER FUNCTION public.snapshot_weekly_winners(date, text) SET search_path = public, pg_temp;

-- Resolve the practice table and its row type consistently when taking a claim.
ALTER FUNCTION public.claim_practice_example(uuid, text, integer) SET search_path = public, pg_temp;

-- Resolve the same practice table when releasing a claim.
ALTER FUNCTION public.release_practice_example(uuid, uuid, boolean, text, text, text) SET search_path = public, pg_temp;

-- Make the presence trigger independent of the session writing a heartbeat.
ALTER FUNCTION public.chat_presence_stamp_join() SET search_path = public, pg_temp;

-- Keep dataset normalization independent of the calling session.
ALTER FUNCTION public.ew_dataset_key(text) SET search_path = public, pg_temp;

-- Bind weekly ranking queries to the application's scoring relations.
ALTER FUNCTION public.ew_weekly_ranking(date, text, integer) SET search_path = public, pg_temp;

-- Use a fixed path when projecting the safe fields of a proofreading test.
ALTER FUNCTION public.proofreading_test_public(public.proofreading_tests) SET search_path = public, pg_temp;

-- Resolve the date formatting used for a player's join anniversary consistently.
ALTER FUNCTION public.ew_birthday_of(timestamptz) SET search_path = public, pg_temp;

-- Build a blog permalink independently of the session publishing the post.
ALTER FUNCTION public.ew_blog_link(text) SET search_path = public, pg_temp;

-- Pin name resolution for the helper that matches a post to its existing announcement.
ALTER FUNCTION public.ew_blog_note_is(text, text) SET search_path = public, pg_temp;

-- Pin name resolution while formatting the post's announcement.
ALTER FUNCTION public.ew_blog_note_text(text, text, text) SET search_path = public, pg_temp;

-- Make the release-note classification used by the publish trigger session-independent.
ALTER FUNCTION public.ew_is_release_notes(text) SET search_path = public, pg_temp;

-- Make community milestone calculation independent of the calling session.
ALTER FUNCTION public.ew_community_milestone_at(text, integer) SET search_path = public, pg_temp;

-- Publish the reviewed catalog changes together.
COMMIT;
