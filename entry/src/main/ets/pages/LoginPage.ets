import { router } from '@kit.ArkUI'
import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { fileIo } from '@kit.CoreFileKit'
import { UserProfile, UserModel } from '../model/UserModel'
import { StorageService } from '../service/StorageService'
import { ThemeProvider } from '../common/ThemeProvider'
import {
  AVATAR_PRESETS, AvatarPreset,
  GRADIENT_DECOR_BRAND, GRADIENT_DECOR_DARK_BRAND,
  DECOR_ORB_SIZE_LG, DECOR_ORB_SIZE_MD,
  DURATION_NORMAL, CURVE_SPRING, STAGGER_DELAY,
  SHADOW_BTN_GLOW, RADIUS_XL, RADIUS_LG, RADIUS_MD, RADIUS_FULL,
  GLASS_BG_STRONG, GLASS_BG_SUBTLE, BACKDROP_BLUR_MD, GLASS_BORDER_STRONG,
  COLOR_TEXT_PRIMARY, COLOR_TEXT_SECONDARY, COLOR_TEXT_TERTIARY,
  STORAGE_KEY_AVATAR_DIR
} from '../common/constants'
import { AppIcon } from '../components/AppIcon'
import { ICON_SPARKLE } from '../common/Icons'

@Entry
@Component
struct LoginPage {
  @State selectedAvatar: string = ''
  @State avatarType: string = 'preset'   // 'preset' | 'custom'
  @State customAvatarPath: string = ''
  @State nickname: string = ''
  @State gender: string = 'secret'
  @State bio: string = ''
  @State avatarOpacity: number = 0
  @State formOpacity: number = 0
  @State btnOpacity: number = 0
  @State stepScale: number = 0.92

  aboutToAppear(): void {
    setTimeout(() => {
      animateTo({ duration: DURATION_NORMAL, curve: CURVE_SPRING }, () => { this.avatarOpacity = 1 })
    }, 100)
    setTimeout(() => {
      animateTo({ duration: DURATION_NORMAL, curve: CURVE_SPRING }, () => { this.formOpacity = 1 })
    }, STAGGER_DELAY * 2)
    setTimeout(() => {
      animateTo({ duration: DURATION_NORMAL, curve: CURVE_SPRING }, () => { this.btnOpacity = 1 })
    }, STAGGER_DELAY * 4)
  }

