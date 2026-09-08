import { router, curves } from '@kit.ArkUI'
import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { fileIo } from '@kit.CoreFileKit'
import { UserProfile, UserModel } from '../model/UserModel'
import { StorageService } from '../service/StorageService'
import { ThemeProvider } from '../common/ThemeProvider'
import {
  AVATAR_PRESETS, AvatarPreset,
  SHADOW_BTN_GLOW, RADIUS_XL, RADIUS_2XL, RADIUS_MD,

  STORAGE_KEY_AVATAR_DIR,
  DECOR_ORB_SIZE_LG, DECOR_ORB_SIZE_MD,
  RADIUS_FULL, SHADOW_CARD_PREMIUM, BACKDROP_BLUR_MD
} from '../common/constants'
import { IconButton } from '../components/IconButton'
import { AppIcon } from '../components/AppIcon'

@Entry
@Component
struct EditProfilePage {
  @State user: UserProfile = UserModel.createProfile('', 'magic', 'secret', '')
  @State selectedAvatar: string = 'magic'
  @State avatarType: string = 'preset'   // 'preset' | 'custom'
  @State customAvatarPath: string = ''
  @State nickname: string = ''
  @State gender: string = 'secret'
  @State bio: string = ''
  @State avatarOpacity: number = 0
  @State formOpacity: number = 0
  @State gridOpacity: number = 0
  @State orbPulse: number = 0
  @State avatarPulse: number = 0
  @State savedConfirm: boolean = false
  private orbTimer: number = 0

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as Record<string, Object>
    const userJson = params?.['userJson'] as string ?? ''
    if (userJson) {
      this.user = JSON.parse(userJson) as UserProfile
      this.selectedAvatar = this.user.avatar || 'magic'
      this.avatarType = this.user.avatarType || 'preset'
      this.customAvatarPath = this.user.avatarPath || ''
      this.nickname = this.user.nickname
      this.gender = this.user.gender
      this.bio = this.user.bio
    }
    setTimeout(() => {
      animateTo({ duration: 400, curve: curves.springCurve(0, 1, 200, 10) }, () => { this.avatarOpacity = 1 })
    }, 80)
    setTimeout(() => {
      animateTo({ duration: 300, curve: Curve.EaseOut }, () => { this.gridOpacity = 1 })
    }, 180)
    setTimeout(() => {
      animateTo({ duration: 350, curve: Curve.EaseOut }, () => { this.formOpacity = 1 })
    }, 280)

