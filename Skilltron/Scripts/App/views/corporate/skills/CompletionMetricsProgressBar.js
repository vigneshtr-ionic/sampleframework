Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

SkilltronUI.view.corporate.skills.CompletionMetricsProgressBar = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        completionMetricsDetails: React.PropTypes.object,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            completionMetricsDetails: [],
        };
    },

    getInitialState: function () {
        return {};
    },

    componentDidUpdate: function (prevProps) {},

    render: function () {
        if (this.props.isLoading) {
            return null;
        }
        var { completedAssessmentsCount = 0, pendingAssessmentsCount = 0 } =
            this.props.completionMetricsDetails;
        var sliderPercentage =
            (completedAssessmentsCount * 100) /
            (completedAssessmentsCount + pendingAssessmentsCount);

        return (
            <div className="completion-metrics-tile-progressbar-container">
                <div className="completion-metrics-tile-progressbar-background"></div>
                <div
                    className="completion-metrics-tile-progressbar-value"
                    style={{ width: `${sliderPercentage}%` }}
                ></div>
            </div>
        );
    },
});
