import React, {Component, PropTypes} from "react";
import Toast from "../../../components/Toast";
import ClassroomPostMessageType from "../../../model/classroom/ClassroomPostMessageType";

class ClassroomExternalPageView extends Component {
    constructor(props) {
        super(props);
        this.classroomWebRef = null;
    }

    componentDidMount() {
        const text = S.getLocaleText("common.loading")
        Skilltron.app.AppHelper.showLoadingMask({text});
    }

    showToast = (message) => {
        Skilltron.app.AppHelper.showToast({
            toastText: S.getLocaleText(message),
            toastType: Toast.Type.SUCCESS
        });
    }

    onMessageReceive = (data) => {
        const themeColor = LogoLoader.getLogoConfig().themeColor;
        const {postMessage, initialPostMessageType, onCloseIframe} = this.props;
        const isBeta = this.props.user.getPlatformModuleConfiguration().isBulkCreateFeatureBeta();
        switch (data?.type) {
            case ClassroomPostMessageType.CLASSROOM_WEB_LOADED:
                this.classroomWebRef.sendMessage({
                    type: initialPostMessageType,
                    message: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: {userId: this.props.user.userId, dbPointer: this.props.user.dbPointer},
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        classroomMicroServiceApiUrl: Skilltron.app.AppHelper.getClassroomMicroServiceApiUrl(""),
                        themeColor: themeColor,
                        showBetaTag: isBeta,
                        sourceUrl: Skilltron.app.AppHelper.getClassroomMicroFrontEndWebUrl(""),
                        ...postMessage
                    }
                });
                Skilltron.app.AppHelper.hideLoadingMask();
                break;
            case ClassroomPostMessageType.CLOSE_IFRAME:
                onCloseIframe();
                break;
        }
    }

    render() {
        return (
            <SkilltronUI.view.admin.ExternalPageView
                user={this.props.user}
                ref={ref => this.classroomWebRef = ref}
                onMessageReceive={this.onMessageReceive}
                pageUrl={Skilltron.app.AppHelper.getClassroomMicroFrontEndWebUrl("")}
                ctrCls={`classroom-external-page-iframe ${this.props.ctrCls}`}/>
        )
    }
}

ClassroomExternalPageView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number.isRequired,
    initialPostMessageType: PropTypes.string.isRequired,
    onCloseIframe: PropTypes.func.isRequired,
    postMessage: PropTypes.object,
}

ClassroomExternalPageView.defaultProps = {
    postMessage: {},
}

export default ClassroomExternalPageView;

