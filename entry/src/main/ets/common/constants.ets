// ═══════════════════════════════════════════
// MindForge Design Token System v4.0 - Premium Edition
// ArkTS strict mode compatible
// ═══════════════════════════════════════════

// ── 主色调 ──
export const COLOR_PRIMARY = '#6366F1'
export const COLOR_PRIMARY_DARK = '#4F46E5'
export const COLOR_PRIMARY_LIGHT = '#EEF1FE'
export const COLOR_ACCENT = '#A855F7'

// ── 品牌渐变token ──
export const COLOR_BRAND_GRADIENT_START = '#6366F1'
export const COLOR_BRAND_GRADIENT_END = '#8B5CF6'

// ── 三问颜色 - 更精致柔和 ──
export const COLOR_Q1 = '#6366F1'
export const COLOR_Q1_LIGHT = '#EEF2FF'
export const COLOR_Q1_SOFT = '#E0E7FF'
export const COLOR_Q2 = '#F97316'
export const COLOR_Q2_LIGHT = '#FFF7ED'
export const COLOR_Q2_SOFT = '#FFEDD5'
export const COLOR_Q3 = '#10B981'
export const COLOR_Q3_LIGHT = '#ECFDF5'
export const COLOR_Q3_SOFT = '#D1FAE5'

// ── 中性色 - 更精致的层次感 ──
export const COLOR_BG = '#F8FAFC'
export const COLOR_BG_ALT = '#F1F5F9'
export const COLOR_SURFACE = '#FFFFFF'
export const COLOR_TEXT_PRIMARY = '#0F172A'
export const COLOR_TEXT_SECONDARY = '#475569'
export const COLOR_TEXT_TERTIARY = '#94A3B8'
export const COLOR_BORDER = '#E2E8F0'
export const COLOR_DIVIDER = '#F1F5F9'

// ── 暗色模式颜色 ──
export const COLOR_DARK_BG = '#0F172A'
export const COLOR_DARK_BG_ALT = '#1E293B'
export const COLOR_DARK_SURFACE = '#1E293B'
export const COLOR_DARK_SURFACE_ELEVATED = '#334155'
export const COLOR_DARK_TEXT_PRIMARY = '#F8FAFC'
export const COLOR_DARK_TEXT_SECONDARY = '#CBD5E1'
export const COLOR_DARK_TEXT_TERTIARY = '#94A3B8'
export const COLOR_DARK_BORDER = '#334155'

export const COLOR_DARK_Q1 = '#818CF8'
export const COLOR_DARK_Q1_LIGHT = '#1E1B4B'
export const COLOR_DARK_Q2 = '#FB923C'
export const COLOR_DARK_Q2_LIGHT = '#431407'
export const COLOR_DARK_Q3 = '#34D399'
export const COLOR_DARK_Q3_LIGHT = '#022C22'

// ── 功能色 ──
export const COLOR_SUCCESS = '#10B981'
export const COLOR_SUCCESS_LIGHT = '#ECFDF5'
export const COLOR_WARNING = '#F59E0B'
export const COLOR_WARNING_LIGHT = '#FFFBEB'
export const COLOR_DANGER = '#EF4444'
export const COLOR_DANGER_LIGHT = '#FEF2F2'

// ── 专注计时器颜色 ──
export const COLOR_FOCUS = '#6366F1'
export const COLOR_FOCUS_LIGHT = '#EEF2FF'
export const COLOR_BREAK = '#10B981'
export const COLOR_BREAK_LIGHT = '#ECFDF5'

// ── 健康度颜色 ──
export const COLOR_HEALTHY = '#10B981'
export const COLOR_FADING = '#F59E0B'
export const COLOR_CRITICAL = '#EF4444'

// ── 番茄钟默认时长 ──
export const FOCUS_DEFAULT_MINUTES = 25
export const BREAK_DEFAULT_MINUTES = 5
export const FOCUS_LONG_BREAK_MINUTES = 15

// ── 玻璃态效果颜色 ──
export const GLASS_BACKGROUND = '#FFFFFFB8'
export const GLASS_BACKGROUND_DARK = '#1E293BB8'
export const GLASS_BORDER = '#FFFFFF40'
export const GLASS_BORDER_DARK = '#FFFFFF1A'