    // 光晕呼吸 + 头像脉冲
    this.orbTimer = setInterval(() => {
      this.orbPulse += 0.04
      if (this.orbPulse > Math.PI * 2) this.orbPulse -= Math.PI * 2
      this.avatarPulse += 0.05
      if (this.avatarPulse > Math.PI * 2) this.avatarPulse -= Math.PI * 2
    }, 50)
  }

  aboutToDisappear(): void {
    if (this.orbTimer) { clearInterval(this.orbTimer); this.orbTimer = 0 }
  }

  build() {
    Stack() {
      // 装饰光晕
      Column()
        .width(DECOR_ORB_SIZE_LG)
        .height(DECOR_ORB_SIZE_LG)
        .borderRadius(DECOR_ORB_SIZE_LG / 2)
        .linearGradient({
          angle: 135,
          colors: ThemeProvider.isDark
            ? [['#1E1B4B', 0], ['#312E81', 1]]
            : [['#6366F120', 0], ['#EC489910', 1]]
        })
        .opacity(0.06 + Math.sin(this.orbPulse) * 0.03)
        .blur(40)
        .position({ x: '-20%', y: '5%' })

      Column()
        .width(DECOR_ORB_SIZE_MD)
        .height(DECOR_ORB_SIZE_MD)
        .borderRadius(DECOR_ORB_SIZE_MD / 2)
        .linearGradient({
          angle: 225,
          colors: ThemeProvider.isDark
            ? [['#312E81', 0], ['#1E1B4B', 1]]
            : [['#EC489920', 0], ['#6366F110', 1]]
        })
        .opacity(0.04 + Math.cos(this.orbPulse * 1.3) * 0.02)
        .blur(30)
        .position({ x: '70%', y: '60%' })

      Column() {
        // 头部
        Row() {
          IconButton({
            icon: 'back',
            variant: 'outline',
            btnSize: 'md',
            iconSize: 20,
            onTap: () => router.back({ url: '' })
          })

          Text('编辑资料')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(ThemeProvider.textPrimary)
            .margin({ left: 10 })
            .layoutWeight(1)

          Text('保存')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .padding({ left: 16, right: 16, top: 7, bottom: 7 })
            .linearGradient({
              angle: 135,
              colors: [['#6366F1', 0], ['#8B5CF6', 1]]
            })
            .borderRadius(RADIUS_FULL)
            .shadow({ radius: 10, color: '#6366F135', offsetX: 0, offsetY: 4 })
            .onClick(() => { this.handleSave() })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        .backgroundColor(ThemeProvider.glassBgStrong)
        .backdropBlur(20)
        .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })

        Scroll() {
          Column() {
            // ── 头像预览 ──
            Column() {
              Stack() {
                // 呼吸光晕
                Column()
                  .width(88 + Math.sin(this.avatarPulse) * 8)
                  .height(88 + Math.sin(this.avatarPulse) * 8)
                  .borderRadius(44 + Math.sin(this.avatarPulse) * 4)
                  .linearGradient({
                    angle: 135,
                    colors: this.resolveAvatarGradient()
                  })
                  .opacity(0.12 + Math.sin(this.avatarPulse) * 0.06)
                  .blur(16)
                  .position({ x: '50%', y: '50%' })
                  .markAnchor({ x: '50%', y: '50%' })

                if (this.avatarType === 'custom' && this.customAvatarPath) {
                  // 自定义图片头像
                  Column()
                    .width(80).height(80)
                    .borderRadius(40)
                    .linearGradient({
                      angle: 135,
                      colors: [['#6366F1', 0], ['#EC4899', 1]]
                    })
                    .opacity(0.15)
                    .blur(12)

                  Image(this.customAvatarPath)
                    .width(76)
                    .height(76)
                    .borderRadius(38)
                    .objectFit(ImageFit.Cover)
                } else {
                  Column()
                    .width(80).height(80)
                    .borderRadius(40)
                    .linearGradient({
                      angle: 135,
                      colors: this.resolveAvatarGradient()
                    })
                    .opacity(0.15)
                    .blur(12)

                  AppIcon({
                    name: this.resolveAvatarEmoji(),
                    iconSize: 48,
                    color: this.resolveAvatarColor(),
                    withBackground: true,
                    bgVariant: 'glass',
                    bgSize: 68,
                    withGlow: true
                  })
                }
              }
              .alignContent(Alignment.Center)
              .margin({ bottom: 8 })

              Text(this.nickname || '未设置昵称')
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(ThemeProvider.textPrimary)
                .margin({ bottom: 2 })

              if (this.avatarType === 'custom') {
                Text('自定义头像')
                  .fontSize(11)
                  .fontColor(ThemeProvider.textTertiary)
              }
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
            .opacity(this.avatarOpacity)
            .margin({ top: 20, bottom: 16 })

            // ── 头像选择 ──
            Column() {
              Row() {
                Text('更换头像')
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(ThemeProvider.textTertiary)
                  .layoutWeight(1)

                Button() {
                  Text('📷 从相册选择')
                    .fontSize(12)
                    .fontWeight(FontWeight.Medium)
                }
                .height(34)
                .fontColor(ThemeProvider.brand)
                .backgroundColor(ThemeProvider.brandLight)
                .borderRadius(RADIUS_FULL)
                .padding({ left: 14, right: 14 })
                .onClick(() => { this.pickCustomAvatar() })
              }
              .width('100%')
              .margin({ bottom: 12 })

              Grid() {
                ForEach(AVATAR_PRESETS, (preset: AvatarPreset, i: number) => {
                  GridItem() {
                    Stack() {
                      Column()
                        .width(52).height(52)
                        .borderRadius(26)
                        .linearGradient({
                          angle: 135,
                          colors: [[preset.colors[0], 0], [preset.colors[1], 1]]
                        })
                        .shadow(this.selectedAvatar === preset.id && this.avatarType === 'preset'
                          ? { radius: 14, color: preset.colors[0] + '50', offsetX: 0, offsetY: 4 }
                          : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })

                      Text(preset.emoji)
                        .fontSize(24)
                    }
                    .alignContent(Alignment.Center)
                    .scale(this.selectedAvatar === preset.id && this.avatarType === 'preset'
                      ? { x: 1.12, y: 1.12 } : { x: 1, y: 1 })
                    .animation({ duration: 250, curve: curves.springCurve(0, 1, 200, 12) })
                    .border({
                      width: this.selectedAvatar === preset.id && this.avatarType === 'preset' ? 2.5 : 0,
                      color: this.selectedAvatar === preset.id && this.avatarType === 'preset'
                        ? preset.colors[0] : 'transparent'
                    })
                    .borderRadius(28)
                    .opacity(this.gridOpacity)
                  }
                  .onClick(() => {
                    this.selectedAvatar = preset.id
                    this.avatarType = 'preset'
                  })
                })
              }
              .columnsTemplate('1fr 1fr 1fr')
              .rowsGap(10)
              .columnsGap(10)
              .width('100%')
            }
            .width('100%')
            .padding(16)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .opacity(this.formOpacity)
            .margin({ left: 16, right: 16, bottom: 14 })

            // ── 昵称 ──
            Column() {
              Row() {
                Column()
                  .width(3).height(16)
                  .borderRadius(2)
                  .linearGradient({ angle: 180, colors: [['#6366F1', 0], ['#A78BFA', 1]] })
                  .margin({ right: 8 })
                Text('昵称')
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(ThemeProvider.textTertiary)
              }
              .margin({ bottom: 10 })

              TextInput({ text: this.nickname, placeholder: '请输入昵称' })
                .fontSize(15)
                .fontColor(ThemeProvider.textPrimary)
                .placeholderColor(ThemeProvider.textTertiary)
                .backgroundColor(ThemeProvider.isDark ? '#1E293B' : '#F8FAFC')
                .borderRadius(RADIUS_MD)
                .height(46)
                .padding({ left: 14, right: 14 })
                .maxLength(12)
                .onChange((value: string) => { this.nickname = value })
            }
            .width('100%')
            .padding(16)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .opacity(this.formOpacity)
            .margin({ left: 16, right: 16, bottom: 14 })

            // ── 性别 ──
            Column() {
              Row() {
                Column()
                  .width(3).height(16)
                  .borderRadius(2)
                  .linearGradient({ angle: 180, colors: [['#EC4899', 0], ['#F472B6', 1]] })
                  .margin({ right: 8 })
                Text('性别')
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(ThemeProvider.textTertiary)
              }
              .margin({ bottom: 10 })

              Row() {
                this.GenderPill('male', '♂', '男')
                this.GenderPill('female', '♀', '女')
                this.GenderPill('secret', '?', '保密')
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)
            }
            .width('100%')
            .padding(16)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .opacity(this.formOpacity)
            .margin({ left: 16, right: 16, bottom: 14 })

            // ── 个性签名 ──
            Column() {
              Row() {
                Column()
                  .width(3).height(16)
                  .borderRadius(2)
                  .linearGradient({ angle: 180, colors: [['#10B981', 0], ['#6EE7B7', 1]] })
                  .margin({ right: 8 })
                Text('个性签名')
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(ThemeProvider.textTertiary)
              }
              .margin({ bottom: 10 })

              TextInput({ text: this.bio, placeholder: '写一句个性签名...' })
                .fontSize(14)
                .fontColor(ThemeProvider.textPrimary)
                .placeholderColor(ThemeProvider.textTertiary)
                .backgroundColor(ThemeProvider.isDark ? '#1E293B' : '#F8FAFC')
                .borderRadius(RADIUS_MD)
                .height(46)
                .padding({ left: 14, right: 14 })
                .maxLength(30)
                .onChange((value: string) => { this.bio = value })
            }
            .width('100%')
            .padding(16)
            .backgroundColor(ThemeProvider.cardPremiumBg)
            .borderRadius(RADIUS_XL)
            .shadow(SHADOW_CARD_PREMIUM)
            .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
            .opacity(this.formOpacity)
            .margin({ left: 16, right: 16, bottom: 30 })
          }
          .padding({ top: 8 })
          .opacity(this.avatarOpacity)
        }
        .scrollBar(BarState.Off)
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(ThemeProvider.bg)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  GenderPill(gender: string, emoji: string, label: string) {
    Column() {
      Text(`${emoji} ${label}`)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.gender === gender ? '#FFFFFF' : ThemeProvider.textSecondary)
    }
    .width('30%')
    .height(38)
    .borderRadius(19)
    .backgroundColor(this.gender === gender ? '#6366F1' : (ThemeProvider.isDark ? '#1E293B' : '#F1F5F9'))
    .shadow(this.gender === gender ? SHADOW_BTN_GLOW
      : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
    .scale({ x: this.gender === gender ? 1.05 : 1, y: this.gender === gender ? 1.05 : 1 })
    .animation({ duration: 250, curve: curves.springCurve(0, 1, 200, 12) })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .onClick(() => { this.gender = gender })
  }

  private resolveAvatarEmoji(): string {
    const preset = UserModel.getAvatarPreset(this.selectedAvatar)
    return preset ? preset.emoji : '⬡'
  }

  private resolveAvatarColor(): string {
    const preset = UserModel.getAvatarPreset(this.selectedAvatar)
    return preset ? preset.colors[0] : '#6366F1'
  }

  private resolveAvatarGradient(): [string, number][] {
    const preset = UserModel.getAvatarPreset(this.selectedAvatar)
    return [[preset ? preset.colors[0] : '#6366F1', 0], [preset ? preset.colors[1] : '#EC4899', 1]]
  }

  private async pickCustomAvatar(): Promise<void> {
    try {
      const context = getContext(this)
      const phHelper = photoAccessHelper.getPhotoAccessHelper(context)
      const picker = new photoAccessHelper.PhotoViewPicker()
      const pickResult = await picker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      })
      if (pickResult.photoUris.length === 0) return

      const srcUri = pickResult.photoUris[0]
      const ts = Date.now()
      const fileName = `avatar_${ts}.jpg`
      const avatarDir = context.filesDir + '/' + STORAGE_KEY_AVATAR_DIR

      // 确保目录存在
      try {
        fileIo.mkdirSync(avatarDir, true)
      } catch (_) {
        // 目录已存在
      }

      const destPath = avatarDir + '/' + fileName

      // 复制文件到 app sandbox
      const srcFile = fileIo.openSync(srcUri, fileIo.OpenMode.READ_ONLY)
      const destFile = fileIo.openSync(destPath, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY)

      const bufSize = 4096
      const buf = new ArrayBuffer(bufSize)
      let readLen: number
      while ((readLen = fileIo.readSync(srcFile.fd, buf, { length: bufSize })) > 0) {
        if (readLen < bufSize) {
          fileIo.writeSync(destFile.fd, buf.slice(0, readLen))
        } else {
          fileIo.writeSync(destFile.fd, buf)
        }
      }
      fileIo.closeSync(srcFile)
      fileIo.closeSync(destFile)

      // 删除旧的自定义头像
      if (this.customAvatarPath) {
        try {
          fileIo.unlinkSync(this.customAvatarPath)
        } catch (_) {
          // 文件不存在
        }
      }

      this.customAvatarPath = destPath
      this.avatarType = 'custom'
    } catch (e) {
      // 选择取消或失败，保持当前状态
    }
  }

  private async handleSave(): Promise<void> {
    if (this.nickname.trim().length < 2) return
    this.user.nickname = this.nickname.trim()
    this.user.avatar = this.selectedAvatar
    this.user.avatarType = this.avatarType
    this.user.avatarPath = this.customAvatarPath
    this.user.gender = this.gender
    this.user.bio = this.bio.trim()
    await StorageService.updateUser(this.user)
    AppStorage.setOrCreate('mindforge_profile_json', JSON.stringify(this.user))
    router.back({ url: '' })
  }
}
