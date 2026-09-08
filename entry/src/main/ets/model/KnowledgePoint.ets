export interface KnowledgeRelation {
  targetId: string
  relationType: string // 'prerequisite' | 'extends' | 'contradicts' | 'supports'
  description: string
}

export class KnowledgePoint {
  id: string = ''
  courseId: string = ''
  name: string = ''
  description: string = ''
  relations: KnowledgeRelation[] = []
  materials: string[] = [] // material IDs
  status: number = 0 // 0=未学习 1=学习中 2=已掌握

  constructor(courseId: string, name: string, description: string = '') {
    this.id = `kp_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`
    this.courseId = courseId
    this.name = name
    this.description = description
  }
}
