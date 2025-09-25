export interface TraderProfile {
  id: string;
  name: string;
  archetype: TraderArchetype;
  startingBalance: number;
  targetBalance: number;
  currentLevel: number;
  currentBalance: number;
  totalTrades: number;
  winRate: number;
  achievements: Achievement[];
  createdAt: Date;
}

export interface TraderArchetype {
  id: string;
  name: string;
  description: string;
  avatar: string;
  color: string;
  traits: string[];
}

export interface TradingLevel {
  level: number;
  name: string;
  realm: string;
  description: string;
  targetBalance: number;
  requiredProfit: number;
  maxRisk: number;
  isUnlocked: boolean;
  isCompleted: boolean;
  theme: LevelTheme;
}

export interface LevelTheme {
  background: string;
  accent: string;
  icon: string;
  realmName: string;
}

export interface Trade {
  id: string;
  timestamp: Date;
  type: 'win' | 'loss';
  profitLoss: number;
  riskAmount: number;
  balanceBefore: number;
  balanceAfter: number;
  level: number;
  narrative: string;
}

export interface Achievement {
  id: string;
  name: string;
  description: string;
  icon: string;
  rarity: 'common' | 'rare' | 'epic' | 'legendary';
  unlockedAt?: Date;
}

export interface ChallengeProgress {
  currentLevel: number;
  currentBalance: number;
  totalTrades: number;
  winningTrades: number;
  winRate: number;
  consecutiveWins: number;
  maxConsecutiveWins: number;
  totalProfit: number;
  achievementsUnlocked: number;
}
