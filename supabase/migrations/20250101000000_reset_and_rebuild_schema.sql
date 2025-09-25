/*
          # [CRITICAL] Full Database Reset and Rebuild
          This script will completely wipe all existing Trader's Odyssey data and rebuild the schema from scratch.

          ## Query Description: [This operation is DESTRUCTIVE and will delete all profiles, trades, and progress. This is being done to fix a persistent error state. There is no way to reverse this action. BACKUP YOUR DATA if you have any information you wish to save.]
          
          ## Metadata:
          - Schema-Category: "Dangerous"
          - Impact-Level: "High"
          - Requires-Backup: true
          - Reversible: false
          
          ## Structure Details:
          - DROPS all existing tables: trader_profiles, trading_levels, trades, user_achievements, leaderboard_entries
          - DROPS all existing functions and triggers.
          - RECREATES a simplified, stable schema for user progress.
          
          ## Security Implications:
          - RLS Status: RLS policies will be re-applied to the new tables.
          - Policy Changes: Yes
          - Auth Requirements: None
          
          ## Performance Impact:
          - Indexes: All indexes will be rebuilt.
          - Triggers: Triggers will be recreated.
          - Estimated Impact: High initial impact during migration, followed by stable performance.
          */

-- STEP 1: Drop all existing objects to ensure a clean slate
DROP TABLE IF EXISTS public.leaderboard_entries CASCADE;
DROP TABLE IF EXISTS public.user_achievements CASCADE;
DROP TABLE IF EXISTS public.trades CASCADE;
DROP TABLE IF EXISTS public.trading_levels CASCADE;
DROP TABLE IF EXISTS public.trader_profiles CASCADE;

DROP FUNCTION IF EXISTS public.handle_new_user() CASCADE;
DROP FUNCTION IF EXISTS public.create_trader_profile_and_levels(uuid, text, text, text, text, text, numeric, numeric) CASCADE;
DROP FUNCTION IF EXISTS public.add_trade_and_update_progress(uuid, text, numeric, numeric, numeric, numeric, integer, text, jsonb) CASCADE;
DROP FUNCTION IF EXISTS public.reset_user_progress(uuid) CASCADE;
DROP FUNCTION IF EXISTS public.calculate_rank_score(leaderboard_entries) CASCADE;
DROP FUNCTION IF EXISTS public.update_leaderboard_entry() CASCADE;
DROP FUNCTION IF EXISTS public.initialize_trader_profile(uuid,text,text,text,text,text,numeric,numeric) CASCADE;

-- Drop the old trigger if it exists
DO $$
BEGIN
   IF EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'on_auth_user_created') THEN
      DROP TRIGGER on_auth_user_created ON auth.users;
   END IF;
END
$$;

-- STEP 2: Recreate the simplified schema

