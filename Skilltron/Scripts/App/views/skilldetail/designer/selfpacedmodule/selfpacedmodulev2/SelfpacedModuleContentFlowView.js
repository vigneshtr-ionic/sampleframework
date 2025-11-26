import CorporateUserConfirmationAlertV2 from "../../../../../components/CorporateUserConfirmationAlertV2";
import getErrorMessage from "../../../../../errors/baseErrorCode";
import { canChangeActivityOrder } from "../../../../../helpers/ActivityHelper";
import { TrainerSearchTabsV2 } from "../../../../../model/enum/TrainerSearchTabsV2";
import QuizUIMfeWeb from "../../../../activity/quizV2/QuizUIMfeWeb";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.designer");

SkilltronUI.view.skilldetail.designer.SelfpacedModuleContentFlowView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        moduleData: React.PropTypes.any,
        skillId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onActivitiesFetchCompleted: React.PropTypes.func,
        onActivitySelection: React.PropTypes.func,
        canEdit: React.PropTypes.bool,
        onStateUpdate: React.PropTypes.func,
        onSurveyEdit: React.PropTypes.func,
        loadingState: React.PropTypes.number,
        backToModulesListing: React.PropTypes.func,
        onModuleEdit: React.PropTypes.func,
        onShowActivitySelection: React.PropTypes.func,
        fetchingEvaluationDetail: React.PropTypes.bool,
        isSurveyAvailableWithQuestion: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            canEdit: false,
            onSurveyEdit: Utils.emptyFn,
            backToModulesListing: Utils.emptyFn,
            onModuleEdit: Utils.emptyFn,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            fetchingEvaluationDetail: false,
            isSurveyAvailableWithQuestion: false
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Activities Listing, 2 - Activity Type Selection, 3 - Import Activities
            activities: this.props.moduleData.activities,
            activitiesListUpdateKey: new Date().valueOf(),
            activitiesImportUpdateKey: new Date().valueOf(),
            showActivityInJourneyAlert: false,
            selectedActivities: [],
            inputSearchtext: '',
        };
    },

    componentDidMount: function () {
        Skilltron.app.AppHelper.bind("appflow:activitychosen", this.updateActivityData, this);
        this.setState({
            activities: this.props.moduleData.activities,
            loadingState: this.props.loadingState
        });
        window.addEventListener("open-card-details", this.openItemClicked);
        window.addEventListener("on-search",this.triggerNewSearch.bind(this));
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("appflow:activitychosen", this.updateActivityData, this);
        Skilltron.app.StaticDataHelper.setDataInCache("selectedActivityCollection", []);
        window.removeEventListener("open-card-details", this.openItemClicked);
        window.removeEventListener("on-search",this.triggerNewSearch.bind(this));
    },

    triggerNewSearch: function (e) {
        this.setState({
            inputSearchtext: e.detail.term
        })
    },

    openItemClicked:function(e){
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.loading")
        });
        if(e.detail.type == 1) this.getModuleDetails(e.detail.id)
        else if (e.detail.type == 2 ) this.getArtefactDetails(e.detail.id)
    },

    getModuleDetails: function (moduleId) {
        var me = this;
        var getModuleDetailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var moduleData = new Skilltron.model.skill.SkillModule(JSON.parse(data));
                moduleData.activities = [];
                moduleData.discoverabilityData.moduleTags = moduleData.discoverabilityData.moduleTags.map(function (moduleTag) {
                    moduleTag.value = moduleTag.tagId, moduleTag.label = moduleTag.tagName;
                    return moduleTag;
                });
                me.showContentDetails(moduleData);
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        getModuleDetailOperation.submitRequest();
    },

    getArtefactDetails :  function (moduleId) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
        var getSharedModule = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var responseData = JSON.parse(data);
                var moduleData = new Skilltron.model.ArtifactModule.getArtifactModuleData(responseData);
                moduleData.shareLink = null;
                me.showContentDetails(moduleData);
            }
        });
        getSharedModule.submitRequest();
    },

    showContentDetails: function(moduleData) {
        var me = this;
        const isLearner = Skilltron.model.User.isLearner(this.props.userContext);
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                        enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                        onModuleOpen={me.openModule.bind(null,moduleData)}
                        isJourneyMode={false}
                        userContext={me.props.userContext}
                        includeFiltersInResponse={true}
                        hideEnrollBtn={true}
                        user={me.props.user}
                        toAllowActivitySelection={true}
                        isLearnerSearchView = {isLearner}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    openModule: function (module) {
        if(module.isArtifact()) {
            Skilltron.app.AppHelper.openArtifact(module, Skilltron.model.Artifact.ViewSource.CEREBRO_SEARCH, true);
        }
        else{
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(module.moduleId));
        }
    },

    updateActivityData: function (activityData) {
        Skilltron.app.StaticDataHelper.setDataInCache("selectedActivityCollection", activityData);
        this.setState({
            activitiesImportUpdateKey: new Date().valueOf()
        })
    },

    getModuleActivities: function () {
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
                    activities: activities,
                    loadingState: (activities.length > 0) ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                }, function () {
                    me.props.onActivitiesFetchCompleted(activities);
                });
            }
        });
        getActivitiesOperation.submitRequest();
    },

    showFetchingMessage: function () {
        var infoFetchMessage = S.getLocaleText("moduleDetailedView.listing.fetchInProgress").format(this.props.moduleData.name);
        return <SkilltronUI.util.EmptyDataView
            ctrCls="col-xs-12 selfpaced-engage-container"
            iconCls="icon-module2"
            displayMsg={infoFetchMessage}
            displayAddBtn={false}/>;
    },


    showEmptyData: function () {
        var toRender;
        if (this.state.viewState === 3) {
            toRender = this.renderImportActivityScreen();
        } else {
            toRender = this.renderActivitySelectionScreen(false)
        }
        return toRender;
    },

    backToModulesListing: function (navBackButton) {
        this.props.backToModulesListing(navBackButton)
    },

    renderActivitySelectionScreen: function (displayCombo) {
        var toRender = "";
        if (displayCombo) {
            toRender = (<SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.view.skilldetail.corp.SelfPacedActivityComboSelection
                    user={this.props.user}
                    onSelection={activities => this.getSelectedActivities(activities, false, true)}
                    activities={Skilltron.model.Activity.ActivityTypeDefinitions}
                    isDraggable={false}
                    onClose={this.hideActivitySelection}/>
            </SkilltronUI.util.LocalizedOverlay>);
        } else {
            toRender = <SkilltronUI.view.skilldetail.corp.SelfPacedActivitySelection
                user={this.props.user}
                showHeader={true}
                onModuleEdit={this.props.onModuleEdit}
                onCancel={this.backToModulesListing}
                displayCombo={displayCombo}
                onActivitySelectionConfirmation={activities => this.getSelectedActivities(activities, false, true)}
                moduleData={this.props.moduleData}
                onImport={this.showImportActivitySelection}
                userContext={this.props.userContext}/>
        }
        return toRender;
    },

    showImportActivitySelection: function (onActivitySelect) {
        if(this.props.moduleData.isInReOpenedState()){
            this.showDueDateResetPopUp(this.importActivityOnSubmit);
        }
        else{
            this.setState({
                viewState: 3
            }, function () {
                if (onActivitySelect) {
                    this.props.onShowActivitySelection();
                }
            })
        }      
    },

    renderActivitySettings: function () {
        var addActivityButton = "", importActivitiesButton = "", settingsCls = "no-margin",
            readOnlyCls = (this.props.canEdit) ? "" : "read-only";
        if (this.props.moduleData.isDraft() && this.props.canEdit) {
            settingsCls = "";
            addActivityButton = <AppButton buttonLabel="skillDetailedView.creation.addActivityButton"
                                           buttonCls="add-activity-btn"
                                           clickHandler={this.showActivityTypeSelection}/>;
            importActivitiesButton = <AppButton buttonLabel="skillDetailedView.creation.importActivitiesBtnLabel"
                                                buttonCls="add-activity-btn"
                                                clickHandler={this.showImportActivitySelection.bind(null, false)}/>;
        }
        return <div className={"col-xs-4 activities-right-pane activities-settings " + readOnlyCls}>
            {addActivityButton}
            {importActivitiesButton}
            <Scrollbars className={"activities-settings " + settingsCls} autoHide={true}>
                <SkilltronUI.view.skilldetail.designer.ActivitySettings
                    moduleData={this.props.moduleData}
                    user={this.props.user}
                    canEdit={this.props.canEdit || this.props.user.canPublishSelfPacedModules()}
                    onSurveyEdit={this.props.onSurveyEdit}
                    onStatusUpdate={this.refreshState}
                    userContext={this.props.userContext}
                    isSurveyAvailableWithQuestion={this.props.isSurveyAvailableWithQuestion}
                />
            </Scrollbars>
        </div>;
    },

    generateQuizV2Id: function () {
        return new Promise( resolve => new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getModularQuizMicroServiceAPIUrl("quizzes/from-scratch"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callback: (response)=> resolve(JSON.parse(response))
        }).submitRequest())
    },

    getSelectedActivities: async function (activities, toImportedActivities, journeyCheck) {

        var moduleData = this.props.moduleData;
        var moduleActivities = this.state.activities;
        var me = this, loadingMessage;
        if (toImportedActivities === true) {
            loadingMessage = (activities.length > 1) ? S.getLocaleText("skillDetailedView.creation.importingActivitiesMsg") : S.getLocaleText("skillDetailedView.creation.importingActivityMsg");
        } else {
            loadingMessage = (activities.length > 1) ? S.getLocaleText("moduleDetailedView.activityCreationHelper.creatingActivities") : S.getLocaleText("moduleDetailedView.activityCreationHelper.createActivityInProgress");
        }
        Skilltron.app.AppHelper.showLoadingMask({text: loadingMessage});
        var activitiesToCreate = await Promise.all(activities.map(async function (activity, index) {
            if (moduleActivities.length > 0) {
                const highestOrder = Math.max(...moduleActivities.map(a => a.activityOrder));
                activity.activityOrder = highestOrder + 1;
            } else {
                activity.activityOrder = index + 1;
            }
            delete activity.mappingType;
            if (toImportedActivities === true) {
                delete activity.moduleId;
            }
            if(activity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ_V2 && !toImportedActivities){
                var quizId = await this.generateQuizV2Id();
                activity.metaInformation = JSON.stringify({quizId : quizId})
            }
            activity.contentLanguage = this.props.user.getDefaultLanguage()
            return Utils.extend({
                moduleId: moduleData.moduleId
            }, activity);
        }, this))

        var createActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/{0}?journeyCheck={1}".format(toImportedActivities === true ? "importActivities" : "createActivities", journeyCheck)),
            parameterString: JSON.stringify(activitiesToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var createdActivities = JSON.parse(data);
                createdActivities = createdActivities.map(function (activity) {
                    return new Skilltron.model.Activity(activity);
                });
                createdActivities = moduleActivities.concat(createdActivities);
                createdActivities.sort(function (activity1, activity2) {
                    return activity1.activityOrder - activity2.activityOrder;
                });
                me.setState({
                    viewState: 1,
                    inputSearchtext: '',
                    activities: createdActivities,
                    loadingState: (createdActivities.length > 0) ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                }, function () {
                    moduleData.activities = createdActivities;
                    me.props.onActivitiesFetchCompleted(createdActivities);
                    if (toImportedActivities === true) {
                        Skilltron.app.StaticDataHelper.setDataInCache("selectedActivityCollection", []);
                    }
                });
            }
        });
        createActivityOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                let response = JSON.parse(responseText);

                if (response.errorCode === Skilltron.model.Activity.ErrorCodes.ACTIVITY_MAPPED_IN_JOURNEY) {
                    me.setState({
                        showActivityInJourneyAlert: true,
                        selectedActivities: activities
                    })
                }
                else {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: getErrorMessage(response?.errorCode) || response?.message,
                        okButtonClickHandler: () => me.hideActivitySelection(true)
                    });
                }
            }
        })
    },

    proceedCreateActivity: function () {
        this.closeAlert();
        let isImportScreen = this.state.viewState == 3 //if it is an import screen "import activities" api should be called
        this.getSelectedActivities(this.state.selectedActivities, isImportScreen, false)
    },

    closeAlert: function () {
        this.setState({
            showActivityInJourneyAlert: false,
            selectedActivities: []
        })
    },

    renderActivityInJourneyAlert: function () {
        if (this.state.showActivityInJourneyAlert) {
            return <SkilltronUI.util.LocalizedOverlay key={new Date().valueOf()}
                                                      ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"assignment-confirmation"}
                                                                 messageText={S.getLocaleText("skillDetailedView.journey.activityInJourneyAlert")}
                                                                 noButtonText={S.getLocaleText("common.cancelButton")}
                                                                 yesButtonText={S.getLocaleText("common.proceed")}
                                                                 onCancel={this.closeAlert}
                                                                 onSubmit={this.proceedCreateActivity}/>
            </SkilltronUI.util.LocalizedOverlay>
        }
    },

    showData: function () {
        var activities = this.state.activities, toRender = "", isReopened = this.props.moduleData.isInReOpenedState(),
            activitiesCls = (this.props.moduleData.isDraft() && !isReopened) ? "" : "not-editable";
        var isSkillMaster = this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
            canEdit = ((isSkillMaster && this.props.moduleData.isDraft() && this.props.user.canAddSelfPacedModules()) && this.props.canEdit);
        var disableCls = (this.props.canEdit) ? "" : "disable-edit";
        activities.sort(function (activity1, activity2) {
            return activity1.activityOrder - activity2.activityOrder;
        });
        var activitiesToRender = [];
        activities.forEach(function (activity) {
            var validActivityInGroup = activities.find(function (activityEntry) {
                return activityEntry.groupId === activity.groupId && activityEntry.isValid;
            });
            if (validActivityInGroup) {
                activity = validActivityInGroup;
            }
            var groupIndex = activitiesToRender.findIndex(function (activityToRender) {
                return activityToRender.groupId === activity.groupId;
            });
            if (groupIndex === -1 || activity.groupId === 0) {
                activitiesToRender.push(activity);
            }
        });
        var activitiesListing = activitiesToRender.map(function (activity, i) {
            var availableLanguages = [];
            if(activity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ_V2) {
                availableLanguages = activity.getActivityTypeDisplayMeta().contentLanguages;
            }
            else if (activity.groupId !== 0) {
                availableLanguages = activities.filter(function (activityRecord) {
                    return activity.groupId === activityRecord.groupId && activityRecord.isValid;
                });
            }
            return <SkilltronUI.view.module.ActivityItemDisplay
                key={i}
                user={this.props.user}
                activityData={activity}
                availableLangCount={availableLanguages.length}
                editable={canEdit}
                canReorder={this.props.canEdit}
                onDeleteActivity={this.removeActivityFromList}
                onActivitySelection={this.openActivity}
                ctrlCls={"activity-item new " + disableCls}
                moduleType={this.props.moduleData.moduleType}
                moduleId={this.props.moduleData.moduleId}
                canShowMandatoryTag={true}
                updateActivityName={true}
            />;
        }, this);

        if (this.state.viewState === 1) {
            toRender = <div
                className={"col-xs-12 col-md-11 col-md-offset-1 selfpaced-engage-container"}>
                <div className={"col-xs-8 activities-left-pane"}>
                    <Scrollbars autoHide={true} className={"module-activities-view-scroll-bar"}>
                        <SkilltronUI.view.module.ActivityListing
                            key={this.state.activitiesListUpdateKey + activities.length}
                            ctrCls={"activities-list " + activitiesCls} ref="listing"
                            activities={this.state.activities}
                            onQuestionMoveDown={this.moveActivityDown}
                            onQuestionMoveUp={this.moveActivityUp}
                            allowReordering={true}>
                            {activitiesListing}
                        </SkilltronUI.view.module.ActivityListing>
                    </Scrollbars>
                </div>
                {this.renderActivitySettings()}
            </div>;
        } else if (this.state.viewState === 2) {
            toRender = <div> {this.renderActivitySelectionScreen(true)} {this.renderActivityInJourneyAlert()} </div>
        } else if (this.state.viewState === 3) {
            toRender = <div> {this.renderImportActivityScreen()} {this.renderActivityInJourneyAlert()} </div>
        }
        return toRender;
    },

    renderImportActivityScreen: function () {
        var importedActivities = Skilltron.app.StaticDataHelper.getDataFromCache("selectedActivityCollection") || [];
        var groupedActivities = importedActivities.groupBy(function (activity) {
            return activity.groupId;
        });
        var activitiesText = groupedActivities.length === 1 ? S.getLocaleText("common.activity") : S.getLocaleText("common.activities");
        var proceedBtnLabel = groupedActivities.length > 0 ? S.getLocaleText("skillDetailedView.creation.proceedWithActivitiesLabel").format(groupedActivities.length, activitiesText) : "common.proceed";
        return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
            <div className={"import-activities-container module-search-results-view"}>
                <AppButton buttonIconCls="corp-cross-icon-36"
                           buttonCls="close-btn"
                           buttonIconCtrCls="close-icon"
                           isNewIcon={true}
                           clickHandler={this.hideActivitySelection.bind(null, true)}/>
                <div className="explore-preview-container below-search-header">
                    {this.props.user.isCerebroSearchEnabled() 
                        ? (
                            <div className="pre-requisites-new-search-view">
                                <SkilltronUI.view.searchV2.SearchBarV2
                                    searched={this.state.inputSearchtext?.trim().length > 0 && this.state.inputSearchtext!=="*"}
                                    value={this.state.inputSearchtext}
                                    userContext={this.props.userContext}
                                    excludeContentSuggestions={true}
                                    placeholder={S.getLocaleText("exploreView.searchInputPlaceHolder")}
                                    isArtifactSearchEnabled={false}
                                />
                                <div className="new-search-module-search-results-container">
                                    <SkilltronUI.view.searchV2.TrainerSearchWidgetV2
                                        moduleSearchText={this.state.inputSearchtext}
                                        user={this.props.user}
                                        hideTabs={true}
                                        currentTabId={TrainerSearchTabsV2.LEARNING_ITEM}
                                        showFilter={true}
                                        showFirst={['module']}
                                        isJourneyPage={true}
                                        hideCheckbox={true}
                                        selectModulesForStandardJourney={true}
                                        allowedLearningTypes={['module']}
                                        moduleIdsToExclude={[this.props.moduleData?.moduleId]}
                                    />
                                </div>
                            </div>
                        )
                        : (
                        <SkilltronUI.view.JourneyModuleListingView
                            user={this.props.user}
                            ctrCls="col-md-12 col-lg-12"
                            userContext={this.props.userContext}
                            toAllowActivitySelection={true}
                        />
                    )}
                </div>
                <div className={"button-container"}>
                    <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                               clickHandler={this.hideActivitySelection.bind(null, true)}/>
                    <AppButton buttonLabel={proceedBtnLabel}
                               key={this.state.activitiesImportUpdateKey}
                               disabled={importedActivities.length === 0}
                               buttonCls="add-activity-btn"
                               clickHandler={this.getSelectedActivities.bind(null, importedActivities, true, true)}/>
                </div>
            </div>
        </SkilltronUI.util.LocalizedOverlay>;
    },

    moveActivityDown: function (fromPosition, toPosition) { // fromPosition is lesser than toPosition
        const { moduleData } = this.props;

        if(canChangeActivityOrder(moduleData))
        {
            var activities = this.state.activities.map(function (activity) {
                return activity;
            });

            var removedElements = activities.splice(fromPosition, toPosition - fromPosition);
            activities.insertArrayAt(fromPosition - 1, removedElements);
            this.updateActivityOrder(activities);
        }
        else{
            this.showInvalidActivityOrderingAlert();
        }
    },

    moveActivityUp: function (fromPosition, toPosition) { // fromPosition is greater than toPosition
        const { moduleData } = this.props;

        if(canChangeActivityOrder(moduleData))
        {
            var activities = this.state.activities.map(function (activity) {
                return activity;
            });
            var removedElements = [];
            if (this.props.user.isMultiContentLanguageEnabled()) {
                var renderedActivities = this.getGroupedActivities();
                removedElements = renderedActivities.splice(toPosition - 1, fromPosition - toPosition);
                renderedActivities.insertArrayAt(toPosition, removedElements);
                var renderedActivityIds = renderedActivities.map(function (renderedActivity) {
                    return renderedActivity.activityId;
                });
                var activitiesAfterUpdate = renderedActivities.concat(activities.filter(function (activityRecord) {
                    return !renderedActivityIds.contains(activityRecord.activityId);
                }));
                this.updateActivityOrder(activitiesAfterUpdate);
            } else {
                removedElements = activities.splice(toPosition - 1, fromPosition - toPosition);
                activities.insertArrayAt(toPosition, removedElements);
                this.updateActivityOrder(activities);
            }
        }
        else{
            this.showInvalidActivityOrderingAlert();
        }
    },

    showInvalidActivityOrderingAlert: function(){
        Skilltron.app.AppHelper.showUserAlert({
            messageText:(   <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay user-alert-overlay"}>
                                <CorporateUserConfirmationAlertV2
                                    messageText={S.getLocaleText("skillDetailedView.invalidActivityReOrderingMsg")}
                                    displayNoButton={false}
                                    yesButtonText={"common.okay"}
                                    onSubmit={()=>Skilltron.app.AppHelper.hideUserAlert()}
                                    />
                            </SkilltronUI.util.LocalizedOverlay>
                        )
        });
    },

    getGroupedActivities: function () {
        var activitiesToRender = [];
        var activities = this.state.activities;
        activities.forEach(function (activity) {
            var validActivityInGroup = activities.find(function (activityEntry) {
                return activityEntry.groupId === activity.groupId && activityEntry.isValid;
            });
            if (validActivityInGroup) {
                activity = validActivityInGroup;
            }
            var groupIndex = activitiesToRender.findIndex(function (activityToRender) {
                return activityToRender.groupId === activity.groupId;
            });
            if (groupIndex === -1 || activity.groupId === 0) {
                activitiesToRender.push(activity);
            }
        });
        return activitiesToRender;
    },

    updateActivityOrder: function (activities) {
        var dataToSave = [], me = this;
        activities.forEach(function (activity, index) {
            var orderIndex = index + 1;
            dataToSave.push({
                activityId: activity.activityId,
                activityOrder: orderIndex
            });
            activity.activityOrder = orderIndex;
        });

        this.setState({
            activities: activities,
            activitiesListUpdateKey: new Date().valueOf()
        }, function () {
            this.props.onActivitiesFetchCompleted(activities);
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

    hideActivitySelection: function (toClearSelectedActivities) {
        this.setState({
            viewState: 1,
            inputSearchtext: '',
        }, function () {
            if (toClearSelectedActivities === true) {
                Skilltron.app.StaticDataHelper.setDataInCache("selectedActivityCollection", []);
            }
        });
    },

    openActivity: function (activity, defaultToActivity) {
        this.props.onActivitySelection(activity, defaultToActivity);
    },


    removeActivityFromList: function (activityId, isGroupDelete) {
        var activities = this.state.activities;
        var removedActivity = activities.findAndRemove(function (a) {
            return a.activityId === activityId;
        });

        if (removedActivity) {
            if (isGroupDelete) {
                var groupActivities = activities.filter(function (activity) {
                    return activity.groupId === removedActivity.groupId;
                });
                groupActivities.forEach(function (activity) {
                    activities.findAndRemove(function (a) {
                        return a.activityId === activity.activityId;
                    });
                });
            }
            this.setState({
                viewState: 1
            }, function () {
                this.props.onActivitiesFetchCompleted(activities);
                if (activities.length === 0) {
                    this.setState({
                        activities: activities,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            });
        }
    },

    showActivityTypeSelection: function () {
      if(this.props.moduleData.isInReOpenedState()){
         this.showDueDateResetPopUp(this.createActivityOnSubmit);
      }
      else{
        this.setState({
            viewState: 2
        });
      }        
    },

    createActivityOnSubmit : function (){
        Skilltron.app.AppHelper.hideUserAlert();
        this.setState({
            viewState: 2
        });         
    },

     importActivityOnSubmit : function () {
        Skilltron.app.AppHelper.hideUserAlert();
        this.setState({
            viewState: 3
        }, function () {  
           this.props.onShowActivitySelection();
        })
     },

    showDueDateResetPopUp: function(onsubmitFunction){
        Skilltron.app.AppHelper.showUserAlert({
            messageText:(   <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay user-alert-overlay"}>
                                <CorporateUserConfirmationAlertV2
                                    messageText={S.getLocaleText("skillDetailedView.creation.moduleSettings.duedateReset")}
                                    displayNoButton={true}
                                    yesButtonText={"common.okay"}
                                    onCancel={()=>Skilltron.app.AppHelper.hideUserAlert()}
                                    onSubmit={()=>{onsubmitFunction()}}
                                    />
                            </SkilltronUI.util.LocalizedOverlay>
                        )
        });
    },

    refreshState: function () {
        this.props.onStateUpdate();
    }
});
