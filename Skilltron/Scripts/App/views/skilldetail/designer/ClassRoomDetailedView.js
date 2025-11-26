import {connect} from "react-redux";
import { cloneDeep } from 'lodash';
import {setRefreshModule} from "../../../redux/actions/module/ModuleActions";
import {setRefreshSkill} from "../../../redux/actions/skill/SkillActions";
import { getCertificateError } from "../../../helpers/CertificateHelper";
import CorporateUserConfirmationAlertV2 from "../../../components/CorporateUserConfirmationAlertV2";
import { isActivityBeta } from "../../../helpers/ActivityHelper";
import BetaTag from "../../../components/BetaTag";
import {
    getWorkflowList,
    getMappedWorkflowForEntity,
    getManagerTypeDefination,
    updatedApprovalWorkflowForEntity,
    getWorkflowDetails
} from '../../corporate/approvalWorkflow/ApprovalWorkflowEntityMappingHelper'

import ApprovalWorkflowExternalPageView from '../../corporate/approvalWorkflow/ApprovalWorkflowExternalPageView';
import ApprovalWorkflowPostMessageType  from '../../../model/approvalWorkflow/ApprovalWorkFlowPostMessageType';
import { ApprovalWorkflowStatus } from "../../../model/enum/ApprovalWorkflowEnum";
import Toast from "../../../components/Toast";
import { TrainerSearchTabsV2 } from "../../../model/enum/TrainerSearchTabsV2";
import { checkCSPForSandbox, openPdfInNewTab } from "../../../helpers/CheckCSPForSandboxHelper";
import DisprzRadioButton from "../../../components/disprz-components/RadioButton/DisprzRadioButton";
import { MAX_DURA_MINUTES, MIN_DURA_MINUTES, QRCodeSessionValidityOptions, QRCodeSessionValidityType } from "./classroommodule/enum/Settings";
import DisprzCheckbox from "../../../components/disprz-components/Checkbox/DisprzCheckbox";
import DisprzCounter from "../../../components/disprz-components/Counter/DisprzCounter";
import CustomNotificationView from "../../customNotification/views/CustomNotificationView";
import DisprzTextField from "../../../components/disprz-components/TextField/DisprzTextField";
import InfoIconTooltip from "../../../components/InfoIconTooltip";
const CertificateExpiryTextFieldType = 'text';

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

const ViewState = Object.freeze({
    MODULE_CREATION: 1, 
    INVITEES_MANAGER: 2, 
    MODULE_ENGAGEMENT: 3,
    LISTEN: 4, 
    TRACK: 5, 
    SURVEY_AUTHORING: 6,
    BUZZ: 7, 
    SURVEY_DETAIL: 8,
    LEARNING_REQUEST: 9
});

