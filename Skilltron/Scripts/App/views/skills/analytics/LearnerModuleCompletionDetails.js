Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.LearnerModuleCompletionDetails = React.createClass({
    propTypes: {
        completionData: React.PropTypes.array.isRequired
    },

    render: function () {
        var completionRecords = [], allPercentages = [];

        var getMyRank = function (percentageToRank) {
            var allPercentagesAboveMe = allPercentages.filter(function (value) {
                return value > percentageToRank;
            });
            return (allPercentagesAboveMe.length === 0) ? 1 : allPercentagesAboveMe.length + 1;
        };

        this.props.completionData.forEach(function (completionRecord, i) {
            var myPercentage = completionRecord.getCompletionPercentage();
            allPercentages.push(myPercentage);

            completionRecords.push(
                <li className="data-row" key={i}>
                    <div className="data-item col-xs-6">{"{0} {1}".format(completionRecord.firstName, completionRecord.lastName)}</div>
                    <div className="data-item col-xs-3 text-center">{myPercentage}</div>
                    <div className="data-item col-xs-3 text-center">{getMyRank(myPercentage)}</div>
                </li>
            );
        });

        return (
            <div className="col-xs-12 col-md-offset-2 col-md-8 col-lg-offset-3 col-lg-6 learner-module-completion-ctr">
                <div className="header-row">
                    <div className="header-item col-xs-6">{S.getLocaleText("skillsView.analytics.listheaders.learner")}</div>
                    <div className="header-item col-xs-3 text-center">{S.getLocaleText("skillsView.analytics.listheaders.completionPercentage")}</div>
                    <div className="header-item col-xs-3 text-center">{S.getLocaleText("skillsView.analytics.listheaders.ranking")}</div>
                </div>
                <ul className="learner-module-completion-list">
                    {completionRecords}
                </ul>
            </div>
        );
    }

});
