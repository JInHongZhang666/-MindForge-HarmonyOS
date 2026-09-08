// 原始对话记录 — 不可篡改，用于评价报告
export interface ChatMessage {
  id: string
  role: 'student' | 'ai'
  content: string
  timestamp: number
  questionType?: number // 0=Q1 1=Q2 2=Q3
  isOriginalAnswer: boolean // true=学生原始回答(不可改)
}

export class ChatSession {
  id: string = ''
  courseId: string = ''
  knowledgePointId: string = ''
  messages: ChatMessage[] = []
  startedAt: number = 0
  endedAt: number = 0
  isComplete: boolean = false

  constructor(courseId: string, knowledgePointId: string) {
    this.id = `chat_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`
    this.courseId = courseId
    this.knowledgePointId = knowledgePointId
    this.startedAt = Date.now()
  }

  addStudentMessage(content: string, questionType?: number): ChatMessage {
    const msg: ChatMessage = {
      id: `msg_${Date.now()}`,
      role: 'student',
      content: content,
      timestamp: Date.now(),
      questionType: questionType,
      isOriginalAnswer: true
    }
    this.messages.push(msg)
    return msg
  }

  addAIMessage(content: string, questionType?: number): ChatMessage {
    const msg: ChatMessage = {
      id: `msg_${Date.now()}`,
      role: 'ai',
      content: content,
      timestamp: Date.now(),
      questionType: questionType,
      isOriginalAnswer: false
    }
    this.messages.push(msg)
    return msg
  }
}
