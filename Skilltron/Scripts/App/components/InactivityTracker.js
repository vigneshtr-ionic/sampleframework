import React from "react";
import debounce from "lodash/debounce";
import AlertDialog from "./disprz-components/AlertDialog";
const COUNTDOWN_VALUE_SEC = 30;
const DEFAULT_TIMEOUT_MS = 10 * 60 *  1000;     // 10 minutes (min/sec/ms)
const VIDEO_PLAYING_TIMEOUT_MS = 20 * 60 *  1000; // 20 minutes (min/sec/ms)

class InactivityTracker extends React.Component {
  constructor(props) {
    super(props);
    const isExemptedUser = props.currContext !== Skilltron.app.AppHelper.UserContexts.LEARNER;
    this.state = {
      lastActivityTime: Date.now(),
      canShowInactivityPopup: false,
      countdown: COUNTDOWN_VALUE_SEC,
      isLearningScreen: false   ,
      isExemptedUser,
      isYouTubeVideoPlaying: false,
      isPodcastPlaying: false
    };
    this.activityEvents = ["mousemove", "keydown", "scroll", "click"];
    this.activityElements = [

      "[data-dz-unique-id='external-page-1750050707995-otj-external-page-1750058001235']", // otj      
      "[data-dz-unique-id='learner-assignment-question-response-1749727071258']",   // subjective Assessment
      "[data-dz-unique-id='participant-quiz-question-response-1749728919637']",      // Quiz
      "[data-dz-unique-id='skill-wiget-info-main-view-1698579769944-tabs']" ,        //Adaptive Assessment
      "[data-dz-unique-id='external-page-1750050707995-feedback-external-page-1750054257076']",   // Feedback
      // below all the activities are done for temporary purpose only.
      ".quizFullScreen",  // Quiz 2.0
    ];

    this.warningTimer = null;
    this.countdownInterval = null;
    this.countdownEndTime = null;
    this.screenObserver = null;

    this.resetTimerHandler = this.resetTimer.bind(this);
    this.stayLoggedInHandler = this.stayLoggedIn.bind(this);
    this.handleVisibilityChange = this.handleVisibilityChange.bind(this);
    this.checkLearningActivityScreen = this.checkLearningActivityScreen.bind(this);
    this.handleYouTubePlay = this.handleYouTubePlay.bind(this);
    this.handleYouTubePause = this.handleYouTubePause.bind(this);
    this.handlePodcastPlay = this.handlePodcastPlay.bind(this);
    this.handlePodcastPause = this.handlePodcastPause.bind(this);


    this.debouncedHandlers = {};
    this.debouncedCheckLearningScreen = debounce(this.checkLearningActivityScreen, 350);
  }

  componentDidMount() {
    if (this.state.isExemptedUser) {
      return;
    }
    this.addActivityListeners();
    this.checkLearningActivityScreen();
    this.observeDOMChanges();
    this.startInactivityTimer();
    document.addEventListener("visibilitychange", this.handleVisibilityChange);
    this.addYouTubeListeners();
    this.addPodcastListeners();
  }

  componentWillUnmount() {
    this.removeActivityListeners();
    document.removeEventListener("visibilitychange", this.handleVisibilityChange);
    this.removeYouTubeListeners();
    this.removePodcastListeners();
    if (this.screenObserver) {
      this.screenObserver.disconnect();
    }
    this.clearAllTimers()
    Object.values(this.debouncedHandlers).forEach(handler => {
      if (handler?.cancel) handler.cancel();
    });

    if (this.debouncedCheckLearningScreen?.cancel) {
      this.debouncedCheckLearningScreen.cancel();
    }
  }
  clearAllTimers() {
    clearTimeout(this.warningTimer)
    clearInterval(this.countdownInterval)
    this.warningTimer = null
    this.countdownInterval = null
  }

  addYouTubeListeners() {
    Skilltron.app.AppHelper.bind("youtube:videoPlaying", this.handleYouTubePlay);
    Skilltron.app.AppHelper.bind("youtube:videoPaused", this.handleYouTubePause);
  }

  removeYouTubeListeners() {
    Skilltron.app.AppHelper.unbind("youtube:videoPlaying", this.handleYouTubePlay);
    Skilltron.app.AppHelper.unbind("youtube:videoPaused", this.handleYouTubePause);
  }

