import { http } from '@kit.NetworkKit'
import {
  Q1MentalModel, Q2DisputeAnalysis,
  QuizQuestion, StudentAnswer, AnswerEvaluation,
  GraphNode, GraphEdge, DisputePoint, DisputeEvidence
} from '../model/ThreeQModel'
import { MaterialItem } from '../model/CourseModel'
import { FlashcardModel, Flashcard } from '../model/FlashcardModel'
import { SRCard } from '../model/SRSchedule'
import { ErrorHandler } from '../common/ErrorHandler'
import {
  SR_SOURCE_AI_GRAPH, SR_SOURCE_AI_QUIZ_MISS, SM2_DEFAULT_EASE_FACTOR
} from '../common/constants'

const TAG = 'AIService'

interface FlashcardRaw {
  front: string
  back: string
}

interface WrongAnswerItem {
  question: QuizQuestion
  answer: StudentAnswer
}

export interface ChatMessage {
  role: string
  content: string
}

interface ChoiceItem {
  message: ChatMessage
}

interface LLMResponse {
  choices: ChoiceItem[]
}

interface Point {
  x: number
  y: number
}

interface LLMRequestBody {
  model: string
  messages: ChatMessage[]
  temperature: number
  max_tokens: number
}

interface ConnectionResult {
  success: boolean
  message: string
}

interface ParsedGraphJSON {
  summary: string
  categories: string[]
  subConcepts: string[]
}

interface ParsedDisputeItem {
  topic: string
  proArguments: DisputeEvidence[]
  conArguments: DisputeEvidence[]
  conclusion: string
  aiAnalysis: string
}

interface ParsedDisputeJSON {
  summary: string
  disputes: ParsedDisputeItem[]
}

interface ParsedQuizItem {
  bloomLevel: number
  questionText: string
  referenceAnswer: string
  difficulty: number
}

interface ParsedEvalJSON {
  score: number
  feedback: string
  gapAnalysis: string
  strengths: string[]
  weaknesses: string[]
}

interface SmartCallResult {
  content: string
  source: string
  reasoning?: string
}

export interface ConversationMessage {
  role: 'system' | 'user' | 'assistant'
  content: string
  timestamp: number
}

interface ChatResult {
  content: string
  reasoning?: string
}

interface ConversationContext {
  courseId: string
  topic: string
  messages: ConversationMessage[]
  createdAt: number
}

export class AIService {
  private static apiUrl: string = 'https://api.deepseek.com/v1/chat/completions'
  private static apiKey: string = ''
  private static modelName: string = 'deepseek-v4-pro'
  private static readonly MAX_RETRIES = 3
  private static readonly RETRY_BASE_DELAY = 1000
  private static conversationContexts: Map<string, ConversationContext> = new Map()
  private static readonly MAX_CONTEXT_MESSAGES = 20

  static setEndpoint(url: string): void {
    AIService.apiUrl = url
  }

  static setModel(model: string): void {
    // 自动规范化模型名称（转换为小写，处理常见变体）
    AIService.modelName = AIService.normalizeModelName(model)
  }

  private static normalizeModelName(model: string): string {
    if (!model) return 'deepseek-v4-pro'

    const trimmed = model.trim().toLowerCase()

    // 常见模型名映射表
    const modelAliases: Record<string, string> = {
      'deepseek-v4-pro': 'deepseek-v4-pro',
      'deepseek-v4pro': 'deepseek-v4-pro',
      'deepseek_v4_pro': 'deepseek-v4-pro',
      'deepseekv4pro': 'deepseek-v4-pro',

      'deepseek-reasoner': 'deepseek-reasoner',
      'deepseek_reasoner': 'deepseek-reasoner',
      'deepseekreasoner': 'deepseek-reasoner',
      'deepseek-r1': 'deepseek-reasoner',

      'deepseek-chat': 'deepseek-chat',
      'deepseek_chat': 'deepseek-chat',
      'deepseekchat': 'deepseek-chat',

      'deepseek-chat-mini': 'deepseek-chat-mini',
      'deepseek_chat_mini': 'deepseek-chat-mini',
      'deepseekchatmini': 'deepseek-chat-mini',

      'gpt-4o': 'gpt-4o',
      'gpt4o': 'gpt-4o',
      'gpt_4o': 'gpt-4o',

      'gpt-4o-mini': 'gpt-4o-mini',
      'gpt4o-mini': 'gpt-4o-mini',
      'gpt_4o_mini': 'gpt-4o-mini',

      'claude-3-5-sonnet': 'claude-3-5-sonnet',
      'claude-3.5-sonnet': 'claude-3-5-sonnet',
      'claude35sonnet': 'claude-3-5-sonnet'
    }

    // 先查找别名
    if (modelAliases[trimmed]) {
      return modelAliases[trimmed]
    }

    // 如果不在别名表中，返回原始输入的小写形式
    return trimmed
  }

  static setApiKey(key: string): void {
    AIService.apiKey = key
  }

  static hasApiKey(): boolean {
    return AIService.apiKey.trim().length > 0
  }

  // ── 对话记忆管理 ──

  static createContext(courseId: string, topic: string, systemPrompt: string): void {
    AIService.conversationContexts.set(courseId, {
      courseId,
      topic,
      messages: [
        { role: 'system', content: systemPrompt, timestamp: Date.now() }
      ],
      createdAt: Date.now()
    })
  }

  static async chatWithContext(courseId: string, userMessage: string): Promise<ChatResult> {
    const ctx = AIService.conversationContexts.get(courseId)
    if (!ctx) {
      const result: ChatResult = { content: '对话上下文已过期，请重新开始。' }
      return result
    }

    // 修剪旧消息（保留最近消息）
    const recentMsgs = ctx.messages.slice(-AIService.MAX_CONTEXT_MESSAGES)

    // 构建消息列表
    const apiMessages: ChatMessage[] = []
    for (const m of recentMsgs) {
      if (m.role === 'system') {
        apiMessages.push({ role: 'system', content: m.content })
      } else if (m.role === 'user') {
        apiMessages.push({ role: 'user', content: m.content })
      } else {
        apiMessages.push({ role: 'assistant', content: m.content })
      }
    }
    apiMessages.push({ role: 'user', content: userMessage })

    // 保存用户消息
    ctx.messages.push({ role: 'user', content: userMessage, timestamp: Date.now() })

    try {
      const response = await AIService.callLLMWithMessages(apiMessages)
      const content = response.content
      const reasoning = response.reasoning

      ctx.messages.push({ role: 'assistant', content, timestamp: Date.now() })

      // 限制消息数量
      if (ctx.messages.length > AIService.MAX_CONTEXT_MESSAGES + 5) {
        ctx.messages = ctx.messages.slice(-AIService.MAX_CONTEXT_MESSAGES)
      }

      const result: ChatResult = { content, reasoning }
      return result
    } catch (err) {
      const result: ChatResult = { content: 'AI 回复失败: ' + (err as Error).message.slice(0, 100) }
      return result
    }
  }

