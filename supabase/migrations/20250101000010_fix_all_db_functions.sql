/*
# [Migration] Definitive Database Function Fix
This script provides a comprehensive fix for all database functions, resolving parameter mismatches and dependency errors.
It replaces old, incorrect functions with new, corrected versions that are synchronized with the application code.
*/

-- Step 1: Drop all old functions and triggers to ensure a clean slate.
-- The CASCADE option removes any dependent objects (like triggers) automatically.
DROP FUNCTION IF EXISTS public.handle_new_user() CASCADE;
DROP FUNCTION IF EXISTS public.update_leaderboard_entry() CASCADE;
DROP FUNCTION IF EXISTS public.calculate_rank_score(public.trader_profiles) CASCADE;
DROP FUNCTION IF EXISTS public.create_trader_profile_and_levels(uuid, text, text, text, text, text, numeric, numeric) CASCADE;
DROP FUNCTION IF EXISTS public.add_trade_and_update_progress(uuid, public.trade_type, numeric, numeric, numeric, numeric, integer, text, jsonb) CASCADE;
DROP FUNCTION IF EXISTS public.reset_user_progress(uuid) CASCADE;

-- Step 2: Create ENUM types if they don't exist, for robustness.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'trade_type') THEN
        CREATE TYPE public.trade_type AS ENUM ('win', 'loss');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'achievement_rarity') THEN
        CREATE TYPE public.achievement_rarity AS ENUM ('common', 'rare', 'epic', 'legendary');
    END IF;
END$$;

