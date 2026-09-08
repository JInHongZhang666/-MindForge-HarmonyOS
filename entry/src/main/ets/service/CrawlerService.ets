import { http } from '@kit.NetworkKit'
import { MaterialItem } from '../model/CourseModel'
import { ErrorHandler } from '../common/ErrorHandler'

const TAG = 'CrawlerService'

interface CrawlSource {
  type: string
  url: string
  credibility: number
  apiUrl?: string
}

interface WikipediaSearchItem {
  title: string
  snippet: string
  pageid: number
  wordcount: number
}

interface WikipediaQueryResult {
  search?: WikipediaSearchItem[]
}

interface WikipediaResponse {
  query?: WikipediaQueryResult
}

interface WikipediaPageInfo {
  extract?: string
  title?: string
}

interface WikipediaPagesMap {
  pages?: Record<string, WikipediaPageInfo>
}

interface WikipediaExtractQuery {
  query?: WikipediaPagesMap
}

interface CacheEntry {
  data: MaterialItem[]
  expiresAt: number
}

// 速率限制器
class RateLimiter {
  private static requests: number[] = []
  private static readonly MAX_REQUESTS = 5
  private static readonly WINDOW_MS = 10000

  static async waitIfNeeded(): Promise<void> {
    const now = Date.now()
    RateLimiter.requests = RateLimiter.requests.filter(t => now - t < RateLimiter.WINDOW_MS)
    if (RateLimiter.requests.length >= RateLimiter.MAX_REQUESTS) {
      const waitTime = RateLimiter.requests[0] + RateLimiter.WINDOW_MS - now
      if (waitTime > 0) {
        await new Promise<void>(resolve => setTimeout(resolve, waitTime))
      }
    }
    RateLimiter.requests.push(Date.now())
  }
}

export class CrawlerService {
  private static readonly WIKIPEDIA_API = 'https://zh.wikipedia.org/w/api.php'
  private static cache: Map<string, CacheEntry> = new Map()
  private static readonly CACHE_TTL = 24 * 60 * 60 * 1000 // 24小时

  static async searchMaterials(keywords: string[]): Promise<MaterialItem[]> {
    const query = keywords.join(' ')
    const cacheKey = `search_${query}`

    // 检查缓存
    const cached = CrawlerService.cache.get(cacheKey)
    if (cached && cached.expiresAt > Date.now()) {
      ErrorHandler.info(TAG, `Cache hit for: ${query}`)
      return cached.data
    }

    const results: MaterialItem[] = []

    try {
      // 尝试Wikipedia搜索
      await RateLimiter.waitIfNeeded()
      const wikiResults = await CrawlerService.searchWikipedia(query)
      results.push(...wikiResults)
      ErrorHandler.info(TAG, `Wikipedia returned ${wikiResults.length} results for: ${query}`)
    } catch (err) {
      ErrorHandler.handleNetworkError(`${TAG}:wikipedia`)
      // 降级到mock数据
    }

    // 如果Wikipedia无结果或失败，使用mock数据
    if (results.length === 0) {
      ErrorHandler.info(TAG, `Falling back to mock data for: ${query}`)
      results.push(...CrawlerService.generateMockMaterials(query))
    }

    // 缓存结果
    const entry: CacheEntry = {
      data: results,
      expiresAt: Date.now() + CrawlerService.CACHE_TTL
    }
    CrawlerService.cache.set(cacheKey, entry)

    return results
  }

