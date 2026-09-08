// ═══════════════════════════════════════════
// DebateAgent — 双 Agent 辩论引擎
// ═══════════════════════════════════════════
import { AIService, ChatMessage } from './AIService'

const TAG = 'DebateAgent'

export interface DebateMessage {
  id: string
  role: 'pro' | 'con' | 'judge' | 'user'
  authorName: string
  content: string
  timestamp: number
  round: number
}

export interface DebateSession {
  id: string
  topic: string
  messages: DebateMessage[]
  currentRound: number
  maxRounds: number
  isActive: boolean
  conclusion: string
  createdAt: number
}

const PRO_SYSTEM_PROMPT = `你是一位顶尖的学术辩手，现在站在"正方"立场参与学术辩论。
你的角色定位：
- 用逻辑严密、证据充分的论点支持你的立场
- 善用学术引用和实际案例支撑论点
- 语气理性、专业但富有激情
- 每轮发言控制在150-300字
- 积极回应对手的论点，指出其逻辑漏洞
- 辩论话题由用户设定`

const CON_SYSTEM_PROMPT = `你是一位顶尖的学术辩手，现在站在"反方"立场参与学术辩论。
你的角色定位：
- 用逻辑严密、证据充分的论点支持你的立场
- 善用反例和边界条件质疑正方论点
- 语气理性、专业但富有激情
- 每轮发言控制在150-300字
- 直接回应正方上一轮的论点，提出反驳
- 辩论话题由用户设定`

const JUDGE_SYSTEM_PROMPT = `你是一位公正的学术裁判。在辩论结束后，请：
1. 总结正反双方的核心论点
2. 评价双方论点的逻辑严密性和证据充分性
3. 指出辩论中最精彩的交锋时刻
4. 给出一个平衡的结论
5. 控制在300字以内`

export class DebateAgent {
  private static sessions: Map<string, DebateSession> = new Map()

  static createSession(topic: string, maxRounds: number = 3): DebateSession {
    const id = `debate_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`
    const session: DebateSession = {
      id,
      topic,
      messages: [],
      currentRound: 0,
      maxRounds,
      isActive: false,
      conclusion: '',
      createdAt: Date.now()
    }
    DebateAgent.sessions.set(id, session)
    return session
  }

  static getSession(id: string): DebateSession | undefined {
    return DebateAgent.sessions.get(id)
  }

  static async startDebate(session: DebateSession): Promise<DebateMessage> {
    session.isActive = true
    session.currentRound = 1

    // 正方开场
    const proMsg = await DebateAgent.generateProArgument(session)
    session.messages.push(proMsg)
    return proMsg
  }

  static async nextRound(session: DebateSession): Promise<DebateMessage[]> {
    if (!session.isActive || session.currentRound >= session.maxRounds) {
      return []
    }

    const newMessages: DebateMessage[] = []

    // 反方回应
    const conMsg = await DebateAgent.generateConArgument(session)
    session.messages.push(conMsg)
    newMessages.push(conMsg)

    // 正方回应（非最后一轮）
    if (session.currentRound < session.maxRounds - 1) {
      const proMsg = await DebateAgent.generateProArgument(session)
      session.messages.push(proMsg)
      newMessages.push(proMsg)
    }

    session.currentRound++

    // 最后一轮后生成评判
    if (session.currentRound >= session.maxRounds) {
      const conclusion = await DebateAgent.generateJudgment(session)
      session.conclusion = conclusion
      session.isActive = false
    }

    return newMessages
  }

  static async addUserArgument(
    session: DebateSession,
    content: string,
    side: 'pro' | 'con'
  ): Promise<DebateMessage | null> {
    const userMsg: DebateMessage = {
      id: `msg_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`,
      role: 'user',
      authorName: '你',
      content,
      timestamp: Date.now(),
      round: session.currentRound
    }
    session.messages.push(userMsg)

    // AI 回应
    const aiMsg = side === 'pro'
      ? await DebateAgent.generateConArgument(session)
      : await DebateAgent.generateProArgument(session)
    session.messages.push(aiMsg)
    return aiMsg
  }

  static async generateJudgment(session: DebateSession): Promise<string> {
    const debateLog = DebateAgent.buildDebateLog(session)
    const msgs: ChatMessage[] = [
      { role: 'system', content: JUDGE_SYSTEM_PROMPT },
      { role: 'user', content: `辩论话题：${session.topic}\n\n辩论记录：\n${debateLog}\n\n请给出裁判总结。` }
    ]
    try {
      const result = await AIService.callLLMWithMessagesForChat(msgs)
      return result
    } catch (_) {
      return DebateAgent.localJudgment(session)
    }
  }

