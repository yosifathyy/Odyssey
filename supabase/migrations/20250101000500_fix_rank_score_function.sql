/*
# [CRITICAL FIX] Correct Rank Score Function Definition
This script fixes the "function does not exist" error by correctly defining the `calculate_rank_score` function and its associated triggers. It also re-applies security best practices.

## Query Description:
This operation will drop and recreate several database functions and triggers related to the leaderboard. It is designed to be safe and non-destructive to your data, but it modifies the underlying database logic. It resolves a critical bug preventing migrations from completing.

## Metadata:
- Schema-Category: "Structural"
- Impact-Level: "Medium"
- Requires-Backup: false
- Reversible: true

## Structure Details:
- Drops and recreates `calculate_rank_score(leaderboard_entries)` function.
- Drops and recreates `update_rank_score()` trigger function.
- Drops and recreates `update_rank_score_trigger` on `leaderboard_entries`.
- Hardens search paths for all trigger functions.
*/

-- Step 1: Drop existing objects to ensure a clean state
DROP TRIGGER IF EXISTS update_rank_score_trigger ON public.leaderboard_entries;
DROP FUNCTION IF EXISTS public.update_rank_score();
DROP FUNCTION IF EXISTS public.calculate_rank_score(public.leaderboard_entries);
DROP FUNCTION IF EXISTS public.handle_new_user();
DROP FUNCTION IF EXISTS public.update_leaderboard_entry();


-- Step 2: Recreate the calculate_rank_score function with the CORRECT signature
CREATE OR REPLACE FUNCTION public.calculate_rank_score(entry public.leaderboard_entries)
RETURNS double precision
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    level_weight float := 100;
    profit_weight float := 0.1;
    win_rate_weight float := 50;
    trades_weight float := 1;
    achievements_weight float := 25;
    score float;
BEGIN
    score := (entry.current_level * level_weight) +
             (entry.total_profit * profit_weight) +
             (entry.win_rate * win_rate_weight) +
             (entry.total_trades * trades_weight) +
             (entry.achievements_count * achievements_weight);
    RETURN score;
END;
$$;

-- Step 3: Recreate the trigger function that uses the above function
CREATE OR REPLACE FUNCTION public.update_rank_score()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    NEW.rank_score := public.calculate_rank_score(NEW);
    RETURN NEW;
END;
$$;

-- Step 4: Recreate the trigger on the leaderboard_entries table
CREATE TRIGGER update_rank_score_trigger
BEFORE INSERT OR UPDATE ON public.leaderboard_entries
FOR EACH ROW
EXECUTE FUNCTION public.update_rank_score();


-- Step 5: Re-harden other existing functions for security
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  -- This function is a placeholder for the trigger on auth.users
  -- The actual trigger should be created in the Supabase dashboard SQL editor:
  -- create trigger on_auth_user_created
  --  after insert on auth.users
  --  for each row execute procedure public.handle_new_user();
  INSERT INTO public.trader_profiles (user_id, name)
  VALUES (NEW.id, NEW.email);
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.update_leaderboard_entry()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF (TG_OP = 'INSERT') THEN
        INSERT INTO public.leaderboard_entries (
            user_id, trader_name, archetype_avatar, current_level, current_balance,
            total_profit, win_rate, total_trades, achievements_count
        )
        VALUES (
            NEW.user_id, NEW.name, NEW.archetype_avatar, NEW.current_level, NEW.current_balance,
            NEW.total_profit, NEW.win_rate, NEW.total_trades, NEW.achievements_unlocked
        );
    ELSIF (TG_OP = 'UPDATE') THEN
        UPDATE public.leaderboard_entries
        SET
            trader_name = NEW.name,
            archetype_avatar = NEW.archetype_avatar,
            current_level = NEW.current_level,
            current_balance = NEW.current_balance,
            total_profit = NEW.total_profit,
            win_rate = NEW.win_rate,
            total_trades = NEW.total_trades,
            achievements_count = NEW.achievements_unlocked,
            updated_at = now()
        WHERE user_id = NEW.user_id;
    END IF;
    RETURN NEW;
END;
$$;

-- Grant usage on functions to authenticated role
GRANT EXECUTE ON FUNCTION public.calculate_rank_score(public.leaderboard_entries) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_rank_score() TO authenticated;
GRANT EXECUTE ON FUNCTION public.handle_new_user() TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_leaderboard_entry() TO authenticated;
