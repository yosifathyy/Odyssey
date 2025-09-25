import { createClient } from '@supabase/supabase-js';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL;
const supabaseKey = import.meta.env.VITE_SUPABASE_ANON_KEY;

if (!supabaseUrl || !supabaseKey) {
  throw new Error('Missing Supabase environment variables');
}

export const supabase = createClient<Database>(supabaseUrl, supabaseKey);

// Types for database tables
export interface Database {
  public: {
    Tables: {
      trader_profiles: {
        Row: {
          id: string;
          user_id: string;
          name: string | null;
          archetype_id: string | null;
          archetype_name: string | null;
          archetype_avatar: string | null;
          archetype_color: string | null;
          starting_balance: number;
          target_balance: number;
          current_level: number;
          current_balance: number;
          total_trades: number;
          winning_trades: number;
          win_rate: number;
          consecutive_wins: number;
          max_consecutive_wins: number;
          total_profit: number;
          is_public: boolean;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          user_id: string;
          name?: string | null;
          // other fields...
        };
        Update: {
          // fields...
        };
      };
      trading_levels: {
        Row: {
          id: string;
          user_id: string;
          level_number: number;
          target_balance: number;
          required_profit: number;
          max_risk: number;
          is_unlocked: boolean;
          is_completed: boolean;
          completed_at: string | null;
          created_at: string;
        };
        Insert: {
          // fields...
        };
        Update: {
          // fields...
        };
      };
      trades: {
        Row: {
          id: string;
          user_id: string;
          trade_type: 'win' | 'loss';
          profit_loss: number;
          risk_amount: number;
          balance_before: number;
          balance_after: number;
          level_number: number;
          narrative: string | null;
          created_at: string;
        };
        Insert: {
          // fields...
        };
        Update: {
          // fields...
        };
      };
      user_achievements: {
        Row: {
          id: string;
          user_id: string;
          achievement_id: string;
          achievement_name: string;
          achievement_description: string;
          achievement_icon: string;
          rarity: 'common' | 'rare' | 'epic' | 'legendary';
          unlocked_at: string;
        };
        Insert: {
          // fields...
        };
        Update: {
          // fields...
        };
      };
    };
    Functions: {
        initialize_trader_profile: {
            Args: {
                p_user_id: string;
                p_name: string;
                p_archetype_id: string;
                p_archetype_name: string;
                p_archetype_avatar: string;
                p_archetype_color: string;
                p_starting_balance: number;
                p_target_balance: number;
            };
            Returns: undefined;
        };
        add_trade_and_update_progress: {
            Args: {
                p_user_id: string;
                p_trade_type: string;
                p_profit_loss: number;
                p_risk_amount: number;
                p_balance_before: number;
                p_balance_after: number;
                p_level_number: number;
                p_narrative: string;
                p_achievements_to_check: any;
            };
            Returns: undefined;
        };
        reset_user_progress: {
            Args: {
                p_user_id: string;
            };
            Returns: undefined;
        };
    }
  };
}
