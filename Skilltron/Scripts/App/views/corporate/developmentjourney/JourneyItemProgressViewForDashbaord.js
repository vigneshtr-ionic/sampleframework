import { Component, PropTypes } from "react";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

class JourneyItemProgressViewForDashbaord extends Component {
    constructor(props) {
        super(props);
    }

    renderTabForJourneyTypes = () => {
        return this.props.journey.getTagForJourneyType().split('->').map((journeyType) => {
            return (<div className="journey-tag-type" 
                    data-dz-unique-id={`${this.getUniqueId()}-journey-type-${journeyType.trim().toLowerCase()}`}>
                {journeyType.trim()}
            </div>)
        })
    }

    render()  {
        const { journey, onJourneySelect, isJourneySelected } = this.props;
        const { name, journeyId, completedPercentage } = journey;
        const progressStyle = {width :`${completedPercentage}%`}
        return <div className={`journey-progress-item ${isJourneySelected ? "journey-selected" : ''}`} onClick={() => onJourneySelect(journeyId)}>
            <div className="journey-name" data-dz-unique-id={`${this.getUniqueId()}-journey-name`}>
                {name}
            </div>
            <div className="second-bar">
                <div className="journey-progress-bar">
                    <div className="completed-percent-bar" data-dz-unique-id={`${this.getUniqueId()}-journey-progress-bar`} style={progressStyle}></div>
                </div>
                <span className="completion-percent" data-dz-unique-id={`${this.getUniqueId()}-journey-percent`}>{completedPercentage}%</span>
                {this.renderTabForJourneyTypes()}
            </div>
        </div>
    }

    getUniqueId = () => {
        const { journeyId } = this.props.journey
        return `journey-item-progress-1743655693345-${journeyId}`
    }
}

JourneyItemProgressViewForDashbaord.propTypes = {
    user: PropTypes.object.isRequired,
    journey: PropTypes.object,
    isJourneySelected:PropTypes.bool,
    onJourneySelect: PropTypes.func
}

JourneyItemProgressViewForDashbaord.defaultProps = {
    journey: {},
    isJourneySelected: false,
    onJourneySelect: Utils.emptyFn
}

export default withUniqueId(JourneyItemProgressViewForDashbaord);