// 协作讨论区数据模型
export interface DiscussionPost {
  id: string
  courseId: string
  disputeId: string
  authorName: string
  content: string
  side: 'pro' | 'con' | 'neutral'
  attachments: string[]  // material IDs
  upvotes: number
  createdAt: number
}

export interface DiscussionThread {
  id: string
  courseId: string
  disputeId: string
  topic: string
  posts: DiscussionPost[]
  aiSummary: string
  hotRank: number
  createdAt: number
  lastActiveAt: number
}

export class DiscussionModel {
  static createThread(courseId: string, disputeId: string, topic: string): DiscussionThread {
    return {
      id: `thread_${Date.now()}`,
      courseId: courseId,
      disputeId: disputeId,
      topic: topic,
      posts: [],
      aiSummary: '',
      hotRank: 0,
      createdAt: Date.now(),
      lastActiveAt: Date.now()
    }
  }

  static createPost(
    threadId: string,
    authorName: string,
    content: string,
    side: 'pro' | 'con' | 'neutral'
  ): DiscussionPost {
    return {
      id: `post_${Date.now()}`,
      courseId: '',
      disputeId: '',
      authorName: authorName,
      content: content,
      side: side,
      attachments: [],
      upvotes: 0,
      createdAt: Date.now()
    }
  }

  // AI 自动整理热门观点并生成讨论总结
  static generateAISummary(posts: DiscussionPost[]): string {
    if (posts.length === 0) return '暂无讨论，欢迎发表观点。'

    const proCount = posts.filter(p => p.side === 'pro').length
    const conCount = posts.filter(p => p.side === 'con').length
    const neutralCount = posts.filter(p => p.side === 'neutral').length
    const totalVotes = posts.reduce((s, p) => s + p.upvotes, 0)

    let summary = `## 讨论总结\n\n`
    summary += `共 ${posts.length} 条观点（正方 ${proCount} · 反方 ${conCount} · 中立 ${neutralCount}），`
    summary += `累计 ${totalVotes} 次赞同。\n\n`

    // 热门观点（按赞同数排序前3）
    const topPosts = [...posts].sort((a, b) => b.upvotes - a.upvotes).slice(0, 3)
    if (topPosts.length > 0) {
      summary += `### 热门观点\n`
      topPosts.forEach((p, i) => {
        const sideLabel = p.side === 'pro' ? '[正方]' : p.side === 'con' ? '[反方]' : '[中立]'
        summary += `${i + 1}. ${sideLabel} ${p.content.slice(0, 80)}... (${p.upvotes} upvotes)\n`
      })
    }

    // 观点分布
    summary += `\n### 观点分布\n`
    summary += `- 正方观点占 ${((proCount / posts.length) * 100).toFixed(0)}%\n`
    summary += `- 反方观点占 ${((conCount / posts.length) * 100).toFixed(0)}%\n`
    summary += `- 中立观点占 ${((neutralCount / posts.length) * 100).toFixed(0)}%\n`

    summary += `\n> 以上为 AI 自动整理，仅供参考。鼓励基于证据的理性讨论。`
    return summary
  }
}
