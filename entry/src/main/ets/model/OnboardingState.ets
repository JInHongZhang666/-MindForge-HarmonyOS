export interface OnboardingState {
  welcomeDone: boolean
  q1Guided: boolean
  q2Guided: boolean
  q3Guided: boolean
  tipDismissed: Record<string, boolean>
  lastReviewReminderAt: number
}

export class OnboardingModel {
  static createDefault(): OnboardingState {
    const state: OnboardingState = {
      welcomeDone: false,
      q1Guided: false,
      q2Guided: false,
      q3Guided: false,
      tipDismissed: {},
      lastReviewReminderAt: 0
    }
    return state
  }

  static markQGuided(state: OnboardingState, qIndex: number): OnboardingState {
    const next: OnboardingState = {
      welcomeDone: state.welcomeDone,
      q1Guided: state.q1Guided,
      q2Guided: state.q2Guided,
      q3Guided: state.q3Guided,
      tipDismissed: state.tipDismissed,
      lastReviewReminderAt: state.lastReviewReminderAt
    }
    if (qIndex === 0) next.q1Guided = true
    else if (qIndex === 1) next.q2Guided = true
    else if (qIndex === 2) next.q3Guided = true
    return next
  }

  static dismissTip(state: OnboardingState, tipKey: string): OnboardingState {
    const nextDismissed: Record<string, boolean> = {}
    const keys = Object.keys(state.tipDismissed)
    for (let i = 0; i < keys.length; i++) {
      nextDismissed[keys[i]] = state.tipDismissed[keys[i]]
    }
    nextDismissed[tipKey] = true
    const next: OnboardingState = {
      welcomeDone: state.welcomeDone,
      q1Guided: state.q1Guided,
      q2Guided: state.q2Guided,
      q3Guided: state.q3Guided,
      tipDismissed: nextDismissed,
      lastReviewReminderAt: state.lastReviewReminderAt
    }
    return next
  }

  static markShown(state: OnboardingState, tipKey: string): OnboardingState {
    return OnboardingModel.dismissTip(state, tipKey)
  }

  static shouldShowTip(state: OnboardingState, tipKey: string): boolean {
    return !state.tipDismissed[tipKey]
  }
}
