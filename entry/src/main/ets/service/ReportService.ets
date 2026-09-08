import { fileIo } from '@kit.CoreFileKit'
import { EvaluationReport, AnswerComparison, DimensionScore } from '../model/EvaluationModel'
import { Q3Assessment, QuizQuestion } from '../model/ThreeQModel'
import { ChatSession } from '../model/ChatRecord'
import { BLOOM_LEVELS } from '../common/constants'
import { formatDate } from '../common/utils'

// 评价报告生成服务
export class ReportService {

  // 生成完整评价报告
  static async generateReport(
    courseId: string,
    courseTitle: string,
    assessment: Q3Assessment,
    chatSessions: ChatSession[]
  ): Promise<EvaluationReport> {
    const report: EvaluationReport = new EvaluationReport(courseId, courseTitle)

    // 1. 生成答案对比（学生原话 vs AI参考答案）
    report.comparisons = assessment.questions.map((q: QuizQuestion): AnswerComparison => {
      const studentAns = assessment.studentAnswers.find(a => a.questionId === q.id)
      const evaluation = assessment.evaluations.find(e => e.questionId === q.id)
      return {
        questionText: q.questionText,
        studentAnswer: studentAns?.answerText ?? '(未作答)',
        aiReferenceAnswer: q.referenceAnswer,
        gapAnalysis: evaluation?.gapAnalysis ?? '',
        score: evaluation?.score ?? 0
      } as AnswerComparison
    })

    // 2. 生成布鲁姆六维度评分
    report.dimensionScores = BLOOM_LEVELS.map((level: string, i: number): DimensionScore => {
      const levelQuestions = assessment.questions.filter(q => q.bloomLevel === i)
      const levelEvals = assessment.evaluations.filter(e =>
        levelQuestions.some(q => q.id === e.questionId)
      )
      const avgScore = levelEvals.length > 0
        ? Math.round(levelEvals.reduce((s: number, e): number => s + e.score, 0) / levelEvals.length)
        : 0
      return {
        dimension: level,
        score: avgScore,
        description: ReportService.getDimensionDescription(i, avgScore)
      } as DimensionScore
    })

    // 3. 计算总分
    report.totalScore = Math.round(
      report.dimensionScores.reduce((s: number, d: DimensionScore): number => s + d.score, 0) / report.dimensionScores.length
    )

    // 4. 导入原始对话记录
    report.chatHistory = chatSessions.flatMap(s => s.messages)

    // 5. 生成综合评价
    report.summary = ReportService.generateSummary(report.totalScore, report.dimensionScores)

    // 6. 生成改进建议
    report.improvementSuggestions = ReportService.generateSuggestions(report.dimensionScores)

    // 7. 识别优势亮点
    report.strengthsHighlight = report.dimensionScores
      .filter((d: DimensionScore): boolean => d.score >= 70)
      .map((d: DimensionScore): string => `${d.dimension}能力较强(${d.score}分)`)
    if (report.strengthsHighlight.length === 0) {
      report.strengthsHighlight = ['学习态度积极，持续提升中']
    }

    return report
  }

  private static getDimensionDescription(level: number, score: number): string {
    const descs = [
      '基础概念记忆能力',
      '概念理解与解释能力',
      '知识应用与实践能力',
      '分析拆解与逻辑推理能力',
      '批判性评价与判断能力',
      '创新思维与创造性输出能力'
    ]
    const prefix = score >= 80 ? '表现优秀：' : score >= 60 ? '基本达标：' : '需加强：'
    return prefix + descs[level]
  }

  private static generateSummary(totalScore: number, dimensions: DimensionScore[]): string {
    if (totalScore >= 85) {
      return '学习效果优秀，对核心概念理解深入，具备较强的分析评价能力。建议持续拓展前沿知识，挑战更高难度的创新任务。'
    } else if (totalScore >= 70) {
      return '学习效果良好，基础知识掌握扎实，在应用和分析层面表现不错。建议加强批判性思维训练和创新实践。'
    } else if (totalScore >= 60) {
      return '学习效果达标，基本概念已建立认知，但深度理解和灵活应用仍需加强。建议夯实基础，增加练习量。'
    } else {
      return '学习效果待提升，建议重新梳理核心概念，通过更多互动练习加深理解，逐步建立完整的知识框架。'
    }
  }

