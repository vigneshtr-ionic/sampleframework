Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentJourneyCreationSplashView = React.createClass({

    propTypes: {
        user: React.PropTypes.object,
        journeyData: React.PropTypes.object.isRequired,
        onJourneyTypeSelection: React.PropTypes.func,
        onCancel:  React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onJourneyTypeSelection: Utils.emptyFn,
            onCancel: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            journeyData: this.props.journeyData
        }
    },

    rendertileforJourney: function(journeyType, isActive, imageUrl, headerText, typeDefinition, isTileDisabled){
        var toRender = (<div key={journeyType} className={"journey-type-item {0} {1}".format(isActive ? "active" : "" , isTileDisabled? "disabled" : "")} onClick={isTileDisabled ? Utils.emptyFn :this.setJourneyType.bind(null,journeyType)}>
                        <div className={"selection-indicator"}></div>
                        <div className={"journey-type-img"}>
                            <img src={imageUrl}/>
                        </div>
                        <div className={"journey-type-desc"}>
                            <div className={"journey-type-header"}>
                                {headerText}
                            </div>
                            <div className={"journey-type-definition"}>
                                {typeDefinition}
                            </div>
                        </div>
                    </div>)
        if(isTileDisabled){
            return <SkilltronUI.util.Tooltip message={S.getLocaleText("skillDetailedView.journey.creationSplash.noPermissionToCreateJourney")} position={"bottom"} ctrCls={"no-permission-tooltip"}>
                        {toRender}
                    </SkilltronUI.util.Tooltip>
        }
        return toRender;
    },

    render: function () {
        return  <div className={"journey-creation-splash-view row v-span-viewport-below-top-bar journey-view journey-view-v2 trainer-journey"}>
                    <div className={"full-screen-header"}>
                        <SkilltronUI.util.BackNavigationControl ctrCls={"close-icon init-poisitioned-backbtn"}
                                                                onBack={this.props.onCancel}/>
                        <div className={"header-title"}>{S.getLocaleText("skillDetailedView.journey.creationSplash.journeyCreation")}</div>
                    </div>
                    <div className={"body-below-full-screen-header"}>
                        <div className={"journey-selection-msg"}> {S.getLocaleText("skillDetailedView.journey.creationSplash.journeySelectionMsg")}
                        </div>
                        <div className={"journey-typeps-ctr"}>
                            {this.rendertileforJourney(Skilltron.model.Journey.JourneyType.NORMAL, 
                                !this.state.journeyData.isAdaptiveJourney(),
                                "Images/illustrations/StandardJourney.svg",
                                S.getLocaleText("skillDetailedView.journey.creationSplash.standardJourney"),
                                S.getLocaleText("skillDetailedView.journey.creationSplash.standardJourneyDesc"),
                                !this.props.user.canCreateStandardJourneys()
                                )}
                            
                            {this.rendertileforJourney(Skilltron.model.Journey.JourneyType.PERSONALIZED, 
                                this.state.journeyData.isAdaptiveJourney(),
                                "Images/illustrations/AdaptiveJourney.svg",
                                S.getLocaleText("skillDetailedView.journey.creationSplash.personalisedJourney"),
                                S.getLocaleText("skillDetailedView.journey.creationSplash.personalisedJourneyDesc"),
                                false
                                )}
                        </div>
                        <AppButton
                            buttonLabel={S.getLocaleText("skillDetailedView.journey.creationSplash.startCreating")}
                            buttonCls="action "
                            clickHandler={this.props.onJourneyTypeSelection.bind(null,this.state.journeyData.journeyType)}/>
                    </div>
                </div>
    },

    setJourneyType: function (val) {
        var journeyData = this.state.journeyData
        journeyData.journeyType = val;
        journeyData.assignmentType =  journeyData.isAdaptiveJourney() ? Skilltron.model.Journey.AssignmentTypes.AS_I_LEARN : journeyData.assignmentType;
        this.setState({
            journeyData:journeyData
        })
    }

});
