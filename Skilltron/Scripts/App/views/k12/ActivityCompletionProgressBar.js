Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.ActivityCompletionProgressBar = React.createClass({
    propTypes: {
        completionCount: React.PropTypes.number.isRequired,
        totalCount: React.PropTypes.number.isRequired,
        identifier: React.PropTypes.string.isRequired,
        progressColor:React.PropTypes.string,
        onClickHandler:React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            progressColor: "#999",
            completionCount:0,
            totalCount:1,
            onClickHandler:Utils.emptyFn,
            ctrCls:""
        };
    },
    componentWillReceiveProps: function (nextProps) {
        if(this.props.completionCount !== nextProps.completionCount){
            this.state.progressBar.animate(nextProps.completionCount / nextProps.totalCount);
        }
    },
    componentDidMount: function () {
        var progressBar = new ProgressBar.Line("#learner-completion-{0}".format(this.props.identifier), {
            trailColor: '#ffffff',
            color: this.props.progressColor,
            strokeWidth: 5,
            trailWidth: 5,
            duration: 500
        });

        progressBar.animate(this.props.completionCount / this.props.totalCount);
        this.setState({
            progressBar: progressBar
        });
    },

    render: function () {
        return (
            <div className={"progress-bar-container "+this.props.ctrCls} onClick={this.onProgressbarClicked}>
                <AppIcon ctrCls="progress-icon icon-correct" iconCls="icon-correct" />
                <div className="progress-section">
                    <div className="text-center learner-completion-text">{S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.completionCount").format(this.props.completionCount)}</div>
                    <span id={"learner-completion-{0}".format(this.props.identifier)} className="learner-completion-bar" />
                </div>
            </div>);
    },
    onProgressbarClicked: function(e){
        this.props.onClickHandler(e);
    }

});