  handleYouTubePlay() {
    this.setState({ isYouTubeVideoPlaying: true }, () => {
      this.resetTimer();
    });
  }

  handleYouTubePause() {
    this.setState({ isYouTubeVideoPlaying: false }, () => {
      this.resetTimer();
    });
  }

  addPodcastListeners() {
    Skilltron.app.AppHelper.bind("podcast:podcastPlaying", this.handlePodcastPlay);
    Skilltron.app.AppHelper.bind("podcast:podcastPaused", this.handlePodcastPause);
  }

  removePodcastListeners() {
    Skilltron.app.AppHelper.unbind("podcast:podcastPlaying", this.handlePodcastPlay);
    Skilltron.app.AppHelper.unbind("podcast:podcastPaused", this.handlePodcastPause);
  }

  handlePodcastPlay() {
    this.setState({ isPodcastPlaying: true }, () => {
      this.resetTimer();
    });
  }

  handlePodcastPause() {
    this.setState({ isPodcastPlaying: false }, () => {
      this.resetTimer();
    });
  }

  observeDOMChanges() {
    this.screenObserver = new MutationObserver(this.debouncedCheckLearningScreen);
    this.screenObserver.observe(document.body, { childList: true, subtree: true });
  }

  checkLearningActivityScreen() {
    const isLearningScreen = this.activityElements.some((selector) =>
      document.querySelector(selector)
    );
    if (isLearningScreen !== this.state.isLearningScreen) {
      this.setState({ isLearningScreen }, () => {
        if (isLearningScreen) {
          this.clearAllTimers()
        } else {
          this.resetTimer();
        }
      });
    }
  }

  isVideoPlaying() {
    const nativeVideo = document.querySelector("video");
    const isNativeVideoPlaying = nativeVideo && !nativeVideo.paused && !nativeVideo.ended;
    return this.state.isYouTubeVideoPlaying || isNativeVideoPlaying;
  }

  getTimeoutByActivityType() {
    const isScrom = document.querySelector(".document-activity-viewer.interactive-type.isScrom");
    return (this.isVideoPlaying() || this.state.isPodcastPlaying || isScrom) ? VIDEO_PLAYING_TIMEOUT_MS : DEFAULT_TIMEOUT_MS;
  }

  addActivityListeners() {
    this.activityEvents.forEach((event) => {
      if (event === "mousemove") {
        this.debouncedHandlers[event] = this.resetTimerHandler; // no debounce
      } else {
        this.debouncedHandlers[event] = debounce(this.resetTimerHandler, 1000);
      }
      window.addEventListener(event, this.debouncedHandlers[event]);
    });
  }

  removeActivityListeners() {
    this.activityEvents.forEach((event) => {
      if (this.debouncedHandlers[event]) {
        window.removeEventListener(event, this.debouncedHandlers[event]);
        delete this.debouncedHandlers[event];
      }
    });
  }

  resetTimer() {
    if (this.state.canShowInactivityPopup) return;
    this.clearAllTimers()
    this.countdownEndTime = null
    Skilltron.app.AppHelper.storeIsLogoutTimeReachedToLocal(false);

    this.setState({ lastActivityTime: Date.now(), countdown: COUNTDOWN_VALUE_SEC }, () => {
      this.startInactivityTimer();
    });
  }

  startInactivityTimer() {
    if (this.state.isLearningScreen || this.state.isExemptedUser)
      return;
    const timeout = this.getTimeoutByActivityType();
    this.warningTimer = setTimeout(() => {
      if (document.fullscreenElement) {
        document.exitFullscreen().catch(() => {});
      }
      this.setState({ canShowInactivityPopup: true }, () => {
        this.removeActivityListeners();
        this.startCountdown();
      });
    }, timeout);
  }

