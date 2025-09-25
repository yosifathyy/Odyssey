/*
          # [Fix Function Volatility and Dependencies]
          This migration script corrects the volatility settings for all custom database functions, resolving the "SET is not allowed in a non-volatile function" error. It safely drops and recreates functions and their dependent triggers to ensure the database schema is stable and secure.

          ## Query Description: [This operation will redefine the core business logic functions of the application. It fixes critical errors preventing user profile creation and progress tracking. No data will be lost, but this is a structural change to the database's behavior.]
          
          ## Metadata:
          - Schema-Category: ["Structural"]
          - Impact-Level: ["Medium"]
          - Requires-Backup: [false]
          - Reversible: [false]
          
          ## Structure Details:
          - Drops and recreates functions: handle_new_user, create_trader_profile_and_levels, add_trade_and_update_progress, reset_user_progress, calculate_rank_score, update_leaderboard_entry.
          - Drops and recreates triggers: on_auth_user_created, on_profile_update_leaderboard.
          
          ## Security Implications:
          - RLS Status: [Unaffected]
          - Policy Changes: [No]
          - Auth Requirements: [service_role]
          
          ## Performance Impact:
          - Indexes: [Unaffected]
          - Triggers: [Recreated]
          - Estimated Impact: [Brief downtime during migration, then normal operation.]
          */

-- Step 1: Drop dependent triggers first to avoid dependency errors.
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP TRIGGER IF EXISTS on_profile_update_leaderboard ON public.trader_profiles;

-- Step 2: Drop all custom functions.
DROP FUNCTION IF EXISTS public.handle_new_user();
DROP FUNCTION IF EXISTS public.create_trader_profile_and_levels(uuid, text, text, text, text, text, numeric, numeric);
DROP FUNCTION IF EXISTS public.add_trade_and_update_progress(uuid, public.trade_type, numeric, numeric, numeric, numeric, integer, text, jsonb);
DROP FUNCTION IF EXISTS public.reset_user_progress(uuid);
DROP FUNCTION IF EXISTS public.update_leaderboard_entry();
DROP FUNCTION IF EXISTS public.calculate_rank_score(public.leaderboard_entries);


-- Step 3: Recreate the handle_new_user function and its trigger.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.trader_profiles (user_id, name)
  VALUES (new.id, new.email);
  RETURN new;
END;
$$ LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = 'public';

CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();


-- Step 4: Recreate the create_trader_profile_and_levels function.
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
RETURNS void AS $$
DECLARE
    level_multiplier double precision;
    level_target_balance numeric;
    previous_balance numeric;
    required_profit numeric;
    max_risk numeric;
BEGIN
    -- Update the trader profile
    UPDATE public.trader_profiles
    SET
        name = p_name,
        archetype_id = p_archetype_id,
        archetype_name = p_archetype_name,
        archetype_avatar = p_archetype_avatar,
        archetype_color = p_archetype_color,
        starting_balance = p_starting_balance,
        target_balance = p_target_balance,
        current_balance = p_starting_balance,
        current_level = 1
    WHERE user_id = p_user_id;

    -- Delete existing levels for this user to ensure a clean slate
    DELETE FROM public.trading_levels WHERE user_id = p_user_id;

    -- Calculate the multiplier for 30 levels
    level_multiplier := power(p_target_balance / p_starting_balance, 1.0/30.0);

    -- Generate and insert the 30 trading levels
    FOR i IN 1..30 LOOP
        level_target_balance := p_starting_balance * power(level_multiplier, i);
        previous_balance := p_starting_balance * power(level_multiplier, i - 1);
        required_profit := level_target_balance - previous_balance;
        max_risk := previous_balance * 0.23;

        INSERT INTO public.trading_levels (user_id, level_number, target_balance, required_profit, max_risk, is_unlocked, is_completed)
        VALUES (p_user_id, i, level_target_balance, required_profit, max_risk, (i = 1), false);
    END LOOP;
END;
$$ LANGUAGE plpgsql VOLATILE SET search_path = 'public';


