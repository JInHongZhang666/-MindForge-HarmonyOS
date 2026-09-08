// ═══════════════════════════════════════════
// MindForge Achievement Model — Premium Game System
// ═══════════════════════════════════════════

export interface Achievement {
  id: string
  name: string
  description: string
  icon: string
  category: AchievementCategory
  rarity: AchievementRarity
  unlockedAt: number | null
  progress: number
  target: number
  progressLabel: string
}

export enum AchievementCategory {
  STREAK = 'streak',
  MASTERY = 'mastery',
  INTEGRITY = 'integrity',
  EXPLORATION = 'exploration',
  FOCUS = 'focus',
  SOCIAL = 'social'
}

export enum AchievementRarity {
  COMMON = 'common',
  RARE = 'rare',
  EPIC = 'epic',
  LEGENDARY = 'legendary'
}

export interface AchievementRegistry {
  achievements: Achievement[]
  totalUnlocked: number
  lastUnlockedId: string | null
  lastUnlockedAt: number | null
}

// ═══ 成就定义 ═══
export const ALL_ACHIEVEMENTS: Achievement[] = [
  // ── 连续学习系列 ──
  {
    id: 'streak_3',
    name: '初露锋芒',
    description: '连续学习 3 天',
    icon: '🔥',
    category: AchievementCategory.STREAK,
    rarity: AchievementRarity.COMMON,
    unlockedAt: null,
    progress: 0,
    target: 3,
    progressLabel: '天'
  },
  {
    id: 'streak_7',
    name: '坚持不懈',
    description: '连续学习 7 天',
    icon: '💪',
    category: AchievementCategory.STREAK,
    rarity: AchievementRarity.RARE,
    unlockedAt: null,
    progress: 0,
    target: 7,
    progressLabel: '天'
  },
  {
    id: 'streak_30',
    name: '学习成瘾',
    description: '连续学习 30 天',
    icon: '⚡',
    category: AchievementCategory.STREAK,
    rarity: AchievementRarity.EPIC,
    unlockedAt: null,
    progress: 0,
    target: 30,
    progressLabel: '天'
  },

  // ── 布鲁姆六维系列 ──
  {
    id: 'bloom_all_80',
    name: '六边形战士',
    description: '布鲁姆六维全部达到 80 分',
    icon: '🛡️',
    category: AchievementCategory.MASTERY,
    rarity: AchievementRarity.EPIC,
    unlockedAt: null,
    progress: 0,
    target: 6,
    progressLabel: '维度'
  },
  {
    id: 'bloom_all_90',
    name: '全能学者',
    description: '布鲁姆六维全部达到 90 分',
    icon: '👑',
    category: AchievementCategory.MASTERY,
    rarity: AchievementRarity.LEGENDARY,
    unlockedAt: null,
    progress: 0,
    target: 6,
    progressLabel: '维度'
  },
  {
    id: 'quiz_first',
    name: '初次挑战',
    description: '完成第一次布鲁姆测评',
    icon: '📝',
    category: AchievementCategory.MASTERY,
    rarity: AchievementRarity.COMMON,
    unlockedAt: null,
    progress: 0,
    target: 1,
    progressLabel: '次'
  },

  // ── 诚信答题系列 ──
  {
    id: 'no_paste_3',
    name: '独立思考者',
    description: '累计 3 次零粘贴测评',
    icon: '🧠',
    category: AchievementCategory.INTEGRITY,
    rarity: AchievementRarity.RARE,
    unlockedAt: null,
    progress: 0,
    target: 3,
    progressLabel: '次'
  },
  {
    id: 'no_paste_10',
    name: '学术诚信之星',
    description: '累计 10 次零粘贴测评',
    icon: '💎',
    category: AchievementCategory.INTEGRITY,
    rarity: AchievementRarity.EPIC,
    unlockedAt: null,
    progress: 0,
    target: 10,
    progressLabel: '次'
  },

  // ── 知识探索系列 ──
  {
    id: 'courses_5',
    name: '知识探险家',
    description: '完成 5 个课程学习',
    icon: '🗺️',
    category: AchievementCategory.EXPLORATION,
    rarity: AchievementRarity.RARE,
    unlockedAt: null,
    progress: 0,
    target: 5,
    progressLabel: '个课程'
  },
  {
    id: 'graph_nodes_20',
    name: '知识编织者',
    description: '知识图谱累计超过 20 个节点',
    icon: '🕸️',
    category: AchievementCategory.EXPLORATION,
    rarity: AchievementRarity.RARE,
    unlockedAt: null,
    progress: 0,
    target: 20,
    progressLabel: '节点'
  },

  // ── 专注系列 ──
  {
    id: 'focus_10',
    name: '专注学徒',
    description: '累计完成 10 次专注会话',
    icon: '🎯',
    category: AchievementCategory.FOCUS,
    rarity: AchievementRarity.COMMON,
    unlockedAt: null,
    progress: 0,
    target: 10,
    progressLabel: '次'
  },
  {
    id: 'focus_60min',
    name: '深度心流',
    description: '单次专注超过 60 分钟',
    icon: '🌊',
    category: AchievementCategory.FOCUS,
    rarity: AchievementRarity.RARE,
    unlockedAt: null,
    progress: 0,
    target: 1,
    progressLabel: '次'
  },

  // ── 社交系列 ──
  {
    id: 'first_debate',
    name: '辩手初体验',
    description: '参与第一次 AI 辩论',
    icon: '🎤',
    category: AchievementCategory.SOCIAL,
    rarity: AchievementRarity.COMMON,
    unlockedAt: null,
    progress: 0,
    target: 1,
    progressLabel: '次'
  },
  {
    id: 'debate_5',
    name: '老练辩手',
    description: '参与 5 次 AI 辩论',
    icon: '🏆',
    category: AchievementCategory.SOCIAL,
    rarity: AchievementRarity.RARE,
    unlockedAt: null,
    progress: 0,
    target: 5,
    progressLabel: '次'
  }
]

export function rarityColor(rarity: AchievementRarity): string {
  switch (rarity) {
    case AchievementRarity.COMMON: return '#94A3B8'
    case AchievementRarity.RARE: return '#6366F1'
    case AchievementRarity.EPIC: return '#8B5CF6'
    case AchievementRarity.LEGENDARY: return '#F59E0B'
  }
}

export function rarityLabel(rarity: AchievementRarity): string {
  switch (rarity) {
    case AchievementRarity.COMMON: return '普通'
    case AchievementRarity.RARE: return '稀有'
    case AchievementRarity.EPIC: return '史诗'
    case AchievementRarity.LEGENDARY: return '传说'
  }
}

export function categoryIcon(cat: AchievementCategory): string {
  switch (cat) {
    case AchievementCategory.STREAK: return '🔥'
    case AchievementCategory.MASTERY: return '📊'
    case AchievementCategory.INTEGRITY: return '🛡️'
    case AchievementCategory.EXPLORATION: return '🗺️'
    case AchievementCategory.FOCUS: return '🎯'
    case AchievementCategory.SOCIAL: return '💬'
  }
}