-- Step 3: Re-create the `create_trader_profile_and_levels` function with the correct signature.
/*
# [Function] create_trader_profile_and_levels
Creates a new trader profile and their initial 30 trading levels.
*/
create or replace function public.create_trader_profile_and_levels(
    p_user_id uuid,
    p_name text,
    p_archetype_id text,
    p_archetype_name text,
    p_archetype_avatar text,
    p_archetype_color text,
    p_starting_balance numeric,
    p_target_balance numeric
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
    v_profile_id uuid;
    v_multiplier numeric;
    v_target_balance_for_level numeric;
    v_previous_balance numeric;
    v_required_profit numeric;
    v_max_risk numeric;
begin
    -- Insert the main profile record
    insert into public.trader_profiles (
        user_id, name, archetype_id, archetype_name, archetype_avatar, archetype_color,
        starting_balance, target_balance, current_balance
    )
    values (
        p_user_id, p_name, p_archetype_id, p_archetype_name, p_archetype_avatar, p_archetype_color,
        p_starting_balance, p_target_balance, p_starting_balance
    )
    returning id into v_profile_id;

    -- Calculate the multiplier for level progression
    v_multiplier := power(p_target_balance / p_starting_balance, 1.0/30.0);

    -- Loop to insert 30 trading levels
    for i in 1..30 loop
        v_target_balance_for_level := p_starting_balance * power(v_multiplier, i);
        if i = 1 then
            v_previous_balance := p_starting_balance;
        else
            v_previous_balance := p_starting_balance * power(v_multiplier, i - 1);
        end if;

        v_required_profit := v_target_balance_for_level - v_previous_balance;
        v_max_risk := v_previous_balance * 0.23;

        insert into public.trading_levels (
            user_id, level_number, target_balance, required_profit, max_risk, is_unlocked
        )
        values (
            p_user_id, i, v_target_balance_for_level, v_required_profit, v_max_risk, (i = 1)
        );
    end loop;
end;
$$;

-- Step 4: Re-create the `add_trade_and_update_progress` function.
/*
# [Function] add_trade_and_update_progress
Records a new trade and updates the trader's overall progress.
*/
create or replace function public.add_trade_and_update_progress(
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
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
    v_profile trader_profiles;
    v_current_level trading_levels;
    v_achievement jsonb;
    v_unlocked_achievement_id text;
    v_newly_unlocked_achievements integer := 0;
begin
    insert into public.trades (user_id, trade_type, profit_loss, risk_amount, balance_before, balance_after, level_number, narrative)
    values (p_user_id, p_trade_type, p_profit_loss, p_risk_amount, p_balance_before, p_balance_after, p_level_number, p_narrative);

    select * into v_profile from public.trader_profiles where user_id = p_user_id;

    v_profile.total_trades := v_profile.total_trades + 1;
    v_profile.total_profit := v_profile.total_profit + p_profit_loss;
    v_profile.current_balance := p_balance_after;

    if p_trade_type = 'win' then
        v_profile.winning_trades := v_profile.winning_trades + 1;
        v_profile.consecutive_wins := v_profile.consecutive_wins + 1;
    else
        v_profile.consecutive_wins := 0;
    end if;

    v_profile.max_consecutive_wins := greatest(v_profile.max_consecutive_wins, v_profile.consecutive_wins);
    v_profile.win_rate := (v_profile.winning_trades::numeric / v_profile.total_trades::numeric) * 100;

    select * into v_current_level from public.trading_levels where user_id = p_user_id and level_number = v_profile.current_level;
    if v_profile.current_balance >= v_current_level.target_balance then
        update public.trading_levels set is_completed = true, completed_at = now() where id = v_current_level.id;
        if v_profile.current_level < 30 then
            v_profile.current_level := v_profile.current_level + 1;
            update public.trading_levels set is_unlocked = true where user_id = p_user_id and level_number = v_profile.current_level;
        end if;
    end if;
    
    for v_achievement in select * from jsonb_array_elements(p_achievements_to_check) loop
        v_unlocked_achievement_id := null;
        perform 1 from public.user_achievements where user_id = p_user_id and achievement_id = (v_achievement->>'id');
        if not found then
            case v_achievement->>'id'
                when 'first-trade' then if v_profile.total_trades >= 1 then v_unlocked_achievement_id := 'first-trade'; end if;
                when 'first-level' then if (select count(*) from public.trading_levels where user_id = p_user_id and is_completed = true) >= 1 then v_unlocked_achievement_id := 'first-level'; end if;
                when 'win-streak-5' then if v_profile.max_consecutive_wins >= 5 then v_unlocked_achievement_id := 'win-streak-5'; end if;
                when 'win-streak-10' then if v_profile.max_consecutive_wins >= 10 then v_unlocked_achievement_id := 'win-streak-10'; end if;
                when 'risk-master' then if v_profile.total_trades >= 10 then v_unlocked_achievement_id := 'risk-master'; end if;
                when 'level-10' then if v_profile.current_level >= 10 then v_unlocked_achievement_id := 'level-10'; end if;
                when 'level-20' then if v_profile.current_level >= 20 then v_unlocked_achievement_id := 'level-20'; end if;
                when 'level-30' then if (select is_completed from public.trading_levels where user_id = p_user_id and level_number = 30) then v_unlocked_achievement_id := 'level-30'; end if;
                when 'high-winrate' then if v_profile.total_trades >= 20 and v_profile.win_rate >= 80 then v_unlocked_achievement_id := 'high-winrate'; end if;
                else
            end case;
            if v_unlocked_achievement_id is not null then
                insert into public.user_achievements (user_id, achievement_id, achievement_name, achievement_description, achievement_icon, rarity)
                values (p_user_id, v_achievement->>'id', v_achievement->>'name', v_achievement->>'description', v_achievement->>'icon', (v_achievement->>'rarity')::public.achievement_rarity);
                v_newly_unlocked_achievements := v_newly_unlocked_achievements + 1;
            end if;
        end if;
    end loop;
    
    v_profile.achievements_unlocked := v_profile.achievements_unlocked + v_newly_unlocked_achievements;

    update public.trader_profiles set
        total_trades = v_profile.total_trades, winning_trades = v_profile.winning_trades, win_rate = v_profile.win_rate,
        consecutive_wins = v_profile.consecutive_wins, max_consecutive_wins = v_profile.max_consecutive_wins,
        total_profit = v_profile.total_profit, current_balance = v_profile.current_balance, current_level = v_profile.current_level,
        achievements_unlocked = v_profile.achievements_unlocked, updated_at = now()
    where id = v_profile.id;
end;
$$;

-- Step 5: Re-create the `reset_user_progress` function.
/*
# [Function] reset_user_progress
Resets a user's progress back to their initial state.
*/
create or replace function public.reset_user_progress(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
    v_profile trader_profiles;
    v_multiplier numeric;
    v_target_balance_for_level numeric;
    v_previous_balance numeric;
    v_required_profit numeric;
    v_max_risk numeric;
begin
    select * into v_profile from public.trader_profiles where user_id = p_user_id;

    delete from public.trades where user_id = p_user_id;
    delete from public.user_achievements where user_id = p_user_id;
    delete from public.trading_levels where user_id = p_user_id;

    update public.trader_profiles
    set
        current_level = 1, current_balance = starting_balance, total_trades = 0, winning_trades = 0,
        win_rate = 0, consecutive_wins = 0, max_consecutive_wins = 0, total_profit = 0,
        achievements_unlocked = 0, updated_at = now()
    where user_id = p_user_id;

    v_multiplier := power(v_profile.target_balance / v_profile.starting_balance, 1.0/30.0);
    for i in 1..30 loop
        v_target_balance_for_level := v_profile.starting_balance * power(v_multiplier, i);
        if i = 1 then v_previous_balance := v_profile.starting_balance;
        else v_previous_balance := v_profile.starting_balance * power(v_multiplier, i - 1);
        end if;
        v_required_profit := v_target_balance_for_level - v_previous_balance;
        v_max_risk := v_previous_balance * 0.23;
        insert into public.trading_levels (user_id, level_number, target_balance, required_profit, max_risk, is_unlocked)
        values (p_user_id, i, v_target_balance_for_level, v_required_profit, v_max_risk, (i = 1));
    end loop;
end;
$$;

-- Step 6: Re-create leaderboard functions and trigger.
/*
# [Function] calculate_rank_score
Calculates a rank score for a trader.
*/
create or replace function public.calculate_rank_score(p_profile public.trader_profiles)
returns numeric language sql immutable set search_path = public as $$
    select (p_profile.current_level * 1000) + (p_profile.total_profit * 0.1) + (p_profile.win_rate * 10) + (p_profile.achievements_unlocked * 50)
$$;

/*
# [Function] update_leaderboard_entry
Inserts or updates a user's entry in the leaderboard table.
*/
create or replace function public.update_leaderboard_entry()
returns trigger language plpgsql security definer set search_path = public as $$
declare
    v_rank_score numeric;
begin
    v_rank_score := public.calculate_rank_score(NEW);
    insert into public.leaderboard_entries (user_id, trader_name, archetype_avatar, current_level, current_balance, total_profit, win_rate, total_trades, achievements_count, rank_score)
    values (NEW.user_id, NEW.name, NEW.archetype_avatar, NEW.current_level, NEW.current_balance, NEW.total_profit, NEW.win_rate, NEW.total_trades, NEW.achievements_unlocked, v_rank_score)
    on conflict (user_id)
    do update set
        trader_name = EXCLUDED.trader_name, archetype_avatar = EXCLUDED.archetype_avatar, current_level = EXCLUDED.current_level,
        current_balance = EXCLUDED.current_balance, total_profit = EXCLUDED.total_profit, win_rate = EXCLUDED.win_rate,
        total_trades = EXCLUDED.total_trades, achievements_count = EXCLUDED.achievements_count, rank_score = EXCLUDED.rank_score,
        updated_at = now();
    return NEW;
end;
$$;

/*
# [Trigger] on_profile_update_leaderboard
Automatically updates the leaderboard whenever a trader's profile is updated.
*/
create trigger on_profile_update_leaderboard
after insert or update on public.trader_profiles
for each row execute function public.update_leaderboard_entry();
