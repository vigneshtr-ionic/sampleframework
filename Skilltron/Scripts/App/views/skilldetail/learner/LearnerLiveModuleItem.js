Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.LearnerLiveModuleItem = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        learnerModuleData: React.PropTypes.object.isRequired,
        liveClassConfig: React.PropTypes.object,
        selectable: React.PropTypes.bool,
        isModerator: React.PropTypes.bool
    },

    getInitialState: function () {
        return {
            isLiveClassStarting: false,
            hasPresenterStarted: false,
            showPresenterButtons: false,
            hasJoined: false,
            isJoining: false,
            showRestrictedAccessMessage: false,
            showJoinNotSupportedMessage: false,
            scheduledDate: null,
            sessionDuration: "",
            sessionPresenterId: "",
            sessionPresenterUserName: "",
            sessionPresenterName: "",
            learnerCount: 0
        };
    },

    // Implemented to parse and use metaInformation inside moduleData
    componentWillMount: function () {
        if (this.props.learnerModuleData.metaInformation && this.props.learnerModuleData.metaInformation.length > 0) {
            var meta = JSON.parse(this.props.learnerModuleData.metaInformation);
            this.setState({
                scheduledDate: meta.scheduledDate,
                sessionDuration: meta.sessionDuration,
                learnerCount: meta.learnerCount || 0,
                sessionPresenterId: meta.sessionPresenterId,
                sessionPresenterUserName: meta.sessionPresenterUserName,
                sessionPresenterName: meta.sessionPresenterName
            });
        }
    },

    render: function () {
        var presenterInfo =
            <div className="module-author text-uppercase text-center">
                {"{0}{1}".format(this.state.sessionPresenterName,
                    this.state.sessionPresenterId === this.props.user.userId ? S.getLocaleText("skillDetailedView.listing.me") : "")}
            </div>;

        var classInProgressMessage = "";
        if (this.props.learnerModuleData.isLiveNow && (this.state.hasJoined || this.state.hasPresenterStarted)) {
            classInProgressMessage = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div>
                        <div className="module-prereqs-message-text">
                            {S.getLocaleText("skillDetailedView.listing.liveModuleCurrentlyInProgress")}
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        var restrictedAccessMessage = "", extraCls = "", onModuleSelection = this.props.selectable ? this.getClickAction() : Utils.emptyFn;
        if (this.state.showRestrictedAccessMessage) {
            onModuleSelection = Utils.emptyFn;
            extraCls = "not-clickable";
            restrictedAccessMessage = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div>
                        <div className="module-prereqs-message-text">
                            {S.getLocaleText("skillDetailedView.listing.replayNotAccessibleMessage")}
                        </div>
                        <AppButton buttonIconCls="icon-close-delete"
                                   buttonLabel={S.getLocaleText("common.dismissButton")}
                                   clickHandler={this.dismissRestrictedAccessMessage}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        } else if (this.state.showJoinNotSupportedMessage) {
            onModuleSelection = Utils.emptyFn;
            extraCls = "not-clickable";
            restrictedAccessMessage = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div>
                        <div className="module-prereqs-message-text">
                            {S.getLocaleText("skillDetailedView.listing.liveModuleJoinNotSupported")}
                        </div>
                        <AppButton buttonIconCls="icon-close-delete" buttonLabel="Dismiss"
                                   clickHandler={this.dismissJoinNotSupportedMessage}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        } else if (this.state.showPresenterButtons === true) {
            extraCls = "not-clickable";
        }

        extraCls += !this.props.selectable ? "not-clickable" : "";
        return (
            <li className={"list-item module-card-item live " + extraCls} onClick={onModuleSelection}>
                <div className="module-type-info text-center">
                    <AppIcon ctrCls="module-type-icon" iconCls="icon-live-interaction"/>
                    <div className="module-type-label text-uppercase">
                        {S.getLocaleText("skillDetailedView.moduletypes.live")}
                    </div>
                </div>
                <div className="module-info">
                    <div className="module-name text-center" title={this.props.learnerModuleData.name}>{this.props.learnerModuleData.name}</div>
                    <div className="module-type-label-inside-info">
                        {S.getLocaleText("skillDetailedView.moduletypes.live")}
                        <div className="text-capitalize" >
                          {S.getLocaleText("skillDetailedView.listing.skillNameLabel").format(this.props.learnerModuleData.skillName)}
                        </div>
                    </div>
                    {presenterInfo}
                    <div
                        className="skill-name text-uppercase text-center">{this.props.learnerModuleData.skillName}</div>
                    <div className="module-description" title={this.props.learnerModuleData.description}>{this.props.learnerModuleData.description}</div>
                    {this.getSessionScheduleInfo()}
                    {this.getSessionDurationInfo()}
                    {/*{this.getInviteesInfo()}*/}
                </div>
                {this.checkAndDisplayLiveModulePresenterButtons()}
                {classInProgressMessage}
                {restrictedAccessMessage}
            </li>);
    },

    showModuleStatistic: function (iconCls, content) {
        return (
            <div className="module-stats-item">
                <AppIcon ctrCls="item-icon" iconCls={iconCls}/>
                <div className="item-content">{content}</div>
            </div>
        );
    },

    /*getInviteesInfo: function () {
        var inviteesInfo = "", text, inviteeCount = this.state.learnerCount;
        if (this.props.learnerModuleData.isDraft()) {
            text = inviteeCount === 0 ? S.getLocaleText("skillDetailedView.liveModuleItem.noInviteesLabel"):
                "{0} {1}".format(inviteeCount, inviteeCount === 1 ? S.getLocaleText("common.invitee") : S.getLocaleText("common.invitees"));
            inviteesInfo = this.showModuleStatistic("icon-peers", text);
        } else {
            var attendeesCount = this.props.learnerModuleData.attendeesCount;
            if(attendeesCount > 0) {
                text = "{0} / {1} {2} attended".format(attendeesCount, inviteeCount, inviteeCount === 1 ? S.getLocaleText("common.invitee") : S.getLocaleText("common.invitees"));
                inviteesInfo = this.showModuleStatistic("icon-peers", text);
            }
        }
        return inviteesInfo;
    },*/

    getSessionDurationInfo: function () {
        var duration, text, sessionDurationDisplay = "";

        if (this.props.learnerModuleData.isDraft() || this.props.learnerModuleData.isLiveNow) {
            duration = this.state.sessionDuration || 60;
            text = "{0} {1}".format(duration,
                duration === 1 ? S.getLocaleText("common.minute") : S.getLocaleText("common.minutes"));
            sessionDurationDisplay = this.showModuleStatistic("icon-timer", text);
        } else {
            if (this.props.learnerModuleData.liveModuleAttendanceStatus == null) {
                sessionDurationDisplay = ( // Show spinner until this info becomes available
                    <div className="module-stats-item">
                        <div className="item-icon loading-spinner"></div>
                        <div className="item-content">
                            {S.getLocaleText("skillDetailedView.listing.fetchingDuration")}
                        </div>
                    </div>);
            } else {
                duration = this.props.learnerModuleData.actualSessionDuration || this.state.sessionDuration || 60;
                text = "{0} {1}".format(duration,
                    duration === 1 ? S.getLocaleText("common.minute") : S.getLocaleText("common.minutes"));
                sessionDurationDisplay = this.showModuleStatistic("icon-timer", text);
            }
        }

        return sessionDurationDisplay;
    },

    getSessionScheduleInfo: function () {
        var scheduleInfo = "";

        // If this learner is presenter
        if (this.state.sessionPresenterId === this.props.user.userId || this.props.learnerModuleData.isDraft()) {
            scheduleInfo = this.showModuleStatistic("icon-schedule-colorful",
                <div className="module-date-text text-center">
                    {"{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleScheduledFor"))}
                    <b>{moment(this.state.scheduledDate).format("MMM Do, YYYY [at] H:mm")}</b>
                </div>);
        } else if (this.props.learnerModuleData.isLiveNow) {
            scheduleInfo = this.showModuleStatistic("icon-schedule-colorful", S.getLocaleText("skillDetailedView.listing.liveSessionJoinNow"));
        } else {
            switch (this.props.learnerModuleData.liveModuleAttendanceStatus) {
                case Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ATTENDED:
                    scheduleInfo = this.showModuleStatistic("icon-winner",
                        <div className="module-date-text text-center">
                            {"{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleAttendedOn"))}
                            <b>{moment(this.props.learnerModuleData.publishDate).format("MMM Do, YYYY")}</b>
                        </div>);
                    break;
                case Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.ABSENT:
                    scheduleInfo = this.showModuleStatistic("icon-missed-target",
                        <div className="module-date-text text-center">
                            {"{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleMissedOn"))}
                            <b>{moment(this.props.learnerModuleData.publishDate).format("MMM Do, YYYY")}</b>
                        </div>);
                    break;
                case Skilltron.model.skill.LearnerSkillModule.LiveModuleAttendanceStatus.UNKNOWN:
                    scheduleInfo = this.showModuleStatistic("icon-schedule-colorful",
                        <div className="module-date-text text-center">
                            {"{0} ".format(S.getLocaleText("skillDetailedView.listing.liveModuleConcludedOn"))}
                            <b>{moment(this.props.learnerModuleData.publishDate).format("MMM Do, YYYY")}</b>
                        </div>);
                    break;
                default:
                    scheduleInfo = ( // Show spinner until this info becomes available
                        <div className="module-stats-item">
                            <div className="item-icon loading-spinner"></div>
                            <div className="item-content">
                                {S.getLocaleText("skillDetailedView.listing.liveModuleLearnerStatusFetchInProgress")}
                            </div>
                        </div>);
                    break;
            }
        }

        return scheduleInfo;
    },

    getClickAction: function () {
        var action;

        if (this.state.sessionPresenterId === this.props.user.userId) {
            action = this.displayLiveModulePresenterButtons;
        } else {
            if (this.props.learnerModuleData.isLiveNow) {
                if (Heuristix.BrowserDetect.isMediaConferencingSupported()) {
                    action = this.joinClass;
                } else {
                    action = this.displayJoinNotSupportedMessage;
                }
            } else {
                if (this.props.learnerModuleData.canViewReplay) {
                    action = this.viewClass;
                } else {
                    action = this.displayRestrictedAccessMessage;
                }
            }
        }
        return action;
    },

    checkAndDisplayLiveModulePresenterButtons: function () {
        if (!this.state.showPresenterButtons || this.state.sessionPresenterId !== this.props.user.userId) {
            return "";
        }

        var liveClassButtons = [];
        if (this.props.learnerModuleData.isDraft()) {
            liveClassButtons.push(<AppButton key={1}
                                             buttonLabel={S.getLocaleText("skillDetailedView.listing.liveModuleOperations.prepareButton")}
                                             buttonCls="hidden-xs text-uppercase"
                                             buttonIconCls="icon-editmodules"
                                             clickHandler={this.prepareForLiveClass}/>);
            var startButtonText = this.state.isLiveClassStarting ?
                S.getLocaleText("skillDetailedView.listing.liveModuleOperations.startingButtonStatus") :
                S.getLocaleText("skillDetailedView.listing.liveModuleOperations.startButton");
            liveClassButtons.push(<AppButton key={2} buttonCls="action hidden-xs text-uppercase"
                                             buttonLabel={startButtonText}
                                             buttonIconCls="icon-start" clickHandler={this.startLiveClass}
                                             disabled={this.state.isLiveClassStarting}/>);
        } else {
            liveClassButtons.push(<AppButton key={3}
                                             buttonLabel={S.getLocaleText("skillDetailedView.listing.liveModuleOperations.continueButton")}
                                             buttonCls="action hidden-xs text-uppercase"
                                             buttonIconCls="icon-continue"
                                             clickHandler={this.continueLiveClass}/>);
            liveClassButtons.push(<AppButton key={4}
                                             buttonLabel={S.getLocaleText("skillDetailedView.listing.liveModuleOperations.viewButton")}
                                             buttonCls="hidden-xs text-uppercase"
                                             buttonIconCls="icon-view"
                                             clickHandler={this.viewCompletedClass}/>);
        }

        return (
            <SkilltronUI.util.LocalizedOverlay>
                <AppButton buttonCls="close-button" buttonIconCls="icon-close-delete"
                           clickHandler={this.hideLiveModulePresenterButtons}/>
                <div className="module-buttons-container">
                    <div className="heading-text">{S.getLocaleText("skillDetailedView.lisiting.whatToDoConfirmation")}</div>
                    {liveClassButtons}
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },

    joinClass: function () {
        var me = this;
        this.setState({
            isJoining: true,
            hasJoined: true
        }, function () {
            var startLiveModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/joinLiveModule/{0}"
                    .format(this.props.learnerModuleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var result = JSON.parse(data);
                    me.setState({
                        isJoining: false
                    });
                }
            });
            startLiveModuleOperation.submitRequest();
        });

        var learntronWindow = this.viewClass();
        this.monitorLearntronWindow(learntronWindow);
    },

    viewClass: function () {
        var learntronWindow = Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(
            this.props.learnerModuleData.moduleId, this.props.user, this.props.liveClassConfig);
        return learntronWindow;
    },

    displayRestrictedAccessMessage: function () {
        this.setState({
            showRestrictedAccessMessage: true
        });
    },

    dismissRestrictedAccessMessage: function () {
        this.setState({
            showRestrictedAccessMessage: false
        });
    },

    displayJoinNotSupportedMessage: function () {
        this.setState({
            showJoinNotSupportedMessage: true
        });
    },

    dismissJoinNotSupportedMessage: function () {
        this.setState({
            showJoinNotSupportedMessage: false
        });
    },

    monitorLearntronWindow: function (learntronWindow) {
        var me = this;
        var monitor = setInterval(function () {
            if (!learntronWindow || learntronWindow.closed) {
                me.setState({
                    hasJoined: false,
                    hasPresenterStarted: false
                });
                clearInterval(monitor);
            }
        }, 1000);
    },

    //// PRESENTER BUTTON Handlers

    prepareForLiveClass: function () {
        Skilltron.ui.skilldetail.LiveModuleOperationsHelper.prepareForLiveClass(
            this.props.learnerModuleData.lessonId);
    },

    startLiveClass: function () {
        var me = this;
        this.setState({
            isLiveClassStarting: true
        }, function () {
            var startLiveModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/startLiveModule/{0}"
                    .format(this.props.learnerModuleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var result = JSON.parse(data);
                    var moduleData = me.props.learnerModuleData;
                    moduleData.setState(Skilltron.model.skill.SkillModule.States.PUBLISHED);
                    me.setState({
                        isLiveClassStarting: false,
                        hasPresenterStarted: true
                    });
                }
            });
            startLiveModuleOperation.submitRequest();
        });

        var presenter = {
            userName: this.state.sessionPresenterUserName,
            firstName: this.state.sessionPresenterName,
            lastName: ""
        };
        Skilltron.ui.skilldetail.LiveModuleOperationsHelper.startLiveClass(
            this.props.learnerModuleData.moduleId);
    },

    continueLiveClass: function () {
        this.setState({
            hasPresenterStarted: true
        });

        var presenter = {
            userName: this.state.sessionPresenterUserName,
            firstName: this.state.sessionPresenterName,
            lastName: ""
        };
        Skilltron.ui.skilldetail.LiveModuleOperationsHelper.continueLiveClass(
            this.props.learnerModuleData.moduleId);
    },

    viewCompletedClass: function () {
        Skilltron.ui.skilldetail.LiveModuleOperationsHelper.viewCompletedClass(
            this.props.learnerModuleData.moduleId);
    },

    displayLiveModulePresenterButtons: function () {
        this.setState({
            showPresenterButtons: true
        });
    },

    hideLiveModulePresenterButtons: function (e) {
        e.stopPropagation();
        this.setState({
            showPresenterButtons: false
        });
    }

});
