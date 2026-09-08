// ═══════════════════════════════════════════
// ReportGenerator — AI 学习周报 & 趋势分析
// ═══════════════════════════════════════════
import { AIService, ChatMessage } from './AIService'
import { EvaluationReport } from '../model/EvaluationModel'
import { DashboardData } from '../model/DashboardModel'
import { DailyTimeData } from './TimeTracker'

const TAG = 'ReportGenerator'

export interface WeeklyReport {
  weekLabel: string
  generatedAt: number
  totalStudyMinutes: number
  courseCount: number
  quizCompleted: number
  dimensionChanges: DimensionChange[]
  keyInsight: string
  weakAreaAdvice: string
  nextWeekPlan: string
  motivationalQuote: string
  sparkEarned: number
}

export interface DimensionChange {
  dimension: string
  previousScore: number
  currentScore: number
  change: number
  trend: 'up' | 'down' | 'stable'
}

export class ReportGenerator {

  // ═══ 生成周报 ═══
  static async generateWeeklyReport(
    dashboard: DashboardData,
    recentReports: EvaluationReport[],
    dailyData: DailyTimeData[],
    previousWeekReports: EvaluationReport[]
  ): Promise<WeeklyReport> {

    // 计算本周总时长
    let totalMinutes = 0
    for (const d of dailyData) {
      totalMinutes += d.minutes
    }

    // 维度对比
    const dimensionChanges = ReportGenerator.computeDimensionChanges(
      dashboard.dimensionScores,
      ReportGenerator.averageDimensions(previousWeekReports)
    )

    // 构建 LLM 提示
    const dataSummary = ReportGenerator.buildDataSummary(
      dashboard, totalMinutes, dimensionChanges, recentReports
    )

    const prompt = `基于以下学习数据，生成一份激励人心的学习周报。\n${dataSummary}\n\n请以JSON格式返回：\n{"keyInsight":"核心洞察(100字内)","weakAreaAdvice":"薄弱环节建议(100字内)","nextWeekPlan":"下周学习建议(100字内)","motivationalQuote":"一句学习名言"}\n只返回JSON。`

    const systemPrompt = '你是学习教练和数据分析师。基于数据生成精准、温暖的周报。风格：专业但不枯燥，鼓励但不浮夸。'

    try {
      const msgs: ChatMessage[] = [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: prompt }
      ]
      const response = await AIService.callLLMWithMessagesForChat(msgs)

      const jsonMatch = response.match(/\{[\s\S]*\}/)
      if (jsonMatch) {
        const parsed = JSON.parse(jsonMatch[0]) as Record<string, string>
        const now = new Date()
        const weekLabel = `${now.getFullYear()}年第${ReportGenerator.getWeekNumber(now)}周`

        return {
          weekLabel,
          generatedAt: Date.now(),
          totalStudyMinutes: totalMinutes,
          courseCount: dashboard.activeCourseCount,
          quizCompleted: recentReports.length,
          dimensionChanges,
          keyInsight: parsed['keyInsight'] ?? '本周学习投入稳定，继续保持！',
          weakAreaAdvice: parsed['weakAreaAdvice'] ?? '建议关注薄弱维度，针对性加强练习。',
          nextWeekPlan: parsed['nextWeekPlan'] ?? '按照当前节奏继续推进，重点关注测评中的薄弱环节。',
          motivationalQuote: parsed['motivationalQuote'] ?? '学习不是填满水桶，而是点燃火焰。',
          sparkEarned: 25
        }
      }
    } catch (_) {
      // LLM 不可用，降级
    }