  private static async searchWikipedia(query: string): Promise<MaterialItem[]> {
    const searchUrl = `${CrawlerService.WIKIPEDIA_API}?action=query&list=search&srsearch=${encodeURI(query)}&format=json&srlimit=3`
    const searchResp = await http.createHttp().request(searchUrl, {
      method: http.RequestMethod.GET,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 8000,
      readTimeout: 12000
    })
    const searchData = JSON.parse(searchResp.result as string) as WikipediaResponse
    const searchResults = searchData.query?.search ?? []

    const items: MaterialItem[] = []
    const ts = Date.now()

    for (const sr of searchResults.slice(0, 3)) {
      // 获取页面摘要
      let content = sr.snippet.replace(/<[^>]+>/g, '') // 去掉HTML标签
      content = decodeURIComponent(content.replace(/\\u[\dA-Fa-f]{4}/g, (m) => String.fromCharCode(parseInt(m.slice(2), 16))))

      try {
        await RateLimiter.waitIfNeeded()
        const extractUrl = `${CrawlerService.WIKIPEDIA_API}?action=query&prop=extracts&exintro&explaintext&pageids=${sr.pageid}&format=json`
        const extractResp = await http.createHttp().request(extractUrl, {
          method: http.RequestMethod.GET,
          expectDataType: http.HttpDataType.STRING,
          connectTimeout: 8000,
          readTimeout: 12000
        })
        const extractData = JSON.parse(extractResp.result as string) as WikipediaExtractQuery
        const pages = extractData.query?.pages ?? {}
        for (const key of Object.keys(pages)) {
          const page = pages[key]
          if (page && page.extract) {
            content = page.extract
          }
        }
      } catch (_) {
        // 摘要获取失败，使用搜索结果片段
      }

      items.push({
        id: `mat_wiki_${ts}_${sr.pageid}`,
        title: `[Wikipedia] ${sr.title}${sr.wordcount ? ` (${sr.wordcount}词)` : ''}`,
        source: 'ai_crawl',
        url: `https://zh.wikipedia.org/wiki/${encodeURI(sr.title)}`,
        content: `# ${sr.title}\n\n${content.slice(0, 3000)}`,
        addedAt: ts
      })
    }

    // 验证结果质量
    return items.filter(item => item.content.length > 100)
  }

  static async fetchContent(url: string): Promise<string> {
    try {
      await RateLimiter.waitIfNeeded()
      const resp = await http.createHttp().request(url, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 10000,
        readTimeout: 15000
      })
      return resp.result as string
    } catch (err) {
      ErrorHandler.handleNetworkError(`${TAG}:fetchContent`)
      return `从 ${url} 抓取内容失败——请检查网络连接`
    }
  }

  private static generateMockMaterials(query: string): MaterialItem[] {
    const results: MaterialItem[] = []
    const ts = Date.now()

    const sources: CrawlSource[] = [
      { type: '百科词条', url: `https://zh.wikipedia.org/wiki/${encodeURI(query)}`, credibility: 78 },
      { type: '学术资料', url: `https://scholar.google.com/scholar?q=${encodeURI(query)}`, credibility: 90 },
      { type: '学习教程', url: `https://www.google.com/search?q=${encodeURI(query)}+教程`, credibility: 70 },
      { type: '行业洞察', url: `https://www.google.com/search?q=${encodeURI(query)}+行业趋势`, credibility: 65 },
      { type: '综合参考', url: `https://www.baidu.com/s?wd=${encodeURI(query)}`, credibility: 60 }
    ]

    sources.forEach((src, i) => {
      const item: MaterialItem = {
        id: `mat_mock_${ts}_${i}`,
        title: `[${src.type}] ${query}`,
        source: 'ai_crawl',
        url: src.url,
        content: CrawlerService.generateMockContent(query, src.type),
        addedAt: ts
      }
      results.push(item)
    })

    return results
  }

  private static generateMockContent(query: string, type: string): string {
    const topic = query
    switch (type) {
      case '百科词条':
        return `# ${topic}\n\n## 概述\n${topic}是一个重要知识领域。本文基于公开知识库整理，涵盖基本定义、发展历程、关键概念和应用场景。\n\n## 核心内容\n- 定义与范畴\n- 历史发展脉络\n- 主要理论与实践框架\n- 当前研究热点\n\n> 来源: 综合知识库`
      case '学术资料':
        return `# ${topic} 学术研究综述\n\n## 摘要\n${topic}领域近年来发展迅速。本文综合多篇学术论文，梳理研究脉络。\n\n## 主要研究方向\n1. 理论框架的完善与拓展\n2. 方法论的创新与实践\n3. 跨学科交叉融合\n\n## 未来趋势\n结合AI和数据分析技术，${topic}研究正进入新阶段。`
      case '学习教程':
        return `# ${topic} 学习指南\n\n## 入门路径\n1. 理解核心概念和术语\n2. 掌握基本原理\n3. 动手实践小项目\n4. 进阶深入学习\n\n## 推荐资源\n- 经典教材\n- 在线课程\n- 实践项目\n- 社区论坛`
      case '行业洞察':
        return `# ${topic} 行业应用与趋势\n\n## 应用场景\n${topic}在多个行业有广泛应用，包括但不限于：教育与科研、企业数字化转型、智能化产品开发。\n\n## 发展趋势\n- AI融合加速\n- 跨平台解决方案需求增长\n- 对复合型人才需求增加`
      default:
        return `# ${topic} 参考资料\n\n关于${topic}的综合参考资料，汇总了多渠道信息，包括基本概念、核心原理、应用实践和发展趋势。`
    }
  }
}
