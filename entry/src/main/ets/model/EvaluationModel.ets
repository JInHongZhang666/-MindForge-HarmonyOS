import { ChatMessage } from './ChatRecord'

// 评价报告 — 包含学生原始答案 vs AI答案的对比
export interface AnswerComparison {
  questionText: string
  studentAnswer: string
  aiReferenceAnswer: string
  gapAnalysis: string
  score: number
}

export interface DimensionScore {
  dimension: string   // 布鲁姆六层次
  score: number       // 0-100
  description: string
}

export class EvaluationReport {
  id: string = ''
  courseId: string = ''
  courseTitle: string = ''
  generatedAt: number = 0
  totalScore: number = 0
  dimensionScores: DimensionScore[] = []
  comparisons: AnswerComparison[] = []   // 学生原话 vs AI参考答案
  chatHistory: ChatMessage[] = []        // 原始对话记录
  summary: string = ''                   // 综合评价
  improvementSuggestions: string[] = []  // 改进建议
  strengthsHighlight: string[] = []      // 优势亮点

  constructor(courseId: string, courseTitle: string) {
    this.id = `report_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`
    this.courseId = courseId
    this.courseTitle = courseTitle
    this.generatedAt = Date.now()
  }
}