    return ReportGenerator.localWeeklyReport(dashboard, totalMinutes, dimensionChanges, recentReports)
  }

  // ═══ 对比分析 ═══
  static async generateComparison(
    current: DashboardData,
    previous: DashboardData | null
  ): Promise<string> {
    if (!previous) return '这是你的第一份学习报告，期待看到你的成长轨迹！'

    const healthChange = current.knowledgeHealth - previous.knowledgeHealth
    const timeChange = current.totalStudyMinutes - previous.totalStudyMinutes

    let comparison = ''
    if (healthChange > 5) comparison += `知识健康度提升了 ${healthChange}%，学习效果显著改善！`
    else if (healthChange < -5) comparison += `知识健康度下降了 ${Math.abs(healthChange)}%，建议增加复习频率。`
    else comparison += '知识健康度保持稳定。'

    if (timeChange > 60) comparison += ` 学习时长增加了 ${Math.round(timeChange / 60 * 10) / 10} 小时，学习热情高涨！`
    else if (timeChange < -30) comparison += ` 学习时长有所减少，记得保持学习节奏哦。`

    return comparison
  }

  // ═══ 生成分享海报数据 ═══
  static generateShareData(report: WeeklyReport): Record<string, string | number> {
    return {
      weekLabel: report.weekLabel,
      totalStudyHours: Math.round(report.totalStudyMinutes / 60 * 10) / 10,
      courseCount: report.courseCount,
      quizCompleted: report.quizCompleted,
      keyInsight: report.keyInsight,
      sparkEarned: report.sparkEarned
    }
  }

  // ── 内部方法 ──

  private static buildDataSummary(
    dashboard: DashboardData,
    totalMinutes: number,
    changes: DimensionChange[],
    reports: EvaluationReport[]
  ): string {
    const dimNames = ['记忆', '理解', '应用', '分析', '评价', '创造']
    let summary = `学习数据摘要：\n`
    summary += `- 本周学习时长：${Math.round(totalMinutes / 60 * 10) / 10}小时\n`
    summary += `- 连续学习：${dashboard.streak}天\n`
    summary += `- 知识健康度：${dashboard.knowledgeHealth}%\n`
    summary += `- 完成测评：${reports.length}次\n`
    summary += `- 复习完成率：${dashboard.reviewCompletionRate}%\n\n`
    summary += `布鲁姆六维得分：\n`
    for (let i = 0; i < 6; i++) {
      const score = dashboard.dimensionScores[i] ?? 0
      const change = changes[i]
      const arrow = change ? (change.trend === 'up' ? '↑' : change.trend === 'down' ? '↓' : '→') : ''
      summary += `  ${dimNames[i]}: ${score}分 ${arrow}${change ? change.change : 0}\n`
    }
    if (dashboard.weakDimensions.length > 0) {
      summary += `\n薄弱维度：${dashboard.weakDimensions.join('、')}`
    }
    return summary
  }

  private static computeDimensionChanges(
    current: number[],
    previous: number[]
  ): DimensionChange[] {
    const dimNames = ['记忆', '理解', '应用', '分析', '评价', '创造']
    const changes: DimensionChange[] = []
    for (let i = 0; i < 6; i++) {
      const cur = current[i] ?? 0
      const prev = previous[i] ?? 0
      const diff = cur - prev
      changes.push({
        dimension: dimNames[i],
        previousScore: prev,
        currentScore: cur,
        change: diff,
        trend: diff > 3 ? 'up' : diff < -3 ? 'down' : 'stable'
      })
    }
    return changes
  }

  private static averageDimensions(reports: EvaluationReport[]): number[] {
    if (reports.length === 0) return [0, 0, 0, 0, 0, 0]
    const sums: number[] = [0, 0, 0, 0, 0, 0]
    for (const r of reports) {
      for (let i = 0; i < 6; i++) {
        sums[i] += r.dimensionScores[i]?.score ?? 0
      }
    }
    return sums.map(s => Math.round(s / reports.length))
  }

  private static getWeekNumber(date: Date): number {
    const start = new Date(date.getFullYear(), 0, 1)
    const diff = date.getTime() - start.getTime()
    return Math.ceil((diff / (24 * 60 * 60 * 1000) + start.getDay() + 1) / 7)
  }

  private static localWeeklyReport(
    dashboard: DashboardData,
    totalMinutes: number,
    changes: DimensionChange[],
    reports: EvaluationReport[]
  ): WeeklyReport {
    const now = new Date()
    let keyInsight = `本周累计学习 ${Math.round(totalMinutes / 60 * 10) / 10} 小时`
    if (dashboard.streak >= 7) keyInsight += '，连续学习7天达成！'
    else if (dashboard.streak >= 3) keyInsight += '，学习习惯正在养成。'
    else keyInsight += '，继续加油！'

    let weakAdvice = '建议持续关注薄弱维度的专项训练。'
    if (dashboard.weakDimensions.length > 0) {
      weakAdvice = `"${dashboard.weakDimensions.join('"和"')}"维度需要加强。建议回顾Q2争议分析，多练习分析类和评价类题目。`
    }

    return {
      weekLabel: `${now.getFullYear()}年第${ReportGenerator.getWeekNumber(now)}周`,
      generatedAt: Date.now(),
      totalStudyMinutes: totalMinutes,
      courseCount: dashboard.activeCourseCount,
      quizCompleted: reports.length,
      dimensionChanges: changes,
      keyInsight,
      weakAreaAdvice: weakAdvice,
      nextWeekPlan: dashboard.recommendedAction || '保持学习节奏，每天至少30分钟。',
      motivationalQuote: '学习的最大收获，不是知识本身，而是思维方式的重塑。',
      sparkEarned: 25
    }
  }
}
