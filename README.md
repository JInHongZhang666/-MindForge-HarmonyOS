# MindForge - 三问学习

> 基于 HarmonyOS 的 AI 驱动智能学习应用

## 项目简介

MindForge（三问学习）是一款面向 HarmonyOS 平台的智能学习应用，采用"三问学习法"为核心理念，结合 AI 大模型能力，为用户提供个性化的学习体验。应用涵盖课程学习、知识测验、AI 对话、专注计时、学习报告、社区讨论等功能模块，帮助用户高效学习、科学复习。

## 技术栈

| 技术 | 说明 |
|------|------|
| **开发语言** | ArkTS (TypeScript 超集) |
| **UI 框架** | ArkUI 声明式 UI |
| **构建工具** | Hvigor |
| **目标平台** | HarmonyOS |
| **AI 服务** | DeepSeek API |
| **本地存储** | Preferences (用户首选项) |
| **包管理** | ohpm (OpenHarmony Package Manager) |

## 项目结构

```
MindForge/
├── AppScope/                  # 应用级配置与资源
│   ├── app.json5              # 应用基本信息（包名、版本、图标）
│   └── resources/             # 应用级资源（图标、字符串）
├── entry/                     # 主模块
│   ├── src/main/ets/
│   │   ├── entryability/      # 应用入口能力 (EntryAbility)
│   │   ├── pages/             # 页面组件
│   │   ├── components/        # 可复用 UI 组件
│   │   ├── service/           # 业务服务层
│   │   ├── model/             # 数据模型
│   │   └── common/            # 工具类与常量
│   ├── src/main/resources/    # 模块资源（颜色、字符串、媒体、配置）
│   ├── src/test/              # 单元测试
│   └── src/ohosTest/          # 集成测试
── hvigor/                    # Hvigor 构建配置
├── build-profile.json5        # 顶层构建配置
├── oh-package.json5           # 项目级依赖
└── hvigorfile.ts              # Hvigor 构建入口
```

## 功能模块

### 页面

| 页面 | 说明 |
|------|------|
| **Index** | 应用启动页，执行入场动画，根据引导/登录状态路由 |
| **MainPage** | 主导航页，底部 Tab 切换五大核心模块 |
| **DashboardPage** | 学习数据中心，聚合课程、报告、闪卡、时间追踪、健康度、AI 建议 |
| **LearningSpace** | 学习空间，三问学习法核心入口（第一问/第二问/第三问） |
| **QuizPage** | 在线测验，答题与知识评估 |
| **DiscussionPage** | 社区讨论区，支持辩论与观点交流 |
| **ProfilePage** | 个人中心，用户信息与学习数据概览 |
| **LoginPage** | 用户登录页 |
| **OnboardingPage** | 新手引导页 |
| **SettingsPage** | 应用设置页 |
| **ReviewPage** | 复习页，基于间隔重复算法的卡片复习 |
| **ReportPage** | 学习报告列表页 |
| **ReportDetailPage** | 学习报告详情页 |
| **AchievementsPage** | 成就系统页，展示学习里程碑 |
| **EditProfilePage** | 编辑个人资料页 |

### 服务层

| 服务 | 说明 |
|------|------|
| **AIService** | AI 核心服务，封装 DeepSeek API 调用，支持对话、自适应学习路径生成、内容生成 |
| **FocusTimerService** | 专注计时器服务，番茄钟功能 |
| **AudioFocusService** | 音频专注辅助服务 |
| **TimeTracker** | 学习时间追踪服务 |
| **StorageService** | 本地数据持久化服务 |
| **GamificationService** | 游戏化服务，成就与积分系统 |
| **SRScheduler** | 间隔重复调度器，科学复习排程 |
| **CrawlerService** | 内容爬取服务 |
| **DocumentParser** | 文档解析服务 |
| **DebateAgent** | AI 辩论代理服务 |
| **ReportGenerator** | 学习报告生成器 |
| **ReportService** | 报告数据服务 |
| **NotificationService** | 通知推送服务 |
| **HapticService** | 触觉反馈服务 |
| **VoiceInputService** | 语音输入服务 |

### 数据模型

| 模型 | 说明 |
|------|------|
| **CourseModel** | 课程数据模型 |
| **UserModel** | 用户资料模型 |
| **DashboardModel** | 仪表盘数据聚合模型 |
| **LearningPlan** | 学习计划与目标模型 |
| **FlashcardModel** | 闪卡数据模型 |
| **KnowledgePoint** | 知识点模型 |
| **KnowledgeHealth** | 知识健康度模型 |
| **SRSchedule** | 间隔重复排程模型 |
| **FocusSession** | 专注会话记录模型 |
| **AchievementModel** | 成就模型 |
| **EvaluationModel** | 评估报告模型 |
| **DiscussionModel** | 讨论数据模型 |
| **ChatRecord** | AI 对话记录模型 |
| **ThreeQModel** | 三问学习法数据模型 |
| **NoteModel** | 笔记模型 |
| **OnboardingState** | 引导状态模型 |

### UI 组件

| 组件 | 说明 |
|------|------|
| **CourseCard** | 课程卡片组件 |
| **GoalCard** | 学习目标卡片 |
| **QuizCard** | 测验卡片组件 |
| **FlashcardCard** | 闪卡组件 |
| **FocusTimer** | 专注计时器组件 |
| **FloatingTimer** | 悬浮计时器组件 |
| **FocusCompleteDialog** | 专注完成弹窗 |
| **AchievementBadge** | 成就徽章组件 |
| **HealthRing** | 知识健康度环形图 |
| **RadarChart** | 雷达图组件 |
| **TrendChart** | 趋势图组件 |
| **KnowledgeGraph** | 知识图谱组件 |
| **DailySummary** | 每日学习摘要组件 |
| **StatBadge** | 统计标签组件 |
| **DebateView** | 辩论视图组件 |
| **DisputePanel** | 争议面板组件 |
| **GradientButton** | 渐变按钮组件 |
| **IconButton** | 图标按钮组件 |
| **EmptyState** | 空状态提示组件 |
| **SkeletonLoader** | 骨架屏加载组件 |
| **OnboardingTip** | 引导提示组件 |
| **AppIcon** | 应用图标组件 |

## 核心特性

### 三问学习法
应用以"三问学习法"为核心教学理念，每个课程分为三个递进式问题，引导用户从基础理解到深度思考，逐步构建知识体系。

### AI 智能辅助
- 集成 DeepSeek 大语言模型，提供智能对话答疑
- 基于学习数据生成个性化学习建议
- AI 辩论代理，辅助深度思考

### 科学复习
- 间隔重复算法（SRS）自动安排复习计划
- 闪卡系统辅助记忆巩固
- 知识健康度可视化追踪

### 游戏化激励
- 成就系统与学习里程碑
- 积分与等级机制
- 学习 streak 连续打卡

### 专注计时
- 番茄钟专注模式
- 悬浮计时器，学习时随时查看
- 专注完成统计与报告

## 应用信息

| 项目 | 值 |
|------|-----|
| 应用名称 | MindForge 三问学习 |
| 包名 | com.example.mindforge |
| 版本 | 1.0.0 |
| 版本码 | 1000000 |

## 开发环境要求

- **DevEco Studio**：最新稳定版
- **HarmonyOS SDK**：API 12+
- **Node.js**：16+
- **ohpm**：随 DevEco Studio 自带

## 构建与运行

1. 使用 DevEco Studio 打开项目
2. 等待 ohpm 依赖自动安装完成
3. 配置 HarmonyOS 设备或模拟器
4. 点击 Run 运行项目

## 许可证

本项目仅供学习交流使用。
