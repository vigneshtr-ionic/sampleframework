Skilltron.app.AppHelper.reactNamespace("SkilltronUI");

SkilltronUI.TopBar = React.createClass({
    propTypes: {
        appView: React.PropTypes.number.isRequired,
        entityId: React.PropTypes.any,
        userContext: React.PropTypes.number.isRequired,
        onUserContextChange: React.PropTypes.func,
        onUserLoggedOut: React.PropTypes.func,
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            onUserContextChange: Utils.emptyFn,
            onUserLoggedOut: Utils.emptyFn
        };
    },

    userContextMap: null,

    getInitialState: function () {
        // Initializing this object inside getInitialState, since getLocaleText should be ready
        this.userContextMap = {
            1: {label: S.getLocaleText("common.skillMaster"), iconCls: "icon-skill-master"},
            2: {label: S.getLocaleText("common.learner"), iconCls: "icon-learner"},
            3: {label: "Administrator", iconCls: "icon-administrator"},
            4: {label: "Teacher", iconCls: "icon-skill-master"},
            5: {label: "Student", iconCls: "icon-learner"},
            6: {label: "Parent", iconCls: "icon-skill-master"}
        };

        return {
            isCollapsed: false,
            userContextValue: this.props.userContext,
            skillDataToShow: null,
            moduleDataToShow: null,
            activityDataToShow: null,
            analyticsId: null,
            analyticsTracker: null
        };
    },

    componentDidMount: function () {
        Skilltron.app.AppHelper.bind("appflow:skillchosen", this.updateSkillData, this);
        Skilltron.app.AppHelper.bind("appflow:modulechosen", this.updateModuleData, this);
        Skilltron.app.AppHelper.bind("appflow:activitychosen", this.updateActivityData, this);
        Skilltron.app.AppHelper.bind("appflow:goBack", this.goBack, this);

        var UserContexts = Skilltron.app.AppHelper.UserContexts;
        if (this.state.userContextValue === UserContexts.LEARNER) {
            Skilltron.app.AppHelper.bind("appflow:analyticsIdReceived", this.updateAnalyticsId, this);
        }

        this.checkAndGetStateRelatedData();
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("appflow:skillchosen", this.updateSkillData, this);
        Skilltron.app.AppHelper.unbind("appflow:modulechosen", this.updateModuleData, this);
        Skilltron.app.AppHelper.unbind("appflow:activitychosen", this.updateActivityData, this);
        Skilltron.app.AppHelper.unbind("appflow:goBack", this.goBack, this);

        var UserContexts = Skilltron.app.AppHelper.UserContexts;
        if (this.state.userContextValue === UserContexts.LEARNER) {
            Skilltron.app.AppHelper.unbind("appflow:analyticsIdReceived", this.updateAnalyticsId, this);
        }
    },

    componentDidUpdate: function(){
        this.checkAndGetStateRelatedData();
    },

    render: function () {
        var extraCtrCls = this.state.isCollapsed ? " collapsed " : "";
        if (this.props.appView === Skilltron.app.AppHelper.AppViews.ADMINISTRATION) {
            extraCtrCls = "admin-view";
        }

        return (
            <div className={"row top-bar " + extraCtrCls}>
                <div className="top-bar-border"></div>
                <div className={"left-section " + this.getLeftSectionCls()}>
                    { this.showBackButton() }
                    { this.showMainThumbnail() }
                    { this.showNavStateInfo() }
                </div>
                { /* this.showSecondaryThumbnail()*/ }
                <div className="right-section">
                    { this.showUserContextDropdown() }
                    { this.showTrainingCalenderIcon() }
                    <AppButton buttonCls="user-notification-icon " buttonIconCls="icon-notifications"  />
                    { /*<div className="notification-icon pull-right">
                     {notificationCountDisplay}
                     </div> */ }
                </div>
                <AppButton buttonCls="top-bar-collar hide" clickHandler={this.expandCollapseTopBar}
                           buttonIconCls={this.state.isCollapsed ? "icon-previous" : "icon-close-delete"} />
            </div>
        );
    },

    getLeftSectionCls: function () {
        var AppViews = Skilltron.app.AppHelper.AppViews, cls = "";
        switch (this.props.appView) {
            case AppViews.SKILLS:
                cls = "welcome-screen";
                break;
            // case AppViews.USERPROFILE:
            case AppViews.ADMINISTRATION:
                cls = "col-md-3";
                break;
            default:
                cls = "inner-screens";
                break;
        }
        return cls;
    },

    goBack: function () {
        Skilltron.app.AppHelper.fire("appflow:beforeBack");

        var AppViews = Skilltron.app.AppHelper.AppViews;
        switch (this.props.appView) {
            case AppViews.SKILLS:
            case AppViews.ADMINISTRATION:
                Skilltron.app.AppHelper.signalUserLogoutToNativePlatform();
                this.props.onUserLoggedOut(true);
                Skilltron.app.AppHelper.navigateToUrl("/");
                break;
            case AppViews.USERPROFILE:
            case AppViews.SKILLAREA:
            case AppViews.TRAININGCALENDAR:
            case AppViews.BUZZ:
                var previousPage = this.props.user.getStartPageForUser(this.state.userContextValue);
                Skilltron.app.AppHelper.navigateToUrl(previousPage);
                break;
            case AppViews.MODULE:
                Skilltron.app.AppHelper.navigateToUrl("/skillarea/{0}".format(this.state.skillDataToShow.skillId));
                break;
            case AppViews.ACTIVITY:
                // Record learner views of Activities using analyticsId
                var UserContexts = Skilltron.app.AppHelper.UserContexts;
                if (this.state.analyticsId && this.state.userContextValue === UserContexts.LEARNER) {
                    if (this.state.analyticsTracker) {
                        this.state.analyticsTracker.kill();
                    }

                    Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.takingYouBack")});
                    this.triggerLearnerAnalyticsCapture(function (result) {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        this.setState({
                            analyticsId: null
                        }, function () {
                            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(this.state.moduleDataToShow.moduleId));
                        }.bind(this));
                    });
                } else {
                    Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(this.state.moduleDataToShow.moduleId));
                }
                break;
        }
    },

    showBackButton: function () {
        /* var toRender;
        if (this.props.appView === Skilltron.app.AppHelper.AppViews.ADMINISTRATION) {
            toRender = (
                <div className="back-button-container">
                    <AppButton buttonCls="more-options hide" buttonIconCls="icon-join" clickHandler={Utils.emptyFn} />
                    <AppButton buttonCls="back-button" buttonIconCls="icon-back" clickHandler={this.goBack} />
                </div>);
        } else {
            var isOnHome = this.props.appView === Skilltron.app.AppHelper.AppViews.SKILLS,
                iconCls = isOnHome ? "icon-startnow" : "icon-back";
            toRender = <AppButton buttonCls="back-button" buttonIconCls={iconCls} clickHandler={this.goBack} />;
        }
        return toRender; */

        var isOnHome = (this.props.appView === Skilltron.app.AppHelper.AppViews.SKILLS ||
        this.props.appView === Skilltron.app.AppHelper.AppViews.ADMINISTRATION),
            iconCls = isOnHome ? "icon-startnow" : "icon-back";

        return <AppButton buttonCls="back-button" buttonIconCls={iconCls} clickHandler={this.goBack}></AppButton>;
    },

    showMainThumbnail: function () {
        var AppViews = Skilltron.app.AppHelper.AppViews, toRender = "";
        switch (this.props.appView) {
            case AppViews.SKILLS:
            case AppViews.ADMINISTRATION:
                toRender = <div className="user-thumbnail clickable"
                                style={{ backgroundImage: "url({0})".format(this.props.user.userImage) }}
                                onClick={this.showUserProfile}></div>;
                break;
            case AppViews.USERPROFILE:
            case AppViews.TRAININGCALENDAR:
            case AppViews.BUZZ:
                toRender = <div className="user-thumbnail"
                                style={{ backgroundImage: "url({0})".format(this.props.user.userImage) }}></div>;
                break;
            case AppViews.SKILLAREA:
            case AppViews.MODULE:
                var skillDataToShow = this.state.skillDataToShow;
                if (skillDataToShow) {
                    toRender = <div className="skill-thumbnail"
                                    style={{ backgroundImage: "url({0})".format(skillDataToShow.imageUrl) }}></div>;
                }
                break;
        }

        return toRender;
    },

    showNavStateInfo: function () {
        var AppViews = Skilltron.app.AppHelper.AppViews, toRender = "";
        switch (this.props.appView) {
            case AppViews.SKILLS:
            case AppViews.USERPROFILE:
            case AppViews.TRAININGCALENDAR:
            case AppViews.BUZZ:
            case AppViews.ADMINISTRATION:
                var displayName = this.props.appView === AppViews.ADMINISTRATION ? this.props.user.firstName :
                    this.props.user.getFullName();
                toRender = this.props.user.defaultMetaValue ?
                    <p className="contextual-info">
                        <span className="primary-text">{displayName}</span>
                        <span className="secondary-text text-uppercase">{this.props.user.defaultMetaValue}</span>
                    </p> :
                    <p className="contextual-info single-line">
                        <span className="primary-text">{displayName}</span>
                    </p>;
                break;
            case AppViews.SKILLAREA:
                if (this.state.skillDataToShow) {
                    toRender = (
                        <p className="contextual-info single-line">
                            <span className="primary-text">{this.state.skillDataToShow.name}</span>
                        </p>);
                }
                break;
            case AppViews.MODULE:
                if (this.state.moduleDataToShow) {
                    toRender = (
                        <p className="contextual-info">
                            <span className="primary-text">{this.state.moduleDataToShow.name}</span>
                            <span className="secondary-text">under {this.state.skillDataToShow.name}</span>
                        </p>);
                }
                break;
            case AppViews.ACTIVITY:
                if (this.state.activityDataToShow) {
                    toRender = (
                        <p className="contextual-info">
                            <span className="primary-text">{this.state.moduleDataToShow.name}</span>
                            <span className="secondary-text">{this.state.activityDataToShow.name}</span>
                        </p>);
                }
                break;
        }

        return toRender;
    },

    showUserContextDropdown: function () {
        var dropdownItems = [];
        var permittedUserContexts = this.props.user.getPermittedUserContexts();
        for (var i = 0; i < permittedUserContexts.length; i++) {
            dropdownItems.push({
                value: permittedUserContexts[i],
                display: this.userContextMap[permittedUserContexts[i]].label
            });
        }

        var userContextControl = "",
            toShow = (this.props.appView === Skilltron.app.AppHelper.AppViews.SKILLS ||
                this.props.appView === Skilltron.app.AppHelper.AppViews.ADMINISTRATION);
        if (toShow && dropdownItems.length > 1) {
            var itemIndexToSelect = 0;
            for (var i = 0; i < dropdownItems.length; i++) {
                if (this.state.userContextValue === dropdownItems[i].value) {
                    itemIndexToSelect = i;
                    break;
                }
            }
            var contextItemRenderer = function (dropdownItem) {
                var display = dropdownItem.display;
                if (display === "Administrator") { // FIXME: Since "Administrator" does not fit in the dropdown
                    display = "Admin";
                }
                return (
                    <div className="user-context-item">
                        <AppIcon iconCls={this.userContextMap[dropdownItem.value].iconCls}/>
                        <div className="item-text">{display}</div>
                    </div>);
            };

            userContextControl =
                <SkilltronUI.util.Dropdown items={dropdownItems} valueRenderFunction={contextItemRenderer.bind(this)}
                                           onSelect={this.changeUserContext} ctrCls=""
                                           key={new Date().valueOf()} defaultItemIndex={itemIndexToSelect} />;
        }

        return userContextControl;
    },

    showTrainingCalenderIcon: function () {
        var AppViews = Skilltron.app.AppHelper.AppViews, toRender = "";
        switch (this.props.appView) {
            case AppViews.SKILLS:
                toRender = <AppButton buttonCls="user-notification-icon hidden-xs " buttonIconCls="icon-schedule"
                           clickHandler={this.navigateToTrainingCalendar}/>;
                break;
            case AppViews.SKILLAREA:
            case AppViews.ADMINISTRATION:
            case AppViews.USERPROFILE:
            case AppViews.TRAININGCALENDAR:
            case AppViews.BUZZ:
            case AppViews.MODULE:
            case AppViews.ACTIVITY:
                break;
        }

        return toRender;
    },

    changeUserContext: function (selectedContextItem) {
        var newUserContextValue = selectedContextItem.value,
            existingUserContextValue = this.state.userContextValue,
            me = this;

        if (existingUserContextValue !== newUserContextValue) {
            Skilltron.app.ConnectivityHelper.checkServerAccess(function () {
                me.setState({
                    userContextValue: newUserContextValue
                }, function () {
                    me.props.onUserContextChange(newUserContextValue);
                });
            }, function () {
                me.setState({
                    userContextValue: existingUserContextValue
                }, function () {
                    Skilltron.app.ConnectivityHelper.notifyUserAboutNetworkDisconnect();
                });
            });
        }
    },

    expandCollapseTopBar: function () {
        this.setState({
            isCollapsed: !this.state.isCollapsed
        });
    },

     /*showSecondaryThumbnail: function () {
     var AppViews = Skilltron.app.AppHelper.AppViews, toRender = "";
     switch (this.props.appView) {
     case AppViews.SKILLAREA:
     case AppViews.MODULE:
     case AppViews.ACTIVITY:
     toRender = <div className="userThumbnail pull-right" style={{ backgroundImage: "url({0})".format(this.props.user.userImage) }}></div>;
     break;
     }
     return toRender;
     },*/

    showUserProfile: function () {
        Skilltron.app.AppHelper.navigateToUrl("/userprofile");
    },

    navigateToTrainingCalendar: function () {
        Skilltron.app.AppHelper.navigateToUrl("/trainingcalendar");
    },

    updateSkillData: function (skillData) {
        this.setState({
            skillDataToShow: skillData
        });
    },

    updateModuleData: function (moduleData) {
        this.setState({
            moduleDataToShow: moduleData
        });
    },

    updateActivityData: function (activityData) {
        this.setState({
            activityDataToShow: activityData
        });
    },

    updateAnalyticsId: function (analyticsId) {
        if (!this.state.analyticsTracker) {
            var analyticsTracker = new Heuristix.PeriodicActionTimer({
                periodicAction: this.triggerLearnerAnalyticsCapture,
                scope: this,
                actionInterval: 1 * 60 // 120 // every 2 mins
            });
            analyticsTracker.start();

            this.setState({
                analyticsId: analyticsId,
                analyticsTracker: analyticsTracker
            });
        } else {
            this.state.analyticsTracker.kill(); // Just for safety
            this.state.analyticsTracker.start();
            this.setState({
                analyticsId: analyticsId
            });
        }
    },

    triggerLearnerAnalyticsCapture: function (onUpdate) {
        if (!this.state.analyticsId) {
            // In case this method gets called unexpectedly later, when this.state.analyticsId has already been set to null
            return;
        }
        onUpdate = onUpdate || Utils.emptyFn;

        // Fire an event, whose listener will call a callback with the data to be saved
        Skilltron.app.AppHelper.fire("appflow:analyticsReadyToSave", function (analyticsData) {
            var dataToSave = {
                analyticsId: this.state.analyticsId,
                metaData: analyticsData.metaData || "",
                markComplete: analyticsData.markComplete === true
            };

            var me = this;
            var updateAnalyticsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateAnalytics"),
                parameterString: JSON.stringify(dataToSave),
                callback: function (data) {
                    var result = JSON.parse(data);
                    onUpdate.call(me, result);
                }
            });
            updateAnalyticsOperation.submitRequest();
        }.bind(this));
    },

    checkAndGetStateRelatedData: function () {
        var AppViews = Skilltron.app.AppHelper.AppViews;
        switch (this.props.appView) {
            case AppViews.SKILLAREA:
                // if appview is SKILLAREA && skillDataToShow is null
                if (!this.state.skillDataToShow) {
                    // GET SkillDetails using skillId from URL
                    this.fetchIdentifyingInfoFromSkillId(this.props.entityId);
                }
                break;
            case AppViews.MODULE:
                // if appview is MODULE && moduleDataToShow is null
                if (!this.state.moduleDataToShow || this.state.moduleDataToShow.moduleId != this.props.entityId) {
                    // GET SkillDetails and Module details using ModuleId from URL
                    this.fetchIdentifyingInfoFromModuleId(this.props.entityId);
                }
                break;
            case AppViews.ACTIVITY:
                // if appview is ACTIVITY && activityDataToShow is null
                if (!this.state.activityDataToShow) {
                    // GET SkillDetails, Module details and Activity Details using ActivityId from URL
                    this.fetchIdentifyingInfoFromActivityId(this.props.entityId);
                }
                break;
        }
    },

    fetchIdentifyingInfoFromSkillId: function (skillId) {
        var me = this;
        var getInfoOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getSkillInfo/{0}".format(skillId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var skillData = JSON.parse(data);
                me.setState({
                    skillDataToShow: new Skilltron.model.Skill(skillData),
                });
            }
        });
        getInfoOperation.submitRequest();
    },

    fetchIdentifyingInfoFromModuleId: function (moduleId) {
        var me = this;
        var getInfoOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSkillAndModuleInfo/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var skillAndModuleData = JSON.parse(data);
                me.setState({
                    skillDataToShow: new Skilltron.model.Skill(skillAndModuleData.skillInfo),
                    moduleDataToShow: new Skilltron.model.skill.SkillModule(skillAndModuleData.moduleInfo),
                });
            }
        });
        getInfoOperation.submitRequest();
    },

    fetchIdentifyingInfoFromActivityId: function (activityId) {
        var me = this;
        var getInfoOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getSkillModuleAndActivityInfo/{0}".format(activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var skillModuleAndActivityData = JSON.parse(data);
                me.setState({
                    skillDataToShow: new Skilltron.model.Skill(skillModuleAndActivityData.skillInfo),
                    moduleDataToShow: new Skilltron.model.skill.SkillModule(skillModuleAndActivityData.moduleInfo),
                    activityDataToShow: new Skilltron.model.Activity(skillModuleAndActivityData.activityInfo)
                });
            }
        });
        getInfoOperation.submitRequest();
    }

});
