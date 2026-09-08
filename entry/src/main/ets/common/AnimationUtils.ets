// ═══════════════════════════════════════════
// AnimationUtils — MindForge 动画工具库 v1.0
// HarmonyOS ArkTS 原生动画封装
// ═══════════════════════════════════════════
import { curves } from '@kit.ArkUI'
import {
  DURATION_FAST, DURATION_NORMAL, DURATION_SLOW, DURATION_ENTER,
  STAGGER_BASE_DELAY, STAGGER_DELAY, CURVE_SPRING, CURVE_SMOOTH,
  PRESS_SCALE, PRESS_SCALE_DURATION
} from './constants'

// ── 弹簧曲线预设 ──

/** 弹性入场 - 用于弹窗/卡片弹入 */
export function springBounceIn(): Curve {
  return curves.springCurve(0, 1, 200, 10)
}

/** 柔和弹簧 - 用于列表/徽章入场 */
export function springGentle(): Curve {
  return curves.springCurve(0, 1, 100, 15)
}

/** 弹性回弹 - 用于按钮/选中反馈 */
export function springSnappy(): Curve {
  return curves.springCurve(0, 1, 300, 20)
}

/** 模拟 outBack 缓动 - 轻微超出再回弹 */
export function curveOutBack(): Curve {
  return curves.cubicBezierCurve(0.34, 1.56, 0.64, 1)
}

/** 模拟 outExpo 缓动 - 快速衰减 */
export function curveOutExpo(): Curve {
  return curves.cubicBezierCurve(0.16, 1, 0.3, 1)
}

/** 模拟 inOutCubic 缓动 */
export function curveInOutCubic(): Curve {
  return curves.cubicBezierCurve(0.65, 0, 0.35, 1)
}

// ── 交错延迟生成器 ──

/**
 * 生成交错延迟数组
 * @param count 元素数量
 * @param baseDelay 基础延迟(ms)
 * @param from 起始位置 'first' | 'center' | 'last'
 */
export function buildStaggerDelays(count: number, baseDelay: number = STAGGER_BASE_DELAY, from: string = 'first'): number[] {
  const delays: number[] = []
  for (let i = 0; i < count; i++) {
    let index = i
    if (from === 'center') {
      const center = Math.floor(count / 2)
      index = Math.abs(i - center)
    } else if (from === 'last') {
      index = count - 1 - i
    }
    delays.push(index * baseDelay)
  }
  return delays
}

/**
 * 为 ForEach 列表中的每个元素计算延迟
 * @param index 当前元素索引
 * @param baseDelay 基础延迟(ms)
 * @param startOffset 起始偏移(ms)
 */
export function staggerIndex(index: number, baseDelay: number = STAGGER_BASE_DELAY, startOffset: number = 0): number {
  return startOffset + index * baseDelay
}

// ── 按压反馈 ──

/**
 * 按压缩放动画 - 在 onClick/onTouch 中使用
 * 用法:
 *   @State pressedScale: number = 1
 *   onTouch: (event) => {
 *     if (event.type === TouchType.Down) {
 *       animateTo({ duration: PRESS_SCALE_DURATION }, () => { this.pressedScale = PRESS_SCALE })
 *     } else {
 *       animateTo({ duration: PRESS_SCALE_DURATION, curve: springSnappy() }, () => { this.pressedScale = 1 })
 *     }
 *   }
 */
export const PRESS_SCALE_VALUE = PRESS_SCALE
export const PRESS_SCALE_DURATION_MS = PRESS_SCALE_DURATION

/**
 * 在 animateTo 中触发的按压缩放
 * @param isPressed 是否按下
 * @param targetScale 目标缩放值
 */
export function pressScaleTarget(isPressed: boolean, targetScale: number = PRESS_SCALE): number {
  return isPressed ? targetScale : 1
}

// ── 常用动画参数预设 ──

/** 入场动画: 从下方滑入 + 淡入 */
export interface FadeSlideParams {
  opacity: number       // 目标透明度 (0→1)
  translateY: number    // 目标位移 (20→0)
  duration: number      // 动画时长
  delay: number         // 延迟
  curve: Curve          // 缓动曲线
}

export function fadeSlideInPreset(delay: number = 0): FadeSlideParams {
  return {
    opacity: 1,
    translateY: 0,
    duration: DURATION_ENTER,
    delay: delay,
    curve: curveOutExpo()
  }
}

/** 出场动画: 向上滑出 + 淡出 */
export function fadeSlideOutPreset(delay: number = 0): FadeSlideParams {
  return {
    opacity: 0,
    translateY: -20,
    duration: DURATION_FAST,
    delay: delay,
    curve: Curve.EaseIn
  }
}

