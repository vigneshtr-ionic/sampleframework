import {setDisableCreateVersion, setRefreshModule, setModuleIdToRemove} from "../../../../../redux/actions/module/ModuleActions";
import {connect} from "react-redux";
import {setRefreshSkill} from "../../../../../redux/actions/skill/SkillActions";
import EvaluationFeedback from "../../../../../model/peopleevaluation/EvaluationFeedback";
import CorporateUserConfirmationAlertV2 from "../../../../../components/CorporateUserConfirmationAlertV2";
import BetaTag from "../../../../../components/BetaTag";
import {isActivityBeta} from "../../../../../helpers/ActivityHelper";
import ModuleVersionDropdown from "../../../../versioning/components/ModuleVersionDropdown";
import VersioningModalView from "../../../../versioning/trainerView/VersioningModalView";

import {
    getWorkflowList,
    getMappedWorkflowForEntity,
    getManagerTypeDefination,
    updatedApprovalWorkflowForEntity,
    getWorkflowDetails
} from "../../../../corporate/approvalWorkflow/ApprovalWorkflowEntityMappingHelper";
import ApprovalWorkflowExternalPageView from '../../../../corporate/approvalWorkflow/ApprovalWorkflowExternalPageView'
import ApprovalWorkflowPostMessageType from '../../../../../model/approvalWorkflow/ApprovalWorkFlowPostMessageType';
import { JOURNEYS_MODULE_DELETE_ERROR_CODE } from "../../../../../model/enum/ErrorCodeEnum";
import { ApprovalWorkflowStatus } from "../../../../../model/enum/ApprovalWorkflowEnum";
import { createNewVersion, deleteModuleVersion } from "../../../../../helpers/ModuleApiHelper";
import { navigateToVersion, showToast } from "../../../../versioning/helper/VersioningHelper";
import ModuleDeleteConfirmationModal from "../../ModuleDeleteConfirmationModal";
import { isJSON } from "../../../../../helpers/JsonHelper";
import getErrorMessage from "../../../../../errors/baseErrorCode";
import { parseContentForQuizGeneration } from "../../../../../helpers/GenAiGenerationHelper/GenAiParserForQuiz";
import GenericConfirmationModal from "../../../../../components/modals/GenericConfirmationModal";
import { GetAlleSignatureTemplate, GetEsignatureTemplate, UpdateEsignatureTemplateForModule } from "../../../../../helpers/ApiHelper/SelfpacedServiceHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail.designer");

