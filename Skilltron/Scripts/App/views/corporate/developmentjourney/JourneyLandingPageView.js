Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.JourneyLandingPageView = React.createClass({

    propsTypes: {
        journeyId: React.PropTypes.number.isRequired,
        user: React.PropTypes.object,
        changeUserContext: React.PropTypes.func
    },

    getInitialState: function(){
        return{
            journeyData: null
        }
    },

    render: function(){
        return <div className="journey-view-page">
            {this.renderHeader()}
            <div className="journey-preview my-development-plan-widget">
            <SkilltronUI.view.corporate.developmentjourney.LearnerJourneysWidgetView journeyIdToPreview ={this.props.journeyId} 
                                                                                    isFullScreen={true}
                                                                                    accordionState={this.props.journeyId} 
                                                                                    backToLanding={this.backToLanding}
                                                                                    changeUserContext={this.props.changeUserContext}
                                                                                    user={this.props.user}/>
            </div>
        </div>
    },

    renderHeader: function () {    
        var pageConfig = this.props.user.getLearnerLandingPageConfiguration();
        var learnerPageWidgets = (pageConfig.default || pageConfig).widgets || [];
        var journeyWidgetConfig = learnerPageWidgets.find(function (widget) {
            return widget.componentId === "developmentPlan";
        });

        var journeyWidgetTitle = Skilltron.app.TerminologyHelper.curateTerms(Skilltron.model.CorporateWidgetIdentifiers.getWidgetTextForCurrentLocale(journeyWidgetConfig, "title"));
        return (<div className={"full-screen-header bread-crumb"} key={"container-journey" + this.props.journeyId}>
                <SkilltronUI.util.BackNavigationControl ref={"navBackButton"} ctrCls={"init-poisitioned-backbtn"}/>
                <div className={" source current element " }>
                    {journeyWidgetTitle}
                </div>
            </div>);
    },

    backToLanding: function () {
        this.refs.navBackButton.goBack(null, null, true);
    },

}) 