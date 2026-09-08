// 学习笔记数据模型
export interface LearningNote {
  id: string
  courseId: string
  title: string
  content: string
  createdAt: number
  updatedAt: number
}

export class NoteModel {
  static create(courseId: string, title: string, content: string = ''): LearningNote {
    const now = Date.now()
    return {
      id: `note_${now}_${Math.random().toString(36).substring(2, 6)}`,
      courseId,
      title,
      content,
      createdAt: now,
      updatedAt: now
    }
  }

  static update(note: LearningNote, title: string, content: string): LearningNote {
    return {
      id: note.id,
      courseId: note.courseId,
      title,
      content,
      createdAt: note.createdAt,
      updatedAt: Date.now()
    }
  }
}
