import { Component, PropTypes } from "react";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

class JourneyItemProgressView extends Component {
    constructor(props) {
        super(props);
        this.state = {
            showToolTip: false
        }
    }

    checkOverflow = (e) => {
        const el = e.target.querySelector('.journey-name')
        const isOverflowing = el?.scrollHeight > el?.clientHeight;
        if(isOverflowing)
            this.setState({
                showToolTip: true
            })
    }

    hideToolTip = () => {
        if(this.state.showToolTip) {
            this.setState({
                showToolTip: false
            })
        }
    }

    renderJourneyName = () => {
        const { journey } = this.props; 
        if(this.state.showToolTip) {
            return <SkilltronUI.util.Tooltip
                    message={journey.name}
                    position={"bottom"}
                    ctrCls={"tooltip-large-label tooltip-dark journey-name-ellipse"}
                    showTooltip={true}
                    > 
                    <div className="journey-name" data-dz-unique-id={`${this.getUniqueId()}-journey-name`}>{journey.name}</div>
                </SkilltronUI.util.Tooltip>
        }
        else {
            return <div className="journey-name" data-dz-unique-id={`${this.getUniqueId()}-journey-name`}>{journey.name}</div>
        }
    }


    render() {
        const { journey, onJourneySelect, isJourneySelected } = this.props;
        const progressStyle = {width: `calc(100% - ${journey.completedPercentage}%)`};
        if(journey.completedPercentage == 0) {
            progressStyle['border-radius'] = '6px';
        }
        return (
            <div className={`journey-progress-item ${isJourneySelected ? "selected" : ""}`} 
                    onClick={() => onJourneySelect(journey.journeyId)}
                    onMouseOver={(e) => this.checkOverflow(e)}
                    onMouseLeave={this.hideToolTip}>
                {this.renderJourneyName()}
                <div className="journey-type" data-dz-unique-id={`${this.getUniqueId()}-journey-type`}>{journey.getTagForJourneyType()}</div>
                <div className="journey-progress-bar">
                    <div className="journey-progress-percentage" style={progressStyle} data-dz-unique-id={`${this.getUniqueId()}-journey-progress-bar`}>
                        {"{0}%".format(journey.completedPercentage)}
                    </div>
                </div>
            </div>
        )
    }

    getUniqueId = () => {
        return `journey-item-progress-view-1743655693346-${this.props.journey.journeyId}`
    }
}

JourneyItemProgressView.propTypes = {
    user: PropTypes.object.isRequired,
    journey: PropTypes.object,
    isJourneySelected:PropTypes.bool,
    onJourneySelect: PropTypes.func
}

JourneyItemProgressView.defaultProps = {
    journey: {},
    isJourneySelected: false,
    onJourneySelect: Utils.emptyFn
}

export default withUniqueId(JourneyItemProgressView);