/** 弹入动画: scale + opacity */
export function popInPreset(delay: number = 0): { opacity: number, scale: number, duration: number, delay: number, curve: Curve } {
  return {
    opacity: 1,
    scale: 1,
    duration: DURATION_NORMAL,
    delay: delay,
    curve: springBounceIn()
  }
}

// ── 呼吸脉冲动画 ──

/**
 * 呼吸脉冲 - 用于装饰元素（光晕球等）
 * 用法：在 aboutToAppear 中启动 setInterval 改变 @State pulsePhase
 */
export function breathingPulseValue(phase: number): number {
  // phase 在 0-2PI 之间循环
  return 1 + Math.sin(phase) * 0.06
}

/**
 * 脉冲更新间隔(ms) - 用于 setInterval
 */
export const BREATHING_INTERVAL = 50

/**
 * 每帧相位增量 - 用于平滑呼吸
 */
export const BREATHING_PHASE_STEP = 0.05

// ── 骨架屏闪光参数 ──

/**
 * 骨架屏闪光动画参数
 * 用法：使用 animateTo 循环移动渐变色位置
 */
export interface ShimmerParams {
  gradientStart: number   // 渐变起始位置 (0-1)
  gradientEnd: number     // 渐变结束位置 (0.2-1.2)
  duration: number        // 动画周期(ms)
}

export function shimmerPreset(): ShimmerParams {
  return {
    gradientStart: 0,
    gradientEnd: 1,
    duration: 1500
  }
}

// ── 3D 翻转参数 ──

/**
 * 卡片翻转角度计算
 * @param isFlipped 是否已翻转
 * @param perspective 透视距离
 */
export function flipAngle(isFlipped: boolean): number {
  return isFlipped ? 180 : 0
}

export const FLIP_DURATION = 400
export const FLIP_PERSPECTIVE = 800

// ── 入场动画触发工具 ──

/**
 * 序列化入场：依次触发多个状态变更
 * @param callbacks 回调数组 [{ delay, action }]
 */
export function sequentialEntrance(
  callbacks: Array<{ delay: number, action: () => void }>
): void {
  for (const cb of callbacks) {
    setTimeout(() => {
      cb.action()
    }, cb.delay)
  }
}

/**
 * 在 animateTo 中统一触发入场状态
 * 配合 @State opacity/translateY 等状态使用
 */
export function triggerEntrance(
  setOpacity: (v: number) => void,
  setTranslateY: (v: number) => void,
  delay: number = 0,
  duration: number = DURATION_ENTER
): void {
  setTimeout(() => {
    animateTo({ duration: duration, curve: curveOutExpo() }, () => {
      setOpacity(1)
      setTranslateY(0)
    })
  }, delay)
}

// ── 数字滚动动画 ──

/**
 * 数字滚动计数器
 * @param from 起始值
 * @param to 目标值
 * @param duration 总时长(ms)
 * @param onUpdate 每帧回调
 * @param curve 缓动曲线
 * @returns 清理函数
 */
export function animateNumber(
  from: number,
  to: number,
  duration: number,
  onUpdate: (value: number) => void,
  curve: Curve = Curve.EaseOut
): () => void {
  if (from >= to) {
    onUpdate(to)
    return () => {}
  }

  const startTime = Date.now()
  let timerId: number = 0
  let stopped = false

  const tick = () => {
    if (stopped) return
    const elapsed = Date.now() - startTime
    const progress = Math.min(elapsed / duration, 1)
    // 使用 EaseOut 近似
    const eased = 1 - Math.pow(1 - progress, 3)
    const current = Math.round(from + (to - from) * eased)
    onUpdate(current)
    if (progress < 1) {
      timerId = setTimeout(tick, 16) // ~60fps
    } else {
      onUpdate(to)
    }
  }

  timerId = setTimeout(tick, 0)

  return () => {
    stopped = true
    if (timerId) {
      clearTimeout(timerId)
      timerId = 0
    }
  }
}

// ── Tab 切换方向动画 ──

/**
 * Tab 切换方向计算
 * @param currentIndex 当前 tab
 * @param previousIndex 上一个 tab
 * @returns 返回 translateX 偏移方向 (-1=从左来, 1=从右来)
 */
export function tabSlideDirection(currentIndex: number, previousIndex: number): number {
  if (currentIndex > previousIndex) return 1  // 从左进入
  if (currentIndex < previousIndex) return -1 // 从右进入
  return 0
}

/**
 * Tab 内容滑动入场的 translateX 起始值
 */
export function tabSlideFrom(direction: number): number {
  return direction * 30
}