// ── 渐变 - 更丰富的渐变效果 ──
export const GRADIENT_HERO = ['#6366F1', '#8B5CF6', '#EC4899']
export const GRADIENT_HERO_ALT = ['#6366F1', '#4F46E5']
export const GRADIENT_Q1 = ['#6366F1', '#8B5CF6']
export const GRADIENT_Q2 = ['#F97316', '#FB923C']
export const GRADIENT_Q3 = ['#10B981', '#34D399']
export const GRADIENT_SUNSET = ['#F97316', '#EC4899', '#8B5CF6']
export const GRADIENT_OCEAN = ['#0EA5E9', '#6366F1']
export const GRADIENT_FOREST = ['#10B981', '#06B6D4']

// ── 阴影层级 - 更精致的阴影 ──
export interface ShadowToken {
  radius: number
  color: string
  offsetX: number
  offsetY: number
}

export const SHADOW_XS: ShadowToken = { radius: 2, color: '#00000005', offsetX: 0, offsetY: 1 }
export const SHADOW_SM: ShadowToken = { radius: 6, color: '#00000008', offsetX: 0, offsetY: 2 }
export const SHADOW_MD: ShadowToken = { radius: 16, color: '#00000010', offsetX: 0, offsetY: 6 }
export const SHADOW_LG: ShadowToken = { radius: 32, color: '#00000015', offsetX: 0, offsetY: 12 }
export const SHADOW_XL: ShadowToken = { radius: 48, color: '#00000018', offsetX: 0, offsetY: 20 }

export const SHADOW_GLOW_Q1: ShadowToken = { radius: 24, color: '#6366F140', offsetX: 0, offsetY: 8 }
export const SHADOW_GLOW_Q2: ShadowToken = { radius: 24, color: '#F9731640', offsetX: 0, offsetY: 8 }
export const SHADOW_GLOW_Q3: ShadowToken = { radius: 24, color: '#10B98140', offsetX: 0, offsetY: 8 }

export interface CourseStatusMap {
  INACTIVE: number
  ACTIVE: number
  COMPLETED: number
  ARCHIVED: number
}

export const COURSE_STATUS: CourseStatusMap = {
  INACTIVE: 0,
  ACTIVE: 1,
  COMPLETED: 2,
  ARCHIVED: 3
}

export const BLOOM_LEVELS: string[] = ['记忆', '理解', '应用', '分析', '评价', '创造']

export const Q_LABELS: string[] = ['核心心智模型', '学术分歧挖掘', '深度测评']
export const Q_NUMBERS: string[] = ['第一问', '第二问', '第三问']
export const Q_ICONS: string[] = ['◇', '◈', '◆']

// ── 图标尺寸Token ──
export const ICON_SIZE_XS = 12
export const ICON_SIZE_SM = 14
export const ICON_SIZE_MD = 18
export const ICON_SIZE_LG = 22
export const ICON_SIZE_XL = 28
export const ICON_SIZE_2XL = 36

// ── 行高Token ──
export const LINE_HEIGHT_TIGHT = 1.25
export const LINE_HEIGHT_NORMAL = 1.5
export const LINE_HEIGHT_RELAXED = 1.75

// ── 模糊Token ──
export const BACKDROP_BLUR_SM = 10
export const BACKDROP_BLUR_MD = 20
export const BACKDROP_BLUR_LG = 30

// ── 按钮高度Token ──
export const BTN_HEIGHT_SM = 36
export const BTN_HEIGHT_MD = 44
export const BTN_HEIGHT_LG = 52
export const BTN_HEIGHT_XL = 56

// ── 导航按钮 ──
export const NAV_BACK_BTN_SIZE = 40

// ── 卡片内边距Token ──
export const CARD_PADDING_SM = 12
export const CARD_PADDING_MD = 16
export const CARD_PADDING_LG = 20
export const CARD_PADDING_XL = 24

export interface StorageKeyMap {
  COURSES: string
  CHAT_RECORDS: string
  EVALUATIONS: string
  USER_PROFILE: string
  APP_SETTINGS: string
  DAILY_GOAL: string
  STREAK_DATA: string
  HEALTH_DATA: string
  FOCUS_SESSIONS: string
  GOALS: string
}

export const STORAGE_KEYS: StorageKeyMap = {
  COURSES: 'mindforge_courses',
  CHAT_RECORDS: 'mindforge_chat_records',
  EVALUATIONS: 'mindforge_evaluations',
  USER_PROFILE: 'mindforge_user_profile',
  APP_SETTINGS: 'mindforge_app_settings',
  DAILY_GOAL: 'mindforge_daily_goal',
  STREAK_DATA: 'mindforge_streak_data',
  HEALTH_DATA: 'mindforge_health_data',
  FOCUS_SESSIONS: 'mindforge_focus_sessions',
  GOALS: 'mindforge_goals'
}

