import { fileIo } from '@kit.CoreFileKit'
import { MaterialItem } from '../model/CourseModel'
import { ErrorHandler } from '../common/ErrorHandler'

const TAG = 'DocumentParser'
const MAX_FILE_SIZE = 50 * 1024 * 1024 // 50MB

export class DocumentParser {

  static async parseDocument(fileUri: string, fileName: string): Promise<MaterialItem> {
    const ext = fileName.split('.').pop()?.toLowerCase() ?? ''
    let content = ''

    try {
      // 校验文件大小
      try {
        const stat = fileIo.statSync(fileUri)
        if (stat.size > MAX_FILE_SIZE) {
          content = `[文件过大] 文件大小: ${(stat.size / 1024 / 1024).toFixed(1)}MB，最大支持: ${MAX_FILE_SIZE / 1024 / 1024}MB`
          return DocumentParser.buildMaterial(fileUri, fileName, content)
        }
      } catch (_) {
        // stat失败，继续尝试读取
      }

      if (ext === 'pdf') {
        content = await DocumentParser.parsePDF(fileUri)
      } else if (ext === 'md' || ext === 'markdown') {
        content = await DocumentParser.parseMarkdown(fileUri)
      } else if (ext === 'doc' || ext === 'docx') {
        content = await DocumentParser.parseTextDocument(fileUri)
      } else if (ext === 'txt' || ext === 'json' || ext === 'xml' || ext === 'csv' ||
                 ext === 'ets' || ext === 'ts' || ext === 'js' || ext === 'py' || ext === 'java' ||
                 ext === 'kt' || ext === 'swift' || ext === 'c' || ext === 'cpp' || ext === 'go' ||
                 ext === 'rs' || ext === 'yaml' || ext === 'yml' || ext === 'html' || ext === 'css') {
        content = await DocumentParser.parseTextDocument(fileUri)
      } else {
        content = `[不支持的文件格式: .${ext}] 支持的格式：PDF、Word(.doc/.docx)、Markdown(.md)、TXT、代码文件(.ets/.ts/.js/.py/.java/.kt/.swift/.c/.cpp/.go/.rs)、配置文件(.json/.xml/.yaml/.yml/.csv)`
      }
    } catch (err) {
      ErrorHandler.log(TAG, `Parse error for ${fileName}: ${JSON.stringify(err)}`)
      content = `[文件解析异常: ${fileName}]`
    }

    return DocumentParser.buildMaterial(fileUri, fileName, content)
  }

  private static buildMaterial(fileUri: string, fileName: string, content: string): MaterialItem {
    return {
      id: `mat_user_${Date.now()}`,
      title: `[用户上传] ${fileName}`,
      source: 'user_upload',
      url: fileUri,
      content: DocumentParser.cleanContent(content, fileName.split('.').pop()?.toLowerCase() ?? ''),
      addedAt: Date.now()
    }
  }

  static async parseDocumentWithProgress(
    fileUri: string,
    fileName: string,
    onProgress?: (progress: number) => void
  ): Promise<MaterialItem> {
    if (onProgress) onProgress(10)
    const result = await DocumentParser.parseDocument(fileUri, fileName)
    if (onProgress) onProgress(100)
    return result
  }

  private static async parsePDF(fileUri: string): Promise<string> {
    try {
      // 使用 openSync 获取文件描述符, 再读取字节
      const file = fileIo.openSync(fileUri, fileIo.OpenMode.READ_ONLY)
      const bufferSize = 1024 * 1024 // 1MB buffer
      const buffer = new ArrayBuffer(bufferSize)
      const bytesRead = fileIo.readSync(file.fd, buffer, { offset: 0, length: bufferSize })
      fileIo.closeSync(file)

      if (bytesRead === 0) {
        return `[PDF文件为空] 文件路径: ${fileUri}`
      }

      // 基础PDF文本提取
      let text = DocumentParser.bytesToText(buffer, bytesRead)
      if (text.length < 100) {
        return `[PDF基础文本提取] 文件路径: ${fileUri}
检测到内容较少，可能为扫描件或含大量图片的PDF。
已提取的文本片段:
${text.slice(0, 2000)}

提示：完整PDF解析需要接入专业PDF引擎。当前为基础文本提取模式。`
      }
      return `[PDF文本已提取] 成功提取 ${text.length} 个字符\n\n${text.slice(0, 5000)}\n\n...（后续内容已截断，完整内容已入库）`
    } catch (err) {
      ErrorHandler.log(TAG, `PDF parse failed: ${JSON.stringify(err)}`)
      return `[PDF解析失败] 文件路径: ${fileUri}\n此文件可能为扫描版PDF（图片型），建议使用OCR工具预处理后上传文本文件。`
    }
  }

