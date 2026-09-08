interface ThemeColors {
  bg: string
  bgAlt: string
  surface: string
  textPrimary: string
  textSecondary: string
  textTertiary: string
  border: string
  divider: string
  brand: string
  brandLight: string
  q1: string
  q1Light: string
  q1Soft: string
  q2: string
  q2Light: string
  q2Soft: string
  q3: string
  q3Light: string
  q3Soft: string
  success: string
  successLight: string
  warning: string
  warningLight: string
  danger: string
  dangerLight: string
  glassBg: string
  glassBorder: string
  glassBgStrong: string
  glassBgSubtle: string
  glassBorderStrong: string
  cardBg: string
  cardPremiumBg: string
  inputBg: string
  skeletonBase: string
  skeletonShine: string
  heroText: string
  headerBg: string
  navBtnBg: string
  overlayColor: string
  chatBubbleAi: string
  tabInactive: string
  tabBorder: string
  decorOrbBrand: string
  decorOrbQ1: string
  decorOrbQ2: string
  decorOrbQ3: string
}

// 亮色主题值
const LIGHT: ThemeColors = {
  bg: '#F8FAFC',
  bgAlt: '#F1F5F9',
  surface: '#FFFFFF',
  textPrimary: '#0F172A',
  textSecondary: '#475569',
  textTertiary: '#94A3B8',
  border: '#E2E8F0',
  divider: '#F1F5F9',
  brand: '#6366F1',
  brandLight: '#EEF2FF',
  q1: '#6366F1',
  q1Light: '#EEF2FF',
  q1Soft: '#E0E7FF',
  q2: '#F97316',
  q2Light: '#FFF7ED',
  q2Soft: '#FFEDD5',
  q3: '#10B981',
  q3Light: '#ECFDF5',
  q3Soft: '#D1FAE5',
  success: '#10B981',
  successLight: '#ECFDF5',
  warning: '#F59E0B',
  warningLight: '#FFFBEB',
  danger: '#EF4444',
  dangerLight: '#FEF2F2',
  glassBg: '#FFFFFFB8',
  glassBorder: '#FFFFFF40',
  cardBg: '#FFFFFF',
  inputBg: '#F9FAFB',
  skeletonBase: '#E5E7EB',
  skeletonShine: '#F3F4F6',
  heroText: '#FFFFFF',
  headerBg: '#6366F1',
  navBtnBg: '#FFFFFF',
  overlayColor: '#00000050',
  glassBgStrong: '#FFFFFFD0',
  glassBgSubtle: '#FFFFFF80',
  glassBorderStrong: '#FFFFFF60',
  cardPremiumBg: '#FBFBFD',
  chatBubbleAi: '#F5F3FF',
  tabInactive: '#94A3B8',
  tabBorder: '#F1F5F9',
  decorOrbBrand: '#6366F1',
  decorOrbQ1: '#6366F1',
  decorOrbQ2: '#F97316',
  decorOrbQ3: '#10B981',
}

// 暗色主题值
const DARK: ThemeColors = {
  bg: '#0F172A',
  bgAlt: '#1E293B',
  surface: '#1E293B',
  textPrimary: '#F8FAFC',
  textSecondary: '#CBD5E1',
  textTertiary: '#94A3B8',
  border: '#334155',
  divider: '#1E293B',
  brand: '#818CF8',
  brandLight: '#1E1B4B',
  q1: '#818CF8',
  q1Light: '#1E1B4B',
  q1Soft: '#312E81',
  q2: '#FB923C',
  q2Light: '#431407',
  q2Soft: '#7C2D12',
  q3: '#34D399',
  q3Light: '#022C22',
  q3Soft: '#064E3B',
  success: '#34D399',
  successLight: '#022C22',
  warning: '#FBBF24',
  warningLight: '#451A03',
  danger: '#F87171',
  dangerLight: '#450A0A',
  glassBg: '#1E293BB8',
  glassBorder: '#FFFFFF1A',
  cardBg: '#1E293B',
  inputBg: '#1E293B',
  skeletonBase: '#334155',
  skeletonShine: '#475569',
  heroText: '#F8FAFC',
  headerBg: '#1E1B4B',
  navBtnBg: '#334155',
  overlayColor: '#00000070',
  glassBgStrong: '#1E293BD0',
  glassBgSubtle: '#1E293B80',
  glassBorderStrong: '#FFFFFF25',
  cardPremiumBg: '#1A2332',
  chatBubbleAi: '#1E1B4B',
  tabInactive: '#64748B',
  tabBorder: '#1E293B',
  decorOrbBrand: '#1E1B4B',
  decorOrbQ1: '#1E1B4B',
  decorOrbQ2: '#431407',
  decorOrbQ3: '#022C22',
}

