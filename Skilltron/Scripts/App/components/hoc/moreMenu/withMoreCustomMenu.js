import { Component } from "react";
import POST_MESSAGE_TYPE from "../../../model/enum/PostMessageType";
const withMoreCustomMenu = (ComponentToWrap) => {
    return class extends Component {
        constructor(props) {
            super(props);
        }

        getCustomMoreOptions = () => {
            var moreOptionsValue =
                    this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.MORE_OPTIONS_MENU_VALUE) || "[]",
                moreOptions = JSON.parse(moreOptionsValue);

            var items = [];
            moreOptions.forEach(function (optionConfig) {
                if (typeof optionConfig.applicableContexts !== "undefined" && !this.props.user.hasContext(optionConfig.applicableContexts)) {
                    return;
                }
                if(optionConfig.optionId === 'schedulerTool'){
                    if (!(this.props.user['allowedContexts']?.includes(Skilltron.app.AppHelper.UserContexts.SKILLMASTER) || this.props.user['hasReporteesUnderUser']))
                    {
                        return;
                    }
                    optionConfig.url = Skilltron.app.AppHelper.getSchedulerToolWebUrl('');
                }
                if (optionConfig.optionId === "externalrequests" || optionConfig.optionId === "learninghistory" ||
                    optionConfig.applyStandardParams === true) {
                    var accessTokenValue = Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") || "";
                    optionConfig.url = optionConfig.url.format(this.props.user.userId, this.props.user.userName, this.props.user.dbPointer)
                        .replace(/{accessToken}/, encodeURIComponent(accessTokenValue));
                    optionConfig.iosUrl = optionConfig.url.format(this.props.user.userId, this.props.user.userName, this.props.user.dbPointer)
                        .replace(/{accessToken}/, encodeURIComponent(accessTokenValue));
                    optionConfig.androidUrl = optionConfig.url.format(this.props.user.userId, this.props.user.userName, this.props.user.dbPointer)
                        .replace(/{accessToken}/, encodeURIComponent(accessTokenValue));
                }
                if (optionConfig.optionId === "itutor") {
                    optionConfig.url = optionConfig.url.format(this.props.user.userName);
                    optionConfig.iosUrl = optionConfig.iosUrl.format(this.props.user.userName);
                    optionConfig.androidUrl = optionConfig.androidUrl.format(this.props.user.userName);
                }
                if(optionConfig.url !== ""){
                    items.push({
                        optionId: optionConfig.optionId,
                        openInIFrame: optionConfig.openInIFrame === true,
                        value: optionConfig.link,
                        display: optionConfig.text,
                        iosUrl: optionConfig.iosUrl,
                        url: optionConfig.url,
                        androidUrl: optionConfig.androidUrl,
                        fullScreenView: optionConfig.fullScreenView
                    });
                }
            }, this);

            return items;
        }

        navigateHelpOptions =(selectedHelpOption) => {
            if (selectedHelpOption.optionId === "contact-us") {
                var iframeAttributes = {}, contactUsValue = "";
                if (selectedHelpOption.url) {
                    iframeAttributes.src = selectedHelpOption.url;
                } else {
                    contactUsValue = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.CONTACT_US_VALUE) || "";
                }
                // Show modal alert
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay ctrCls="live-class-alert-overlay contact-us-section">
                            <AppButton buttonCls="close-alert-button floating-action-button iframe-close-button"
                                       buttonIconCls="icon-close-delete"
                                       clickHandler={function () {
                                           Skilltron.app.AppHelper.hideUserAlert();
                                       }}/>
                            <div className="user-alert full-height">
                                <iframe {...iframeAttributes} className="contact-us-iframe"/>
                            </div>
                        </SkilltronUI.util.LocalizedOverlay>
                    ),
                    onRender: function () {
                        if (contactUsValue) {
                            var iframe = document.querySelector(".live-class-alert-overlay.contact-us-section iframe"),
                                iframeBody = iframe.contentDocument || iframe.contentWindow.document;
                            iframeBody.write(contactUsValue);
                        }
                    }
                });
                return;
            } else if (selectedHelpOption.openInIFrame === true) {
                if (selectedHelpOption.fullScreenView === true) {
                    const config = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl({url: selectedHelpOption.url});
                    Skilltron.app.AppHelper.navigateToUrl("/iframe/{0}".format(config));
                }
                else {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (
                            <SkilltronUI.util.LocalizedOverlay ctrCls="live-class-alert-overlay contact-us-section">
                                <AppButton buttonCls="close-alert-button floating-action-button iframe-close-button"
                                           buttonIconCls="icon-close-delete"
                                           clickHandler={function () {
                                               Skilltron.app.AppHelper.hideUserAlert();
                                           }}/>
                                <div className="user-alert full-height">
                                    <iframe src={selectedHelpOption.url} className="contact-us-iframe"/>
                                </div>
                            </SkilltronUI.util.LocalizedOverlay>
                        )
                    });
                }
                return;
            }
            if (Skilltron.app.NativeAppHelper.isNativeApp()) {
                if (Skilltron.app.NativeAppHelper.isiOSApp()) {
                    window.open(selectedHelpOption.iosUrl);
                } else {
                    window.open(selectedHelpOption.androidUrl);
                }
            } else if (selectedHelpOption.optionId === "schedulerTool") {
                const newWindow = window.open(selectedHelpOption.url);
                const payload = {
                    type: POST_MESSAGE_TYPE.SCHEDULER_PAYLOAD_RESPONSE,
                    payload: {
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") || '',
                        apiUrls: {
                            SkilltronAPIUrl : Skilltron.app.AppHelper.getServerUrl(''),
                            SchedulerToolServiceAPIUrl: Skilltron.app.AppHelper.getSchedulerToolServiceAPIUrl('') || '',
                            DisprzExternalAPIUrl : Skilltron.app.AppHelper.getExternalAPIUrl('') || '',
                            NotificationAPIUrl: Skilltron.app.AppHelper.getNotificationMicroServiceAPIUrl('')|| ''
                        },
                        user: {
                            userId : this.props.user['userId'],
                            userName: this.props.user['userName'],
                            firstName: this.props.user['firstName'],
                            lastName: this.props.user['lastName'],
                            isTrainer: this.props.user['allowedContexts']?.includes(Skilltron.app.AppHelper.UserContexts.SKILLMASTER),
                            isManager: this.props.user['hasReporteesUnderUser'],
                            language: this.props.user['userPreferredLanguage'],
                            userContext: this.props.user['allowedContexts']
                        },
                        hasLoginAudited: false
                    }
                };

                window.addEventListener('message', (e) => {
                    if(e.data.type === POST_MESSAGE_TYPE.SCHEDULER_PAYLOAD_REQUEST) {
                        newWindow.postMessage(payload, e.origin);
                    }
                })
            }
            else {
                window.open(selectedHelpOption.url, "_blank");
            }
        }

        render() {
            return (
              <ComponentToWrap
                {...this.props}
                getCustomMoreOptions={this.getCustomMoreOptions}
                navigateHelpOptions={this.navigateHelpOptions}
              />
            );
          }
    }
}

export default withMoreCustomMenu;