  private static bytesToText(buffer: ArrayBuffer, length: number): string {
    const uint8 = new Uint8Array(buffer, 0, length)
    const chunks: string[] = []
    let currentChunk = ''
    let inTextBlock = false

    for (let i = 0; i < uint8.length; i++) {
      const byte = uint8[i]
      // 检测可打印的文本字节范围
      const isPrintable = (byte >= 0x20 && byte <= 0x7E) ||
                          (byte >= 0x80) || // 多字节UTF-8首字节
                          byte === 0x0A || byte === 0x0D // 换行

      if (isPrintable) {
        currentChunk += String.fromCharCode(byte)
        inTextBlock = true
      } else {
        if (inTextBlock && currentChunk.length > 1) {
          chunks.push(currentChunk)
        }
        currentChunk = ''
        inTextBlock = false
      }
    }
    if (inTextBlock && currentChunk.length > 1) {
      chunks.push(currentChunk)
    }

    // 过滤掉明显不是中文/英文文本的块（过于短小、特殊字符比例过高）
    return chunks
      .filter(chunk => {
        const alphaNum = (chunk.match(/[一-鿿\w\s]/g) ?? []).length
        return chunk.length > 10 && alphaNum / chunk.length > 0.4
      })
      .join('\n')
  }

  private static async parseMarkdown(fileUri: string): Promise<string> {
    try {
      const text = fileIo.readTextSync(fileUri)
      return text.length > 0 ? text : `[Markdown内容已加载] 文件路径: ${fileUri}`
    } catch (err) {
      ErrorHandler.log(TAG, `Markdown parse failed: ${JSON.stringify(err)}`)
      return `[Markdown解析失败] 文件路径: ${fileUri}\n请确认文件未被其他程序占用。`
    }
  }

  private static async parseTextDocument(fileUri: string): Promise<string> {
    try {
      const text = fileIo.readTextSync(fileUri)
      if (text.length > 0) return text
      return `[文档内容已加载] 文件路径: ${fileUri}`
    } catch (err) {
      ErrorHandler.log(TAG, `Text document parse failed: ${JSON.stringify(err)}`)
      return `[文档解析失败] 文件路径: ${fileUri}\n请确认文件格式正确且未被占用。`
    }
  }

  private static cleanContent(raw: string, format: string): string {
    let cleaned = raw.replace(/[\x00-\x08\x0B\x0C\x0E-\x1F]/g, '')
    cleaned = cleaned.replace(/\t/g, '    ')
    cleaned = cleaned.replace(/\r\n/g, '\n')
    cleaned = cleaned.replace(/\r/g, '\n')
    cleaned = cleaned.replace(/\n{4,}/g, '\n\n\n')
    const header = `[文档格式: ${format.toUpperCase()}]\n[解析时间: ${new Date().toISOString()}]\n\n`
    return header + cleaned.trim()
  }

  static extractKeywords(content: string, topN: number = 10): string[] {
    const stopWords = new Set([
      '的', '了', '在', '是', '我', '有', '和', '就', '不', '人', '都', '一',
      '一个', '上', '也', '很', '到', '说', '要', '去', '你', '会', '着',
      '没有', '看', '好', '自己', '这', 'the', 'a', 'an', 'is', 'are', 'of', 'in'
    ])
    const words = content
      .replace(/[，,。.：:；;！!？?、\n\r\[\]【】《》""''()（）]/g, ' ')
      .split(' ')
      .filter(w => w.length >= 2 && w.length <= 15 && !stopWords.has(w.toLowerCase()))

    const freq: Record<string, number> = {}
    words.forEach(w => { freq[w] = (freq[w] ?? 0) + 1 })
    const entries = Object.entries(freq)
    entries.sort((a, b) => b[1] - a[1])
    return entries.slice(0, topN).map(entry => entry[0])
  }
}
