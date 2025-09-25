import { useState, useEffect, useCallback } from 'react';
import { User } from '@supabase/supabase-js';
import { supabase, Database } from '../lib/supabase';
import { TraderProfile, TradingLevel, Trade, Achievement, ChallengeProgress, TraderArchetype } from '../types';
import { generateTradingLevels } from '../data/levels';
import { achievements as achievementData } from '../data/achievements';

type DbTraderProfile = Database['public']['Tables']['trader_profiles']['Row'];
type DbTradingLevel = Database['public']['Tables']['trading_levels']['Row'];

export const useSupabaseTraderProgress = (user: User | null) => {
  const [profile, setProfile] = useState<TraderProfile | null>(null);
  const [levels, setLevels] = useState<TradingLevel[]>([]);
  const [trades, setTrades] = useState<Trade[]>([]);
  const [progress, setProgress] = useState<ChallengeProgress>({
    currentLevel: 1,
    currentBalance: 20,
    totalTrades: 0,
    winningTrades: 0,
    winRate: 0,
    consecutiveWins: 0,
    maxConsecutiveWins: 0,
    totalProfit: 0,
    achievementsUnlocked: 0
  });
  const [loading, setLoading] = useState(true);

  const loadUserData = useCallback(async () => {
    if (!user) return;

    try {
      setLoading(true);

      const { data: profileData, error: profileError } = await supabase
        .from('trader_profiles')
        .select('*')
        .eq('user_id', user.id)
        .single();

      if (profileError && profileError.code !== 'PGRST116') {
        console.error('Error loading profile:', profileError);
        return;
      }
      
      if (profileData) {
        const [levelsData, tradesData, achievementsData] = await Promise.all([
          supabase.from('trading_levels').select('*').eq('user_id', user.id).order('level_number'),
          supabase.from('trades').select('*').eq('user_id', user.id).order('created_at', { ascending: false }),
          supabase.from('user_achievements').select('*').eq('user_id', user.id)
        ]);

        const appAchievements: Achievement[] = (achievementsData.data || []).map(ach => ({
          id: ach.achievement_id,
          name: ach.achievement_name,
          description: ach.achievement_description,
          icon: ach.achievement_icon,
          rarity: ach.rarity as any,
          unlockedAt: new Date(ach.unlocked_at)
        }));

        const appProfile: TraderProfile = {
          id: profileData.id,
          name: profileData.name || 'Trader',
          archetype: {
            id: profileData.archetype_id!,
            name: profileData.archetype_name!,
            description: '',
            avatar: profileData.archetype_avatar!,
            color: profileData.archetype_color!,
            traits: []
          },
          startingBalance: profileData.starting_balance,
          targetBalance: profileData.target_balance,
          currentLevel: profileData.current_level,
          currentBalance: profileData.current_balance,
          totalTrades: profileData.total_trades,
          winRate: profileData.win_rate,
          achievements: appAchievements,
          createdAt: new Date(profileData.created_at)
        };
        setProfile(appProfile);

        const appLevels = convertDbLevelsToAppLevels(levelsData.data || [], appProfile);
        setLevels(appLevels);

        const appTrades: Trade[] = (tradesData.data || []).map(trade => ({
          id: trade.id,
          timestamp: new Date(trade.created_at),
          type: trade.trade_type as 'win' | 'loss',
          profitLoss: trade.profit_loss,
          riskAmount: trade.risk_amount,
          balanceBefore: trade.balance_before,
          balanceAfter: trade.balance_after,
          level: trade.level_number,
          narrative: trade.narrative || ''
        }));
        setTrades(appTrades);

        setProgress({
          currentLevel: profileData.current_level,
          currentBalance: profileData.current_balance,
          totalTrades: profileData.total_trades,
          winningTrades: profileData.winning_trades,
          winRate: profileData.win_rate,
          consecutiveWins: profileData.consecutive_wins,
          maxConsecutiveWins: profileData.max_consecutive_wins,
          totalProfit: profileData.total_profit,
          achievementsUnlocked: appAchievements.length
        });
      } else {
        setProfile(null);
      }
    } catch (error) {
      console.error('Error loading user data:', error);
    } finally {
      setLoading(false);
    }
  }, [user]);

  useEffect(() => {
    if (user) {
      loadUserData();
    } else {
      setProfile(null);
      setLevels([]);
      setTrades([]);
      setProgress({
        currentLevel: 1, currentBalance: 20, totalTrades: 0, winningTrades: 0, winRate: 0,
        consecutiveWins: 0, maxConsecutiveWins: 0, totalProfit: 0, achievementsUnlocked: 0
      });
      setLoading(false);
    }
  }, [user, loadUserData]);

  const convertDbLevelsToAppLevels = (dbLevels: DbTradingLevel[], profile: TraderProfile): TradingLevel[] => {
    const generatedLevels = generateTradingLevels(profile.startingBalance, profile.targetBalance);
    return generatedLevels.map(level => {
      const dbLevel = dbLevels.find(dl => dl.level_number === level.level);
      return dbLevel ? { ...level, isUnlocked: dbLevel.is_unlocked, isCompleted: dbLevel.is_completed } : level;
    });
  };

  const createProfile = async (profileData: { name: string; archetype: TraderArchetype; startingBalance: number; targetBalance: number; }) => {
    if (!user) return;
    setLoading(true);
    try {
        const { error } = await supabase.rpc('initialize_trader_profile', {
            p_user_id: user.id,
            p_name: profileData.name,
            p_archetype_id: profileData.archetype.id,
            p_archetype_name: profileData.archetype.name,
            p_archetype_avatar: profileData.archetype.avatar,
            p_archetype_color: profileData.archetype.color,
            p_starting_balance: profileData.startingBalance,
            p_target_balance: profileData.targetBalance
        });

        if (error) {
            throw error;
        }

        // Optimistically update state to fix the onboarding loop
        const newProfile: TraderProfile = {
            id: user.id, // Placeholder, will be synced on next load
            name: profileData.name,
            archetype: profileData.archetype,
            startingBalance: profileData.startingBalance,
            targetBalance: profileData.targetBalance,
            currentLevel: 1,
            currentBalance: profileData.starting,
            totalTrades: 0,
            winRate: 0,
            achievements: [],
            createdAt: new Date()
        };

        const newLevels = generateTradingLevels(profileData.startingBalance, profileData.targetBalance);
        newLevels[0].isUnlocked = true;

        const newProgress: ChallengeProgress = {
            currentLevel: 1,
            currentBalance: profileData.startingBalance,
            totalTrades: 0,
            winningTrades: 0,
            winRate: 0,
            consecutiveWins: 0,
            maxConsecutiveWins: 0,
            totalProfit: 0,
            achievementsUnlocked: 0
        };

        setProfile(newProfile);
        setLevels(newLevels);
        setProgress(newProgress);
        setTrades([]);

    } catch (error) {
        console.error('Error creating profile:', error);
        // If it fails, reload to get the true state from DB
        await loadUserData();
    } finally {
        setLoading(false);
    }
  };

  const addTrade = async (trade: Omit<Trade, 'id' | 'timestamp'>) => {
    if (!user || !profile) return;
    const { error } = await supabase.rpc('add_trade_and_update_progress', {
        p_user_id: user.id,
        p_trade_type: trade.type,
        p_profit_loss: trade.profitLoss,
        p_risk_amount: trade.riskAmount,
        p_balance_before: trade.balanceBefore,
        p_balance_after: trade.balanceAfter,
        p_level_number: trade.level,
        p_narrative: trade.narrative,
        p_achievements_to_check: achievementData
    });
    if (error) console.error('Error adding trade:', error);
    await loadUserData();
  };

  const resetProgress = async () => {
    if (!user) return;
    setLoading(true);
    const { error } = await supabase.rpc('reset_user_progress', { p_user_id: user.id });
    if (error) console.error('Error resetting progress:', error);
    await loadUserData();
  };

  return { profile, levels, trades, progress, loading, createProfile, addTrade, resetProgress };
};
