import React, { useState } from 'react';
import { motion } from 'framer-motion';
import { TrendingUp, TrendingDown, Shield, Target, Award, Sword, DollarSign, Percent } from 'lucide-react';
import { TraderProfile, TradingLevel, ChallengeProgress, Trade } from '../types';

interface TradingDashboardProps {
  profile: TraderProfile;
  currentLevel: TradingLevel;
  progress: ChallengeProgress;
  onTrade: (trade: Omit<Trade, 'id' | 'timestamp'>) => void;
  onBack: () => void;
}

const TradingDashboard: React.FC<TradingDashboardProps> = ({
  profile,
  currentLevel,
  progress,
  onTrade,
  onBack
}) => {
  const [tradeAmount, setTradeAmount] = useState(0);
  const [tradeType, setTradeType] = useState<'win' | 'loss'>('win');
  const [isTrading, setIsTrading] = useState(false);

  const maxRiskAmount = progress.currentBalance * 0.23;
  const profitTarget = currentLevel.targetBalance - progress.currentBalance;
  const progressPercentage = ((progress.currentBalance - (currentLevel.level === 1 ? profile.startingBalance : currentLevel.targetBalance / 1.3)) / (currentLevel.targetBalance - (currentLevel.level === 1 ? profile.startingBalance : currentLevel.targetBalance / 1.3))) * 100;

  const handleTrade = () => {
    if (tradeAmount <= 0 || tradeAmount > maxRiskAmount) return;

    setIsTrading(true);
    
    setTimeout(() => {
      const profitLoss = tradeType === 'win' ? tradeAmount * 1.3 : -tradeAmount;
      const newBalance = progress.currentBalance + profitLoss;

      const narratives = {
        win: [
          "🎯 Perfect execution! Your strategy paid off brilliantly.",
          "⚡ Lightning strike! The markets bowed to your wisdom.",
          "🔥 Flawless victory! Another step closer to legend status.",
          "✨ Masterful trade! Your skills are becoming legendary."
        ],
        loss: [
          "⚔️ Battle lost, but the war continues. Learn and adapt.",
          "🛡️ Your shield held strong. Capital preservation is key.",
          "🌪️ Storm weathered. Every warrior faces setbacks.",
          "💎 Pressure creates diamonds. This setback builds character."
        ]
      };

      const randomNarrative = narratives[tradeType][Math.floor(Math.random() * narratives[tradeType].length)];

      onTrade({
        type: tradeType,
        profitLoss,
        riskAmount: tradeAmount,
        balanceBefore: progress.currentBalance,
        balanceAfter: newBalance,
        level: currentLevel.level,
        narrative: randomNarrative
      });

      setTradeAmount(0);
      setIsTrading(false);
    }, 1500);
  };

  return (
    <div className={`min-h-screen ${currentLevel.theme.background} p-4`}>
      <div className="max-w-6xl mx-auto">
        {/* Header */}
        <motion.div
          initial={{ opacity: 0, y: -20 }}
          animate={{ opacity: 1, y: 0 }}
          className="flex items-center justify-between mb-8"
        >
          <button
            onClick={onBack}
            className="px-4 py-2 bg-white/10 text-white rounded-lg hover:bg-white/20 transition-all"
          >
            ← Back to Journey
          </button>
          
          <div className="text-center">
            <h1 className="text-3xl md:text-4xl font-bold text-white mb-2">
              {currentLevel.theme.icon} {currentLevel.realm}
            </h1>
            <p className="text-white/80">Level {currentLevel.level} Battle Arena</p>
          </div>

          <div className="text-right">
            <div className="text-2xl font-bold text-white">
              ${progress.currentBalance.toFixed(2)}
            </div>
            <div className="text-sm text-white/80">Current Balance</div>
          </div>
        </motion.div>

        {/* Progress Bar */}
        <motion.div
          initial={{ opacity: 0, scale: 0.9 }}
          animate={{ opacity: 1, scale: 1 }}
          className="bg-white/10 rounded-2xl p-6 mb-8"
        >
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-xl font-bold text-white">Level Progress</h2>
            <span className="text-white/80">
              ${profitTarget.toFixed(2)} to next level
            </span>
          </div>
          <div className="w-full bg-white/20 rounded-full h-4 mb-2">
            <motion.div
              initial={{ width: 0 }}
              animate={{ width: `${Math.min(100, progressPercentage)}%` }}
              transition={{ duration: 1 }}
              className="bg-gradient-to-r from-yellow-400 to-orange-500 h-4 rounded-full"
            />
          </div>
          <div className="text-sm text-white/80 text-center">
            {Math.min(100, progressPercentage).toFixed(1)}% Complete
          </div>
        </motion.div>

        <div className="grid grid-cols-1 lg:grid-cols-3 gap-8">
          {/* Stats Panel */}
          <motion.div
            initial={{ opacity: 0, x: -50 }}
            animate={{ opacity: 1, x: 0 }}
            className="bg-white/10 rounded-2xl p-6 space-y-4"
          >
            <h3 className="text-xl font-bold text-white mb-4 flex items-center gap-2">
              <Award className="w-6 h-6" />
              Battle Stats
            </h3>
            
            <div className="space-y-4">
              <div className="flex justify-between items-center">
                <span className="text-white/80">Win Rate</span>
                <span className="text-2xl font-bold text-green-400">
                  {progress.winRate.toFixed(1)}%
                </span>
              </div>
              
              <div className="flex justify-between items-center">
                <span className="text-white/80">Consecutive Wins</span>
                <span className="text-2xl font-bold text-yellow-400">
                  {progress.consecutiveWins}
                </span>
              </div>
              
              <div className="flex justify-between items-center">
                <span className="text-white/80">Total Trades</span>
                <span className="text-2xl font-bold text-white">
                  {progress.totalTrades}
                </span>
              </div>
              
              <div className="flex justify-between items-center">
                <span className="text-white/80">Total Profit</span>
                <span className={`text-2xl font-bold ${progress.totalProfit >= 0 ? 'text-green-400' : 'text-red-400'}`}>
                  ${progress.totalProfit.toFixed(2)}
                </span>
              </div>

              <div className="pt-4 border-t border-white/20">
                <div className="flex justify-between items-center mb-2">
                  <span className="text-white/80">Max Risk</span>
                  <span className="text-lg font-bold text-red-400">
                    ${maxRiskAmount.toFixed(2)}
                  </span>
                </div>
                <div className="text-sm text-white/60">
                  23% of current balance
                </div>
              </div>
            </div>
          </motion.div>

          {/* Trading Panel */}
          <motion.div
            initial={{ opacity: 0, y: 50 }}
            animate={{ opacity: 1, y: 0 }}
            className="bg-white/10 rounded-2xl p-6"
          >
            <h3 className="text-xl font-bold text-white mb-4 flex items-center gap-2">
              <Sword className="w-6 h-6" />
              Enter Battle
            </h3>

            <div className="space-y-4">
              <div>
                <label className="block text-white/80 mb-2">Risk Amount</label>
                <div className="relative">
                  <DollarSign className="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400 w-5 h-5" />
                  <input
                    type="number"
                    value={tradeAmount}
                    onChange={(e) => setTradeAmount(Number(e.target.value))}
                    max={maxRiskAmount}
                    className="w-full pl-10 pr-4 py-3 bg-white/10 border border-white/20 rounded-lg text-white focus:outline-none focus:ring-2 focus:ring-blue-500"
                    placeholder="Enter amount"
                  />
                </div>
                <div className="text-sm text-white/60 mt-1">
                  Max risk: ${maxRiskAmount.toFixed(2)}
                </div>
              </div>

              <div className="grid grid-cols-2 gap-4">
                <button
                  onClick={() => setTradeAmount(maxRiskAmount * 0.5)}
                  className="py-2 bg-white/10 text-white rounded-lg hover:bg-white/20 transition-all"
                >
                  50% Risk
                </button>
                <button
                  onClick={() => setTradeAmount(maxRiskAmount)}
                  className="py-2 bg-white/10 text-white rounded-lg hover:bg-white/20 transition-all"
                >
                  Max Risk
                </button>
              </div>

              <div>
                <label className="block text-white/80 mb-2">Expected Outcome</label>
                <div className="grid grid-cols-2 gap-4">
                  <button
                    onClick={() => setTradeType('win')}
                    className={`py-3 rounded-lg font-bold transition-all flex items-center justify-center gap-2 ${
                      tradeType === 'win'
                        ? 'bg-green-500 text-white'
                        : 'bg-white/10 text-white hover:bg-green-500/20'
                    }`}
                  >
                    <TrendingUp className="w-5 h-5" />
                    Victory (+30%)
                  </button>
                  <button
                    onClick={() => setTradeType('loss')}
                    className={`py-3 rounded-lg font-bold transition-all flex items-center justify-center gap-2 ${
                      tradeType === 'loss'
                        ? 'bg-red-500 text-white'
                        : 'bg-white/10 text-white hover:bg-red-500/20'
                    }`}
                  >
                    <TrendingDown className="w-5 h-5" />
                    Defeat (-100%)
                  </button>
                </div>
              </div>

              {tradeAmount > 0 && (
                <div className="bg-white/5 rounded-lg p-4">
                  <div className="text-sm text-white/80 mb-2">Battle Preview:</div>
                  <div className="text-white">
                    Risk: <span className="text-red-400">${tradeAmount.toFixed(2)}</span>
                  </div>
                  <div className="text-white">
                    Potential: <span className={tradeType === 'win' ? 'text-green-400' : 'text-red-400'}>
                      {tradeType === 'win' ? '+' : '-'}${(tradeType === 'win' ? tradeAmount * 1.3 : tradeAmount).toFixed(2)}
                    </span>
                  </div>
                  <div className="text-white">
                    New Balance: <span className="font-bold">
                      ${(progress.currentBalance + (tradeType === 'win' ? tradeAmount * 1.3 : -tradeAmount)).toFixed(2)}
                    </span>
                  </div>
                </div>
              )}

              <button
                onClick={handleTrade}
                disabled={tradeAmount <= 0 || tradeAmount > maxRiskAmount || isTrading}
                className="w-full py-4 bg-gradient-to-r from-yellow-500 to-orange-600 text-white rounded-lg font-bold disabled:opacity-50 disabled:cursor-not-allowed hover:from-yellow-600 hover:to-orange-700 transition-all flex items-center justify-center gap-2"
              >
                {isTrading ? (
                  <>
                    <motion.div
                      animate={{ rotate: 360 }}
                      transition={{ repeat: Infinity, duration: 1 }}
                      className="w-5 h-5 border-2 border-white/30 border-t-white rounded-full"
                    />
                    In Battle...
                  </>
                ) : (
                  <>
                    <Sword className="w-5 h-5" />
                    Execute Trade
                  </>
                )}
              </button>
            </div>
          </motion.div>

          {/* Achievements Panel */}
          <motion.div
            initial={{ opacity: 0, x: 50 }}
            animate={{ opacity: 1, x: 0 }}
            className="bg-white/10 rounded-2xl p-6"
          >
            <h3 className="text-xl font-bold text-white mb-4 flex items-center gap-2">
              <Award className="w-6 h-6" />
              Recent Achievements
            </h3>

            <div className="space-y-3">
              {profile.achievements.slice(-5).map((achievement) => (
                <motion.div
                  key={achievement.id}
                  initial={{ opacity: 0, scale: 0.8 }}
                  animate={{ opacity: 1, scale: 1 }}
                  className={`p-3 rounded-lg border ${
                    achievement.rarity === 'legendary'
                      ? 'border-yellow-400 bg-yellow-400/20'
                      : achievement.rarity === 'epic'
                      ? 'border-purple-400 bg-purple-400/20'
                      : achievement.rarity === 'rare'
                      ? 'border-blue-400 bg-blue-400/20'
                      : 'border-gray-400 bg-gray-400/20'
                  }`}
                >
                  <div className="flex items-center gap-3">
                    <span className="text-2xl">{achievement.icon}</span>
                    <div>
                      <div className="text-white font-bold text-sm">
                        {achievement.name}
                      </div>
                      <div className="text-white/60 text-xs">
                        {achievement.description}
                      </div>
                    </div>
                  </div>
                </motion.div>
              ))}

              {profile.achievements.length === 0 && (
                <div className="text-center text-white/60 py-8">
                  <Award className="w-12 h-12 mx-auto mb-2 opacity-50" />
                  <p>Complete trades to unlock achievements!</p>
                </div>
              )}
            </div>
          </motion.div>
        </div>
      </div>
    </div>
  );
};

export default TradingDashboard;