const ClassRoomDetailedView = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin, SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.ActivityViewControlsMixin],
    propTypes: {
        skillId: React.PropTypes.number,
        moduleId: React.PropTypes.number,
        tabViewState: React.PropTypes.number,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        onCancel: React.PropTypes.func,
        metaData: React.PropTypes.object,
        moduleType: React.PropTypes.number,
        queryParams: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            moduleType: 4,
            queryParams: {}
        };
    },

    getInitialState: function () {
        var selectedBatch = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.SELECTED_BATCH_ID);
        var isReviewMode = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.ASSIGNMENT_REVIEW);
        var isBuzzViewMode = JSON.parse(Skilltron.app.AppHelper.getModuleTabView());
        var viewState = (selectedBatch) ? ViewState.INVITEES_MANAGER : ViewState.MODULE_CREATION;
        if (isReviewMode === "true") {
            viewState = ViewState.MODULE_ENGAGEMENT;
        }
        if(isBuzzViewMode){
            viewState = isBuzzViewMode;
        }

        return {
            viewState: viewState,
            showModuleDefinition: this.props.moduleId === 0,
            moduleName: "",
            description: "",
            moduleData: {},
            moduleMirror: {},
            showDeleteConfirmationButtons: false,
            classroomSessions: [],
            classroomSessionsMirror: [],
            sessionName: "",
            sessionStartDate: "",
            sessionEndDate: "",
            sessionInstructorName: "",
            sessionInstructorId: 0,
            classRoomSession: null,
            participantMode: 1, // 1 - Confirmed participants 2 - Waiting list participants
            sessionParticipants: [],
            isNew: true,
            showInstructorSelection: false,
            showSessionCreation: false,
            showInstructorProfile: false,
            updateKey: new Date().valueOf(),
            priceUpdateKey: new Date().valueOf(),
            uiRefreshKey: new Date().valueOf(),
            activities: [],
            activityLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            batchLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            showPublishConfirmation: false,
            skill: {},
            allSkillRoles: [],
            availableCertificates: [],
            isSavingCertificate: false,
            showNotifyOptions: false,
            selectedAction: 0,
            showPriceChangeConfirmation: false,
            surveyPreviewUrl: "",
            isAnyOneBatchCompleted: false,
            currentBatch: null,
            fromTypeSelector: false,
            fromEditView: false,
            hideTabs: false,
            selectedActivity: null,
            showAdvancedSetting: false,
            allowedModuleOptions: [],
            selectedPreReqModuleIds: [],
            confirmedPreReqModules:[],
            showSelectPreRequisiteModules: false,
            selectedModuleIds:[],
            confirmedPreReqModuleIds: [],
            fetchingEvaluationDetail: false,
            toEnforceNavigate: false,
            isSurveyInView: false,
            isInFlashCardEditTheme: false,
            assetDetails: null,
            updatingSurveyAvailable: false,
            isSurveyAvailableWithQuestion: false,
            iltModuleBatches: [],
            selectedWorkflowId: null,
            workflowList: [],
            managerTypes: [],
            workflowListDetails: {},
            showBackDatedBatchInviteInfo: false,
            selectedBatchToEdit: {},
            inputSearchtext: '',
            hasMarkedComplete : false,
            batchTrackId : null,
            isSandboxEnabled: false,
            certificateExpiry: 0,
            typingTimeout : null
        };
    },

    componentWillReceiveProps: function (nextProps) {
        /*if (nextProps.moduleId !== this.state.moduleData.moduleId) {
            this.getSkillDetail();
        }*/
    },

    componentDidUpdate: function (prevProps, prevState) {
        // This flow is needed to get the user permissions for activity creation to get enabled post-creation
        if (prevProps.moduleId === 0 && this.props.moduleId > 0) {
            this.getActivitiesUnderModule();
        }
        if (prevState.batchTrackId !== this.state.batchTrackId) {
            this.setState({
                hasMarkedComplete : false
            })
        }
    },

    componentDidMount: function () {
        if (this.props.moduleId == 0) {
            this.populateRoleDetailsUnderSkill();
        } else {
            this.getActivitiesUnderModule();
        }
        Skilltron.app.AppHelper.bind("corporateflow:onActivityDelete", this.removeActivity);
        Skilltron.app.AppHelper.bind("corporateflow:onActivitySave", this.getActivitiesUnderModule);
        Skilltron.app.AppHelper.bind("corporateflow:onAssetDetailsUpdate", this.updateAssetDetails);
        Skilltron.app.AppHelper.bind("corporateflow:onSelectedActivityUpdate", this.updateSelectedActivity, this);
        Skilltron.app.AppHelper.bind("corporateflow:onActivityUpdate", this.updateActivity, this);
        Skilltron.app.AppHelper.bind("corporateflow:refreshModuleActivities", this.refreshModuleActivities, this);
        window.addEventListener('on-search', this.triggerNewSearch.bind(this));
        window.addEventListener('journeyContentHandler', this.handleModuleSelection.bind(this));
         checkCSPForSandbox().then(sandboxEnabled => {
            this.setState({
                isSandboxEnabled: sandboxEnabled
            });
        });
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:onActivityDelete", this.removeActivity);
        Skilltron.app.AppHelper.unbind("corporateflow:onActivitySave", this.getActivitiesUnderModule);
        Skilltron.app.AppHelper.unbind("corporateflow:onAssetDetailsUpdate", this.updateAssetDetails);
        Skilltron.app.AppHelper.unbind("corporateflow:onSelectedActivityUpdate", this.updateSelectedActivity, this);
        Skilltron.app.AppHelper.unbind("corporateflow:onActivityUpdate", this.updateActivity, this);
        Skilltron.app.AppHelper.unbind("corporateflow:refreshModuleActivities", this.refreshModuleActivities, this);
        window.removeEventListener("journeyContentHandler",this.handleModuleSelection.bind(this))
        window.removeEventListener("on-search",this.triggerNewSearch.bind(this));
    },

    triggerNewSearch: function (e) {
        this.setState({
            inputSearchtext: e.detail.term
        })
    },

    handleModuleSelection: function (e) {
       const moduleData = {
         moduleId: e.detail.id,
         name: e.detail.title
       };
       this.onModuleSelection(moduleData);
    },

    refreshModuleActivities: function () {
        localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN);
        this.getActivitiesUnderModule();
    },

    removeActivity: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("moduleDetailedView.activityItemDisplay.removeActivityInProgress").format(me.state.selectedActivity.name)});
        var deleteActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/delete/{0}".format(me.state.selectedActivity.activityId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var activities = me.state.moduleData.activities;
                var removedActivity = activities.findAndRemove(function (a) {
                    return a.activityId === me.state.selectedActivity.activityId;
                });

                if (removedActivity) {
                    me.updateActivities(activities);
                    var contentManager = me.refs.contentManager.getWrappedInstance();
                    if (contentManager) {
                        contentManager.backToListing();
                    }
                }
            }
        });
        deleteActivityOperation.submitRequest();
    },

    getAvailableCertificates: function () {
        var me = this,
            getSavedDesigns = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getCertificationDesigns"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                suppressEvents: true,
                callback: function (data) {
                    var response = JSON.parse(data);
                    response.forEach(function (data) {
                        data.designConfiguration = JSON.parse(data.designConfiguration);
                    });
                    var certificatePreference = me.props.user.getModuleCertificateConfiguration();
                    var classRoomCertificate = certificatePreference.find(function (certificate) {
                        return certificate.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
                    });
                    if (classRoomCertificate && classRoomCertificate.preferredCertificateDesignIds.length > 0) {
                        if (me.state.moduleData.selectedCertificateDesign === 0) {
                            me.state.moduleData.setSelectedCertificate(classRoomCertificate.preferredCertificateDesignIds[0]);
                        }
                    }
                    me.setState({
                        availableCertificates: response
                    });
                }
            });
        getSavedDesigns.submitRequest();
    },

    showEmptyData: function () {

    },

    showFetchingMessage: function () {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.activitiesView.emptyMessage");
        return <SkilltronUI.util.EmptyDataView
            ctrCls="col-xs-12 class-room-view"
            iconCls="icon-module2"
            displayMsg={infoFetchMessage}
            displayAddBtn={false}/>;
    },

    populateRoleDetailsUnderSkill: function () {
        var me = this;
        var getRoleDetailsUnderSkill = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getRoleDetailsUnderSkill/{0}/{1}"
                .format(this.props.skillId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var skillDetails = JSON.parse(data);
                if(skillDetails?.userSkillRoleInfo) {
                    var skillPermissionIds = skillDetails.userSkillRoleInfo?.permissions?.map(function (p) {
                        return p.permissionId;
                    });
                    me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                    me.setState({
                        allSkillRoles: skillDetails.allSkillRoles || [],
                        userSkillRoleInfo: skillDetails.userSkillRoleInfo
                    }, function () {
                        if (me.props.moduleId !== 0) {
                            me.getActivitiesUnderModule();
                        } else {
                            var moduleData = new Skilltron.model.skill.ClassRoomModule({
                                moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM,
                                authorUserId: me.props.user.userId,
                                authorName: me.props.user.getFullName(),
                                isPrivate: false
                            });
                            moduleData.discoverabilityData = new Skilltron.model.skill.DiscoverabilityData({strictEnforceDiscoverabilityTargets: true});
                            var moduleMirror = Object.assign({}, moduleData);
                            moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                            me.setState({
                                moduleData: moduleData,
                                moduleMirror: moduleMirror,
                                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                                showSessionCreation: true,
                                activityLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                            });
                        }
                    });
                }
                else {
                    me.showInvalidSkillPermissionAlert();
                }

            }
        });
        getRoleDetailsUnderSkill.submitRequest();
    },

    getActivitiesUnderModule: function () {
        const me = this;
        const getActivitiesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getModuleWithActivities/{0}/{1}"
                .format(this.props.moduleId, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                const responseData = JSON.parse(data);
                var classRoomModule = new Skilltron.model.skill.ClassRoomModule(JSON.parse(data));
                classRoomModule.discoverabilityData.moduleTags = classRoomModule.discoverabilityData.moduleTags
                    .map((moduleTag) => {
                        moduleTag.value = moduleTag.tagId, moduleTag.label = moduleTag.tagName;
                        return moduleTag;
                    });
                if (classRoomModule.attachments.length > 0) {
                    classRoomModule.attachments = classRoomModule.attachments
                        .map((attachment) => {
                            return {
                                name: Skilltron.app.SimpleFileHelper.getFileNameFromPath(attachment.fileUrl),
                                attachmentId: attachment.attachmentId,
                                fileSize: attachment.fileSize
                            }
                        });
                }
                var moduleMirror = Object.assign({}, classRoomModule);
                moduleMirror.discoverabilityData = JSON.parse(JSON.stringify(moduleMirror.discoverabilityData));
                var isAnyBatchCompleted = (classRoomModule.batchInfo && classRoomModule.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED);

                const isNotifyMode = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.MODULE_NOTIFY) === "true";
                localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.MODULE_NOTIFY);

                var skillPermissionIds = responseData.userSkillRoleInfo?.permissions
                    ?.map(({ permissionId }) => permissionId);
                me.props.user.setSubjectLevelPermissions(skillPermissionIds);
                const activities = responseData.activities.map((activity) => new Skilltron.model.Activity(activity));
                // To open assignment activity
                // These two localstorage values will be cleared in ClassroomModuleContentManager
                var activityIdToOpen = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.ACTIVITY_TO_OPEN);
                var isReviewMode = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.ASSIGNMENT_REVIEW);
                classRoomModule.activities = activities;
                moduleMirror.activities = activities;
                const preRequisiteModules = classRoomModule.preRequisiteModules
                    .map((module) =>({
                        value: module.moduleId,
                        label: module.name
                    }));
                const preReqModuleIds = classRoomModule.preRequisiteModules
                    .map((module) => module.moduleId);

                let metaData = JSON.parse(classRoomModule?.metaInformation || "{}");
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    viewState: isNotifyMode ? 2 : me.state.viewState,
                    showNotifyOptions: isNotifyMode,
                    isAnyOneBatchCompleted: isAnyBatchCompleted,
                    moduleData: classRoomModule,
                    priceUpdateKey: new Date().valueOf(),
                    moduleMirror: moduleMirror,
                    selectedPreReqModuleIds: preRequisiteModules,
                    confirmedPreReqModules: preRequisiteModules.map(module => ({...module})),
                    selectedModuleIds: preReqModuleIds,
                    confirmedPreReqModuleIds: [...preReqModuleIds],
                    activityLoadingState: (activities.length > 0) ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    activities: activities,
                    certificateExpiry: metaData?.certificateExpiry ?? 0
                }, () => {
                    me.getEvaluationId();
                    me.getAvailableCertificates();
                    me.openActivityDetails(activityIdToOpen, isReviewMode);
                    if(me.props.user.getApprovalWorkflowConfig()?.isEnabled){
                        me.getDetailsForApprovalWorkflow();
                    }
                });
            }
        });
        getActivitiesOperation.submitRequest({
            errorHandler: function (statusCode, statusMessage, errorMessage) {
                let errorDetails = JSON.parse(errorMessage);
                const {errorCode} = errorDetails;
                if(errorCode === Skilltron.model.ModuleAccessibilityErrorTypes.NOT_ACCESSIBLE)
                    me.showInvalidSkillPermissionAlert();
            }
        });
    },

    openActivityDetails: function(activityIdToOpen, isReviewMode) {
        if (activityIdToOpen || (isReviewMode === "true")) {
            this.setState({
                viewState: ViewState.MODULE_ENGAGEMENT
            });
        }
        if (activityIdToOpen) {
            const selectedActivity = this.state.activities.find(function (activity) {
                return activity.activityId === parseInt(activityIdToOpen);
            });
            this.changeTabVisibility(selectedActivity, true)
        }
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
        getManagerTypeDefination()
            .then(managerDetails => {
                this.setState({
                    managerTypes : managerDetails
                })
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
        if(selectedWorkflowId && !workflowListDetails[selectedWorkflowId]) {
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

    onActivitiesFetchCompleted: function (activities) {
        var moduleData = this.state.moduleData;
        moduleData.activities = activities;
        this.setState({
            activities: activities,
            moduleData: moduleData
        });
    },

    setSelectedActivity: function (selectedActivity, defaultToAnalyticsMode, previousViewMode, autoTranslate = false) {
        var contentManager = this.refs.contentManager.getWrappedInstance();
        if (contentManager && !autoTranslate) {
            contentManager.openActivityDetail(selectedActivity, defaultToAnalyticsMode);
        }
    },

    showData: function () {
        return this.renderClassRoomModule();
    },

    getModuleData: function () {
        const me = this;
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(this.props.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                let classRoomModule = new Skilltron.model.skill.ClassRoomModule(JSON.parse(data));
                classRoomModule.discoverabilityData.moduleTags = classRoomModule.discoverabilityData.moduleTags
                    .map((moduleTag) => {
                        moduleTag.value = moduleTag.tagId;
                        moduleTag.label = moduleTag.tagName;
                        return moduleTag;
                    });
                if (classRoomModule.attachments.length > 0) {
                    classRoomModule.attachments = classRoomModule.attachments
                        .map((attachment) => {
                            return {
                                name: Skilltron.app.SimpleFileHelper.getFileNameFromPath(attachment.fileUrl),
                                attachmentId: attachment.attachmentId,
                                fileSize: attachment.fileSize
                            }
                        });
                }
                const moduleMirror = Object.assign({}, classRoomModule);
                moduleMirror.discoverabilityData = JSON.parse(JSON.stringify(moduleMirror.discoverabilityData));
                const isAnyBatchCompleted = (classRoomModule.batchInfo && classRoomModule.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED);

                const isNotifyMode = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.MODULE_NOTIFY) === "true";
                localStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.MODULE_NOTIFY);
                const preRequisiteModules = classRoomModule.preRequisiteModules
                    .map((module) =>({
                        value: module.moduleId,
                        label: module.name
                    }));
                const preReqModuleIds = classRoomModule.preRequisiteModules
                    .map((module) => module.moduleId);

                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    viewState: (isNotifyMode) ? ViewState.INVITEES_MANAGER : me.state.viewState,
                    showNotifyOptions: (isNotifyMode),
                    isAnyOneBatchCompleted: isAnyBatchCompleted,
                    moduleData: classRoomModule,
                    priceUpdateKey: new Date().valueOf(),
                    moduleMirror: moduleMirror,
                    selectedPreReqModuleIds: preRequisiteModules,
                    confirmedPreReqModules: preRequisiteModules.map(module => ({...module})),
                    selectedModuleIds: preReqModuleIds,
                    confirmedPreReqModuleIds: [...preReqModuleIds]
                }, function () {
                    me.getEvaluationId();
                    me.getActivitiesUnderModule();
                    me.getAvailableCertificates();
                });
            }
        }).submitRequest();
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
                            me.onStateUpdate();
                            if (evaluationDetail.evaluationId > 0) {
                                me.state.moduleData.setEvaluationId(evaluationDetail.evaluationId);
                                me.state.moduleData.setEvaluationRunId(evaluationDetail.evaluationRunId);
                                me.state.moduleData.setEvaluationStatus(evaluationDetail.status);
                                me.state.moduleData.setIsSurveyIsMandatory(evaluationDetail.isMandatory);
                                me.state.moduleData.setAudienceCompleted(evaluationDetail?.audienceCompleted);
                                me.getEvaluationQuestion();
                                var moduleMirror = me.state.moduleMirror;
                                moduleMirror.evaluationId = evaluationDetail.evaluationId;
                                moduleMirror.evaluationRunId = evaluationDetail.evaluationRunId;
                                moduleMirror.evaluationStatus = evaluationDetail.status;
                                me.setState({
                                    moduleMirror: moduleMirror
                                });
                            }
                        }
                    });
                }
            });
            getEvaluationIdOperation.submitRequest();
        });
    },

    getEvaluationQuestion: function() {
        let me = this;
        let getEvaluationQuestion = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/getEvaluationQuestionsForEvaluationId?evaluationId={0}".format(me.state.moduleData.evaluationId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [
                {
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }
            ],
            callback: function (responseData) {
                var evaluationQuestion = JSON.parse(responseData);
                me.setState({
                    isSurveyAvailableWithQuestion: evaluationQuestion.length > 0
                })
            }
        });
        getEvaluationQuestion.submitRequest();
    },

    onChangeBatchForTrack : function(batchId){
        this.setState({ batchTrackId: batchId });
    },

    renderClassRoomModule: function () {
        var toRender = "", buttonContainerCls = "creation-btns", rightPaneCls = "";
        var contentManager = this.refs.contentManager?.getWrappedInstance();
        var noPaddingcls = contentManager?.state?.selectedActivity?.activityType == Skilltron.model.Activity.ActivityTypes.QUIZ_V2 ? " no-padding" : "";
        if (this.state.showModuleDefinition) {
            rightPaneCls = " module-definition-view";
            toRender = (<SkilltronUI.view.module.ModuleDefinitionView
                moduleData={this.state.moduleData}
                metaData={this.props.metaData}
                user={this.props.user}
                skillId={this.props.skillId}
                userContext={this.props.userContext}
                onModuleDefined={this.onModuleDefinedComplete}
                cancelEdit={this.onDefinitionViewCancel}/>);
        }
        else {
            switch (this.state.viewState) {
                case ViewState.MODULE_CREATION:
                    if (this.state.showInstructorSelection) {
                        toRender = this.renderInstructorSelection();
                    } else if (this.state.showInstructorProfile) {
                        toRender = this.renderProfileDocument();
                    } else {
                        toRender = this.renderClassRoomCreationForm();
                    }
                    break;
                case ViewState.INVITEES_MANAGER:
                    if (this.state.showParticipantProfile) {
                        toRender = this.renderProfileDocument();
                    } else {
                        toRender =
                            <SkilltronUI.view.skilldetail.ClassroomBatchesView
                                ref="modulebatchview"
                                moduleData={this.state.moduleData}
                                userContext={this.props.userContext}
                                onInvite={this.showNotifyOptions}
                                canEdit={this.canEdit()}
                                updateState={this.updateState}
                                onStatusUpdate={this.onModuleStateUpdate}
                                user={this.props.user}
                                updateModuleBatches={this.updateModuleBatches}
                                updateSelectedBatchToEdit={this.updateSelectedBatchToEdit}
                                toggleBackDatedBatchInviteToast={this.toggleBackDatedBatchInviteToast}
                                programCategoryId={this.props.metaData.programCategoryId}/>;
                    }
                    break;
                case ViewState.MODULE_ENGAGEMENT:
                    toRender =
                        <SkilltronUI.view.skilldetail.ClassRoomModuleContentManager
                            key={this.state.activityLoadingState}
                            ref={"contentManager"}
                            moduleData={this.state.moduleData}
                            activities={this.state.activities}
                            onActivityUpdate={this.updateActivities}
                            skillId={this.props.skillId}
                            user={this.props.user}
                            onActivityOpen={this.changeTabVisibility}
                            onNavigationClick={this.navigateTabs}
                            canEdit={this.canEdit()}
                            areActivitiesValid={this.areActivitiesValid()}
                            onPublishModule={this.checkAndPublishModule}
                            updateActivityData={this.updateActivityData}
                            setIsInFlashcardEditTheme={this.setIsInFlashcardEditTheme}
                            userContext={this.props.userContext}
                            updateActivityOnSave={this.getActivitiesUnderModule}
                            />;
                    break;
                case ViewState.LISTEN:
                    var requestUrl = "api/module/getSurveyResponses/{0}/{1}/{2}?isModule={3}".format(this.state.moduleData.surveyId, this.state.moduleData.moduleId, 0, true);
                    toRender = (<div className={"survey-analytics-container "}>
                        <SkilltronUI.view.survey.SurveyQuestionsAnalytics
                            requestUrl={requestUrl}
                            moduleData={this.state.moduleData}
                            contextType={Skilltron.model.Survey.EvaluationContextTypes.MODULE}
                            moduleId={this.state.moduleData.moduleId}
                            evaluationId={this.state.moduleData.evaluationId}
                            isUnSyncedSurvey={this.state.moduleData.isUnSyncedTypeFormSurvey()}
                            canEdit={this.canEdit()}
                            user={this.props.user}
                            ctrCls="survey-analytics-wrapper"
                            surveyId={this.state.moduleData.surveyId} />
                    </div>);
                    break;
                case ViewState.TRACK:
                    toRender =
                        <SkilltronUI.view.skilldetail.ClassRoomModuleTrackingManager
                            moduleData={this.state.moduleData}
                            ref={"modulecompletionTracking"}
                            user={this.props.user}
                            onDataFectched={this.updateState}
                            canEdit={this.hasTrackTabAccess()}
                            onNavigationClick={this.navigateTabs}
                            onModuleStateUpdate={this.onSessionComplete}
                            queryParams={this.props.queryParams}
                            onBatchChange={this.onChangeBatchForTrack}
                            />;
                    break;
                case ViewState.SURVEY_AUTHORING:
                    if (this.state.isAnyOneBatchCompleted && this.state.surveyPreviewUrl !== "") {
                        var iframeAttributes = {};
                        iframeAttributes.src = this.state.surveyPreviewUrl;
                        toRender = <div className={"setting-overlay"}>
                            <div className="col-xs-11 advance-setting-alert survey-preview-alert user-selection-alert">
                                <div className={"popup-heading"}>
                                    <div className={"heading-close-btn"}>
                                        <AppButton
                                            buttonCls={"close-icon secondary-button"}
                                            buttonLabel={"+"}
                                            clickHandler={this.changeTabState.bind(null, 1)} />
                                    </div>
                                </div>
                                <iframe
                                    {...iframeAttributes}
                                    id="surveypreview"
                                    className="survey-prview-iframe" />
                            </div>
                        </div>;
                    }
                    else {
                        toRender =
                            <SkilltronUI.view.skilldetail.ClassRoomModuleSurveyManager
                                key={this.state.activityLoadingState}
                                ref={"modulesurveyview"}
                                onPublishModule={this.checkAndPublishModule}
                                user={this.props.user}
                                onSurveyUpdate={this.updateState}
                                onNavigationClick={this.navigateTabs}
                                canEdit={this.canEdit()}
                                hasValidSessions={this.isSessionDatesValid()}
                                areActivitiesValid={this.areActivitiesValid()}
                                moduleData={this.state.moduleData}
                                onSurveyCreation={this.updateModuleData} />;
                    }
                    break;
                case ViewState.BUZZ:
                    toRender = <div className="module-buzz-listing">
                        <Scrollbars>
                            <SkilltronUI.view.corporate.buzz.MyBuzzPostsListingView
                                user={this.props.user}
                                isFullScreen={true}
                                shareType={Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_MODULE}
                                contextId={this.props.moduleId}
                                isCommonEntityFilterRequired={false}
                                isModuleLevelBuzz={true}
                                userContext={this.props.userContext} />
                        </Scrollbars>
                    </div>;
                    break;
                case ViewState.SURVEY_DETAIL:
                    toRender = this.renderSurveyDetail();
                    break;
                case ViewState.LEARNING_REQUEST:
                    toRender = <ApprovalWorkflowExternalPageView
                                user={this.props.user}
                                userContext={this.props.userContext}
                                initialPostMessageType={ApprovalWorkflowPostMessageType.APPROVAL_WORKFLOW_WEB_DATA_REQUEST}
                                page={"entity/{0}/{1}".format(this.state.moduleData.getEntityModuleType(), this.state.moduleData.moduleId)}
                                ctrCls={'workflow-page col-sm-offset-1 col-sm-10'}
                                containerCtrCls={'workflow-container col-xs-12 '}
                                showParticleLoader={true}
                                postMessage={{
                                    entityName:this.state.moduleData.name
                                }}
                            />
                    break;
            }
        }

        return <div
            className={"row v-span-viewport-below-top-bar new-module-creation-view skill-details class-room-view new-class-room-view selfpaced-module-view full-screen-view "}
            key={this.state.uiRefreshKey}>
            {this.renderModuleHeader()}
            <div
                className={"col-xs-12 class-room-right-pane " + rightPaneCls + noPaddingcls}
                key={this.state.viewState}
            >
                {this.renderTabs()}
                {toRender}
                {this.renderPublishingOptions()}
                {this.renderCertificatePreview()}
                {this.checkAndRenderNotifyOptions()}
                {this.renderPriceChangeConfirmation()}
                {this.renderAdvanceSetting()}
                {this.renderSelectPreRequisiteModules()}
                {this.state.showBackDatedBatchInviteInfo && this.renderBackDatedBatchInviteToast()}
            </div>
        </div>;
    },

    updateState: function () {
        this.setState({
            updateKey: new Date().valueOf()
        });
    },

    refreshUI: function () {
        this.setState({
            uiRefreshKey: new Date().valueOf()
        });
    },

    showNotifyOptions: function (batchData) {
        var currentBatch = batchData || null;
        this.setState({
            showNotifyOptions: true,
            currentBatch: currentBatch
        });
    },

    hideNotifyOptions: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({
            showNotifyOptions: false
        }, function () {
            if (this.state.currentBatch) {
                this.setState({
                    currentBatch: null
                }, function () {
                    var batchDetail = this.refs.modulebatchview;
                    if (batchDetail) {
                        batchDetail.setProcessingStatus();
                    }
                });
            } else {
                this.setState({
                    uiRefreshKey: new Date().valueOf()
                })
            }
        });
    },

    preventClick: function (e) {
        e.stopPropagation();
        e.preventDefault();
    },

    checkAndRenderNotifyOptions: function () {
        var toRender = "";
        if (this.state.showNotifyOptions) {
            toRender = (
                <div onClick={this.preventClick}>
                    <SkilltronUI.util.LocalizedOverlay ctrCls="module-migration-view module-notify-view">
                        <SkilltronUI.view.skilldetail.ClassroomUsersNotifyView
                            skillId={this.props.skillId}
                            batchData={this.state.currentBatch}
                            moduleData={this.state.moduleData}
                            onClose={this.hideNotifyOptions}
                            user={this.props.user}
                            userContext={this.props.userContext}
                            moduleBatches={this.state.iltModuleBatches}
                            toggleBackDatedBatchInviteToast={this.toggleBackDatedBatchInviteToast}
                        />
                    </SkilltronUI.util.LocalizedOverlay>
                </div>
            );
        }
        return toRender;
    },

    getButtonsForCurrentTab: function () {
        const { user } = this.props;
        var saveBtn = "", publishBtn = "", publishBtnToolTip = "",
            cancelBtnTxt = S.getLocaleText("common.closeButton"),
            saveBtnTxt = "common.createButton",
            cancelBtn = <SkilltronUI.util.BackNavigationControl
                ctrCls={"classroom-main-btn secondary-button"}
                onBack={this.state.viewState === ViewState.SURVEY_DETAIL ? this.goUpToSkillDetailedView.bind(null, false):this.goToModuleListingView}
                displayLabel={cancelBtnTxt}
                displayType={Skilltron.model.BackNavDisplayType.BUTTON}/>;
        var moduleData = this.state.moduleData;
        var buttonContainerCls = "";

        switch (this.state.viewState) {
            case ViewState.MODULE_CREATION:
                saveBtn = "";
                if (!this.state.moduleData.isNew()) {
                    saveBtnTxt = "common.saveButton";
                }
                if (this.isSaveNeeded() && this.isClassRoomFormValid() && this.canEdit()) {
                    saveBtn = <AppButton
                                buttonLabel={saveBtnTxt}
                                buttonCls={"classroom-main-btn "}
                                buttonIconCls="icon-save"
                                buttonData={this.state.moduleData}
                                clickHandler={this.saveClick}
                                disabled={!this.isClassRoomFormValid()}/>;
                    cancelBtnTxt = S.getLocaleText("common.cancelButton");
                }
                break;
            case ViewState.INVITEES_MANAGER:
                saveBtn = "";
                publishBtn = "";
                /*var batchDetail = this.refs.modulebatchview;
                if (batchDetail && this.state.moduleData.canUserEditThisModule(this.props.user.userId)) {
                    if ((this.canEdit() || this.props.user.canAddClassroomBatch()) && moduleData.discoverabilityData.isSelfEnrollmentAllowed && this.state.moduleData.isClassRoomModulePublished() && batchDetail.canShowInvite()) {
                        notifyButton = <AppButton buttonLabel={"Invite Users"}
                                                  buttonCls="classroom-main-btn capacity-save"
                                                  clickHandler={this.showNotifyOptions.bind(null, null)}/>;
                    }
                    /!*if (this.canEdit() && batchDetail.isSaveNeeded()) {
                        var saveBtnLabel = (this.state.moduleData.isClassRoomModulePublished()) ? S.getLocaleText("skillDetailedView.creation.saveandnotifyButton") : S.getLocaleText("common.saveButton");
                        saveBtn =
                            <AppButton buttonLabel={saveBtnLabel}
                                       buttonCls="classroom-main-btn capacity-save"
                                       disabled={!batchDetail.canSaveBatches() || !batchDetail.isSessionDatesValid()}
                                       buttonIconCls="icon-save"
                                       buttonData={null}
                                       clickHandler={batchDetail.getUpdatedNominationParticipantsAndSave}/>;
                    }*!/
                }*/
                break;
            case ViewState.MODULE_ENGAGEMENT:
                publishBtn = "";
                var activityViewControls = "";
                if (!this.state.moduleData.isClassRoomModulePublished()) {
                    publishBtnToolTip = (!this.isAnyBatchValid()) ?
                        S.getLocaleText("skillDetailedView.creation.batchValidationToolTip") :
                        (!this.areActivitiesValid()) ? S.getLocaleText("skillDetailedView.creation.activityValidationToolTip") : "";
                    publishBtn = <AppButton
                        buttonLabel={S.getLocaleText("skillDetailedView.creation.publishmoduleButton").format(S.getLocaleText("common.module"))}
                        buttonCls="classroom-main-btn"
                        buttonIconCls="icon-publish"
                        tooltipText={publishBtnToolTip}
                        disabled={!this.isAnyBatchValid() || !this.areActivitiesValid() || !this.isSessionDatesValid()}
                        clickHandler={this.checkAndPublishModule}/>
                }

                if (this.state.hideTabs) {
                    buttonContainerCls = " view-state-buttons";
                    activityViewControls = this.renderActivityViewControls();
                    cancelBtn = "";
                }
                break;
            case ViewState.LISTEN:
                cancelBtn = (
                    <SkilltronUI.util.BackNavigationControl
                        ctrCls={"close-icon secondary-button"}
                        key={"button-1-{0}".format(this.state.viewMode)}
                        displayLabel={S.getLocaleText("common.closeButton")}
                        displayType={Skilltron.model.BackNavDisplayType.BUTTON}
                        onBack={this.goUpToSkillDetailedView.bind(null, false)}/>);
                break;
            case ViewState.TRACK:
                var completionBtn = "", exportBtn = "",
                    importBtn = "", batchHasLearners = false, isPublishedBatch = false, isCompletedBatch = false,
                    errorTip = "";
                var tracking = this.refs.modulecompletionTracking;
                var canEdit = (((user.canDeliverClassroomModules() || user.canAddClassroomBatch() || user.canManageClassroomModulesCompletion()) && this.state.moduleData.canUserEditThisModule(user.userId)) || this.canEdit());
                cancelBtn = "";
                if (tracking && canEdit) {
                    batchHasLearners = tracking.isBatchHasLearners();
                    isPublishedBatch = tracking.isPublishedBatch();
                    isCompletedBatch = tracking.isBatchCompleted();
                    const isProofAttached = tracking.isProofAttached();
                    const isAllSessionsCompleted = tracking.isAllSessionsCompleted();
                    const isStrictAdherenceOfDateAndLocation = tracking.isStrictAdherenceOfDateAndLocation();

                    if (!isPublishedBatch) {
                        errorTip = S.getLocaleText("skillDetailedView.creation.onlyPublishedBatchesCanComplete");
                    } else if (!batchHasLearners) {
                        errorTip = S.getLocaleText("skillDetailedView.creation.onlyBatchesWithUsersCanComplete");
                    } else if (!isAllSessionsCompleted) {
                        errorTip = S.getLocaleText("skillDetailedView.creation.allSessionsNotCompleted");
                    }
                    const canSaveAttendance = tracking.state.attendanceMarkingStatus == 0;
                    let isSyncInProgress = tracking.toDisableImport();
                    let toolLipText = isSyncInProgress ? S.getLocaleText("skillDetailedView.delegatedTeams.importDisableText") : ""  ;
                    if ((isPublishedBatch || isCompletedBatch) && batchHasLearners) {
                        if (tracking.state.selectedBatchId !== 0 && tracking.hasMarkAttendanceAccess()) {
                            importBtn =
                            <SkilltronUI.util.Tooltip
                                    ctrCls="classroom-main-btn tooltip-dark"
                                    message={toolLipText}
                                    position={Skilltron.model.PositionTypes.BOTTOM}
                                    hideTooltip={!toolLipText}
                                >
                                        <SkilltronUI.util.UserImportButton
                                            ctrCls={"classroom-main-btn"}
                                            ctrIconCls={"icon-info"}
                                            buttonLabel={S.getLocaleText("common.import")}
                                            toolTipLabel={S.getLocaleText("skillDetailedView.creation.importToolTipLabel")}
                                            clickHandler={tracking.checkSyncTypeAndProceedImport}
                                            onTemplateImport={this.exportUserImportTemplateToExcel}
                                            isCustomImport={true}
                                            disabled={isStrictAdherenceOfDateAndLocation || tracking.isStrictAdherenceOfDateAndLocation("LEARNERS") || isSyncInProgress }/>
                                </SkilltronUI.util.Tooltip>
                            const saveBtnText = S.getLocaleText("common.saveButton");
                            const saveBtnAction = tracking.updateParticipationLog;
                            saveBtn = (
                                <AppButton
                                    uniqueId={'SAVE_BUTTON'}
                                    buttonLabel={saveBtnText}
                                    buttonCls="classroom-main-btn"
                                    buttonIconCls="icon-save"
                                    tooltipText={ !canSaveAttendance ? S.getLocaleText("courseManagementView.batchDetails.attendanceMarkingTooltip") : ""}
                                    disabled={isStrictAdherenceOfDateAndLocation || !isProofAttached || !canSaveAttendance}
                                    clickHandler={saveBtnAction}/>);
                        }
                        if(this.hasTrackExportAccess()) {
                        exportBtn = (
                            <AppButton
                                uniqueId={'EXPORT_BUTTON'}
                                buttonLabel={S.getLocaleText("common.export")}
                                disabled={!tracking.canEnableExport()}
                                buttonCls="classroom-main-btn"
                                buttonIconCls="icon-importnexport"
                                clickHandler={tracking.exportToExcel}/>);
                        }

                        if (!isCompletedBatch) {
                            const hasBatchCompletionAccess = this.hasBatchCompletionAccess();
                            const isDisabled = this.state.hasMarkedComplete
                                || !batchHasLearners
                                || !isPublishedBatch
                                || isStrictAdherenceOfDateAndLocation
                                || !isProofAttached
                                || !isAllSessionsCompleted
                                || !this.hasBatchCompletionAccess();

                            const clickHandler = () => {
                                if(tracking.isAttendanceMarked()){
                                    this.setState({
                                        hasMarkedComplete : true
                                    })
                                }
                                tracking.saveAndMarkAsComplete()
                            }
                            if(!hasBatchCompletionAccess){
                                errorTip = S.getLocaleText("skillDetailedView.creation.noBatchCompletionAccess");
                            }
                            completionBtn = (
                                <SkilltronUI.util.Tooltip
                                    ctrCls="classroom-main-btn tooltip-dark"
                                    message={errorTip}
                                    position={Skilltron.model.PositionTypes.BOTTOM}
                                    hideTooltip={!errorTip}
                                >
                                    <AppButton
                                        uniqueId={'MARK_BATCH_COMPLETE'}
                                        buttonLabel={S.getLocaleText("skillDetailedView.creation.markBatchAsComplete")}
                                        buttonCls=""
                                        disabled={isDisabled}
                                        clickHandler={clickHandler}/>
                                </SkilltronUI.util.Tooltip>);
                                
                        }
                    }
                }
                break;
            case ViewState.SURVEY_AUTHORING:
                var previewBtn;
                var moduleSurveyPanel = this.refs.modulesurveyview;
                if (moduleSurveyPanel) {
                    var saveBtnLabel = (moduleSurveyPanel.state.isSavingSurvey)
                        ? S.getLocaleText("common.saveInProgress")
                        : S.getLocaleText("skillDetailedView.creation.saveToLaunchLabel");
                    if (moduleSurveyPanel.isSaveNeeded() && this.canEdit()) {
                        saveBtn = (
                            <AppButton
                                buttonLabel={saveBtnLabel}
                                buttonCls="classroom-main-btn"
                                disabled={!moduleSurveyPanel.isSurveyFormValid() || moduleSurveyPanel.state.isSavingSurvey}
                                buttonIconCls="icon-save"
                                clickHandler={moduleSurveyPanel.createSurvey}/>);
                    }
                    if (moduleSurveyPanel.state.survey && !moduleSurveyPanel.state.survey.isNew) {
                        previewBtn = (
                            <AppButton
                                buttonLabel={S.getLocaleText("common.preview")}
                                buttonCls="classroom-main-btn"
                                disabled={moduleSurveyPanel.state.survey.isNew}
                                buttonIconCls="icon-preview"
                                buttonData={2}
                                clickHandler={this.enforceNaviagateAndOpenSurveyEditor}/>);
                    }
                    publishBtn = "";
                    if (!this.state.moduleData.isClassRoomModulePublished()) {
                        publishBtnToolTip = (!this.isAnyBatchValid())
                            ? S.getLocaleText("skillDetailedView.creation.batchValidationToolTip")
                            : (!this.areActivitiesValid())
                                ? S.getLocaleText("skillDetailedView.creation.activityValidationToolTip")
                                : "";
                        publishBtn = <AppButton
                            buttonLabel={S.getLocaleText("skillDetailedView.creation.publishmoduleButton").format(S.getLocaleText("common.module"))}
                            buttonCls="classroom-main-btn"
                            buttonIconCls="icon-publish"
                            tooltipText={publishBtnToolTip}
                            disabled={!this.isAnyBatchValid() || !this.areActivitiesValid() || !this.isSessionDatesValid()}
                            clickHandler={this.checkAndPublishModule}/>
                    }
                }
                cancelBtn = (
                    <SkilltronUI.util.BackNavigationControl
                        ctrCls={"classroom-main-btn secondary-button"}
                        displayLabel={S.getLocaleText("common.goBack")}
                        displayType={Skilltron.model.BackNavDisplayType.BUTTON}
                        onBack={this.changeTabState.bind(this, 1)}/>);
                break;
        }
        return <div className={"button-container action-buttons " + buttonContainerCls} key={this.state.updateKey}>
            {cancelBtn}
            {completionBtn}
            {importBtn}
            {exportBtn}
            {saveBtn}
            {activityViewControls}
        </div>;
    },

    backToActivityListing: function () {
        var contentManager = this.refs.contentManager.getWrappedInstance();

        if (contentManager) {
            contentManager.backToListing();
        }
    },

    exportUserImportTemplateToExcel: function (e) {
        e.stopPropagation();
        var excelColumns = [
            {
                fieldName: 'userName',
                fieldDisplayName: S.getLocaleText("common.userName")
            },
            {
                fieldName: 'comments',
                fieldDisplayName: S.getLocaleText("skillDetailedView.creation.commentsLabel")
            },
            {
                fieldName: 'attendance',
                fieldDisplayName: S.getLocaleText("skillDetailedView.creation.attendanceLabel")
            }
        ];

        var excelRows = [{
            userName: "",
            comments: "",
            attendance:""
        }];
        var exportRequest = {
            excelFields: excelColumns,
            data: excelRows,
            workSheetName: "Excel-Template-For-Marking-Attendance"
        };

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(exportRequest),
            callback: function (data) {
                var fileData = [data];
                var fileName = "Excel-Template-For-Marking-Attendance.xlsx";
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            }
        });
        exportRequest.submitRequest({ responseType: "arraybuffer" });
    },

    isSessionDatesValid: function () {
        var invalidSessions = this.getInvalidSessions();
        return invalidSessions.length === 0;
    },

    getInvalidSessions: function () {
        return [];
    },

    isValidSession: function (session) {
        return (session.sessionName !== "" && session.sessionStartDate !== "" && session.sessionEndDate !== "");
    },

    renderModuleHeader: function () {
        var moduleHeader = "";
        let activityDetail = "";
        if (!this.state.showModuleDefinition) {
            var classRoomDefaultNameandImage = Skilltron.model.skill.SkillModule.getModuleTypesAndNames().find(function (module) {
                return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
            });
            var imageUrl = (this.state.moduleData.moduleImageUrl) ? this.state.moduleData.moduleImageUrl : classRoomDefaultNameandImage.defaultImagePlaceHolder;
            if(this.state.viewState === ViewState.MODULE_ENGAGEMENT && this.state.selectedActivity != null){
                const ToolTip = this.state.assetDetails !== null
                    ? (<div className="tooltip-text">
                        <span title={this.state.assetDetails.fileName}>
                            {"{0} : {1}".format(S.getLocaleText("common.fileName"),this.state.assetDetails.fileName)}
                        </span>
                        {this.state.assetDetails.size
                            && (<span>
                                {"{0} : {1}".format(S.getLocaleText("common.size"),this.state.assetDetails.size)}
                            </span>)}
                    </div>)
                    : '';
                const activityDisplayMeta = this.state.selectedActivity.getActivityTypeDisplayMeta();

                const betaTag = isActivityBeta(this.state.selectedActivity.activityType,this.props.user)
                    ? <BetaTag tagCls="activity-beta-tag"/>
                    : '';

                activityDetail = <div className={"activity-detail title-container"}>
                    <div className={" title"}>
                        <div className="module-name-container">
                            <span className={"module-name"}>
                                {this.state.selectedActivity.name}
                            </span>
                            {betaTag}
                            {this.state.assetDetails !== null && (
                            <SkilltronUI.util.Tooltip
                                position={Skilltron.model.PositionTypes.BOTTOM}
                                ctrCls={"tooltip-dark"}
                                rawHtml={ToolTip}>
                                <AppIcon  iconCls="icon-info"/>
                            </SkilltronUI.util.Tooltip>)}
                        </div>
                        {activityDisplayMeta.estimatedTime > 0
                            ? <div className={"info-text volume-display"}>
                                    <span className={"volume-text"}>
                                        {activityDisplayMeta.volumeDisplay}
                                    </span>
                                {activityDisplayMeta.unit}
                            </div>
                            : ""}
                    </div>
                </div>;
            }
            var contentManager = this.refs.contentManager?.getWrappedInstance();
            var hideHeaderCls = contentManager?.state?.selectedActivity?.activityType == Skilltron.model.Activity.ActivityTypes.QUIZ_V2 ? " hide" : "";
            moduleHeader = <div className={"module-header col-xs-12 " + hideHeaderCls} key={this.state.updateKey}>
                <div className={"back-button-container "}>
                    <SkilltronUI.util.BackNavigationControl
                        ref={"navBackButton"}
                        ctrCls={"trainer-back-btn"}
                        onBack={this.goUpToSkillDetailedView}/>
                </div>
                <div className={" title-container  " + ((this.state.viewState === ViewState.MODULE_ENGAGEMENT && this.state.assetDetails !== null) ? "module-detail" : "")}>
                    <div className={"image"}>
                        <SkilltronUI.util.SlickImage
                            ctrCls={"new-module-image corp-image-holder "}
                            imageUrl={imageUrl}/>
                    </div>
                    <div className={"title"}>
                        <span className={"module-name"}>{this.state.moduleData.name}</span>
                        <span className={"module-desc"}>{this.state.moduleData.description}</span>
                        {(this.state.viewMode !== 6 && this.canEdit()) &&
                            <AppButton
                                clickHandler={this.goToDefineView}
                                buttonCls="edit-icon"
                                buttonIconCls="corp-icon-edit-36"
                                isNewIcon={true}/>}
                    </div>
                </div>
                {activityDetail}
                <div className={"action-buttons"}>
                    {this.getButtonsForCurrentTab()}
                </div>
            </div>
        }
        return moduleHeader;
    },

    renderTabs: function () {
        var moduleData = this.state.moduleData;
        var isSurveyAvailable = (moduleData.evaluationId !== 0 || (typeof (moduleData.surveyId) !== "undefined" && moduleData.surveyId !== null && moduleData.surveyId !== ""));
        var tabbedComponent = "";
        if (!this.state.showModuleDefinition && this.state.viewState !== ViewState.SURVEY_DETAIL && this.state.viewState !== ViewState.LISTEN && !this.state.hideTabs) {
            var tabs = [
                {
                    iconCls: "",
                    ctrCls: "",
                    name: S.getLocaleText("skillDetailedView.creation.configureLabel"),
                    active: (this.state.viewState === ViewState.MODULE_CREATION),
                    data: ViewState.MODULE_CREATION
                },
                {
                    iconCls: "",
                    ctrCls: "",
                    name: S.getLocaleText("skillDetailedView.creation.inviteLabel"),
                    active: (this.state.viewState === ViewState.INVITEES_MANAGER),
                    disabled: moduleData.isNew(),
                    data: ViewState.INVITEES_MANAGER
                },
                {
                    iconCls: "",
                    ctrCls: " review-submissions-tab",
                    name: S.getLocaleText("skillDetailedView.creation.engageLabel"),
                    active: (this.state.viewState === ViewState.MODULE_ENGAGEMENT),
                    disabled: moduleData.isNew(),
                    data: ViewState.MODULE_ENGAGEMENT
                },
                {
                    iconCls: "",
                    ctrCls: "review-submissions-tab",
                    name: S.getLocaleText("skillDetailedView.creation.trackLabel"),
                    active: (this.state.viewState === ViewState.TRACK),
                    disabled: (moduleData.isNew() || moduleData.state === 1),
                    data: ViewState.TRACK
                }
            ];
            
            if (this.props.user.isBuzzEnabled()) {
                tabs.push({
                    iconCls: "",
                    ctrCls: "",
                    name: S.getLocaleText("common.buzz"),
                    active: (this.state.viewState === ViewState.BUZZ),
                    disabled: (!moduleData.isBuzzEnabled),
                    data: ViewState.BUZZ
                });
            }

            if (isSurveyAvailable && this.state.isAnyOneBatchCompleted && this.hasSurveyTabAccess()) {
                tabs.splice(3, 0, {
                    iconCls: "",
                    ctrCls: "review-submissions-tab",
                    name: S.getLocaleText("skillDetailedView.creation.surveyResults"),
                    active: (this.state.viewState === ViewState.LISTEN),
                    disabled: this.state.moduleData.isNew(),
                    data: ViewState.LISTEN
                });
            }

            if(this.props.user.getApprovalWorkflowConfig().isEnabled && this.state.moduleData.approvalWorkflowId) {
                tabs.push({
                    iconCls: "",
                    ctrCls: "learning-request-tab",
                    name: S.getLocaleText("approvalWorkflow.profileDropDownOptions.learningRequests"),
                    active: this.state.viewState === ViewState.LEARNING_REQUEST,
                    disabled: this.state.moduleData.isNew(),
                    data: ViewState.LEARNING_REQUEST
                })
            }

            tabbedComponent = (
                <div className="tab-cover">
                    <TabbedComponent
                        key={this.props.tabViewState}
                        ctrCls="col-xs-12 col-md-10 col-sm-12 col-md-offset-1 classroom-sessions-tabs new-tabs-container left-tab-switch"
                        tabs={tabs}
                        onTabSelection={this.changeTab}/>
                </div>);
        }
        return tabbedComponent;
    },

    clearCacheOnSkillAndModuleListScreen() {
        this.props.setRefreshModule({
            refreshModule: true
        })
        this.props.setRefreshSkill({
            refreshSkill: true
        })
    },

    onModuleDefinedComplete: function (moduleData, moduleMirror, result) {
        this.clearCacheOnSkillAndModuleListScreen();
        if (moduleMirror.moduleId === 0) {
            moduleData.moduleId = result;
            moduleMirror.moduleId = result;
        }
        this.setState({
            showModuleDefinition: false,
            moduleData: moduleData,
            moduleMirror: moduleMirror,
            fromTypeSelector: true
        }, function () {
            var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(this.props.metaData);
            Skilltron.app.AppHelper.navigateToUrl("/classroom/create/{0}/{1}/4/{2}".format(this.props.metaData.skillId, this.state.moduleData.moduleId, meta));
        });
    },

    onDefinitionViewCancel: function (navBackButton) {
        if (!this.state.fromEditView) {
            navBackButton.goBack(null, null, this.state.toEnforceNavigate);
        }
        else {
            this.setState({
                showModuleDefinition: false
            })
        }
    },

    goToDefineView: function () {
        this.setState({
            showModuleDefinition: true,
            fromEditView: true
        });
    },

    createModuleLevelBuzz:function(){
        Skilltron.app.AppHelper.fire("corporateflow:onBuzzCreate",null);
    },

    updateActivities: function (activities, shouldRerender) {
        var newState = (activities.length > 0)
            ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY;
        var moduleData = this.state.moduleData;
        moduleData.activities = activities;
        this.setState({
            activities: activities,
            moduleData: moduleData,
            activityLoadingState: (shouldRerender) ? newState : this.state.activityLoadingState
        });
    },

    saveClick: function (e) {
        this.isModulePriceChanged(e, 0);
    },

    isModulePriceChanged: function (e, action) {
        var modifiedModule = this.state.moduleData;
        var oldModule = this.state.moduleMirror;
        var me = this;
        if ((modifiedModule.modulePrice !== oldModule.modulePrice) || (modifiedModule.rewardPoint !== oldModule.rewardPoint)) {
            this.setState({
                showPriceChangeConfirmation: true,
                selectedAction: action
            })
        }
        else {
            this.handleCreate(e, action);
        }
    },

    hidePriceChangeConfirmation: function () {
        this.setState({
            showPriceChangeConfirmation: false
        });
    },

    renderPriceChangeConfirmation: function () {
        var me = this;
        var toRender = "";
        if (this.state.showPriceChangeConfirmation) {
            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    ctrCls={"price-change-confirmation-box"}
                    messageText={S.getLocaleText("skillDetailedView.creation.modulePricing.priceAssignmentConfirmation")}
                    displayNoButton={true}
                    noButtonText={S.getLocaleText("common.cancelButton")}
                    yesButtonText={S.getLocaleText("common.apply")}
                    onCancel={function () {
                        me.hidePriceChangeConfirmation()
                    }}
                    onSubmit={function () {
                        me.hidePriceChangeConfirmation();
                        me.handleCreate(null, me.state.selectedAction);
                    }}>
                </SkilltronUI.util.CorporateUserConfirmationAlert>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return toRender;
    },

    nextClick: function (e, action) {
        if (this.isSaveNeeded() && this.isClassRoomFormValid() && this.canEdit()) {
            this.isModulePriceChanged(e, action);
        } else {
            this.navigateTabs(e, action);
        }
    },

    changeTabVisibility: function (selectedActivity, state) {
        this.setState({
            hideTabs: state,
            selectedActivity: selectedActivity
        }, function () {
            if (selectedActivity) {
                this.setState({
                    currentLanguage: selectedActivity.contentLanguage,
                });
            }
        });
    },

    navigateTabs: function (e, action) {
        var currentTabIndex = this.state.viewState;
        if (action === 1) {
            currentTabIndex -= 1;
        } else {
            currentTabIndex += 1;
        }
        this.changeTab(currentTabIndex, currentTabIndex);
    },

    canPublishModule: function () {
        return this.isAnyBatchValid() && this.areActivitiesValid();
    },

    isAnyBatchValid: function () {
        return true;
    },

    isValidBatch: function (batch) {
        return (batch.batchId !== 0 && batch.batchName !== "" && ((((batch.batchStartDate !== "" && batch.batchEndDate !== "") || (batch.venue !== "" || batch.registrationClosingDate !== "")) && (batch.mincapacity <= batch.capacity || batch.capacity === 0)) || batch.isNominationBatch));
    },

    areActivitiesValid: function () {
        var allValid = true;
        if (this.state.activityLoadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE) {
            this.state.activities.forEach(function (a) {
                allValid = allValid && a.isActivityValid();
            });
        }
        return allValid;
    },

    renderClassRoomCreationForm: function () {
        var ctrCls = "col-xs-12 col-sm-offset-1 col-sm-10 classroom-creation module-settings-view";
        var formHeading = S.getLocaleText("skillDetailedView.creation.headingClassRoom");
        var disableCls = (this.hasEditConfigureTabAccess()) ? "" : " read-only";
        var dbPointer = this.props.user.dbPointer.toLowerCase();
        var isTagMandatory = (dbPointer === "mnm" || dbPointer === "mnmqa");
        var withOverrideCls = "", priceOverRideWidget = "";
        var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());
        if (learnerWalletConfig.enabled) {
            withOverrideCls = "with-price-override";
            priceOverRideWidget = (
                <SkilltronUI.view.skilldetail.ModulePriceOverrideComponent
                    key={this.state.priceUpdateKey}
                    ctrCls={"self-paced-pricing"}
                    moduleData={this.state.moduleData}
                    user={this.props.user}
                    userContext={this.props.userContext}
                    onPriceUpdate={this.updateModulePrice}
                    onRewardUpdate={this.updateModuleReward}/>);
        }
        return (<Scrollbars autoHide={true} className={"module-settings-view-scroll-bar"}>
            <div className={ctrCls + disableCls}>
                <div className={"enrollment-settings-group " + withOverrideCls}>
                    {this.renderPrivateSettings()}
                    {this.renderCompletionSettings()}
                    {this.renderSelfEnrollmentSettingOptions()}
                    {this.renderModuleBuzzConfiguraion()}
                    {this.renderDiscoverabilitySettings()}
                    {this.renderModuleNotificationSettings()}
                </div>
                {priceOverRideWidget}
            </div>
        </Scrollbars>);
    },

    renderCompletionSettings: function () {
        var moduleData = this.state.moduleData;
        var isSurveyAvailable = (moduleData.evaluationId !== 0 || (typeof (moduleData.surveyId) !== "undefined" && moduleData.surveyId !== null && moduleData.surveyId !== ""));
        var surveyBtn = "";
        var surveyMandatoryCheckBox = "";
        if (isSurveyAvailable) {
            if (moduleData.batchInfo.batchStatus !== Skilltron.model.skill.SkillModule.States.COMPLETED && moduleData.evaluationStatus === 0) {
                surveyBtn = (
                    <AppButton
                        buttonCls={"close-icon cta-button"}
                        buttonIconCls={"icon-edit"}
                        buttonLabel={S.getLocaleText("skillDetailedView.creation.editSurvey")}
                        buttonData={1}
                        clickHandler={this.enforceNaviagateAndOpenSurveyEditor}/>)
            }
            else if (this.state.isAnyOneBatchCompleted || moduleData.evaluationStatus === 1) {
                surveyBtn = (<AppButton
                    buttonCls={"close-icon cta-button"}
                    buttonIconCls={"icon-preview"}
                    buttonLabel={S.getLocaleText("common.preview")}
                    buttonData={2}
                    clickHandler={this.enforceNaviagateAndOpenSurveyEditor}/>)
            }
            if(moduleData.isSurveyEnabled) {
                var mandatoryNote = "";
                if (this.state.moduleData.isSurveyMandatory) {
                    mandatoryNote = <div className={"mandatory-note"}>
                        <span className={"mandatory-icon"}>
                            {"*"}
                        </span>
                        {S.getLocaleText("skillDetailedView.creation.mandatorySurveyNote")}
                    </div>
                }
                surveyMandatoryCheckBox = <div className={"completion-setting-row survey-settings-container survey-mandatory-setting"}>
                    <SkilltronUI.util.Checkbox
                        checkBoxLabel={S.getLocaleText("skillDetailedView.creation.makeMandatoryLabel")}
                        isProcessing={this.state.updatingSurveyMandatory}
                        onCheckboxChange={this.setMandatoryPreference}
                        checked={moduleData.isSurveyMandatory}
                        ctrCls={"setting-row certificate"}
                    />
                        {mandatoryNote}
                </div>;
            }
        } else {
            surveyBtn = <AppButton
                buttonCls={"close-icon cta-button"}
                buttonIconCls={"icon-add"}
                disabled={this.state.fetchingEvaluationDetail}
                buttonLabel={S.getLocaleText("skillDetailedView.creation.addSurvey")}
                buttonData={1}
                clickHandler={this.enforceNaviagateAndOpenSurveyEditor}/>
        }

        return <div className={"settings-group certificate-feedback-setting"}>
            <div className={"settings-heading completion-settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.activityCompletionSettingHeading")}
            </div>
            <div className={"completion-settings-container"}>
                {this.renderCertificateOptions()}
                <div className={"completion-setting-row survey-settings-container"}>
                    <SkilltronUI.util.Checkbox
                        checkBoxLabel={S.getLocaleText("skillDetailedView.creation.feedbacksurvey")}
                        onCheckboxChange={this.setFeedbackPreference}
                        disabled={!isSurveyAvailable}
                        isProcessing={this.state.updatingSurveyAvailable}
                        checked={moduleData.isSurveyEnabled}
                        ctrCls={"setting-row certificate"}/>
                    {surveyBtn}
                </div>
                {surveyMandatoryCheckBox}
            </div>
        </div>;
    },

    setFeedbackPreference: function (isChecked) {
        var me = this;
        var moduleData = this.state.moduleData;
        moduleData.setSurveyEnabled(!isChecked);
        const moduleMeta = moduleData.getMetaInformationObjectBasedOnType();
        moduleData.metaInformation = JSON.stringify(moduleMeta);
        this.setState({
            updatingSurveyAvailable: true
        }, function () {
            var saveCertificateOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
                parameterString: JSON.stringify(moduleData),
                callback: function (response) {
                    me.setState({
                        updatingSurveyAvailable: false,
                    }, function () {
                        if (isChecked) {
                            me.state.moduleData.setIsSurveyIsMandatory(false);
                            me.setMandatoryPreference(isChecked);
                        }
                        me.updateState();
                    });
                }
            });
            saveCertificateOperation.submitRequest();
        });
    },

    setMandatoryPreference: function (isChecked) {
        var me = this;
        this.setState({
            updatingSurveyMandatory: true
        }, function () {
            var updateSurveyAvailabilityOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl("api/evaluation/setEvaluationMandatoryStatus"),
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                parameterString: JSON.stringify({
                    EvaluationId: this.state.moduleData.evaluationId,
                    IsMandatory: !isChecked ? 1 : 0
                }),
                callback: function (data) {
                    me.setState({
                        updatingSurveyMandatory: false
                    }, function () {
                        me.state.moduleData.setIsSurveyIsMandatory(!isChecked);
                        me.updateState();
                    });
                }
            });
            updateSurveyAvailabilityOperation.submitRequest();
        });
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
                                <AppButton
                                    buttonCls="close-alert-button"
                                    buttonIconCls="icon-wrong"
                                    clickHandler={function () {
                                        Skilltron.app.AppHelper.hideUserAlert()
                                    }}/>
                                <SkilltronUI.view.survey.SurveyAuthoringManager
                                    contextData={this.state.moduleData}
                                    evaluationId={this.state.moduleData.evaluationId}
                                    canEdit={this.canEdit()}
                                    showPreview={true}
                                    onSave={this.updateSurveyToModule}
                                    onSurveyUpdate={this.updateSurveyToModule}
                                    isSurveyAvailableWithQuestion={this.state.isSurveyAvailableWithQuestion}
                                    user={this.props.user}
                                    onClose={function () {
                                        Skilltron.app.AppHelper.hideUserAlert();
                                    }}
                                    surveyType={Skilltron.model.Survey.EvaluationContextTypes.MODULE}/>
                            </div>
                        </SkilltronUI.util.LocalizedOverlay>)
                });
            }
        } else {
            this.setState({
                updateKey: new Date().valueOf(),
                viewState: ViewState.SURVEY_DETAIL
            });
        }
    },

    renderSurveyDetail: function () {
        if (this.state.moduleData.isUnSyncedTypeFormSurvey()) {
            var iframeAttributes = {};
            iframeAttributes.src = this.state.surveyPreviewUrl;
            return <div className={"setting-overlay"}>
                <div className="col-xs-11 advance-setting-alert survey-preview-alert user-selection-alert">
                    <div className={"popup-heading"}>
                        <div className={"heading-close-btn"}>
                            <AppButton
                                buttonCls={"close-icon secondary-button"}
                                buttonLabel={"+"}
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
            canEdit={this.canEdit()}
            onSave={this.updateSurveyToModule}
            onSurveyUpdate={this.updateSurveyToModule}
            isDraft={this.state.moduleData.evaluationId === 0 || !this.state.isAnyOneBatchCompleted}
            user={this.props.user}
            onClose={function () {
                Skilltron.app.AppHelper.hideUserAlert();
            }}
            surveyType={Skilltron.model.Survey.EvaluationContextTypes.MODULE}/>;
    },

    updateSurveyToModule: function (evaluationData) {
        if (this.state.moduleData.evaluationId === 0) {
            this.publishEvaluationsToExistingBatches();
        }
        this.state.moduleData.setEvaluationId(evaluationData.data.moduleSurveyData.evaluationId);
        this.onStateUpdate();
    },

    publishEvaluationsToExistingBatches: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.publishingSurvey")
        });
        var me = this;
        var publishSurveyOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/addPublishedBatchLearnersToEvaluation?moduleId={0}".format(this.state.moduleData.moduleId)),
            callback: function (data) {
                me.getEvaluationId();
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        publishSurveyOperation.submitRequest();
    },

    onStateUpdate: function () {
        this.setState({});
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
                    updateKey: new Date().valueOf(),
                    surveyPreviewUrl: JSON.parse(data),
                    viewState: ViewState.LISTEN
                });
            }
        });
        getSurveyUrlOperation.submitRequest();
    },

    onCostChange: function (moduleCost) {
        this.state.moduleData.setModuleCost(moduleCost);
        this.setState({});
    },

    renderDiscoverabilitySettings: function () {
        var moduleData = this.state.moduleData;
        return <SkilltronUI.view.skilldetail.ModuleDiscoverabilitySettingsView
            udfUpdateKey={this.state.udfUpdateKey}
            skillId={this.props.skillId}
            user={this.props.user}
            showUdfOptions={moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY}
            onSettingsChange={this.updateDiscoverabilityChanges}
            discoverabilityData={this.state.moduleData.discoverabilityData}
            canShowApprovalWorkflow={true} // can update after API call
            selectedWorkflowId={this.state.selectedWorkflowId}
            workflowList={this.state.workflowList}
            managerTypes={this.state.managerTypes}
            workflowListDetails={this.state.workflowListDetails}
            onWorkflowChange={this.onWorkflowChange}
            onCostChange={this.onCostChange}
            entityCost={this.state.moduleData.moduleCost}
            isModuleAuthor={this.checkCurrentIsModuleAuthor()}
            ctrCls={"settings-group target-audiences"}/>
    },

    checkCurrentIsModuleAuthor: function () {
        return this.state.moduleData.authorUserId !== 0 && this.state.moduleData.isCurrentUserIsModuleAuthor(this.props.user.userId);
    },

    renderSelfEnrollmentSettingOptions: function () {
        var value = this.getValueForSelfEnrollmentSetting();
        return <div className={"settings-group selfenrollment-settings"}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.moduleSettings.selfEnrollmentHeading")}
            </div>
            <div className={"settings-rows"}>
                <SkilltronUI.util.RadioGroup
                    options={this.getSelfEnrollmentSettingOptions()}
                    onChange={this.setModuleEnrollmentSetting}
                    ctrCls={"enrolment-setting"}
                    value={value}/>
            </div>
        </div>;
    },

    getValueForSelfEnrollmentSetting () {
        const moduleData = this.state.moduleData;
        let value = moduleData?.discoverabilityData?.isSelfEnrollmentAllowed ? 1 : 0;
        if (moduleData.targetAudienceFor === Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY) {
            value = 2;
        }
        return value;
    },

    getSelfEnrollmentSettingOptions: function () {
        var options = [
            {
                value: 0,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.donotAllowAllSelfEnroll")
            },
            {
                value: 1,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.allowAllSelfEnroll")
            }
        ];
        var isListTypeUDFPresent = this.checkIfListTypeUDFPresent();
        if (isListTypeUDFPresent) {
            options.push({
                value: 2,
                label: S.getLocaleText("skillDetailedView.creation.moduleSettings.targettedSelfEnrollment")
            });
        }
        return options;
    },

    checkIfListTypeUDFPresent: function () {
        var isListTypeUDFPresent = false;
        this.props.user.organizationalMetaDataFields.forEach(function (item) {
            if (item.fieldType === "List") {
                isListTypeUDFPresent = true;
            }
        });

        return isListTypeUDFPresent;
    },

    updateDiscoverabilityChanges: function (updatedDiscoverabilityData) {
        var moduleData = this.state.moduleData;
        updatedDiscoverabilityData.isSelfEnrollmentAllowed = moduleData.discoverabilityData.isSelfEnrollmentAllowed;
        moduleData.discoverabilityData = updatedDiscoverabilityData;
        this.setState({
            moduleData: moduleData
        });
    },

    updateModulePrice: function (updatedPrice) {
        var moduleData = this.state.moduleData;
        moduleData.modulePrice = updatedPrice;
        this.updateModuleData(moduleData);
    },

    updateModuleReward: function (updatedRewardPoint) {
        var moduleData = this.state.moduleData;
        moduleData.rewardPoint = updatedRewardPoint;
        this.updateModuleData(moduleData);
    },

    setModuleEnrollmentSetting: function (selectedOption) {
        var moduleData = this.state.moduleData;
        const prevValue = this.getValueForSelfEnrollmentSetting();
        if (prevValue === selectedOption.value) {
            return;
        }
        var updatedSettingValue = selectedOption.value;
        var targetAudienceFor = 0;
        if (updatedSettingValue !== 2) {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0 && moduleData.targetAudienceFor !== Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY)
                ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.PUSH_ONLY : 0;
            if (targetAudienceFor === 0) {
                moduleData.discoverabilityData.udfValues = [];
            }
        } else {
            targetAudienceFor = (moduleData.targetAudienceFor !== 0 && moduleData.targetAudienceFor !== Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH)
                                ? Skilltron.model.skill.SkillModule.TargetAudienceOptions.BOTH
                                : Skilltron.model.skill.SkillModule.TargetAudienceOptions.SELF_ONLY;
        }
        moduleData.discoverabilityData.isSelfEnrollmentAllowed = (updatedSettingValue !== 0);
        moduleData.allowSelfEnrollment = (updatedSettingValue !== 0);
        moduleData.targetAudienceFor = targetAudienceFor;
        this.setState({
            moduleData: moduleData
        });
    },

    renderCertificateOptions: function () {
        if (!this.canEdit()) {
            return "";
        }
        var certificateOptions = "", certificateSelector = "";
        var certificatePreference = this.props.user.getModuleCertificateConfiguration();
        var classRoomCertificate = certificatePreference.find(function (certificate) {
            return certificate.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        });
        let toRenderCertificateExpiry = (this.state.availableCertificates || [])?.find((certificate) => {
            return certificate.templateId === this.state.moduleData?.selectedCertificateDesign && certificate.designConfiguration?.isCertificateExpiryEnabled && this.state.moduleData.isCertificateAvailable
        });
        if (classRoomCertificate && classRoomCertificate.preferredCertificateDesignIds.length > 0) {
            if (this.state.moduleData.isCertificateAvailable) {
                certificateSelector = this.renderCertificateThumbnails();
            }
            certificateOptions =
                <div className="settings-group selfenrollment-settings settings-group private-settings-selector">
                    <div className={"settings-rows"}>
                        <div className={"checkbox-row"}>
                            <SkilltronUI.util.Checkbox
                                checkBoxLabel={S.getLocaleText("skillDetailedView.creation.certificateLabel")}
                                onCheckboxChange={this.setCertificatePreference}
                                checked={this.state.moduleData.isCertificateAvailable}
                                ctrCls={"setting-row certificate"}/>
                            <AppButton
                                buttonLabel={S.getLocaleText("skillDetailedView.creation.quickPreviewLabel")}
                                buttonCls="preview-btn secondary-button"
                                disabled={!this.state.moduleData.isCertificateAvailable
                                    || this.state.moduleData.selectedCertificateDesign === 0
                                    || this.state.isUpdatingCertificate}
                                clickHandler={this.showCertificatePreview}/>
                        </div>
                        {certificateSelector}
                        {toRenderCertificateExpiry && this.renderCertificateExpiryOption()}
                    </div>
                </div>
        }
        return certificateOptions;
    },

    renderCertificateExpiryOption :function (){
        var me = this;
        return (
            <div className="certificate-expiry-container">
                <div className="certificate-expiry-label-container">
                    <div className="certificate-expiry-label">{S.getLocaleText("skillDetailedView.creation.setCertificateExpiryLabel")}</div>
                    <InfoIconTooltip
                        tooltipCls={"certificate-expiry-tooltip"}
                        position={Skilltron.model.PositionTypes.RIGHT}
                        tooltipMessage={S.getLocaleText("skillDetailedView.creation.certificateExpiryInfo")}
                    />
                </div>    
                <div className="certificate-expiry-description">{S.getLocaleText("skillDetailedView.creation.certificateExpiryDescription")}</div>
                <div className="certificate-expiry-textbox-container">
                    <DisprzTextField
                    ctrCls="input-field certificate-expiry-text-field"
                    type={CertificateExpiryTextFieldType}
                    value={this.state.certificateExpiry ?? ''}
                    maxLength={4}
                    onChange={this.handleCertificateExpiryInputChange}
                    uniqueId={1749557299660}
                    label={""}
                    placeholder={S.getLocaleText("skillDetailedView.creation.certificateExpiryPlaceholder")}/>
                    <div className="certificate-expiry-label">{S.getLocaleText("skillDetailedView.creation.days")}</div>
                </div>
            </div>
        );
    },

    handleCertificateExpiryInputChange : function (e, value) {
        if(/^\d*$/.test(value)) // Regex validation for int value only
        {
            value = value === '' ? '0' : String(Number(value));
            let expiryDay = parseInt(value);
            if(expiryDay > -1 && expiryDay <= 9999) // Value range validation
            {
                this.setState({ certificateExpiry: value });
                this.setCertificateExpiry(expiryDay);
            }
        }
    },

    setCertificatePreference: function (isChecked) {
        this.state.moduleData.setIsCertificateAvailable(!isChecked);
        if (isChecked) {
            this.state.moduleData.setSelectedCertificate(0);
        }
        this.setState({});
    },

    hideAdvancedSetting: function () {
        const { moduleData } = this.state;
        const moduleMeta = moduleData.metaInformation
            ? JSON.parse(moduleData.metaInformation)
            : {};
        const qrValiditySetting = moduleMeta?.qrValiditySetting || {};
        moduleData.setQRValiditySetting(qrValiditySetting);
        this.setState({
            showAdvancedSetting: false,
        });
    },

    renderAdvanceSetting: function () {
        if (!this.state.showAdvancedSetting) {
            return null;
        }
        const { SESSION_START } = QRCodeSessionValidityType;
        const { moduleData } = this.state;
        const { qrValiditySetting: setting } = moduleData;
        const qrValiditySetting = {
            enabled: !!setting?.enabled,
            minutesBefore: setting?.minutesBefore || 0,
            minutesAfter: setting?.minutesAfter || 0,
            timingOption: setting?.timingOption || SESSION_START,
        }

        let isInvalidQRSetting = false;
        if(qrValiditySetting?.enabled) {
            isInvalidQRSetting = [qrValiditySetting.minutesBefore, qrValiditySetting.minutesAfter]
                .some(min => min < MIN_DURA_MINUTES || min > MAX_DURA_MINUTES);
        }

        return (
        <div className={"setting-overlay"}>
            <div className="col-xs-10 advance-setting-alert user-alert classroom">
                <div className={"popup-heading"}>
                    <div className={"heading-text"}>
                        {S.getLocaleText("skillDetailedView.creation.moduleSettings.advancedSettingsLabel")}
                    </div>
                    <div className={"heading-close-btn"}>
                        <AppButton
                            buttonCls={"close-icon secondary-button"}
                            buttonLabel={"+"}
                            clickHandler={this.hideAdvancedSetting}/>
                    </div>
                </div>
                <div className={"setting-container"}>
                    <Scrollbars>
                        {this.renderQRSettings(qrValiditySetting, isInvalidQRSetting)}
                        {this.renderPreRequisiteModuleSelector()}
                    </Scrollbars>
                </div>
                <div className={"button-container"}>
                    <AppButton
                        buttonCls={"close-icon secondary-button"}
                        buttonLabel={"common.cancelButton"}
                        clickHandler={this.hideAdvancedSetting}/>
                    <AppButton
                        buttonCls={"close-icon"}
                        buttonLabel={"common.saveButton"}
                        disabled={isInvalidQRSetting}
                        clickHandler={this.saveModulePublishingSettings}/>
                </div>
            </div>
        </div>
        );
    },

    saveModulePublishingSettings: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("moduleDetailedView.modulepublish.savingSettingsInProgress")
        });

        const selectedPreRequisiteModuleIds = this.state.selectedPreReqModuleIds?.map(({value}) => value) || [];
        const me = this;
        let moduleToUpdate = this.state.moduleData;
        moduleToUpdate.prerequisiteModuleIds = selectedPreRequisiteModuleIds;
        const moduleMeta = moduleToUpdate.metaInformation
            ? JSON.parse(moduleToUpdate.metaInformation)
            : {};
        moduleMeta.qrValiditySetting = moduleToUpdate.qrValiditySetting;
        moduleToUpdate.metaInformation = JSON.stringify(moduleMeta);
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateClassroomSetting"),
            parameterString: JSON.stringify(moduleToUpdate),
            callback: function (data) {
                const filteredPreRequisites = (me.state.selectedPreReqModuleIds || [])
                    .filter((module) => selectedPreRequisiteModuleIds.contains(module.value));
                moduleToUpdate.setPrerequisiteModules((filteredPreRequisites || [])
                    .map((module) => ({ moduleId: module.value, name: module.label })));
                me.setState({
                    showAdvancedSetting: false,
                    moduleData: moduleToUpdate
                }, () => {
                    Skilltron.app.AppHelper.hideLoadingMask();
                });
            }
        }).submitRequest();
    },

    renderModuleBuzzConfiguraion: function () {
        const { moduleData } = this.state;
        const { user } = this.props;
        if (this.checkCurrentIsModuleAuthor() || !user.isBuzzEnabled()) {
            return "";
        }
        return <div className={"settings-group launch-setting"}>
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.socialLearningLabel")}
            </div>
            <div className="settings-rows">
                <SkilltronUI.util.Checkbox
                    checkBoxLabel={S.getLocaleText("moduleDetailedView.modulepublishing.allowBuzzLabel")}
                    onCheckboxChange={this.updateModuleBuzzConfiguration}
                    checked={moduleData.isBuzzEnabled}
                    cls={"setting-row lock-settings"}/>
            </div>
        </div>;
    },

    updateModuleBuzzConfiguration: function (isChecked) {
        var moduleData = this.state.moduleData;
        moduleData.setModuleBuzzConfiguration(!isChecked);
        this.setState({
            moduleData: moduleData
        });
    },

    renderQRSettings(qrValiditySetting, isQRValidityInValid) {
        const { moduleData } = this.state;
        const { minutesBefore, minutesAfter } = qrValiditySetting;
        const { SESSION_START, SESSION_END, SESSION_BOTH } = QRCodeSessionValidityType;
        let beforeLabelKey = 'minuteBeforeStart', afterLabelKey = 'minuteAfterStart';
        switch(qrValiditySetting.timingOption) {
            case SESSION_END:
                beforeLabelKey = 'minuteBeforeEnd';
                afterLabelKey = 'minuteAfterEnd';
                break;
            case SESSION_BOTH:
                beforeLabelKey = 'minuteBeforeStart';
                afterLabelKey = 'minuteAfterEnd';
                break;
            case SESSION_START:
            default:
                break;
        }

        const enableQRValidity = () => {
            const newSetting = {
                minutesBefore: 0,
                minutesAfter: 0,
                enabled: !qrValiditySetting.enabled,
                timingOption: qrValiditySetting.enabled
                    ? undefined
                    : SESSION_START,
            };
            moduleData.setQRValiditySetting(newSetting);
            this.onStateUpdate();
        }
        const updateQRValidityTime = (key, value) => {
            const newSetting = {
                ...qrValiditySetting,
                [key]: value,
            };
            moduleData.setQRValiditySetting(newSetting);
            this.onStateUpdate();
        }
        const updateQRSetting = (key, value) => {
            const newSetting = {
                ...qrValiditySetting,
                timingOption: value,
                minutesBefore: 0,
                minutesAfter: 0,
            };
            moduleData.setQRValiditySetting(newSetting);
            this.onStateUpdate();
        }
        return (
        <div className="settings-group qr-validity">
            <div className="settings-heading">
                {S.getLocaleText("skillDetailedView.creation.moduleSettings.QRValidity.enableQR")}
                <DisprzCheckbox
                    uniqueId={1739299575100}
                    ctrCls={"qr-checkbox"}
                    isChecked={!!qrValiditySetting.enabled}
                    onChange={enableQRValidity}
                />
            </div>
            <div className={`qr-validity-inner ${qrValiditySetting.enabled ? 'visible' : ''}`}>
                <div>
                    <span className="option-label">
                        {S.getLocaleText("skillDetailedView.creation.moduleSettings.QRValidity.QRValidityLabel")}
                    </span>
                </div>
                <div>
                <div className="qr-validity-options">
                    <DisprzRadioButton
                        uniqueId={1739299575101}
                        groups={QRCodeSessionValidityOptions}
                        onChange={(_, option)=> updateQRSetting('timingOption', option.id)}
                        selectedGroupId={qrValiditySetting.timingOption}
                        ctrCls={"options"}
                        orientation={"horizontal"}
                    />
                </div>
                <div className="qr-validity-value">
                    <span>
                        {S.getLocaleText(`skillDetailedView.creation.moduleSettings.QRValidity.${beforeLabelKey}`)}
                    </span>
                    <DisprzCounter
                        uniqueId={1739299575102}
                        key={`${qrValiditySetting.timingOption}-1`}
                        min={MIN_DURA_MINUTES}
                        max={MAX_DURA_MINUTES}
                        value={minutesBefore}
                        onIncrease={(value) => updateQRValidityTime('minutesBefore', value)}
                        onDecrease={(value) => updateQRValidityTime('minutesBefore', value)}
                        onInvalidInput={() => updateQRValidityTime('minutesBefore', 0)}
                        onChange={(e, value) => updateQRValidityTime('minutesBefore', value)}
                    />
                    <span>
                        {S.getLocaleText(`skillDetailedView.creation.moduleSettings.QRValidity.${afterLabelKey}`)}
                    </span>
                    <DisprzCounter
                        uniqueId={1739299575103}
                        key={`${qrValiditySetting.timingOption}-2`}
                        min={MIN_DURA_MINUTES}
                        max={MAX_DURA_MINUTES}
                        value={minutesAfter}
                        onIncrease={(value) => updateQRValidityTime('minutesAfter', value)}
                        onDecrease={(value) => updateQRValidityTime('minutesAfter', value)}
                        onInvalidInput={() => updateQRValidityTime('minutesAfter', 0)}
                        onChange={(e, value) => updateQRValidityTime('minutesAfter', value)}
                    />
                </div>

                {isQRValidityInValid && (
                <span className="error">
                    {S.getLocaleText("skillDetailedView.creation.moduleSettings.QRValidity.minuteOutRangeError")
                        .format(MIN_DURA_MINUTES, MAX_DURA_MINUTES)}
                </span>)}
                </div>
            </div>
        </div>);
    },

    renderPreRequisiteModuleSelector: function () {
        return <div className={"settings-group prerequisite-setting"}>
                    <div className={"settings-heading"}>
                        {S.getLocaleText("skillDetailedView.creation.prerequisiteHeading")}
                        <AppButton
                            buttonCls={"close-button secondary-button"}
                            buttonLabel={"skillDetailedView.creation.moduleSettings.selectModules"}
                            clickHandler={this.showSelectPreRequisitesModules}/>
                    </div>
                    {this.state.selectedPreReqModuleIds.length>0 &&
                        <div className="selected-prerequisite-modules setting-row">
                            {this.getModules()}
                        </div>
                    }
            </div>;
    },

    getModules:function(){
        var selectedModules=this.state.selectedPreReqModuleIds,me=this,toRender="";
        toRender=selectedModules.map(function(module){
            return(
                <div className="module-item" key={module.value}>
                    <b>{module.label}</b>
                    <span onClick={me.clearSelectedModule.bind(null,module.value)}>x</span>
                </div>
            );
        });
        return toRender;
    },

    clearSelectedModule:function(moduleId){
        var selectedModules=this.state.selectedPreReqModuleIds.filter(function(module){
            return module.value!==moduleId;
        });
        var selectedModuleIds=this.state.selectedModuleIds.filter(function(module){
            return module!==moduleId;
        });
        this.setState({
            selectedPreReqModuleIds:selectedModules,
            selectedModuleIds:selectedModuleIds,
            confirmedPreReqModules:selectedModules,
            confirmedPreReqModuleIds:selectedModuleIds
        });
    },

    showSelectPreRequisitesModules: function () {
        this.setState({
            showAdvancedSetting: false,
            showSelectPreRequisiteModules: true
        });
    },

    renderSelectPreRequisiteModules: function () {
        if(!this.state.showSelectPreRequisiteModules) {
            return null;
        }
        const proceedBtnLabel = S.getLocaleText("common.proceed");
        return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay select-prereq-overlay">
            <div className={"import-activities-container module-search-results-view"}>
                <div className="clear-search" onClick={this.hideModuleSelection}>
                    <AppIcon iconCls="corp-close-icon" ctrCls="close-icon" isNewIcon={true} />
                </div>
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
                                allowedLearningTypes={['module']}
                                isJourneyPage={true}
                                selectModulesForStandardJourney={true}
                                selectedLearningItems={this.state.selectedPreReqModuleIds?.map((module) => ({ id: module.value }))}
                                moduleIdsToExclude={[this.props.moduleId]}
                                excludeRetiredModules={true}
                            />
                        </div>
                    </div>
                    ) : (
                    <SkilltronUI.view.JourneyModuleListingView
                        user={this.props.user}
                        ctrCls="col-md-12 col-lg-12"
                        userContext={this.props.userContext}
                        toAllowModuleSelection={true}
                        onModuleSelection={this.onModuleSelection}
                        addedModuleIdCollection={this.state.selectedModuleIds}
                        includeFiltersInResponse={false}
                        currentModuleId={this.props.moduleId}
                    />)}
                </div>
                <div className={"button-container"}>
                    <AppButton
                        buttonCls={"close-icon secondary-button"}
                        buttonLabel={"common.cancelButton"}
                        clickHandler={this.hideModuleSelection}/>
                    <AppButton
                        buttonLabel={proceedBtnLabel}
                        disabled={this.state.selectedModuleIds.length===0}
                        buttonCls="add-activity-btn"
                        clickHandler={this.getSelectedModules}/>
                </div>
            </div>
        </SkilltronUI.util.LocalizedOverlay>;
    },

    onModuleSelection: function (moduleData) {
        var stateItem='selectedPreReqModuleIds';
        var currentValues = [];
        Object.assign(currentValues, this.state[stateItem]);
        if(!this.state.selectedModuleIds.includes(moduleData.moduleId)){
            currentValues.push({
                value:moduleData.moduleId,
                label:moduleData.name
            });
        }
        else {
            var itemToRemove = this.removeSelectedModule(moduleData);
            currentValues.splice(itemToRemove, 1);
        }
        this.setState({
            selectedPreReqModuleIds:currentValues
        },function(){
            this.getModulesIds();
        });

    },

    removeSelectedModule:function(moduleData){
        var index=this.state.selectedModuleIds.findIndex(function(moduleId){
            return moduleId === moduleData.moduleId;
        });
        return index;
    },

    getModulesIds:function(){
        var selectedModuleIds=[];
        this.state.selectedPreReqModuleIds.forEach(function(moduleData){
            selectedModuleIds.push(moduleData.value);
        });
        this.setState({
            selectedModuleIds:selectedModuleIds
        });
    },

    hideModuleSelection: function () {
        this.setState({
            selectedPreReqModuleIds: this.state.confirmedPreReqModules,
            selectedModuleIds: this.state.confirmedPreReqModuleIds,
            showSelectPreRequisiteModules: false,
            showAdvancedSetting: true,
            inputSearchtext: ''
        });
    },

    getSelectedModules:function(){
        this.setState({
            showSelectPreRequisiteModules:false,
            showAdvancedSetting:true,
            confirmedPreReqModules:this.state.selectedPreReqModuleIds,
            confirmedPreReqModuleIds:this.state.selectedModuleIds,
            inputSearchtext: ''
        });
    },

    getPreRequisiteModules: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.liveModuleItem.fetchingLabel")});
        // Ajax call to get the potential list of pre-req modules for the user to select
        var getPreRequisiteModulesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getPotentialPreRequisiteModules?moduleId={0}"
                .format(this.state.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var allowedModulesData = JSON.parse(data), allowedModuleOptions = [];
                allowedModulesData.forEach(function (moduleData) {
                    var moduleEntity = new Skilltron.model.skill.SkillModule(moduleData);
                    allowedModuleOptions.push({
                        value: moduleEntity.moduleId,
                        moduleName: moduleEntity.name,
                        label: moduleEntity.name
                    });
                });
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    allowedModuleOptions: allowedModuleOptions,
                    showAdvancedSetting: true
                });
            }
        });
        getPreRequisiteModulesOperation.submitRequest();
    },

    renderCertificateThumbnails: function () {
        var availableCertificates = "";
        if (this.state.availableCertificates.length > 0 && this.state.moduleData.isCertificateAvailable) {
            var availableTemplates = this.state.availableCertificates.map(function (designData) {
                var loadingMask = (this.state.isUpdatingCertificate && (this.state.moduleData.selectedCertificateDesign === designData.templateId)) ?
                    <div className={"loading-mask"}>
                        <div className={"loading-text"}>
                            {S.getLocaleText("skillDetailedView.creation.updatingCertificatesLabel")}
                        </div>
                    </div> : "";
                return (
                    <div key={designData.templateId}
                         className={"template-element-ctr {0}".format(this.state.moduleData.selectedCertificateDesign === designData.templateId ? "configured" : "")}
                         onClick={() => this.setSelectedCertificate(designData)}>
                        <div title={S.getLocaleText("skillDetailedView.creation.configuredLabel")}
                             className={"configured-icon-ctr {0}".format(this.state.moduleData.selectedCertificateDesign === designData.templateId ? "configured" : "")}>
                            <AppIcon iconCls={"icon-correct"}/>
                        </div>
                        <img src={designData.thumbnailImageUrl}/>
                        <div>{designData?.name || ""}</div>
                        {designData?.designConfiguration?.isCertificateExpiryEnabled && <div className="certificate-expiry-available-text">{S.getLocaleText("skillDetailedView.creation.certificateExpiryAvailableText")}</div>}
                        {loadingMask}
                    </div>
                )
            }, this);
            availableCertificates = <div className={"certificate-thumbnail-options"}>
                <Scrollbars className={"template-listing-ctr card"} autoHide={true}>
                    {availableTemplates}
                </Scrollbars>
            </div>
        }
        return availableCertificates;
    },

    setSelectedCertificate: function (selectedCertificate) {
        this.state.moduleData.setSelectedCertificate(selectedCertificate.templateId);
        this.state.moduleData.setCertificateExpiry(0);
        this.setState({
            certificateExpiry: 0,
            isUpdatingCertificate: false
        })        
    },

    setCertificateExpiry: function (certificateExpiryValue) {
        this.state.moduleData.setCertificateExpiry(certificateExpiryValue);
        this.setState({
            isUpdatingCertificate: false
        });
    },

    canEdit: function () {
        return this.state.moduleData.canUserEditThisModule(this.props.user.userId) && this.props.user.canAddClassroomModules();
    },

    renderPrivateSettings: function () {
        const { moduleData } = this.state;
        let moduleToUpdate = Object.assign({}, moduleData);
        if (moduleData.isNew() || !this.checkCurrentIsModuleAuthor() || !this.canEdit()) {
            return "";
        }

        let moduleMeta = (moduleToUpdate.metaInformation) ? JSON.parse(moduleToUpdate.metaInformation) : {};
        moduleMeta.isCertificateAvailable = moduleData.isCertificateAvailable;
        moduleMeta.selectedCertificateDesign = moduleData.selectedCertificateDesign;
        moduleMeta.isPrivate = !moduleData.isPrivate;
        moduleMeta.surveyId = moduleData.surveyId;
        moduleMeta.qrValiditySetting = moduleData.qrValiditySetting;
        moduleToUpdate.metaInformation = JSON.stringify(moduleMeta);

        const saveDownloadableOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateModuleMeta"),
            parameterString: JSON.stringify(moduleToUpdate)
        });

        let affectedSettingCount = 0;
        if (moduleData.preRequisiteModules.length > 0) {
            affectedSettingCount += 1;
        }
        if (moduleData.qrValiditySetting?.enabled) {
            affectedSettingCount += 1;
        }

        return <div className="settings-group selfenrollment-settings settings-group private-settings-selector">
            <div className={"settings-heading"}>
                {S.getLocaleText("skillDetailedView.creation.editPermissionLabel")}
                <div className={"advanced-setting-label"}>
                    <AppButton
                        buttonCls={"advanced-setting-button"}
                        buttonLabel={S.getLocaleText("skillDetailedView.creation.moduleSettings.advancedSettingsLabel")}
                        clickHandler={this.getPreRequisiteModules}
                    >
                        {affectedSettingCount > 0 && (
                            <div className={"change-count-span"}>
                                {affectedSettingCount}
                            </div>
                        )}
                    </AppButton>
                </div>
            </div>
            <div className={"settings-rows"}>
                <SkilltronUI.view.activity.OptionManipulator
                    key={new Date().valueOf() + moduleData.isPrivate}
                    ctrCls="settings-rows hidden-xs noleft-padding certificate-manipulator"
                    isOptionAllowed={moduleData.isPrivate}
                    optionText={S.getLocaleText("skillDetailedView.creation.privateSettingLabel")}
                    callBack={this.updatePrivateSettings}
                    saveOperation={saveDownloadableOperation}/>
            </div>
        </div>;
    },

    showCertificatePreview: function () {
        this.setState({
            showCertificatePreview: true,
            fetchingCertificate: true
        }, function () {
            this.getCertificatePreview();
        });
    },

    hideCertificatePreview: function () {
        this.setState({
            showCertificatePreview: false
        });
    },

    getCertificatePreview: function () {
        var me = this;
        var gradeObject = {
            courseId: this.state.moduleData.moduleId,
        };
        var selectedDesign =  this.state.moduleData.selectedCertificateDesign
        var getMyCertificateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/generateCertificateForPreview?certificateType={0}&selectedCertificateDesign={1}".format(Skilltron.model.UserCertificate.CertificateTypes.INTERNAL,selectedDesign)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(gradeObject),
            suppressEvents: true,
            callback: function (data) {
                if (JSON.parse(data) !== null) {
                    var filePaths = JSON.parse(data);
                    me.setState({
                        certificateUrl: filePaths.pdfPath,
                        imagePath: filePaths.imagePath,
                        fetchingCertificate: false
                    });
                } else {
                    me.setState({
                        certificateUrl: null,
                        fetchingCertificate: false
                    });
                }
            }
        });
        getMyCertificateOperation.submitRequest({
            errorHandler: function (errorCode,errorText,errorMessage) {
                getCertificateError(errorMessage);
                me.hideCertificatePreview();
            }
        });
    },

    renderCertificatePreview: function () {
        var toReturn = "";
        if (this.state.showCertificatePreview) {
            if (this.state.fetchingCertificate) {
                toReturn = <div className={"setting-overlay"}>
                    <div
                        className="col-xs-11 advance-setting-alert user-selection-alert publish-alert">
                        <div className="rendering-rows-ctr">
                            <div className="animated-spinner-2"/>
                            <div>{S.getLocaleText("skillDetailedView.creation.preparingCertificateLabel")}</div>
                        </div>
                    </div>
                </div>
            } else if(this.state.isSandboxEnabled) {
                toReturn = (<div className={"setting-overlay"}>
                    <div
                        className="col-xs-11 advance-setting-alert survey-preview-alert publish-alert certificate-alert user-selection-alert">
                        <div className={"popup-heading"}>
                            <div className={"heading-close-btn"}>
                                <AppButton
                                    buttonCls={"close-icon secondary-button"}
                                    buttonLabel={"+"}
                                    clickHandler={this.hideCertificatePreview}/>
                            </div>
                        </div>
                        <div className="rendering-rows-ctr">
                            <div>
                                {S.getLocaleText("common.certificatePreviewUnavailableMessage")}
                            </div>
                            <AppButton
                                buttonCls={"secondary-button open-pdf-btn"}
                                buttonLabel={S.getLocaleText("common.openPdf")}
                                clickHandler={() => openPdfInNewTab(this.state.certificateUrl)}/>
                        </div>
                    </div>
                </div>);
            }
            else if (this.state.certificateUrl) {
                var iframeAttributes = {};
                iframeAttributes.src = this.state.certificateUrl;
                toReturn = <div className={"setting-overlay"}>
                    <div
                        className="col-xs-11 advance-setting-alert survey-preview-alert publish-alert certificate-alert user-selection-alert">
                        <div className={"popup-heading"}>
                            <div className={"heading-close-btn"}>
                                <AppButton
                                    buttonCls={"close-icon secondary-button"}
                                    buttonLabel={"+"}
                                    clickHandler={this.hideCertificatePreview}/>
                            </div>
                        </div>
                        <iframe
                            {...iframeAttributes}
                            id="surveypreview"
                            className="survey-prview-iframe"/>
                    </div>
                </div>
            }
            else {
                toReturn = <div className={"setting-overlay"}>
                    <div
                        className="col-xs-11 advance-setting-alert survey-preview-alert publish-alert certificate-alert user-selection-alert">
                        <div className={"popup-heading"}>
                            <div className={"heading-close-btn"}>
                                <AppButton
                                    buttonCls={"close-icon secondary-button"}
                                    buttonLabel={"+"}
                                    clickHandler={this.hideCertificatePreview}/>
                            </div>
                        </div>
                        <div className="rendering-rows-ctr">
                            <div>
                                {S.getLocaleText("skillDetailedView.creation.certificatePreviewNotAvailable")}
                            </div>
                        </div>
                    </div>
                </div>
            }
        }
        return toReturn;
    },

    updateCertificateState: function (state) {
        var module = this.state.moduleData;
        module.isCertificateAvailable = state;
        this.setState({
            moduleData: module
        });
    },

    updatePrivateSettings: function (state) {
        var module = this.state.moduleData;
        module.isPrivate = state;
        this.setState({
            moduleData: module
        });
    },

    onSettingsChange: function (newSettings) {
        var moduleData = this.state.moduleData;
        moduleData.discoverabilityData = newSettings;
        this.setState({
            moduleData: moduleData
        });
    },

    renderProfileDocument: function () {
        return <SkilltronUI.util.UserProfileDocumentViewer
            closeHandler={this.closeUserProfile}
            ctrCls={"col-xs-12 col-md-10 col-sm-12 col-lg-8 col-lg-offset-2 col-md-offset-1 class-room-view user-profile-doc-container"}
            documentLink={this.state.profileDocumentLink}/>;
    },

    openUrl: function () {
        if (this.state.moduleData.iltUrl !== "") {
            Skilltron.app.AppHelper.openLinkInBrowser(this.state.moduleData.iltUrl);
        }
    },

    showUserProfile: function (user) {
        if (user.profileDocumentLink) {
            var isFileUrl = Skilltron.app.SimpleFileHelper.isFileUrl(user.profileUrl);
            if (!isFileUrl) {
                window.open(user.profileUrl);
            } else {
                this.setState({
                    profileDocumentLink: user.profileDocumentLink,
                    showInstructorProfile: true
                });
            }
        } else if (this.state.profileDocumentLink) {
            this.setState({
                profileDocumentLink: "",
                showInstructorProfile: false
            });
        }
    },

    showParticipantProfile: function (user) {
        if (user.profileDocumentLink) {
            this.setState({
                profileDocumentLink: user.profileDocumentLink,
                showParticipantProfile: true
            });
        } else if (this.state.profileDocumentLink) {
            this.setState({
                profileDocumentLink: "",
                showParticipantProfile: false
            });
        }
    },

    closeUserProfile: function () {
        this.setState({
            profileDocumentLink: "",
            showInstructorProfile: false,
            showParticipantProfile: false
        });
    },

    hideSessionCreation: function () {
        this.setState({
            showSessionCreation: false,
            classRoomSession: new Skilltron.model.skill.ClassRoomSession({isNew: true})
        });
    },

    getCategoryCount: function (category) {
        var usersUnderCategory = this.state.allSkillRoles.find(function (role) {
            return role.roleName === category;
        }, this);

        return usersUnderCategory.userCount;
    },

    handleScrollOnMobileUI: function (e) { // For achieving a fixed height on top part of UI upon scrolling
        /*if (e.target.scrollTop >= 150 && this.state.scrollFixTopCss != 'fixed-top') {
         this.setState({
         scrollFixTopCss: 'fixed-top'
         });
         } else if (e.target.scrollTop < 150 && this.state.scrollFixTopCss != '') {
         this.setState({
         scrollFixTopCss: ''
         });
         } */
        var height = 200;
        if (e.target.scrollTop > 200 && this.state.fixedTopBarOpacity != 1) {
            this.setState({
                fixedTopBarOpacity: 1
            });
        } else {
            var opacity = (e.target.scrollTop / height);
            this.setState({
                fixedTopBarOpacity: opacity
            });

        }
    },

    goUpToSkillDetailedView: function () {
        if (this.state.viewState === ViewState.SURVEY_DETAIL || this.state.viewState === ViewState.LISTEN) {
            this.setState({
                viewState: ViewState.MODULE_CREATION
            });
        } else if (this.state.viewState === ViewState.MODULE_ENGAGEMENT && this.state.hideTabs) {
            this.backToActivityListing();
        }
        else {
            // If learner is currently looking at an activity, then record progress before going back
            if (Skilltron.model.User.isLearner(this.props.userContext)) {
                this.stopTracking(S.getLocaleText("common.takingYouBack"), function () {
                    this.backToModulesListing();
                });
            } else {
                this.backToModulesListing();
            }
        }
    },

    goToModuleListingView: function () {
        this.clearCacheOnSkillAndModuleListScreen();
        Skilltron.app.AppHelper.removeModuleTabView();
        Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.props.skillId));
    },

    backFromContentFlowView: function (navBackButton) {
        this.setState({
            showModuleDefinition: true
        }, function () {
            navBackButton.goBack();
        })
    },

    backToModulesListing: function () {
        if(this.state.viewState == ViewState.BUZZ)
        {
            Skilltron.app.AppHelper.navigateToUrl("/t/trainerskilldetailsview/{0}/modules".format(this.props.skillId));
        }
        if (this.state.fromTypeSelector) {
            this.backFromContentFlowView(this.refs.navBackButton);
        }
        else {
            Skilltron.app.AppHelper.removeModuleTabView();
            this.refs.navBackButton.goBack(null, null, this.state.toEnforceNavigate);
        }
    },

    updateModuleData: function (moduleData) {
        this.setState({
            moduleData: moduleData
        });
    },

    onModuleNameChange: function (e) {
        var moduleData = this.state.moduleData;
        moduleData.name = e.currentTarget.value;
        this.updateModuleData(moduleData);
    },

    onModuleDescriptionChange: function (value) {
        var moduleData = this.state.moduleData;
        moduleData.description = value;
        this.updateModuleData(moduleData);
    },

    onIltUrlChange: function (e) {
        var moduleData = this.state.moduleData;
        moduleData.iltUrl = e.currentTarget.value;
        this.updateModuleData(moduleData);
    },

    onIltIdChange: function (e) {
        var moduleData = this.state.moduleData;
        moduleData.iltId = e.currentTarget.value;
        this.updateModuleData(moduleData);
    },

    updateSessionsList: function (sessions) {
        this.setState({
            classroomSessions: sessions
        });
    },

    isClassRoomFormValid: function () {
        var isDiscoverabilitySettingsValid = true;
        if (this.refs.discoverabilitysettings) {
            var discoverabilityComponent = this.refs.discoverabilitysettings;
            isDiscoverabilitySettingsValid = discoverabilityComponent.isValid();
        }
        return (this.state.moduleData.name.trim() !== "" && this.state.moduleData.description.trim() !== "" && isDiscoverabilitySettingsValid);
    },

    isSaveNeeded: function () {
        return (JSON.stringify(this.state.moduleData) !== JSON.stringify(this.state.moduleMirror))
            || (this.props.user.getApprovalWorkflowConfig()?.isEnabled
                && (this.state.moduleData.approvalWorkflowId != this.state.selectedWorkflowId));
    },

    changeTab: function (tabIndex, viewState) {
        if (this.state.viewState === ViewState.MODULE_CREATION) {
            if (this.isSaveNeeded() && this.isClassRoomFormValid() && this.canEdit()) {
                this.isModulePriceChanged(null, viewState);
            } else {
                this.changeTabState(viewState);
            }
        } else if (this.state.viewState === ViewState.INVITEES_MANAGER) {
            this.changeTabState(viewState);
        } else if (this.state.viewState === ViewState.LISTEN) {
            var surveyView = this.refs.modulesurveyview;
            var defaultTemplateId = (this.props.user.getDefaultSurveyTemplateId()) ? this.props.user.getDefaultSurveyTemplateId() : "";
            if (surveyView && this.canEdit() && defaultTemplateId === "") {
                if (surveyView.isSurveyFormValid() && surveyView.isSaveNeeded()) {
                    surveyView.createSurvey();
                    this.changeTabState(viewState);
                } else {
                    this.changeTabState(viewState);
                }
            } else {
                this.changeTabState(viewState);
            }
        } else {
            this.changeTabState(viewState);
        }
    },

    changeTabState: function (viewState) {
        this.setState({
            viewState: viewState
        }, function () {
            var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(this.props.metaData);
            Skilltron.app.AppHelper.navigateToUrl("/classroom/create/{0}/{1}/4/{2}".format(this.props.skillId, this.props.moduleId, meta));
            if (viewState === ViewState.BUZZ) {
                Skilltron.app.AppHelper.storeModuleTabView(this.state.viewState);
            }
        });
    },

    handleCreate: function (e, action) {
        var metaInformation = this.state.moduleData.getMetaInformationObject();
        var moduleData = this.state.moduleData;

        moduleData.name = this.state.moduleData.name;
        moduleData.description = this.state.moduleData.description;
        moduleData.metaInformation = JSON.stringify(metaInformation);
        var loadingText = S.getLocaleText("skillDetailedView.creation.creationInProgress");
        if (!moduleData.isNew()) {
            loadingText = S.getLocaleText("skillDetailedView.creation.savingInProgress");
        }
        Skilltron.app.AppHelper.showLoadingMask({text: loadingText});

        var moduleToCreate = Utils.extendIf({
            skillId: this.props.skillId,
            topicId: null, // TODO: Can be non-Null
            topicName: "Classroom Module"
        }, moduleData);

        this.state.classroomSessions.forEach(function (classroomsession) {
            if (classroomsession.isNew) {
                classroomsession.moduleSessionRecordId = 0;
            }
        });
        moduleToCreate.classRoomSessions = [].concat(this.state.classroomSessions);
        var me = this;
        var createModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(moduleData.getCreateMethodName()),
            parameterString: JSON.stringify(moduleToCreate),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data); // This will return an array with module ID and classroom session IDs. ModuleID will be in the first position.
                var moduleId = result[0];
                if(me.props.user.getApprovalWorkflowConfig()?.isEnabled && moduleData.approvalWorkflowId != me.state.selectedWorkflowId){
                    me.saveApprovalWorkflowForEntity()
                }
                moduleData.consumeCreateMethodResult(moduleId);
                var moduleMirror = Object.assign({}, moduleData);
                moduleMirror.discoverabilityData = Object.assign({}, moduleMirror.discoverabilityData);
                me.setState({
                    moduleData: moduleData,
                    moduleMirror: moduleMirror,
                    classroomSessions: moduleToCreate.classRoomSessions
                }, function () {
                    var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(me.props.metaData);
                    if (action) {
                        me.setState({
                            viewState: action
                        }, function () {
                            Skilltron.app.AppHelper.navigateToUrl("/classroom/create/{0}/{1}/4/{2}".format(me.props.skillId, moduleId, meta));
                        });
                    } else {
                        Skilltron.app.AppHelper.navigateToUrl("/classroom/create/{0}/{1}/4/{2}".format(me.props.skillId, moduleId, meta));
                    }
                });
            }
        });
        createModuleOperation.submitRequest();
    },

    saveBatches: function () {
        var batchDetail = this.refs.modulebatchview;
        if (batchDetail && this.canEdit()) {
            if (batchDetail.isSaveNeeded()) {
                batchDetail.getUpdatedNominationParticipantsAndSave();
            }
        }
    },

    onModuleStateUpdate: function (state) {
        var moduleData = this.state.moduleData;
        var metaInformation = moduleData.getMetaInformationObject();
        moduleData.state = state;
        moduleData.metaInformation = JSON.stringify(metaInformation);
        this.setState({
            updateKey: new Date().valueOf(),
            moduleData: moduleData
        });
    },

    addSession: function () {
        var sessions = this.state.classroomSessions;
        var session = this.state.classRoomSession;
        session.sessionStartDate = session.sessionStartDate.format("YYYY-MM-DDTHH:mm:ss");
        session.sessionEndDate = session.sessionEndDate.format("YYYY-MM-DDTHH:mm:ss");
        if (!session.isNew) {
            var indexOfSessionToUpdate = sessions.findIndex(function (sessionRecord) {
                return sessionRecord.moduleSessionRecordId === session.moduleSessionRecordId
            }, this);
            sessions[indexOfSessionToUpdate] = session;
        } else {
            sessions.push(session);
        }
        this.resetSessionForm();
        this.setState({
            classroomSessions: sessions,
            showSessionCreation: false
        });
    },

    editSession: function (sessionToEdit) {
        this.setState({
            classRoomSession: sessionToEdit,
            showSessionCreation: true
        });
    },

    renderClassRoomSessionCreationForm: function () {
        var sessionAddBtnLabel = "";
        if (this.state.classRoomSession.isNew) {
            sessionAddBtnLabel = S.getLocaleText("common.add");
        } else {
            sessionAddBtnLabel = S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionUpdateButton");
        }
        var instructorSelectionLabel = S.getLocaleText("skillDetailedView.creation.selectLabel"),
            btnIconCls = "icon-add2", btnCls = "";
        if (typeof this.state.classRoomSession.sessionInstructorName !== "undefined" && this.state.classRoomSession.sessionInstructorName !== "") {
            instructorSelectionLabel = this.state.classRoomSession.sessionInstructorName;
            btnIconCls = "", btnCls = "selected";
        }
        var startDateTime = moment(this.state.classRoomSession.sessionStartDate);
        var endDateTime = moment(this.state.classRoomSession.sessionEndDate);
        var sessionStartTime = startDateTime.diff(startDateTime.clone().startOf("day"), "minutes");
        var sessionEndTime = endDateTime.diff(endDateTime.clone().startOf("day"), "minutes");
        var timeDropdownOptions = [], startOfDay = moment().startOf("day"), tempMoment = moment(startOfDay);

        for (var hour = 0; hour <= 23; hour++) {
            for (var timeslots = 1; timeslots <= 4; timeslots++) {
                tempMoment.add(15, "minutes");
                timeDropdownOptions.push({
                    value: tempMoment.diff(startOfDay, "minutes"),
                    label: tempMoment.format("HH:mm")
                });
            }
        }
        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item hidden-xs">
                    <div className="item-text text-uppercase">
                        {dropdownItem.label}
                    </div>
                </div>);
        };
        return <div className={"sessions-container"}>
            <div className="session-creation-container"
                 key={this.state.classRoomSession.moduleSessionRecordId}>
                <div className="col-lg-12 col-md-12 split-container">
                    <div className="col-xs-12 col-md-6 col-sm-6 col-lg-6 session-input">
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionNamePlaceHolder")}
                        </div>
                        <SkilltronUI.util.ExpandingTextArea
                            rows="1"
                            maxCharacter={150}
                            placeholder={S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionNamePlaceHolder")}
                            ctrCls="input-item"
                            ref="sessionNameRef"
                            onChange={this.onSessionNameChange}
                            value={this.state.classRoomSession.sessionName}/>
                    </div>
                    <div className="col-xs-12 col-md-6 col-sm-6 col-lg-6 session-input instructor">
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionInstructor")}
                        </div>
                        <AppButton
                            buttonLabel={instructorSelectionLabel}
                            buttonCls={"input-item instructor-btn " + btnCls}
                            buttonIconCls={""}
                            clickHandler={this.openUserSelection}/>
                    </div>
                </div>
                <div className="col-lg-12 col-md-12 split-container">
                    <div className="col-xs-6 session-input">
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.sessionStartDateTimeLabel")}
                        </div>
                        <SkilltronUI.util.DateTimePicker
                            ctrCls="col-xs-7"
                            includeTimeSelection={false}
                            onDateChange={this.onStartDateChange}
                            placeholder={S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionStartPlaceHolder")}
                            value={this.state.classRoomSession.sessionStartDate}
                            autoClose={true}
                            initialValue={this.state.classRoomSession.sessionStartDate}/>
                        <SelectControl
                            onChange={this.onStartTimeChange}
                            optionRenderer={optionRenderer}
                            clearable={false}
                            searchable={true}
                            matchPos={"start"}
                            disabled={!this.isValidStartDate()}
                            value={sessionStartTime}
                            className="lesson-planning-options-dropdown col-xs-5"
                            options={timeDropdownOptions}/>
                    </div>
                    <div className="col-xs-6 session-input">
                        <div className="input-label-item">
                            {S.getLocaleText("skillDetailedView.creation.sessionEndDateTimeLabel")}
                        </div>
                        <SkilltronUI.util.DateTimePicker
                            ctrCls={"col-xs-7"}
                            includeTimeSelection={false}
                            onDateChange={this.onEndDateChange}
                            placeholder={S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionEndPlaceHolder")}
                            value={this.state.classRoomSession.sessionEndDate}
                            autoClose={true}
                            disabled={true}
                            initialValue={this.state.classRoomSession.sessionEndDate}/>
                        <SelectControl
                            onChange={this.onEndTimeChange}
                            optionRenderer={optionRenderer}
                            clearable={false}
                            searchable={true}
                            matchPos={"start"}
                            disabled={!this.isValidStartDate()}
                            value={sessionEndTime}
                            className="lesson-planning-options-dropdown col-xs-5"
                            options={timeDropdownOptions}/>
                    </div>
                </div>
                <div className="button-container text-center">
                    <AppButton
                        buttonLabel="common.cancelButton"
                        buttonCls="secondary-button"
                        buttonIconCls="icon-close-delete"
                        clickHandler={this.hideSessionCreation}/>
                    <AppButton
                        buttonLabel={sessionAddBtnLabel}
                        buttonCls="add-session-btn"
                        buttonIconCls="icon-add2"
                        disabled={!this.isSessionFormValid()}
                        clickHandler={this.addSession}/>
                </div>
            </div>
        </div>;
    },

    isValidStartDate: function () {
        return this.state.classRoomSession.sessionStartDate !== "";
    },

    openUserSelection: function () {
        this.setState({
            showInstructorSelection: true
        });
    },

    resetSessionForm: function () {
        const { user } = this.props;
        const { SessionInstructorType } = Skilltron.model.skill.ClassRoomSession;
        const creator = {
            userId: user.userId,
            firstName: user.firstName,
            lastName: user.lastName,
            userName: user.userName,
            profilePic: user.profilePic,
        };

        var lastSession = this.state.classroomSessions[this.state.classroomSessions.length - 1];
        var classRoomSession = new Skilltron.model.skill.ClassRoomSession({
            isNew: true,
            creator,
            presenters: [{...creator, type: SessionInstructorType.PRIMARY}],
        });
        if (typeof lastSession !== "undefined") {
            var endDateTime = moment(lastSession.sessionEndDate);
            var startTime = endDateTime.diff(endDateTime.clone().startOf("day"), "minutes");
            var sessionStartDate = moment(lastSession.sessionStartDate).startOf("day")
                .minutes(startTime + 15);
            var sessionEndDate = moment(lastSession.sessionEndDate).startOf("day")
                .minutes(startTime + 75);
            classRoomSession = new Skilltron.model.skill.ClassRoomSession({
                isNew: true,
                sessionStartDate: sessionStartDate,
                sessionEndDate: sessionEndDate,
                creator,
                presenters: [{...creator, type: SessionInstructorType.PRIMARY}],
            });
        }
        this.setState({
            classRoomSession: classRoomSession
        });
    },

    isSessionFormValid: function () {
        var classRoomSession = this.state.classRoomSession;
        var startDateTime = moment(classRoomSession.sessionStartDate);
        var endDateTime = moment(classRoomSession.sessionEndDate);
        var sessionStartTime = startDateTime.diff(startDateTime.clone().startOf("day"), "minutes");
        var sessionEndTime = endDateTime.diff(endDateTime.clone().startOf("day"), "minutes");
        var durationInMinutes = sessionEndTime - sessionStartTime;
        return (classRoomSession.sessionName.trim() !== ""
            && classRoomSession.sessionInstructorName !== ""
            && classRoomSession.sessionStartDate !== ""
            && classRoomSession.sessionEndDate !== ""
            && durationInMinutes > 0);
    },

    updateSessionState: function (session) {
        this.setState({
            classRoomSession: session
        });
    },

    onSessionNameChange: function (value) {
        var currentSession = this.state.classRoomSession;
        currentSession.sessionName = value;
        this.updateSessionState(currentSession);
    },

    onEndDateChange: function (value) {
        var currentSession = this.state.classRoomSession;
        currentSession.sessionEndDate = value;
        this.updateSessionState(currentSession);
    },

    onStartDateChange: function (value) {
        var currentSession = this.state.classRoomSession;
        currentSession.sessionStartDate = value;
        currentSession.sessionEndDate = value;
        this.updateSessionState(currentSession);
    },

    onStartTimeChange: function (selectedValue) {
        var currentSession = this.state.classRoomSession;
        var startValue = selectedValue.value;
        currentSession.sessionStartDate = moment(currentSession.sessionStartDate).startOf("day")
            .minutes(startValue);
        currentSession.sessionEndDate = moment(currentSession.sessionEndDate).startOf("day")
            .minutes(startValue + 60);
        this.updateSessionState(currentSession);
    },

    onEndTimeChange: function (selectedValue) {
        var currentSession = this.state.classRoomSession;
        currentSession.sessionEndDate = moment(currentSession.sessionEndDate).startOf("day")
            .minutes(selectedValue.value);
        this.updateSessionState(currentSession);
    },

    onInstructorSelection: function (selectedPresenter) {
        var userInfo = selectedPresenter;
        var currentSession = this.state.classRoomSession;
        currentSession.sessionInstructorName = userInfo.userFullName;
        currentSession.sessionInstructorId = parseInt(userInfo.userId);
        this.setState({
            showInstructorSelection: false
        }, function () {
            this.updateSessionState(currentSession)
        });
    },

    backToCreation: function () {
        this.setState({
            showInstructorSelection: false
        });
    },

    renderInstructorSelection: function () {
        var getAvailablePresentersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getParticipantsBySkillPermissionIds"),
            parameterString: JSON.stringify({
                skillId: this.props.skillId,
                skillPermissionIds: [
                    Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_MODULES
                ]
            })
        });

        var columns = [].concat(Skilltron.model.User.getUserSearchWidgetConfig());
        columns.push({
            key: "roleName",
            name: S.getLocaleText("skillDetailedView.creation.userRoleLabel"),
            cls: "col-sm-2 col-xs-12 break-long-text heading",
            filterable: true
        });

        var widgetBtn = <AppButton
            buttonLabel="common.cancelButton"
            key={101}
            buttonCls="secondary-button"
            buttonIconCls="icon-close-delete"
            clickHandler={this.backToCreation}/>;

        return <SkilltronUI.util.SearchWidget
            key={new Date().valueOf()}
            ctrCls={"v-span-viewport-below-top-bar participant-selection-widget " + "class-room-view col-xs-12 col-md-10 col-sm-12 col-lg-8 col-lg-offset-2 col-md-offset-1"}
            title={S.getLocaleText("skillDetailedView.creation.selectInstructorLabel")}
            allowMultiSelect={false}
            includeUseButttonInMyChildren={false}
            onRowSelection={this.onInstructorSelection}
            ajaxOperation={getAvailablePresentersOperation}
            needHorizontalScroll={true}
            defaultSelectedList={[this.state.sessionInstructorId]}
            identifierColumn="userId"
            columns={columns}>
            {[widgetBtn]}
        </SkilltronUI.util.SearchWidget>;
    },

    publishModule: function (isWithSurvey) {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.publishInProgressLabel")});
        var me = this, moduleData = this.state.moduleData;
        moduleData.state = Skilltron.model.skill.SkillModule.States.PUBLISHED;
        var publishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateClassRoomState"),
            parameterString: JSON.stringify(moduleData),
            callback: function () {
                me.clearCacheOnSkillAndModuleListScreen();
                Skilltron.app.AppHelper.hideLoadingMask();
                me.onModuleStateUpdate(moduleData.state);
                if (isWithSurvey) {
                    me.getTemplateDetail();
                }
                /*else {
                                   me.goUpToSkillDetailedView();
                               }*/
            }
        });
        publishModuleOperation.submitRequest();
    },

    showPublishingOptions: function () {
        this.setState({
            showPublishConfirmation: true
        });
    },

    hidePublishingOptions: function () {
        this.setState({
            showPublishConfirmation: false
        });
    },

    renderPublishingOptions: function () {
        var toRender = "", me = this;
        if (this.state.showPublishConfirmation) {
            var extraButtons = [
                <AppButton
                    buttonIconCls="icon-close-delete"
                    key={1}
                    buttonCls="secondary-button"
                    buttonLabel={"common.cancelButton"}
                    clickHandler={this.hidePublishingOptions}/>
            ];
            toRender = <SkilltronUI.util.UserConfirmationAlert
                messageText={S.getLocaleText("skillDetailedView.creation.publishOptionMessage")}
                yesButtonText={S.getLocaleText("skillDetailedView.creation.publishwithSurvey")}
                noButtonText={S.getLocaleText("skillDetailedView.creation.publishwithOutSurvey")}
                onCancel={function () {
                    me.hidePublishingOptions();
                    me.publishModule(false)
                }}
                onSubmit={function () {
                    me.hidePublishingOptions();
                    me.publishModule(true)
                }}>
                {extraButtons}
            </SkilltronUI.util.UserConfirmationAlert>;
        }
        return toRender;
    },

    checkAndPublishModule: function () {
        var defaultTemplateId = this.props.user.getDefaultSurveyTemplateId();
        var me = this;
        if ((this.state.moduleData.surveyId === null || this.state.moduleData.surveyId === "") && defaultTemplateId) {
            this.showPublishingOptions();
        } else {
            this.publishModule(false);
        }
    },

    getTemplateDetail: function () {
        var defaultTemplateId = this.props.user.getDefaultSurveyTemplateId();
        var me = this;
        var getTemplateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTypeForm/{0}").format(defaultTemplateId),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                data = JSON.parse(JSON.parse(data));
                if (typeof data.fields === "undefined") {
                    data.fields = [new Skilltron.model.SurveyQuestion({isNew: true})];
                } else {
                    data.fields.push(new Skilltron.model.SurveyQuestion({isNew: true}));
                }
                data.isNew = true;
                data.display = data._links.display;
                var survey = new Skilltron.model.Survey(data);
                survey.fields = survey.fields.map(function (field) {
                    field = new Skilltron.model.SurveyQuestion(field);
                    if (field.type === Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE) {
                        var choicesOptions = Skilltron.model.SurveyQuestion.QuestionTypeOptions.filter(function (typeOption) {
                            return typeOption.type === Skilltron.model.SurveyQuestion.QuestionTypes.MULTIPLE_CHOICE;
                        });
                        var choicesOfQuestion = choicesOptions.find(function (option) {
                            return option.choices.length === field.properties.choices.length;
                        });
                        field.properties.choices = choicesOfQuestion.choices;
                    }
                    return field;
                });
                me.generateSurveyAndAssign(survey);
            }
        });
        getTemplateOperation.submitRequest();
    },

    isValidNewQuestion: function (question) {
        return question.isNew && question.title !== "" && question.type !== "";
    },

    checkAndRemoveInvalidGroupQuestions: function (survey) {
        var fields = survey.fields;
        fields.forEach(function (field) {
            if (typeof field.properties === "undefined") {
                field.properties = {description: ""};
            }
            if (field.type === Skilltron.model.SurveyQuestion.QuestionTypes.GROUP) {
                var groupFields = field.properties.fields;
                if (groupFields && groupFields.length > 0) {
                    var lastQuestion = groupFields[groupFields.length - 1];
                    if (!this.isValidNewQuestion(lastQuestion)) {
                        var deleteQuestion = groupFields.findAndRemove(function (question) {
                            return question.id === lastQuestion.id;
                        });
                        if (deleteQuestion) {
                            field.properties.fields = groupFields;
                        }
                    } else {
                        lastQuestion.isNew = false;
                        if (typeof lastQuestion.properties === "undefined") {
                            lastQuestion.properties = {description: ""};
                        }
                    }
                    groupFields.forEach(function (gField) {
                        if (gField.properties.choices) {
                            gField.properties.choices.forEach(function (choice) {
                                delete choice.id;
                                delete choice.ref;
                            });
                        }
                    });
                    field.properties.fields = groupFields;
                }
            }
        }, this);
        return survey;
    },

    generateSurveyAndAssign: function (survey) {
        var me = this;
        var surveyQuestions = survey.fields;

        var lastQuestion = surveyQuestions[surveyQuestions.length - 1];

        if (!this.isValidNewQuestion(lastQuestion)) {
            var deleteQuestion = surveyQuestions.findAndRemove(function (question) {
                return question.id === lastQuestion.id;
            });
            if (deleteQuestion) {
                survey.fields = surveyQuestions;
            }
        } else {
            lastQuestion.isNew = false;
        }

        survey = this.checkAndRemoveInvalidGroupQuestions(survey);

        var createNewSurveyOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/createSurvey/{0}?isModule=true".format(this.props.moduleId)),
            parameterString: JSON.stringify(survey),
            callback: function (response) {
                response = JSON.parse(response);
                survey.setSurveyId(response);
                me.state.moduleData.setSurveyId(response.id);
                //me.goUpToSkillDetailedView();
            }
        });
        createNewSurveyOperation.submitRequest();
    },

    updateAssetDetails(newAssetDetails){
        this.setState({
            assetDetails: newAssetDetails
        });
    },

    updateSelectedActivity(updatedSelectedActivity) {
        this.setState({
            selectedActivity: updatedSelectedActivity
        })
    },

    updateActivity (updatedActivityData) {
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

    showInvalidSkillPermissionAlert: function(){
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay user-alert-overlay"}>
                    <CorporateUserConfirmationAlertV2
                        messageText={S.getLocaleText("skillDetailedView.invalidSkillPermission.userAlertMessage")}
                        displayNoButton={false}
                        yesButtonText={"common.okay"}
                        onSubmit={()=>this.navigateToStartPageForUser()}
                        />
                </SkilltronUI.util.LocalizedOverlay>)
        });
    },

    navigateToStartPageForUser: function(){
        const getStartPageForUser = this.props.user.getStartPageForUser(this.props.userContext);
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.navigateToUrl(getStartPageForUser);
    },

    updateModuleBatches: function(moduleBatches){
        this.setState({
            iltModuleBatches:moduleBatches
        })
    },

    toggleBackDatedBatchInviteToast (value = false) {
        this.setState({
            showBackDatedBatchInviteInfo: value
        })
    },

    renderBackDatedBatchInviteToast () {
        const { batchStartDate, registrationClosingDate, isNominationBatch } = this.state.selectedBatchToEdit;
        let batchDate = batchStartDate;
        let toRender = "";
        if (isNominationBatch) {
            // Change registrationClosingDate to Local if it is UTC
            batchDate = typeof registrationClosingDate === "string" && registrationClosingDate !== "" ? new Date(registrationClosingDate) : (registrationClosingDate || "");
        }
        if (moment(batchDate).isBefore(moment())) {
            toRender = <Toast toastId={new Date().valueOf()}
                            message={S.getLocaleText("courseManagementView.batchDetails.backdatedBatchInvite")}
                            autoDismiss={true}
                            type={Toast.Type.INFO}
                            showTitle={true}
                            position={Toast.Position.BOTTOM_LEFT}
                            showCloseIcon={true}
                            onClose={() => this.toggleBackDatedBatchInviteToast()}/>
        } else {
            this.toggleBackDatedBatchInviteToast();
        }
        return toRender;
    },

    updateSelectedBatchToEdit (updatedBatch = {}) {
        const batch = cloneDeep(updatedBatch);
        this.setState({
            selectedBatchToEdit: batch
        })
    },

    renderModuleNotificationSettings: function () {
        const { user } = this.props;
        const { managerTypes, moduleData } = this.state;

        const moduleDataObj = {
            moduleId: moduleData.moduleId,
            parentModuleId: moduleData.parentModuleId,
            moduleType: Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM
        }

        return (
            <CustomNotificationView
                moduleData={moduleDataObj}
                managerTypes={managerTypes}
                user={user}
                canShowLockModuleWarning={false}
            />
        )
    },

    onSessionComplete: function(sessionId) {
        this.setState({
            updateKey: new Date().valueOf(),
        });
    },

    //ILT Access control
    hasTrackTabAccess: function () {
        return this.state.moduleData.canUserEditThisModule(this.props.user.userId) 
        // && (this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch() || this.props.user.canManageClassroomModulesCompletion() || this.props.user.canDeliverClassroomModules());
    },

    hasEditConfigureTabAccess: function () {
        return this.state.moduleData.canUserEditThisModule(this.props.user.userId) && (this.checkCurrentIsModuleAuthor() || this.props.user.canAddClassroomModules());
    },

    hasBatchCompletionAccess: function () {
        return this.props.user.canManageClassroomModulesCompletion();
    },

    hasTrackExportAccess: function () {
        return this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch() || this.props.user.canDeliverClassroomModules() || this.props.user.canViewClassroomModules();
    },

    hasSurveyTabAccess: function () {
        return this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch() || this.props.user.canDeliverClassroomModules() || this.props.user.canViewClassroomModules();
    },

});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
})

SkilltronUI.view.skilldetail.ClassRoomDetailedView = connect(null, mapDispatchToProps, null, {withRef:true})(ClassRoomDetailedView);
