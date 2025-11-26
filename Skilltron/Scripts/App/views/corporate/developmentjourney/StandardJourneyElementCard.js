import { Component, PropTypes } from "react";
import withJourneyelementCard from "../../../components/hoc/journeyelementCard/withJourneyelementCard";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

class StandardJourneyElementCard extends Component {
    constructor(props) {
        super(props);
    }


    renderStartedCompletedData = () => {
        const { enrolledOn, completedOn } = this.props.element
        return <div className="started-completed-date"> 
            {
                enrolledOn ? <div className="data-detail">
                    <div className="date-header" data-dz-unique-id={`${this.getUniqueId()}-started-on-header`}>
                        {S.getLocaleText("skillDetailedView.journey.startedOn")}
                    </div>
                    <div className="date-value" data-dz-unique-id={`${this.getUniqueId()}-started-on-value`}>
                        {moment(enrolledOn).format("Do MMM, YYYY")}
                    </div>
                    </div> : ""
            }
            {
                completedOn ? <div className="data-detail">
                <div className="date-header" data-dz-unique-id={`${this.getUniqueId()}-completed-on-header`}>
                    {S.getLocaleText("skillDetailedView.journey.completedOn")}
                </div>
                <div className="date-value" data-dz-unique-id={`${this.getUniqueId()}-completed-on-value`}>
                    {moment(completedOn).format("Do MMM, YYYY")}
                </div>
                </div> : ""
            }
        </div>
    }

    getUniqueId = () => {
        const { moduleId, ojtId, moduleType, mandatoryId } = this.props.element
        return `standard-journey-element-card-1743656023704-${ moduleId || ojtId || mandatoryId }-${moduleType}`
    }

    render() {

        const { inStyle, onClickModule, isLocked, element, getDetailByModuleType, isExpired } = this.props;
        const { name, moduleType, estimatedTime, moduleImageUrl, completionPercentage } = element;
        const isReopened = element?.moduleState === Skilltron.model.skill.SkillModule.States.REOPENED ||  element?.isReopened;
        
        const progressBarStyle = {width: `calc(100% - ${completionPercentage}%)`}

        return (
            <div className={`standard-journey-element ${isLocked || isReopened ? "is-locked" : ""}`}
                onClick={(!isLocked && !isReopened && !isExpired) ? onClickModule : Utils.emptyFn}
                style={inStyle}>
                <div className="element-name" data-dz-unique-id={`${this.getUniqueId()}-element-name`}>
                    {name}
                </div>
                <div className="element-type-details">
                    <div className={`element-tag ${moduleType == "endOfSurvey" ? "end-of-survey" : ""}`} 
                        data-dz-unique-id={`${this.getUniqueId()}-element-tag`}>
                        {getDetailByModuleType(moduleType)}
                    </div>
                    {estimatedTime > 0 && <div className="element-estimate-time" data-dz-unique-id={`${this.getUniqueId()}-element-estimate-time`}>
                        <AppIcon ctrCls="" iconCls="icon-time-clock" isNewIcon={true} />
                        {Date.formatToHumanizedText((estimatedTime || 0) * 60)}
                    </div>}
                </div>
                {completionPercentage >= 0 && <div className="completion-status-bar">
                    <div className="pending-progress" data-dz-unique-id={`${this.getUniqueId()}-element-pending-progress`} style={progressBarStyle}></div>
                </div>}
                {this.renderStartedCompletedData()}
                <div className="element-image" data-dz-unique-id={`${this.getUniqueId()}-element-image`} style={{"background-image": "url({0})".format(moduleImageUrl)}}>
                </div>
                {(isLocked || isReopened || isExpired)
                        && <div className="locked-overlay" data-dz-unique-id={`${this.getUniqueId()}-locked-overlay`}>
                            <div className="locked-label" data-dz-unique-id={`${this.getUniqueId()}-locked-label`}>
                                <AppIcon iconCls="icon-journey-locked" isNewIcon={true}/>
                                {S.getLocaleText(`skillDetailedView.journey.${isLocked ? 'lockedLabel' : isExpired ? 'expiredLabel' : 'reopenedLabel'}`)}
                            </div>
                        </div>}
                <div className="navigator-icon" data-dz-unique-id={`${this.getUniqueId()}-navigator-icon`}>
                    <AppIcon iconCls="icon-journey-element-navigate" isNewIcon={true}/>
                </div>
            </div>
        )
    }
}


StandardJourneyElementCard.propTypes = {
    user: PropTypes.object.isRequired,
    inStyle: PropTypes.object,
    onClickModule: PropTypes.func,
    isLocked: PropTypes.bool,
    element: PropTypes.object,
    isExpired: PropTypes.false
}

StandardJourneyElementCard.defaultProps = {
    inStyle: {},
    onClickModule: Utils.emptyFn,
    isLocked: false,
    element: {},
    isExpired: false
}

export default withJourneyelementCard(withUniqueId(StandardJourneyElementCard));
