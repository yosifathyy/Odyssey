/*
# [Function Correction] Fix create_trader_profile_and_levels
[This migration corrects the parameters for the `create_trader_profile_and_levels` function to match the frontend application's remote procedure call (RPC). This resolves the "function not found" error during new user onboarding.]

## Query Description: [This operation replaces an existing database function. It is a safe, non-destructive change that only affects the logic for creating new user profiles. No existing user data will be altered.]

## Metadata:
- Schema-Category: ["Structural"]
- Impact-Level: ["Low"]
- Requires-Backup: [false]
- Reversible: [true]

## Structure Details:
- Function: `public.create_trader_profile_and_levels` (redefined)

## Security Implications:
- RLS Status: [Unaffected]
- Policy Changes: [No]
- Auth Requirements: [User must be authenticated to call this]

## Performance Impact:
- Indexes: [Unaffected]
- Triggers: [Unaffected]
- Estimated Impact: [None]
*/
CREATE OR REPLACE FUNCTION public.create_trader_profile_and_levels(
    p_user_id uuid,
    p_name text,
    p_archetype_id text,
    p_archetype_name text,
    p_archetype_avatar text,
    p_archetype_color text,
    p_starting_balance numeric,
    p_target_balance numeric
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    level_multiplier double precision;
    level_target_balance numeric;
    previous_balance numeric;
    required_profit numeric;
    max_risk numeric;
BEGIN
    -- Insert the new trader profile
    INSERT INTO public.trader_profiles (
        user_id, name, archetype_id, archetype_name, archetype_avatar, archetype_color, 
        starting_balance, target_balance, current_balance
    )
    VALUES (
        p_user_id, p_name, p_archetype_id, p_archetype_name, p_archetype_avatar, p_archetype_color,
        p_starting_balance, p_target_balance, p_starting_balance
    );

    -- Delete any existing levels for this user to ensure a clean slate
    DELETE FROM public.trading_levels WHERE user_id = p_user_id;

    -- Calculate the multiplier for 30 levels
    level_multiplier := power(p_target_balance / p_starting_balance, 1.0/30.0);

    -- Generate and insert the 30 trading levels
    FOR i IN 1..30 LOOP
        previous_balance := CASE 
            WHEN i = 1 THEN p_starting_balance 
            ELSE p_starting_balance * power(level_multiplier, i - 1) 
        END;

        level_target_balance := p_starting_balance * power(level_multiplier, i);
        required_profit := level_target_balance - previous_balance;
        max_risk := previous_balance * 0.23;

        INSERT INTO public.trading_levels (
            user_id, level_number, target_balance, required_profit, max_risk, is_unlocked
        )
        VALUES (
            p_user_id, i, level_target_balance, required_profit, max_risk, (i = 1)
        );
    END LOOP;

    -- Also update the leaderboard entry
    PERFORM public.update_leaderboard_entry(p_user_id);
END;
$$;
