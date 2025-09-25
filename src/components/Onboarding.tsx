import React, { useState } from 'react';
import { motion } from 'framer-motion';
import { Play, Target, DollarSign } from 'lucide-react';
import { TraderArchetype } from '../types';
import { traderArchetypes } from '../data/archetypes';

interface OnboardingProps {
  onComplete: (profile: {
    name: string;
    archetype: TraderArchetype;
    startingBalance: number;
    targetBalance: number;
  }) => void;
}

const Onboarding: React.FC<OnboardingProps> = ({ onComplete }) => {
  const [step, setStep] = useState(1);
  const [name, setName] = useState('');
  const [selectedArchetype, setSelectedArchetype] = useState<TraderArchetype | null>(null);
  const [startingBalance, setStartingBalance] = useState(20);
  const [targetMultiplier, setTargetMultiplier] = useState(26);

  const targetBalance = startingBalance * targetMultiplier;

  const handleComplete = () => {
    if (name && selectedArchetype) {
      onComplete({
        name,
        archetype: selectedArchetype,
        startingBalance,
        targetBalance
      });
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-purple-900 via-blue-900 to-indigo-900 flex items-center justify-center p-4">
      <motion.div
        initial={{ opacity: 0, y: 20 }}
        animate={{ opacity: 1, y: 0 }}
        className="max-w-4xl w-full bg-white/10 backdrop-blur-lg rounded-2xl p-8 border border-white/20"
      >
        <div className="text-center mb-8">
          <h1 className="text-4xl md:text-6xl font-bold text-white mb-4">
            <span className="bg-gradient-to-r from-yellow-400 to-orange-500 bg-clip-text text-transparent">
              The Trader's Odyssey
            </span>
          </h1>
          <p className="text-xl text-gray-300">
            Transform your trading challenge into an epic adventure
          </p>
        </div>

        {step === 1 && (
          <motion.div
            initial={{ opacity: 0, x: 20 }}
            animate={{ opacity: 1, x: 0 }}
            className="space-y-6"
          >
            <h2 className="text-2xl font-bold text-white mb-6">Choose Your Destiny</h2>
            
            <div>
              <label className="block text-white mb-2 font-medium">Trader Name</label>
              <input
                type="text"
                value={name}
                onChange={(e) => setName(e.target.value)}
                placeholder="Enter your trader name"
                className="w-full px-4 py-3 bg-white/10 border border-white/20 rounded-lg text-white placeholder-gray-400 focus:outline-none focus:ring-2 focus:ring-blue-500"
              />
            </div>

            <div>
              <label className="block text-white mb-4 font-medium">Starting Balance</label>
              <div className="relative">
                <DollarSign className="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400 w-5 h-5" />
                <input
                  type="number"
                  value={startingBalance}
                  onChange={(e) => setStartingBalance(Number(e.target.value))}
                  className="w-full pl-10 pr-4 py-3 bg-white/10 border border-white/20 rounded-lg text-white focus:outline-none focus:ring-2 focus:ring-blue-500"
                />
              </div>
              <p className="text-sm text-gray-400 mt-2">Classic challenge starts with $20</p>
            </div>

            <div>
              <label className="block text-white mb-4 font-medium">Target Multiplier</label>
              <input
                type="range"
                min="10"
                max="5000"
                value={targetMultiplier}
                onChange={(e) => setTargetMultiplier(Number(e.target.value))}
                className="w-full h-2 bg-white/20 rounded-lg appearance-none cursor-pointer"
              />
              <div className="flex justify-between text-sm text-gray-400 mt-2">
                <span>10x</span>
                <span className="text-white font-bold">
                  {targetMultiplier}x (${targetBalance.toLocaleString()})
                </span>
                <span>5000x</span>
              </div>
            </div>

            <button
              onClick={() => setStep(2)}
              disabled={!name}
              className="w-full py-3 bg-gradient-to-r from-blue-500 to-purple-600 text-white rounded-lg font-bold disabled:opacity-50 disabled:cursor-not-allowed hover:from-blue-600 hover:to-purple-700 transition-all"
            >
              Continue to Archetype Selection
            </button>
          </motion.div>
        )}

        {step === 2 && (
          <motion.div
            initial={{ opacity: 0, x: 20 }}
            animate={{ opacity: 1, x: 0 }}
            className="space-y-6"
          >
            <h2 className="text-2xl font-bold text-white mb-6">Select Your Trading Archetype</h2>
            
            <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
              {traderArchetypes.map((archetype) => (
                <motion.div
                  key={archetype.id}
                  whileHover={{ scale: 1.02 }}
                  whileTap={{ scale: 0.98 }}
                  onClick={() => setSelectedArchetype(archetype)}
                  className={`p-6 rounded-xl cursor-pointer border-2 transition-all ${
                    selectedArchetype?.id === archetype.id
                      ? 'border-yellow-400 bg-yellow-400/20'
                      : 'border-white/20 bg-white/5 hover:border-white/40'
                  }`}
                >
                  <div className="text-center">
                    <div className="text-4xl mb-4">{archetype.avatar}</div>
                    <h3 className="text-xl font-bold text-white mb-2">{archetype.name}</h3>
                    <p className="text-gray-300 text-sm mb-4">{archetype.description}</p>
                    <div className="flex flex-wrap gap-2 justify-center">
                      {archetype.traits.map((trait, index) => (
                        <span
                          key={index}
                          className="px-2 py-1 bg-white/10 text-xs text-white rounded-full"
                        >
                          {trait}
                        </span>
                      ))}
                    </div>
                  </div>
                </motion.div>
              ))}
            </div>

            <div className="flex gap-4">
              <button
                onClick={() => setStep(1)}
                className="flex-1 py-3 bg-gray-600 text-white rounded-lg font-bold hover:bg-gray-700 transition-all"
              >
                Back
              </button>
              <button
                onClick={handleComplete}
                disabled={!selectedArchetype}
                className="flex-1 py-3 bg-gradient-to-r from-yellow-500 to-orange-600 text-white rounded-lg font-bold disabled:opacity-50 disabled:cursor-not-allowed hover:from-yellow-600 hover:to-orange-700 transition-all flex items-center justify-center gap-2"
              >
                <Play className="w-5 h-5" />
                Begin Odyssey
              </button>
            </div>
          </motion.div>
        )}
      </motion.div>
    </div>
  );
};

export default Onboarding;