  private static generateSuggestions(dimensions: DimensionScore[]): string[] {
    const suggestions: string[] = []
    dimensions.forEach(d => {
      if (d.score < 60) {
        switch (d.dimension) {
          case '记忆':
            suggestions.push('建议通过思维导图整理核心概念，强化记忆。')
            break
          case '理解':
            suggestions.push('建议多用自己的语言复述概念，寻找生活案例加深理解。')
            break
          case '应用':
            suggestions.push('建议完成更多实践练习，将理论知识应用于实际问题。')
            break
          case '分析':
            suggestions.push('建议练习将复杂问题拆解为子问题，画出逻辑关系图。')
            break
          case '评价':
            suggestions.push('建议阅读多篇学术观点，练习批判性思维和多角度分析。')
            break
          case '创造':
            suggestions.push('建议基于已有知识尝试提出改进方案或新思路。')
            break
        }
      }
    })
    if (suggestions.length === 0) {
      suggestions.push('各项能力表现良好，建议挑战更高难度的跨学科综合问题。')
    }
    return suggestions
  }

  // 导出报告为JSON字符串
  static exportReportAsJSON(report: EvaluationReport): string {
    return JSON.stringify(report, null, 2)
  }

  // 导出报告为Markdown格式
  static exportReportAsMarkdown(report: EvaluationReport): string {
    let md = `# 学习评价报告\n\n`
    md += `- 课程：${report.courseTitle}\n`
    md += `- 生成时间：${formatDate(report.generatedAt)}\n`
    md += `- 综合评分：**${report.totalScore}/100**\n\n`
    md += `## 综合评价\n\n${report.summary}\n\n`
    md += `## 能力维度得分\n\n| 维度 | 得分 | 评价 |\n|------|------|------|\n`
    report.dimensionScores.forEach((d: DimensionScore): void => {
      md += `| ${d.dimension} | ${d.score} | ${d.description} |\n`
    })
    md += `\n## 答案对比分析\n\n`
    report.comparisons.forEach((c: AnswerComparison, i: number): void => {
      md += `### 题目${i + 1}：${c.questionText}\n\n`
      md += `- **你的回答**：${c.studentAnswer}\n`
      md += `- **参考答案**：${c.aiReferenceAnswer}\n`
      md += `- **差距分析**：${c.gapAnalysis}\n`
      md += `- **得分**：${c.score}/100\n\n`
    })
    md += `## 改进建议\n\n`
    report.improvementSuggestions.forEach((s: string): void => { md += `- ${s}\n` })
    return md
  }

  // 导出报告到文件系统（真实文件写入）
  static async exportToFile(context: Context, report: EvaluationReport, format: 'json' | 'md' = 'md'): Promise<string> {
    const content = format === 'json'
      ? ReportService.exportReportAsJSON(report)
      : ReportService.exportReportAsMarkdown(report)
    const ext = format === 'json' ? '.json' : '.md'
    const fileName = `MindForge_报告_${report.courseTitle.replace(/[\/\\:*?"<>|]/g, '_')}_${formatDate(report.generatedAt).replace(/[/:]/g, '-')}${ext}`

    try {
      const filesDir = context.filesDir
      const filePath = `${filesDir}/${fileName}`
      const file = fileIo.openSync(filePath, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC)
      fileIo.writeSync(file.fd, content)
      fileIo.closeSync(file)
      return filePath
    } catch (_err) {
      // 文件写入失败 — 返回空路径，调用方可用字符串回退
      return ''
    }
  }

  // 导出原始对话记录（防AI喂养机制 — 学生原始回答 + AI评价对比）
  static exportChatHistory(report: EvaluationReport): string {
    let txt = `# 原始对话记录 — 防AI喂养审计\n\n`
    txt += `生成时间：${formatDate(Date.now())}\n`
    txt += `课程：${report.courseTitle}\n`
    txt += `综合评分：${report.totalScore}/100\n\n`
    txt += `${'='.repeat(60)}\n\n`

    report.comparisons.forEach((c: AnswerComparison, i: number): void => {
      txt += `## 题目 ${i + 1}\n\n`
      txt += `### 题干\n${c.questionText}\n\n`
      txt += `### 学生原始回答（不可篡改）\n${c.studentAnswer}\n\n`
      txt += `### AI 参考答案\n${c.aiReferenceAnswer}\n\n`
      txt += `### 差距分析\n${c.gapAnalysis}\n\n`
      txt += `### 得分：${c.score}/100\n\n`
      txt += `${'-'.repeat(40)}\n\n`
    })

    if (report.chatHistory && report.chatHistory.length > 0) {
      txt += `## 完整对话时间线\n\n`
      report.chatHistory.forEach(msg => {
        const role = msg.role === 'student' ? '[学生]' : '[AI]'
        txt += `[${formatDate(msg.timestamp)}] ${role}：${msg.content}\n\n`
      })
    }

    return txt
  }
}
