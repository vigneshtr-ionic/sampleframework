import {connect} from "react-redux";
import getErrorMessage from "../../../errors/baseErrorCode";
import {LAUNCH_ACTIVITY} from "../../livev2/GameinarActionTypes";
import QuizUIMfeWeb from "../../activity/quizV2/QuizUIMfeWeb";
import { TrainerSearchTabsV2 } from "../../../model/enum/TrainerSearchTabsV2";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

const ClassRoomModuleContentManager = React.createClass({
    propTypes: {
        moduleData: React.PropTypes.object,
        skillId: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onPublishModule: React.PropTypes.func,
        onNavigationClick: React.PropTypes.func,
        canEdit: React.PropTypes.bool,
        activities: React.PropTypes.array,
        onActivityUpdate: React.PropTypes.func,
        hasValidBatches: React.PropTypes.bool,
        areActivitiesValid: React.PropTypes.bool,
        onActivityOpen: React.PropTypes.func,
        updateActivityData: React.PropTypes.func,
        setIsInFlashcardEditTheme: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            canEdit: true,
            onActivityUpdate: Utils.emptyFn,
            hasValidBatches: false,
            areActivitiesValid: false,
            onActivityOpen: Utils.emptyFn,
            updateActivityData: Utils.emptyFn,
            setIsInFlashcardEditTheme: Utils.emptyFn
        }
    },

    getInitialState: function () {
        var activityIdToOpen = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN);
        var isReviewMode = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.ASSIGNMENT_REVIEW);
        localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.ASSIGNMENT_REVIEW);
        localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN);
        var activityToOpen;
        if (activityIdToOpen) {
            activityToOpen = this.props.activities.find(function (activity) {
                return activity.activityId === parseInt(activityIdToOpen);
            });
        }
        
        return {
            viewState: (activityToOpen) ? 4 : 1, // 1 - Module Sections, 2 - Activity Category Selection , 3 - Activity
            // Creation, 4 - Activity Detail, 5 - Import Activity
            engagementType: 1,
            activityType: null,
            activities: this.props.activities,
            defaultToAnalyticsMode: isReviewMode === "true",
            selectedActivity: (activityToOpen) ? activityToOpen : null,
            activitiesImportUpdateKey: new Date().valueOf(),
            batchNames: [],
            inputSearchtext: ''
        }
    },

    componentDidUpdate: function (prevProps) {
        if (prevProps.activities.length !== this.props.activities.length) {
            this.setState({
                activities: this.props.activities
            });
        }
        this.makeActivityDraggable();
    },

    componentDidMount: function () {
    
        Skilltron.app.AppHelper.bind("appflow:activitychosen", this.updateActivityData, this);
        this.makeActivityDraggable();
        if (this.state.activities.length > 0) {
            this.getBatchNames();
        }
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
                        user={me.props.user}
                        userContext={me.props.userContext}
                        includeFiltersInResponse={true}
                        hideEnrollBtn={true}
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

    getBatchNames: function () {
        var me = this;
        var getBatchNamesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/classrooms/{0}/batches/names".format(this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                me.setState({
                    batchNames: JSON.parse(data)
                });
            }
        });
        getBatchNamesOperation.submitRequest();
    },

    makeActivityDraggable() {
        let activityContainers = document.getElementsByClassName("classroom-activity");
        Array.from(activityContainers).forEach((activity) => {
            activity.addEventListener("dragstart", () => {
                let drags = document.getElementsByClassName("classroom-activity");
                if (drags.length)
                    Array.from(drags).forEach((ele) =>
                        ele.classList.remove("dragging-activity")
                    );
                activity.classList.add("dragging-activity");
            });
        });
    },

    showEmptyData: function () {
        if (this.state.viewState === 2) {
            return <div
                className={"col-xs-12 col-md-10 col-md-offset-1 col-xs-12 data-input-form class-room-view classroom-engage-container"}>
                {this.showActivitySelectionScreen()}
            </div>
        } else if (this.state.viewState === 3) {
            return <div
                className={"col-xs-12 col-md-10 col-md-offset-1 col-xs-12 data-input-form class-room-view classroom-engage-container"}>
                {this.showActivityCreationScreen()}
            </div>
        }
        return <div
            className={"col-xs-12 col-md-10 col-md-offset-1 classroom-creation data-input-form classroom-engage-container "}>
            <div className="classroom-sections">
                {this.renderModuleSections(Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE)}
                {this.renderModuleSections(Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL)}
                {this.renderModuleSections(Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE)}
            </div>
        </div>;
    },

    showFetchingMessage: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.creation.classRoomModuleFetchInProgress").format(this.props.moduleData.name);
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view classroom-engage-container"
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },

    render: function () {
        var ctrCls = "col-xs-12 {0} classroom-creation data-input-form classroom-engage-container ".format(this.state.viewState !== 5 ? "col-md-10 col-md-offset-1" : ""),
            toRender = "", activityCreationBtns = "";
        if (this.state.viewState === 1) {
            //activityCreationBtns = this.renderAddActivityButtons();
            toRender = <div className="classroom-sections">
                {this.renderModuleSections(Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE)}
                {this.renderModuleSections(Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL)}
                {this.renderModuleSections(Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE)}
            </div>
        } else if (this.state.viewState === 3) {
            ctrCls += "activity-creation";
            toRender = this.showActivityCreationScreen();
        } else if (this.state.viewState === 4) {
            ctrCls = "col-xs-12 classroom-creation classroom-engage-container activity-detail-screen";
            toRender = this.showActivityDetail();
        } else if (this.state.viewState === 5) {
            var importedActivities = Skilltron.app.StaticDataHelper.getDataFromCache("selectedActivityCollection") || [];
            var groupedActivities = importedActivities.groupBy(function (activity) {
                return activity.groupId;
            });
            var activitiesText = groupedActivities.length === 1 ? S.getLocaleText("common.activity") : S.getLocaleText("common.activities");
            var proceedBtnLabel = groupedActivities.length > 0 ? S.getLocaleText("skillDetailedView.creation.proceedWithActivitiesLabel").format(groupedActivities.length, activitiesText) : "common.proceed";
            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <div className={"import-activities-container module-search-results-view"}>
                    <AppButton buttonIconCls="corp-cross-icon-36"
                               buttonCls="close-btn"
                               buttonIconCtrCls="close-icon"
                               isNewIcon={true}
                               clickHandler={this.hideActivitySelection}/>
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
                                   clickHandler={this.hideActivitySelection}/>
                        <AppButton buttonLabel={proceedBtnLabel}
                                   key={this.state.activitiesImportUpdateKey}
                                   disabled={importedActivities.length === 0}
                                   buttonCls="add-activity-btn"
                                   clickHandler={this.importActivities.bind(null, importedActivities)}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return <div
            className={ctrCls}>
            {toRender}
            {this.showActivitySelectionScreen()}
        </div>;
    },

    renderPublishBtn: function () {
        var publishBtn = "";
        if (!this.props.moduleData.isClassRoomModulePublished() && this.props.canEdit) {
            var publishBtnToolTip = (!this.props.hasValidBatches) ?
                S.getLocaleText("skillDetailedView.creation.batchValidationToolTip") :
                (!this.props.areActivitiesValid) ? S.getLocaleText("skillDetailedView.creation.activityValidationToolTip") : "";
            publishBtn =
                <AppButton buttonLabel={S.getLocaleText("skillDetailedView.creation.publishmodule")}
                           buttonCls="classroom-main-btn"
                           buttonIconCls="icon-publish"
                           tooltipText={publishBtnToolTip}
                           disabled={!this.props.hasValidBatches || !this.props.areActivitiesValid}
                           clickHandler={this.props.onPublishModule}/>
        }
        return <div className={"button-container text-center creation-btns highlighted"}>
            <AppButton
                buttonLabel={S.getLocaleText("common.previousButton")}
                buttonCls={"classroom-main-btn previous-step"}
                buttonData={1}
                clickHandler={this.props.onNavigationClick}
                buttonIconCls="icon-previous"/>
            {publishBtn}
            <AppButton
                buttonLabel={S.getLocaleText("common.nextButton")}
                buttonCls={"classroom-main-btn next-step"}
                buttonData={2}
                clickHandler={this.props.onNavigationClick}
                buttonIconCls="icon-next"/>
        </div>;
    },

    renderAddActivityButtons: function () {
        if (this.props.moduleData.isClassRoomModulePublished() ||
            this.props.moduleData.isClassRoomModuleCompleted() || !this.props.canEdit) {
            return "";
        } else {
           
            return (<div className="buttons-ctr text-center add-btns">
                <AppButton buttonLabel={S.getLocaleText("skillDetailedView.creation.preModuleActivityLabel")}
                           buttonCls="" buttonIconCls="icon-add2"
                           buttonData={Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE}
                           clickHandler={this.showActivityCategorySelection}/>
                <AppButton buttonLabel={S.getLocaleText("skillDetailedView.creation.programMaterialLabel")} buttonCls=""
                           buttonIconCls="icon-add2"
                           buttonData={Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL}
                           clickHandler={this.showActivityCategorySelection}/>
                <AppButton buttonLabel={S.getLocaleText("skillDetailedView.creation.postModuleActivityLabel")}
                           buttonCls="" buttonIconCls="icon-add2"
                           buttonData={Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE}
                           clickHandler={this.showActivityCategorySelection}/>
            </div>);
        }
    },

    backToListing: function () {
        this.setState({
            viewState: 1,
            selectedActivity: null,
            inputSearchtext: '',
        }, function () {
            this.props.onActivityUpdate(this.props.activities, true);
            this.props.onActivityOpen(null, false);
        });
    },

    showActivitySelectionScreen: function () {
        var toRender = "";
        if (this.state.viewState === 2) {
            toRender = (<SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.view.skilldetail.corp.SelfPacedActivityComboSelection
                    user={this.props.user}
                    onSelection={this.getSelectedActivities}
                    activities={Skilltron.model.Activity.ActivityTypeDefinitions}
                    toAllowImportActivities={true}
                    onImport={this.showImportActivitySelection}
                    isDraggable={false}
                    onClose={this.hideActivitySelection}/>
            </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    generateQuizV2Id: function () {
        return new Promise( resolve => new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getModularQuizMicroServiceAPIUrl("quizzes/from-scratch"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callback: (response)=> resolve(JSON.parse(response))
        }).submitRequest())
    },

    getSelectedActivities: async function (activities, toImportedActivities) {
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
                activity.activityOrder = moduleActivities.length + 1;
            } else {
                activity.activityOrder = index + 1;
            }

            if (toImportedActivities === true) {
                delete activity.moduleId;
            }
            if(activity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ_V2 && !toImportedActivities){
                var quizId = await this.generateQuizV2Id();
                activity.metaInformation = JSON.stringify({quizId : quizId})
            }
            activity.mappingType = this.state.engagementType;
            return Utils.extend({
                moduleId: moduleData.moduleId
            }, activity);
        }, this));

        var createActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/{0}".format(toImportedActivities === true ? "importActivities" : "createActivities")),
            parameterString: JSON.stringify(activitiesToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var createdActivities = JSON.parse(data);
                createdActivities = createdActivities.map(function (activity) {
                    activity.mappingType = me.state.engagementType;
                    return new Skilltron.model.Activity(activity);
                });
                createdActivities = moduleActivities.concat(createdActivities);
                createdActivities.sort(function (activity1, activity2) {
                    return activity1.activityOrder - activity2.activityOrder;
                });
                me.setState({
                    viewState: 1,
                    activities: createdActivities,
                    loadingState: (createdActivities.length > 0) ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                }, function () {
                    this.props.onActivityUpdate(createdActivities, true);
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
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: getErrorMessage(response?.errorCode) || response?.message,
                    okButtonClickHandler: me.hideActivitySelection
                });
            }
        });
    },

    showImportActivitySelection: function () {
        this.setState({
            viewState: 5
        })
    },

    hideActivitySelection: function () {
        this.setState({
            viewState: 1,
            inputSearchtext: '',
        }, function () {
            Skilltron.app.StaticDataHelper.setDataInCache("selectedActivityCollection", []);
        })
    },

    importActivities: function (activities) {
        var me = this, moduleData = this.props.moduleData,
            loadingMessage = (activities.length > 1) ? S.getLocaleText("skillDetailedView.creation.importingActivitiesMsg") : S.getLocaleText("skillDetailedView.creation.importingActivityMsg");
        Skilltron.app.AppHelper.showLoadingMask({text: loadingMessage});
        var moduleActivities = this.state.activities;
        var activitiesToCreate = activities.map(function (activity, index) {
            if (moduleActivities.length > 0) {
                activity.activityOrder = moduleActivities.length + 1;
            } else {
                activity.activityOrder = index + 1;
            }
            activity.mappingType = me.state.engagementType;
            delete activity.moduleId;
            return Utils.extend({
                moduleId: moduleData.moduleId
            }, activity);
        });
        var importActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/importActivities"),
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
                    me.props.onActivityUpdate(createdActivities, true);
                    Skilltron.app.StaticDataHelper.setDataInCache("selectedActivityCollection", []);
                });
            }
        });
        importActivityOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                let response = JSON.parse(responseText);
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: getErrorMessage(response?.errorCode) || response?.message,
                    okButtonClickHandler: me.hideActivitySelection
                });
            }
        });
    },

    showActivityCreationScreen: function () {
        var newActivity = new Skilltron.model.Activity({
            activityType: this.state.activityType,
            mappingType: this.state.engagementType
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

        var activities = this.state.activities;
        activities.push(activityData);
        this.setState({
            viewState: 1,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            activities: activities
        }, function () {
            this.props.onActivityUpdate(activities, (onUpdate === Utils.emptyFn));
            onUpdate.call(this);
        });
    },

    addActivityToListAndOpen: function (activityData) {
        this.addActivityToList(activityData, function () {
            this.openActivityDetail(activityData);
        });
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
                viewState: 1,
                activities: activities
            }, function () {
                this.props.onActivityUpdate(activities, true);
            });
        }
    },

    renderModuleSections: function (mappingType) {
        var activitiesList = this.getActivitiesUnderSection(mappingType);
        var sectionHeading = "", btnText = "", launchBtn = "",textToolTip="";
        var isActivityLaunched = this.props.isActivityLaunched;
        if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE) {
            sectionHeading = S.getLocaleText("skillDetailedView.creation.premodulesheading");
            textToolTip=S.getLocaleText("skillDetailedView.creation.classRoomModuleEngageTabPreReadsTooltip");
            btnText = S.getLocaleText("skillDetailedView.creation.premodulebtn");
            let buttonLabel = `skillDetailedView.creation.${this.props.isActivityLaunched ? "classRoomModuleSessionReLaunchActivity" : "classRoomModuleSessionLaunchActivity"}`
            launchBtn = (this.props.isMinimized && !!this.state.activities.length && this.isValidActivityAvailable() && <AppButton clickHandler={this.launchPreReadActivities} buttonLabel={buttonLabel}
                                    buttonCls={`classroom ${this.props.isActivityLaunched ? "launched" : "launch"}`}/>)
        } else if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE) {
            textToolTip=S.getLocaleText("skillDetailedView.creation.classRoomModuleEngageTabPostReadsTooltip");
            sectionHeading = S.getLocaleText("skillDetailedView.creation.postmodulesheading");
            btnText = S.getLocaleText("skillDetailedView.creation.postmodulebtn");
        } else if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL) {
            textToolTip=S.getLocaleText("skillDetailedView.creation.classRoomModuleEngageTabTrainingMaterialsTooltip");
            sectionHeading = S.getLocaleText("skillDetailedView.creation.trainingMaterialLabel");
            btnText = S.getLocaleText("skillDetailedView.creation.trainingMaterialLabel");
        }
        var disableCls = (this.props.canEdit) ? "" : "disable-edit";
        var activityAddBtn = (this.props.canEdit) ? <div className="buttons-ctr text-center add-btns">
            <AppButton buttonLabel={btnText} buttonCls="" buttonIconCls="icon-add2"
                       buttonData={mappingType}
                       clickHandler={this.showActivityCategorySelection}/>
        </div> : "";

        return (<div className="pre-module-container classroom-section">
            <div className="section-heading form-heading">
                    <AppIcon iconCls={"icon-module2"}/>
                    <div className="tooltip-container">
                            <SkilltronUI.util.Tooltip
                                position={Skilltron.model.PositionTypes.BOTTOM}
                                ctrCls={"tooltip-dark"}
                                message={textToolTip}>
                                <div className="tooltip-flex">
                                <span>{sectionHeading}</span>
                                <span><AppIcon  iconCls="icon-info"/></span>
                                </div>
                            </SkilltronUI.util.Tooltip>
                    </div>
                    {launchBtn}
            </div>
           
            <div className={"classroom-activities "}>
                <SkilltronUI.view.module.ActivityListing
                    key={"activities-listing"}
                    ctrCls={"activities-list "} ref="listing"
                    activities={this.state.activities}
                    onQuestionMoveDown={this.moveActivity}
                    onQuestionMoveUp={this.moveActivity}
                    allowReordering={true}>
                    {activitiesList}
                </SkilltronUI.view.module.ActivityListing>
            </div>
            <hr/>
            {activityAddBtn}
        </div>);
    },
    isValidActivityAvailable:function (){
      var validActivity = this.state.activities.findIndex((activity)=>{return activity.isActivityValid()});
      return validActivity >= 0;
    },
    launchPreReadActivities: function (e) {
        e.preventDefault();
        e.stopPropagation();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    messageText={S.getLocaleText(this.props.isActivityLaunched ? "skillDetailedView.creation.classRoomModuleSessionAlreadyLaunch" : "skillDetailedView.creation.classRoomModuleSessionLaunch")}
                    onSubmit={this.proceedToLaunchPreReadActivities}
                    onCancel={function () {
                        Skilltron.app.AppHelper.hideUserAlert();
                    }}/>
            </SkilltronUI.util.LocalizedOverlay>)
        });
    },
    proceedToLaunchPreReadActivities: function () {
        let {activityId, name} = this.state.activities[0];
        this.props.launchActivity({
            activityId: activityId,
            isActivityLaunched: true,
        })
        var gameinarSession = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA);
        if(gameinarSession){
            let gameinarData = JSON.parse(gameinarSession);
            gameinarData.isActivityLaunched = true;
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA, JSON.stringify(gameinarData));
        }

        let message = {
            activityId: activityId,
            moduleId: this.props.moduleId,
            activityName: name
        }
        Skilltron.app.LiveSessionsHelper.getSocketServerInstance().sendMessageV2(
            message, Skilltron.model.SocketOperations.SKILLTRON_LAUNCH_ACTIVITY
        );
        Skilltron.app.AppHelper.hideUserAlert();
    },

    moveActivity(fromPosition, toPosition) {
        let [from, to] = (fromPosition > toPosition) ? [toPosition, fromPosition] : [fromPosition, toPosition];
        let activityType = [
            Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE,
            Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL,
            Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE,
        ];
        let activityTypeClassName = activityType.map((type) => "mapping-type-" + type);
        let drag = document.getElementsByClassName("dragging-activity");
        let currentActivityIndex = activityTypeClassName.findIndex((cls) => drag[0].classList.contains(cls));
        let count = 0,
            newFrom,
            newTo;
        newTo = this.state.activities.findIndex((activity, index) => {
            if (activity.mappingType === activityType[currentActivityIndex]) {
                count += 1;
                if (count === from) newFrom = index;
                return count === to;
            }
            return false;
        });
        let newActivities = [...this.state.activities];
        if (fromPosition > toPosition) [newFrom, newTo] = [newTo, newFrom];
        newActivities.splice(newTo, 0, ...newActivities.splice(newFrom, 1));
        newActivities = newActivities.map((activity, index) => {
            activity.activityOrder = index + 1;
            return activity;
        });
        this.setState({
            activities: newActivities,
        });
        this.props.onActivityUpdate(newActivities, true);
        Skilltron.app.StaticDataHelper.setDataInCache("selectedActivityCollection", []);
        this.updateActivityOrder(newActivities.map(({activityId, activityOrder}) => ({
            activityId: activityId,
            activityOrder: activityOrder
        })));
    },

    updateActivityOrder(newActivities) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.updateActivityOrderingInProgress")});
        var saveActivityOrder = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/updateActivityOrdering/{1}".format(this.props.moduleData.moduleId)),
            parameterString: JSON.stringify(newActivities),
            callback: (data) => {
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        saveActivityOrder.submitRequest();
    },

    getActivitiesUnderSection: function (mappingType) {
        var activitiesList = [], activities = [],
            canEdit = (this.props.user.canAddClassroomModules() && this.props.canEdit);
        var disableCls = (canEdit) ? "" : "disable-edit";
        if (this.props.activities.length > 0) {
            activities = this.props.activities.filter(function (activity) {
                return (activity.mappingType === mappingType)
            });
            if (activities.length > 0) {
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
                activitiesToRender.forEach(function (activityData, i) {
                    var key = "activity-{0}".format(activityData.activityId);
                    var availableLanguages = [];
                    if (activityData.groupId !== 0) {
                        availableLanguages = activities.filter(function (activityRecord) {
                            return activityData.groupId === activityRecord.groupId && activityRecord.isValid;
                        });
                    }
                    activitiesList.push(
                        <SkilltronUI.view.module.ActivityItemDisplay key={key} 
                                                                     user={this.props.user}
                                                                     editable={canEdit}
                                                                     ctrlCls={"activity-item new mapping-type-" + mappingType + " " + disableCls}
                                                                     canReorder={true}
                                                                     isRestrictedAdmin={this.props.user.isRestrictedAdminUser()}
                                                                     availableLangCount={availableLanguages.length}
                                                                     activityData={activityData}
                                                                     moduleType={this.props.moduleData.moduleType}
                                                                     onBack={this.backToListing}
                                                                     onActivitySelection={this.openActivityDetail}
                                                                     onDeleteActivity={this.removeActivityFromList}
                                                                     moveIcon={"icon-dot-drag"}
                                                                     updateActivityName={true}/>
                    );
                }, this);
            } else {
                var infoEmptyMessage = S.getLocaleText("skillDetailedView.creation.noActivities");
                activitiesList = <div className={"text-center empty-message"}>
                    {infoEmptyMessage}
                </div>;
            }
        } else {
            var infoEmptyMessage = S.getLocaleText("skillDetailedView.creation.noActivities");
            activitiesList = <div className={"text-center empty-message"}>
                {infoEmptyMessage}
            </div>;
        }
        return activitiesList;
    },

    showActivityDetail: function () {
        return <SkilltronUI.view.ActivityViewHelper ctrCls="full-height" onDone={this.proceedToCloseActivity}
                                                    user={this.props.user}
                                                    batchNames={this.state.batchNames}
                                                    isEditable={!this.state.selectedActivity.isConsumed}
                                                    defaultToAnalyticsMode={this.state.defaultToAnalyticsMode}
                                                    onCancel={this.backToListing}
                                                    moduleId={this.props.moduleData.moduleId}
                                                    moduleStatus={this.props.moduleData.state}
                                                    moduleType={this.props.moduleData.moduleType}
                                                    moduleAuthorUserId={this.props.moduleData.authorUserId}
                                                    subjectId={this.props.skillId}
                                                    activityData={this.state.selectedActivity}
                                                    userContext={this.props.userContext}
                                                    updateActivityData={this.props.updateActivityData}
                                                    setIsInFlashcardEditTheme={this.props.setIsInFlashcardEditTheme}
                                                    moduleData={this.props.moduleData}
                                                    getModuleActivities={this.props?.updateActivityOnSave}
                                                    activities={this.props.moduleData.activities}/>;
        /*return <SkilltronUI.util.LocalizedOverlay ctrCls={"activity-display"}>
            <SkilltronUI.view.ActivityViewHelper ctrCls="full-height" onDone={this.proceedToCloseActivity}
                                                 user={this.props.user}
                                                 defaultToAnalyticsMode={this.state.defaultToAnalyticsMode}
                                                 onCancel={this.backToListing}
                                                 moduleId={this.props.moduleData.moduleId}
                                                 moduleStatus={this.props.moduleData.state}
                                                 moduleType={this.props.moduleData.moduleType}
                                                 moduleAuthorUserId={this.props.moduleData.authorUserId}
                                                 subjectId={this.props.skillId}
                                                 activityData={this.state.selectedActivity}
                                                 userContext={this.props.userContext}/>
        </SkilltronUI.util.LocalizedOverlay>;*/
    },

    proceedToCloseActivity: function (activityInfo) {
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            throw "Need to Implement Learner part";
        } else { // SkillMaster
            var activities = this.state.activities;
            var activityToUpdate = activities.find(function (a) {
                return a.activityId === this.state.selectedActivity.activityId;
            }, this);
            if (!this.props.moduleData.isDraft()) {
                if (activityInfo) {
                    if (activityInfo.activityVolume)
                        activityToUpdate.setVolume(activityInfo.activityVolume);
                    if (activityInfo.metaInformation) {
                        activityToUpdate.setMetaInformation(activityInfo.metaInformation);
                    }
                    if (activityInfo.estimatedDuration) {
                        activityToUpdate.setEstimatedDuration(activityInfo.estimatedDuration);
                        this.state.selectedActivity.setEstimatedDuration(activityInfo.estimatedDuration)
                    }
                    if (typeof activityInfo.isActivityValid !== "undefined") {
                        activityToUpdate.setValid(activityInfo.isActivityValid);
                    }
                }
                this.setState({
                    activities: activities
                }, function () {
                    this.props.onActivityUpdate(activities, false);
                    Skilltron.app.AppHelper.fire("corporateflow:onActivitySave", this);
                });
            } else {
                if (activityInfo) {
                    if (activityInfo.activityVolume)
                        activityToUpdate.setVolume(activityInfo.activityVolume);
                    if (activityInfo.metaInformation) {
                        activityToUpdate.setMetaInformation(activityInfo.metaInformation);
                    }
                    if (activityInfo.estimatedDuration) {
                        activityToUpdate.setEstimatedDuration(activityInfo.estimatedDuration);
                        this.state.selectedActivity.setEstimatedDuration(activityInfo.estimatedDuration)
                    }
                    if (typeof activityInfo.isActivityValid !== "undefined") {
                        activityToUpdate.setValid(activityInfo.isActivityValid);
                    }
                    // } else {
                    //     activityToUpdate.setVolume(activityVolume);
                }

                this.setState({
                    activities: activities
                }, function () {
                    this.props.onActivityUpdate(activities, false);
                    Skilltron.app.AppHelper.fire("corporateflow:onActivitySave", this);
                });
            }
        }
    },

    showActivityCategorySelection: function (e, engagementType) {
        e.stopPropagation();
        this.setState({
            viewState: 2,
            engagementType: engagementType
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
        }, function () {
            this.props.onActivityOpen(selectedActivity, true);
            if (selectedActivity.isNew()) {
                Skilltron.app.AppHelper.setActivityCreationMode();
            } else {
                sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_INITIAL_CREATION_MODE);
            }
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
                var skillPermissionIds = responseData.userSkillRoleInfo?.permissions?.map(function (p) {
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
                    activities: activities
                });
            }
        });
        getActivitiesOperation.submitRequest();
    }
});
const mapStateToProps = (state) => {
    return {...state.GameinarReducer}
}
const mapDispatchToProps = (dispatch) => {
    return {
        launchActivity: (payload) => dispatch({type: LAUNCH_ACTIVITY, payload}),
        endActivity: (payload) => dispatch({type: LAUNCH_ACTIVITY, payload})
    }
}

SkilltronUI.view.skilldetail.ClassRoomModuleContentManager = connect(mapStateToProps, mapDispatchToProps,null,{withRef:true})(ClassRoomModuleContentManager)
