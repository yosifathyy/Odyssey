import { Achievement } from '../types';

export const achievements: Achievement[] = [
  {
    id: 'first-trade',
    name: 'First Steps',
    description: 'Complete your first trade in the odyssey',
    icon: '👶',
    rarity: 'common'
  },
  {
    id: 'first-level',
    name: 'Territory Conquered',
    description: 'Complete your first level',
    icon: '🏆',
    rarity: 'common'
  },
  {
    id: 'win-streak-5',
    name: 'Battle Veteran',
    description: 'Achieve 5 consecutive wins',
    icon: '🔥',
    rarity: 'rare'
  },
  {
    id: 'win-streak-10',
    name: 'Legendary Warrior',
    description: 'Achieve 10 consecutive wins',
    icon: '⚡',
    rarity: 'epic'
  },
  {
    id: 'risk-master',
    name: 'Risk Master',
    description: 'Complete 10 trades without exceeding risk limits',
    icon: '🛡️',
    rarity: 'rare'
  },
  {
    id: 'level-10',
    name: 'Market Conqueror',
    description: 'Reach level 10',
    icon: '👑',
    rarity: 'epic'
  },
  {
    id: 'level-20',
    name: 'Mountain Climber',
    description: 'Reach level 20',
    icon: '🗻',
    rarity: 'epic'
  },
  {
    id: 'level-30',
    name: 'Legend Ascended',
    description: 'Complete the full odyssey',
    icon: '✨',
    rarity: 'legendary'
  },
  {
    id: 'high-winrate',
    name: 'Precision Trader',
    description: 'Maintain 80%+ win rate over 20+ trades',
    icon: '🎯',
    rarity: 'epic'
  }
];