  build() {
    Stack() {
      // 装饰光晕球
      Column()
        .width(DECOR_ORB_SIZE_LG)
        .height(DECOR_ORB_SIZE_LG)
        .borderRadius(DECOR_ORB_SIZE_LG / 2)
        .linearGradient({
          angle: 135,
          colors: ThemeProvider.isDark
            ? [[GRADIENT_DECOR_DARK_BRAND[0], 0], [GRADIENT_DECOR_DARK_BRAND[1], 1]]
            : [[GRADIENT_DECOR_BRAND[0], 0], [GRADIENT_DECOR_BRAND[1], 1]]
        })
        .opacity(0.12)
        .blur(35)
        .position({ x: '-15%', y: '-8%' })

      Column()
        .width(DECOR_ORB_SIZE_MD)
        .height(DECOR_ORB_SIZE_MD)
        .borderRadius(DECOR_ORB_SIZE_MD / 2)
        .linearGradient({
          angle: 225,
          colors: ThemeProvider.isDark
            ? [['#312E81', 0], ['#1E1B4B', 1]]
            : [['#8B5CF6', 0], ['#6366F1', 1]]
        })
        .opacity(0.08)
        .blur(25)
        .position({ x: '70%', y: '55%' })

      Scroll() {
        Column() {
          // ── 头像预览区 ──
          Column() {
            Stack() {
              if (this.avatarType === 'custom' && this.customAvatarPath) {
                Column()
                  .width(96).height(96)
                  .borderRadius(48)
                  .linearGradient({
                    angle: 135,
                    colors: [['#6366F1', 0], ['#EC4899', 1]]
                  })
                  .opacity(0.15)
                  .blur(16)

                Image(this.customAvatarPath)
                  .width(88)
                  .height(88)
                  .borderRadius(44)
                  .objectFit(ImageFit.Cover)
              } else if (this.selectedAvatar) {
                Column()
                  .width(96).height(96)
                  .borderRadius(48)
                  .linearGradient({
                    angle: 135,
                    colors: this.resolveAvatarGradient()
                  })
                  .opacity(0.15)
                  .blur(16)

                AppIcon({
                  name: this.resolveAvatarEmoji(),
                  iconSize: 56,
                  color: this.resolveAvatarColor(),
                  withBackground: true,
                  bgVariant: 'glass',
                  bgSize: 80,
                  withGlow: true
                })
              } else {
                Text('⬡')
                  .fontSize(48)
                  .fontColor(ThemeProvider.isDark ? '#6366F1' : '#818CF8')
                  .opacity(0.6)
              }
            }
            .alignContent(Alignment.Center)
            .margin({ bottom: 10 })

            Text('设置你的身份')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(ThemeProvider.textPrimary)

            if (this.avatarType === 'custom') {
              Text('已选择自定义头像')
                .fontSize(11)
                .fontColor(ThemeProvider.textTertiary)
                .margin({ top: 4 })
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
          .opacity(this.avatarOpacity)
          .margin({ top: 40, bottom: 20 })

          // ── 头像选择区 ──
          Column() {
            Row() {
              Text('选择头像')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(ThemeProvider.textTertiary)
                .layoutWeight(1)

              Button() {
                Text('从相册选择')
                  .fontSize(11)
                  .fontWeight(FontWeight.Medium)
              }
              .height(32)
              .fontColor(ThemeProvider.brand)
              .backgroundColor(ThemeProvider.brandLight)
              .borderRadius(RADIUS_MD)
              .padding({ left: 12, right: 12 })
              .onClick(() => { this.pickCustomAvatar() })
            }
            .width('100%')
            .margin({ bottom: 12 })

            Grid() {
              ForEach(AVATAR_PRESETS, (preset: AvatarPreset) => {
                GridItem() {
                  Stack() {
                    Column()
                      .width(56).height(56)
                      .borderRadius(28)
                      .linearGradient({
                        angle: 135,
                        colors: [[preset.colors[0], 0], [preset.colors[1], 1]]
                      })
                      .shadow(this.selectedAvatar === preset.id && this.avatarType === 'preset'
                        ? { radius: 16, color: preset.colors[0] + '60', offsetX: 0, offsetY: 6 }
                        : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })

                    Text(preset.emoji)
                      .fontSize(28)
                  }
                  .alignContent(Alignment.Center)
                  .scale(this.selectedAvatar === preset.id && this.avatarType === 'preset'
                    ? { x: 1.12, y: 1.12 } : { x: 1, y: 1 })
                  .animation({ duration: 200, curve: CURVE_SPRING })
                  .border({
                    width: this.selectedAvatar === preset.id && this.avatarType === 'preset' ? 2.5 : 0,
                    color: this.selectedAvatar === preset.id && this.avatarType === 'preset'
                      ? preset.colors[0] : 'transparent'
                  })
                  .borderRadius(30)
                }
                .onClick(() => {
                  this.selectedAvatar = preset.id
                  this.avatarType = 'preset'
                })
              })
            }
            .columnsTemplate('1fr 1fr 1fr')
            .rowsGap(12)
            .columnsGap(12)
            .width('100%')
          }
          .width('100%')
          .padding(18)
          .backgroundColor(ThemeProvider.cardPremiumBg)
          .borderRadius(RADIUS_XL)
          .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
          .opacity(this.formOpacity)
          .margin({ left: 16, right: 16, bottom: 14 })

          // ── 昵称输入 ──
          Column() {
            Text('昵称')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(ThemeProvider.textTertiary)
              .margin({ bottom: 8 })
              .alignSelf(ItemAlign.Start)

            TextInput({ text: this.nickname, placeholder: '请输入昵称（2-12字）' })
              .fontSize(15)
              .fontColor(ThemeProvider.textPrimary)
              .placeholderColor(ThemeProvider.textTertiary)
              .backgroundColor(ThemeProvider.isDark ? '#1E293B' : '#F8FAFC')
              .borderRadius(RADIUS_MD)
              .height(48)
              .padding({ left: 14, right: 14 })
              .maxLength(12)
              .onChange((value: string) => { this.nickname = value })
          }
          .width('100%')
          .padding(18)
          .backgroundColor(ThemeProvider.cardPremiumBg)
          .borderRadius(RADIUS_XL)
          .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
          .opacity(this.formOpacity)
          .margin({ left: 16, right: 16, bottom: 14 })

          // ── 性别选择 ──
          Column() {
            Text('性别')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(ThemeProvider.textTertiary)
              .margin({ bottom: 8 })
              .alignSelf(ItemAlign.Start)

            Row() {
              this.GenderPill('male', '♂', '男')
              this.GenderPill('female', '♀', '女')
              this.GenderPill('secret', '?', '保密')
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceBetween)
          }
          .width('100%')
          .padding(18)
          .backgroundColor(ThemeProvider.cardPremiumBg)
          .borderRadius(RADIUS_XL)
          .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
          .opacity(this.formOpacity)
          .margin({ left: 16, right: 16, bottom: 14 })

          // ── 个性签名 ──
          Column() {
            Text('个性签名（选填）')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(ThemeProvider.textTertiary)
              .margin({ bottom: 8 })
              .alignSelf(ItemAlign.Start)

            TextInput({ text: this.bio, placeholder: '写一句个性签名...' })
              .fontSize(14)
              .fontColor(ThemeProvider.textPrimary)
              .placeholderColor(ThemeProvider.textTertiary)
              .backgroundColor(ThemeProvider.isDark ? '#1E293B' : '#F8FAFC')
              .borderRadius(RADIUS_MD)
              .height(48)
              .padding({ left: 14, right: 14 })
              .maxLength(30)
              .onChange((value: string) => { this.bio = value })
          }
          .width('100%')
          .padding(18)
          .backgroundColor(ThemeProvider.cardPremiumBg)
          .borderRadius(RADIUS_XL)
          .border({ width: 0.5, color: ThemeProvider.glassBorderStrong })
          .opacity(this.formOpacity)
          .margin({ left: 16, right: 16, bottom: 24 })

          // ── 确认按钮 ──
          Button() {
            Row() {
              Text(ICON_SPARKLE)
                .fontSize(16)
                .margin({ right: 8 })
              Text('开始学习')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
            }
          }
          .width('88%')
          .height(50)
          .linearGradient({
            angle: 135,
            colors: [['#6366F1', 0], ['#8B5CF6', 1]]
          })
          .borderRadius(25)
          .shadow(SHADOW_BTN_GLOW)
          .enabled(this.nickname.trim().length >= 2)
          .opacity(this.btnOpacity > 0 ? (this.nickname.trim().length >= 2 ? 1 : 0.45) : 0)
          .margin({ bottom: 40 })
          .onClick(() => {
            this.handleConfirm()
          })
        }
        .padding({ top: 10 })
      }
      .scrollBar(BarState.Off)
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(ThemeProvider.bg)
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
    .height(40)
    .borderRadius(20)
    .backgroundColor(this.gender === gender
      ? '#6366F1'
      : (ThemeProvider.isDark ? '#1E293B' : '#F1F5F9'))
    .shadow(this.gender === gender ? SHADOW_BTN_GLOW
      : { radius: 0, color: '#00000000', offsetX: 0, offsetY: 0 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .onClick(() => { this.gender = gender })
  }

  private resolveAvatarEmoji(): string {
    const preset = UserModel.getAvatarPreset(this.selectedAvatar)
    return preset ? preset.emoji : ''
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

      try {
        fileIo.mkdirSync(avatarDir, true)
      } catch (_) {
        // 目录已存在
      }

      const destPath = avatarDir + '/' + fileName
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

      if (this.customAvatarPath) {
        try {
          fileIo.unlinkSync(this.customAvatarPath)
        } catch (_) {
          // 文件不存在
        }
      }

      this.customAvatarPath = destPath
      this.avatarType = 'custom'
    } catch (_) {
      // 选择取消或失败
    }
  }

  private async handleConfirm(): Promise<void> {
    if (this.nickname.trim().length < 2) return
    if (!this.selectedAvatar) {
      this.selectedAvatar = 'magic'
    }
    const user: UserProfile = UserModel.createProfile(
      this.nickname.trim(),
      this.selectedAvatar,
      this.gender,
      this.bio.trim(),
      this.avatarType,
      this.customAvatarPath
    )
    await StorageService.saveUser(user)
    AppStorage.setOrCreate('mindforge_profile_json', JSON.stringify(user))
    router.replaceUrl({ url: 'pages/MainPage' })
  }
}
