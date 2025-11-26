Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.SelfpacedModuleContentManager = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        moduleData: React.PropTypes.object,
        skillId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onPublishModule: React.PropTypes.func,
        onPublishBtnClick: React.PropTypes.func,
        canEdit: React.PropTypes.bool,
        onReopen: React.PropTypes.func,
        activities: React.PropTypes.array,
        onActivityUpdate: React.PropTypes.func,
        loadingState: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            onPublishModule: Utils.emptyFn,
            canEdit: true,
            onReopen: Utils.emptyFn,
            onActivityUpdate: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Module Sections, 2 - Activity Category Selection , 3 - Activity Creation, 4 - Activity Detail
            engagementType: 1,
            activityType: null,
            defaultToAnalyticsMode: false,
            onPublishBtnClick: Utils.emptyFn,
            showReopenConfirmationPopup: false,
            updateKey: new Date().valueOf()
        }
    },


    componentDidMount: function () {
        this.setState({
            loadingState: this.props.loadingState
        });
    },


    showEmptyData: function () {
        if (this.state.viewState === 2) {
            return <div
                className={"col-xs-12 col-md-8 col-md-offset-2 col-xs-12 data-input-form class-room-view classroom-engage-container selfpaced-engage-container"}>
                {this.showActivitySelectionScreen()}
            </div>
        } else if (this.state.viewState === 3) {
            return <div
                className={"col-xs-12 col-md-8 col-md-offset-2 col-xs-12 data-input-form class-room-view classroom-engage-container selfpaced-engage-container"}>
                {this.showActivityCreationScreen()}
            </div>
        }

        var activities = "";
        if (this.props.activities.length === 0) {
            activities = (
                <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                iconCls="icon-modules"
                                                displayType={S.getLocaleText("common.activities")}
                                                displayAddBtn={this.props.user.canAddSelfPacedModules() && this.props.canEdit}
                                                onAdd={this.showActivityCategorySelection}/>);
        } else {
            activities = <div className="  activities-list-container ">
                {this.renderModuleSections()}
            </div>;
        }

        return <div
            className={"col-xs-12 col-md-8 col-md-offset-2 classroom-creation data-input-form classroom-engage-container selfpaced-engage-container"}>
            {activities}
            {this.checkAndDisplayModuleReopenConfirmation()}
        </div>;
    },

    showFetchingMessage: function () {
        var infoFetchMessage = S.getLocaleText("moduleDetailedView.listing.fetchInProgress").format(this.props.moduleData.name);
        return <SkilltronUI.util.EmptyDataView
            ctrCls="col-xs-12 class-room-view classroom-engage-container selfpaced-engage-container"
            iconCls="icon-module2"
            displayMsg={infoFetchMessage}
            displayAddBtn={false}/>;
    },

    showData: function () {
        var ctrCls = "col-xs-12 col-md-8 col-md-offset-2 classroom-creation data-input-form classroom-engage-container selfpaced-engage-container",
            toRender = "", confirmationOverlay = this.checkAndDisplayModuleReopenConfirmation();
        if (this.props.activities.length === 0) {
            return (
                <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                iconCls="icon-modules"
                                                displayType={S.getLocaleText("common.activities")}
                                                displayAddBtn={this.props.user.canAddSelfPacedModules() && this.props.canEdit}
                                                onAdd={this.showActivityCategorySelection}/>);
        }
        if (this.state.viewState === 1) {
            toRender = <div className="activities-view">
                {this.renderModuleSections()}
            </div>
        } else if (this.state.viewState === 2) {
            ctrCls += "activity-selection";
            toRender = this.showActivitySelectionScreen();
        } else if (this.state.viewState === 3) {
            ctrCls += "activity-creation";
            toRender = this.showActivityCreationScreen();
        } else if (this.state.viewState === 4) {
            ctrCls = "col-xs-12 classroom-creation selfpaced-engage-container classroom-engage-container activity-detail";
            if (this.state.selectedActivity && this.state.selectedActivity.activityType !== Skilltron.model.Activity.ActivityTypes.ASSIGNMENT && this.state.selectedActivity.activityType !== Skilltron.model.Activity.ActivityTypes.QUIZ) {
                ctrCls = "col-xs-8 col-xs-offset-2 classroom-creation selfpaced-engage-container classroom-engage-container activity-detail";
            }

            toRender = this.showActivityDetail();
        }
        return <div
            className={ctrCls} key={this.state.updateKey}>
            {toRender}
            {/*{activityCreationBtns}*/}
            {this.renderPublishBtn()}
            {confirmationOverlay}
        </div>;
    },

    renderPublishBtn: function () {
        var publishBtn = "", activityAddBtn = "";
        if (!this.props.canEdit) {
            return "";
        } else {
            if (!this.props.moduleData.isDraft()) {
                if (this.props.user.canPublishSelfPacedModules()) {
                    publishBtn = <AppButton buttonLabel={S.getLocaleText("skillDetailedView.reopen")}
                                            buttonCls="classroom-main-btn"
                                            buttonIconCls="icon-edit"
                                            buttonData={1}
                                            clickHandler={this.triggerModuleReOpenConfirmation}/>;

                }
            } else {
                activityAddBtn = <AppButton buttonLabel={"Add Activity"} buttonCls="classroom-main-btn"
                                            buttonIconCls="icon-add2"
                                            clickHandler={this.showActivityCategorySelection}/>;
                if (this.props.activities.length > 0) {
                    if (this.props.moduleData.isInReOpenedState() && this.props.user.canPublishSelfPacedModules()) {
                        var validationTip = "", areActivitiesAreValid = this.areActivitiesValid();
                        if (!areActivitiesAreValid) {
                            validationTip = S.getLocaleText("skillDetailedView.creation.activityValidationToolTip");
                        }
                        publishBtn = <AppButton buttonLabel={S.getLocaleText("moduleDetailedView.proceedRepublish")}
                                                buttonCls="classroom-main-btn"
                                                buttonIconCls="icon-publish"
                                                buttonData={1}
                                                toolTipText={validationTip}
                                                disabled={!areActivitiesAreValid}
                                                clickHandler={this.rePublishModule}/>;
                    }

                }
            }
        }

        return <div className={"button-container text-center creation-btns highlighted"}>
            {activityAddBtn}
            {publishBtn}
        </div>;
    },

    triggerModuleReOpenConfirmation: function () {
        this.setState({
            showReopenConfirmationPopup: true
        });
    },

    hideModuleReopenConfirmation: function (e) {
        e.stopPropagation();
        this.setState({
            showReopenConfirmationPopup: false
        });
    },

    proceedModuleReopen: function (e) {
        e.stopPropagation();
        this.setState({
            showReopenConfirmationPopup: false
        });
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.moduleReopenInProgress")});
        var moduleId = this.props.moduleData.moduleId;
        var me = this;
        var moduleData = this.props.moduleData;
        var deleteModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/reopen/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                if (result) {
                    moduleData.setState(Skilltron.model.skill.SkillModule.States.REOPENED);
                    me.setState({
                        moduleData: moduleData
                    }, function () {
                        me.props.onReopen();
                    });
                }
            }
        });
        deleteModuleOperation.submitRequest();


    },

    checkAndDisplayModuleReopenConfirmation: function () {
        if (!this.state.showReopenConfirmationPopup) {
            return "";
        }
        return (
            <SkilltronUI.util.LocalizedOverlay>
                <div className="confirmation-alert">
                    <div className="module-buttons-container">
                        <div className="heading-text">
                            {S.getLocaleText("skillDetailedView.reopenModuleConfirmationText")}
                        </div>
                        <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.proceedModuleReopen}/>
                        <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.hideModuleReopenConfirmation}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },


    rePublishModule: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("moduleDetailedView.modulepublish.republishing")});
        var republishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/rePublish/{1}".format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var moduleData = me.props.moduleData;
                var publishConfig = {
                    moduleDueDate: moduleData.moduleDueDate,
                    autoPublish: moduleData.autoPublish,
                    preRequisiteModules: moduleData.preRequisiteModules,
                    moduleRemedials: moduleData.moduleRemedials
                };
                me.props.onPublish(publishConfig);
            }
        });
        republishModuleOperation.submitRequest();
    },

    markModuleAsPublished: function (publishedConfiguration) {
        var publishedModule = this.props.moduleData;
        publishedModule.markPublished(publishedConfiguration);
    },

    goToPublish: function (e, viewMode) {
        this.props.onPublishBtnClick(viewMode)
    },

    backToListing: function () {
        this.setState({
            viewState: 1
        });
    },

    showActivitySelectionScreen: function () {
        return <SkilltronUI.view.module.ActivityTypeSelector key="item-5"
                                                             user={this.props.user}
                                                             ctrCls="col-xs-12 full-height type-selector"
                                                             onSelect={this.enterActivityAddition}
                                                             onCancel={this.backToListing}/>;
    },

    showActivityCreationScreen: function () {
        var activityOrderValues = this.props.activities.map(function (a) {
            return a.activityOrder
        });
        var maxActivityOrder = activityOrderValues.length > 0 ? Math.maxOfArray(activityOrderValues) : 0;
        var newActivity = new Skilltron.model.Activity({
            activityType: this.state.activityType,
            activityOrder: maxActivityOrder + 1
        });

        return <SkilltronUI.view.module.ActivityCreationHelper ctrCls="full-height" key="item-6"
                                                               moduleId={this.props.moduleData.moduleId}
                                                               onDesignNow={this.addActivityToListAndOpen}
                                                               newActivity={newActivity} user={this.props.user}
                                                               onDesignLater={this.addActivityToList}
                                                               onCancel={this.backToListing}/>;
    },

    addActivityToList: function (activityData, onUpdate) {
        onUpdate = onUpdate || Utils.emptyFn;

        var activities = this.props.activities;
        activities.push(activityData);
        var me = this;
        var callBack = function () {
            me.props.onActivityUpdate(activities, (onUpdate === Utils.emptyFn));
            onUpdate.call(me);
        };
        if (onUpdate === Utils.emptyFn) {
            this.setState({
                viewState: 1,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            }, function () {
                callBack();
            });
        } else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            }, function () {
                callBack();
            });
        }
    },

    addActivityToListAndOpen: function (activityData) {
        this.addActivityToList(activityData, function () {
            this.openActivityDetail(activityData);
        });
    },

    removeActivityFromList: function (activityId) {
        var activities = this.props.activities;
        var removedActivity = activities.findAndRemove(function (a) {
            return a.activityId === activityId;
        });
        if (removedActivity) {
            this.setState({
                viewState: 1
            }, function () {
                this.props.onActivityUpdate(activities, true);
                if (activities.length === 0) {
                    this.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            });
        }
    },

    renderModuleSections: function () {
        var activitiesList = this.getActivitiesUnderSection();
        var sectionHeading = "Activities", btnText = "Add Activity";

        return (<div className="pre-module-container classroom-section">
            <div className={"col-xs-12 activities-list-container"}>
                {activitiesList}
            </div>
        </div>);
    },

    getActivitiesUnderSection: function () {
        var activitiesList = [], activities = this.props.activities,
            isSkillMaster = this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
            activitiesCls = (this.props.moduleData.isDraft() && !isReopened) ? "" : "not-editable",
            canEdit = ((isSkillMaster && this.props.moduleData.isDraft() && this.props.user.canAddSelfPacedModules()) && this.props.canEdit);
        var disableCls = (this.props.canEdit) ? "" : "disable-edit";
        var isReopened = this.props.moduleData.isInReOpenedState();
        if (activities.length > 0) {
            activities.forEach(function (activityData, i) {
                var key = "activity-{0}".format(activityData.activityId);
                activitiesList.push(
                    <SkilltronUI.view.module.ActivityItemDisplay key={key}
                                                                 user={this.props.user}
                                                                 editable={canEdit}
                                                                 ctrlCls={disableCls}
                                                                 isReopened={isReopened}
                                                                 index={i + 1}
                                                                 activityData={activityData}
                                                                 onBack={this.backToListing}
                                                                 onActivitySelection={this.openActivityDetail}
                                                                 onDeleteActivity={this.removeActivityFromList}/>
                );
            }, this);
        }
        return <SkilltronUI.view.module.ActivityListing
            uiStateId={this.state.programId + "-" + this.state.skillId + "-" + this.props.moduleId + "-" + "activities-list"}
            ctrCls={"activities-list " + activitiesCls} ref="listing"
            activities={this.props.activities}
            onQuestionMoveDown={this.moveActivityDown}
            onQuestionMoveUp={this.moveActivityUp}
            allowReordering={canEdit}>
            {activitiesList}
        </SkilltronUI.view.module.ActivityListing>;
    },

    moveActivityDown: function (fromPosition, toPosition) { // fromPosition is lesser than toPosition
        var activities = this.props.activities.map(function (activity) {
            return activity;
        });

        var removedElements = activities.splice(fromPosition, toPosition - fromPosition);
        activities.insertArrayAt(fromPosition - 1, removedElements);
        this.updateActivityOrder(activities);
    },

    moveActivityUp: function (fromPosition, toPosition) { // fromPosition is greater than toPosition
        var activities = this.props.activities.map(function (activity) {
            return activity;
        });

        var removedElements = activities.splice(toPosition - 1, fromPosition - toPosition);
        activities.insertArrayAt(toPosition, removedElements);
        this.updateActivityOrder(activities);
    },

    updateActivityOrder: function (activities) {
        var dataToSave = [];
        activities.forEach(function (activity, index) {
            var orderIndex = index + 1;
            dataToSave.push({
                activityId: activity.activityId,
                activityOrder: orderIndex
            });
            activity.activityOrder = orderIndex;
        });

        this.setState({}, function () {
            this.props.onActivityUpdate(activities, true);
        });

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.updateActivityOrderingInProgress")});
        var saveActivityOrder = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateActivityOrdering/{1}".format(this.props.moduleData.moduleId)),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        saveActivityOrder.submitRequest();
    },

    showActivityDetail: function () {
        /*var activityDetail = <SkilltronUI.view.ActivityViewHelper ctrCls="full-height"
                                                                  onDone={this.proceedToCloseActivity}
                                                                  user={this.props.user}
                                                                  defaultToAnalyticsMode={this.state.defaultToAnalyticsMode}
                                                                  onCancel={this.backToListing}
                                                                  subjectId={this.props.skillId}
                                                                  activityData={this.state.selectedActivity}
                                                                  userContext={this.props.userContext}/>;
         if (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ) {*/
        return <SkilltronUI.util.LocalizedOverlay ctrCls={"activity-display"}>
            <SkilltronUI.view.ActivityViewHelper ctrCls="full-height"
                                                 onDone={this.proceedToCloseActivity}
                                                 user={this.props.user}
                                                 defaultToAnalyticsMode={this.state.defaultToAnalyticsMode}
                                                 onCancel={this.backToListing}
                                                 subjectId={this.props.skillId}
                                                 activityData={this.state.selectedActivity}
                                                 moduleStatus={this.props.moduleData.state}
                                                 moduleType={this.props.moduleData.moduleType}
                                                 moduleId={this.props.moduleData.moduleId}
                                                 userContext={this.props.userContext}/>
        </SkilltronUI.util.LocalizedOverlay>;
        //}
        //return activityDetail;
    },

    proceedToCloseActivity: function (activityInfo) {
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            throw "Need to Implement Learner part";
        } else { // SkillMaster
            var activities = this.props.activities;
            var activityToUpdate = activities.find(function (a) {
                return a.activityId === this.state.selectedActivity.activityId;
            }, this);
            if (!this.props.moduleData.isDraft()) {
                if (activityInfo) {
                    if (activityInfo.metaInformation) {
                        activityToUpdate.setMetaInformation(activityInfo.metaInformation);
                    }
                    if (activityInfo.estimatedDuration) {
                        activityToUpdate.setEstimatedDuration(activityInfo.estimatedDuration);
                    }
                    if (typeof activityInfo.isMandatory !== "undefined") {
                        activityToUpdate.setIsMandatory(activityInfo.isMandatory);
                    }
                    // } else {
                    //     activityToUpdate.setVolume(activityVolume);
                }
                this.props.onActivityUpdate(activities, true);
                this.backToListing();
            } else {
                if (activityInfo) {
                    if (activityInfo.activityVolume)
                        activityToUpdate.setVolume(activityInfo.activityVolume);
                    if (activityInfo.metaInformation) {
                        activityToUpdate.setMetaInformation(activityInfo.metaInformation);
                    }
                    if (activityInfo.estimatedDuration) {
                        activityToUpdate.setEstimatedDuration(activityInfo.estimatedDuration);
                    }
                    if (typeof activityInfo.isMandatory !== "undefined") {
                        activityToUpdate.setIsMandatory(activityInfo.isMandatory);
                    }
                    if (typeof activityInfo.isActivityValid !== "undefined") {
                        activityToUpdate.setValid(activityInfo.isActivityValid);
                    }
                    // } else {
                    //     activityToUpdate.setVolume(activityVolume);
                }
                this.props.onActivityUpdate(activities, true);
                this.backToListing();
            }
        }
    },

    showActivityCategorySelection: function (e) {
        e.stopPropagation();
        this.setState({
            viewState: 2
        });
    },

    enterActivityAddition: function (activityType) {
        this.setState({
            viewState: 3,
            activityType: activityType
        });
    },

    openActivityDetail: function (selectedActivity, defaultAnalyticsMode) {
        this.setState({
            viewState: 4,
            selectedActivity: selectedActivity,
            defaultToAnalyticsMode: defaultAnalyticsMode
        });
    },

    getActivitiesUnderModule: function () {
        var me = this;
        var getActivitiesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getModuleWithActivities/{0}/{1}"
                .format(this.props.moduleData.moduleId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var activities = [], responseData = JSON.parse(data);
                var skillPermissionIds = responseData.userSkillRoleInfo.permissions.map(function (p) {
                    return p.permissionId;
                });
                me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                responseData.activities.forEach(function (activity) {
                    activities.push(new Skilltron.model.Activity(activity));
                });
                me.setState({
                    loadingState: (activities.length > 0) ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    updateKey: new Date().valueOf()
                });
            }
        });
        getActivitiesOperation.submitRequest();
    },

    areActivitiesValid: function () {
        var allValid = true;
        this.props.activities.forEach(function (a) {
            allValid = allValid && a.isActivityValid();
        });
        return allValid;
    }
});
