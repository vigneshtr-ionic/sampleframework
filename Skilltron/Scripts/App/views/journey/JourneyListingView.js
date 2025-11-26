Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.JourneyListingView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
        };
    },
    getInitialState: function () {
        return {
            journeyListing: []
        };
    },

    componentDidMount: function () {
        var me = this;
        var getJourneyDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/getJourneyListing"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var journeyListing = JSON.parse(responseText);
                if (journeyListing.length > 0) {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        journeyListing: journeyListing.map(function (journeyItem) {
                            return new Skilltron.model.Journey(journeyItem);
                        })
                    });
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            }
        });
        getJourneyDetailsOperation.submitRequest();
    },


    showFetchingMessage: function () {
        var message = "Getting your Journeys...";
        return this.getCenteredMessageDisplay("fetching-message " + this.props.ctrCls, message, true);
    },

    showEmptyData: function () {
        var heading = "My Journeys";
        return (
            <div className={"row full-height courses-view journey-listing " + this.props.ctrCls}>
                <div className={"col-xs-12 panel-header text-uppercase hidden-xs journey-header"}>
                    <div className="panel-header-text">
                        <div className="panel-heading-text">
                            <AppIcon ctrCls="panel-head-icon" iconCls="icon-skill-loading"/>
                            <span className="skill-heading" title={heading}>{heading}</span>
                            <AppButton buttonCls="learner-journey" buttonIconCls="icon-analytics"
                                       buttonLabel="Back to Skills" clickHandler={this.backToSkillsListing}/>
                        </div>
                    </div>
                </div>

                <SkilltronUI.util.EmptyDataView
                    displayMsg="You do not have any journeys defined so far."
                    iconCls="icon-lessons"
                    ctrCls="empty-journey-listing"
                    displayAddBtn={true}
                    onAdd={this.goToJourneyCreation}/>
            </div>
        );
    },

    showData: function () {
        var heading = "My Journeys";
        return (
            <div className={"row full-height courses-view journey-listing " + this.props.ctrCls}>
                <div className={"col-xs-12 panel-header text-uppercase hidden-xs "}>
                    <div className="panel-header-text">
                        <div className="panel-heading-text">
                            <AppIcon ctrCls="panel-head-icon" iconCls="icon-skill-loading"/>
                            <span className="skill-heading" title={heading}>{heading}</span>
                            <AppButton buttonCls="learner-journey" buttonIconCls="icon-analytics"
                                       buttonLabel="Back to Skills" clickHandler={this.backToSkillsListing}/>
                        </div>
                    </div>
                </div>
                <div className={"corp-learner skill-panel-container skill-panel-ctr position-relative"}>
                    <div className={"skill-list course-list "}>
                        {this.renderJourneyList()}
                    </div>
                    <AppButton buttonCls="floating-action-button" buttonIconCls="icon-add2"
                               clickHandler={this.goToJourneyCreation}/>
                </div>
            </div>
        );
    },

    backToSkillsListing: function () {
        var landingUrl = this.props.user.getProgramLandingPageUrl(0);
        Skilltron.app.AppHelper.navigateToUrl(landingUrl, true);
    },

    goToJourneyCreation: function () {
        Skilltron.app.AppHelper.navigateToUrl("/journey/");
    },

    renderJourneyList: function () {
        var me = this;
        var journeyList = this.state.journeyListing.map(function (journeyItem) {
            return (
                <li className="skill-container list-item course-item journey-item translate-with-shadow-on-hover"
                    key={journeyItem.journeyId}
                    onClick={function () {
                        me.displayJourney(journeyItem.journeyId)
                    }}>
                    <div className="journey-title">
                        {journeyItem.name}
                    </div>
                    <div
                        className={"journey-status {0}".format(journeyItem.getStatusText())}>{journeyItem.getStatusText()}</div>
                    <div className="journey-modules">{S.getLocaleText("skillDetailedView.journey.modulesCount").format(journeyItem.moduleCount)}</div>
                    <div className="journey-duration">{"{0} Days".format(journeyItem.durationDays)}</div>
                </li>
            );
        });

        return (
            <ul className="skill-list">
                {journeyList}
            </ul>
        );
    },

    displayJourney: function (journeyId) {
        Skilltron.app.AppHelper.navigateToUrl("/learnerjourney/{0}/1".format(journeyId));
    }

});