const SelfpacedModuleCreationViewV2 = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ActivityViewControlsMixin, SkilltronUI.mixin.LXPTrainerViewNavigationMixin, SkilltronUI.mixin.ProgressExportMixin],
    callback: Utils.emptyFn,
    propTypes: {
        skillId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        moduleType: React.PropTypes.number,
        viewState: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onCancel: React.PropTypes.func,
        metaData: React.PropTypes.object
    },
    getDefaultProps: function () {
        return {
            componentCls: "",
            moduleType: 1,
            onModuleEdit: Utils.emptyFn,
            onConfigSettings: Utils.emptyFn,
            onModuleDelete: Utils.emptyFn,
            onModuleCopy: Utils.emptyFn,
            metaData: {}
        };
    },
    getInitialState: function () {
        var activityToOpen = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN);
        var isReviewMode = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.ASSIGNMENT_REVIEW);
        localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN);
        this.prevViewMode = 2; // Since Content flow is default listing, setting 2 here
        return {
            viewState: !this.props.viewState ? 1 : this.props.viewState, // 1 - Edit
            viewMode: 1, // 1 - Edit/Create 2 - Content flow 3 - Settings 4 - Audience & analytics 5 - Survey
            // analytics 6 - Activity detail 7 - Survey Detail 8 - Buzz 9 - Approval workflow learning request
            moduleData: {},
            userDefinedFields: [],
            localFileSelector: null,
            analyticsViewOpen: false,
            searchWidgetData: [],
            fetchingInProgress: false,
            updateKey: new Date().valueOf(),
            selectedActivity: null,
            showPublishSettings: false,
            selectedOption: 0,
            showReopenConfirmationPopup: false,
            showEsignatureReopenPopup: false,
            analyticsKey: new Date().valueOf(),
            surveyPreviewUrl: "",
            activityIdToOpen: activityToOpen ? parseInt(activityToOpen) : 0,
            defaultToAnalyticsMode: isReviewMode === "true",
            activitiesLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            showPriceAlert: false,
            fromTypeSelector: false,
            fromEditView: false,
            isPublishInProcess: false,
            showActivitySelectionHeader: false,
            fetchingEvaluationDetail: true,
            toEnforceNavigate: false, // When survey open/edit in iFrame, making it to true to use Prev History based back navigation
            isSurveyInView: false,
            isFileUploadInProgress: false,
            isSurveyAvailableWithQuestion: false,
            isInFlashCardEditTheme: false,
            assetDetails: null,
            isValidQuizStructure: true,
            selectedWorkflowId: null,
            workflowList: [],
            managerTypes: [],
            workflowListDetails: {},
            versionModalViewState: null,
            versionToDelete: null,
            esignaturesTemplates: []
        };
    },

    componentDidUpdate: function (prevProps,prevState) {
        // This flow is needed to get the user permissions for activity creation to get enabled post-creation
        if (prevProps.moduleId === 0 && this.props.moduleId > 0) {
            this.getModuleData();
            this.getModuleActivities();
        }
        if(this.state.moduleData.evaluationId > 0 && this.state.isSurveyInView !== prevState.isSurveyInView){
            this.getEvaluationQuestion();
        }
    },

    getIsProcessInProgress: function () {
        var me = this;
        var getIsProcessInProgress = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/isProcessInProgress?processKey={0}".format("ModulePublish-{0}".format(this.props.moduleId))),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if (JSON.parse(data)) {
                    me.setState({
                        isPublishInProcess: true
                    })
                } else {
                    me.setState({
                        isPublishInProcess: false
                    })
                }
            }
        });
        getIsProcessInProgress.submitRequest();
    },

    // Implemented to parse and use metaInformation inside moduleData
    componentWillMount: function () {
    },
    componentDidMount: function () {
        if (this.props.moduleId !== 0) {
            this.getModuleData();
            this.getIsProcessInProgress();
        } else {
            var moduleData = new Skilltron.model.skill.SkillModule({
                moduleType: this.props.moduleType
            });
            moduleData.activities = [];
            moduleData.discoverabilityData = new Skilltron.model.skill.DiscoverabilityData({strictEnforceDiscoverabilityTargets: true});
            var moduleMirror = Object.assign({}, moduleData);
            moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
            this.setState({
                moduleData: moduleData,
                moduleMirror: moduleMirror,
                publishScreenMode: 1,
                showSessionCreation: true,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        }
        this.setManagerTypes();

        Skilltron.app.AppHelper.bind("corporateflow:progressOperationStart", this.updateProcessStatus.bind(null, true), this);
        Skilltron.app.AppHelper.bind("corporateflow:progressOperationEnd", this.updateProcessStatus.bind(null, false), this);
        Skilltron.app.AppHelper.bind("corporateflow:onActivityDelete", this.removeActivity);
        Skilltron.app.AppHelper.bind("corporateflow:onFileUploadInProgress", this.updateFileUploadProgress, this);
        Skilltron.app.AppHelper.bind("corporateflow:onActivityUpdate", this.updateActivity, this);
        Skilltron.app.AppHelper.bind("corporateflow:onSelectedActivityUpdate", this.updateSelectedActivity, this);
        Skilltron.app.AppHelper.bind("corporateflow:onActivitySave", this.getModuleActivities);
        Skilltron.app.AppHelper.bind("corporateflow:onAssetDetailsUpdate", this.updateAssetDetails);
        Skilltron.app.AppHelper.bind("corporateflow:refreshModuleActivities", this.refreshModuleActivities);
    },

    updateFileUploadProgress: function (isInProgress) {
        this.setState({
            isFileUploadInProgress: isInProgress === true
        })
    },

    componentWillUnmount: function () {        
        Skilltron.app.AppHelper.unbind("corporateflow:progressOperationStart", this.updateProcessStatus, this);
        Skilltron.app.AppHelper.unbind("corporateflow:progressOperationEnd", this.updateProcessStatus, this);
        Skilltron.app.AppHelper.unbind("corporateflow:onActivityDelete", this.removeActivity);
        Skilltron.app.AppHelper.unbind("corporateflow:onFileUploadInProgress", this.updateFileUploadProgress, this);
        Skilltron.app.AppHelper.unbind("corporateflow:onActivityUpdate", this.updateActivity, this);
        Skilltron.app.AppHelper.unbind("corporateflow:onSelectedActivityUpdate", this.updateSelectedActivity, this);
        Skilltron.app.AppHelper.unbind("corporateflow:onActivitySave", this.getModuleActivities);
        Skilltron.app.AppHelper.unbind("corporateflow:onAssetDetailsUpdate", this.updateAssetDetails);
        Skilltron.app.AppHelper.unbind("corporateflow:refreshModuleActivities", this.refreshModuleActivities);        
    },

    updateSelectedActivity: function (updatedSelectedActivity) {
        this.setState({
            selectedActivity: updatedSelectedActivity
        })
    },

    updateActivity: function (updatedActivityData) {
        var moduleData = this.state.moduleData;
        var activities = moduleData.activities;
        var activityToUpdate = activities.find(function (activity) {
            return activity.activityId === updatedActivityData.activityId
        });
        if (activityToUpdate) {
            Object.keys(activityToUpdate).forEach(function (key) {
                if (updatedActivityData.hasOwnProperty(key)) {
                    activityToUpdate[key] = updatedActivityData[key];
                }
            });
        }
        this.setState({
            moduleData: moduleData
        })
    },

    showEmptyData: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.activitiesView.emptyMessage");
        return <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 class-room-view"
                                               iconCls="icon-module2"
                                               displayMsg={infoFetchMessage}
                                               displayAddBtn={false}/>;
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar data-input-form module-details-input-form module-creation live-module-creation selfpaced-full-screen-view",
            S.getLocaleText("skillDetailedView.creation.moduleDetailFetching"), true);
    },

    renderActivitySelectionHeader: function () {
        this.setState({
            showActivitySelectionHeader: true
        })
    },

    inValidateQuiz: function (){
        this.setState({
            isValidQuizStructure: false
        })
    },

    showData: function () {
        var toRender = "", rightPaneCls = "";
        var ctrCls = "col-xs-12 col-lg-offset-1 col-lg-10 data-input-form module-details-input-form module-creation live-module-creation" +
            this.props.componentCls;
        var collapseCls = this.state.isLeftPaneCollapsed ? "collapsed" : "", activityViewCls = "", viewStateCls = "";

        if (this.state.viewState === 1) {
            switch (this.state.viewMode) {
                case 1:
                    rightPaneCls = " module-definition-view";
                    toRender = (<SkilltronUI.view.module.ModuleDefinitionView
                        moduleData={this.state.moduleData}
                        metaData={this.props.metaData}
                        user={this.props.user}
                        skillId={this.props.skillId}
                        userContext={this.props.userContext}
                        onModuleDefined={this.onModuleDefinedComplete}
                        cancelEdit={this.onDefinitionViewCancel}/>);
                    break;
                case 2:
                    toRender = (<SkilltronUI.view.skilldetail.designer.SelfpacedModuleContentFlowView
                        key={this.state.activitiesLoadingState + this.state.updateKey}
                        moduleData={this.state.moduleData}
                        skillId={this.props.skillId}
                        canEdit={this.canEdit()}
                        loadingState={this.state.activitiesLoadingState}
                        onActivitySelection={this.setSelectedActivity}
                        user={this.props.user}
                        fetchingEvaluationDetail={this.state.fetchingEvaluationDetail}
                        onModuleEdit={this.goToDefineView}
                        backToModulesListing={this.backFromContentFlowView}
                        onSurveyEdit={this.enforceNaviagateAndOpenSurveyEditor}
                        onActivitiesFetchCompleted={this.onActivitiesFetchCompleted}
                        onStateUpdate={this.onStateUpdate}
                        userContext={this.props.userContext}
                        onShowActivitySelection={this.renderActivitySelectionHeader}
                        isSurveyAvailableWithQuestion={this.state.isSurveyAvailableWithQuestion}>
                    </SkilltronUI.view.skilldetail.designer.SelfpacedModuleContentFlowView>);
                    break;
                case 3:
                    toRender = (
                        <SkilltronUI.view.skilldetail.designer.ModuleSettingsView
                            moduleData={this.state.moduleData}
                            key={this.state.activitiesLoadingState}
                            skillId={this.props.skillId}
                            user={this.props.user}
                            canEdit={this.canEdit()}
                            saveModule={this.checkModulePriceChangeAndAlert}
                            onModuleSettingsChange={this.updateModuleData}
                            onSettingSave={this.updateMirrorOnSettingSave}
                            workflowList={this.state.workflowList}
                            managerTypes={this.state.managerTypes}
                            workflowListDetails={this.state.workflowListDetails}
                            selectedWorkflowId={this.state.selectedWorkflowId}
                            onWorkflowChange={this.onWorkflowChange}
                            userContext={this.props.userContext}
                            esignaturesTemplates={this.state.esignaturesTemplates}
                            >
                        </SkilltronUI.view.skilldetail.designer.ModuleSettingsView>);
                    break;
                case 4:
                    toRender = <SkilltronUI.view.module.ModuleAnalyticsView
                        updateKey={this.state.analyticsKey}
                        canEdit={this.canEdit()}
                        onRefresh={this.reloadAnalyticsView}
                        user={this.props.user}
                        onAnalyticsClick={this.setSelectedActivity}
                        moduleData={this.state.moduleData}
                        isPublishInProcess={this.state.isPublishInProcess}
                        onModuleProgressUpdate={this.getModuleActivities}
                        moduleMirror={this.state.moduleMirror}
                        ctrCls={"selfpaced-analytics-view"}
                        isNavigatedFromTrainerSkillsViewV2={this.isNavigatedFromTrainerSkillsViewV2(this.props.metaData.programCategoryId)}
                        showAddLearnerToLatestVersionView = {this.toggleVersionModalViewState}
                    />;
                    break;
                case 5:

                    /* toRender = (<SkilltronUI.view.skilldetail.ModuleSurveyManager
                         key="item-7"
                         ctrCls="col-xs-12 full-height"
                         contextData={this.state.moduleData}
                         user={this.props.user}
                         canEdit={this.canEdit()}
                         onSave={this.saveSurveyId}
                         isBatchesAvailable={false}/>);*/
                    var requestUrl = "api/module/getSurveyResponses/{0}/{1}/{2}?isModule={3}".format(this.state.moduleData.surveyId, this.state.moduleData.moduleId, 0, true);
                    toRender = (<div className={"survey-analytics-container "}>
                        <SkilltronUI.view.survey.SurveyQuestionsAnalytics requestUrl={requestUrl}
                                                                          moduleData={this.state.moduleData}
                                                                          contextType={Skilltron.model.Survey.EvaluationContextTypes.MODULE}
                                                                          moduleId={this.state.moduleData.moduleId}
                                                                          evaluationId={this.state.moduleData.evaluationId}
                                                                          isUnSyncedSurvey={this.state.moduleData.isUnSyncedTypeFormSurvey()}
                                                                          canEdit={this.canEdit()}
                                                                          user={this.props.user}
                                                                          ctrCls="survey-analytics-wrapper"
                                                                          surveyId={this.state.moduleData.surveyId}/>
                    </div>);
                    break;
                case 6:
                    activityViewCls = "activity-view";
                    viewStateCls = " view-state-buttons";
                    toRender = this.renderActivity();
                    if(this.state.selectedActivity?.activityType == Skilltron.model.Activity.ActivityTypes.QUIZ_V2){
                        activityViewCls += " quiz-v2"; 
                    }
                    break;
                case 7:
                    toRender = this.renderSurveyDetail();
                    break;
                case 8:
                    toRender = <div className="module-buzz-listing">
                        <Scrollbars>
                            <SkilltronUI.view.corporate.buzz.MyBuzzPostsListingView user={this.props.user}
                                                                                    isFullScreen={true}
                                                                                    shareType={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE}
                                                                                    contextId={this.props.moduleId}
                                                                                    isCommonEntityFilterRequired={false}
                                                                                    isModuleLevelBuzz={true}
                                                                                    userContext={this.props.userContext}/>
                        </Scrollbars>
                    </div>;
                    break;
                case 9:
                    toRender = <ApprovalWorkflowExternalPageView 
                                    user={this.props.user}
                                    userContext={this.props.userContext}
                                    ctrCls={"col-sm-10 col-sm-offset-1 learning-request-tab-view"}
                                    containerCtrCls={"col-xs-12 learning-request-tab-view"}
                                    showParticleLoader={true}
                                    initialPostMessageType={ApprovalWorkflowPostMessageType.APPROVAL_WORKFLOW_WEB_DATA_REQUEST}
                                    page={"entity/{0}/{1}".format(this.state.moduleData.getEntityModuleType(), this.state.moduleData.moduleId)}
                                    postMessage={{
                                        entityName:this.state.moduleData.name
                                    }}
                                />
                    break;
            }
        }


        var headerView = "", fullScreenClass = "";
        if (this.state.viewState === 1 && this.state.viewMode > 1) {
            fullScreenClass = "full-screen-view";
            var selfPacedDefaultNameandImage = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function (module) {
                return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
            });
            var imageUrl = (this.state.moduleData.moduleImageUrl) ? this.state.moduleData.moduleImageUrl : selfPacedDefaultNameandImage.defaultImagePlaceHolder;
            var activityDetail = "", titleCls = "", borderCls = "";
            if (this.state.viewMode === 6) {
                titleCls = "module-detail";
                borderCls = "no-border";
                const ToolTip = this.state.assetDetails !== null ? (<div className="tooltip-text">
                                    <span title={this.state.assetDetails.fileName}>
                                        {"{0} : {1}".format(S.getLocaleText("common.fileName"),this.state.assetDetails.fileName)}
                                    </span>
                                    {this.state.assetDetails.size
                                        && (<span>
                                            {"{0} : {1}".format(S.getLocaleText("common.size"),this.state.assetDetails.size)}
                                        </span>)}
                                </div>) : '';

                const betaTag = isActivityBeta(this.state.selectedActivity.activityType,this.props.user) ? <BetaTag tagCls="activity-beta-tag"/> : '';

                var activityDisplayMeta = this.state.selectedActivity.getActivityTypeDisplayMeta();
                activityDetail = <div className={"activity-detail title-container"}>
                    <div className={" title"}>
                        <div className="module-name-container">

                            <span className={"module-name"}>{this.state.selectedActivity.name}</span>
                            {betaTag}
                            {this.state.assetDetails !== null && (<SkilltronUI.util.Tooltip
                                position={Skilltron.model.PositionTypes.BOTTOM}
                                ctrCls={"tooltip-dark"}
                                rawHtml={ToolTip}>
                                <AppIcon  iconCls="icon-info"/>
                            </SkilltronUI.util.Tooltip>)}
                        </div>
                        {activityDisplayMeta.estimatedTime > 0 ? <div className={"info-text volume-display"}>
                                <span className={"volume-text"}>{activityDisplayMeta.volumeDisplay}</span>
                            {activityDisplayMeta.unit}
                        </div> : ""}
                    </div>
                </div>;
            }

            var moduleDescription = Skilltron.model.quiz.QuizQuestion.getQuestionAsText(this.state.moduleData.description);
            if (this.state.showActivitySelectionHeader) {
                headerView = (<div className={"module-header col-xs-12"}>
                    <div className={"back-button-container"}>
                        <SkilltronUI.util.BackNavigationControl ref={"navBackButton"} ctrCls={"trainer-back-btn"}
                                                                onBack={this.goUpToSkillDetailedView}/>
                    </div>
                    <div className={" title-container "}>
                        <div className={"image"}>
                            <SkilltronUI.util.SlickImage ctrCls={"new-module-image corp-image-holder "}
                                                         imageUrl={imageUrl}/>
                        </div>
                        <div className={"title"}>
                            <span className={"module-name"} title={this.state.moduleData.name}>{this.state.moduleData.name}</span>
                            <span className={"module-desc"} title={this.state.moduleData.description}>{this.state.moduleData.description}</span>

                        </div>
                        <div className="edit-icon" onClick={this.goToDefineView}>
                            <AppIcon iconCls="corp-icon-edit-36" isNewIcon={true}/>
                            <span className="edit-title">{S.getLocaleText("common.edit")}</span>
                        </div>
                    </div>
                </div>)
            } else {
                var hideHeaderCls = this.state.selectedActivity?.activityType == Skilltron.model.Activity.ActivityTypes.QUIZ_V2 ? " hide" : "";
                headerView = (<div className={"module-header col-xs-12" + hideHeaderCls}>
                    <div className={"back-button-container " + borderCls}>
                        <SkilltronUI.util.BackNavigationControl
                            ref={"navBackButton"}
                            onBack={this.goUpToSkillDetailedView}
                            isDisabled={this.state.isFileUploadInProgress}
                            ctrCls={"trainer-back-btn"}/>
                    </div>
                    <div className={" title-container " + titleCls}>
                        <div className={"image"}>
                            <SkilltronUI.util.SlickImage ctrCls={"new-module-image corp-image-holder "}
                                                         imageUrl={imageUrl}/>
                        </div>
                        <div className={"title"}>
                            <span className={"module-name"} title ={this.state.moduleData.name}>{this.state.moduleData.name}</span>
                            <span className={"module-desc"} title={moduleDescription}>{moduleDescription}</span>
                            {(this.state.viewMode !== 6 && this.canEdit() && !this.state.moduleData.isGoOneModule()) &&
                                <AppButton clickHandler={this.goToDefineView} buttonCls="edit-icon"
                                           buttonIconCls="corp-icon-edit-36" isNewIcon={true}/>}
                        </div>
                    </div>
                    {activityDetail}
                    {this.renderVersionDropDown()}
                    <div className={"action-buttons " + viewStateCls} key={this.state.updateKey}>                        
                        {this.getButtonsForCurrentTab()}
                    </div>
                </div>)
            }
        }


        return (<div 
                ref={"selfpacedWrapperRef"}
                className={"row v-span-viewport-below-top-bar new-module-creation-view skill-details class-room-view" +
                " selfpaced-module-view {0} ".format(fullScreenClass) + collapseCls}                
                >
            {headerView}
            <div className={"col-xs-12 class-room-right-pane " + activityViewCls + rightPaneCls}>
                {!this.state.showActivitySelectionHeader && <div className="tab-cover">
                    {this.renderTabs()}
                </div>}
                {toRender}
                {this.checkAndDisplayModuleReopenConfirmation()}
                {this.checkAndDisplayEsignReopenConfirmation()}
            </div>
            {this.renderPublishSetting()}
            {this.renderPriceAlert()}
            {this.renderVersionModal()}
            {this.renderModuleDeleteConfirmationModal()}
        </div>);
    },

    reloadAnalyticsView: function () {
        this.setState({
            analyticsKey: new Date().valueOf()
        })
    },

    getModuleEsignature : function ()  {
        var isBuzzViewMode = JSON.parse(Skilltron.app.AppHelper.getModuleTabView());
        var moduleId =  this.props.moduleId
        var moduleData =  this.state.moduleData;
        var me =  this;
        GetEsignatureTemplate(moduleId)
            .then((response) => {
                if (response) {
                    const template = {
                        label: response.actionName,
                        value: response.signatureId,
                    };
                    moduleData.setEsignatureState(Skilltron.model.skill.SkillModule.eSignatureState.NO_CHANGE);
                    moduleData.setEsignatureTemplate(template);
                }
                else{
                    moduleData.setEsignatureState(Skilltron.model.skill.SkillModule.eSignatureState.NOT_STARTED);
                }
                me.updateModuleData(moduleData);
                this.setState({
                    viewMode: isBuzzViewMode || 2,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                })
            }).finally(() =>{
                 if (moduleData.activityCount > 0) {
                    me.getModuleActivities();
                } else {
                    this.setState({
                        activitiesLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        showActivitySelectionHeader: true
                    });
                }
            })
    },

    getAllSignatureTemplates : function () {
        const moduleData =  this.state.moduleData;
        const shouldCallApi =  moduleData.isModulePublished()
        if (!shouldCallApi){
            GetAlleSignatureTemplate()
            .then((response) => {
                const data = response ? response.data : [];
                this.setState({
                    esignaturesTemplates: data,
                });
            });
        }
    },

    updateEsignature: function (callback){
        var moduleData =   this.state.moduleData
        callback = callback ?? Utils.emptyFn;
        const me = this;
        if (moduleData.isEsignatureCompleted()){
            UpdateEsignatureTemplateForModule(moduleData.moduleId,moduleData.eSignatureTemplate.value)
                .then(() => {
                    moduleData.setEsignatureState(Skilltron.model.skill.SkillModule.eSignatureState.NO_CHANGE);
                })
                .finally(()=>{
                    callback();
                    me.updateModuleData(moduleData);
                })
        }
        else{
            callback();
        }
    },

    onModulePublish:function (){
        const moduleData =  this.state.moduleData
        if (moduleData.evaluationId !== 0) {
             this.getEvaluationId()
        }
        moduleData.setPublishDate(moment());
        this.updateModuleData(moduleData);
    },

    renderPublishSetting: function () {
        var publishSetting = "";
        if (this.state.showPublishSettings) {
            publishSetting = <SkilltronUI.view.skilldetail.designer.PublishSettings user={this.props.user}
                                                                                    key={this.state.updateKey}
                                                                                    onPublish={this.onModulePublish}
                                                                                    areActivitiesValid={this.areActivitiesValid()}
                                                                                    onClose={this.hidePublishOptions}
                                                                                    onPublishLater={this.savePublishLaterConfiguration}
                                                                                    userContext={this.props.userContext}
                                                                                    moduleData={this.state.moduleData}
                                                                                    updateModuleStateInVersionList={this.updateModuleStateInVersionList}
                                                                                    updateEsignature = {this.updateEsignature}/>
        }
        return publishSetting;
    },

    areActivitiesValid: function () {
        var allValid = this.state.moduleData.activities.length > 0;
        var multiLangEnabled = this.props.user.isMultiContentLanguageEnabled();
        if (multiLangEnabled) {
            return this.areAllGroupHasAValidActivity();
        }
        this.state.moduleData.activities.forEach(function (a) {
            allValid = allValid && a.isActivityValid();
        });
        return allValid;
    },

    createModuleLevelBuzz: function () {
        Skilltron.app.AppHelper.fire("corporateflow:onBuzzCreate", null);
    },

    areAllGroupHasAValidActivity: function () {
        var activities = this.state.moduleData.activities;
        var validActivitiesInGroup = [], uniqueGroupIds = [];
        activities.forEach(function (activity) {
            var validActivityInGroup = activities.find(function (activityEntry) {
                return activityEntry.groupId === activity.groupId && activityEntry.isValid;
            });
            if (validActivityInGroup) {
                activity = validActivityInGroup;
                var groupIndex = validActivitiesInGroup.findIndex(function (validActivity) {
                    return validActivity.groupId === activity.groupId;
                });
                if (groupIndex === -1 || activity.groupId === 0) {
                    validActivitiesInGroup.push(activity);
                }
            }
        });
        activities.forEach(function (activity) {
            if (!uniqueGroupIds.contains(activity.groupId)) {
                uniqueGroupIds.push(activity.groupId);
            }
        });
        return (uniqueGroupIds.length === validActivitiesInGroup.length);
    },

    enforceNaviagateAndOpenSurveyEditor: function (e, mode) {
        this.setState({
            toEnforceNavigate: true,
            isSurveyInView: true
        }, function () {
            this.openSurveyEditor(e, mode);
        })
    },

    openSurveyEditor: function (e, mode) {
        if (mode === 2) {
            if (this.state.moduleData.isUnSyncedTypeFormSurvey()) {
                this.getSurveyPreviewUrl();
            } else {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay survey-preview-overlay">
                            <div className={"survey-preview-container"}>
                                <AppButton buttonCls="close-alert-button"
                                           buttonIconCls="icon-wrong"
                                           clickHandler={function () {

                                               Skilltron.app.AppHelper.hideUserAlert()
                                           }}/>
                                <SkilltronUI.view.survey.SurveyAuthoringManager
                                    contextData={this.state.moduleData}
                                    evaluationId={this.state.moduleData.evaluationId}
                                    canEdit={this.canEdit() || this.props.user.canPublishSelfPacedModules()}
                                    onSave={this.updateSurveyToModule}
                                    showPreview={true}
                                    onSurveyUpdate={this.updateSurveyToModule}
                                    user={this.props.user}
                                    onClose={function () {
                                        Skilltron.app.AppHelper.hideUserAlert();
                                    }}
                                    surveyType={Skilltron.model.Survey.EvaluationContextTypes.MODULE}
                                    isSurveyAvailableWithQuestion={this.state.isSurveyAvailableWithQuestion}/>
                            </div>
                        </SkilltronUI.util.LocalizedOverlay>)
                });
            }
        } else {
            this.setState({
                viewMode: 7
            });
        }
    },

    getSurveyPreviewUrl: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.fetchingFeedbackPreview")
        });
        var me = this;
        var getSurveyUrlOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTypeformPreviewUrl/{0}".format(this.state.moduleData.surveyId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    surveyPreviewUrl: JSON.parse(data),
                    viewMode: 7
                });
            }
        });
        getSurveyUrlOperation.submitRequest();
    },

    setSelectedActivity: function (selectedActivity, defaultToAnalyticsMode, previousViewMode, autoTranslate) {
        this.prevViewMode = previousViewMode || this.state.viewMode
        if (!autoTranslate) {
            this.setState({
                viewMode: 6,
                activityLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
                selectedActivity: selectedActivity,
                currentLanguage:  selectedActivity.contentLanguage,
                defaultToAnalyticsMode: defaultToAnalyticsMode === true
            }, function () {
                if (selectedActivity.isNew()) {
                    Skilltron.app.AppHelper.setActivityCreationMode();
                } else {
                    sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_INITIAL_CREATION_MODE);
                }
            });
        }
    },

    resetAnalyticsMode: function () {
        this.setState({
            defaultToAnalyticsMode: false
        })
    },

    renderSurveyDetail: function () {
        if (this.state.moduleData.isUnSyncedTypeFormSurvey()) {
            var iframeAttributes = {};
            iframeAttributes.src = this.state.surveyPreviewUrl;
            return <div className={"setting-overlay"}>
                <div className="col-xs-11 advance-setting-alert survey-preview-alert user-selection-alert">
                    <div className={"popup-heading"}>
                        <div className={"heading-close-btn"}>
                            <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"+"}
                                       clickHandler={this.backToListing}/>
                        </div>
                    </div>
                    <iframe {...iframeAttributes} id="surveypreview" className="survey-prview-iframe"/>
                </div>
            </div>;
        }
        return <SkilltronUI.view.survey.SurveyAuthoringManager
            contextData={this.state.moduleData}
            evaluationId={this.state.moduleData.evaluationId}
            canEdit={this.canEdit() || this.props.user.canPublishSelfPacedModules()}
            onSave={this.updateSurveyToModule}
            onSurveyUpdate={this.updateSurveyToModule}
            user={this.props.user}
            onClose={function () {
                Skilltron.app.AppHelper.hideUserAlert();
            }}
            surveyType={Skilltron.model.Survey.EvaluationContextTypes.MODULE}
            isSurveyAvailableWithQuestion={this.state.isSurveyAvailableWithQuestion}/>;
    },

    updateSurveyToModule: function (evaluationData) {
        this.state.moduleData.setEvaluationId(evaluationData.data.moduleSurveyData.evaluationId);
        this.onStateUpdate();
    },

    renderActivity: function () {
        var activities = this.state.moduleData.activities;
        let activity=activities.find(activity=> activity.activityId !== this.state.selectedActivity.activityId && activity.groupId === this.state.selectedActivity.groupId && activity.documentFileExtension);
        var groupActivities = activities.filter(function (activity) {
            return (activity.groupId === this.state.selectedActivity.groupId);
        }, this);
        var isSkillMaster = this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
            canEdit = (((isSkillMaster && this.state.moduleData.isDraft() && this.props.user.canAddSelfPacedModules()) && this.canEdit()) && !this.state.selectedActivity.isConsumed);
        return <SkilltronUI.view.ActivityViewHelper ctrCls="full-height" onDone={this.proceedToCloseActivity}
                                                    ref={"activityView"}
                                                    user={this.props.user}
                                                    isEditable={canEdit}
                                                    isFirstActivity={groupActivities === 1}
                                                    defaultToAnalyticsMode={this.state.defaultToAnalyticsMode}
                                                    onCancel={this.backToListing}
                                                    onAnalyticsClose={this.resetAnalyticsMode}
                                                    moduleId={this.state.moduleData.moduleId}
                                                    moduleStatus={this.state.moduleData.state}
                                                    moduleType={this.state.moduleData.moduleType}
                                                    moduleAuthorUserId={this.state.moduleData.authorUserId}
                                                    subjectId={this.props.skillId}
                                                    activities={this.state.moduleData.activities}
                                                    activityData={this.state.selectedActivity}
                                                    userContext={this.props.userContext}
                                                    inValidateQuiz={this.inValidateQuiz}
                                                    isValidQuizStructure={this.state.isValidQuizStructure}
                                                    activityGroupFileType={activity? activity.documentFileExtension : ""}
                                                    updateActivityData={this.updateActivityData}
                                                    setIsInFlashcardEditTheme={this.setIsInFlashcardEditTheme}
                                                    isReopened={this.state.moduleData.isDraft()&&(this.state.moduleData.isInReOpenedState()||this.state.moduleData.isReopened)}
                                                    showMandatoryActivityPopup={this.showMandatoryActivityPopupOnUpdateSetting}
                                                    moduleData={this.state.moduleData}
                                                    getModuleActivities={this.getModuleActivities}
                                                    />
    },

    proceedToCloseActivity: function (activityInfo) {
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            throw "Need to Implement Learner part";
        } else { // SkillMaster
            var activities = this.state.moduleData.activities;
            var activityToUpdate = activities.find(function (a) {
                return a.activityId === this.state.selectedActivity?.activityId;
            }, this);
            if(activityToUpdate) {
                if (!this.state.moduleData.isDraft()) {
                    if (activityInfo) {
                        if (activityInfo.metaInformation) {
                            activityToUpdate.setMetaInformation(activityInfo.metaInformation);
                        }
                        if (typeof activityInfo.isRevealed !== "undefined") {
                            activityToUpdate.setIsRevealed(activityInfo.isRevealed);
                        }
                        if (activityInfo.estimatedDuration) {
                            activityToUpdate.setEstimatedDuration(activityInfo.estimatedDuration);
                            this.state.selectedActivity.setEstimatedDuration(activityInfo.estimatedDuration);
                        }
                        if (typeof activityInfo.isMandatory !== "undefined") {
                            activityToUpdate.setIsMandatory(activityInfo.isMandatory);
                        }
                        if (typeof activityInfo.isDownloadable !== "undefined") {
                            activityToUpdate.setIsDownloadable(activityInfo.isDownloadable);
                        }
                        // } else {
                        //     activityToUpdate.setVolume(activityVolume);
                    }
                    this.setState({
                        activities: activities,
                        activitiesLoadingState: (activities.length > 0) ?
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        showActivitySelectionHeader: activities.length === 0
                    }, function () {
                        //this.backToListing();
                        Skilltron.app.AppHelper.fire("corporateflow:onActivitySave", this);
                    });
    
                } else {
                    if (activityInfo) {
                        if (typeof activityInfo.activityVolume !== "undefined" && activityInfo.activityVolume !== null)
                            activityToUpdate.setVolume(activityInfo.activityVolume);
                        if (activityInfo.metaInformation) {
                            activityToUpdate.setMetaInformation(activityInfo.metaInformation);
                        }
                        if (typeof activityInfo.isRevealed !== "undefined") {
                            activityToUpdate.setIsRevealed(activityInfo.isRevealed);
                        }
                        if (activityInfo.estimatedDuration) {
                            activityToUpdate.setEstimatedDuration(activityInfo.estimatedDuration);
                            this.state.selectedActivity.setEstimatedDuration(activityInfo.estimatedDuration);
                        }
                        if (typeof activityInfo.isMandatory !== "undefined") {
                            activityToUpdate.setIsMandatory(activityInfo.isMandatory);
                        }
                        if (typeof activityInfo.isActivityValid !== "undefined") {
                            activityToUpdate.setValid(activityInfo.isActivityValid);
                        }
                        if (typeof activityInfo.isDownloadable !== "undefined") {
                            activityToUpdate.setIsDownloadable(activityInfo.isDownloadable);
                        }
                        // } else {
                        //     activityToUpdate.setVolume(activityVolume);
                    }
                    this.setState({
                        activities: activities,
                        activitiesLoadingState: (activities.length > 0) ?
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        showActivitySelectionHeader: activities.length === 0
                    }, function () {
                        // this.backToListing();
                        Skilltron.app.AppHelper.fire("corporateflow:onActivitySave", this);
                        Skilltron.app.AppHelper.fire("corporateflow:onSelectedActivityUpdate", activityToUpdate);
    
                    });
                }
            }
        }
    },

    backToListing: function () {
        this.setState({
            selectedActivity: null,
            viewMode: this.prevViewMode,
            defaultToAnalyticsMode: false,
            isSurveyInView: false
        });
    },

    updateModuleData: function (updatedModule) {
        this.setState({
            moduleData: updatedModule,
            updateKey: new Date().valueOf()
        });
    },

    goToNextTab: function () {
        this.setState({
            viewMode: this.state.viewMode + 1
        });
    },

    openPublishOptions: function () {
        var canPublish = this.state.moduleData.activities.some(activity => activity.isMandatory);
        if(canPublish) {
            this.checkModulePriceChangeAndAlert(true);
        }
        else {
            this.showMandatoryActivityPopup();
        }
    },

    showMandatoryActivityPopupOnUpdateSetting: function(){
        this.showAlert(S.getLocaleText("skillDetailedView.mandatoryActivityMsgInSetting"),
                            () => {Skilltron.app.AppHelper.hideUserAlert()} ,
                            S.getLocaleText("common.error"));
    },

    showMandatoryActivityPopup: function(){
        this.showAlert(S.getLocaleText("skillDetailedView.mandatoryActivityMsg"),
                            () => {Skilltron.app.AppHelper.hideUserAlert()} ,
                            S.getLocaleText("common.error"));
    },

    hidePublishOptions: function () {
        this.setState({
            showPublishSettings: false
        });
    },

    updateProcessStatus: function (status) {
        this.setState({
            isPublishInProcess: status
        })
    },

    getButtonsForCurrentTab: function () {
        var moduleData = this.state.moduleData;
        var isSurveyAvailable = (moduleData.evaluationId !== 0 || (typeof (moduleData.surveyId) !== "undefined" && moduleData.surveyId !== null && moduleData.surveyId !== ""));
        var closeModule = true;
        var cancelBtnLabel = S.getLocaleText("common.closeButton");
        if (isSurveyAvailable && this.state.viewMode === 7) {
            closeModule = false;
        } else if (!moduleData.isDraft()) {
            cancelBtnLabel = S.getLocaleText("common.closeButton");
        }
        var buttons = [<SkilltronUI.util.BackNavigationControl ctrCls={"close-icon secondary-button"}
                                                               key={"button-1-{0}".format(this.state.viewMode)}
                                                               displayLabel={cancelBtnLabel}
                                                               displayType={Skilltron.model.BackNavDisplayType.BUTTON}
                                                               onBack={this.goUpToSkillDetailedView.bind(null, closeModule)}/>];
        var areActivitiesAreValid = this.areActivitiesValid();
        var isDueNotSet = ((moduleData.isFixedDueDate && moduleData.moduleDueDate === null) || (!moduleData.isFixedDueDate && moduleData.moduleCompletionDays === 0));
        var toolTipText = "";
        if (!areActivitiesAreValid) {
            toolTipText = S.getLocaleText("skillDetailedView.creation.selfpacedActivityvalidation")
        } else if (isDueNotSet) {
            toolTipText = S.getLocaleText("skillDetailedView.creation.checkDueDate");
        }

        const isEsignatureInProgress=  moduleData.isEsignatureInProgress()
        const showReopenForLatestVersion = moduleData.isLatestVersionModule();
        const showReopenInActualFlow = this.props.user.canPublishSelfPacedModules() && !this.state.moduleData.isGoOneModule();
        const versionConfig = this.props.user.getPlatformModuleConfiguration().getVersionConfig();
        const canShowReopen = ( versionConfig?.isVersionEnabled && moduleData?.isVersionedModule() ) ? showReopenForLatestVersion : showReopenInActualFlow;
        switch (this.state.viewMode) {
            case 1:
                break;
            case 2:
                if (moduleData.isDraft()) {
                    if (moduleData.isInReOpenedState() || moduleData.isReopened) {
                        if (this.props.user.canPublishSelfPacedModules()) {
                            buttons.splice(0, 0, <AppButton buttonCls={"filled-button cta-button"}
                                                            key={"button-2"}
                                                            tooltipText={toolTipText}
                                                            disabled={!areActivitiesAreValid || isDueNotSet}
                                                            buttonIconcls={"icon-reupload"}
                                                            buttonLabel={"moduleDetailedView.proceedRepublish"}
                                                            clickHandler={this.saveAndRepublish}/>)
                        }
                    } else {
                        buttons.push(<AppButton buttonCls={"filled-button "}
                                                key={"button-2"}
                                                buttonLabel={"common.nextButton"}
                                                disabled={this.state.moduleData.activities.length === 0}
                                                clickHandler={this.goToNextTab}/>);
                    }
                } else {
                    if (canShowReopen) {
                        buttons.splice(0, 0, <AppButton buttonCls={"cta-button"}
                                                        key={"button-2"}
                                                        buttonIconCls={"icon-reupload"}
                                                        disabled={this.state.isPublishInProcess}
                                                        buttonLabel={S.getLocaleText("skillDetailedView.reopen")}
                                                        clickHandler={this.triggerEsignOrModuleReOpenConfirmation}/>);
                    }
                }
                break;
            case 3:
                if (moduleData.isDraft()) {
                    if (moduleData.isInReOpenedState() || moduleData.isReopened) {
                        if (this.props.user.canPublishSelfPacedModules()) {
                            buttons.splice(0, 0, <AppButton buttonCls={"filled-button cta-button"}
                                                            key={"button-2"}
                                                            tooltipText={toolTipText}
                                                            disabled={!areActivitiesAreValid || isDueNotSet}
                                                            buttonIconcls={"icon-reupload"}
                                                            buttonLabel={"moduleDetailedView.proceedRepublish"}
                                                            clickHandler={this.saveAndRepublish}/>)
                        }
                    } else if (!moduleData.isInReOpenedState() && !moduleData.isReopened) {
                        if (this.props.user.canPublishSelfPacedModules()) {
                            var proceedBtnLabel = (moduleData.isOptedPublishLater) ? S.getLocaleText("moduleDetailedView.proceedSchedulePublish").format(moment(moduleData.publishDate).format("MMM Do, YYYY")) : S.getLocaleText("moduleDetailedView.proceedPublish");
                            buttons.push(<AppButton buttonCls={"filled-button"}
                                                    key={"button-2"}
                                                    tooltipText={toolTipText}
                                                    disabled={!areActivitiesAreValid || isDueNotSet || isEsignatureInProgress}
                                                    buttonLabel={proceedBtnLabel}
                                                    clickHandler={this.openPublishOptions}/>);
                        }
                    }
                } else {
                    if (canShowReopen) {
                        buttons.splice(0, 0, <AppButton buttonCls={"cta-button"}
                                                        key={"button-2"}
                                                        buttonIconCls={"icon-reupload"}
                                                        disabled={this.state.isPublishInProcess}
                                                        buttonLabel={S.getLocaleText("skillDetailedView.reopen")}
                                                        clickHandler={this.triggerEsignOrModuleReOpenConfirmation}/>);
                    }
                }
                break;
            case 4:
                if (!moduleData.isDraft() && canShowReopen) {
                    buttons.splice(0, 0, <AppButton buttonCls={"cta-button"}
                                                    key={"button-2"}
                                                    buttonIconCls={"icon-reupload"}
                                                    disabled={this.state.isPublishInProcess}
                                                    buttonLabel={S.getLocaleText("skillDetailedView.reopen")}
                                                    clickHandler={this.triggerEsignOrModuleReOpenConfirmation}/>);
                }
                break;
            case 5:
                if (!moduleData.isDraft() && canShowReopen) {
                    buttons.splice(0, 0, <AppButton buttonCls={"cta-button"}
                                                    key={"button-2"}
                                                    buttonIconCls={"icon-reupload"}
                                                    disabled={this.state.isPublishInProcess}
                                                    buttonLabel={S.getLocaleText("skillDetailedView.reopen")}
                                                    clickHandler={this.triggerEsignOrModuleReOpenConfirmation}/>);
                }
                break;
            case 6:
                buttons = [];
                return this.renderActivityViewControls();
            case 7:
                break;
            case 9:
                break;
        }
        if (this.canEdit() && ([2, 3].contains(this.state.viewMode))) {
            var buttonText = S.getLocaleText("common.saveAsDraftButton");
            if (!moduleData.isDraft()) {
                buttonText = S.getLocaleText("common.saveButton");
            }
            buttons.splice(0, 0, <AppButton buttonCls={"cta-button"}
                                            buttonIconCls={"icon-save"}
                                            disabled={isEsignatureInProgress}
                                            key={"button-5"}
                                            buttonLabel={buttonText}
                                            clickHandler={() => this.checkModulePriceChangeAndAlert(false,this.updateEsignature())}/>);
        }

        return buttons;
    },

    checkAndDisplayModuleReopenConfirmation: function () {
        if (!this.state.showReopenConfirmationPopup) {
            return "";
        }
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <div className="module-buttons-container corp-user-confirm-box">
                    <div className="heading-text">
                        {S.getLocaleText("skillDetailedView.reopenModuleConfirmationText")}
                    </div>
                    <AppButton buttonLabel="common.yesButton" buttonCls="action text-uppercase"
                               buttonIconCls="icon-okay"
                               clickHandler={this.checkForParseAndReopen}/>
                    <AppButton buttonLabel="common.noButton" buttonCls="secondary-button text-uppercase"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.hideModuleReopenConfirmation}/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>);
    },

    checkAndDisplayEsignReopenConfirmation: function () {
        if (!this.state.showEsignatureReopenPopup) {
            return "";
        }
        return (
            <GenericConfirmationModal 
                description={S.getLocaleText("eSignature.trainerView.reopenMsg")} 
                primaryBtnText={S.getLocaleText("common.yesProceedLabel") }
                secondaryBtnText={S.getLocaleText("common.cancelButton")}
                primaryAction={this.checkForParseAndReopen}
                secondaryAction={this.hideEsignReopenConfirmation}
            />);
    },

    triggerEsignOrModuleReOpenConfirmation: function () {
        const moduleData = this.state.moduleData;
        if (moduleData.eSignatureTemplate){
            this.setState({
            showEsignatureReopenPopup: true
        });
        }
        else{
            this.setState({
            showReopenConfirmationPopup: true
        });
        }
       
    },

    hideEsignReopenConfirmation: function (e) {
        e.stopPropagation();
        this.setState({
            showEsignatureReopenPopup: false
        });
    },

    hideModuleReopenConfirmation: function (e) {
        e.stopPropagation();
        this.setState({
            showReopenConfirmationPopup: false
        });
    },


    getUnParsedActivities: function () {
        return this.state.moduleData.activities
                                    .filter(activity => {
                                        let activityParsingStatus = isJSON(activity.metaInformation) ? JSON.parse(activity.metaInformation)?.activityParsingStatus : null;
                                        let isActivityNotParsed = !activityParsingStatus || activityParsingStatus == Skilltron.model.Activity.ActivityParsingStatus.NOT_PARSED
                                        let isVideoActivityWithLimt = activity.activityType == Skilltron.model.Activity.ActivityTypes.VIDEO && activity.volume <= Skilltron.model.FileProcessing.VideoLimitForParserInMts;
                                        let isDocumentActivityWithLimit = activity.activityType == Skilltron.model.Activity.ActivityTypes.DIGITAL_WHITEBOARD && activity.volume <= Skilltron.model.FileProcessing.DocumentLimitForParserInCount
                                        return activity.isValid 
                                            && Skilltron.model.Activity.GenAiSupportedActivities.contains(activity.activityType)
                                            && isActivityNotParsed
                                            && Skilltron.model.FileProcessing.SupportedParserFileExtension.contains(activity.documentFileExtension.replace('.','')) 
                                            && (isVideoActivityWithLimt || isDocumentActivityWithLimit)
                                    })
                                    
    },

    checkForParseAndReopen: function (e) {
        e.stopPropagation();
        this.setState({
            showReopenConfirmationPopup: false,
            showEsignatureReopenPopup: false
        });
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.moduleReopenInProgress")});

        var unParsedActivities = this.getUnParsedActivities();
        var activitiesIdsToParse = unParsedActivities.map(activity => activity.activityId);
        if(this.props.user.isGenAiQuizAuthoringEnabled() && unParsedActivities.length > 0) {
            const payload = {
                serverAPI: Skilltron.app.AppHelper.getMonolithApiUrl("") || Skilltron.app.AppHelper.getServerUrl(""),
                modularAPI: Skilltron.app.AppHelper.getModularMonolithApiUrlFromMSVC("") || Skilltron.app.AppHelper.getModularMonolithApiUrl(""),
                dbPointer: this.props.user.dbPointer.toLowerCase(),
                moduleType: this.props.moduleType,
                moduleId: this.props.moduleId,
                activityIds: activitiesIdsToParse,
                raiseEvent: true
            }
            parseContentForQuizGeneration(payload)
                .then(() => {
                    this.proceedModuleReopen(activitiesIdsToParse);
                    unParsedActivities.forEach(activity => {
                        var metaData = isJSON(activity.metaInformation) ? JSON.parse(activity.metaInformation) : {};
                        metaData.activityParsingStatus = Skilltron.model.Activity.ActivityParsingStatus.IN_PARSING_QUEUE;
                        activity.setMetaInformation(JSON.stringify(metaData));
                    })  
                })
        }
        else {
            this.proceedModuleReopen();
        }
    },

    proceedModuleReopen: function (activitiesIdsToParse = []) {
        
        var me = this;
        const { moduleData } = this.state;
        const { moduleId } = moduleData;
        const payload = {
            activitiesIdsParsed :activitiesIdsToParse
        }
        const versionConfig = me.props.user.getPlatformModuleConfiguration().getVersionConfig();
        var deleteModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/reopen/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(payload),
            callback: function (data) {
                me.clearCacheOnSkillAndModuleListScreen();
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                if (result) {
                    moduleData.setState(result);
                    moduleData.setIsReopened(true);
                    if(moduleData?.isVersionEnabled && versionConfig?.isVersionEnabled){
                        me.updateModuleStateInVersionList(result)
                    }
                    me.setState({
                        viewMode: 2
                    }, function () {
                        if (moduleData.isDraft() && !moduleData.isInReOpenedState() && moduleData.evaluationRunId > 0) {
                            me.deleteEvaluationRun();
                        }
                        me.updateSurveyStateInEvaluation();
                    });
                }
            }
        });
        deleteModuleOperation.submitRequest();
    },

    updateSurveyStateInEvaluation ( status = EvaluationFeedback.EvaluationStatus.DRAFT) {
        const moduleData = this.state.moduleData;
        if (moduleData.isSurveyEnabled && moduleData?.evaluationId) {
            const updateSurveyAvailabilityOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/updatePublishStatusOfEvaluation"),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                parameterString: JSON.stringify({
                    EvaluationId: moduleData.evaluationId,
                    Status: status
                })
            });
            updateSurveyAvailabilityOperation.submitRequest();
        }
    },

    deleteEvaluationRun: function () {
        var me = this;
        if (this.state.moduleData.evaluationId > 0) {
            var deleteEvaluationRunOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/deleteEvaluationRunsOfEntity?evaluationId={0}").format(this.state.moduleData.evaluationId),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: "DELETE",
                callback: function (data) {
                    me.state.moduleData.setEvaluationRunId(0)
                }
            });
            deleteEvaluationRunOperation.submitRequest();
        }
    },

    saveAndRepublish: function () {
        var canRePublish = this.state.moduleData.activities.some(activity => activity.isMandatory);
        if(canRePublish) {
            this.checkModulePriceChangeAndAlert(false, this.rePublishModule, true);
        }
        else {
            this.showMandatoryActivityPopup();
        }
    },

    rePublishModule: function () {
        var me = this;
        const { moduleData } = this.state;
        const { user } = me.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("moduleDetailedView.modulepublish.republishing")});
        var republishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/rePublish/{1}".format(moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                me.clearCacheOnSkillAndModuleListScreen();
                Skilltron.app.AppHelper.hideLoadingMask();
                moduleData.setState(Skilltron.model.skill.SkillModule.States.REPUBLISHED);
                moduleData.setIsReopened(false);
                if(moduleData.isVersionedModule() && versionConfig?.isVersionEnabled){
                    me.updateModuleStateInVersionList(Skilltron.model.skill.SkillModule.States.REPUBLISHED)
                }
                me.setState({}, function () {
                    const { evaluationId, evaluationRunId } = moduleData;
                    if(evaluationId === 0) { return; }
                    if(evaluationRunId === 0){
                        me.getEvaluationId();
                    } else {
                        me.updateSurveyStateInEvaluation(EvaluationFeedback.EvaluationStatus.PUBLISHED);
                    }
                });
            }
        });
        republishModuleOperation.submitRequest();
    },

    checkModulePriceChangeAndAlert: function (openPublish, callback, isRepublishSave = false) {
        this.callback = callback || Utils.emptyFn;
        var state = this.state.moduleData, mirror = this.state.moduleMirror;
        if ((state.modulePrice !== mirror.modulePrice) || (state.rewardPoint !== mirror.rewardPoint)) {
            this.setState({
                showPriceAlert: true
            }, function () {
                if (openPublish === true) {
                    this.setState({
                        showPublishSettings: true
                    });
                }
            });
        } else {
            if (openPublish === true) {
                this.setState({
                    showPublishSettings: true
                }, function () {
                    this.saveUpdatedModule(false, isRepublishSave);
                });
            } else {
                this.saveUpdatedModule(false, isRepublishSave);
            }
        }
    },

    hidePriceAlert: function () {
        this.setState({
            showPriceAlert: false,
            showPublishSettings: false
        });
    },

    renderPriceAlert: function () {
        var toRender = "";
        if (this.state.showPriceAlert) {
            toRender = <div className={"setting-overlay enrollment-wallet-overlay"}>
                <div className="col-xs-5 advance-setting-alert wallet-price-deduction-detail">
                    <div className={"popup-heading"}>
                        {S.getLocaleText("skillDetailedView.creation.priceEditAlert")}
                    </div>
                    <div className={"setting-container"}>
                        <div className={"button-container"}>
                            <AppButton clickHandler={this.hidePriceAlert} buttonCls="edit-icon secondary-button"
                                       buttonLabel="common.cancelButton"/>
                            <AppButton clickHandler={this.saveUpdatedModule} buttonCls="edit-icon"
                                       buttonLabel={S.getLocaleText("common.apply")}/>
                        </div>
                    </div>
                </div>
            </div>;
        }
        return toRender;
    },

    clearCacheOnSkillAndModuleListScreen() {
        this.props.setRefreshModule({
            refreshModule: true
        })
        this.props.setRefreshSkill({
            refreshSkill: true
        })
    },

    saveApprovalWorkflowForEntity: function () {
        const {
            moduleData,
            selectedWorkflowId,
            workflowListDetails
        } = this.state;

        var payload = {
            workflowId: selectedWorkflowId,
            existingWorkflowId: moduleData.approvalWorkflowId,
            entityId: moduleData.moduleId,
            entityType: moduleData.getEntityModuleType()
        }

        updatedApprovalWorkflowForEntity(payload)
            .then(response => {
                if(response){
                    moduleData.setApprovalWorkflowId(selectedWorkflowId);
                    moduleData.setApprovalWorkflowRequestType(workflowListDetails[selectedWorkflowId]?.requestType);
                    moduleData.setApprovalWorkflowStatus(ApprovalWorkflowStatus.ACTIVE);
                }
            })
    },

    onWorkflowChange: function (workflow) {
        var me = this;
        this.setState({
            selectedWorkflowId: workflow?.value
        }, me.getSelectedWorkflowDetails)
    },
    
    getSelectedWorkflowDetails: function ()  {
        var { selectedWorkflowId, workflowListDetails } = this.state;
        if(selectedWorkflowId && !workflowListDetails[selectedWorkflowId]){
            getWorkflowDetails(selectedWorkflowId)
                .then(workflowDetails =>{
                    var currentWorkflowDetail = {
                        [selectedWorkflowId]: workflowDetails
                    };
                    this.setState({
                        workflowListDetails: {
                            ...workflowListDetails,
                            ...currentWorkflowDetail
                        }
                    })
                })
        }    
    },

    saveUpdatedModule: function (canCreateNewVersion = false, isRepublishSave = false) {
        this.clearCacheOnSkillAndModuleListScreen();
        this.setState({
            showPriceAlert: false
        }, function () {
            this.callback = typeof this.callback !== "function" ? Utils.emptyFn : this.callback;
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.updation.saveInProgress")});
            var me = this, moduleToUpdate = this.state.moduleData;
            
            if(me.props.user.getApprovalWorkflowConfig()?.isEnabled && moduleToUpdate.approvalWorkflowId != this.state.selectedWorkflowId){
                me.saveApprovalWorkflowForEntity()
            }

            var selectedPreRequisiteModuleIds = (moduleToUpdate.preRequisiteModules || []).map(function (item) {
                return item.moduleId;
            });
            var selectedRemedials = (moduleToUpdate.moduleRemedials || []).map(function (module) {
                return module.moduleId;
            });
            moduleToUpdate.discoverabilityData.moduleId = moduleToUpdate.moduleId;
            moduleToUpdate.metaInformation = JSON.stringify(moduleToUpdate.getMetaInformationObject());
            moduleToUpdate.moduleRemedialIds = selectedRemedials;
            moduleToUpdate.prerequisiteModuleIds = selectedPreRequisiteModuleIds;
            moduleToUpdate.isRepublishSave = isRepublishSave;
            var updateModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateSelfPacedmodule"),
                parameterString: JSON.stringify(moduleToUpdate),
                callback: function (data) {
                    moduleToUpdate.scheduledPublishParticipants = JSON.parse(data);
                    me.updateEsignature();
                    var moduleMirror = Object.assign({}, moduleToUpdate);
                    moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        moduleMirror: moduleMirror,
                        updateKey: new Date().valueOf()
                    }, function () {
                        me.callback.call();
                        if (me.state.moduleData.isOptedPublishLater) {
                            var publishConfig = {
                                moduleId: me.state.moduleData.moduleId,
                                toAllLearnersUnderSkill: me.state.moduleData.autoPublish,
                                additionalLearnerIds: [],
                                selectedLearnerIds: me.state.moduleData.scheduledPublishParticipants,
                                moduleDueDate: me.state.moduleData.moduleDueDate,
                                isOptedPublishLater: me.state.moduleData.isOptedPublishLater,
                                publishDate: me.state.moduleData.publishDate
                            };
                            me.savePublishLaterConfiguration(publishConfig, true);
                        }
                        if(canCreateNewVersion){
                            me.triggerCreateNewVersion();
                        }
                    });
                }
            });
            updateModuleOperation.submitRequest();
        });
    },


    savePublishLaterConfiguration: function (publishConfig, isPublishLater) {
        var me = this;
        if (!isPublishLater) {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("moduleDetailedView.modulepublish.savepublishconfig")
            });
        }
        var publishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/savePublishLaterConfiguration"),
            parameterString: JSON.stringify(publishConfig),
            callback: function (data) {
                var jobId = JSON.parse(data);
                me.state.moduleData.setScheduledJobId(jobId);
                me.updateEsignature();
                if (!isPublishLater) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        showPublishSettings: false
                    });
                }

            }
        });
        publishModuleOperation.submitRequest();
    },

    removeActivity() {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("moduleDetailedView.activityItemDisplay.removeActivityInProgress").format(me.state.selectedActivity.name)});
        var deleteActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/delete/{0}".format(me.state.selectedActivity.activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (data)=> {
                Skilltron.app.AppHelper.hideLoadingMask();
                let activities = me.state.moduleData.activities;
                let removedActivity= activities.findAndRemove((a)=> a.activityId === me.state.selectedActivity.activityId);
                if (removedActivity) {
                    me.onActivitiesFetchCompleted(activities);
                    me.backToListing();
                }
            }
        });
        deleteActivityOperation.submitRequest({
            errorHandler: me.handleActivityDelationFailure,
        });
    },
    
    /**
     * Handle download of module mapped to journey.
     */
    downloadModuleMapedToJourneyList: function() {
        var request = Utils.extend({});
        request.workSheetName = S.getLocaleText("skillDetailedView.journey.analyticsView.journeyModuleWorksheetName");
        request.moduleId = this.props.moduleId;
        request.timezoneOffsetInMins = new Date().getTimezoneOffset();
        request.fileName = S.getLocaleText("skillDetailedView.journey.analyticsView.downloadedExcelSheetName")
                            .format("Module-associated-with-Journeys", moment()
                            .format('YYYY-MM-DD'));
        this.getExcelExport("exportModuleMappedToJourneysList", request);
    },

    /**
     * Handle delation failed due to its association with a journey.
     */
    showJourneyModuleWarning : function() {
        const headerText = S.getLocaleText("common.confirmButton");
        const downloadText = S.getLocaleText("skillDetailedView.journey.downloadLink");
        const errorMessage = S.getLocaleText("skillDetailedView.journey.deleteActivityMapedToJourneyAlertWithLink");
        this.showAlert(errorMessage,
            () => { Skilltron.app.AppHelper.hideUserAlert(); },
            headerText,
            true,
            downloadText,
            this.downloadModuleMapedToJourneyList,
        );
    },

    /**
     * If the delation of activity inside a module fails display a warning to user.
     * @param {*} status - Status Code
     * @param {*} statusText - Textual rep. of status code.
     * @param {*} responseText - Response body.
     */
    handleActivityDelationFailure : function (status, statusText, responseText) {
        const response = JSON.parse(responseText);
        let errorMessage = S.getLocaleText("connectivityHelper.somethingWentWrong");
        if (response.errorCode === JOURNEYS_MODULE_DELETE_ERROR_CODE.MODULE_MAPPED_IN_STANDARD_JOURNEY) {
            this.showJourneyModuleWarning();
            return;
        }
        Skilltron.app.AppHelper.showUserAlert({ messageText: errorMessage });
    },

    onActivitiesFetchCompleted: function (activities) {
        var moduleData = this.state.moduleData;
        moduleData.activities = activities;
        this.setState({
            activitiesLoadingState: (activities.length > 0) ?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
            moduleData: moduleData,
            showActivitySelectionHeader: activities.length === 0
        });
    },

    saveSurveyId: function (surveyId) {
        this.state.moduleData.setSurveyId(surveyId);
        var moduleData = this.state.moduleData;
        var metaInfo = JSON.parse(moduleData.metaInformation);
        metaInfo.surveyId = surveyId;
        moduleData.metaInformation = JSON.stringify(metaInfo);
        this.setState({
            moduleData: moduleData,
            updateKey: new Date().valueOf()
        });
    },

    canEdit: function () {
        return this.props.user.canAddSelfPacedModules() && this.state.moduleData.canUserEditThisModule(this.props.user.userId);
    },

    goToDefineView: function () {
        this.setState({
            viewState: 1,
            viewMode: 1,
            fromEditView: true
        })
    },

    onDefinitionViewCancel: function (navBackButton) {
        if (!this.state.fromEditView) {
            navBackButton.goBack(null, null, this.state.toEnforceNavigate);
        } else {
            this.setState({
                viewMode: 2
            });
        }
    },

    getModuleData: function () {
        var me = this;
        var isBuzzViewMode = JSON.parse(Skilltron.app.AppHelper.getModuleTabView());
        var getModuleDetailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(this.props.moduleId)),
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
                var moduleMirror = Object.assign({}, moduleData);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                me.setState({
                    moduleData: moduleData,
                    moduleMirror: moduleMirror
                   }, function () {
                        if (!moduleData.isGoOneModule()){
                            me.getModuleEsignature();
                            me.getAllSignatureTemplates();
                        } else {
                            this.setState({
                                viewMode: isBuzzViewMode || 2,
                                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                            })
                            if (moduleData.activityCount > 0) {
                                me.getModuleActivities();
                            } else {
                                this.setState({
                                    activitiesLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                                    showActivitySelectionHeader: true
                                });
                            }
                        }
                        if(me.props.user.getApprovalWorkflowConfig()?.isEnabled){
                            me.getDetailsForApprovalWorkflow();
                        }
                });
            }
        });
        getModuleDetailOperation.submitRequest();
    },

    refreshModuleActivities: function () {
        const me = this;
        localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN);
        this.setState({
            activitiesLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            activityIdToOpen: 0
        }, me.getModuleActivities)
    },

    getDetailsForApprovalWorkflow: function() {
        var { moduleData } = this.state;
        getWorkflowList()
            .then(workflowList => {
                this.setState({
                    workflowList
                }, () => {
                    getMappedWorkflowForEntity(moduleData.moduleId, moduleData.getEntityModuleType())
                        .then(entityMappedWorkflow => {
                            moduleData.setApprovalWorkflowId(entityMappedWorkflow.workflowId);
                            moduleData.setApprovalWorkflowRequestType(entityMappedWorkflow.requestType);
                            moduleData.setApprovalWorkflowStatus(entityMappedWorkflow.status);
                            this.setState({
                                selectedWorkflowId: entityMappedWorkflow.workflowId 
                            })
                            if(entityMappedWorkflow?.workflowId)
                                this.onWorkflowChange({value: entityMappedWorkflow.workflowId});
                            else if(this.state.workflowList.some(workflow => workflow.isDefault))
                                this.onWorkflowChange({value: this.state.workflowList.find(workflow => workflow.isDefault).workflowId})

                        })
                })
            })
    
    },

    setManagerTypes : function (){
         getManagerTypeDefination()
            .then(managerDetails => {
                this.setState({
                    managerTypes : managerDetails
                })
            })
    },

    getModuleActivities: function () {
        var me = this;
        var getActivitiesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getModuleWithActivities/{0}/{1}"
                .format(this.state.moduleData.moduleId, 1)), // Setting this as 1 since this page is accessible for only trainers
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
                var moduleData = me.state.moduleData;
                moduleData.skillLearnerCount = responseData.skillLearnerCount;
                moduleData.allLearnersCount = responseData.allLearnersCount;
                moduleData.activities = activities;
                moduleData.completedLearnersCount = responseData.completedLearnersCount;
                var activityToOpen = null;
                if (me.state.activityIdToOpen) {
                    activityToOpen = activities.find(function (activity) {
                        return activity.activityId === me.state.activityIdToOpen;
                    });
                }
                me.setState({
                    moduleData: moduleData,
                    activitiesLoadingState: (activities.length > 0) ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    showActivitySelectionHeader: activities.length === 0,
                    activityIdToOpen: 0
                }, function () {
                    me.getEvaluationId();
                    if (activityToOpen) {
                        me.setSelectedActivity(activityToOpen, me.state.defaultToAnalyticsMode, 2); // Since Content flow is default listing, setting 2 here
                    }
                });
            }
        });
        getActivitiesOperation.submitRequest({
            errorHandler: function (statusCode,statusMessage,errorMessage) {
                let errorDetails = JSON.parse(errorMessage);
                const {errorCode} = errorDetails;
                if(errorCode === Skilltron.model.ModuleAccessibilityErrorTypes.NOT_ACCESSIBLE)
                    me.showAlert(S.getLocaleText("skillDetailedView.invalidSkillPermission.userAlertMessage"),
                                me.navigateToStartPageForUser,
                                S.getLocaleText("common.confirmButton"));
            }
        });
    },

    showAlert: function(messageText, onSubmit, headerText, canDownloadReport = false, downloadReportText = "", exportInvalidUsersToExcel = () => {}){
        Skilltron.app.AppHelper.showUserAlert({
            messageText:(   <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay user-alert-overlay"}>
                                <CorporateUserConfirmationAlertV2
                                    messageText={messageText}
                                    displayNoButton={false}
                                    yesButtonText={S.getLocaleText("common.okay")}
                                    onSubmit={onSubmit}
                                    headerText={headerText}
                                    canDownloadReport={canDownloadReport}
                                    downloadReportText={downloadReportText}
                                    onExcelExport={exportInvalidUsersToExcel}
                                    />
                            </SkilltronUI.util.LocalizedOverlay>
                        )
        });
    },

    navigateToStartPageForUser: function(){
        const getStartPageForUser = this.props.user.getStartPageForUser(this.props.userContext);
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.navigateToUrl(getStartPageForUser);

    },

    goUpToSkillDetailedView: function (toCloseModule) {
        Skilltron.app.AppHelper.removeModuleTabView();
        if ((this.state.moduleData.copiedFromModuleId > 0 && this.state.viewMode !== 6)
            || toCloseModule === true
            || (this.state.viewState === 1 && this.state.viewMode === 5) || this.state.viewMode == 8) { // From Activity detail view, just close the activity detail
            if(this.state.viewMode !== 8)
            {
                this.clearCacheOnSkillAndModuleListScreen();
            }
            if(this.state.viewMode == 5)  // move to module listing view from survey analytics tab
            {
                this.navigateToModuleListingView();
                return;
            }
            this.backToModulesListing();
            return;
        }
        if (this.state.fromTypeSelector && this.state.viewMode !== 6 && !this.state.isSurveyInView) { // From Activity detail view, just close the activity detail
            this.backFromContentFlowView(this.refs.navBackButton);
            return;
        }
        if (this.state.viewMode === 7 || this.state.isSurveyInView) {
            this.backToListing();
            return;
        }
        if (this.state.viewMode === 6) {
            if (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ) {
                // Need to save the quiz on back
                var isValidQuiz = Skilltron.ui.quiz.QuizDataHelper.toValidateQuiz( this.state.moduleData?.state,this.state.isValidQuizStructure);
                if (isValidQuiz) {
                  Skilltron.app.AppHelper.fire("corporateflow:activityCreationClosed", this);
                }
            }
            var activityView = this.refs.activityView;
            if (activityView && activityView.canCloseActivity()) {
                this.backToListing();
            }
            return;
        }
        // If learner is currently looking at an activity, then record progress before going back
        if (Skilltron.model.User.isLearner(this.props.userContext)) {
            this.stopTracking(S.getLocaleText("common.takingYouBack"), function () {
                this.backToModulesListing();
            });
        } else {
            this.backToModulesListing();
        }
    },

    backFromContentFlowView: function (navBackButton) {
        this.setState({
            viewMode: 1
        }, function () {
            navBackButton.goBack(null, null, this.state.toEnforceNavigate);
        })
    },

    backToModulesListing: function () {
        this.refs.navBackButton.goBack(null, null, this.state.toEnforceNavigate);
    },

    onModuleDefinedComplete: function (moduleData, moduleMirror, result) {
        this.clearCacheOnSkillAndModuleListScreen();
        if (moduleMirror.moduleId === 0) {
            moduleData.moduleId = result;
            moduleMirror.moduleId = result;
        }
        this.setState({
            moduleData: moduleData,
            moduleMirror: moduleMirror,
            viewMode: 2,
            fromTypeSelector: moduleData.copiedFromModuleId === 0
        }, function () {
            var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(this.props.metaData);
            Skilltron.app.AppHelper.navigateToUrl("/selfpaced/create/{0}/{1}/2/{2}".format(this.props.metaData.skillId, this.state.moduleData.moduleId, meta));
            Skilltron.app.AppHelper.replaceUrl("/t/trainerskilldetailsview/{0}/modules".format(this.props.skillId),true);
        });
    },

    renderTabs: function () {
        if (this.state.viewState === 1 && [1, 6, 7].contains(this.state.viewMode))
            return (null);
        var tabs = [
            {
                iconCls: "-",
                name: S.getLocaleText("skillDetailedView.creation.contentFlow"),
                ctrCls: "self-paced-tab",
                active: (this.state.viewState === 1 && this.state.viewMode === 2),
                data: 2
            },
            {
                iconCls: "-",
                ctrCls: "self-paced-tab",
                name: S.getLocaleText("skillDetailedView.creation.settings"),
                active: (this.state.viewState === 1 && this.state.viewMode === 3),
                data: 3
            },
            {
                iconCls: "-",
                ctrCls: "self-paced-tab",
                name: S.getLocaleText("skillDetailedView.creation.audienceAnalytics"),
                active: (this.state.viewState === 1 && this.state.viewMode === 4),
                disabled: this.state.moduleData.isDraft(),
                data: 4
            },
            {
                iconCls: "-",
                ctrCls: "self-paced-tab",
                name: S.getLocaleText("skillDetailedView.creation.surveyAnalytics"),
                active: (this.state.viewState === 1 && this.state.viewMode === 5 ),
                disabled: (this.state.moduleData.isDraft()
                            || (this.state.moduleData.evaluationId === 0)
                            || (this.state.moduleData.evaluationStatus === Skilltron.model.EvaluationFeedback.EvaluationStatus.DRAFT)),
                data: 5
            }
        ];
        if (this.props.user.isBuzzEnabled()) {
            tabs.push({
                iconCls: "-",
                ctrCls: "self-paced-tab",
                name: S.getLocaleText("common.buzz"),
                active: (this.state.viewState === 1 && this.state.viewMode === 8),
                disabled: (!this.state.moduleData.isBuzzEnabled),
                data: 8
            });
        }
        if(this.props.user.getApprovalWorkflowConfig().isEnabled && this.state.moduleData.approvalWorkflowId) {
            tabs.push({
                iconCls: "-",
                ctrCls: "self-paced-tab learning-request-tab",
                name: S.getLocaleText("approvalWorkflow.profileDropDownOptions.learningRequests"),
                active: this.state.viewState === 1 && this.state.viewMode === 9,
                disabled: this.state.moduleData.isDraft(),
                data: 9
            })
        }

        return (
            <TabbedComponent
                ctrCls="col-xs-12 col-md-10 col-sm-12 col-lg-10 col-lg-offset-1 col-md-offset-1 new-tabs-container"
                tabs={tabs} onTabSelection={this.changeTab}/>);
    },

    changeTab: function (tabIndex, viewMode) {
        this.setState({
            viewMode: viewMode
        }, function () {
            if (viewMode === 8) {
                Skilltron.app.AppHelper.storeModuleTabView(this.state.viewMode);
            }
        });
    },

    navigateToModuleListingView: function () {
        Skilltron.app.AppHelper.navigateToUrl(`/t/trainerskilldetailsview/${this.props.skillId}/modules`);
    },

    getEvaluationId: function () {
        var me = this;
        this.setState({
            fetchingEvaluationDetail: true
        }, function () {
            var getEvaluationIdOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/getEvaluationIdOfEntity?entityId={0}&evaluationType={1}").format(this.state.moduleData.moduleId, Skilltron.model.Survey.EvaluationContextTypes.MODULE),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var evaluationDetail = JSON.parse(data);
                    me.setState({
                        fetchingEvaluationDetail: false
                    }, function () {
                        if (evaluationDetail) {
                            if (evaluationDetail.evaluationId > 0) {
                                me.state.moduleData.setEvaluationId(evaluationDetail.evaluationId);
                                me.state.moduleData.setEvaluationRunId(evaluationDetail.evaluationRunId);
                                me.state.moduleData.setIsSurveyIsMandatory(evaluationDetail.isMandatory);
                                me.state.moduleData.setAudienceCompleted(evaluationDetail?.audienceCompleted);
                                me.state.moduleData.setEvaluationStatus(evaluationDetail?.status);
                                me.getEvaluationQuestion();
                            }
                        }
                    });
                }
            });
            getEvaluationIdOperation.submitRequest();
        });
    },

    backToCreation: function () {
        this.setState({
            viewMode: 1
        });
    },

    getSearchWidgetTitle: function (totalLearnerCount) {
        return S.getLocaleText("skillDetailedView.liveModuleInvitees.searchWidgetTitle", null, totalLearnerCount)
            .format(totalLearnerCount);
    },

    onStateUpdate: function () {
        this.setState({});
    },

    getEvaluationQuestion: function(){
        let me = this;
        let getEvaluationQuestion = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/getEvaluationQuestionsForEvaluationId?evaluationId={0}".format(me.state.moduleData.evaluationId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{name: "Access-Token",value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callback: function (responseData) {
                var evaluationQuestion = JSON.parse(responseData);
                me.setState({
                    isSurveyAvailableWithQuestion: evaluationQuestion.length > 0
                })
            }
        });
        getEvaluationQuestion.submitRequest();
    },

    updateMirrorOnSettingSave(newModuleMirror){
        var moduleMirror = Object.assign({}, newModuleMirror);
        moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
    },

    updateAssetDetails(newAssetDetails){
        this.setState({
            assetDetails: newAssetDetails
        });
    },

    toggleVersionModalViewState(viewState){
        this.setState({
            versionModalViewState: viewState
        })
    },

    updateVersionToDelete(version){
        this.setState({
            versionToDelete: version
        })
    },

    updateModuleStateInVersionList(moduleState){   
        const {moduleData} = this.state   
        moduleData.updateModuleStateForVersion(moduleState);
        this.updateModuleData(moduleData);
    },

    handleDeleteVersion(versionToDelete){
        const { moduleData } = this.state;
        const { versionList, moduleId: currentModuleId } = moduleData
        const { moduleId: moduleIdToDelete } = versionToDelete;
        
        this.toggleVersionModalViewState(null);
        this.updateVersionToDelete(null);
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("versioning.trainerView.deleteVersionMsg")});
        
        deleteModuleVersion(moduleIdToDelete)
            .then(response => {
                if(response){
                    Skilltron.app.AppHelper.hideLoadingMask();
                    const toastMessage = S.getLocaleText("versioning.trainerView.deletion.deletionToastMessage").format(versionToDelete.value);
                    showToast(toastMessage);
                    if(moduleIdToDelete === currentModuleId){//Deleting from latest version should move to next latest version
                        const { moduleId: latestModuleId } = moduleData.getSecondLatestVersion();
                        navigateToVersion(latestModuleId, this.props.metaData, true);
                    }
                    else{//Deleting latest from old version should remove those version from moduleData
                        const versionListToUpdate = versionList?.filter((version)=>{
                            return version.moduleId !== moduleIdToDelete
                        })
                        moduleData.versionList = versionListToUpdate;
                        const latestVersionId = moduleData.getLatestVersion()?.moduleId || 0;
                        moduleData.updateLatestVersionId(latestVersionId)
                        this.updateModuleData(moduleData);
                    }
                }
            })
            .catch(responseText => {
                const { errorCode = ""} = responseText ? JSON.parse(responseText) : {};
                Skilltron.app.AppHelper.hideLoadingMask();
                if(errorCode === this.moduleDeleteErrorCode.MODULE_MAPPED_IN_STANDARD_JOURNEY || errorCode === this.moduleDeleteError.MODULE_MAPPED_IN_ADAPTIVE_JOURNEY)
                {
                    const moduleDeleteError = { moduleToRemove: moduleIdToDelete, errorCode : errorCode};
                    this.props.setModuleIdToRemove(moduleDeleteError);
                }else{
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("common.genericErrorMessage")
                    });
                }
            });
    },

    handleCreateVersion(){
        this.toggleVersionModalViewState(null);
        const { moduleData, moduleMirror } =  this.state;
        const isAssignmentSettingChanged = moduleData.versionAssignmentType !== moduleMirror.versionAssignmentType;
        const isVersionEnabledChanged = moduleData.isVersionEnabled !== moduleMirror.isVersionEnabled && moduleData.isVersionEnabled === true
        const isSaveNeeded  = isVersionEnabledChanged || isAssignmentSettingChanged;
        
        if(isSaveNeeded){
            this.saveUpdatedModule(true);
        }else{
            this.triggerCreateNewVersion()
        }
    },

    getErrorMessageForCreateVersion (response) {

        return getErrorMessage(response?.errorCode) 
    },

    triggerCreateNewVersion(){
        const moduleData = this.state.moduleData;
        const moduleId = moduleData.getLatestVersion().moduleId;
        Skilltron.app.AppHelper.hideLoadingMask();
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("versioning.trainerView.createVersionMsg")});
        
        createNewVersion(this.props.skillId, moduleId)
            .then(response => {
                if(response){
                    Skilltron.app.AppHelper.hideLoadingMask();
                    const createdVersionNumber = moduleData.getNewVersionNumber();
                    const toastMessage = S.getLocaleText("versioning.trainerView.creation.creationToastMessage").format(createdVersionNumber);
                    showToast(toastMessage);
                    navigateToVersion(response.newModuleId, this.props.metaData, true);
                }
            })
            .catch(responseText => {
                Skilltron.app.AppHelper.hideLoadingMask();
                const response = isJSON(responseText) ? JSON.parse(responseText) : null;
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: this.getErrorMessageForCreateVersion(response) 
                                || response?.message 
                                || S.getLocaleText("common.genericErrorMessage")
                });
            })
    },

    renderVersionDropDown(){
        const { moduleData ={}, viewMode =0 } = this.state;
        const  { user } = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const canShowVersionDropdown = !moduleData.isGoOneModule() && (moduleData?.isVersionedModule() && versionConfig?.isVersionEnabled && (viewMode !== 6 && viewMode!==7))
        
        if(canShowVersionDropdown){
            return (
                <ModuleVersionDropdown 
                    isTrainerMenu = {true}
                    moduleData = {moduleData}
                    toggleVersionModal = {this.toggleVersionModalViewState}
                    updateVersionToDelete = {this.updateVersionToDelete}
                    metaData={this.props.metaData}
                    user={this.props.user}
                />
            )
        }
    },

    renderVersionModal(){
        const { versionModalViewState = 0, moduleData = {}, versionToDelete ={}} = this.state;
        const { user } = this.props;
        const versionConfig = user.getPlatformModuleConfiguration().getVersionConfig();
        const canShowVersionModal = !moduleData.isGoOneModule() && (moduleData?.isVersionedModule() && versionConfig?.isVersionEnabled && versionModalViewState > 0);
        
        if(canShowVersionModal){
            return (
                <VersioningModalView 
                    viewState = {versionModalViewState}
                    onModalClose={this.toggleVersionModalViewState}
                    handleDeleteVersion={this.handleDeleteVersion}
                    handleCreateVersion={this.handleCreateVersion}
                    versionToDelete={versionToDelete}
                    metaData={this.props.metaData}
                    moduleData={moduleData}
                />
            )
        }
    },

    renderModuleDeleteConfirmationModal(){
        const { moduleToRemove = 0, errorCode="" } = this.props;
        const { isDownloading = false } = this.state;
        if(moduleToRemove && errorCode){
            return <ModuleDeleteConfirmationModal 
                isDownloading={isDownloading} 
                downloadExcelReport={this.getExcelExport}
            />
        }
    },

    moduleDeleteErrorCode: {
        MODULE_MAPPED_IN_STANDARD_JOURNEY: "MODULE_MAPPED_IN_STANDARD_JOURNEY",
        MODULE_MAPPED_IN_ADAPTIVE_JOURNEY: "MODULE_MAPPED_IN_ADAPTIVE_JOURNEY"
    }
});

const mapStateToProps = state => {
    return state.module
}

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
    setModuleIdToRemove: (data) => dispatch(setModuleIdToRemove(data))
})

SkilltronUI.view.skilldetail.designer.SelfpacedModuleCreationViewV2 = connect(mapStateToProps, mapDispatchToProps)(SelfpacedModuleCreationViewV2);
