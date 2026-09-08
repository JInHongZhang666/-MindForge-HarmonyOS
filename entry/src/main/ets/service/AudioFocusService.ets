// ═══════════════════════════════════════════
// AudioFocusService — White Noise & Ambient Sounds
// ═══════════════════════════════════════════

const TAG = 'AudioFocusService'

export interface AmbientSound {
  id: string
  name: string
  icon: string
  description: string
  audioUri: string
}

export const AMBIENT_SOUNDS: AmbientSound[] = [
  { id: 'rain', name: '雨声', icon: '🌧️', description: '淅淅沥沥的雨声，舒缓心神', audioUri: '' },
  { id: 'cafe', name: '咖啡厅', icon: '☕', description: '轻松的咖啡厅环境音，如临其境', audioUri: '' },
  { id: 'forest', name: '森林', icon: '🌲', description: '鸟鸣与叶响，置身大自然', audioUri: '' },
  { id: 'whitenoise', name: '白噪音', icon: '📡', description: '均匀的白噪音，屏蔽干扰', audioUri: '' },
  { id: 'ocean', name: '海浪', icon: '🌊', description: '海浪拍岸，平静而有节奏', audioUri: '' },
  { id: 'fireplace', name: '壁炉', icon: '🔥', description: '温暖的壁炉噼啪声', audioUri: '' },
  { id: 'lofi', name: 'Lo-Fi', icon: '🎵', description: '轻缓的 Lo-Fi 节拍，学习BGM', audioUri: '' },
  { id: 'none', name: '静音', icon: '🔇', description: '关闭环境音', audioUri: '' }
]

export class AudioFocusService {
  private static currentSound: AmbientSound | null = null
  private static volume: number = 0.3
  private static isPlaying: boolean = false
  // 音频播放器引用（实际部署时使用 @ohos.multimedia.audio）
  // private static audioPlayer: audio.AudioPlayer | null = null

  static async init(): Promise<void> {
    // 初始化音频引擎
    // 实际部署：import audio from '@ohos.multimedia.audio'
    // AudioFocusService.audioPlayer = audio.createAudioPlayer()
  }

  static async playSound(sound: AmbientSound): Promise<void> {
    if (sound.id === 'none') {
      await AudioFocusService.stop()
      return
    }

    AudioFocusService.currentSound = sound
    AudioFocusService.isPlaying = true

    // 实际部署时使用 @ohos.multimedia.audio 播放本地音频文件
    // const player = AudioFocusService.audioPlayer
    // player.src = `resource://rawfile/${sound.id}.mp3`
    // player.loop = true
    // player.setVolume(AudioFocusService.volume)
    // player.play()

    console.log(`[AudioFocusService] Playing: ${sound.name}`)
  }

  static async stop(): Promise<void> {
    AudioFocusService.isPlaying = false
    AudioFocusService.currentSound = null
    // AudioFocusService.audioPlayer?.stop()
  }

  static async toggle(): Promise<boolean> {
    if (AudioFocusService.isPlaying) {
      await AudioFocusService.stop()
      return false
    } else if (AudioFocusService.currentSound) {
      await AudioFocusService.playSound(AudioFocusService.currentSound)
      return true
    }
    return false
  }

  static setVolume(vol: number): void {
    AudioFocusService.volume = Math.max(0, Math.min(1, vol))
    // AudioFocusService.audioPlayer?.setVolume(AudioFocusService.volume)
  }

  static getVolume(): number {
    return AudioFocusService.volume
  }

  static getCurrentSound(): AmbientSound | null {
    return AudioFocusService.currentSound
  }

  static getIsPlaying(): boolean {
    return AudioFocusService.isPlaying
  }

  static getSounds(): AmbientSound[] {
    return AMBIENT_SOUNDS
  }
}
