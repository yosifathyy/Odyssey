/*
# [SECURITY FIX] Enable Row Level Security and Harden Functions
This migration addresses critical security advisories by enabling Row Level Security (RLS) on all user-facing tables and setting a secure search path for database functions.

## Query Description:
This operation is purely a security enhancement. It enables RLS on the `trader_profiles`, `trading_levels`, `trades`, `user_achievements`, and `leaderboard_entries` tables. This ensures that the policies created in the previous migration are actually enforced, preventing unauthorized data access. It also hardens database functions against potential search path hijacking attacks. This operation does not alter or delete any existing data.

## Metadata:
- Schema-Category: "Security"
- Impact-Level: "High"
- Requires-Backup: false
- Reversible: true

## Structure Details:
- Tables affected:
  - public.trader_profiles
  - public.trading_levels
  - public.trades
  - public.user_achievements
  - public.leaderboard_entries
- Functions affected:
  - public.handle_new_user
  - public.update_leaderboard_entry
  - public.calculate_rank_score

## Security Implications:
- RLS Status: Enabled on all public tables. This is a critical security fix.
- Policy Changes: No, this enables existing policies.
- Auth Requirements: This change enforces authentication requirements defined in RLS policies.

## Performance Impact:
- Indexes: None
- Triggers: None
- Estimated Impact: Minimal. RLS adds a small overhead to queries, but it is essential for security in a multi-tenant application.
*/

-- Enable Row Level Security on all public tables
-- This is a critical security fix to prevent unauthorized data access.
ALTER TABLE public.trader_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trading_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trades ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_achievements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.leaderboard_entries ENABLE ROW LEVEL SECURITY;

-- Harden functions by setting a secure search_path
-- This mitigates the "Function Search Path Mutable" warning.
ALTER FUNCTION public.handle_new_user() SET search_path = 'public';
ALTER FUNCTION public.update_leaderboard_entry() SET search_path = 'public';

-- The type `public.leaderboard_entries` is a composite type corresponding to the table row.
ALTER FUNCTION public.calculate_rank_score(entry public.leaderboard_entries) SET search_path = 'public';
