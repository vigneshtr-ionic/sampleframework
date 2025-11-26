Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

SkilltronUI.view.corporate.skills.CompetencyBarScaleItem = React.createClass({
    propTypes:{
        ctrCls: React.PropTypes.string,
        currentCompetencyLevel: React.PropTypes.number,
        isLoading: React.PropTypes.bool,
        completionPercentage: React.PropTypes.number,
    },

    getDefaultProps: function(){
        return{
            ctrCls:""
        }
    },

    getInitialState: function () {
        return {
            tooltipStyles: {}
        }
    },

    componentDidUpdate : function(prevProps) {
        if(prevProps !== this.props){
            var containerAllignment, arrowAllignment;
            if(this.props.completionPercentage < 40){
                containerAllignment = 100;
                arrowAllignment = 0.4 * this.props.completionPercentage;
            }
            else{
                arrowAllignment = 0.6 * this.props.completionPercentage;
                containerAllignment = 100 - 0.167*(this.props.completionPercentage - 40);
            }
            var tooltipStyles = {
                "containerAllignment" : `${containerAllignment}%` , 
                "arrowAllignment" : `${arrowAllignment}%`      
            }
            this.setState({
                tooltipStyles: tooltipStyles
            })
        }
    },

    render: function(){
        if(this.props.isLoading){
            return null;
        }
        return <div className={`competency-bar-scale ${this.props.ctrCls}`}>
        <div className="competency-level-indicator">
            <div className="competency-level-indicator-text">{S.getLocaleText("common.level").format(this.props.currentCompetencyLevel)}</div>
            <div className="competency-level-indicator-text">{S.getLocaleText("common.level").format(this.props.currentCompetencyLevel +1)}</div>
        </div>
        <div className="competency-tooltip-container">
            <div style={{ width: `${this.props.completionPercentage}%`, display: "flex" }}>
                <SkilltronUI.util.Tooltip
                    message={`${this.props.completionPercentage}%`}
                    position={"top"}
                    ctrCls={`competency-progress-tooltip`}
                    containerStyles={this.state.tooltipStyles}
                    >
                    <div
                        className={'competency-progress-bar'}
                    >
                    </div>
                </SkilltronUI.util.Tooltip>
            </div>
        </div>
    </div>
    }
})

