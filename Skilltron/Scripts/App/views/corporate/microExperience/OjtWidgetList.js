import React, {Component, PropTypes} from "react";
import MicroExperienceExternalPageView from "./MicroExperienceExternalPageView";
import MICRO_EXPERIENCE_POST_MESSAGE_TYPE from "../../../model/microExperience/MicroExperiencePostMessageType";
import OJT_TYPE from "../../../model/microExperience/OjtType";
import BetaTag from "../../../components/BetaTag";

class OjtWidgetList extends Component {

    constructor(props) {
        super(props);
        this.state = {
            openIframe: false,
            selectedOjtType: null
        }
    }

    onClickItem = (ojtType) => {
        this.setState({
            openIframe: true,
            selectedOjtType: ojtType
        })
    }

    closeMicroExperience = () => {
        this.setState({
            openIframe: false,
            selectedOjtType: null
        })
    }

    renderExternalPageView = () => {
        const {openIframe, selectedOjtType} = this.state;
        const {user, userContext} = this.props;
        if (openIframe) {
            return (
                <MicroExperienceExternalPageView
                    user={user}
                    userContext={userContext}
                    initialPostMessageType={MICRO_EXPERIENCE_POST_MESSAGE_TYPE.OJT_LIST_LEARNER}
                    postMessage={{ojtType: selectedOjtType}}
                    onCloseIframe={this.closeMicroExperience}
                    uniqueId="otj-external-page-1750058001235"
                />
            )
        }
    }

    renderWidgetItem = (ojtItem, isBeta, uniqueId) => {
        const {count, ojtType} = ojtItem
        const textKey = ojtType === OJT_TYPE.TAKE ? "ojtAttendTitle" : "ojtConductTitle"
        const buttonKey = ojtType === OJT_TYPE.TAKE ? "viewOJT" : "startOJT"
        return <div className={"feedback-item pending-assessment-feedback"}
                    onClick={() => this.onClickItem(ojtType)}
                    data-dz-unique-id={uniqueId}>
            <div className="feedback-icon">
                <div className={"feedback-item-icon-background assessment-feedback-background ojt-icon-background"}>
                    <SkilltronUI.util.SlickImage
                        ctrCls="feedback-item-icon"
                        uniqueId={`background-${uniqueId}`}
                        imageUrl={"Images/illustrations/ojt-learner.svg"}/>
                </div>
            </div>
            <div className={"category-text"} data-dz-unique-id={`${uniqueId}-label`}>
                {S.getLocaleText(`microExperiences.${textKey}`)}
            </div>
            <div className="surveys-content-text" data-dz-unique-id={`${uniqueId}-label-tooltip`}>{S.getLocaleText(`microExperiences.${textKey}`)}</div>
            <AppButton
                buttonLabel={S.getLocaleText(`microExperiences.${buttonKey}`)}
                buttonCls={"provide-feedback-button"}
                clickHandler={() => this.onClickItem(ojtType)}/>
                <div className="surveys-button" data-dz-unique-id={`${uniqueId}-feedback-tooltip`}>{S.getLocaleText(`microExperiences.${buttonKey}`)}</div>
            <div className="pending-feedback-count">
                <div className="count-text" data-dz-unique-id={`${uniqueId}-pending`}>
                    {S.getLocaleText("corpLandPageView.myEvaluationFeedback.pending").format(count)}
                </div>
            </div>
            <div className="surveys-status" data-dz-unique-id={`${uniqueId}-pending-tooltip`}>
                {S.getLocaleText("corpLandPageView.myEvaluationFeedback.pending").format(count)}
            </div>
            {isBeta && <BetaTag tagCls="ojt-beta-tag" uniqueId={uniqueId}/>}
        </div>
    }

    render() {
        const {ojtTakeItem, ojtConductItem, user, ojtTypeToRender, isDashboardView} = this.props;
        const {openIframe} = this.state;
        const ojtConfig = user.getOjtConfig();
        const isBeta = ojtConfig?.isBeta || false;
        return (
            <div className={"ojt-list-container"}>
                {!!ojtTakeItem && (!isDashboardView || (ojtTypeToRender && ojtTypeToRender === OJT_TYPE.TAKE)) && this.renderWidgetItem(ojtTakeItem, isBeta, "ojt-take-item-1743652954826")}
                {!!ojtConductItem && (!isDashboardView || (ojtTypeToRender && ojtTypeToRender === OJT_TYPE.CONDUCT)) && this.renderWidgetItem(ojtConductItem, isBeta, "ojt-conduct-item-1743652954827")}
                {openIframe && this.renderExternalPageView()}
            </div>
        )
    }
}

OjtWidgetList.propTypes = {
    user: PropTypes.object,
    userContext: PropTypes.number,
    ojtTakeItem: PropTypes.object,
    ojtConductItem: PropTypes.object
};
export default OjtWidgetList;
