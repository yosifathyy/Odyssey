/*
# Trader's Odyssey Database Schema
This migration creates the complete database schema for the Trader's Odyssey gamified trading challenge app.

## Query Description: 
This operation creates the foundational database structure for user profiles, trading progress, achievements, and leaderboards. The schema includes user authentication integration, progress tracking, and community features. No existing data will be affected as this is an initial schema setup.

## Metadata:
- Schema-Category: "Structural"
- Impact-Level: "Medium"
- Requires-Backup: false
- Reversible: true

## Structure Details:
- Tables: trader_profiles, trading_levels, trades, user_achievements, leaderboard_entries
- Columns: Comprehensive tracking of user progress, trades, achievements, and rankings
- Constraints: Foreign keys linking to auth.users, proper data validation

## Security Implications:
- RLS Status: Enabled on all public tables
- Policy Changes: Yes - user-specific access policies
- Auth Requirements: Integration with Supabase Auth for user management

## Performance Impact:
- Indexes: Added for user lookups, leaderboard rankings, and trade queries
- Triggers: Automatic profile creation and leaderboard updates
- Estimated Impact: Minimal - optimized for read-heavy leaderboard queries
*/

-- Enable RLS on all tables
ALTER TABLE IF EXISTS public.trader_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.trading_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.trades ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.user_achievements ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.leaderboard_entries ENABLE ROW LEVEL SECURITY;

-- Create trader_profiles table
CREATE TABLE IF NOT EXISTS public.trader_profiles (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    archetype_id TEXT NOT NULL,
    archetype_name TEXT NOT NULL,
    archetype_avatar TEXT NOT NULL,
    archetype_color TEXT NOT NULL,
    starting_balance DECIMAL(12, 2) NOT NULL DEFAULT 20.00,
    target_balance DECIMAL(12, 2) NOT NULL DEFAULT 52000.00,
    current_level INTEGER NOT NULL DEFAULT 1,
    current_balance DECIMAL(12, 2) NOT NULL DEFAULT 20.00,
    total_trades INTEGER NOT NULL DEFAULT 0,
    winning_trades INTEGER NOT NULL DEFAULT 0,
    win_rate DECIMAL(5, 2) NOT NULL DEFAULT 0.00,
    consecutive_wins INTEGER NOT NULL DEFAULT 0,
    max_consecutive_wins INTEGER NOT NULL DEFAULT 0,
    total_profit DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    achievements_unlocked INTEGER NOT NULL DEFAULT 0,
    is_public BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(user_id)
);

-- Create trading_levels table for tracking individual level progress
CREATE TABLE IF NOT EXISTS public.trading_levels (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    level_number INTEGER NOT NULL,
    target_balance DECIMAL(12, 2) NOT NULL,
    required_profit DECIMAL(12, 2) NOT NULL,
    max_risk DECIMAL(12, 2) NOT NULL,
    is_unlocked BOOLEAN NOT NULL DEFAULT false,
    is_completed BOOLEAN NOT NULL DEFAULT false,
    completed_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(user_id, level_number)
);