export class ThemeProvider {
  private static _isDark: boolean = false

  static get isDark(): boolean {
    return ThemeProvider._isDark
  }

  static toggle(): void {
    ThemeProvider._isDark = !ThemeProvider._isDark
  }

  static setDark(enabled: boolean): void {
    ThemeProvider._isDark = enabled
  }

  private static get current(): ThemeColors {
    return ThemeProvider.isDark ? DARK : LIGHT
  }

  // 便捷颜色 getter
  static get bg(): string { return ThemeProvider.current.bg }
  static get bgAlt(): string { return ThemeProvider.current.bgAlt }
  static get surface(): string { return ThemeProvider.current.surface }
  static get textPrimary(): string { return ThemeProvider.current.textPrimary }
  static get textSecondary(): string { return ThemeProvider.current.textSecondary }
  static get textTertiary(): string { return ThemeProvider.current.textTertiary }
  static get border(): string { return ThemeProvider.current.border }
  static get divider(): string { return ThemeProvider.current.divider }
  static get brand(): string { return ThemeProvider.current.brand }
  static get brandLight(): string { return ThemeProvider.current.brandLight }
  static get q1(): string { return ThemeProvider.current.q1 }
  static get q1Light(): string { return ThemeProvider.current.q1Light }
  static get q1Soft(): string { return ThemeProvider.current.q1Soft }
  static get q2(): string { return ThemeProvider.current.q2 }
  static get q2Light(): string { return ThemeProvider.current.q2Light }
  static get q2Soft(): string { return ThemeProvider.current.q2Soft }
  static get q3(): string { return ThemeProvider.current.q3 }
  static get q3Light(): string { return ThemeProvider.current.q3Light }
  static get q3Soft(): string { return ThemeProvider.current.q3Soft }
  static get success(): string { return ThemeProvider.current.success }
  static get successLight(): string { return ThemeProvider.current.successLight }
  static get warning(): string { return ThemeProvider.current.warning }
  static get warningLight(): string { return ThemeProvider.current.warningLight }
  static get danger(): string { return ThemeProvider.current.danger }
  static get dangerLight(): string { return ThemeProvider.current.dangerLight }
  static get glassBg(): string { return ThemeProvider.current.glassBg }
  static get glassBorder(): string { return ThemeProvider.current.glassBorder }
  static get cardBg(): string { return ThemeProvider.current.cardBg }
  static get inputBg(): string { return ThemeProvider.current.inputBg }
  static get skeletonBase(): string { return ThemeProvider.current.skeletonBase }
  static get skeletonShine(): string { return ThemeProvider.current.skeletonShine }
  static get heroText(): string { return ThemeProvider.current.heroText }
  static get headerBg(): string { return ThemeProvider.current.headerBg }
  static get navBtnBg(): string { return ThemeProvider.current.navBtnBg }
  static get overlayColor(): string { return ThemeProvider.current.overlayColor }
  static get chatBubbleAi(): string { return ThemeProvider.current.chatBubbleAi }
  static get glassBgStrong(): string { return ThemeProvider.current.glassBgStrong }
  static get glassBgSubtle(): string { return ThemeProvider.current.glassBgSubtle }
  static get glassBorderStrong(): string { return ThemeProvider.current.glassBorderStrong }
  static get cardPremiumBg(): string { return ThemeProvider.current.cardPremiumBg }
  static get decorOrbBrand(): string { return ThemeProvider.current.decorOrbBrand }
  static get decorOrbQ1(): string { return ThemeProvider.current.decorOrbQ1 }
  static get decorOrbQ2(): string { return ThemeProvider.current.decorOrbQ2 }
  static get decorOrbQ3(): string { return ThemeProvider.current.decorOrbQ3 }
  static get tabInactive(): string { return ThemeProvider.current.tabInactive }
  static get tabBorder(): string { return ThemeProvider.current.tabBorder }
}