-- Step 5: Recreate the add_trade_and_update_progress function.
CREATE OR REPLACE FUNCTION public.add_trade_and_update_progress(
    p_user_id uuid,
    p_trade_type public.trade_type,
    p_profit_loss numeric,
    p_risk_amount numeric,
    p_balance_before numeric,
    p_balance_after numeric,
    p_level_number integer,
    p_narrative text,
    p_achievements_to_check jsonb
)
RETURNS void AS $$
DECLARE
    profile public.trader_profiles;
    current_level_data public.trading_levels;
    newly_unlocked_achievements jsonb := '[]'::jsonb;
    achievement record;
    user_achievement_count integer;
BEGIN
    -- Insert the new trade
    INSERT INTO public.trades (user_id, trade_type, profit_loss, risk_amount, balance_before, balance_after, level_number, narrative)
    VALUES (p_user_id, p_trade_type, p_profit_loss, p_risk_amount, p_balance_before, p_balance_after, p_level_number, p_narrative);

    -- Get the current profile state
    SELECT * INTO profile FROM public.trader_profiles WHERE user_id = p_user_id;

    -- Update profile stats
    profile.total_trades := profile.total_trades + 1;
    profile.current_balance := p_balance_after;
    profile.total_profit := profile.total_profit + p_profit_loss;

    IF p_trade_type = 'win' THEN
        profile.winning_trades := profile.winning_trades + 1;
        profile.consecutive_wins := profile.consecutive_wins + 1;
        IF profile.consecutive_wins > profile.max_consecutive_wins THEN
            profile.max_consecutive_wins := profile.consecutive_wins;
        END IF;
    ELSE
        profile.consecutive_wins := 0;
    END IF;

    profile.win_rate := (profile.winning_trades::numeric / profile.total_trades::numeric) * 100;

    -- Check for level completion
    SELECT * INTO current_level_data FROM public.trading_levels WHERE user_id = p_user_id AND level_number = profile.current_level;
    IF profile.current_balance >= current_level_data.target_balance THEN
        -- Mark current level as completed
        UPDATE public.trading_levels SET is_completed = true, completed_at = now() WHERE id = current_level_data.id;
        
        -- Unlock next level
        IF profile.current_level < 30 THEN
            profile.current_level := profile.current_level + 1;
            UPDATE public.trading_levels SET is_unlocked = true WHERE user_id = p_user_id AND level_number = profile.current_level;
        END IF;
    END IF;

    -- Check for achievements
    FOR achievement IN SELECT * FROM jsonb_to_recordset(p_achievements_to_check) AS x(id text, name text, description text, icon text, rarity public.rarity)
    LOOP
        -- Check if user already has this achievement
        SELECT count(*) INTO user_achievement_count FROM public.user_achievements WHERE user_id = p_user_id AND achievement_id = achievement.id;

        IF user_achievement_count = 0 THEN
            -- Logic for each achievement
            IF achievement.id = 'first-trade' AND profile.total_trades = 1 THEN
                INSERT INTO public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
                VALUES (p_user_id, achievement.id, achievement.name, achievement.description, achievement.icon, achievement.rarity);
            ELSIF achievement.id = 'first-level' AND (SELECT count(*) FROM public.trading_levels WHERE user_id = p_user_id AND is_completed = true) = 1 THEN
                 INSERT INTO public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
                VALUES (p_user_id, achievement.id, achievement.name, achievement.description, achievement.icon, achievement.rarity);
            ELSIF achievement.id = 'win-streak-5' AND profile.consecutive_wins >= 5 THEN
                 INSERT INTO public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
                VALUES (p_user_id, achievement.id, achievement.name, achievement.description, achievement.icon, achievement.rarity);
            -- Add other achievement checks here...
            END IF;
        END IF;
    END LOOP;
    
    profile.achievements_unlocked := (SELECT count(*) FROM public.user_achievements WHERE user_id = p_user_id);

    -- Save all updates to the profile
    UPDATE public.trader_profiles SET
        current_balance = profile.current_balance,
        total_trades = profile.total_trades,
        winning_trades = profile.winning_trades,
        win_rate = profile.win_rate,
        consecutive_wins = profile.consecutive_wins,
        max_consecutive_wins = profile.max_consecutive_wins,
        total_profit = profile.total_profit,
        current_level = profile.current_level,
        achievements_unlocked = profile.achievements_unlocked,
        updated_at = now()
    WHERE user_id = p_user_id;

