import React, { useState } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { LogOut, User } from 'lucide-react';
import { useAuth } from './hooks/useAuth';
import { useSupabaseTraderProgress } from './hooks/useSupabaseTraderProgress';
import AuthModal from './components/AuthModal';
import Onboarding from './components/Onboarding';
import JourneyMap from './components/JourneyMap';
import TradingDashboard from './components/TradingDashboard';
import { TraderArchetype } from './types';

function App() {
  const { user, loading: authLoading, signOut } = useAuth();
  const {
    profile,
    levels,
    progress,
    loading: dataLoading,
    createProfile,
    addTrade,
    resetProgress
  } = useSupabaseTraderProgress(user);

  const [currentView, setCurrentView] = useState<'journey' | 'trading'>('journey');
  const [selectedLevel, setSelectedLevel] = useState<number>(1);
  const [showAuthModal, setShowAuthModal] = useState(false);

  const handleOnboardingComplete = (profileData: {
    name: string;
    archetype: TraderArchetype;
    startingBalance: number;
    targetBalance: number;
  }) => {
    createProfile(profileData);
  };

  const handleLevelSelect = (level: number) => {
    setSelectedLevel(level);
    setCurrentView('trading');
  };

  const handleTradeComplete = (trade: any) => {
    addTrade(trade);
  };

  const handleSignOut = async () => {
    await signOut();
    setCurrentView('journey');
  };

  const currentLevel = levels.find(l => l.level === selectedLevel);

  if (authLoading) {
    return (
      <div className="min-h-screen bg-gradient-to-br from-gray-900 to-black flex items-center justify-center">
        <motion.div
          animate={{ rotate: 360 }}
          transition={{ repeat: Infinity, duration: 1 }}
          className="w-12 h-12 border-4 border-blue-500/30 border-t-blue-500 rounded-full"
        />
      </div>
    );
  }

  if (!user) {
    return (
      <>
        <div className="min-h-screen bg-gradient-to-br from-gray-900 via-black to-gray-900 flex items-center justify-center p-4">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
            className="text-center max-w-2xl"
          >
            <h1 className="text-5xl md:text-7xl font-bold text-white mb-6">
              <span className="bg-gradient-to-r from-yellow-400 to-orange-500 bg-clip-text text-transparent">
                The Trader's Odyssey
              </span>
            </h1>
            <p className="text-xl text-gray-300 mb-8">
              Transform your trading journey into an epic adventure. Progress through 30 levels 
              from $20 to $52,000+ in the ultimate gamified trading challenge.
            </p>
            <div className="flex gap-4 justify-center">
              <button
                onClick={() => setShowAuthModal(true)}
                className="px-8 py-4 bg-gradient-to-r from-blue-500 to-purple-600 text-white rounded-xl font-bold hover:from-blue-600 hover:to-purple-700 transition-all flex items-center gap-2 shadow-lg hover:shadow-purple-500/50"
              >
                <User className="w-5 h-5" />
                Start Your Odyssey
              </button>
            </div>
          </motion.div>
        </div>
        <AuthModal isOpen={showAuthModal} onClose={() => setShowAuthModal(false)} />
      </>
    );
  }

  if (dataLoading) {
    return (
      <div className="min-h-screen bg-gradient-to-br from-gray-900 to-black flex items-center justify-center">
        <div className="text-center">
          <motion.div
            animate={{ rotate: 360 }}
            transition={{ repeat: Infinity, duration: 1 }}
            className="w-12 h-12 border-4 border-blue-500/30 border-t-blue-500 rounded-full mx-auto mb-4"
          />
          <p className="text-white/80">Loading your odyssey...</p>
        </div>
      </div>
    );
  }

  if (!profile) {
    return (
      <>
        <Onboarding onComplete={handleOnboardingComplete} />
        <button
          onClick={handleSignOut}
          className="fixed bottom-4 right-4 p-4 bg-red-600/80 backdrop-blur-sm text-white rounded-full shadow-lg hover:bg-red-700 transition-all z-50"
          title="Sign Out"
        >
          <LogOut className="w-6 h-6" />
        </button>
      </>
    );
  }

  return (
    <div className="min-h-screen bg-gray-900">
      <AnimatePresence mode="wait">
        {currentView === 'journey' ? (
          <motion.div
            key="journey"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
          >
            <JourneyMap
              levels={levels}
              progress={progress}
              onLevelSelect={handleLevelSelect}
            />
          </motion.div>
        ) : currentView === 'trading' && currentLevel ? (
          <motion.div
            key="trading"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
          >
            <TradingDashboard
              profile={profile}
              currentLevel={currentLevel}
              progress={progress}
              onTrade={handleTradeComplete}
              onBack={() => setCurrentView('journey')}
            />
          </motion.div>
        ) : null}
      </AnimatePresence>
      
      {process.env.NODE_ENV === 'development' && (
        <button
          onClick={resetProgress}
          className="fixed bottom-4 left-4 p-3 bg-red-600/80 backdrop-blur-sm text-white rounded-full shadow-lg hover:bg-red-700 transition-all z-50"
          title="Reset Progress"
        >
          🔄
        </button>
      )}

      <div className="fixed top-4 right-4 bg-black/50 backdrop-blur-lg text-white p-4 rounded-xl border border-white/20 z-50">
        <div className="text-sm space-y-1">
          <div>👤 {profile.name} ({profile.archetype.avatar})</div>
          <div>💰 ${progress.currentBalance.toFixed(2)}</div>
          <div>📊 Level {progress.currentLevel}/30</div>
          <div>🎯 {progress.winRate.toFixed(1)}% Win Rate</div>
          <div>🔥 {progress.consecutiveWins} Streak</div>
          <div>🏆 {profile.achievements.length} Achievements</div>
        </div>
      </div>

      <button
        onClick={handleSignOut}
        className="fixed bottom-4 right-4 p-4 bg-red-600/80 backdrop-blur-sm text-white rounded-full shadow-lg hover:bg-red-700 transition-all z-50"
        title="Sign Out"
      >
        <LogOut className="w-6 h-6" />
      </button>
    </div>
  );
}

export default App;
