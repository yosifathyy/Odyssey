import { TradingLevel } from '../types';

export const generateTradingLevels = (startBalance: number, targetBalance: number): TradingLevel[] => {
  const levels: TradingLevel[] = [];
  const multiplier = Math.pow(targetBalance / startBalance, 1/30);
  
  const realms = [
    { name: 'Training Grounds', theme: { background: 'bg-gradient-to-br from-green-400 to-green-600', accent: 'text-green-300', icon: '🎯', realmName: 'Training Grounds' }, levels: [1, 5] },
    { name: 'Markets of Fortune', theme: { background: 'bg-gradient-to-br from-blue-400 to-blue-600', accent: 'text-blue-300', icon: '🏛️', realmName: 'Markets of Fortune' }, levels: [6, 10] },
    { name: 'Valleys of Risk', theme: { background: 'bg-gradient-to-br from-purple-400 to-purple-600', accent: 'text-purple-300', icon: '⛰️', realmName: 'Valleys of Risk' }, levels: [11, 15] },
    { name: 'Mountains of Wisdom', theme: { background: 'bg-gradient-to-br from-orange-400 to-orange-600', accent: 'text-orange-300', icon: '🏔️', realmName: 'Mountains of Wisdom' }, levels: [16, 20] },
    { name: 'Empire of Growth', theme: { background: 'bg-gradient-to-br from-pink-400 to-pink-600', accent: 'text-pink-300', icon: '🏰', realmName: 'Empire of Growth' }, levels: [21, 25] },
    { name: 'Realm of Legends', theme: { background: 'bg-gradient-to-br from-yellow-400 to-yellow-600', accent: 'text-yellow-300', icon: '👑', realmName: 'Realm of Legends' }, levels: [26, 30] }
  ];

  for (let i = 1; i <= 30; i++) {
    const targetBalanceForLevel = startBalance * Math.pow(multiplier, i);
    const previousBalance = i === 1 ? startBalance : startBalance * Math.pow(multiplier, i - 1);
    const requiredProfit = targetBalanceForLevel - previousBalance;
    
    const realm = realms.find(r => i >= r.levels[0] && i <= r.levels[1])!;
    
    levels.push({
      level: i,
      name: `Level ${i}: ${realm.name}`,
      realm: realm.name,
      description: `Conquer the ${realm.name} and grow your wealth to $${targetBalanceForLevel.toFixed(2)}`,
      targetBalance: targetBalanceForLevel,
      requiredProfit: requiredProfit,
      maxRisk: previousBalance * 0.23, // 23% risk rule
      isUnlocked: i === 1,
      isCompleted: false,
      theme: realm.theme
    });
  }
  
  return levels;
};
