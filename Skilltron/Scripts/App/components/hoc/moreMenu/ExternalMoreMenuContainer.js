import POST_MESSAGE_TYPE from "../../../model/enum/PostMessageType";

const ExternalMoreMenuContainer = React.createClass({
    getInitialState: function () {
        this.postMessageRef = null;
        return {};
    },

    onMessageReceive: function (data) {
        switch (data?.type) {
            case POST_MESSAGE_TYPE.MORE_OPTIONS_POST_MESSAGE_REQUEST:
                const payload = {
                    type: POST_MESSAGE_TYPE.MORE_OPTIONS_POST_MESSAGE_RESPONSE,
                    payload: {
                        accessToken:
                            Skilltron.app.StaticDataHelper.getDataFromCache(
                                "accessToken"
                            ) || "",
                        appConfig:
                            Skilltron.app.AppHelper.getAppConfigurations(),
                        user: this.props.user,
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                       themeColor :LogoLoader.getLogoConfig().themeColor,
                      terminologyInfo: Skilltron.app.TerminologyHelper.getAllTerminology(),
                    },
                };
                if (this.postMessageRef)
               {
                     this.postMessageRef.sendMessage(payload)
                }
                break;
            case POST_MESSAGE_TYPE.CLOSE_IFRAME:
                //this.props.onClose();
                break;
            default:
                break;
        }
    },

    render: function () {
        const { 
            user, 
            pageUrl, 
            onClose 
        } = this.props;

        return (
            <div className="iframe-container">
                <SkilltronUI.view.admin.ExternalPageView
                    ctrCls={"web-app-iframe"}
                    user={user}
                    ref={(ref) => this.postMessageRef = ref}
                    onMessageReceive={this.onMessageReceive}
                    pageUrl={pageUrl}
                    onClose={onClose}
                />
            </div>
        );
    },
});

export default ExternalMoreMenuContainer;
