Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.HomeActivityCompletionProgressBar = React.createClass({
    propTypes: {
        completionCount: React.PropTypes.number.isRequired,
        totalCount: React.PropTypes.number.isRequired,
        identifier: React.PropTypes.string.isRequired,
        progressColor:React.PropTypes.string,
        onClickHandler:React.PropTypes.func,
        prefixName:React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            progressColor: "green",
            completionCount:0,
            totalCount:1,
            onClickHandler:Utils.emptyFn,
            ctrCls:"",
            prefixName:""
        };
    },
    getInitialState(){
        return {
            progressBar:null
        }
    },
    componentWillReceiveProps: function (nextProps) {
        if(this.props.completionCount !== nextProps.completionCount && this.state.progressBar){
            this.state.progressBar.animate(nextProps.completionCount / nextProps.totalCount);
        }
    },
    componentDidMount: function () {
        if(this.props.totalCount > 0 && this.props.completionCount > 0 && this.props.completionCount < this.props.totalCount) {
            var progressBar = new ProgressBar.Line("#learner-completion-{0}".format(this.props.identifier), {
                trailColor: '#eee',
                color: this.props.progressColor,
                strokeWidth: 3,
                trailWidth: 3,
                duration: 500
            });

            progressBar.animate(this.props.completionCount / this.props.totalCount);
            this.setState({
                progressBar: progressBar
            });
        }
    },

    render: function () {
        var attendanceText = "", attendanceClass = "", progressBarHtml ="";
        if(this.props.totalCount > 0){
            if(this.props.completionCount === 0){
                if(this.props.totalCount > 1){
                    attendanceText = "Yet to start any of the {0} activities".format(this.props.totalCount);
                }
                else{
                    attendanceText = "Yet to start the activity";
                }
                attendanceClass = "not-completed";
            }
           else if(this.props.completionCount === this.props.totalCount){
                if(this.props.totalCount > 1) {
                    attendanceText = "Completed all the {0} activities".format(this.props.totalCount);
                }
                else{
                    attendanceText = "Completed the activity";
                }
                attendanceClass = "completed";
            } else {
                var completionPercent = parseInt((this.props.completionCount / this.props.totalCount) * 100);
                attendanceText =  "{0} % (Completed {1} of {2} activities)".format(completionPercent, this.props.completionCount, this.props.totalCount);
                progressBarHtml =  <span id={"learner-completion-{0}".format(this.props.identifier)} className="learner-completion-bar" />;
            }
        }
        return (
            <div className={"progress-bar-container "+this.props.ctrCls} onClick={this.onProgressbarClicked}>
                <div className="progress-section">
                    {progressBarHtml}
                    <div className={"learner-completion-text " + attendanceClass} >{attendanceText}</div>
                </div>
            </div>);
    },
    onProgressbarClicked: function(e){
        this.props.onClickHandler(e);
    }

});