// ── 专注计时器状态持久化 Key ──
export const STORAGE_KEY_FOCUS_TIMER_STATE = 'mindforge_focus_timer_state'

// ── 专注计时器 AppStorage Keys (跨页面状态共享) ──
export const APPKV_FOCUS_ACTIVE = 'mindforge_focus_active'
export const APPKV_FOCUS_REMAINING = 'mindforge_focus_remaining'
export const APPKV_FOCUS_PROGRESS = 'mindforge_focus_progress'
export const APPKV_FOCUS_IS_BREAK = 'mindforge_focus_isbreak'
export const APPKV_FOCUS_COURSE = 'mindforge_focus_course'
export const APPKV_FOCUS_COMPLETED = 'mindforge_focus_completed'
export const APPKV_FOCUS_PAUSED = 'mindforge_focus_paused'

// ── 排版Token ──
export const FONT_SIZE_XS = 10
export const FONT_SIZE_SM = 12
export const FONT_SIZE_BASE = 14
export const FONT_SIZE_MD = 16
export const FONT_SIZE_LG = 18
export const FONT_SIZE_XL = 20
export const FONT_SIZE_2XL = 24
export const FONT_SIZE_3XL = 28
export const FONT_SIZE_4XL = 32

// ── 间距Token ──
export const SPACE_1 = 4
export const SPACE_2 = 8
export const SPACE_3 = 12
export const SPACE_4 = 16
export const SPACE_5 = 20
export const SPACE_6 = 24
export const SPACE_8 = 32
export const SPACE_10 = 40

// ── 圆角Token ──
export const RADIUS_SM = 6
export const RADIUS_MD = 10
export const RADIUS_LG = 16
export const RADIUS_XL = 20
export const RADIUS_2XL = 24
export const RADIUS_3XL = 32
export const RADIUS_FULL = 9999

// ── 动画时长Token ──
export const DURATION_FAST = 150
export const DURATION_NORMAL = 300
export const DURATION_SLOW = 500
export const DURATION_VERY_SLOW = 800

// ── 透明度层级 ──
export const OPACITY_LOW = 0.4
export const OPACITY_MEDIUM = 0.6
export const OPACITY_HIGH = 0.8

// ═══════════════════════════════════════════
// v5.0 新增 Token
// ═══════════════════════════════════════════

// ── 字体族Token ──
export const FONT_FAMILY_MONO = 'monospace'
export const FONT_FAMILY_DEFAULT = ''

// ── 微交互预设 ──
export const PRESS_SCALE = 0.96
export const PRESS_SCALE_DURATION = 150
export const HOVER_LIFT_DISTANCE = -2
export const HOVER_LIFT_DURATION = 200

// ── 页面转场预设 ──
export const PAGE_TRANSITION_DURATION = 300
export const PAGE_TRANSITION_DURATION_RETURN = 250
export const TAB_FADE_DURATION = 200

// ── 组件动画时长 ──
export const DURATION_PRESS = 150
export const DURATION_HOVER = 200
export const DURATION_TOGGLE = 250
export const DURATION_EXPAND = 300
export const DURATION_SHIMMER = 1500
export const DURATION_ENTRY_STAGGER = 80

// ── 骨骼屏动画色 ──
export const SKELETON_BASE_LIGHT = '#E5E7EB'
export const SKELETON_SHINE_LIGHT = '#F3F4F6'
export const SKELETON_BASE_DARK = '#334155'
export const SKELETON_SHINE_DARK = '#475569'

// ── 遮罩颜色Token ──
export const OVERLAY_COLOR = '#00000050'
export const OVERLAY_COLOR_LIGHT = '#00000030'
export const OVERLAY_COLOR_DARK = '#00000070'

// ── 品牌色梯度（暗色） ──
export const GRADIENT_HERO_DARK_START = '#1E1B4B'
export const GRADIENT_HERO_DARK_MID = '#312E81'
export const GRADIENT_HERO_DARK_END = '#0F172A'

// ── 聊天气泡颜色Token ──
export const CHAT_BUBBLE_USER = '#6366F1'
export const CHAT_BUBBLE_AI_LIGHT = '#F5F3FF'
export const CHAT_BUBBLE_AI_DARK = '#1E1B4B'

// ═══════════════════════════════════════════
// v6.0 SM-2 间隔复习 Token
// ═══════════════════════════════════════════

