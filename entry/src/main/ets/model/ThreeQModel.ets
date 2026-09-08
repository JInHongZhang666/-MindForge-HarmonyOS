// 第一问：核心心智模型知识图谱节点
export interface GraphNode {
  id: string
  label: string
  x: number
  y: number
  level: number // 层级深度
  description: string
  associatedMaterials: string[]
}

export interface GraphEdge {
  fromId: string
  toId: string
  label: string
  relationType: string // 'prerequisite' | 'extends' | 'contradicts' | 'supports'
}

export interface Q1MentalModel {
  knowledgePointId: string
  graphNodes: GraphNode[]
  graphEdges: GraphEdge[]
  summary: string
  reasoning?: string
  aiGeneratedAt: number
}

// 第二问：学术分歧
export interface DisputeEvidence {
  source: string
  content: string
  side: 'pro' | 'con'
  credibility: number // 0-100
}

export interface DisputePoint {
  id: string
  topic: string
  proArguments: DisputeEvidence[]
  conArguments: DisputeEvidence[]
  conclusion: string
  aiAnalysis: string
}

export interface Q2DisputeAnalysis {
  knowledgePointId: string
  disputePoints: DisputePoint[]
  summary: string
  reasoning?: string
  aiGeneratedAt: number
}

// 第三问：布鲁姆认知层级测评
export interface QuizQuestion {
  id: string
  bloomLevel: number // 0=记忆 1=理解 2=应用 3=分析 4=评价 5=创造
  questionText: string
  referenceAnswer: string
  difficulty: number // 1-5
  knowledgePointId: string
}

export interface StudentAnswer {
  questionId: string
  answerText: string
  answeredAt: number
  answerDuration: number // 作答耗时(ms)
  pasteDetected: boolean  // 是否检测到粘贴
}

export interface AnswerEvaluation {
  questionId: string
  score: number // 0-100
  feedback: string
  gapAnalysis: string  // 差距分析
  strengths: string[]
  weaknesses: string[]
}

export interface Q3Assessment {
  knowledgePointId: string
  questions: QuizQuestion[]
  studentAnswers: StudentAnswer[]
  evaluations: AnswerEvaluation[]
  totalScore: number
  dimensionScores: number[] // bloom level -> score
  completedAt: number
}
