Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");

SkilltronUI.view.module.ModuleDetailedView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        moduleId: React.PropTypes.number.isRequired,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object
    },

    getInitialState: function () {
        return {
            skillId: null,
            activities: null,
            skillModule: null,
            activityTypeForCreation: null,
            viewState: 1, // 1 - Activity Listing, 2 - Activity Type Selection for Add, 3 - Add Activity Form, 4 - Publishing a Module
            publishScreenMode: 1
        }
    },

    componentDidMount: function () {
        var me = this, isSkillMaster = this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
            methodName = isSkillMaster ? "getModuleWithActivities" : "getModuleWithActivitiesForLearner",
            moduleModelClass = isSkillMaster ? Skilltron.model.skill.SkillModule : Skilltron.model.skill.LearnerSkillModule,
            activityModelClass = isSkillMaster ? Skilltron.model.Activity : Skilltron.model.LearnerActivity;

        var getModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/{0}/{1}".format(methodName, this.props.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var skillModuleData = JSON.parse(data), activities = [];

                var skillModule = new moduleModelClass(skillModuleData);
                skillModuleData.activities.forEach(function (activityData) {
                    activities.push(new activityModelClass(activityData));
                });
                me.setState({
                    loadingState: activities.length === 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    skillId: skillModuleData.skillId,
                    activities: activities,
                    skillModule: skillModule
                });
            }
        });
        getModulesOperation.submitRequest();
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("moduleDetailedView.listing.fetchInProgress");
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar", message, true);
    },

    showEmptyData: function () {
        var toRender;
        if (this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
            if (this.state.viewState === 1) {
                toRender = (
                    <SkilltronUI.util.EmptyDataView ctrCls="module-detail-empty-view"
                                                    iconCls="icon-activities"
                                                    displayType={S.getLocaleText("common.activities")}
                                                    displayAddBtn={true}
                                                    onAdd={this.enterActivityTypeSelection}/>);
            } else if (this.state.viewState === 2) {
                toRender = <SkilltronUI.view.module.ActivityTypeSelector ctrCls="col-xs-12 full-height"
                                                                         onSelect={this.enterActivityAddition}
                                                                         onCancel={this.backToListing}/>;
            } else if (this.state.viewState === 3) {
                toRender = this.showActivityCreationScreen();
            }
        } else {
            toRender = (
                <SkilltronUI.util.EmptyDataView ctrCls="module-detail-empty-view"
                                                iconCls="icon-activities"
                                                displayMsg={S.getLocaleText("moduleDetailedView.listing.noActivitiesAvailable")}
                                                displayAddBtn={false}/>);
        }

        return (
            <div className="v-span-viewport-below-top-bar position-relative">
                <AppButton buttonCls="hierarchy-back-button" buttonIconCls="icon-back"
                           clickHandler={this.goUpToSkillDetailedView}/>
                {toRender}
            </div>);
    },

    showData: function () {
        var toRender = [];
        if (this.state.viewState === 1) {
            var activityListing = [], count = this.state.activities.length, totalDuration = 0;
            var isSkillMaster = this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
                canEdit = isSkillMaster && this.state.skillModule.isDraft(),
                isReopened = this.state.moduleData.isInReOpenedState();

            this.state.activities.forEach(function (activityData, i) {
                var key = "activity-{0}".format(activityData.activityId);
                if (isSkillMaster) {
                    activityListing.push(
                        <SkilltronUI.view.module.ActivityItemDisplay key={key} 
                                                                     canEdit={isSkillMaster}    
                                                                     user={this.props.user}
                                                                     isReopened={isReopened}
                                                                     canChangeActivity={this.state.skillModule.isDraft()}
                                                                     activityData={activityData}
                                                                     onDeleteActivity={this.removeActivityFromList}/>
                    );
                } else {
                    var canAccess = this.state.skillModule.canLearnerAccessActivity(i + 1, activityData, this.state.activities);
                    activityListing.push(
                        <SkilltronUI.view.module.LearnerActivityItemDisplay canAccess={canAccess} key={key}
                                                                            activityData={activityData}/>
                    );
                }
                totalDuration += activityData.getAssessedDuration(this.props.userContext);
            }, this);

            var activityListingContainer;
            if (isSkillMaster) {
                var buttons = [];
                if (canEdit) {
                    buttons.push(
                        <AppButton key={1}
                                   buttonLabel={S.getLocaleText("moduleDetailedView.addAnotherActivityButtonLabel")}
                                   buttonCls="pull-left"
                                   buttonIconCls="icon-add"
                                   clickHandler={this.enterActivityTypeSelection}/>);
                    buttons.push(
                        <AppButton key={2} buttonLabel={S.getLocaleText("moduleDetailedView.proceedPublish")}
                                   buttonCls="action pull-right"
                                   buttonIconCls="icon-join"
                                   clickHandler={this.enterPublishScreen} buttonData={1}/>);
                } else {
                    buttons.push(
                        <AppButton key={3} buttonLabel={S.getLocaleText("moduleDetailedView.editPublishSettings")}
                                   buttonCls="action"
                                   buttonIconCls="icon-settings"
                                   clickHandler={this.enterPublishScreen} buttonData={2}/>);
                }
                activityListingContainer = (
                    <div key="item-2" className="col-xs-12 col-md-offset-2 col-md-8 activities-list-container editable">
                        <SkilltronUI.view.module.ActivityListing ctrCls="activities-list"
                                                                 activities={this.state.activities}
                                                                 onQuestionMoveDown={this.moveQuestionDown}
                                                                 onQuestionMoveUp={this.moveQuestionUp}
                                                                 allowReordering={canEdit}>
                            {activityListing}
                        </SkilltronUI.view.module.ActivityListing>
                        <div className="buttons-ctr hidden-xs text-center">
                            {buttons}
                        </div>
                    </div>);
            } else {
                activityListingContainer = (
                    <div key="item-3" className="col-xs-12 col-md-offset-2 col-md-8 activities-list-container">
                        <SkilltronUI.view.module.ActivityListing ctrCls="activities-list"
                                                                 activities={this.state.activities}
                                                                 allowReordering={canEdit}>
                            {activityListing}
                        </SkilltronUI.view.module.ActivityListing>
                    </div>);
            }

            toRender.push(
                <div className="col-xs-12 panel-header" key="item-1">
                    <span className="panel-header-text">{S.getLocaleText("moduleDetailedView.listing.heading")}</span>
                    {this.getActivitiesAndDurationSummaryInfo("hidden-md hidden-lg activities-summary-info-top",
                        canEdit, totalDuration)}
                </div>
            );
            toRender.push(activityListingContainer);
            toRender.push(this.getActivitiesAndDurationSummaryInfo(
                "hidden-xs hidden-sm col-md-2 activities-summary-info-side", canEdit, totalDuration));
        } else if (this.state.viewState === 2) {
            toRender.push(
                <SkilltronUI.view.module.ActivityTypeSelector key="item-5"
                                                              ctrCls="col-xs-12 full-height"
                                                              onSelect={this.enterActivityAddition}
                                                              onCancel={this.backToListing}/>);
        } else if (this.state.viewState === 3) {
            toRender.push(this.showActivityCreationScreen());
        } else if (this.state.viewState === 4) {
            toRender.push(
                <SkilltronUI.view.module.SelfPacedModulePublishing key="item-7"
                                                                   ctrCls="col-xs-12 full-height"
                                                                   moduleToPublish={this.state.skillModule}
                                                                   viewMode={this.state.publishScreenMode}
                                                                   user={this.props.user}
                                                                   onCancel={this.backToListing}
                                                                   onPublish={this.markModuleAsPublished}/>);
        }

        return (
            <div className="row v-span-viewport-below-top-bar activities-container">
                <AppButton buttonCls="hierarchy-back-button" buttonIconCls="icon-back"
                           clickHandler={this.goUpToSkillDetailedView}/>
                {toRender}
            </div>);
    },

    goUpToSkillDetailedView: function () {
        Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.state.skillId));
    },

    getActivitiesAndDurationSummaryInfo: function (ctrCls, canEdit, totalDuration) {
        var addActivityButton = !canEdit ? "" :
            <AppButton buttonCls="icon-add-white" buttonIconCls="icon-add"
                       clickHandler={this.enterActivityTypeSelection}/>;

        return (
            <div className={ctrCls} key="item-4">
                <SkilltronUI.util.ChevronDisplay ctrCls="hidden-xs" chevronBgCls="hidden-xs hidden-sm">
                    <div className="display-info">
                        <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.activities")}
                                                        displayValue={this.state.activities.length} isLinear={true}
                                                        ctrCls="hidden-md hidden-lg" clsName="icon-activities"/>
                        <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.activities")}
                                                        displayValue={this.state.activities.length}
                                                        ctrCls="hidden-xs hidden-sm" clsName="icon-activities"/>
                        {addActivityButton}
                    </div>
                </SkilltronUI.util.ChevronDisplay>
                <SkilltronUI.util.ChevronDisplay chevronBgCls="hidden-xs hidden-sm">
                    <div className="display-info">
                        <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.minutes")}
                                                        displayValue={totalDuration} isLinear={true}
                                                        ctrCls="hidden-md hidden-lg" clsName="icon-timer"/>
                        <SkilltronUI.util.ScalarDisplay caption={S.getLocaleText("common.minutes")}
                                                        displayValue={totalDuration}
                                                        ctrCls="hidden-xs hidden-sm" clsName="icon-timer"/>
                    </div>
                </SkilltronUI.util.ChevronDisplay>
            </div>
        );
    },

    showActivityCreationScreen: function () {
        var activityOrderValues = this.state.activities.map(function (a) {
            return a.activityOrder
        });
        var maxActivityOrder = activityOrderValues.length > 0 ? Math.maxOfArray(activityOrderValues) : 0;
        var newActivity = new Skilltron.model.Activity({
            activityType: this.state.activityTypeForCreation,
            activityOrder: maxActivityOrder + 1
        });

        return <SkilltronUI.view.module.ActivityCreationHelper ctrCls="full-height" key="item-6"
                                                               moduleId={this.props.moduleId}
                                                               newActivity={newActivity} user={this.props.user}
                                                               onDesignLater={this.addActivityToList}
                                                               onCancel={this.backToListing}/>;
    },

    addActivityToList: function (activityData) {
        var activities = this.state.activities;
        activities.push(new Skilltron.model.Activity(activityData));
        this.setState({
            viewState: 1,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            activities: activities
        });
    },

    removeActivityFromList: function (activityId) {
        var activities = this.state.activities, found = false, i;
        for (i = 0; i < activities.length; i++) {
            if (activities[i].activityId === activityId) {
                found = true;
                break;
            }
        }

        if (found) {
            activities.splice(i, 1);
            this.setState({
                viewState: 1,
                loadingState: activities.length === 0 ?
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                activities: activities
            });
        }
    },

    enterActivityTypeSelection: function () {
        this.setState({
            viewState: 2
        });
    },

    enterActivityAddition: function (activityType) {
        this.setState({
            activityTypeForCreation: activityType,
            viewState: 3
        });
    },

    enterPublishScreen: function (e, mode) {
        this.setState({
            viewState: 4,
            publishScreenMode: mode
        });
    },

    backToListing: function () {
        this.setState({
            viewState: 1
        });
    },

    markModuleAsPublished: function (publishedConfiguration) {
        var publishedModule = this.state.skillModule;
        publishedModule.markPublished(publishedConfiguration);
        this.setState({
            skillModule: publishedModule,
            viewState: 1
        });
    },

    moveQuestionDown: function (fromPosition, toPosition) { // fromPosition is lesser than toPosition
        var activities = this.state.activities.map(function (activity) {
            return activity;
        });

        var removedElements = activities.splice(fromPosition, toPosition - fromPosition);
        activities.insertArrayAt(fromPosition - 1, removedElements);
        this.updateActivityOrder(activities);
    },

    moveQuestionUp: function (fromPosition, toPosition) { // fromPosition is greater than toPosition
        var activities = this.state.activities.map(function (activity) {
            return activity;
        });

        var removedElements = activities.splice(toPosition - 1, fromPosition - toPosition);
        activities.insertArrayAt(toPosition, removedElements);
        this.updateActivityOrder(activities);
    },

    updateActivityOrder: function (activities) {
        var dataToSave = [],
            me = this;

        activities.forEach(function (activity, index) {
            var orderIndex = index + 1;
            dataToSave.push({
                activityId: activity.activityId,
                activityOrder: orderIndex
            });
            activity.activityOrder = orderIndex;
        });

        this.setState({
            activities: activities
        });

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("moduleDetailedView.saveActivityOrderInProgress")});

        var saveActivityOrder = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateActivityOrdering/{1}".format(this.props.moduleId)),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        saveActivityOrder.submitRequest();
    }

});