// SM-2 算法默认参数
export const SM2_DEFAULT_EASE_FACTOR = 2.5
export const SM2_MIN_EASE_FACTOR = 1.3
export const SM2_DEFAULT_INTERVAL = 0
export const SM2_DEFAULT_REPETITIONS = 0
export const SM2_FIRST_INTERVAL = 1    // 第一次成功后的间隔（天）
export const SM2_SECOND_INTERVAL = 6   // 第二次成功后的间隔（天）

// 评分质量等级
export const SM2_QUALITY_BLACKOUT = 0     // 完全忘记
export const SM2_QUALITY_HARD = 1         // 回忆错误但答案熟悉
export const SM2_QUALITY_STRUGGLE = 2     // 回忆错误但感觉熟悉
export const SM2_QUALITY_HESITANT = 3     // 费力但正确
export const SM2_QUALITY_GOOD = 4         // 正确稍有犹豫
export const SM2_QUALITY_PERFECT = 5      // 完美快速

// 评分按钮配置
export interface QualityOption {
  label: string
  quality: number
  color: string
  description: string
}

export const SM2_QUALITY_OPTIONS: QualityOption[] = [
  { label: '完全忘了', quality: 0, color: '#EF4444', description: '完全不记得' },
  { label: '很困难', quality: 1, color: '#F97316', description: '答案熟悉但想不起' },
  { label: '有些印象', quality: 2, color: '#F59E0B', description: '看到答案才想起' },
  { label: '有些犹豫', quality: 3, color: '#3B82F6', description: '费力但正确' },
  { label: '顺利想起', quality: 4, color: '#10B981', description: '正确稍有犹豫' },
  { label: '非常熟悉', quality: 5, color: '#6366F1', description: '完美快速' }
]

// 闪卡来源类型
export const SR_SOURCE_AI_GRAPH = 'ai_graph'
export const SR_SOURCE_AI_QUIZ_MISS = 'ai_quiz_miss'
export const SR_SOURCE_MANUAL = 'manual'

// 复习提醒
export const DEFAULT_REVIEW_REMINDER_HOUR = 9
export const REVIEW_STREAK_WARNING_DAYS = 3
export const DAILY_NEW_CARD_LIMIT = 20

// 引导提示Key
export const ONBOARDING_KEY_Q1 = 'q1_guided'
export const ONBOARDING_KEY_Q2 = 'q2_guided'
export const ONBOARDING_KEY_Q3 = 'q3_guided'
export const ONBOARDING_KEY_FIRST_QUIZ_DONE = 'first_quiz_done'
export const ONBOARDING_KEY_FIRST_DASHBOARD = 'first_dashboard'
export const ONBOARDING_KEY_STREAK_WARNING = 'streak_warning'
export const ONBOARDING_KEY_COURSE_COMPLETE = 'course_complete'

// ═══════════════════════════════════════════
// v7.0 Premium 视觉升级 Token
// ═══════════════════════════════════════════

// ── 装饰性页面背景渐变球 ──
export const GRADIENT_DECOR_BRAND = ['#6366F1', '#EC4899']
export const GRADIENT_DECOR_Q1 = ['#6366F1', '#A78BFA']
export const GRADIENT_DECOR_Q2 = ['#F97316', '#FBBF24']
export const GRADIENT_DECOR_Q3 = ['#10B981', '#6EE7B7']
export const GRADIENT_DECOR_DARK_BRAND = ['#1E1B4B', '#312E81']
export const GRADIENT_DECOR_DARK_Q1 = ['#1E1B4B', '#312E81']
export const GRADIENT_DECOR_DARK_Q2 = ['#431407', '#7C2D12']
export const GRADIENT_DECOR_DARK_Q3 = ['#022C22', '#064E3B']

// ── 卡片顶部渐变色带（3px 装饰条） ──
export const GRADIENT_ACCENT_Q1 = ['#6366F1', '#8B5CF6']
export const GRADIENT_ACCENT_Q2 = ['#F97316', '#FB923C']
export const GRADIENT_ACCENT_Q3 = ['#10B981', '#34D399']
export const GRADIENT_ACCENT_PRIMARY = ['#6366F1', '#818CF8']
export const GRADIENT_ACCENT_GOLD = ['#F59E0B', '#FBBF24']

