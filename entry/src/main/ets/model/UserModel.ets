import { AVATAR_PRESETS, AvatarPreset } from '../common/constants'

export interface UserProfile {
  id: string
  nickname: string
  avatar: string
  avatarType: string   // 'preset' | 'custom'
  avatarPath: string   // 自定义头像文件路径
  gender: string
  bio: string
  createdAt: number
  lastLoginAt: number
}

export class UserModel {
  static createProfile(nickname: string, avatar: string, gender: string, bio: string,
    avatarType: string = 'preset', avatarPath: string = ''): UserProfile {
    const ts = Date.now()
    return {
      id: `user_${ts}_${Math.floor(Math.random() * 10000)}`,
      nickname,
      avatar,
      avatarType,
      avatarPath,
      gender,
      bio,
      createdAt: ts,
      lastLoginAt: ts
    }
  }

  static getAvatarPreset(avatarId: string): AvatarPreset | undefined {
    for (const preset of AVATAR_PRESETS) {
      if (preset.id === avatarId) return preset
    }
    return undefined
  }

  static getGenderLabel(gender: string): string {
    switch (gender) {
      case 'male': return '♂'
      case 'female': return '♀'
      default: return '?'
    }
  }

  static getGenderText(gender: string): string {
    switch (gender) {
      case 'male': return '男'
      case 'female': return '女'
      default: return '保密'
    }
  }
}
