export interface Milestone {
  id: string
  goalId: string
  title: string
  description: string
  type: string // 'q1_complete' | 'q2_complete' | 'q3_complete' | 'review' | 'custom'
  targetCourseId: string
  isCompleted: boolean
  completedAt: number
  dueDate: number
  order: number
}

export interface LearningGoal {
  id: string
  title: string
  description: string
  createdAt: number
  targetDate: number
  isCompleted: boolean
  completedAt: number
  milestones: Milestone[]
  progress: number
}

export class LearningPlanModel {
  static createGoal(title: string, description: string, targetDate: number): LearningGoal {
    const result: LearningGoal = {
      id: `goal_${Date.now()}`,
      title: title,
      description: description,
      createdAt: Date.now(),
      targetDate: targetDate,
      isCompleted: false,
      completedAt: 0,
      milestones: [],
      progress: 0
    } as LearningGoal
    return result
  }

  static computeProgress(milestones: Milestone[]): number {
    if (milestones.length === 0) return 0
    let completed = 0
    for (let i = 0; i < milestones.length; i++) {
      if (milestones[i].isCompleted) {
        completed++
      }
    }
    return Math.round((completed / milestones.length) * 100)
  }

  static getActiveGoals(goals: LearningGoal[]): LearningGoal[] {
    const active: LearningGoal[] = []
    for (let i = 0; i < goals.length; i++) {
      if (!goals[i].isCompleted) {
        active.push(goals[i])
      }
    }
    return active
  }

  static getTodayMilestone(goal: LearningGoal): Milestone | null {
    const today = new Date()
    today.setHours(23, 59, 59, 999)
    for (let i = 0; i < goal.milestones.length; i++) {
      const m = goal.milestones[i]
      if (!m.isCompleted && m.dueDate <= today.getTime()) {
        return m
      }
    }
    // 没有逾期的就返回第一个未完成的
    for (let i = 0; i < goal.milestones.length; i++) {
      if (!goal.milestones[i].isCompleted) {
        return goal.milestones[i]
      }
    }
    return null
  }

  static isOverdue(milestone: Milestone): boolean {
    return !milestone.isCompleted && milestone.dueDate < Date.now()
  }

  // 模板：LLM 不可用时的 fallback
  static generateTemplateMilestones(goalId: string): Milestone[] {
    const now = Date.now()
    const day = 24 * 60 * 60 * 1000
    const templates: Milestone[] = [
      {
        id: `ms_${now}_0`, goalId: goalId,
        title: '完成第一问：构建知识框架',
        description: 'AI 分析学习资料，生成知识图谱，建立认知框架',
        type: 'q1_complete', targetCourseId: '', isCompleted: false,
        completedAt: 0, dueDate: now + 2 * day, order: 0
      } as Milestone,
      {
        id: `ms_${now}_1`, goalId: goalId,
        title: '完成第二问：辨析多元观点',
        description: '探索学术争议，培养批判性思维',
        type: 'q2_complete', targetCourseId: '', isCompleted: false,
        completedAt: 0, dueDate: now + 5 * day, order: 1
      } as Milestone,
      {
        id: `ms_${now}_2`, goalId: goalId,
        title: '完成第三问：布鲁姆深度测评',
        description: '六维度全面检验学习成果，获取 AI 评价报告',
        type: 'q3_complete', targetCourseId: '', isCompleted: false,
        completedAt: 0, dueDate: now + 7 * day, order: 2
      } as Milestone,
      {
        id: `ms_${now}_3`, goalId: goalId,
        title: '间隔复习巩固',
        description: '使用科学间隔重复法复习闪卡，巩固知识记忆',
        type: 'review', targetCourseId: '', isCompleted: false,
        completedAt: 0, dueDate: now + 10 * day, order: 3
      } as Milestone,
      {
        id: `ms_${now}_4`, goalId: goalId,
        title: '综合回顾与反思',
        description: '回顾学习笔记，总结收获，规划下一步学习方向',
        type: 'custom', targetCourseId: '', isCompleted: false,
        completedAt: 0, dueDate: now + 14 * day, order: 4
      } as Milestone
    ]
    return templates
  }
}
