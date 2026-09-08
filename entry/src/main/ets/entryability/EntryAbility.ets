import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { window } from '@kit.ArkUI'
import { StorageService } from '../service/StorageService'
import { TimeTracker } from '../service/TimeTracker'
import { FocusTimerService } from '../service/FocusTimerService'
import { AIService } from '../service/AIService'
import { ThemeProvider } from '../common/ThemeProvider'

const DOMAIN = 0x0000

export default class EntryAbility extends UIAbility {
  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): Promise<void> {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET)
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err))
    }
    await StorageService.init(this.context)
    await TimeTracker.init(this.context)
    await FocusTimerService.init(this.context)

    // Load saved settings
    try {
      const apiKey = await StorageService.loadApiKey()
      if (apiKey) {
        AIService.setApiKey(apiKey)
      }
      const endpoint = await StorageService.getPreference('api_endpoint', 'https://api.deepseek.com/v1/chat/completions')
      AIService.setEndpoint(endpoint)
      const model = await StorageService.getPreference('api_model', 'deepseek-V4-Pro')
      AIService.setModel(model)
      const darkMode = await StorageService.getPreference('dark_mode', '0')
      ThemeProvider.setDark(darkMode === '1')
    } catch (_) {
      hilog.warn(DOMAIN, 'testTag', 'Failed to load app settings')
    }

    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate')
  }

  onDestroy(): void {
    TimeTracker.endSession()
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy')
  }

  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    const onboardingDone = await StorageService.getPreference('onboarding_done', '0')
    const startPage = onboardingDone === '1' ? 'pages/Index' : 'pages/OnboardingPage'

    windowStage.loadContent(startPage, (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
    FocusTimerService.onForeground()
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
    FocusTimerService.onBackground()
  }
}