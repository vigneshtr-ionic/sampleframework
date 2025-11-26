Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LearnerJourneyContainer = React.createClass({
    propTypes: {
        journeyCollection: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            journeyCollection: []
        };
    },
    render: function () {
        var learnerName = this.props.journeyCollection[0].learnerName;
        var journeyCollection = [];
        if (!!this.props.journeyCollection[0].learnerImageUrl) {
            imageElement = (<SkilltronUI.util.SlickImage ctrCls="name-thumbnail"
                                                         imageUrl={this.props.journeyCollection[0].learnerImageUrl}/>);
        } else {
            var initials = Skilltron.model.User.getProfileAlias(learnerName);
            imageElement = (
                <div className="round-thumbnail large-thumbnail name-thumbnail">
                    <div className="thumbnail-name">{initials}</div>
                </div>
            );
        }

        this.props.journeyCollection.forEach(function (journeyItem) {
            var idapRibbon = "";
            if (journeyItem.journeyMetaData !== "") {
                idapRibbon = (
                    <div className="ribbon-box">
                        <div className="ribbon-text">
                            {"IDAP"}
                        </div>
                    </div>);
            }
            if (journeyItem.getJourneyStatus() !== Skilltron.model.Journey.Status.DRAFT) {
                journeyCollection.push(
                    <li className="skill-container course-item journey-item translate-with-shadow-on-hover"
                        onClick={function () {
                            journeyItem.goToJourney()
                        }}>
                        {idapRibbon}
                        <div className="journey-title">
                            {journeyItem.name}
                        </div>
                        <div
                            className={"journey-status {0}".format(journeyItem.getStatusText())}>{journeyItem.getStatusText()}</div>
                        <div className="journey-modules">{"{0} {1}".format(journeyItem.moduleCount, S.getLocaleText("common.modules"))}</div>
                        <div className="journey-duration">{"{0} Days".format(journeyItem.durationDays)}</div>
                        {this.getJourneyCompletionPercentage(journeyItem)}
                    </li>
                );
            }
        }, this);

        return (
            <ul className="reportee-container">
                <div className="learner-profile-container">
                    {imageElement}
                    <div>{learnerName}</div>
                </div>
                {journeyCollection}
            </ul>
        );
    },

    getJourneyCompletionPercentage: function (journeyItem) {
        if (journeyItem.isJourneyApproved()) {

            return (
                <div
                    className="journey-duration">{"{0}% Completed".format(Math.round(journeyItem.getCompletionPercentage() * 100) / 100)}</div>
            );
        }
        return "";
    }


});
