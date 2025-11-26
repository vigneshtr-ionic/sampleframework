Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.JourneyListingViewForManager = React.createClass({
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
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/getJourneysForManager"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var journeyListing = JSON.parse(responseText);
                if(journeyListing.length > 0){
                    var journeyElements = journeyListing.map(function (journeyItem) {
                        return new Skilltron.model.ManagerJourney(journeyItem);
                    });

                    var groupedJourney = journeyElements.groupBy(function (journeyItem) {
                        return journeyItem.learnerName;
                    });
                    var isAnyNonDraftLearnerPresent = false;
                    groupedJourney.forEach(function (groupedJourneyItem,i) {
                        groupedJourneyItem.values.forEach(function(journeyItem){
                            if(!isAnyNonDraftLearnerPresent && journeyItem.getJourneyStatus() !== Skilltron.model.Journey.Status.DRAFT){
                                isAnyNonDraftLearnerPresent = true;
                            }
                        });
                    });


                    me.setState({
                        loadingState: (isAnyNonDraftLearnerPresent) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        journeyListing:journeyElements
                    });
                }else{
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }

            }
        });
        getJourneyDetailsOperation.submitRequest();
    },


    showFetchingMessage: function () {
        var message = S.getLocaleText("skillDetailedView.journey.gettingJourneyOfReportees");
        return this.getCenteredMessageDisplay("fetching-message " + this.props.ctrCls, message, true);
    },

    showEmptyData: function () {
        return (
            <div className={"row full-height courses-view journey-listing " + this.props.ctrCls}>
                <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("skillDetailedView.journey.noJourneyDefinedForReportees")}
                    iconCls="icon-lessons"
                    ctrCls="empty-journey-listing"
                    displayAddBtn={false}
                    />
            </div>
        );
    },

    showData:function()  {
        var heading = "My Journeys";
        var groupedJourney = this.state.journeyListing.groupBy(function (journeyItem) {
            return journeyItem.learnerName;
        });

        var learnerCollection = [];
        groupedJourney.forEach(function (groupedJourneyItem,i) {

            var hasNonDraftJourneys = false;
            groupedJourneyItem.values.forEach(function(journeyItem){
                hasNonDraftJourneys = (hasNonDraftJourneys || journeyItem.getJourneyStatus() !== Skilltron.model.Journey.Status.DRAFT);
            });

            if(hasNonDraftJourneys){
                // if user have non draft journeys
                learnerCollection.push(
                    <SkilltronUI.view.LearnerJourneyContainer key={i}
                        journeyCollection = {groupedJourneyItem.values}/>
                )
            }
        });
        return (
            <ul className={"{0} journey-reportee-container".format(this.props.ctrCls)}>
                {learnerCollection}
            </ul>
        );
    }
});
