import { TraderArchetype } from '../types';

export const traderArchetypes: TraderArchetype[] = [
  {
    id: 'warrior',
    name: 'The Market Warrior',
    description: 'Aggressive and bold, thrives on high-stakes trades and quick decisions.',
    avatar: '⚔️',
    color: 'bg-red-500',
    traits: ['Aggressive', 'Quick Decision Maker', 'High Risk Tolerance']
  },
  {
    id: 'sage',
    name: 'The Trading Sage',
    description: 'Methodical and wise, relies on deep analysis and patience.',
    avatar: '🧙‍♂️',
    color: 'bg-blue-500',
    traits: ['Analytical', 'Patient', 'Risk Conscious']
  },
  {
    id: 'hunter',
    name: 'The Opportunity Hunter',
    description: 'Stealthy and calculated, waits for perfect setups.',
    avatar: '🏹',
    color: 'bg-green-500',
    traits: ['Selective', 'Precise', 'Setup Focused']
  },
  {
    id: 'guardian',
    name: 'The Capital Guardian',
    description: 'Conservative and protective, prioritizes capital preservation.',
    avatar: '🛡️',
    color: 'bg-yellow-500',
    traits: ['Conservative', 'Protective', 'Steady Growth']
  }
];
