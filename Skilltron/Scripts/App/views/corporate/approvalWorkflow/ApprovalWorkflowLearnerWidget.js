import React, { Component, PropTypes } from 'react';
import BetaTag from '../../../components/BetaTag';
import ApprovalWorkflowExternalPageView from './ApprovalWorkflowExternalPageView';
import ApprovalWorkflowPostMessageType from '../../../model/approvalWorkflow/ApprovalWorkFlowPostMessageType';
import { ApprovalWorkflowWidgetType } from '../../../model/enum/ApprovalWorkflowEnum'
class ApprovalWorkflowLearnerWidget extends Component {

    constructor(props) {
        super(props);
        this.state = {
            openIframe: props.openIframeByDefault,
            selectedPage: props.selectedPage
        }
    }

    onClickItem = (type) => {
        this.setState({
            openIframe: true,
            selectedPage: type
        })
    }

    onCloseIframe = () => {
        this.setState({
            openIframe: false,
            selectedPage: ""
        }, () => {
            this.props.onCloseApprovalWorkflow()
        })
    }

    renderWidgetItem = (type, isBeta, uniqueId) => {

        var textKey, buttonKey, iconKey
        if(type === ApprovalWorkflowWidgetType.APPROVER) {
            textKey = "requestToApprove";
            buttonKey = "takeAction";
            iconKey = "workflow-approver";
        }
        else {
            textKey = "learningRequests";
            buttonKey = "seeAll";
            iconKey = "workflow-learner";
        }

        return <div className={"feedback-item pending-assessment-feedback"}
                    onClick={() => this.onClickItem(type)}
                    data-dz-unique-id={uniqueId}>
            <div className="feedback-icon">
                <div className={"feedback-item-icon-background assessment-feedback-background approver-icon-background"}>
                    <SkilltronUI.util.SlickImage
                        ctrCls="feedback-item-icon"
                        uniqueId={`background-${uniqueId}`}
                        imageUrl={`Images/illustrations/${iconKey}.svg`}/>
                </div>
            </div>
            <div className={"category-text"} data-dz-unique-id={`${uniqueId}-label`}>
                {S.getLocaleText(`approvalWorkflow.profileDropDownOptions.${textKey}`)}
            </div>
            <div className="surveys-content-text" data-dz-unique-id={`${uniqueId}-label-tooltip`}> {S.getLocaleText(`approvalWorkflow.profileDropDownOptions.${textKey}`)}</div>
            <AppButton
                buttonLabel={S.getLocaleText(`approvalWorkflow.buttonAction.${buttonKey}`)}
                buttonCls={"provide-feedback-button"}
                clickHandler={() => this.onClickItem(type)}/>
            <div className="pending-feedback-count">
                <div className="count-text" data-dz-unique-id={`${uniqueId}-pending`}>
                    {S.getLocaleText("common.pending")}
                </div>
            </div>
            <div className="surveys-status" data-dz-unique-id={`${uniqueId}-pending-tooltip`}>
                    {S.getLocaleText("common.pending")}</div>
            {isBeta && <BetaTag tagCls="ojt-beta-tag" uniqueId={uniqueId}/>}
        </div>

    }

    renderExternalPageView = () => {
        return <ApprovalWorkflowExternalPageView
                                    user={this.props.user}
                                    userContext={this.props.userContext}
                                    initialPostMessageType={ApprovalWorkflowPostMessageType.APPROVAL_WORKFLOW_WEB_DATA_REQUEST}
                                    page={this.state.selectedPage}
                                    onCloseIframe={this.onCloseIframe}
                                    />
    }

    render() {
        const {pendingRequestForApprover, pendingRequestForLearner, user, isDashboardView, widgetType = "" } = this.props;
        const {openIframe} = this.state;
        const approvalConfig = user.getApprovalWorkflowConfig();
        const isBeta = approvalConfig?.isBeta || false;
        return (
            <div className={"approver-list-container"}>
                {!!pendingRequestForApprover && (!isDashboardView || widgetType === ApprovalWorkflowWidgetType.APPROVER)
                    && this.renderWidgetItem(ApprovalWorkflowWidgetType.APPROVER, isBeta, "approver-1743653027809")}
                {!!pendingRequestForLearner && (!isDashboardView || widgetType === ApprovalWorkflowWidgetType.LEARNER)
                    && this.renderWidgetItem(ApprovalWorkflowWidgetType.LEARNER, isBeta, "learner-1743653027800")}
                {openIframe && this.renderExternalPageView()}
            </div>

        )
    }
}


ApprovalWorkflowLearnerWidget.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number,
    pendingRequestForApprover: PropTypes.bool,
    pendingRequestForLearner: PropTypes.bool,
    openIframeByDefault: PropTypes.bool,
    selectedPage: PropTypes.string,
    onCloseApprovalWorkflow: PropTypes.func
}

ApprovalWorkflowLearnerWidget.defaultProps = {
    pendingRequestForApprover: false,
    pendingRequestForLearner: false,
    openIframeByDefault: false,
    selectedPage: "",
    onCloseApprovalWorkflow: Utils.emptyFn
}

export default ApprovalWorkflowLearnerWidget;