Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

import React from 'react';
import { connect } from "react-redux";
import Banner, { BANNER_TYPE } from '../Banner';
import withImpersonatedUserTimer from '../hoc/withImpersonatedUserTimer';
import { destroyCurrentSessionStore } from '../../redux/reducers/rootActions';

class ImpersonatedUserTimer extends React.Component {
    constructor(props) {
        super(props);
        this.state = {
            threshold: 10 * 1000 //in milliseconds
        };
    }

    renderTimer = ({ remainingDuration }) => {
        let timerCls = !!remainingDuration && remainingDuration <= this.state.threshold ? 'color-red' : 'color-green'
        timerCls = `${timerCls} ${this.props.canShowTimer ? 'visible' : 'hidden'}`
        return (
            <div className={`learner-impersonate-timer ${timerCls}`}>
                <img src='Images/stop-watch.svg' alt='stop-watch' />
                <span className='vertical-line'></span>
                <span className='timer'>{Date.formatToTimeString(remainingDuration)}</span>
            </div>
        );
    }

    renderBanner = () => {
        return <Banner
            ctrCls={'learner-impersonate-banner'}
            toShowInfoIcon={false}
            type={BANNER_TYPE.ALERT}
            bannerMsg={`${S.getLocaleText("topBar.impersonateBannerMsg")} ${Math.floor(this.props.remainingDuration / 1000)} ${S.getLocaleText("topBar.impersonateCoachBar.seconds")}`}
        />
    }

    handleLogout = () => {
        Skilltron.app.NativeAppHelper.signalUserLogoutToNativePlatform();
        Skilltron.app.AppHelper.hideUserAlert();
        sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LAST_LOGIN_TIME);
        Skilltron.app.AppHelper.showLoadingMask({ text: S.getLocaleText("impersonate.timerExpiredMsg") });
        this.props.destroyCurrentSessionStore();
        Skilltron.app.AppHelper.fire("appflow:performLogout");
        Skilltron.app.AppHelper.checkAndForceLogoutUser() 
    }

    render() {
        const isTimerDurationAvailable = !!this.props.impersonatedTimerValue
        const canShowBanner = isTimerDurationAvailable && this.props.remainingDuration && this.props.remainingDuration <= this.state.threshold
        return (
            <div className='impersonated-user'>
                {isTimerDurationAvailable && <SkilltronUI.util.CountDownTimer ref="countDownTimer"
                    countDownDuration={this.props.impersonatedTimerValue}
                    renderer={this.renderTimer}
                    onCountDownComplete={this.handleLogout}
                />}
                {canShowBanner ? this.renderBanner() : null}
            </div>
        )
    }
}

const mapStateToProps = (state) => {
    const { impersonatedTimerValue, canShowTimer } = state.impersonatedUserReducer;
    return { impersonatedTimerValue, canShowTimer }
}

const mapDispatchToProps = (dispatch, componentProps) => ({
    destroyCurrentSessionStore: () => dispatch(destroyCurrentSessionStore())
})

export default connect(mapStateToProps, mapDispatchToProps)(withImpersonatedUserTimer(ImpersonatedUserTimer));