END;
$$ LANGUAGE plpgsql VOLATILE SET search_path = 'public';


-- Step 6: Recreate the reset_user_progress function.
CREATE OR REPLACE FUNCTION public.reset_user_progress(p_user_id uuid)
RETURNS void AS $$
DECLARE
    profile public.trader_profiles;
BEGIN
    SELECT * INTO profile FROM public.trader_profiles WHERE user_id = p_user_id;

    -- Reset profile stats
    UPDATE public.trader_profiles
    SET
        current_level = 1,
        current_balance = starting_balance,
        total_trades = 0,
        winning_trades = 0,
        win_rate = 0,
        consecutive_wins = 0,
        max_consecutive_wins = 0,
        total_profit = 0,
        achievements_unlocked = 0,
        updated_at = now()
    WHERE user_id = p_user_id;

    -- Delete trades and achievements
    DELETE FROM public.trades WHERE user_id = p_user_id;
    DELETE FROM public.user_achievements WHERE user_id = p_user_id;

    -- Re-generate levels
    PERFORM public.create_trader_profile_and_levels(
        p_user_id,
        profile.name,
        profile.archetype_id,
        profile.archetype_name,
        profile.archetype_avatar,
        profile.archetype_color,
        profile.starting_balance,
        profile.target_balance
    );
END;
$$ LANGUAGE plpgsql VOLATILE SET search_path = 'public';


-- Step 7: Recreate leaderboard functions and trigger.
CREATE OR REPLACE FUNCTION public.calculate_rank_score(entry public.leaderboard_entries)
RETURNS numeric AS $$
BEGIN
  RETURN (
    (entry.current_level * 1000) +
    (entry.total_profit * 0.5) +
    (entry.win_rate * 10) +
    (entry.achievements_count * 50)
  );
END;
$$ LANGUAGE plpgsql STABLE SET search_path = 'public';

CREATE OR REPLACE FUNCTION public.update_leaderboard_entry()
RETURNS TRIGGER AS $$
DECLARE
    entry public.leaderboard_entries;
BEGIN
    INSERT INTO public.leaderboard_entries (
        user_id,
        trader_name,
        archetype_avatar,
        current_level,
        current_balance,
        total_profit,
        win_rate,
        total_trades,
        achievements_count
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
        NEW.achievements_unlocked
    )
    ON CONFLICT (user_id) DO UPDATE SET
        trader_name = EXCLUDED.trader_name,
        archetype_avatar = EXCLUDED.archetype_avatar,
        current_level = EXCLUDED.current_level,
        current_balance = EXCLUDED.current_balance,
        total_profit = EXCLUDED.total_profit,
        win_rate = EXCLUDED.win_rate,
        total_trades = EXCLUDED.total_trades,
        achievements_count = EXCLUDED.achievements_count,
        updated_at = now();

    -- Recalculate rank score
    SELECT * INTO entry FROM public.leaderboard_entries WHERE user_id = NEW.user_id;
    UPDATE public.leaderboard_entries 
    SET rank_score = public.calculate_rank_score(entry) 
    WHERE user_id = NEW.user_id;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql VOLATILE SET search_path = 'public';

CREATE TRIGGER on_profile_update_leaderboard
AFTER UPDATE ON public.trader_profiles
FOR EACH ROW
WHEN (OLD.current_level IS DISTINCT FROM NEW.current_level OR OLD.total_profit IS DISTINCT FROM NEW.total_profit)
EXECUTE FUNCTION public.update_leaderboard_entry();
