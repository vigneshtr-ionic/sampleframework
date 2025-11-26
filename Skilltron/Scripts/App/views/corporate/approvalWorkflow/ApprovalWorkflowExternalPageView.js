import React, { Component, PropTypes } from "react";
import ApprovalWorkflowPostMessageType from "../../../model/approvalWorkflow/ApprovalWorkFlowPostMessageType";


class ApprovalWorkflowExternalPageView extends Component{

    constructor(props) {
        super(props);
        this.approvalWorkflowWebRef = null;

        this.state = {
            showParticleLoader: false
        }
    }

    componentDidMount() {
       
        if(this.props.showParticleLoader) {
            this.setState({
                showParticleLoader: true
            })
        }
        else {
            const text = S.getLocaleText("common.loading");
            Skilltron.app.AppHelper.showLoadingMask({text});
        }
    }

    canPreviewUserDetails = () => {
        const { user, userContext } = this.props;
        return Skilltron.model.User.isTeacher(userContext) || Skilltron.model.User.isAdministrator(userContext) || user.toShowUserDetailsForApprovalWorkflow();
    }

    onMessageReceive = (data) =>{
        const { initialPostMessageType, postMessage, user, onCloseIframe }  = this.props;
        const themeColor = LogoLoader.getLogoConfig().themeColor;
        const isBeta = true;
        switch (data?.type){
            case ApprovalWorkflowPostMessageType.APPROVAL_WORKFLOW_WEB_LOADED:
                this.approvalWorkflowWebRef.sendMessage({
                    type: initialPostMessageType,
                    message: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: { userId: user.userId, dbPointer: user.dbPointer, userName : user.userName, displayName: user.firstName + ' ' + user.lastName },
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronAPIUrl: Skilltron.app.AppHelper.getServerUrl(""),
                        approvalWorkflowAPIUrl: Skilltron.app.AppHelper.getApprovalWorkflowAPIUrl(""),
                        themeColor: themeColor,
                        showBetaTag: isBeta,
                        canPreviewUserDetails: this.canPreviewUserDetails(),
                        ...postMessage
                    }
                })
                Skilltron.app.AppHelper.hideLoadingMask();
                if(this.state.showParticleLoader) {
                    this.setState({
                        showParticleLoader: false
                    })
                }
                if(this.props.encodedData){
                    Skilltron.app.AppHelper.replaceUrl(`/workflow/approval-actions/${this.props.encodedData}`, true);
                }

            break;
            case ApprovalWorkflowPostMessageType.CLOSE_IFRAME:
                onCloseIframe();
            break;
            case ApprovalWorkflowPostMessageType.OPEN_REPORTHUB_IN_NEW_TAB:
                window.open("{0}/#!{1}".format(window.location.origin, "/reportHub"));
            break;
            case ApprovalWorkflowPostMessageType.OPEN_REPORTHUB:
                Skilltron.app.AppHelper.navigateToUrl('/reportHub');
            break;
            case ApprovalWorkflowPostMessageType.TRIGGER_FEATURE_FEEDBACK:
                const { url } = data?.message;
                Skilltron.app.AppHelper.triggerFeatureFeedbackEvent(url);
            break;
        }
    }

    render() {
        const pageUrl = Skilltron.app.AppHelper.getApprovalWorkflowWebUrl("#!/"+ this.props.page)
        return <div className={"external-page-frame approval-workflow-frame-ctr " + this.props.containerCtrCls}>
            {this.state.showParticleLoader 
                    && <div className="text-center center-message">
                            <div className="loading-spinner"/>
                            <br/>
                            {S.getLocaleText("common.loading")}
                        </div>
                }
            <SkilltronUI.view.admin.ExternalPageView
                ctrCls={"{0} {1}".format(this.props.ctrCls, this.state.showParticleLoader ? "hide" : "")}
                user={this.props.user}
                ref={ref => this.approvalWorkflowWebRef = ref}
                onMessageReceive={this.onMessageReceive}
                pageUrl={pageUrl}
            />
        </div>
    }

}

ApprovalWorkflowExternalPageView.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number.isRequired,
    initialPostMessageType: PropTypes.string.isRequired,
    onCloseIframe: PropTypes.func.isRequired,
    postMessage: PropTypes.object,
    page: PropTypes.string,
    ctrCls: PropTypes.string,
    containerCtrCls: PropTypes.string,
    showParticleLoader: PropTypes.bool,
    encodedData: PropTypes.string
}

ApprovalWorkflowExternalPageView.defaultProps = {
    postMessage: {},
    page: "",
    ctrCls: "",
    containerCtrCls: "",
    showParticleLoader: false,
    encodedData: ""
}

export default ApprovalWorkflowExternalPageView;