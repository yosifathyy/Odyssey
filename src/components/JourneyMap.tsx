import React from 'react';
import { motion } from 'framer-motion';
import { Lock, CheckCircle, Target, Crown } from 'lucide-react';
import { TradingLevel, ChallengeProgress } from '../types';

interface JourneyMapProps {
  levels: TradingLevel[];
  progress: ChallengeProgress;
  onLevelSelect: (level: number) => void;
}

const JourneyMap: React.FC<JourneyMapProps> = ({ levels, progress, onLevelSelect }) => {
  const groupedLevels = levels.reduce((acc, level) => {
    if (!acc[level.realm]) {
      acc[level.realm] = [];
    }
    acc[level.realm].push(level);
    return acc;
  }, {} as Record<string, TradingLevel[]>);

  return (
    <div className="min-h-screen bg-gradient-to-br from-indigo-900 via-purple-900 to-pink-900 p-4">
      <div className="max-w-6xl mx-auto">
        <motion.div
          initial={{ opacity: 0, y: -20 }}
          animate={{ opacity: 1, y: 0 }}
          className="text-center mb-8"
        >
          <h1 className="text-4xl md:text-6xl font-bold text-white mb-4">
            <span className="bg-gradient-to-r from-yellow-400 to-orange-500 bg-clip-text text-transparent">
              The Path to Glory
            </span>
          </h1>
          <p className="text-xl text-gray-300">
            Your epic journey through the realms of trading mastery
          </p>
        </motion.div>

        <div className="space-y-8">
          {Object.entries(groupedLevels).map(([realmName, realmLevels], realmIndex) => {
            const firstLevel = realmLevels[0];
            return (
              <motion.div
                key={realmName}
                initial={{ opacity: 0, x: -50 }}
                animate={{ opacity: 1, x: 0 }}
                transition={{ delay: realmIndex * 0.1 }}
                className={`${firstLevel.theme.background} rounded-2xl p-6 border border-white/20`}
              >
                <div className="flex items-center gap-4 mb-6">
                  <div className="text-4xl">{firstLevel.theme.icon}</div>
                  <div>
                    <h2 className="text-2xl font-bold text-white">{realmName}</h2>
                    <p className="text-white/80">
                      Levels {realmLevels[0].level} - {realmLevels[realmLevels.length - 1].level}
                    </p>
                  </div>
                </div>

                <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-5 gap-4">
                  {realmLevels.map((level, levelIndex) => {
                    const isCurrent = level.level === progress.currentLevel;
                    const isAccessible = level.isUnlocked || level.isCompleted;

                    return (
                      <motion.div
                        key={level.level}
                        whileHover={isAccessible ? { scale: 1.05 } : {}}
                        whileTap={isAccessible ? { scale: 0.95 } : {}}
                        onClick={() => isAccessible && onLevelSelect(level.level)}
                        className={`relative p-4 rounded-xl border-2 transition-all cursor-pointer ${
                          isCurrent
                            ? 'border-yellow-400 bg-yellow-400/20 shadow-lg shadow-yellow-400/30'
                            : level.isCompleted
                            ? 'border-green-400 bg-green-400/20'
                            : level.isUnlocked
                            ? 'border-white/40 bg-white/10 hover:border-white/60'
                            : 'border-gray-600 bg-gray-800/50 cursor-not-allowed'
                        }`}
                      >
                        <div className="text-center">
                          <div className="mb-2">
                            {level.isCompleted ? (
                              <CheckCircle className="w-8 h-8 text-green-400 mx-auto" />
                            ) : isCurrent ? (
                              <Target className="w-8 h-8 text-yellow-400 mx-auto" />
                            ) : level.isUnlocked ? (
                              <Crown className="w-8 h-8 text-white mx-auto" />
                            ) : (
                              <Lock className="w-8 h-8 text-gray-500 mx-auto" />
                            )}
                          </div>
                          
                          <h3 className="text-lg font-bold text-white mb-1">
                            Level {level.level}
                          </h3>
                          
                          <p className="text-sm text-white/80 mb-2">
                            ${level.targetBalance.toFixed(0)}
                          </p>
                          
                          {level.isCompleted && (
                            <div className="absolute -top-2 -right-2">
                              <div className="w-6 h-6 bg-green-500 rounded-full flex items-center justify-center">
                                <CheckCircle className="w-4 h-4 text-white" />
                              </div>
                            </div>
                          )}
                          
                          {isCurrent && (
                            <motion.div
                              animate={{ scale: [1, 1.1, 1] }}
                              transition={{ repeat: Infinity, duration: 2 }}
                              className="absolute -top-2 -right-2"
                            >
                              <div className="w-6 h-6 bg-yellow-500 rounded-full flex items-center justify-center">
                                <Target className="w-4 h-4 text-white" />
                              </div>
                            </motion.div>
                          )}
                        </div>
                      </motion.div>
                    );
                  })}
                </div>
              </motion.div>
            );
          })}
        </div>
      </div>
    </div>
  );
};

export default JourneyMap;