// ── 高级阴影（多层次深度） ──
export const SHADOW_CARD_PREMIUM: ShadowToken = { radius: 24, color: '#0000000C', offsetX: 0, offsetY: 10 }
export const SHADOW_CARD_RAISED: ShadowToken = { radius: 8, color: '#00000008', offsetX: 0, offsetY: 3 }
export const SHADOW_CARD_INSET: ShadowToken = { radius: 2, color: '#00000004', offsetX: 0, offsetY: 0 }
export const SHADOW_BTN_GLOW: ShadowToken = { radius: 12, color: '#6366F130', offsetX: 0, offsetY: 4 }

// ── 增强玻璃态 ──
export const GLASS_BG_STRONG = '#FFFFFFD0'
export const GLASS_BG_STRONG_DARK = '#1E293BD0'
export const GLASS_BG_SUBTLE = '#FFFFFF80'
export const GLASS_BG_SUBTLE_DARK = '#1E293B80'
export const GLASS_BORDER_STRONG = '#FFFFFF60'
export const GLASS_BORDER_STRONG_DARK = '#FFFFFF25'

// ── 动效曲线 ──
export const CURVE_SPRING = Curve.Friction
export const CURVE_BOUNCE = Curve.EaseOut
export const CURVE_SMOOTH = Curve.FastOutSlowIn
export const STAGGER_DELAY = 80
export const STAGGER_BASE_DELAY = 60
export const DURATION_ENTER = 400
export const DURATION_SPRING = 500
export const CARD_HOVER_SCALE = 1.02

// ── 排版扩展 ──
export const FONT_SIZE_DISPLAY = 40
export const FONT_SIZE_HERO = 56

// ── 装饰球尺寸 ──
export const DECOR_ORB_SIZE_LG = 220
export const DECOR_ORB_SIZE_MD = 160
export const DECOR_ORB_SIZE_SM = 100

// 存储Key
export const STORAGE_KEY_REVIEW_CARDS = 'review_cards'
export const STORAGE_KEY_ONBOARDING_STATE = 'mindforge_onboarding_state'
export const STORAGE_KEY_USER_LOGGED_IN = 'mindforge_user_logged_in'
export const STORAGE_KEY_AVATAR_DIR = 'avatars'

// ── 头像预设 ──
export interface AvatarPreset {
  id: string
  emoji: string
  colors: [string, string]
}

export const AVATAR_PRESETS: AvatarPreset[] = [
  { id: 'magic', emoji: '🔮', colors: ['#6366F1', '#8B5CF6'] },
  { id: 'star', emoji: '🌟', colors: ['#F59E0B', '#FBBF24'] },
  { id: 'leaf', emoji: '🍀', colors: ['#10B981', '#34D399'] },
  { id: 'fire', emoji: '🔥', colors: ['#F97316', '#FB923C'] },
  { id: 'diamond', emoji: '💎', colors: ['#06B6D4', '#22D3EE'] },
  { id: 'moon', emoji: '🌙', colors: ['#EC4899', '#F472B6'] },
]

// ═══════════════════════════════════════════
// v8.0 动画增强 Token
// ═══════════════════════════════════════════

// ── 弹簧物理参数 ──
export const SPRING_STIFFNESS = 200
export const SPRING_DAMPING = 10
export const SPRING_MASS = 1
export const SPRING_VELOCITY = 0

// ── 交错动画延迟 ──
export const STAGGER_LIST_SLOW = 80    // 列表慢交错
export const STAGGER_LIST_FAST = 50    // 列表快交错
export const STAGGER_GRID = 70         // 网格交错
export const STAGGER_CHAT = 120        // 聊天消息交错

// ── 按压缩放 ──
export const PRESS_SCALE_VALUE = 0.96
export const PRESS_DURATION_MS = 100
export const PRESS_RELEASE_DURATION_MS = 200

// ── 翻转动画 ──
export const FLIP_DURATION_MS = 400
export const FLIP_PERSPECTIVE_PX = 800

// ── 骨架屏闪光 ──
export const SHIMMER_DURATION = 1500
export const SHIMMER_GRADIENT_START = 0
export const SHIMMER_GRADIENT_END = 1

// ── 呼吸脉冲 ──
export const BREATHING_PERIOD_MS = 3000
export const BREATHING_AMPLITUDE = 0.06

// ── 页面转场 ──
export const PAGE_SLIDE_DISTANCE = 30
export const PAGE_FADE_DURATION = 250

// ── Card hover ──
export const CARD_PRESS_ELEVATION = -2

// ── Stripe 风格按钮 ──
export const BTN_RADIUS_PILL = 9999
export const BTN_PADDING_PILL_H = 16
export const BTN_PADDING_PILL_V = 8