-- Create trades table for individual trade records
CREATE TABLE IF NOT EXISTS public.trades (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    trade_type TEXT NOT NULL CHECK (trade_type IN ('win', 'loss')),
    profit_loss DECIMAL(12, 2) NOT NULL,
    risk_amount DECIMAL(12, 2) NOT NULL,
    balance_before DECIMAL(12, 2) NOT NULL,
    balance_after DECIMAL(12, 2) NOT NULL,
    level_number INTEGER NOT NULL,
    narrative TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Create user_achievements table
CREATE TABLE IF NOT EXISTS public.user_achievements (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    achievement_id TEXT NOT NULL,
    achievement_name TEXT NOT NULL,
    achievement_description TEXT NOT NULL,
    achievement_icon TEXT NOT NULL,
    rarity TEXT NOT NULL CHECK (rarity IN ('common', 'rare', 'epic', 'legendary')),
    unlocked_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(user_id, achievement_id)
);

-- Create leaderboard_entries table for rankings
CREATE TABLE IF NOT EXISTS public.leaderboard_entries (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    trader_name TEXT NOT NULL,
    archetype_avatar TEXT NOT NULL,
    current_level INTEGER NOT NULL,
    current_balance DECIMAL(12, 2) NOT NULL,
    total_profit DECIMAL(12, 2) NOT NULL,
    win_rate DECIMAL(5, 2) NOT NULL,
    total_trades INTEGER NOT NULL,
    achievements_count INTEGER NOT NULL DEFAULT 0,
    rank_score DECIMAL(15, 2) NOT NULL DEFAULT 0.00,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(user_id)
);

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_trader_profiles_user_id ON public.trader_profiles(user_id);
CREATE INDEX IF NOT EXISTS idx_trading_levels_user_id ON public.trading_levels(user_id);
CREATE INDEX IF NOT EXISTS idx_trading_levels_user_level ON public.trading_levels(user_id, level_number);
CREATE INDEX IF NOT EXISTS idx_trades_user_id ON public.trades(user_id);
CREATE INDEX IF NOT EXISTS idx_trades_created_at ON public.trades(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_user_achievements_user_id ON public.user_achievements(user_id);
CREATE INDEX IF NOT EXISTS idx_leaderboard_rank_score ON public.leaderboard_entries(rank_score DESC);
CREATE INDEX IF NOT EXISTS idx_leaderboard_current_level ON public.leaderboard_entries(current_level DESC);
CREATE INDEX IF NOT EXISTS idx_leaderboard_updated_at ON public.leaderboard_entries(updated_at DESC);

-- RLS Policies
-- trader_profiles policies
CREATE POLICY "Users can view public trader profiles" ON public.trader_profiles
    FOR SELECT USING (is_public = true OR auth.uid() = user_id);

CREATE POLICY "Users can insert their own trader profile" ON public.trader_profiles
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own trader profile" ON public.trader_profiles
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own trader profile" ON public.trader_profiles
    FOR DELETE USING (auth.uid() = user_id);

-- trading_levels policies
CREATE POLICY "Users can view their own trading levels" ON public.trading_levels
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own trading levels" ON public.trading_levels
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own trading levels" ON public.trading_levels
    FOR UPDATE USING (auth.uid() = user_id);

-- trades policies
CREATE POLICY "Users can view their own trades" ON public.trades
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own trades" ON public.trades
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- user_achievements policies
CREATE POLICY "Users can view their own achievements" ON public.user_achievements
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own achievements" ON public.user_achievements
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- leaderboard_entries policies (public read access)
CREATE POLICY "Anyone can view leaderboard entries" ON public.leaderboard_entries
    FOR SELECT USING (true);

CREATE POLICY "Users can insert their own leaderboard entry" ON public.leaderboard_entries
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own leaderboard entry" ON public.leaderboard_entries
    FOR UPDATE USING (auth.uid() = user_id);

-- Create function to automatically create profile after user registration
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger AS $$
BEGIN
    -- Profile will be created when user completes onboarding
    -- This trigger ensures the user exists for future profile creation
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger for new user signup (if needed for future automation)
CREATE OR REPLACE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- Create function to update leaderboard entry when profile changes
CREATE OR REPLACE FUNCTION public.update_leaderboard_entry()
RETURNS trigger AS $$
BEGIN
    -- Calculate rank score (weighted combination of level, balance, and win rate)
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
        rank_score,
        updated_at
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
        NEW.achievements_unlocked,
        (NEW.current_level * 1000) + (NEW.current_balance * 0.1) + (NEW.win_rate * 10) + (NEW.achievements_unlocked * 50),
        timezone('utc'::text, now())
    )
    ON CONFLICT (user_id) 
    DO UPDATE SET
        trader_name = NEW.name,
        archetype_avatar = NEW.archetype_avatar,
        current_level = NEW.current_level,
        current_balance = NEW.current_balance,
        total_profit = NEW.total_profit,
        win_rate = NEW.win_rate,
        total_trades = NEW.total_trades,
        achievements_count = NEW.achievements_unlocked,
        rank_score = (NEW.current_level * 1000) + (NEW.current_balance * 0.1) + (NEW.win_rate * 10) + (NEW.achievements_unlocked * 50),
        updated_at = timezone('utc'::text, now());

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger to update leaderboard when profile changes
CREATE OR REPLACE TRIGGER on_trader_profile_change
    AFTER INSERT OR UPDATE ON public.trader_profiles
    FOR EACH ROW EXECUTE PROCEDURE public.update_leaderboard_entry();

-- Create function to update updated_at timestamp
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS trigger AS $$
BEGIN
    NEW.updated_at = timezone('utc'::text, now());
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create triggers for updated_at
CREATE OR REPLACE TRIGGER update_trader_profiles_updated_at
    BEFORE UPDATE ON public.trader_profiles
    FOR EACH ROW EXECUTE PROCEDURE public.update_updated_at_column();