  startCountdown() {
    clearInterval(this.countdownInterval)
    if (!this.countdownEndTime) {
      this.countdownEndTime = Date.now() + COUNTDOWN_VALUE_SEC * 1000
    }
    Skilltron.app.AppHelper.storeIsLogoutTimeReachedToLocal(true);
    this.countdownInterval = setInterval(() => {
      const now = Date.now()
      const remainingTime = Math.max(0, Math.ceil((this.countdownEndTime - now) / 1000))
      this.setState({ countdown: remainingTime })

      if (remainingTime <= 0) {
        clearInterval(this.countdownInterval);
        const isLogoutTimeReached = Skilltron.app.AppHelper.getIsLogoutTimeReachedFromLocal();
        if (isLogoutTimeReached) {
          this.logoutUser();
        } else {
          this.stayLoggedIn();
        }
        Skilltron.app.AppHelper.removeIsLogoutTimeReachedFromLocal()

        return
      }
      const isLogoutTimeReached = Skilltron.app.AppHelper.getIsLogoutTimeReachedFromLocal()
      if (!isLogoutTimeReached) {
        clearInterval(this.countdownInterval)
        this.setState({ countdown: COUNTDOWN_VALUE_SEC })
        return
      }
    }, 1000);
  }

  logoutUser() {
    this.setState({ canShowInactivityPopup: false });
    this.clearAllTimers()
    this.countdownEndTime = null
    Skilltron.app.NativeAppHelper.signalUserLogoutToNativePlatform();
    Skilltron.app.AppHelper.showLoadingMask({
      text: S.getLocaleText("customizedNotification.errorOccurredText")
    });
    Skilltron.app.AppHelper.fire("appflow:performLogout");
    Skilltron.app.AppHelper.storeCurrentUserLogoutDetails(this.props.userName);
  }

  stayLoggedIn() {
    this.clearAllTimers();
    this.countdownEndTime = null
    Skilltron.app.AppHelper.storeIsLogoutTimeReachedToLocal(false);
    this.setState(
      { canShowInactivityPopup: false, lastActivityTime: Date.now(), countdown: COUNTDOWN_VALUE_SEC },
      () => {
        this.addActivityListeners();
        this.startInactivityTimer();
      }
    );
  }

  handleVisibilityChange() {
    if (this.state.isExemptedUser) return;
    if (this.state.isLearningScreen) {
      this.resetTimer();
      return;
    }

    if (!document.hidden) {
      const now = Date.now()
      const timeSinceLastActivity = now - this.state.lastActivityTime
      const totalTimeout = this.getTimeoutByActivityType() + COUNTDOWN_VALUE_SEC * 1000

      if (timeSinceLastActivity > totalTimeout) {
        this.logoutUser()
      } else if (timeSinceLastActivity > this.getTimeoutByActivityType()) {
        if (!this.state.canShowInactivityPopup) {
          const timeIntoCountdown = timeSinceLastActivity - this.getTimeoutByActivityType()
          const remainingCountdown = Math.max(1, COUNTDOWN_VALUE_SEC - Math.floor(timeIntoCountdown / 1000))

          this.countdownEndTime = now + remainingCountdown * 1000
          this.setState({canShowInactivityPopup: true,countdown: remainingCountdown}, () => {
            this.removeActivityListeners();
            this.startCountdown();
          });
        }
      } else {
        this.resetTimer()
      }
    } else {
      if (!this.state.canShowInactivityPopup) {
        clearTimeout(this.warningTimer)
        this.warningTimer = setTimeout(() => {
          if (document.hidden && !this.state.isLearningScreen) {
            this.setState({ canShowInactivityPopup: true }, () => {
              this.removeActivityListeners()
              this.startCountdown()
            })
          }
        }, this.getTimeoutByActivityType())
      }
    }
  }

  render() {
    const LocalizedOverlay = Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util").LocalizedOverlay;
    let inactivityMessage = S.getLocaleText("inactivityTracker.inactivityWarning");
    inactivityMessage = inactivityMessage.replace("{{countdown}}", this.state.countdown);

    return (
      <div className="inactivity-tracker">
        {this.state.canShowInactivityPopup && !this.state.isLearningScreen && !this.state.isExemptedUser && (
          <LocalizedOverlay ctrCls={"full-app-overlay"}>
            <div data-dz-unique-id="session-timeout-popup-1750336827039">
              <AlertDialog
                isVisible={true}
                title={S.getLocaleText("inactivityTracker.sessionTimeoutWarning")}
                content={<div style={{ textAlign: "left" }}>
                  {inactivityMessage}
                </div>
                }
                isDismissible={false}
                onPositive={this.stayLoggedInHandler}
                positiveText={S.getLocaleText("inactivityTracker.keepLoggedIn")}
                type="warning"
                uniqueId={1712025600000}
              />
            </div>
          </LocalizedOverlay>
        )}
      </div>
    );
  }
}

export default InactivityTracker;
