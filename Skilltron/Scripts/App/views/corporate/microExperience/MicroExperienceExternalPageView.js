import React, {Component, PropTypes} from "react";
import {connect} from "react-redux";
import {setRefreshMicroExperiences} from "../../../redux/actions/microExperience/MicroExperienceActions";
import MICRO_EXPERIENCE_POST_MESSAGE_TYPE from "../../../model/microExperience/MicroExperiencePostMessageType";
import Toast from "../../../components/Toast";
import { checkCSPForSandbox } from "../../../helpers/CheckCSPForSandboxHelper";

class MicroExperienceExternalPageView extends Component {
    constructor(props) {
        super(props);
        this.ojtWebRef = null;
        this.state = {
            isSandboxEnabled: false,
        }
    }

    componentDidMount() {
        const text = S.getLocaleText("common.loading")
        Skilltron.app.AppHelper.showLoadingMask({text});
         checkCSPForSandbox().then(sandboxEnabled => {
            this.setState({
                isSandboxEnabled: sandboxEnabled
            });
        });
    }

    refreshMicroExperienceList = () => {
        this.props.setRefreshMicroExperiences({
            refreshMicroExperience: true
        })
    };

    showToast = (message) => {
        Skilltron.app.AppHelper.showToast({
            toastText: S.getLocaleText(message),
            toastType: Toast.Type.SUCCESS
        });
    }

    navigateToMicroExperienceEditScreen = (ojtId) => {
        Skilltron.app.AppHelper.navigateToUrl(`/t/microExperiences/edit/${ojtId}/true`)
    }

    onMessageReceiveOjt = (data) => {
        const themeColor = LogoLoader.getLogoConfig().themeColor;
        const {postMessage, initialPostMessageType, onCloseIframe, onOjtNotAvailable} = this.props;
        switch (data?.type) {
            case MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_WEB_LOADED:
                this.ojtWebRef.sendMessage({
                    type: initialPostMessageType,
                    message: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: {userId: this.props.user.userId, dbPointer: this.props.user.dbPointer},
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        modularMonolithApiUrl: Skilltron.app.AppHelper.getModularMonolithApiUrlFromMSVC(""),
                        evaluationMicroServiceApiUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                        ojtMicroServiceApiUrl: Skilltron.app.AppHelper.getOjtMicroServiceApiUrl(""),
                        fileUploadServiceApiUrl: Skilltron.app.AppHelper.getFileUploadApiUrl(""),
                        themeColor: themeColor,
                        ojtConfiguration: JSON.stringify(this.props.user.getOjtConfig()),
                        restrictedAdminConfiguration: JSON.stringify(this.props.user.restrictedAdminConfiguration),
                        featureFeedbackEvents: sessionStorage.getItem("featureFeedbackEvents") || "[]",
                        isSandboxEnabled: this.state.isSandboxEnabled,
                        ...postMessage
                    }
                });
                Skilltron.app.AppHelper.hideLoadingMask();
                break;
            case MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_PUBLISHED:
                this.refreshMicroExperienceList();
                onCloseIframe();
                this.showToast("microExperiences.ojtPublishedSuccessfully");
                break;
            case MICRO_EXPERIENCE_POST_MESSAGE_TYPE.EDIT_OJT:
                const {ojtId} = data?.message;
                this.navigateToMicroExperienceEditScreen(ojtId);
                onCloseIframe(true);
                break;
            case MICRO_EXPERIENCE_POST_MESSAGE_TYPE.CLOSE_IFRAME:
                onCloseIframe();
                break;
            case MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_NOT_AVAILABLE:
                onOjtNotAvailable();
                break;
            case MICRO_EXPERIENCE_POST_MESSAGE_TYPE.TRIGGER_FEATURE_FEEDBACK:
                const { url, matchedEvent } = data?.message;
                Skilltron.app.AppHelper.triggerFeatureFeedbackEvent(url, matchedEvent);
                break;
        }
    }

    render() {
        const ojtConfig = this.props.user.getOjtConfig();
        const isOjt = this.props.initialPostMessageType === MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_LIST_LEARNER;
        return (
            <SkilltronUI.view.admin.ExternalPageView
                user={this.props.user}
                ref={ref => this.ojtWebRef = ref}
                onMessageReceive={this.onMessageReceiveOjt}
                pageUrl={ojtConfig.ojtWebUrl}
                ctrCls={`micro-experience-external-page-iframe ${this.props.ctrCls}`}
                uniqueId={this.props.uniqueId}                
            />
        )
    }
}

MicroExperienceExternalPageView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number.isRequired,
    initialPostMessageType: PropTypes.string.isRequired,
    onCloseIframe: PropTypes.func.isRequired,
    onOjtNotAvailable: PropTypes.func,
    postMessage: PropTypes.object,
}

MicroExperienceExternalPageView.defaultProps = {
    postMessage: {},
    onOjtNotAvailable: Utils.emptyFn
}

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshMicroExperiences: (data) => dispatch(setRefreshMicroExperiences(data)),
})

export default connect(null, mapDispatchToProps)(MicroExperienceExternalPageView);