  static getContextMessages(courseId: string): ConversationMessage[] {
    return AIService.conversationContexts.get(courseId)?.messages ?? []
  }

  static clearContext(courseId: string): void {
    AIService.conversationContexts.delete(courseId)
  }

  static async testConnection(): Promise<ConnectionResult> {
    if (!AIService.apiKey) {
      const result: ConnectionResult = { success: false, message: '请先配置 API Key' }
      return result
    }
    try {
      const response = await AIService.callLLMWithRetry(
        'You are a helpful assistant. Reply with just "OK".',
        'ping',
        1,
        30
      )
      if (response.content && response.content.length > 0) {
        const result: ConnectionResult = {
          success: true,
          message: '连接成功！\nEndpoint: ' + AIService.apiUrl.split('/v1')[0] + '\nModel: ' + AIService.modelName
        }
        return result
      }
      const result: ConnectionResult = { success: false, message: '服务器返回空响应' }
      return result
    } catch (err) {
      const errorMsg = (err as Error).message

      // 提供更友好的错误提示
      let userMessage = '连接失败: ' + errorMsg.slice(0, 80)
      if (errorMsg.includes('model')) {
        userMessage = 'API错误: 模型名称 "' + AIService.modelName + '" 不受支持。\n\n支持的 DeepSeek 模型：\n• deepseek-v4-pro\n• deepseek-reasoner\n• deepseek-chat\n• deepseek-chat-mini'
      } else if (errorMsg.includes('api_key') || errorMsg.includes('apiKey') || errorMsg.includes('401') || errorMsg.includes('403')) {
        userMessage = '认证失败: API Key 无效或已过期，请检查您的 API Key 配置。'
      } else if (errorMsg.includes('timeout') || errorMsg.includes('Timeout')) {
        userMessage = '连接超时: 网络响应时间过长，请检查网络连接或稍后重试。'
      } else if (errorMsg.includes('rate limit') || errorMsg.includes('429')) {
        userMessage = '请求频率限制: API 调用过于频繁，请等待几秒后重试。'
      }

      const result: ConnectionResult = { success: false, message: userMessage }
      return result
    }
  }

  private static async callLLMWithRetry(
    systemPrompt: string,
    userPrompt: string,
    temperature: number = 0.7,
    maxTokens: number = 4096
  ): Promise<ChatResult> {
    let lastError: Error | null = null
    for (let attempt = 1; attempt <= AIService.MAX_RETRIES; attempt++) {
      try {
        const response = await AIService.callLLM(systemPrompt, userPrompt, temperature, maxTokens)
        return response
      } catch (err) {
        lastError = err as Error
        ErrorHandler.warn(TAG, 'LLM attempt ' + attempt + '/' + AIService.MAX_RETRIES + ' failed: ' + lastError.message)
        if (attempt < AIService.MAX_RETRIES) {
          const delay = AIService.RETRY_BASE_DELAY * Math.pow(2, attempt - 1)
          await AIService.sleep(delay)
        }
      }
    }
    throw lastError ?? new Error('LLM call failed after retries')
  }

