/*
          # [Function Hardening]
          This migration hardens the security of existing database functions by setting a fixed `search_path`.

          ## Query Description: This operation enhances security by explicitly setting the `search_path` for several functions to `public`. This prevents potential search path hijacking attacks, where a malicious user could create objects in other schemas to manipulate function execution. This change does not affect existing data and is a safe, preventative security measure.
          
          ## Metadata:
          - Schema-Category: "Safe"
          - Impact-Level: "Low"
          - Requires-Backup: false
          - Reversible: true
          
          ## Structure Details:
          - Functions affected:
            - `public.handle_new_user()`
            - `public.calculate_rank_score(leaderboard_entries)`
            - `public.update_leaderboard_entry()`
            - `public.update_leaderboard_on_profile_change()`
            - `public.update_leaderboard_on_achievement_change()`
          
          ## Security Implications:
          - RLS Status: Not changed
          - Policy Changes: No
          - Auth Requirements: None
          
          ## Performance Impact:
          - Indexes: None
          - Triggers: None
          - Estimated Impact: Negligible performance impact. Improves security posture.
          */

ALTER FUNCTION public.handle_new_user() SET search_path = public;

ALTER FUNCTION public.calculate_rank_score(entry leaderboard_entries) SET search_path = public;

ALTER FUNCTION public.update_leaderboard_entry() SET search_path = public;

ALTER FUNCTION public.update_leaderboard_on_profile_change() SET search_path = public;

ALTER FUNCTION public.update_leaderboard_on_achievement_change() SET search_path = public;