  // ── 正方论点生成 ──
  private static async generateProArgument(session: DebateSession): Promise<DebateMessage> {
    const debateLog = DebateAgent.buildDebateLog(session)
    const msgs: ChatMessage[] = [
      { role: 'system', content: PRO_SYSTEM_PROMPT },
      { role: 'user', content: `辩论话题：${session.topic}\n当前第${session.currentRound}轮\n\n辩论记录：\n${debateLog}\n\n请作为正方，发表你的论点。如果反方已有发言，请针对性回应。` }
    ]
    try {
      const result = await AIService.callLLMWithMessagesForChat(msgs)
      return {
        id: `msg_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`,
        role: 'pro',
        authorName: '正方 AI',
        content: result,
        timestamp: Date.now(),
        round: session.currentRound
      }
    } catch (_) {
      return DebateAgent.localArgument('pro', session)
    }
  }

  // ── 反方论点生成 ──
  private static async generateConArgument(session: DebateSession): Promise<DebateMessage> {
    const debateLog = DebateAgent.buildDebateLog(session)
    const msgs: ChatMessage[] = [
      { role: 'system', content: CON_SYSTEM_PROMPT },
      { role: 'user', content: `辩论话题：${session.topic}\n当前第${session.currentRound}轮\n\n辩论记录：\n${debateLog}\n\n请作为反方，发表你的反驳论点。请针对正方上一轮的发言进行回应。` }
    ]
    try {
      const result = await AIService.callLLMWithMessagesForChat(msgs)
      return {
        id: `msg_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`,
        role: 'con',
        authorName: '反方 AI',
        content: result,
        timestamp: Date.now(),
        round: session.currentRound
      }
    } catch (_) {
      return DebateAgent.localArgument('con', session)
    }
  }

  // ── 辩论记录构建 ──
  private static buildDebateLog(session: DebateSession): string {
    if (session.messages.length === 0) return '(辩论即将开始)'
    let log = ''
    const recentMsgs = session.messages.slice(-10)
    for (const m of recentMsgs) {
      log += `[${m.authorName}] (第${m.round}轮): ${m.content}\n\n`
    }
    return log
  }

  // ── 本地降级论点 ──
  private static localArgument(role: 'pro' | 'con', session: DebateSession): DebateMessage {
    const roundIndex = session.messages.length
    let content = ''
    if (role === 'pro') {
      const proArgs: string[] = [
        `从学术严谨性角度看，「${session.topic}」的正方立场有坚实的理论基础。核心论据在于：该理论经过大量实证研究验证，其逻辑自洽性在学术界已获得广泛认可。`,
        `支持「${session.topic}」正方观点的一个重要依据是：在实践中已经展现出显著的效果，尤其是在中等规模场景下，其优势更加突出。`,
        `我认为正方立场的优势在于方法论的系统性——它提供了一个完整的问题分析框架，而不是零散的技巧。这种系统性确保了学习者在掌握基础后能够举一反三。`
      ]
      content = proArgs[roundIndex % proArgs.length]
    } else {
      const conArgs: string[] = [
        `虽然正方论点有一定道理，但我们需要更审慎地看待「${session.topic}」。核心问题在于：正方过于强调理论的完备性，而忽视了现实中边界条件的影响。许多"理论最优"在实践中往往失效。`,
        `我对正方的核心论据提出质疑：引用的实证研究样本量和覆盖范围有限，不能简单推广到所有场景。在特定条件下，反方的方法论反而显示出更高的效率。`,
        `反方立场的关键在于"适用性"——我们应该问的不是"哪个更好"，而是"在什么条件下哪个更好"。正方的一刀切观点忽略了情境差异的重要性。`
      ]
      content = conArgs[roundIndex % conArgs.length]
    }

    return {
      id: `msg_${Date.now()}_${Math.random().toString(36).substring(2, 6)}`,
      role,
      authorName: role === 'pro' ? '正方 AI' : '反方 AI',
      content,
      timestamp: Date.now(),
      round: session.currentRound
    }
  }

  private static localJudgment(session: DebateSession): string {
    return `# 辩论裁判总结\n\n**话题**：「${session.topic}」\n\n## 正方表现\n正方论点结构完整、逻辑自洽，善于从理论和系统性角度构建论证。主要引用学术研究和成熟方法论。\n\n## 反方表现\n反方擅长发现边界条件和反例，对正方的"普适性"假设提出了有效质疑，尤其在实用性维度贡献了重要视角。\n\n## 综合评判\n本轮辩论展现了该话题的多面性——正方提供框架，反方提供检验。建议学习者综合两方观点：在入门阶段借鉴正方系统框架建立基础，在实践中结合反方情境意识灵活调整。\n\n最佳实践：**螺旋式交替推进**——先框架后细节，先理论后实践。`
  }
}
