Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.NotificationsView = React.createClass({

    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1: Email Settings tab, 2: Platform Notifications tab, 3: SMS Notifications tab, 4: Whatsapp Notifications tab
        };
    },

    render: function () {
        var tabs = [
            {
                ctrCls: "",
                name: S.getLocaleText("admin.notificationsHub.emailNotification"),
                active: (this.state.viewState === 1),
                data: 1
            },
            {
                ctrCls: "",
                name: S.getLocaleText("admin.notificationsHub.inAppAndPushNotifications"),
                active: (this.state.viewState === 2),
                data: 2
            },
            {
                ctrCls: "",
                name: S.getLocaleText("admin.notificationsHub.smsNotifications"),
                active: (this.state.viewState === 3),
                data: 3
            },
            {
                ctrCls: "",
                name: S.getLocaleText("admin.notificationsHub.whatsappNotifications"),
                active: (this.state.viewState === 4),
                data: 4
            },
        ];
        var tabContent = null;
        switch (this.state.viewState) {
            case 1:
                tabContent = this.renderEmailSettings();
                break;
            case 2:
                tabContent = <SkilltronUI.view.admin.ExternalPageView pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/notificationmaster/platform")} ref={"notificationTabContent"} onMessageReceive={this.reactToNotificationMasterPage} />;
                break;
            case 3:
                if(this.props.user.isSMSNotificationsEnabled()){
                    tabContent = <SkilltronUI.view.admin.ExternalPageView pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/notificationmaster/sms")} ref={"notificationTabContent"} onMessageReceive={this.reactToNotificationMasterPage} />;
                }
                else{
                    tabContent = <SkilltronUI.util.EmptyDataView ctrCls={"empty-data-view"}
                    displayMsg={S.getLocaleText("admin.notificationsHub.notificationTypeDisabled")}/>
                }
                break;
            case 4:
                if(this.props.user.isWhatsAppNotificationEnabled()){
                    tabContent = <SkilltronUI.view.admin.ExternalPageView pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/notificationmaster/whatsapp")} ref={"notificationTabContent"} onMessageReceive={this.reactToNotificationMasterPage} />;
                }
                else{
                    tabContent = <SkilltronUI.util.EmptyDataView ctrCls={"empty-data-view"}
                    displayMsg={S.getLocaleText("admin.notificationsHub.notificationTypeDisabled")}/>
                }
                break;
            default:
                break;

        }
        var tabbedComponent = (<TabbedComponent ctrCls="center-tab-switch new-tabs-container notifications-tab" tabs={tabs} onTabSelection={this.onTabSelection} />);
        return (
            <div className="admin-notifications-view">
                {tabbedComponent}
                <div className="tab-content">
                    {tabContent}
                </div>
            </div>
        )
    },

    onTabSelection: function (tabNum, tabData) {
        this.setState({
            viewState: tabData
        });
    },

    renderEmailSettings: function () {
        return <SkilltronUI.view.admin.EmailSettingsView 
                    user={this.props.user}
                    userContext={this.props.userContext}/>
    },
    reactToNotificationMasterPage: function (data) {
        data = data || {};
        if (data.type === "admin-data-request") {
            var themeColor = LogoLoader.getLogoConfig().themeColor;
            this.refs.notificationTabContent.sendMessage({
                msg: {
                    type: "admin-notification-master-config",
                    adminLandingData: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        userInfo: this.props.user,
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        themeColor: themeColor,
                        notificationMicroServiceAPIUrl:Skilltron.app.AppHelper.getNotificationMicroServiceAPIUrl(""),
                        evaluationMicroServiceAPIUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                        supportedLanguages: JSON.stringify(LogoLoader.getLogoConfig().languages)
                    }
                }
            });
        }
    },

});
