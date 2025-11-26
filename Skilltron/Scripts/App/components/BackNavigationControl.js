
SkilltronUI.util.BackNavigationControl = React.createClass({
   proptypes: {
        canGoBack: React.PropTypes.func,
        onBack: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        iconCls: React.PropTypes.string,
        displayType: React.PropTypes.number,
        displayLabel: React.PropTypes.string,
        isNewIcon: React.PropTypes.bool,
        isDisabled: React.PropTypes.bool,
        onGoBackCallback: React.PropTypes.func,
    },

    getDefaultProps: function () {
        return {
            canGoBack: Utils.emptyFn,
            onGoBackCallback: Utils.emptyFn,
            onBack: null,
            ctrCls: '',
            iconCls: 'icon-next-resp',
            displayType: Skilltron.model.BackNavDisplayType.ICON,
            displayLabel: '',
            scrollPosition: {},
            isNewIcon: true,
            isDisabled: false,
        }
    },

    goBack: function (onBeforeBackNav, onAfterBackNav, toEnforceNavigate, callback = Utils.emptyFn) {
        var currentUrl = Skilltron.app.AppHelper.getCurrentHashPath();
        Skilltron.app.AppHelper.clearHistory(currentUrl);
        var isPrevHistoryEmpty = Skilltron.app.AppHelper.isPrevHistoryStateEmpty() || Skilltron.app.AppHelper.getLastPrevHistoryURL() === "";
        if (isPrevHistoryEmpty) {
            Skilltron.app.AppHelper.fire("corporateflow:goToHome", true);
        }
        else {
            if (typeof onBeforeBackNav === "function") {
                onBeforeBackNav();
            }
            this.navBackToPrevHistory(toEnforceNavigate);
            if (typeof onAfterBackNav === "function") {
                onAfterBackNav();
            }
        }
        if(callback) {
            callback();
        }
    },

    navBackToPrevHistory: function (toEnforceNavigate) {
        var prevHistoryUrl = Skilltron.app.AppHelper.getLastPrevHistoryURL();
        var isPrevHistURLAuthVerification = Skilltron.app.AppHelper.getLastPrevHistoryURL() && Skilltron.app.AppHelper.getLastPrevHistoryURL().includes("/auth");
        Skilltron.app.AppHelper.clearPrevHistory(prevHistoryUrl);
        if (isPrevHistURLAuthVerification) {
            Skilltron.app.AppHelper.fire("corporateflow:goToHome", true);
        }
        else {
            if (toEnforceNavigate){
                if(!prevHistoryUrl){
                    Skilltron.app.AppHelper.fire("corporateflow:goToHome", true);
                } else {
                    Skilltron.app.AppHelper.navigateToUrl(prevHistoryUrl, true, true);
                }
            } else {
                window.history.back();
            }
        }
    },

    checkFnCompletionThenGoBack: function () {
        var isBackNavEmptyFunction = !this.props.onBack;
        if (isBackNavEmptyFunction) {
            this.props.onGoBackCallback();
            this.goBack();
        }
        else {
            this.props.onBack();
        }
    },
    render: function () {
        var iconCls = this.props.iconCls;
        var isButtonDisplayType = this.props.displayType === Skilltron.model.BackNavDisplayType.BUTTON;
        var buttonCls = isButtonDisplayType ? this.props.ctrCls : "hierarchy-back-button back-btn {0}".format(this.props.ctrCls);
        var buttonLabel = isButtonDisplayType ? this.props.displayLabel : "";
        return (
        <AppButton buttonCls={buttonCls}
                           buttonIconCls={iconCls}
                           buttonLabel={buttonLabel}
                           isNewIcon={this.props.isNewIcon}
                           disabled={this.props.isDisabled}
                           clickHandler={this.checkFnCompletionThenGoBack} uniqueId={1756101456553} />);
    }

});
