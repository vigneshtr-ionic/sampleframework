import React from 'react';
import moment from 'moment';
class AiSummaryView extends React.Component{

    constructor(props) {
        super(props);
    }

    render(){
        const {summary, generatedOn} = this.props;

        return (
            <div className="ai-summary">
                {this.props.showGeneratedOn && <div className='generated-on-summary'>
                    {S.getLocaleText("exploreView.moduleDetailedPopup.generatedOn")
                        .format(moment(generatedOn).format(Skilltron.app.StaticDataHelper.getReportDateFormatWithoutTime()))}
                </div>}
                <div className="module-description ai-summary-description" dangerouslySetInnerHTML={{__html: summary.sanitizeForXSS()}}/>
                {/* <div className="ai-summary-rating">
                    <div className="ai-summary-rating-message">{S.getLocaleText("exploreView.moduleDetailedPopup.aiRatingMessage")}</div>
                    <div className="ai-rating-container">
                        <div className="ai-rating-icon-container active">
                            <AppIcon isNewIcon={true} iconCls={'thumps-up'} ctrCls={'tab-ai-icon'}/>
                        </div>
                        <div className="ai-rating-icon-container">
                            <AppIcon isNewIcon={true} iconCls={'thumps-down'} ctrCls={'tab-ai-icon'}/>
                        </div>
                    </div>
                </div> */}
            </div>
        );
    }
}

AiSummaryView.propTypes={
    summary: React.PropTypes.string,
    generatedOn: React.PropTypes.string,
    showGeneratedOn: React.PropTypes.bool,
}

AiSummaryView.defaultProps={
    summary: '',
    generatedOn: '',
    showGeneratedOn: false,
}

export default AiSummaryView;