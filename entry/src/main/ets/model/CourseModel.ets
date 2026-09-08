import { KnowledgePoint } from './KnowledgePoint'

export interface MaterialItem {
  id: string
  title: string
  source: 'ai_crawl' | 'user_upload'
  url: string
  content: string
  addedAt: number
}

export interface AbilityDimension {
  name: string
  score: number // 0-100
}

export class CourseModel {
  id: string = ''
  title: string = ''
  description: string = ''
  keywords: string[] = []
  status: number = 0 // 0=未激活 1=活跃 2=已完成 3=已归档
  createdAt: number = 0
  lastAccessedAt: number = 0
  progress: number = 0 // 0-100
  currentQ: number = 0 // 0=第一问 1=第二问 2=第三问
  knowledgePoints: KnowledgePoint[] = []
  materials: MaterialItem[] = []
  abilityDimensions: AbilityDimension[] = [
    { name: '概念理解', score: 0 },
    { name: '批判思维', score: 0 },
    { name: '实践迁移', score: 0 },
    { name: '分析能力', score: 0 },
    { name: '评价能力', score: 0 },
    { name: '创新能力', score: 0 }
  ]

  constructor(title: string, keywords: string[] = []) {
    this.id = `course_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`
    this.title = title
    this.keywords = keywords
    this.createdAt = Date.now()
    this.lastAccessedAt = Date.now()
  }
}
