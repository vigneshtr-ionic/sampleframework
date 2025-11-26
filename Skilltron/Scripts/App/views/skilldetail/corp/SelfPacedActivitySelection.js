Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.corp");

SkilltronUI.view.skilldetail.corp.SelfPacedActivitySelection = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        moduleData: React.PropTypes.object,
        onActivitySelectionConfirmation: React.PropTypes.func,
        onCancel: React.PropTypes.func,
        showHeader: React.PropTypes.bool,
        displayCombo: React.PropTypes.bool,
        onModuleEdit: React.PropTypes.func,
        onImport: React.PropTypes.func
    },
    getDefaultProps: function () {
        return {
            showHeader: false,
            onCancel: Utils.emptyFn,
            onModuleEdit: Utils.emptyFn,
            onActivitySelectionConfirmation: Utils.emptyFn,
            displayCombo: false,
            onImport: Utils.emptyFn
        };
    },
    getInitialState: function () {
        return {
            viewState: 0,
            selectionType: 1,
            selectedActivityType: 0,
            displayComboCreation: this.props.displayCombo,
            combos: [],
            activeComboIndex: null,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,//Required for WidgetScrollMixin
            itemCountPerRow: 0,
            availableWidth: 0,
            currentTab: 1
        }
    },
    componentDidMount: function () {
        var combos = Skilltron.model.Activity.getPreDefinedActivityTemplatesForCorp(this.props.user.isFlashCardFeatureEnabled());
        this.setState({
            combos: combos
        });
    },

    selectTab: function (selectedTab) {
        this.setState({
            currentTab: selectedTab
        });
    },

    render: function () {
        var moduleTypeNameAndDetail = this.getCurrentModuleTypeAndDetail();
        var availableActivitySelectionTypes = [S.getLocaleText("moduleDetailedView.activitySelectionTabs.singleActivity"),S.getLocaleText("moduleDetailedView.activitySelectionTabs.comboActivity")]; 
        var tabs = availableActivitySelectionTypes.map(function (tabType, index) {
            return {
                name: tabType,
                ctrCls: "learner-journey-tab",
                active: this.state.currentTab === index + 1,
                iconCls: "",
                data: index + 1
            };
        },this)
        return (
            <div className="selfpaced-activity-selection corp-activity-selection">
                <div className="activity-selection-container container text-center">
                    <div className="activity-selection-message">
                        {S.getLocaleText("moduleDetailedView.activitySelection.title").format(moduleTypeNameAndDetail.typeName)}
                    </div>
                    <TabbedComponent ctrCls={"landing-page-tab-switcher new-tabs-container"}
                             tabs={tabs}
                             onTabSelection={this.selectTab}/>
                    <AppButton buttonCls={"create-combo-button"} 
                        buttonLabel={"moduleDetailedView.createComboButtonLabel"} 
                        clickHandler={this.createOwnCombo}/>
                    <div className="activity-selection-options-container">
                        {
                            this.state.currentTab === 1
                                ?this.renderActivityListForSingleType()
                                :this.renderActivityListForMultiType()
                        }
                        <div className={"action-buttons text-center"}>
                            {this.props.moduleData.activities.length > 0 && <AppButton buttonCls={"close-icon secondary-button"}
                                                                                    key={"button-1"}
                                                                                    buttonLabel={"common.cancelButton"}
                                                                                    clickHandler={this.cancelActivitySelection}/>}
                            <AppButton buttonLabel="skillDetailedView.creation.importActivitiesBtnLabel"
                                    buttonCls="add-activity-btn secondary-button"
                                    clickHandler={this.props.onImport.bind(null,true)}/>
                            <AppButton buttonCls={"filled-button"}
                                    key={"button-2"}
                                    disabled={!this.canProceed()}
                                    buttonLabel={"common.nextButton"}
                                    clickHandler={this.onActivitySelectionConfirmation}/>
                        </div>
                    </div>
                </div>
                {this.renderCustomComboCreationWithOverlay()}
            </div>
        )
    },

    cancelActivitySelection: function () {
        this.props.onCancel(this.refs.navBackButton);
    },

    canProceed: function () {
        var canProceed = false;
        if (this.state.selectionType === 1) {
            canProceed = (this.state.selectedActivityType !== 0);
        } else {
            canProceed = (this.state.activeComboIndex !== null);
        }
        return canProceed;
    },

    onCustomComboConfirmation: function (activities) {
        this.closeComboCreation();
        this.props.onActivitySelectionConfirmation(activities);
    },

    onActivitySelectionConfirmation: function () {
        if (this.state.selectionType === 1) {
            var selectedActivity = Skilltron.model.Activity.ActivityTypeDefinitions.find(function (activity) {
                return activity.activityType === this.state.selectedActivityType;
            }, this);
            var activities = [new Skilltron.model.Activity({
                name: selectedActivity.title,
                activityType: selectedActivity.activityType,
                isConsumed:false,
                contentLanguage: this.props.user.getDefaultLanguage()
            })];
            this.props.onActivitySelectionConfirmation(activities);
        } else {
            var selectedCombo = this.state.combos[this.state.activeComboIndex].activities;
            this.props.onActivitySelectionConfirmation(selectedCombo.map(function (activity) {
                return new Skilltron.model.Activity({
                    name: activity.title,
                    activityType: activity.activityType,
                    isConsumed:false,
                    contentLanguage: this.props.user.getDefaultLanguage()
                });
            }));
        }
    },

    handleActivitySelectionType: function (selectionType) {
        this.setState({
            selectedActivityType: (selectionType.value !== 1) ? 0 : this.state.selectedActivityType,
            activeComboIndex: (selectionType.value !== 2) ? null : this.state.activeComboIndex,
            selectionType: selectionType.value
        });
    },

    displayComboCreation: function () {
        this.setState({
            displayComboCreation: true
        });
    },
    closeComboCreation: function () {
        this.setState({
            displayComboCreation: false
        }, function () {
            if (this.props.displayCombo) {
                this.props.onCancel();
            }
        });
    },
    renderCustomComboCreationWithOverlay: function () {
        var toRender = "";
        if (this.state.displayComboCreation) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay ">
                    <SkilltronUI.view.skilldetail.corp.SelfPacedActivityComboSelection
                        user={this.props.user}
                        activities={Skilltron.model.Activity.ActivityTypeDefinitions}
                        isDraggable={!this.props.displayCombo}
                        onSelection={this.onCustomComboConfirmation}
                        activityCardRenderer={this.renderActivityCard}
                        onClose={this.closeComboCreation}/>
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
        return toRender;
    },
    renderActivityListForSingleType: function () {
        var activityCards = this.getActivityCardsToRender();
        return (
            <div className="single-activity-module-list activity-type-listing">
                <Scrollbars>
                    <div className="activity-listing-container select-activity" ref="activityListing">
                        {activityCards}
                    </div>
                </Scrollbars>
            </div>
        );
    },
    renderActivityListForMultiType: function () {
        var comboCards = this.renderComboCards();
        return (
            <div className="multi-activity-module-list activity-type-listing">
                <Scrollbars>
                    <div className="activity-listing-container select-activity" ref="activityListing">
                        {comboCards}
                    </div>
                </Scrollbars>
            </div>
        );
    },
    createOwnCombo: function () {
        this.handleActivitySelectionType({value: 2});
        this.setState({
            displayComboCreation: true
        });
    },
    renderComboCards: function () {
        var createComboToRender = [];
        var combosToRender = this.state.combos.map(function (combo, index) {
            return this.renderActivitySetCard(combo, index)
        }, this);

        return (
             <div className="combo-cards-listing">
                {createComboToRender.concat(combosToRender)}
             </div> 
        )
    },
    getActivityCardsToRender: function () {
        var activities = Skilltron.model.Activity.ActivityTypeDefinitions;
        
        if(!this.props.user.isFlashCardFeatureEnabled()){
            activities = activities.filter(function(activity){
                return activity.activityType != Skilltron.model.Activity.ActivityTypes.FLASHCARD
            })
        }
        if(!this.props.user.isQuizV2Enabled()){
            activities = activities.filter(function(activity){
                return activity.activityType != Skilltron.model.Activity.ActivityTypes.QUIZ_V2
            })
        }
        var activityCardsToRender = activities.map(function (activity) {
            return this.renderActivityCard(activity, activity.activityType);
        }, this);
        return activityCardsToRender;
    },
    renderActivitySetCard: function (combo, index) {
        var activeClass = this.state.activeComboIndex === index ? "active" : "";
        return (
            <div key={index} className={"combo-activity-card {0}".format(activeClass)}
                 onClick={this.setActiveCombo.bind(null, index)}>
                <div className="ordered-activity-container">
                    {this.renderActivityCombo(combo.activities)}
                </div>
                <div className="order-activity-description">
                    {combo.description}
                </div>
            </div>
        )
    },
    setActiveCombo: function (index) {
        this.setState({
            selectionType: 2,
            selectedActivityType: null,
            activeComboIndex: index
        });
    },
    renderActivityCombo: function (combo) {
        var renderActivity = function (activity, key){ 
            return (
                <li className={"activity-item"} key={key}>
                    <div className="activity-icon-container">
                        <div className="combo-activity-label">{activity.title}</div>
                        <AppIcon ctrCls="combo-activity-icon" iconCls={activity.iconCls}
                                 isNewIcon={activity.isNewIcon}/>
                    </div>
                    <div className="plus-icon">+</div>
                </li>
            )
        }

        var activities = combo.map(function (activity, index) {
            return renderActivity(activity, index);
        })
        return (
            <ul className="recommend-activity-combo">
                {activities}
            </ul>
        )
    },
    renderActivityCard: function (activity, key) {
        var isCardActive = this.state.selectedActivityType === activity.activityType;
        return (<SkilltronUI.view.skilldetail.corp.SelfPacedActivityCard
            key={key}
            user={this.props.user}
            activityData={activity}
            isActive={isCardActive}
            renderTickOnActive={true}
            onClick={this.setSelectedActivity.bind(null, activity)}
        />);
    },
    setSelectedActivity: function (activity) {
        this.handleActivitySelectionType({value: 1});
        this.setState({
            selectionType: 1,
            activeComboIndex: null,
            selectedActivityType: activity.activityType
        })
    },
    clearActivitySelection: function (e) {
        e.stopPropagation();
        this.setState({
            selectedActivityType: 0
        });
    },

    getCurrentModuleTypeAndDetail: function () {
        var moduleTypesAndDetail = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
        return moduleTypesAndDetail.find(function (moduleTypeAndDetail) {
            return moduleTypeAndDetail.moduleType === this.props.moduleData.moduleType;
        }, this);
    }
});
