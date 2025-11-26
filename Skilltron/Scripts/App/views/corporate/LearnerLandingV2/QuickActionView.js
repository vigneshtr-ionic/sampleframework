import { Component, PropTypes } from "react";
import React from "react/lib/React";
import LearnerLandingPageHelper from "../../../helpers/Learner/LearnerLandingPageHelper";


// Global Variabled
const allowedQuickActions = [{actionName:"pendingEvaluations",iconCls:"llp-action-centre", uniqueId: "pending-evaluation-1743606603875"},
    {actionName:"learningProgressIndicator",iconCls:"llp-learning-progress", uniqueId: "learning-progress-indicator-1743606603876"},
    {actionName:"myReportees",iconCls:"llp-mypeople", uniqueId: "my-reportees-1743606603877"},
    {actionName:"learningRecommendations",iconCls:"llp-recommendation", uniqueId: "learning-recommendations-1743606603878"},
];
class QuicActionView extends Component {
    constructor(props){
        super(props);
        this.state = {
            showToolTipFor: ""
        }
    }

    getQuickActionButtons = () => {
        const {widgetsToDisplay, user} = this.props;
        const quickActionButtons = [];
        allowedQuickActions.forEach(element => {
            if(element.actionName === "myReportees" && !user.hasReportees())
                return;
            if(widgetsToDisplay.some((type) => element.actionName.includes(type)))
                quickActionButtons.push(element);
        });
        return quickActionButtons;
    }

    onActionClick = async(action) => {
        const {navigateToFullScreenOfWidget} = this.props;
        navigateToFullScreenOfWidget(action.actionName);
    }

    checkOverflow = (e, uniqueId) => {
        const el = e.currentTarget.querySelector(".label");
        const isOverflowing = el?.scrollWidth > el?.clientWidth;
        if(isOverflowing)
            this.setState({
                showToolTipFor: uniqueId
            })
      }

    hideToolTip = () => {
        if(this.state.showToolTipFor) {
            this.setState({
                showToolTipFor: ""
            })
        }
    }

    checkAndRenderWithToolTip = (action) => {
        const { user } = this.props;
        var actionButtonCount = this.getQuickActionButtons().length
        var style = { width: `calc(100% / ${actionButtonCount})` };

        if(this.state.showToolTipFor == action.uniqueId) {
            return <SkilltronUI.util.Tooltip
                    message={LearnerLandingPageHelper.getWidgetTitle(user,action.actionName)}
                    position={"top"}
                    ctrCls={"tooltip-large-label tooltip-dark"}
                    showTooltip={true}
                    key={action.uniqueId}
                    style={style}
                    >
                    {this.renderActionItem(action)}
                </SkilltronUI.util.Tooltip>
        }
        else {
            return <div style={style}>{this.renderActionItem(action)}</div>
        }
    }

    renderActionItem = (action) => {
        const hasPendingActions = this.props.hasPendingActions();
        const { user } = this.props;

        return (<div className={`quick-action-button ${action.actionName}`}
                    onClick={() => this.onActionClick(action)}
                    onMouseOver={(e) => this.checkOverflow(e, action.uniqueId)}
                    onMouseOut={this.hideToolTip}
                    data-dz-unique-id={action.uniqueId}>
                <div className="icon-container" data-dz-unique-id={`quick-action-icon-${action.uniqueId}`}>
                    <AppIcon iconCls={action.iconCls} ctrCls="llp-icon" isNewIcon={true}/>
                </div>
                <div className="label"
                    data-dz-unique-id={`quick-action-label-${action.uniqueId}`}>
                        <span>{LearnerLandingPageHelper.getWidgetTitle(user,action.actionName)}</span>
                </div>
                {hasPendingActions && action.actionName === "pendingEvaluations"
                    && <div className="notify-icon-container">
                    <img data-dz-unique-id={`pending-notify-${action.uniqueId}`} className="notify-icon" src='Images/LearnerLanding/NotifyIconAnimated.gif' />
                </div>}
            </div>)
    }

    render () {
        const toRenderButtons = this.getQuickActionButtons();
        return (
            <div className="quick-action-buttons">
                {toRenderButtons.map((action) => (
                    this.checkAndRenderWithToolTip(action)
                ))}
            </div>
        );
    }

}

QuicActionView.propTypes = {
    user: PropTypes.object.isRequired,
    widgetsToDisplay: PropTypes.array,
    renderProps: PropTypes.any
}

QuicActionView.defaultProps = {
    widgetsToDisplay: []
}

export default QuicActionView;