  private static sleep(ms: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, ms))
  }

  private static async callLLM(
    systemPrompt: string,
    userPrompt: string,
    temperature: number = 0.7,
    maxTokens: number = 4096
  ): Promise<ChatResult> {
    const msgs: ChatMessage[] = [
      { role: 'system', content: systemPrompt },
      { role: 'user', content: userPrompt }
    ]
    return await AIService.callLLMWithMessages(msgs, temperature, maxTokens)
  }

  // 供 AI 对话页调用的公开接口
  static async callLLMWithMessagesForChat(messages: ChatMessage[]): Promise<string> {
    const apiMessages: ChatMessage[] = []
    for (const m of messages) {
      apiMessages.push({ role: m.role, content: m.content })
    }
    try {
      const result = await AIService.callLLMWithMessages(apiMessages, 0.7, 2048)
      return result.content
    } catch (err) {
      throw new Error(String(err))
    }
  }

  // 多消息调用（支持对话历史 + 思维链提取）
  private static async callLLMWithMessages(
    messages: ChatMessage[],
    temperature: number = 0.7,
    maxTokens: number = 4096
  ): Promise<ChatResult> {
    if (!AIService.apiKey) {
      throw new Error('API Key not configured')
    }
    const resp = await http.createHttp().request(AIService.apiUrl, {
      method: http.RequestMethod.POST,
      header: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ' + AIService.apiKey
      },
      extraData: AIService.buildMultiMsgRequestBody(messages, temperature, maxTokens),
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 30000
    })
    const body = JSON.parse(resp.result as string) as Record<string, Object>
    // 检查 API 返回的错误
    const apiError = body['error'] as Record<string, Object>
    if (apiError) {
      const errMsg = (apiError['message'] as string) ?? JSON.stringify(apiError)
      throw new Error('API错误: ' + errMsg)
    }
    const choices = body['choices'] as Array<Record<string, Object>>
    if (choices && choices.length > 0) {
      const message = choices[0]['message'] as Record<string, Object>
      const content = (message?.['content'] as string) ?? ''
      // 提取 DeepSeek-R1 思维链
      const reasoning = (message?.['reasoning_content'] as string)
        ?? (body['reasoning_content'] as string)
      const result: ChatResult = { content, reasoning }
      return result
    }
    throw new Error('Empty response from LLM')
  }

  private static buildMultiMsgRequestBody(
    messages: ChatMessage[],
    temperature: number,
    maxTokens: number
  ): string {
    const body: LLMRequestBody = {
      model: AIService.modelName,
      messages: messages,
      temperature: temperature,
      max_tokens: maxTokens
    }
    return JSON.stringify(body)
  }

  // 智能调用：优先LLM，失败则本地推理
  private static async smartCall(system: string, user: string, task: string, maxTokens: number = 4096): Promise<SmartCallResult> {
    try {
      const result = await AIService.callLLMWithRetry(system, user, 0.7, maxTokens)
      const ret: SmartCallResult = { content: result.content, source: 'remote', reasoning: result.reasoning }
      return ret
    } catch (_) {
      ErrorHandler.warn(TAG, 'Falling back to local inference for task: ' + task)
      const ret: SmartCallResult = { content: AIService.localInference(system, user), source: 'local' }
      return ret
    }
  }

  private static localInference(system: string, user: string): string {
    const topic = AIService.extractTopic(user)
    const systemLower = system.toLowerCase()
    let task: string = 'chat'
    if (systemLower.includes('知识图谱') || systemLower.includes('graph')) {
      task = 'graph'
    } else if (systemLower.includes('争议') || systemLower.includes('dispute')) {
      task = 'dispute'
    } else if (systemLower.includes('测评题') || systemLower.includes('quiz')) {
      task = 'quiz'
    } else if (systemLower.includes('评价') || systemLower.includes('evaluate')) {
      task = 'evaluate'
    }

    if (task === 'graph') return AIService.localGraphResponse(topic)
    else if (task === 'dispute') return AIService.localDisputeResponse(topic)
    else if (task === 'quiz') return AIService.localQuizResponse(topic)
    else if (task === 'evaluate') return AIService.localEvalResponse(topic, user)
    return AIService.localChatResponse(topic, user)
  }

  // ═══ 第一问：生成心智模型 ═══
  static async generateMentalModel(topicName: string, materials: MaterialItem[]): Promise<Q1MentalModel> {
    let materialTexts = ''
    for (let i = 0; i < materials.length; i++) {
      materialTexts += materials[i].content + '\n'
    }
    const prompt = '为"' + topicName + '"构建知识图谱。返回JSON：{"summary":"分析摘要","categories":["分类"],"subConcepts":["子概念"],"connections":[{"from":"A","to":"B","relation":"关系"}]}'

    const systemPrompt = '你是学术导师，输出结构化知识图谱JSON。只返回JSON。'
    const callResult = await AIService.smartCall(systemPrompt, prompt, 'graph', 2048)
    const content = callResult.content
    const source = callResult.source

    const keywords = AIService.extractKeywords(topicName, materials)
    let parsedSummary = ''
    let parsedCategories: string[] = []
    let parsedSubConcepts: string[] = []

    // 尝试解析LLM返回的JSON
    try {
      const jsonMatch = content.match(/\{[\s\S]*\}/)
      if (jsonMatch) {
        const parsed = JSON.parse(jsonMatch[0]) as ParsedGraphJSON
        if (parsed.summary) {
          parsedSummary = parsed.summary
        }
        if (parsed.categories) {
          parsedCategories = parsed.categories
        }
        if (parsed.subConcepts) {
          parsedSubConcepts = parsed.subConcepts
        }
      }
    } catch (_) {
      // JSON解析失败，使用本地关键词
    }

    // 合并关键词 (替代 spread)
    const mergedKeywords: string[] = []
    for (let i = 0; i < parsedCategories.length; i++) {
      if (mergedKeywords.indexOf(parsedCategories[i]) === -1) {
        mergedKeywords.push(parsedCategories[i])
      }
    }
    for (let i = 0; i < keywords.length; i++) {
      if (mergedKeywords.indexOf(keywords[i]) === -1) {
        mergedKeywords.push(keywords[i])
      }
    }
    for (let i = 0; i < parsedSubConcepts.length; i++) {
      if (mergedKeywords.indexOf(parsedSubConcepts[i]) === -1) {
        mergedKeywords.push(parsedSubConcepts[i])
      }
    }

    const nodes = AIService.buildGraphNodes(topicName, mergedKeywords, parsedCategories, materials)
    const edges = AIService.buildGraphEdges(nodes)

    let summary = parsedSummary
    if (!summary) {
      summary = AIService.generateGraphSummary(topicName, nodes, edges, materials)
    }
    if (source === 'local') {
      summary = '[本地分析] ' + summary
    }

    const result: Q1MentalModel = {
      knowledgePointId: '',
      graphNodes: nodes,
      graphEdges: edges,
      summary: summary,
      reasoning: callResult.reasoning,
      aiGeneratedAt: Date.now()
    }
    return result
  }

  // ═══ 第二问：生成争议分析 ═══
  static async generateDisputeAnalysis(topicName: string, materials: MaterialItem[] = []): Promise<Q2DisputeAnalysis> {
    const prompt = '分析"' + topicName + '"领域的核心学术争议。返回JSON：{"summary":"分析","disputes":[{"topic":"争议点","proArguments":[{"source":"来源","content":"内容","credibility":85,"side":"pro"}],"conArguments":[{"source":"来源","content":"内容","credibility":80,"side":"con"}],"conclusion":"结论","aiAnalysis":"分析"}]}'

    const systemPrompt = '你是学术评审专家，识别方法论争议，输出JSON。只返回JSON。'
    const callResult = await AIService.smartCall(systemPrompt, prompt, 'dispute', 2048)
    const content = callResult.content
    const source = callResult.source

    let disputes = AIService.buildDisputes(topicName, materials)

    // 尝试解析LLM返回的JSON
    try {
      const jsonMatch = content.match(/\{[\s\S]*\}/)
      if (jsonMatch) {
        const parsed = JSON.parse(jsonMatch[0]) as ParsedDisputeJSON
        if (parsed.disputes && Array.isArray(parsed.disputes) && parsed.disputes.length > 0) {
          const llmDisputes: DisputePoint[] = []
          for (let i = 0; i < parsed.disputes.length; i++) {
            const d = parsed.disputes[i]
            const dp: DisputePoint = {
              id: 'd_llm_' + i.toString(),
              topic: d.topic ?? '',
              proArguments: d.proArguments ?? [],
              conArguments: d.conArguments ?? [],
              conclusion: d.conclusion ?? '',
              aiAnalysis: d.aiAnalysis ?? ''
            }
            llmDisputes.push(dp)
          }
          disputes = llmDisputes
        }
      }
    } catch (_) {
      // JSON解析失败，使用模板
    }

    let summary = AIService.extractSummaryFromContent(content, 300)
    if (!summary) {
      summary = AIService.disputeSummary(topicName, disputes)
    }
    if (source === 'local') {
      summary = '[本地分析] ' + summary
    }

    const result: Q2DisputeAnalysis = {
      knowledgePointId: '',
      disputePoints: disputes,
      summary: summary,
      reasoning: callResult.reasoning,
      aiGeneratedAt: Date.now()
    }
    return result
  }

  // ═══ 第三问：生成测评题 ═══
  static async generateQuizQuestions(topicName: string, knowledgePointId: string, materials: MaterialItem[] = []): Promise<QuizQuestion[]> {
    let materialContent = ''
    for (let i = 0; i < materials.length; i++) {
      materialContent += materials[i].content + ' '
    }
    materialContent = materialContent.slice(0, 1500)

    const prompt = '基于"' + topicName + '"，按布鲁姆六层级各出1题。返回JSON数组：[{"bloomLevel":0-5,"questionText":"题干","referenceAnswer":"答案","difficulty":1-5}]'

    const systemPrompt = '你是教育测评专家，按布鲁姆认知层级出题，返回JSON数组。'
    const callResult = await AIService.smartCall(systemPrompt, prompt, 'quiz', 2048)
    const content = callResult.content

    // 尝试解析LLM返回的题目
    try {
      const jsonMatch = content.match(/\[[\s\S]*\]/)
      if (jsonMatch) {
        const parsed = JSON.parse(jsonMatch[0]) as ParsedQuizItem[]
        if (Array.isArray(parsed) && parsed.length === 6) {
          const ts = Date.now()
          const questions: QuizQuestion[] = []
          for (let i = 0; i < parsed.length; i++) {
            const q = parsed[i]
            const quizQ: QuizQuestion = {
              id: 'q_' + ts.toString() + '_' + i.toString(),
              bloomLevel: q.bloomLevel ?? i,
              knowledgePointId: knowledgePointId,
              difficulty: q.difficulty ?? (i + 1),
              questionText: q.questionText ?? '',
              referenceAnswer: q.referenceAnswer ?? ''
            }
            questions.push(quizQ)
          }
          return questions
        }
      }
    } catch (_) {
      // JSON解析失败，使用模板题
    }

    return AIService.buildQuizQuestions(topicName, knowledgePointId, materials)
  }

  // ═══ 评价学生答案 ═══
  static async evaluateAnswer(
    question: QuizQuestion,
    studentAnswer: StudentAnswer
  ): Promise<AnswerEvaluation> {
    const pasteFlag = studentAnswer.pasteDetected ? '是' : '否'
    const prompt = '题目：' + question.questionText +
      '\n参考答案：' + question.referenceAnswer +
      '\n学生答案：' + studentAnswer.answerText +
      '\n作答耗时：' + Math.round(studentAnswer.answerDuration / 1000).toString() + '秒' +
      '\n检测到粘贴：' + pasteFlag +
      '\n\n请以JSON格式评价学生答案：{"score":0-100,"feedback":"简短评价","gapAnalysis":"差距分析","strengths":["优点1"],"weaknesses":["不足1"]}\n只返回JSON。'

    const systemPrompt = '你是教育评价专家。请客观评分，考察概念准确性、逻辑完整性、例证充分性和创新性。若检测到粘贴行为，适度降低评分。'
    const callResult = await AIService.smartCall(systemPrompt, prompt, 'evaluate')
    const content = callResult.content

    // 尝试解析结构化评价
    try {
      const jsonMatch = content.match(/\{[\s\S]*\}/)
      if (jsonMatch) {
        const parsed = JSON.parse(jsonMatch[0]) as ParsedEvalJSON
        const evalResult: AnswerEvaluation = {
          questionId: question.id,
          score: AIService.clampScore(parsed.score),
          feedback: parsed.feedback ?? '',
          gapAnalysis: parsed.gapAnalysis ?? '',
          strengths: Array.isArray(parsed.strengths) ? parsed.strengths : ['独立完成作答'],
          weaknesses: Array.isArray(parsed.weaknesses) ? parsed.weaknesses : []
        }
        return evalResult
      }
    } catch (_) {
      // JSON解析失败，使用启发式评分
    }

    return AIService.parseEvaluationHeuristic(question, studentAnswer)
  }

  // 启发式评价（LLM不可用时的fallback）
  private static parseEvaluationHeuristic(
    question: QuizQuestion,
    answer: StudentAnswer
  ): AnswerEvaluation {
    const text = answer.answerText
    const wordCount = text.length
    const hasPasted = answer.pasteDetected
    const wasTooQuick = answer.answerDuration < 5000
    const isEmpty = wordCount < 10

    let contentScore = 0
    if (!isEmpty && !hasPasted) {
      if (wordCount > 200) contentScore = 75 + Math.floor(Math.random() * 20)
      else if (wordCount > 100) contentScore = 60 + Math.floor(Math.random() * 20)
      else if (wordCount > 30) contentScore = 40 + Math.floor(Math.random() * 25)
      else contentScore = 20 + Math.floor(Math.random() * 25)
    }
    if (hasPasted) contentScore = Math.min(contentScore, 30)
    if (wasTooQuick) contentScore = Math.min(contentScore, 35)
    if (isEmpty) contentScore = 5

    const strengths: string[] = []
    const weaknesses: string[] = []
    if (wordCount > 50) strengths.push('能够进行一定篇幅的展开论述')
    else weaknesses.push('回答篇幅过短，建议展开详细论述')
    if (!hasPasted) strengths.push('独立完成作答')
    else weaknesses.push('检测到粘贴行为，请独立作答')
    if (wordCount > 100) strengths.push('具备较好的语言组织能力')
    if (!wasTooQuick) strengths.push('作答认真，投入了足够的思考时间')
    else weaknesses.push('作答速度过快，建议更深入思考')

    let gapAnalysis = ''
    if (contentScore >= 80) gapAnalysis = '回答整体质量较高，与参考答案的核心要点基本吻合。可在深度和创新性方面进一步提升。'
    else if (contentScore >= 60) gapAnalysis = '回答覆盖了部分要点，但深度和完整性存在差距。建议对照参考答案补充缺失的关键论点和例证。'
    else if (contentScore >= 30) gapAnalysis = '回答内容较为薄弱，与参考答案有较大差距。建议重新学习相关材料后再尝试作答。'
    else gapAnalysis = '回答内容严重不足。请先完成前置学习（第一问和第二问），建立基础知识框架后再来测评。'

    let feedback = ''
    if (contentScore >= 80) feedback = '优秀！理解深入，论述完整。'
    else if (contentScore >= 60) feedback = '良好，部分要点覆盖到位，仍有提升空间。'
    else if (contentScore >= 30) feedback = '需要加强，建议回顾核心概念后再试。'
    else feedback = '请先完成前置学习。'

    const result: AnswerEvaluation = {
      questionId: question.id,
      score: Math.min(contentScore, 100),
      feedback: feedback,
      gapAnalysis: gapAnalysis,
      strengths: strengths.length > 0 ? strengths : ['具备学习意愿'],
      weaknesses: weaknesses.length > 0 ? weaknesses : ['可进一步挑战更高难度']
    }
    return result
  }

  // ═══ 工具方法 ═══

  private static extractTopic(user: string): string {
    const quoted = user.match(/[""]([^""]+)[""]/)
    if (quoted) return quoted[1]
    const words = user.replace(/[？?？，,。.]/g, ' ').split(' ').filter(w => w.length > 1)
    return words.slice(0, 3).join(' ')
  }

  private static extractKeywords(topic: string, materials: MaterialItem[]): string[] {
    let content = ''
    for (let i = 0; i < materials.length; i++) {
      content += materials[i].title + ' ' + materials[i].content + ' '
    }
    const words = content.replace(/[，,。.：:；;！!？?、\n\r]/g, ' ').split(' ')
      .filter(w => w.length >= 2 && w.length <= 10)
    const freq: Record<string, number> = {}
    words.forEach(w => { freq[w] = (freq[w] ?? 0) + 1 })
    const sorted = Object.entries(freq)
    sorted.sort((a, b) => b[1] - a[1])
    const kwList: string[] = [topic]
    sorted.forEach(entry => {
      if (kwList.indexOf(entry[0]) === -1) {
        kwList.push(entry[0])
      }
    })
    return kwList.filter(w => w.length >= 2).slice(0, 12)
  }

  private static clampScore(score: number): number {
    return Math.max(0, Math.min(100, Math.round(score)))
  }

  private static extractSummaryFromContent(content: string, maxLen: number): string {
    const cleaned = content
      .replace(/\{[\s\S]*\}/, '')
      .replace(/```[\s\S]*```/g, '')
      .replace(/[#*`]/g, '')
      .trim()
    if (cleaned.length > 0) return cleaned.slice(0, maxLen)
    return ''
  }

  // ═══ 图谱构建 ==========================================

  private static buildGraphNodes(topic: string, keywords: string[], categories: string[], materials: MaterialItem[]): GraphNode[] {
    const nodes: GraphNode[] = []
    const rootNode: GraphNode = {
      id: 'root',
      label: topic,
      x: 300, y: 40, level: 0,
      description: topic + '核心概念体系',
      associatedMaterials: materials.filter(m => m.content.includes(topic)).map(m => m.id)
    }
    nodes.push(rootNode)

    const l2: string[] = categories.length >= 4 ? categories.slice(0, 4) : keywords.slice(0, 4)
    const l2Positions: Point[] = [
      { x: 100, y: 170 }, { x: 250, y: 150 }, { x: 400, y: 160 }, { x: 520, y: 175 }
    ]
    const defaultCategories: string[] = ['基础理论', '核心方法', '应用实践', '前沿发展']
    for (let i = 0; i < l2.length; i++) {
      const kw = l2[i]
      let displayLabel = kw.length > 6 ? kw.slice(0, 6) + '…' : kw
      if (!displayLabel) {
        displayLabel = defaultCategories[i] ?? kw.slice(0, 6)
      }
      const pos = l2Positions[i]
      const associatedIds: string[] = []
      for (let j = 0; j < materials.length; j++) {
        if (materials[j].content.includes(kw) || materials[j].title.includes(kw)) {
          associatedIds.push(materials[j].id)
        }
      }
      const node: GraphNode = {
        id: 'l2_' + i.toString(),
        label: displayLabel,
        x: pos ? pos.x : 200 + i * 120,
        y: pos ? pos.y : 170,
        level: 1,
        description: topic + '中' + displayLabel + '领域',
        associatedMaterials: associatedIds
      }
      nodes.push(node)
    }

    const l3 = keywords.slice(4, 10)
    const l3Positions: Point[] = [
      { x: 60, y: 300 }, { x: 170, y: 310 }, { x: 280, y: 290 },
      { x: 380, y: 300 }, { x: 470, y: 310 }, { x: 550, y: 305 }
    ]
    for (let i = 0; i < l3.length; i++) {
      if (i >= 6) continue
      const kw = l3[i]
      const pos = l3Positions[i]
      const associatedIds: string[] = []
      for (let j = 0; j < materials.length; j++) {
        if (materials[j].content.includes(kw)) {
          associatedIds.push(materials[j].id)
        }
      }
      const node: GraphNode = {
        id: 'l3_' + i.toString(),
        label: kw.length > 8 ? kw.slice(0, 7) + '…' : kw,
        x: pos ? pos.x : 100 + i * 90,
        y: pos ? pos.y : 300,
        level: 2,
        description: kw + ' - 属于' + topic + '知识体系中的具体概念',
        associatedMaterials: associatedIds
      }
      nodes.push(node)
    }
    return nodes
  }

  private static buildGraphEdges(nodes: GraphNode[]): GraphEdge[] {
    const edges: GraphEdge[] = []
    let root: GraphNode | undefined
    const l2List: GraphNode[] = []
    const l3List: GraphNode[] = []

    for (let i = 0; i < nodes.length; i++) {
      const n = nodes[i]
      if (n.level === 0) root = n
      else if (n.level === 1) l2List.push(n)
      else if (n.level === 2) l3List.push(n)
    }

    for (let i = 0; i < l2List.length; i++) {
      if (root) {
        edges.push({ fromId: root.id, toId: l2List[i].id, label: '包含', relationType: 'extends' })
      }
    }

    for (let i = 0; i < l3List.length; i++) {
      const n3 = l3List[i]
      let nearest = l2List[0]
      let minDist = Infinity
      for (let j = 0; j < l2List.length; j++) {
        const n2 = l2List[j]
        const d = Math.hypot(n2.x - n3.x, n2.y - n3.y)
        if (d < minDist) { minDist = d; nearest = n2 }
      }
      if (nearest) {
        edges.push({ fromId: nearest.id, toId: n3.id, label: '细化', relationType: 'prerequisite' })
      }
    }

    for (let i = 0; i < l2List.length - 1; i++) {
      edges.push({ fromId: l2List[i].id, toId: l2List[i + 1].id, label: '关联', relationType: 'supports' })
    }
    return edges
  }

  private static generateGraphSummary(topic: string, nodes: GraphNode[], edges: GraphEdge[], _materials: MaterialItem[]): string {
    let l1Count = 0
    let l2Count = 0
    for (let i = 0; i < nodes.length; i++) {
      if (nodes[i].level === 1) l1Count++
      if (nodes[i].level === 2) l2Count++
    }
    let summary = '"' + topic + '"的知识体系包含 ' + l1Count.toString() + ' 个主要分支和 ' + l2Count.toString() + ' 个具体概念节点，'
    summary += '通过 ' + edges.length.toString() + ' 条逻辑关系连接形成递进式认知网络。'
    return summary
  }

  // ═══ 争议构建 ==========================================

  private static buildDisputes(topic: string, _materials: MaterialItem[]): DisputePoint[] {
    const d1: DisputePoint = {
      id: 'd1',
      topic: topic + '中理论派 vs 实践派的方法论分歧',
      proArguments: [
        { source: '理论基础研究', content: '强调' + topic + '的数学严谨性和理论完备性，主张从第一性原理出发建立知识体系。', side: 'pro', credibility: 88 },
        { source: '经典教材观点', content: '扎实的理论基础是长期学术发展的保障，适用于研究型学习路径。', side: 'pro', credibility: 82 }
      ],
      conArguments: [
        { source: '工程实践报告', content: '实践驱动学习在' + topic + '中效率更高，项目实战能快速建立直观理解和应用能力。', side: 'con', credibility: 85 },
        { source: '行业调研数据', content: '85%的从业者认为实践项目比纯理论学习更能快速提升实际工作能力。', side: 'con', credibility: 90 }
      ],
      conclusion: topic + '的学习应采取理论实践结合策略：入门阶段以实践驱动建立直觉，进阶阶段回归理论深化理解。',
      aiAnalysis: '两种路径各有适用场景。理论路径优势在于体系完整性和迁移能力；实践路径优势在于快速反馈和应用导向。最佳实践是螺旋式交替推进。'
    }
    const d2: DisputePoint = {
      id: 'd2',
      topic: topic + '中传统方法 vs AI辅助方法的效率争议',
      proArguments: [
        { source: '传统学术观点', content: '传统方法在' + topic + '中经过长期验证，可控性和可解释性强。', side: 'pro', credibility: 80 },
        { source: '教育学研究', content: '传统学习路径有助于培养深度思考能力，避免对工具的过度依赖。', side: 'pro', credibility: 75 }
      ],
      conArguments: [
        { source: 'AI应用研究2025', content: 'AI辅助可将' + topic + '的学习效率提升40-60%，特别是在资料检索和模式识别方面。', side: 'con', credibility: 87 },
        { source: '技术趋势报告', content: '新一代AI工具已能准确回答专业领域问题，且提供实时交互式学习体验。', side: 'con', credibility: 83 }
      ],
      conclusion: 'AI不应替代思考而应增强思考。建议使用AI进行资料检索、概念解释和练习反馈，但核心理解和创造性思考仍需自主完成。',
      aiAnalysis: '争议本质在于对"学习"定义的不同理解。AI工具应定位为"认知增强器"而非"思考替代品"。'
    }
    return [d1, d2]
  }

  private static disputeSummary(topic: string, disputes: DisputePoint[]): string {
    if (disputes.length === 0) return topic + '领域暂未发现显著学术争议。'
    let summary = '在"' + topic + '"领域，共识别出 ' + disputes.length.toString() + ' 个核心争议点：'
    for (let i = 0; i < disputes.length; i++) {
      summary += '\n' + (i + 1).toString() + '. ' + disputes[i].topic
    }
    summary += '\n\n这些争议反映了该领域在方法论、实践路径和认知范式等方面的多元观点。'
    return summary
  }

  // ═══ 测评题构建 ========================================

  private static buildQuizQuestions(topic: string, kpId: string, materials: MaterialItem[]): QuizQuestion[] {
    let materialContent = ''
    for (let i = 0; i < materials.length; i++) {
      materialContent += materials[i].content + ' '
    }
    const hasMaterials = materialContent.length > 50
    const ts = Date.now()
    const refPrefix = hasMaterials ? '请参考上传资料中的相关定义。' : ''

    const q0: QuizQuestion = {
      id: 'q_' + ts.toString() + '_0', bloomLevel: 0, knowledgePointId: kpId, difficulty: 1,
      questionText: '【记忆】请列举"' + topic + '"的核心定义和3个关键术语，并说明其基本含义。',
      referenceAnswer: topic + '的定义应包含其本质属性和边界条件。关键术语取决于具体领域。' + refPrefix
    }
    const q1: QuizQuestion = {
      id: 'q_' + ts.toString() + '_1', bloomLevel: 1, knowledgePointId: kpId, difficulty: 2,
      questionText: '【理解】请用你自己的语言解释"' + topic + '"的核心原理，并用一个生活中的例子来类比说明。',
      referenceAnswer: '好的理解应该能用自己的话重新表述，并能找到恰当的类比。类比应贴近日常生活，让外行也能听懂。'
    }
    const q2: QuizQuestion = {
      id: 'q_' + ts.toString() + '_2', bloomLevel: 2, knowledgePointId: kpId, difficulty: 3,
      questionText: '【应用】假设你需要向团队介绍"' + topic + '"，请设计一个30分钟的分享大纲，包含至少一个互动环节。',
      referenceAnswer: '优秀的大纲应包含：1)为什么需要关注' + topic + '(动机) 2)核心概念(What) 3)运作原理(How) 4)实际案例 5)动手练习。'
    }
    const q3: QuizQuestion = {
      id: 'q_' + ts.toString() + '_3', bloomLevel: 3, knowledgePointId: kpId, difficulty: 3,
      questionText: '【分析】请将"' + topic + '"拆解为3-5个子模块，分析各模块之间的依赖关系，并画出逻辑结构图（用文字描述即可）。',
      referenceAnswer: '拆解应遵循MECE原则（相互独立、完全穷尽）。明确标注模块间的输入输出关系、前置依赖和执行顺序。'
    }
    const q4: QuizQuestion = {
      id: 'q_' + ts.toString() + '_4', bloomLevel: 4, knowledgePointId: kpId, difficulty: 4,
      questionText: '【评价】请批判性地评估"' + topic + '"在以下场景中的适用性和局限性：(1)小团队项目 (2)大规模企业应用 (3)学术研究。',
      referenceAnswer: '评价需要有明确的标准（如效率、成本、可维护性、学习曲线等），对每个场景给出"推荐/谨慎使用/不推荐"的结论和理由。'
    }
    const q5: QuizQuestion = {
      id: 'q_' + ts.toString() + '_5', bloomLevel: 5, knowledgePointId: kpId, difficulty: 5,
      questionText: '【创造】基于你对"' + topic + '"的理解，提出一个创新性的改进方案或一个全新的应用场景，说明其价值和可行性。',
      referenceAnswer: '创新方案应包含：当前存在的问题→提出的解决方案→相比现有方案的优势→可能面临的挑战。可行性分析应包含技术和资源评估。'
    }
    return [q0, q1, q2, q3, q4, q5]
  }

  // ═══ 本地推理响应 ======================================

  private static localGraphResponse(topic: string): string {
    return '# ' + topic + ' 知识体系分析\n\n## 核心框架\n' + topic + '的知识结构可以从基础理论、核心方法、应用实践三个维度进行组织。\n\n## 关键概念层次\n1. 基础层：底层原理和数学基础\n2. 方法层：核心算法/方法论\n3. 应用层：实际场景和案例\n\n## 学习路径建议\n建议采用"概念→原理→应用"的递进式学习路径。'
  }

  private static localDisputeResponse(topic: string): string {
    return '# ' + topic + ' 学术争议分析\n\n## 主要争议点\n1. 方法论选择：理论导向 vs 实践导向\n2. 工具使用：传统工具 vs AI辅助\n\n## 各方观点\n- 理论派强调体系完整性和深度理解\n- 实践派强调快速应用和项目驱动\n\n## 综合建议\n两种路径并非对立，而应根据学习阶段和个人目标灵活结合。'
  }

  private static localQuizResponse(topic: string): string {
    return '基于' + topic + '的布鲁姆六层次测评题已生成。每道题针对不同认知层级，从记忆、理解、应用到分析、评价、创造，全面检验学习效果。'
  }

  private static localEvalResponse(_topic: string, _user: string): string {
    return '基于学生答案的对比分析：关注概念准确性、逻辑完整性、例证充分性和创新性四个维度。'
  }

  private static localChatResponse(topic: string, _user: string): string {
    return '关于"' + topic + '"的问题，建议从以下角度思考：\n1. 核心概念是什么？\n2. 为什么重要？\n3. 如何应用到实际中？'
  }

  // ═══ 闪卡生成 ========================================

  // 从知识图谱节点生成闪卡
  static async generateFlashcardsFromGraph(
    nodes: GraphNode[], topic: string, courseId: string
  ): Promise<SRCard[]> {
    const conceptNodes = nodes.filter(n => n.level > 0)
    if (conceptNodes.length === 0) return []

    // 构建节点描述列表
    let nodeDescriptions = ''
    for (let i = 0; i < Math.min(conceptNodes.length, 10); i++) {
      nodeDescriptions += `- ${conceptNodes[i].label}: ${conceptNodes[i].description}\n`
    }

    const prompt = `请基于以下"${topic}"知识图谱节点生成闪卡，每张闪卡包含正面（概念）和背面（定义/解释）。

知识图谱节点：
${nodeDescriptions}

请以JSON数组格式返回：[{"front":"概念/问题","back":"定义/答案"}]
每个节点至少1张，最多3张闪卡。只返回JSON数组。`

    const systemPrompt = '你是教育内容专家，擅长将知识概念转化为高质量闪卡。每张闪卡正面的问题应能引出一个核心概念，背面的答案应准确、简洁、便于记忆。只返回JSON数组。'

    try {
      const callResult = await AIService.smartCall(systemPrompt, prompt, 'graph')
      const jsonMatch = callResult.content.match(/\[[\s\S]*\]/)
      if (jsonMatch) {
        const parsed = JSON.parse(jsonMatch[0]) as FlashcardRaw[]
        if (Array.isArray(parsed) && parsed.length > 0) {
          const cards: SRCard[] = []
          const ts = Date.now()
          for (let i = 0; i < parsed.length; i++) {
            const fc = FlashcardModel.createCard(courseId, parsed[i].front, parsed[i].back, topic)
            const srcNode = conceptNodes[i % conceptNodes.length]
            const srCard: SRCard = {
              id: fc.id,
              courseId: fc.courseId,
              question: fc.question,
              answer: fc.answer,
              sourceDimension: fc.sourceDimension,
              easeFactor: fc.easeFactor,
              interval: fc.interval,
              repetitions: fc.repetitions,
              nextReviewAt: fc.nextReviewAt,
              lastReviewAt: fc.lastReviewAt,
              createdAt: fc.createdAt,
              sourceType: SR_SOURCE_AI_GRAPH,
              sourceId: srcNode.id,
              bloomLevel: srcNode.level,
              totalReviews: 0,
              totalCorrect: 0
            }
            cards.push(srCard)
          }
          return cards
        }
      }
    } catch (_) {
      // JSON 解析失败，使用模板生成
    }

    return AIService.localFlashcardsFromGraph(conceptNodes, topic, courseId)
  }

  // 从错题生成闪卡
  static async generateFlashcardsFromMistakes(
    wrongAnswers: WrongAnswerItem[],
    courseId: string
  ): Promise<SRCard[]> {
    if (wrongAnswers.length === 0) return []

    let mistakesText = ''
    for (let i = 0; i < wrongAnswers.length; i++) {
      mistakesText += `题目${i + 1}: ${wrongAnswers[i].question.questionText}\n`
      mistakesText += `参考答案: ${wrongAnswers[i].question.referenceAnswer}\n`
      mistakesText += `学生答案: ${wrongAnswers[i].answer.answerText}\n\n`
    }

    const prompt = `以下学生答题存在不足，请基于错题生成复习闪卡：\n${mistakesText}\n请以JSON数组格式返回：[{"front":"概念/知识点问题","back":"该知识点的正确定义/答案"}]\n每个错题生成1-2张闪卡。只返回JSON数组。`

    const systemPrompt = '你是教育测评专家，擅长针对学生薄弱点生成精准的复习闪卡。闪卡正面应聚焦错误涉及的知识点，背面给出准确答案。只返回JSON数组。'

    try {
      const callResult = await AIService.smartCall(systemPrompt, prompt, 'quiz')
      const jsonMatch = callResult.content.match(/\[[\s\S]*\]/)
      if (jsonMatch) {
        const parsed = JSON.parse(jsonMatch[0]) as FlashcardRaw[]
        if (Array.isArray(parsed) && parsed.length > 0) {
          const cards: SRCard[] = []
          for (let i = 0; i < parsed.length; i++) {
            const sourceQA = wrongAnswers[i % wrongAnswers.length]
            const fc = FlashcardModel.createCard(courseId, parsed[i].front, parsed[i].back,
              `布鲁姆L${sourceQA.question.bloomLevel}`
            )
            const srCard: SRCard = {
              id: fc.id,
              courseId: fc.courseId,
              question: fc.question,
              answer: fc.answer,
              sourceDimension: fc.sourceDimension,
              easeFactor: fc.easeFactor,
              interval: fc.interval,
              repetitions: fc.repetitions,
              nextReviewAt: fc.nextReviewAt,
              lastReviewAt: fc.lastReviewAt,
              createdAt: fc.createdAt,
              sourceType: SR_SOURCE_AI_QUIZ_MISS,
              sourceId: sourceQA.question.id,
              bloomLevel: sourceQA.question.bloomLevel,
              totalReviews: 0,
              totalCorrect: 0
            }
            cards.push(srCard)
          }
          return cards
        }
      }
    } catch (_) {
      // JSON 解析失败
    }

    return AIService.localFlashcardsFromMistakes(wrongAnswers, courseId)
  }

  // 本地模板：从图谱节点生成闪卡
  private static localFlashcardsFromGraph(nodes: GraphNode[], topic: string, courseId: string): SRCard[] {
    const cards: SRCard[] = []
    for (let i = 0; i < Math.min(nodes.length, 8); i++) {
      const n = nodes[i]
      const fc = FlashcardModel.createCard(
        courseId,
        `[本地] ${n.label} 的定义是什么？`,
        `${n.label} 是 ${topic} 领域中的核心概念，指 ${n.description}`,
        topic
      )
      const srCard: SRCard = {
        id: fc.id, courseId: fc.courseId, question: fc.question, answer: fc.answer,
        sourceDimension: fc.sourceDimension, easeFactor: fc.easeFactor,
        interval: fc.interval, repetitions: fc.repetitions,
        nextReviewAt: fc.nextReviewAt, lastReviewAt: fc.lastReviewAt,
        createdAt: fc.createdAt, sourceType: SR_SOURCE_AI_GRAPH,
        sourceId: n.id, bloomLevel: n.level, totalReviews: 0, totalCorrect: 0
      }
      cards.push(srCard)
    }
    return cards
  }

  // 本地模板：从错题生成闪卡
  private static localFlashcardsFromMistakes(
    wrongAnswers: WrongAnswerItem[],
    courseId: string
  ): SRCard[] {
    const cards: SRCard[] = []
    for (let i = 0; i < wrongAnswers.length; i++) {
      const qa = wrongAnswers[i]
      const fc = FlashcardModel.createCard(
        courseId,
        `[本地] ${qa.question.questionText.substring(0, 50)}...`,
        qa.question.referenceAnswer,
        `布鲁姆L${qa.question.bloomLevel}`
      )
      const srCard: SRCard = {
        id: fc.id, courseId: fc.courseId, question: fc.question, answer: fc.answer,
        sourceDimension: fc.sourceDimension, easeFactor: fc.easeFactor,
        interval: fc.interval, repetitions: fc.repetitions,
        nextReviewAt: fc.nextReviewAt, lastReviewAt: fc.lastReviewAt,
        createdAt: fc.createdAt, sourceType: SR_SOURCE_AI_QUIZ_MISS,
        sourceId: qa.question.id, bloomLevel: qa.question.bloomLevel,
        totalReviews: 0, totalCorrect: 0
      }
      cards.push(srCard)
    }
    return cards
  }

  // ═══ 自适应学习路径生成 ═══
  static async generateAdaptivePath(
    dimensionScores: number[],
    weakDimensions: string[],
    knowledgeHealth: number,
    streak: number,
    recentQuizCount: number
  ): Promise<string> {
    const dimNames = ['记忆', '理解', '应用', '分析', '评价', '创造']
    let dimSummary = ''
    for (let i = 0; i < 6; i++) {
      const score = dimensionScores[i] ?? 0
      dimSummary += `${dimNames[i]}:${score}分 `
    }

    const prompt = `学习者当前状态：
- 布鲁姆六维得分：${dimSummary}
- 薄弱维度：${weakDimensions.length > 0 ? weakDimensions.join('、') : '无'}
- 知识健康度：${knowledgeHealth}%
- 连续学习天数：${streak}天
- 近期测评次数：${recentQuizCount}次

请作为AI学习导师，给出个性化学习建议。返回JSON：
{"recommendedAction":"核心建议(80字内)","weakDimensionAdvice":"薄弱维度针对性建议(100字内)","nextMilestone":"下一个学习里程碑(60字内)","difficultyLevel":"建议难度(current/easier/harder)","focusTopics":["推荐关注的知识领域"]}
只返回JSON。`

    const systemPrompt = '你是自适应学习系统的AI导师。根据布鲁姆认知层级数据，给出精准的个性化学习建议。'
    try {
      const callResult = await AIService.smartCall(systemPrompt, prompt, 'chat', 1024)
      return callResult.content
    } catch (_) {
      return JSON.stringify({
        recommendedAction: AIService.localAdaptiveAction(weakDimensions, streak),
        weakDimensionAdvice: weakDimensions.length > 0
          ? `建议加强"${weakDimensions.join('"和"')}"维度的专项训练，从Q2争议分析中获得批判性视角。`
          : '各维度表现均衡，可适当挑战更高难度内容。',
        nextMilestone: streak >= 7 ? '尝试挑战跨学科综合题' : '坚持每日学习，达成7天连续学习',
        difficultyLevel: knowledgeHealth >= 80 ? 'harder' : knowledgeHealth >= 50 ? 'current' : 'easier',
        focusTopics: weakDimensions.length > 0 ? weakDimensions : ['继续拓展知识广度']
      })
    }
  }

  private static localAdaptiveAction(weakDimensions: string[], streak: number): string {
    if (weakDimensions.length > 0) {
      return `"${weakDimensions.join('"和"')}"维度偏低，建议回顾Q2争议分析并多做${weakDimensions[0]}类练习`
    }
    if (streak < 3) return '刚开始学习之旅，建议先完成一个完整的三问学习周期'
    if (streak < 7) return '保持学习节奏，距离7天连续学习还有' + (7 - streak).toString() + '天'
    return '学习状态良好，可以尝试更高难度的跨学科挑战'
  }

  // ═══ 学习计划里程碑生成 ═══
  static async generateMilestonePlan(topic: string, timeframe: string): Promise<string> {
    const prompt = `你是一个学习规划专家。用户想要学习「${topic}」，目标时间 ${timeframe}。
请生成一个分阶段学习计划，包含 4-6 个里程碑，覆盖三问学习法（Q1知识框架→Q2争议分析→Q3测评检验→复习巩固）。
每个里程碑包含：标题、简短描述、建议时间（从开始算起的天数）。
以 JSON 数组格式返回：[{"title":"...","description":"...","dayOffset":1}]。只返回 JSON 数组。`

    const systemPrompt = '你是学习规划专家，擅长将学习目标分解为可执行的里程碑。返回 JSON 数组格式。'
    try {
      const callResult = await AIService.smartCall(systemPrompt, prompt, 'chat')
      return callResult.content
    } catch (_) {
      return AIService.localMilestoneResponse(topic, timeframe)
    }
  }

  private static localMilestoneResponse(_topic: string, _timeframe: string): string {
    return JSON.stringify([
      { title: '完成第一问：构建知识框架', description: 'AI 分析学习资料，生成知识图谱，建立认知框架', dayOffset: 2 },
      { title: '完成第二问：辨析多元观点', description: '探索学术争议，培养批判性思维', dayOffset: 5 },
      { title: '完成第三问：布鲁姆深度测评', description: '六维度全面检验学习成果，获取 AI 评价报告', dayOffset: 7 },
      { title: '间隔复习巩固', description: '使用科学间隔重复法复习闪卡，巩固知识记忆', dayOffset: 10 },
      { title: '综合回顾与反思', description: '回顾学习笔记，总结收获，规划下一步学习方向', dayOffset: 14 }
    ])
  }
}
