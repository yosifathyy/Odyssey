-- Drop existing objects to prevent errors on re-run
DROP TRIGGER IF EXISTS update_leaderboard_entry_trigger ON public.trader_profiles;
DROP FUNCTION IF EXISTS public.handle_profile_update();
DROP FUNCTION IF EXISTS public.calculate_rank_score(integer, numeric, numeric, integer);

/*
# [Function] Calculate Rank Score
# Calculates a numeric score for leaderboard ranking based on weighted trader metrics. This function is defined first to resolve the dependency error from the previous migration.

## Query Description: This operation creates a reusable function for calculating a user's rank score. It is a safe, non-destructive operation.

## Metadata:
- Schema-Category: ["Safe"]
- Impact-Level: ["Low"]
- Requires-Backup: false
- Reversible: true

## Structure Details:
- Creates function: public.calculate_rank_score

## Security Implications:
- RLS Status: Not Applicable
- Policy Changes: No
- Auth Requirements: None

## Performance Impact:
- Indexes: None
- Triggers: None
- Estimated Impact: Negligible. This is a lightweight calculation function.
*/
CREATE OR REPLACE FUNCTION public.calculate_rank_score(
    p_current_level integer,
    p_total_profit numeric,
    p_win_rate numeric,
    p_total_trades integer
)
RETURNS numeric AS $$
DECLARE
    level_weight numeric := 500;
    profit_weight numeric := 0.1;
    win_rate_weight numeric := 10;
    trades_weight numeric := 1;
    score numeric;
BEGIN
    SET search_path = 'public';
    score := (p_current_level * level_weight) +
             (p_total_profit * profit_weight) +
             (p_win_rate * win_rate_weight) +
             (p_total_trades * trades_weight);
    RETURN score;
END;
$$ LANGUAGE plpgsql STABLE;

/*
# [Function] Handle Profile Update for Leaderboard
# This trigger function creates or updates a user's entry in the leaderboard table whenever their profile is updated. It now correctly uses the pre-defined calculate_rank_score function.

## Query Description: This operation creates the core trigger function for keeping the leaderboard synchronized with user profiles. It is a data-modification function but operates within the trigger context.

## Metadata:
- Schema-Category: ["Data"]
- Impact-Level: ["Medium"]
- Requires-Backup: false
- Reversible: true

## Structure Details:
- Creates function: public.handle_profile_update

## Security Implications:
- RLS Status: Not Applicable
- Policy Changes: No
- Auth Requirements: Runs with definer's rights to update leaderboard.

## Performance Impact:
- Indexes: None
- Triggers: This is a trigger function.
- Estimated Impact: Adds a small overhead to profile updates, but the logic is efficient.
*/
CREATE OR REPLACE FUNCTION public.handle_profile_update()
RETURNS TRIGGER AS $$
DECLARE
    achievements_count integer;
    calculated_score numeric;
BEGIN
    SET search_path = 'public';

    -- Get achievements count
    SELECT count(*)
    INTO achievements_count
    FROM public.user_achievements
    WHERE user_id = NEW.user_id;

    -- Calculate rank score by calling the dedicated function
    calculated_score := public.calculate_rank_score(
        NEW.current_level,
        NEW.total_profit,
        NEW.win_rate,
        NEW.total_trades
    );

    -- Insert or update the leaderboard entry using the calculated score
    INSERT INTO public.leaderboard_entries (
        user_id,
        trader_name,
        archetype_avatar,
        current_level,
        current_balance,
        total_profit,
        win_rate,
        total_trades,
        achievements_count,
        rank_score
    )
    VALUES (
        NEW.user_id,
        NEW.name,
        NEW.archetype_avatar,
        NEW.current_level,
        NEW.current_balance,
        NEW.total_profit,
        NEW.win_rate,
        NEW.total_trades,
        COALESCE(achievements_count, 0),
        calculated_score
    )
    ON CONFLICT (user_id)
    DO UPDATE SET
        trader_name = EXCLUDED.trader_name,
        archetype_avatar = EXCLUDED.archetype_avatar,
        current_level = EXCLUDED.current_level,
        current_balance = EXCLUDED.current_balance,
        total_profit = EXCLUDED.total_profit,
        win_rate = EXCLUDED.win_rate,
        total_trades = EXCLUDED.total_trades,
        achievements_count = EXCLUDED.achievements_count,
        rank_score = EXCLUDED.rank_score,
        updated_at = now();

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


/*
# [Trigger] Update Leaderboard on Profile Change
# Attaches the handle_profile_update function to the trader_profiles table. It fires after any insert or update.

## Query Description: This operation creates the trigger that automates leaderboard updates.

## Metadata:
- Schema-Category: ["Structural"]
- Impact-Level: ["Medium"]
- Requires-Backup: false
- Reversible: true

## Structure Details:
- Creates trigger: update_leaderboard_entry_trigger on public.trader_profiles

## Security Implications:
- RLS Status: Not Applicable
- Policy Changes: No
- Auth Requirements: None

## Performance Impact:
- Indexes: None
- Triggers: Creates a trigger.
- Estimated Impact: See handle_profile_update function.
*/
CREATE TRIGGER update_leaderboard_entry_trigger
AFTER INSERT OR UPDATE ON public.trader_profiles
FOR EACH ROW EXECUTE FUNCTION public.handle_profile_update();

/*
# [Security Fix] Enable Row Level Security
# Enables RLS on all user-facing tables to enforce data access policies and resolve critical security advisories.

## Query Description: This is a critical security operation. It enables Row Level Security for all tables containing user data. Without corresponding policies, this will make data inaccessible. Existing policies will become active.

## Metadata:
- Schema-Category: ["Dangerous"]
- Impact-Level: ["High"]
- Requires-Backup: true
- Reversible: true

## Structure Details:
- Affects tables: trader_profiles, trading_levels, trades, user_achievements, leaderboard_entries

## Security Implications:
- RLS Status: Enabled
- Policy Changes: No (enables existing policies)
- Auth Requirements: Superuser/owner privileges required.

## Performance Impact:
- Indexes: None
- Triggers: None
- Estimated Impact: Adds a minor overhead to queries on these tables as policies are checked.
*/
ALTER TABLE public.trader_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trading_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trades ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_achievements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.leaderboard_entries ENABLE ROW LEVEL SECURITY;