-- Trader Profiles Table
CREATE TABLE public.trader_profiles (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE UNIQUE NOT NULL,
    name text,
    archetype_id text,
    archetype_name text,
    archetype_avatar text,
    archetype_color text,
    starting_balance numeric NOT NULL DEFAULT 0,
    target_balance numeric NOT NULL DEFAULT 0,
    current_level integer NOT NULL DEFAULT 1,
    current_balance numeric NOT NULL DEFAULT 0,
    total_trades integer NOT NULL DEFAULT 0,
    winning_trades integer NOT NULL DEFAULT 0,
    win_rate float NOT NULL DEFAULT 0,
    consecutive_wins integer NOT NULL DEFAULT 0,
    max_consecutive_wins integer NOT NULL DEFAULT 0,
    total_profit numeric NOT NULL DEFAULT 0,
    is_public boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.trader_profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view their own profile." ON public.trader_profiles FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can update their own profile." ON public.trader_profiles FOR UPDATE USING (auth.uid() = user_id);

-- Trading Levels Table
CREATE TABLE public.trading_levels (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    level_number integer NOT NULL,
    target_balance numeric NOT NULL,
    required_profit numeric NOT NULL,
    max_risk numeric NOT NULL,
    is_unlocked boolean NOT NULL DEFAULT false,
    is_completed boolean NOT NULL DEFAULT false,
    completed_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE(user_id, level_number)
);
ALTER TABLE public.trading_levels ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage their own levels." ON public.trading_levels FOR ALL USING (auth.uid() = user_id);

-- Trades Table
CREATE TABLE public.trades (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    trade_type text NOT NULL CHECK (trade_type IN ('win', 'loss')),
    profit_loss numeric NOT NULL,
    risk_amount numeric NOT NULL,
    balance_before numeric NOT NULL,
    balance_after numeric NOT NULL,
    level_number integer NOT NULL,
    narrative text,
    created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.trades ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage their own trades." ON public.trades FOR ALL USING (auth.uid() = user_id);

-- User Achievements Table
CREATE TABLE public.user_achievements (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    achievement_id text NOT NULL,
    achievement_name text NOT NULL,
    achievement_description text NOT NULL,
    achievement_icon text NOT NULL,
    rarity text NOT NULL,
    unlocked_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE(user_id, achievement_id)
);
ALTER TABLE public.user_achievements ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can manage their own achievements." ON public.user_achievements FOR ALL USING (auth.uid() = user_id);

-- STEP 3: Recreate Functions and Triggers

-- Function to create a placeholder profile on new user signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  INSERT INTO public.trader_profiles (user_id)
  VALUES (new.id);
  RETURN new;
END;
$$;

-- Trigger to call the function
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Function to initialize the profile after onboarding
CREATE OR REPLACE FUNCTION public.initialize_trader_profile(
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
VOLATILE
SECURITY DEFINER
AS $$
DECLARE
    v_multiplier float;
    v_target_for_level numeric;
    v_previous_balance numeric;
    v_required_profit numeric;
BEGIN
    -- Update the profile with onboarding data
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
        current_level = 1,
        updated_at = now()
    WHERE user_id = p_user_id;

    -- Delete any existing levels for this user to ensure a clean slate
    DELETE FROM public.trading_levels WHERE user_id = p_user_id;

    -- Generate the 30 trading levels
    v_multiplier := pow(p_target_balance / p_starting_balance, 1.0/30.0);

    FOR i IN 1..30 LOOP
        v_target_for_level := p_starting_balance * pow(v_multiplier, i);
        v_previous_balance := CASE WHEN i = 1 THEN p_starting_balance ELSE p_starting_balance * pow(v_multiplier, i - 1) END;
        v_required_profit := v_target_for_level - v_previous_balance;

        INSERT INTO public.trading_levels (user_id, level_number, target_balance, required_profit, max_risk, is_unlocked)
        VALUES (
            p_user_id,
            i,
            v_target_for_level,
            v_required_profit,
            v_previous_balance * 0.23,
            i = 1
        );
    END LOOP;
END;
$$;

-- Function to add a trade and update progress
CREATE OR REPLACE FUNCTION public.add_trade_and_update_progress(
    p_user_id uuid,
    p_trade_type text,
    p_profit_loss numeric,
    p_risk_amount numeric,
    p_balance_before numeric,
    p_balance_after numeric,
    p_level_number integer,
    p_narrative text,
    p_achievements_to_check jsonb
)
RETURNS void
LANGUAGE plpgsql
VOLATILE
SECURITY DEFINER
AS $$
DECLARE
    v_profile public.trader_profiles;
    v_current_level public.trading_levels;
    v_next_level public.trading_levels;
    v_achievement record;
    v_unlocked_achievements_count int;
BEGIN
    -- Insert the trade
    INSERT INTO public.trades (user_id, trade_type, profit_loss, risk_amount, balance_before, balance_after, level_number, narrative)
    VALUES (p_user_id, p_trade_type, p_profit_loss, p_risk_amount, p_balance_before, p_balance_after, p_level_number, p_narrative);

    -- Get the current profile state
    SELECT * INTO v_profile FROM public.trader_profiles WHERE user_id = p_user_id;

    -- Update profile stats
    v_profile.total_trades := v_profile.total_trades + 1;
    v_profile.current_balance := p_balance_after;
    v_profile.total_profit := v_profile.total_profit + p_profit_loss;
    
    IF p_trade_type = 'win' THEN
        v_profile.winning_trades := v_profile.winning_trades + 1;
        v_profile.consecutive_wins := v_profile.consecutive_wins + 1;
    ELSE
        v_profile.consecutive_wins := 0;
    END IF;

    v_profile.win_rate := (v_profile.winning_trades::float / v_profile.total_trades::float) * 100;
    v_profile.max_consecutive_wins := GREATEST(v_profile.max_consecutive_wins, v_profile.consecutive_wins);

    -- Check for level up
    SELECT * INTO v_current_level FROM public.trading_levels WHERE user_id = p_user_id AND level_number = v_profile.current_level;
    
    IF v_profile.current_balance >= v_current_level.target_balance THEN
        -- Mark current level as completed
        UPDATE public.trading_levels SET is_completed = true, completed_at = now() WHERE id = v_current_level.id;
        
        -- Unlock next level and update profile
        IF v_profile.current_level < 30 THEN
            v_profile.current_level := v_profile.current_level + 1;
            UPDATE public.trading_levels SET is_unlocked = true WHERE user_id = p_user_id AND level_number = v_profile.current_level;
        END IF;
    END IF;

    -- Update the profile in the database
    UPDATE public.trader_profiles
    SET
        current_balance = v_profile.current_balance,
        total_trades = v_profile.total_trades,
        winning_trades = v_profile.winning_trades,
        win_rate = v_profile.win_rate,
        consecutive_wins = v_profile.consecutive_wins,
        max_consecutive_wins = v_profile.max_consecutive_wins,
        total_profit = v_profile.total_profit,
        current_level = v_profile.current_level,
        updated_at = now()
    WHERE user_id = p_user_id;

    -- Check for achievements
    FOR v_achievement IN SELECT * FROM jsonb_to_recordset(p_achievements_to_check) AS x(id text, name text, description text, icon text, rarity text)
    LOOP
        -- First Trade
        IF v_achievement.id = 'first-trade' AND v_profile.total_trades = 1 THEN
            INSERT INTO public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
            VALUES (p_user_id, v_achievement.id, v_achievement.name, v_achievement.description, v_achievement.icon, v_achievement.rarity) ON CONFLICT DO NOTHING;
        END IF;
        -- First Level
        IF v_achievement.id = 'first-level' AND v_profile.current_level > 1 AND (SELECT count(*) FROM public.trading_levels WHERE user_id = p_user_id AND is_completed = true) = 1 THEN
             INSERT INTO public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
            VALUES (p_user_id, v_achievement.id, v_achievement.name, v_achievement.description, v_achievement.icon, v_achievement.rarity) ON CONFLICT DO NOTHING;
        END IF;
        -- Win Streaks
        IF v_achievement.id = 'win-streak-5' AND v_profile.consecutive_wins >= 5 THEN
             INSERT INTO public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
            VALUES (p_user_id, v_achievement.id, v_achievement.name, v_achievement.description, v_achievement.icon, v_achievement.rarity) ON CONFLICT DO NOTHING;
        END IF;
        IF v_achievement.id = 'win-streak-10' AND v_profile.consecutive_wins >= 10 THEN
             INSERT INTO public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
            VALUES (p_user_id, v_achievement.id, v_achievement.name, v_achievement.description, v_achievement.icon, v_achievement.rarity) ON CONFLICT DO NOTHING;
        END IF;
        -- Level Milestones
        IF v_achievement.id = 'level-10' AND v_profile.current_level >= 10 THEN
             INSERT INTO public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
            VALUES (p_user_id, v_achievement.id, v_achievement.name, v_achievement.description, v_achievement.icon, v_achievement.rarity) ON CONFLICT DO NOTHING;
        END IF;
        IF v_achievement.id = 'level-20' AND v_profile.current_level >= 20 THEN
             INSERT INTO public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
            VALUES (p_user_id, v_achievement.id, v_achievement.name, v_achievement.description, v_achievement.icon, v_achievement.rarity) ON CONFLICT DO NOTHING;
        END IF;
        IF v_achievement.id = 'level-30' AND v_profile.current_level = 30 AND (SELECT is_completed FROM public.trading_levels WHERE user_id = p_user_id AND level_number = 30) THEN
             INSERT INTO public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
            VALUES (p_user_id, v_achievement.id, v_achievement.name, v_achievement.description, v_achievement.icon, v_achievement.rarity) ON CONFLICT DO NOTHING;
        END IF;
    END LOOP;
END;
$$;

-- Function to reset progress (for development)
CREATE OR REPLACE FUNCTION public.reset_user_progress(p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
VOLATILE
SECURITY DEFINER
AS $$
DECLARE
    v_profile public.trader_profiles;
BEGIN
    -- Get the profile to retrieve starting values
    SELECT * INTO v_profile FROM public.trader_profiles WHERE user_id = p_user_id;

    -- Reset profile stats
    UPDATE public.trader_profiles
    SET
        current_balance = starting_balance,
        current_level = 1,
        total_trades = 0,
        winning_trades = 0,
        win_rate = 0,
        consecutive_wins = 0,
        max_consecutive_wins = 0,
        total_profit = 0,
        updated_at = now()
    WHERE user_id = p_user_id;

    -- Delete trades and achievements
    DELETE FROM public.trades WHERE user_id = p_user_id;
    DELETE FROM public.user_achievements WHERE user_id = p_user_id;

    -- Re-initialize levels
    PERFORM public.initialize_trader_profile(
        p_user_id,
        v_profile.name,
        v_profile.archetype_id,
        v_profile.archetype_name,
        v_profile.archetype_avatar,
        v_profile.archetype_color,
        v_profile.starting_balance,
        v_profile.target_balance
    );
END;
$$;
