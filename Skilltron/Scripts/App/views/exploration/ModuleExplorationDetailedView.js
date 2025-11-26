Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");
import SearchForm from '../../components/SearchForm';
import { getMappedWorkflowForEntity, raiseRequestForSelfEnroll, raiseRequestForUserBulk } from '../corporate/approvalWorkflow/ApprovalWorkflowEntityMappingHelper';
import { ApprovalWorkflowRequestType, ApprovalRequestRaisedType, ApprovalWorkflowStatus } from '../../model/enum/ApprovalWorkflowEnum';
import CorporateUserConfirmationAlertV2 from '../../components/CorporateUserConfirmationAlertV2';
import DetailViewDropdown from '../versioning/components/DetailViewDropdown';
import { getModuleDetailWithActivities, getVersionList } from '../../helpers/ModuleApiHelper';
import { canShowEnrollMyReportee, isVersionEnabled } from '../versioning/helper/VersioningHelper';
import ClassroomInstructorListView from './ClassroomInstructorListView';
import AiSummaryView from './AiSummaryView';
import { getArtifactsAISummary } from '../../helpers/ArtifactHelper';
import Toast from "../../components/Toast";
import DisprzSnackbar from '../../components/disprz-components/SnackBar/DisprzSnackbar';
import Scrollbars from 'react-custom-scrollbars';

const _ = require('lodash');
SkilltronUI.view.exploration.ModuleExplorationDetailedView = React.createClass({
    propTypes: {
        moduleData: React.PropTypes.object,
        user: React.PropTypes.object,
        showSkillInfo: React.PropTypes.bool,
        onEnrolled: React.PropTypes.func,
        onModuleOpen: React.PropTypes.func,
        isExploreView: React.PropTypes.bool,
        onPopupclose: React.PropTypes.func,
        fromLandingPage: React.PropTypes.bool,
        isMinifiedView: React.PropTypes.bool,
        openDetailedFromMinifiedView: React.PropTypes.func,
        viewSource: React.PropTypes.string,
        userContext: React.PropTypes.number,
        currentBatchId: React.PropTypes.number,
        isJourneyMode: React.PropTypes.bool,
        invitedBatch: React.PropTypes.object,
        toAllowActivitySelection: React.PropTypes.bool,
        includeFiltersInResponse: React.PropTypes.bool,
        hideEnrollBtn: React.PropTypes.bool,
        isReadOnly: React.PropTypes.bool,
        openInNewTab: React.PropTypes.bool,
        journeyEnrollmentType: React.PropTypes.number,
        lockedTag:  React.PropTypes.bool,
        isLearnerSearchView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            showSkillInfo: true,
            onEnrolled: Utils.emptyFn,
            onModuleOpen: Utils.emptyFn,
            isExploreView: true,
            fromLandingPage: false,
            onPopupclose: Utils.emptyFn,
            isMinifiedView: false,
            openDetailedFromMinfiedView: Utils.emptyFn,
            viewSource: '',
            userContext: 2,
            currentBatchId: 0,
            isJourneyMode: false,
            invitedBatch: null,
            toAllowActivitySelection: false,
            includeFiltersInResponse: false,
            hideEnrollBtn: false,
            isReadOnly: false,
            openInNewTab: false,
            journeyEnrollmentType: 0,
            lockedTag: false,
            isLearnerSearchView: false,
            isLearnerLoading: true
        };
    },

    getInitialState: function () {
        this.snackbarRef = null;
        var enrolledBatchIds = [];
        const {
                moduleData ,
                toAllowActivitySelection } = this.props;
        const { batchInfo = {},
                audienceMeta = null,
                liveClassConfig = null,
                isEnrolledAlready = false } = moduleData;

        if (batchInfo) {
            enrolledBatchIds = [batchInfo.batchId];
            if (audienceMeta) {
                var audienceMetaInfo = JSON.parse(audienceMeta);
                if (audienceMetaInfo?.additionalBatches?.length > 0) {
                    enrolledBatchIds = audienceMetaInfo.additionalBatches.map(function (batch) {
                        return batch.batchId;
                    });
                    enrolledBatchIds = enrolledBatchIds.concat([audienceMetaInfo.batchId]);
                }
            }
        }
        return {
            viewState: this.viewState.MODULE_DETAILED_VIEW, // 1 - Module detailed view, 2 = Reportees selection 3-GeoLocation
            learners: [],
            activities: [],
            classroomBatches: [],
            loadingLearners: true,
            loadingActivities: true,
            showAllLearners: false,
            liveClassConfig: liveClassConfig,
            tabViewState: toAllowActivitySelection ? this.tabViewState.ACTIVITIES_TAB : this.tabViewState.DESCRIPTION_TAB,
            batchToEnroll: 0,
            currentBatchId: 0,
            enrolledBatchIds: enrolledBatchIds,
            enrollStatus: (isEnrolledAlready) ? this.enrollStatus.COMPLETED : this.enrollStatus.NOT_ENROLLED, // 1 - not enrolled, 2 - enrolling on server-side, 3 - complete, 4 - Enrolling to new skill
            displayTransientCopiedMessage: false,
            recommendations: {similar: [], sameTrack: [], interesting: []},
            showDeclineBtn: false,
            showWalletDetail: false,
            enrollmentMethod: Utils.emptyFn,
            totalAudienceCount: null,
            currentPaginationIndex: 1,
            fetchingAudience: false,
            fetchCount: 25,
            offset: 0,
            showConflictAlert: false,
            alertMessage: null,
            conflictedBatch: null,
            selectedActivityCollection: Skilltron.app.StaticDataHelper.getDataFromCache("selectedActivityCollection") || [],
            showCustomValidationAlert: false,
            customValidationErrorObject: {},
            preRequisites: [],
            loadingPreRequisites: false,
            batchLocation: {},
            showAllSessions:false,
            fetchAttendance:false,
            currentOpenMapping: null,
            isLearnersListTruncated: false,
            isApprovalWorkflowFetched: false,
            batchFetchDetails: {
                fetchCount: 10,
                offset: 0,
                totalCount: 0,
                filter: this.batchesView.ALL,
                sortOrder: Skilltron.model.SortOrder.ASC,
                sortColumn: SORT_OPTION.batchStartDateAsc.sortColumn,
                isFetching: true,
                searchText: '',
                hasData: true
            },
            moduleData : moduleData,
            moduleVersionList : [moduleData],
            artifactAISummary: null,
            toastMessage: "",
            batchIdInAction: 0,
            isVenueCopied: false,
            canShowAllMultiSkillTags: false,
            canShowAllSkillsList: false
        };
    },

    componentDidMount: function () {
        this.getVersionList();
        this.getModuleAndActivitiesDetailsForLearner(true, true);
        this.props.moduleData.isArtifact() && getArtifactsAISummary(
            this.state.moduleData?.moduleId,
            this.props.userContext,
            (data) => this.setState({artifactAISummary: data})
        );
        document.addEventListener('click', this.handleDocumentClick);
    },

    componentWillUnmount: function () {
        this.moduleSharableLink = null;
        document.removeEventListener('click', this.handleDocumentClick);
    },
    
    handleDocumentClick: function(event) {
        const skillsContainer = document.querySelector('.all-skilltags-container');
        const showAllLink = document.querySelector('.show-all-skills-link');
        
        if ((this.state.canShowAllMultiSkillTags || this.state.canShowAllSkillsList) && 
            skillsContainer && 
            !skillsContainer.contains(event.target) && 
            showAllLink && 
            !showAllLink.contains(event.target)) {
            this.setState({
                canShowAllMultiSkillTags: false,
                canShowAllSkillsList: false
            });
        }
    },

    showAllSkillsList: function(e) {
        e.stopPropagation();
        this.setState({canShowAllSkillsList: true});
    },

    getVersionList () {
        const { moduleData } = this.state;
        const { isLearnerSearchView, user } = this.props;
        const { moduleId } = moduleData;
        if(!this.props.moduleData.isArtifact() && isVersionEnabled(user)){

            getVersionList(moduleId , isLearnerSearchView)
                .then(response => {
                    if(response){
                        moduleData.setVersionList(response);
                    }
                });
        }
    },

    render: function () {
        var toRender = null;
        const {
            viewState,
            moduleData,
            batchLocation,
            currentBatchId,
            classroomBatches,
            batchFetchDetails
        } = this.state;
        const { isMinifiedView, user} = this.props;
        switch (viewState) {
            case this.viewState.MODULE_DETAILED_VIEW:
                toRender = isMinifiedView ? this.renderMinifiedModuleDetails() : this.renderModuleDetails();
                break;
            case this.viewState.REPORTEES_SELECTION:
                let canEnroll = true;
                if(moduleData.isClassRoomModule() && currentBatchId > 0){
                    const currectBatch = classroomBatches.find(batch => batch.batchId === currentBatchId);
                    canEnroll = currectBatch?.canEnroll();
                }
                const onCancel = (reFetchNeeded = false) => {
                    if(reFetchNeeded && moduleData.isClassRoomModule()){
                        const batchPayloadParams = batchFetchDetails;
                        batchPayloadParams.totalBatchCount = 0,
                        batchPayloadParams.offset = 0;
                        this.setState({
                            batchFetchDetails: batchPayloadParams,
                            classroomBatches: []
                        }, () => {
                            this.getClassRoomBatches(() => {
                                Skilltron.app.AppHelper.hideLoadingMask();
                                this.backToModuleDetails();
                            });
                        });
                    } else {
                        this.backToModuleDetails();
                    }
                }
                toRender =(
                    <SkilltronUI.view.exploration.ReporteeEnrollmentView
                        user={user}
                        onEnroll={this.checkForApprovalAndReporteeEnrollToModule}
                        onCancel={onCancel}
                        moduleData={moduleData}
                        canEnroll={!!canEnroll}
                    />);
                break;
            case this.viewState.GEO_LOCATION:
                toRender = <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                                <div className="location-overlay">
                                    <AppButton buttonCls={"close-btn"} buttonIconCls="corp-close-icon" buttonIconCtrCls="close-btn-icon" isNewIcon={true} clickHandler={this.closeGeoLocation} />
                                    <SkilltronUI.view.skilldetail.ClassroomBatchLocation location={batchLocation} />
                                </div>
                            </SkilltronUI.util.LocalizedOverlay>;
                break;
        }
        return toRender;
    },

    getModuleAndActivitiesDetailsForLearner (canFetchActivities = true, isFilterChangeNeeded = false){
        const { isMinifiedView } = this.props;
        const { moduleData } = this.state;
        const { audienceCount = 0 } = moduleData;
        if(!moduleData.isOJT()){
            this.getSharableLink();
        }
        if (isMinifiedView) {
            return;
        }
        if(moduleData.isOJT()){
            this.setState({
                totalAudienceCount: audienceCount
            }, ()=>{
                if(audienceCount > 0){
                    this.getOJTMenteeDetail();
                }
            })
        }
        var canHaveActivities = (moduleData.isSelfPaced() || moduleData.isClassRoomModule()) && canFetchActivities;
        if (canHaveActivities) {
            this.getActivitiesUnderModule();
        }
        if (moduleData.isClassRoomModule()) {
            this.getClassRoomBatches(null, isFilterChangeNeeded);
        }
        //get module recommendations
        if (this.isRecommendationAvailable()) {
            this.getModuleRecommendations();
        }
    },

    closeGeoLocation: function () {
        this.setState({
            viewState: this.viewState.MODULE_DETAILED_VIEW
        });
    },

    renderMinifiedModuleDetails: function () {
        const { moduleData : selectedModule,
                displayTransientCopiedMessage } = this.state;
        const { user } = this.props;
        const { name } = selectedModule;
        var moduleDescription = this.getModuleDescription();
        return (
            <div className="recommended-module-detail">
                <div className="module-details">
                    <div className="module-name" title={name}>
                        {name}
                    </div>
                    {moduleDescription}
                    {this.checkAndRenderScheduledDateInfo()}
                </div>
                <div className="module-type-ctr with-buttons">
                    {this.renderModuleType()}
                    {selectedModule.isClassRoomModule() ? this.renderKnowMoreBtn() : this.renderEnrollButton()}
                    {user.enableShareUrl() && !selectedModule.isOJT()
                        ? <AppButton buttonCls="share-button"
                               buttonIconCls="icon-share2"
                               tooltipText={S.getLocaleText("common.shareModule")}
                               clickHandler={this.copySharableLink}/>
                        :""
                    }
                </div>
                {displayTransientCopiedMessage ? <div
                    className="copied-transient-message">{S.getLocaleText("exploreView.moduleDetailedPopup.sharedLinkCopied")}</div> : ""}
                {this.renderWalletDetail()}
                {this.renderSnackbar()}
            </div>
        )
    },

    checkAndRenderScheduledDateInfo: function () {
        var toRender = "";
        const { moduleData : selectedModule } = this.state;
        if (selectedModule.isLiveModule()) {
            var metaInfo = selectedModule.getMetaInformationObjectBasedOnType();
            var showRecording = moment(metaInfo.scheduledDate).isBefore(moment()) && metaInfo.isReplayAccessible;
            var scheduledText = S.getLocaleText("skillDetailedView.listing.liveModuleScheduledFor");
            if (!selectedModule.isDraft()) {
                scheduledText = S.getLocaleText("skillDetailedView.listing.liveModuleConcludedOn");
            }
            toRender = (
                <div className="scheduled-info">
                    <div className="scheduled-date">
                        {"{0} {1}".format(scheduledText, moment(metaInfo.scheduledDate).format("MMM Do, YYYY [at] hh:mm A "))}
                    </div>
                    {showRecording ? <div
                        className="recording-available">{S.getLocaleText("skillDetailedView.listing.recordingAvailable")}</div> : ""}
                </div>
            );
        }
        return toRender;
    },

    renderKnowMoreBtn: function () {
        const { moduleData } = this.state;
        const { openDetailedFromMinifiedView } = this.props;
        return (
            <AppButton buttonCls="know-more-btn"
                       buttonIconCls="icon-share2"
                       buttonLabel={S.getLocaleText("exploreView.moduleDetailedPopup.knowMoreButton")}
                       clickHandler={openDetailedFromMinifiedView.bind(null, moduleData)}
            />
        );
    },

    renderAISummary: function () {
        if(this.state.tabViewState !== this.tabViewState.AI_SUMMARY_TAB) return "";

        const {aiGeneratedSummary, publishedOn} = this.state.artifactAISummary;
        return (
            <AiSummaryView summary={aiGeneratedSummary} generatedOn={publishedOn} showGeneratedOn={true} />
        )
    },

    renderSnackbar: function () {
        return (
            <DisprzSnackbar
                snackbarRef={(element) => this.snackbarRef = element}
                uniqueId={1737632571228}
                message={this.state.toastMessage}
                canShowDismiss={false}
                duration={5000}
                ctrCls={"module-explore-snackbar"}
            />
        );
    },

    showAllMultiSkillTags: function(e) {
        e.stopPropagation();
        this.setState({canShowAllMultiSkillTags: true});
    },

    renderModuleDetails: function () {

        var {   showSkillInfo,
                userContext,
                isExploreView,
                toAllowActivitySelection,
                user } = this.props;

        var {   moduleData,
                activities = [],
                classroomBatches = [] ,
                tabViewState,
                displayTransientCopiedMessage,
                batchFetchDetails = {},
                loadingActivities } = this.state;

        var {   name,
                skillName,
                moduleId,
                moocPartnerId,
                passSetting = {},
                isEnrolledInSkill,
                isFixedDueDate,
                moduleDueDate,
                authorUserId,
                isEnrolledAlready,
                isLiveNow,
                skillsList = [] } = moduleData;

        var skillInfoCls = (showSkillInfo) ? "" : "hide", headerCls = "",
            activitiesCountInfo = "", moduleDescription = this.getModuleDescription(), udemyInfo = "";
        var viewCls = (isExploreView) ? "explore-view-detail" : "my-skill-view";
        viewCls += toAllowActivitySelection ? " activity-selection-mode" : "";
        var canHaveActivities = moduleData.isSelfPaced() || moduleData.isClassRoomModule();
        const isSkillMasterView = Skilltron.model.User.isTeacher(userContext);

        if (canHaveActivities && activities.length > 0) {
            const uniqueActivities = this.getUniqueActivities(activities)
            var renderText = "";
            if (uniqueActivities.length === 1) {
                var activityDisplayMeta = activities[0].getActivityTypeDisplayMeta();
                renderText = activityDisplayMeta.typeName;
            } else {
                renderText = "{0} {1}".format(uniqueActivities.length, S.getLocaleText("common.activities"))
            }
            activitiesCountInfo = (
                <div className={"activity-count other-info"}>
                    <AppIcon ctrCls="module-type-icon" iconCls={"icon-activities-new"}/>
                    <div className={""}>
                        {renderText}
                    </div>
                </div>);
        } else if (moduleData.isLiveModule()) {
            activitiesCountInfo = this.renderLiveModuleScheduleInfo();
        } else if(moduleData.isOJT()){
            activitiesCountInfo = (
                <div className={"activity-count other-info remove-border"}>
                    <AppIcon ctrCls="module-type-icon" iconCls={"icon-star"} isNewIcon={true}/>
                    <div className={""}>
                    {passSetting?.isGrading
                        ? S.getLocaleText("moduleDetailedView.ojtGradingTypes.graded")
                        : S.getLocaleText("moduleDetailedView.ojtGradingTypes.nonGraded")}
                    </div>
                </div>
            )
        }

        var enrollmentInfo = "", toastMsg = "", isUdemyModule = moduleData.isMOOCMOdule() &&
            moocPartnerId === Skilltron.model.MOOCPartners.Partners.UDEMY;

        var moduleEnrollmentInfo = "";
        if (moduleData.isClassRoomModule()) {
            var costlyModules = classroomBatches.filter(function (batch) {
                return batch.costperlearner > 10000;
            });
            if (costlyModules.length > 0 && costlyModules.length === classroomBatches.length && tabViewState !== this.tabViewState.CLASSROOM_BATCHES_TAB && (user.dbPointer.toLowerCase() === "mnm" || user.dbPointer.toLowerCase() === "mnmqa")) {
                headerCls = "ilt-cost-cls";
                moduleEnrollmentInfo = <div className="skill-enrollment-info module-enrollment-info">
                    <AppIcon ctrCls="info-icon" iconCls="icon-info"/>
                    <span
                        className="info-message">{S.getLocaleText("exploreView.moduleDetailedPopup.moduleEnrollmentMessage")}</span>
                </div>;
            }
        } else if (this.isLearnerEvaluatorOnModule()) {
            moduleEnrollmentInfo = <div className="skill-enrollment-info module-enrollment-info">
                <AppIcon ctrCls="info-icon" iconCls="icon-info"/>
                <span
                    className="info-message">{S.getLocaleText("exploreView.moduleDetailedPopup.assignmentEvaluatorMsg")}</span>
            </div>;
        } else if (this.isLearnerHavingInvalidEmailForExternalProvider()) {
            moduleEnrollmentInfo = <div className="skill-enrollment-info module-enrollment-info">
                <AppIcon ctrCls="info-icon" iconCls="icon-info"/>
                <span className="info-message">
                    {S.getLocaleText("exploreView.moduleDetailedPopup.validEmailInfo")}
                </span>
            </div>;
        }

        if ((isUdemyModule) && !moduleData.isClassRoomModule() && !moduleData.isOJT() && !isSkillMasterView) {
           var message = isUdemyModule ?
                S.getLocaleText("exploreView.moduleDetailedPopup.udemyenrollmentMessage") : "";
            enrollmentInfo = (
                <div className="skill-enrollment-info">
                    <AppIcon ctrCls="info-icon" iconCls="icon-info"/>
                    <span className="info-message">{message}</span>
                </div>);
            if(this.props.user.isLxpEssentialsClient() && moduleData.programType == Skilltron.model.ProgramTypes.SKILL_FAMILY && !isUdemyModule){
                 enrollmentInfo = null
            }
        }
        var isFixedAndPastDue = (isFixedDueDate && moment(moduleDueDate).isBefore(moment()));
        if (((user.userId === authorUserId)
            || (isFixedAndPastDue && !isEnrolledAlready)) && !isSkillMasterView) { // Means author is seeing this link - or non-enrolled user
            // hide Enrol button
            enrollmentInfo = (
                <div className="skill-enrollment-info">
                    <AppIcon ctrCls="info-icon" iconCls="icon-info"/>
                    <span className="info-message">
                        {this.isModuleAuthor() ? S.getLocaleText("exploreView.moduleDetailedPopup.moduleAauthorMsg") : S.getLocaleText("exploreView.moduleDetailedPopup.pastAndFixedDueMessage")}
                    </span>
                </div>);
        }
        if (displayTransientCopiedMessage) {
            let toastMsgText = this.state.isVenueCopied ? S.getLocaleText("exploreView.moduleDetailedPopup.venueCopied") : S.getLocaleText("exploreView.moduleDetailedPopup.sharedLinkCopied")
            toastMsg = <div
                className="copied-transient-message">{toastMsgText}</div>;
        }
        var renderRecordingIndicator = "";
        var isLive = isLiveNow || Skilltron.app.LiveSessionsHelper.checkIfCurrentModuleInActiveSessions(moduleId) || moduleData.isSessionWithInScheduledDuration()
        if (moduleData.isSessionRecordingAvailable() && !isLive) {
            renderRecordingIndicator = (<div className={"record-available-info"}>
                <div className="recording-dot"/>
                {S.getLocaleText("skillDetailedView.listing.recordingAvailable")}
            </div>);
        }
        var batchFilterAndSortControls = "",bodyCls = "";
        const isClassroomModule = moduleData.isClassRoomModule();
        if(isClassroomModule && tabViewState === this.tabViewState.CLASSROOM_BATCHES_TAB)
        {
            var bodyCls = "batches-tab";
            var sortValueRenderer = function(data)
            {
                return <span className={"sort-place-holder"}>
                    <AppIcon isNewIcon={true} iconCls={"icon-sort"} ctrCls={"sort-cls"}/>
                    <div className="text">{S.getLocaleText("exploreView.moduleDetailedPopup.sort")}</div>
                </span>
            };
            var filterOptions = [
{
                    value: 1,
                    label: S.getLocaleText("exploreView.moduleDetailedPopup.batchFilterOptions.all")
                },
                {
                    value: 2,
                    label: S.getLocaleText("exploreView.moduleDetailedPopup.batchFilterOptions.enrolledBatches")
                },
                                {
                    value: 3,
                    label: S.getLocaleText("exploreView.moduleDetailedPopup.batchFilterOptions.openToEnroll")
                }
            ];
            batchFilterAndSortControls = <div className="batch-filter-sort-ctr">
                               <SearchForm
                    ctrCls="batch-search-ctr"
                    triggerSearch={this.handleSearchInputChange}
                    searchPlaceholderLanguageKey={"exploreView.moduleDetailedPopup.batchSearchPlacaholderLabel"}
                    />
                <div className="batch-filter-sort">
                    <div className="batch-sort">
                                                <SelectControl key={`${batchFetchDetails.sortColumn}_${batchFetchDetails.sortOrder}`}
                            clearable={false}
                            searchable={false}
                            disabled={batchFetchDetails.isFetching}
                            className="no-padding enforce-selector live-provider-selector"
                            onChange={this.setSortOrder}
                            valueRenderer={sortValueRenderer}
                            value={this.getSortValue()}
                            placeholder={S.getLocaleText("exploreView.moduleDetailedPopup.sort")}
                            options={this.getSortOptions()} />
                    </div>
                    <div className="batch-filter">
                        <SelectControl key={batchFetchDetails.filter}
                            clearable={false}
                            searchable={false}
                            disabled={batchFetchDetails.isFetching}
                            className="no-padding enforce-selector live-provider-selector"
                            onChange={this.setFilterType}
                            value={batchFetchDetails.filter}
                            options={filterOptions} />
                    </div>
                </div>
            </div>;
        }

        if (isClassroomModule && tabViewState === this.tabViewState.CLASSROOM_INSTRUCTORS_TAB) {
            bodyCls = "classroom-instructors-tab"
        }
        var validActivities = activities.filter(activity=>activity.isValid);
        const isArtifact = moduleData.isArtifact();

        const getSkillDataForTags = skill => ({
            key: isArtifact || (this.props.user.isMultiTaggingEnabledLxpClient() && this.props.moduleData.skillUserDetails.length > 0) ? skill : skill.skillId,
            title: isArtifact || (this.props.user.isMultiTaggingEnabledLxpClient() && this.props.moduleData.skillUserDetails.length > 0) ? skill : skill.skillName
        });

        const getTagRender = ob =>{return  <SkilltronUI.util.AppTag key={ob.key}
            title={ob.title}
            ctrCls={"skill-name multi-skill " + skillInfoCls}/>}


        const renderSkillName = _.flow([getSkillDataForTags, getTagRender])
        return (
            <div className={"col-lg-6 col-md-8 no-padding module-detail-cover " + viewCls}>
                {this.renderSnackbar()}
                {user.enableShareUrl() && !moduleData.isOJT()
                    ? <AppButton buttonCls="share-button"
                           buttonIconCls="icon-share2"
                           tooltipText={S.getLocaleText("common.shareModule")}
                           clickHandler={this.copySharableLink}/>
                    : ""
                }
                <AppButton buttonCls="close-alert-button"
                           buttonIconCls="icon-wrong"
                           clickHandler={this.onPopupclose}/>
                <div className={"module-header " + headerCls}>
                    <div className={"module-name"} title={name}>
                        {name}
                        {this.renderPriceInfo()}
                    </div>
                    {
                        isArtifact || (this.props.user.isMultiTaggingEnabledLxpClient() && this.props.moduleData.skillUserDetails.length > 0)  || !skillName ? null :
                            <SkilltronUI.util.AppTag title={skillName}
                                                     ctrCls={"skill-name " + skillInfoCls}/>
                    }
                    {
                        skillsList.slice(0, 3).map(renderSkillName)
                    }
                    {skillsList.length > 3 && (
                        <span 
                            className="show-all-skills-link" 
                            onClick={this.showAllSkillsList}
                        >{`Show All (${skillsList.length})`}</span>
                    )}
                    {this.state.canShowAllSkillsList && (
                        <div className="all-skilltags-container">
                            <Scrollbars className={`all-skilltags-scroll ${skillsList.length > 15 ? 'scroll-needed' : ''}`}>
                                {skillsList.map(renderSkillName)}
                            </Scrollbars>
                        </div>
                    )}
                    {
                            this.props.user.isMultiTaggingEnabledLxpClient() && (
                                this.props.moduleData.skillUserDetails
                                ?.slice(0, 3)
                                ?.map(skill => skill.skillName)        
                                .map(renderSkillName)                  
                            )
                    }
                    {this.props.moduleData.skillUserDetails?.length > 3 && this.props.user.isMultiTaggingEnabledLxpClient() && (
                    <span 
                        className="show-all-skills-link" 
                        onClick={this.showAllMultiSkillTags}
                    >{`Show All (${this.props.moduleData.skillUserDetails.length})`}</span>)}
                    {this.state.canShowAllMultiSkillTags && this.props.user.isMultiTaggingEnabledLxpClient() && (
                        <div className="all-skilltags-container">
                            <Scrollbars className={`all-skilltags-scroll ${this.props.moduleData.skillUserDetails.length > 15 ? 'scroll-needed' : ''}`}>
                                {this.props.user.isMultiTaggingEnabledLxpClient() && (
                                    this.props.moduleData.skillUserDetails
                                    ?.map(skill => skill.skillName)        
                                    .map(renderSkillName)                  
                                )}
                            </Scrollbars>
                        </div>
                    )}
                    {this.renderVersionAndInfo()}
                    {renderRecordingIndicator}
                    {enrollmentInfo}
                    {udemyInfo}
                    <div className={"module-other-info"}>
                        <div className='module-info-detail'>
                            <div className='module-type'>
                                {this.renderModuleType()}
                            </div>
                            <div className='module-detail'>
                                {activitiesCountInfo}
                                {this.renderActivitiesDuration()}
                                {this.renderPublishDate()}
                            </div>
                        </div>
                        {this.isModuleAuthor() ? "" :
                            <div className={"enroll-btns-container"}>
                                {this.renderDeclineButton()}
                                {this.renderEnrollButton()}
                            </div>}
                    </div>
                    {moduleEnrollmentInfo}
                </div>
                {this.renderInfoTabs()}
                <div className={"module-body {0}".format(bodyCls)} onScroll={this.getAudiences}>
                    {batchFilterAndSortControls}
                    <Scrollbars className={"module-body-scrollbar {0}".format(toAllowActivitySelection ? "activity-selection-container" : "")}  onScrollFrame={this.onContentScroll}>
                        {tabViewState !== this.tabViewState.DESCRIPTION_TAB ? "" : moduleDescription}
                        {(tabViewState !== this.tabViewState.ACTIVITIES_TAB || validActivities.length!==0 || (loadingActivities && moduleData.isSelfPaced())) ? "" : <div className="activity-ctr">{S.getLocaleText("exploreView.moduleDetailedPopup.activityInfoLabel")}</div>}
                        {this.renderActivities()}
                        {this.renderLearnersList()}
                        {this.renderModuleBatches()}
                        {this.renderTargetGroups()}
                        {this.renderModuleAttributes()}
                        {this.renderPreRequisiteModuleTabContent()}
                        {this.renderAISummary()}
                        {this.isRecommendationAvailable() ? this.renderRecommendedModules() : ""}
                        {this.renderScrollLoadingSpinner()}
                        {this.renderModuleBatchInstructors()}
                    </Scrollbars>
                    {this.checkAndRenderSelectButton()}
                    {this.renderDeclineInviteAlert()}
                </div>
                {toastMsg}
                {this.renderWalletDetail()}
                {this.checkAndRenderEdXCouponMessage()}
                {this.checkAndRenderConflictAlert()}
                {this.checkAndRenderBannedAlert()}
            </div>);
    },

    getSortValue () {
        const { sortColumn = null, sortOrder = null } = this.state.batchFetchDetails;
        return Object.keys(SORT_OPTION).find(key => SORT_OPTION[key].sortColumn === sortColumn && SORT_OPTION[key].sortOrder === sortOrder)
    },

    getSortOptions () {
        return Object.keys(SORT_OPTION).map(key => ({
            value: key,
            label: SORT_OPTION[key].label
        }))
    },

    setSortOrder: function (selectedSort) {
        const sortOrder = SORT_OPTION[selectedSort.value].sortOrder;
        const sortColumn = SORT_OPTION[selectedSort.value].sortColumn;
        var payloadOptions = this.state.batchFetchDetails;
        var isChanged = payloadOptions.sortOrder !== sortOrder || payloadOptions.sortColumn !== sortColumn;
        payloadOptions.sortOrder = sortOrder;
        payloadOptions.sortColumn = sortColumn;

        if (isChanged) {
            payloadOptions.totalBatchCount = 0;
            payloadOptions.offset = 0;
        }
                this.setState({
            batchFetchDetails: payloadOptions,
            classroomBatches: isChanged ? []: this.state.classroomBatches
        }, function () {
            if (isChanged) {
                this.getClassRoomBatches();
            }
        });
    },

    setFilterType: function (selectedFilter) {
        var payloadOptions = this.state.batchFetchDetails;
        var isChanged = payloadOptions.filter !== selectedFilter.value;
        payloadOptions.filter = selectedFilter.value;
        if (isChanged) {
            payloadOptions.totalBatchCount = 0;
            payloadOptions.offset = 0;
        }
        this.setState({
            batchFetchDetails: payloadOptions,
            classroomBatches: isChanged ? []: this.state.classroomBatches
        }, function () {
            if (isChanged) {
                this.getClassRoomBatches();
            }
        });
    },

    handleSearchInputChange: function(searchText) {
        let payloadOptions = {
            ...this.state.batchFetchDetails,
            totalBatchCount: 0,
            offset : 0,
            searchText: searchText
        };
        this.setState({
            batchFetchDetails: payloadOptions,
            classroomBatches : []
        },()=>this.getClassRoomBatches())
    },

    checkAndRenderSelectButton: function () {
        var selectButton = "";
        var filteredActivityCollection = this.getFilteredActivityCollection();
        if (this.props.toAllowActivitySelection) {
            selectButton = <div className={"button-container text-center"}>
                <AppButton buttonLabel="common.clear"
                           buttonCls={"secondary-button"}
                           disabled={filteredActivityCollection.length === 0}
                           clickHandler={this.onSelectOrClearActivities.bind(null, null, true)}/>
                <AppButton buttonLabel="skillDetailedView.listing.selectLabel"
                           disabled={filteredActivityCollection.length === 0}
                           clickHandler={this.onPopupclose}/>
            </div>;
        }
        return selectButton;
    },

    isLearnerEvaluatorOnModule: function () {
        const { moduleData , activities = []} = this.state;
        const { user } = this.props;
        var isEvaluator = false;
        if (moduleData.isSelfPaced() && activities.length > 0) {
            activities.forEach(function (a) {
                isEvaluator = isEvaluator || a.isLearnerAnEvaluatorOnAssignment(user.userId)
            }, this);
        }
        return isEvaluator;
    },

    isLearnerHavingInvalidEmailForExternalProvider: function () {
        const { moduleData } = this.state;
        const { user } = this.props;
        return moduleData.isLiveModule() && moduleData.isExternalProvider() && !user.isValidEmail()
    },

    isRecommendationAvailable: function () {
        const { moduleData } = this.state;
        const { user } = this.props;
        return user.isRecommendationServiceAvailable() || moduleData.isArtifact();
    },

    renderPriceInfo: function () {
        const { moduleData } = this.state;
        const { user } = this.props;
        var priceInfo = "";
        if (user.isLearningWalletEnabled()) {
            var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(user.getLearningWalletConfig());
            if (moduleData.modulePrice > 0) {
                if (learnerWalletConfig.getCurrencyImage() && learnerWalletConfig.getCurrencyImage().length > 0) {
                    priceInfo = (
                        <div className={"module-wallet-price-info"}>
                            <SkilltronUI.util.SlickImage ctrCls={"currency-image"}
                                                         imageUrl={learnerWalletConfig.getCurrencyImage()}/>
                            <span>{moduleData.modulePrice}</span>
                        </div>);
                } else {
                    priceInfo = <div
                        className={"module-wallet-price-info"}>{"{0} {1}".format(learnerWalletConfig.getCurrencySymbol(), moduleData.modulePrice)}</div>;
                }
            }
            else {
                priceInfo = <div
                    className={"module-wallet-price-info"}>{S.getLocaleText("moduleExploration.itemView.freePrice")}</div>;
            }
        }
        return priceInfo;
    },

    getModuleDescription: function () {
        const { moduleData : module } = this.state;
        const { description, summary } = module;
        let moduleDescription = description;
        if (module.isArtifact()) {
            moduleDescription =  new Skilltron.model.ArtifactModule(module).isVideo() ? description : summary || description ;
        }
        if (String.isRichText(moduleDescription)) {
            moduleDescription = (<div className="module-description"
                                      dangerouslySetInnerHTML={{__html: moduleDescription.sanitizeForXSS()}}/>);
        } else {
            moduleDescription = (<div className="module-description">{moduleDescription}</div>);
        }
        return moduleDescription;
    },

    renderWalletDetail: function () {
        var toRender = "";
        const { showWalletDetail ,moduleData} = this.state;
        const { user } = this.props;
        if (showWalletDetail) {
            var me = this;
            var unAllocated = user.walletBalance === "";
            var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(user.getLearningWalletConfig());
            var symbol = learnerWalletConfig.getCurrencySymbol();
            toRender = <div className={"setting-overlay enrollment-wallet-overlay"}>
                <div className="col-xs-5 advance-setting-alert wallet-detail">
                    <div className={"popup-heading"}>
                        {moduleData.name}
                    </div>
                    <div className={"setting-container"}>
                        <div className={"detail-row"}>
                            {S.getLocaleText("exploreView.moduleDetailedPopup.moduleCostLabel")}
                            <div className={"cost module"}>
                                {"{0} {1}".format(symbol, moduleData.modulePrice)}
                            </div>
                        </div>
                        <div className={"detail-row"}>
                            {S.getLocaleText("exploreView.moduleDetailedPopup.currentBalanceLabel")}
                            <div className={"cost wallet"}>
                                {(unAllocated) ? S.getLocaleText("exploreView.moduleDetailedPopup.unallocatedLabel") : "{0} {1}".format(symbol, user.walletBalance)}
                            </div>
                        </div>
                        {(unAllocated) ? "" : <div className={"detail-row"}>
                            {S.getLocaleText("exploreView.moduleDetailedPopup.postEnrollmentLabel")}
                            <div className={"cost post"}>
                                {"{0} {1}".format(symbol, (user.walletBalance - moduleData.modulePrice))}
                            </div>
                        </div>}
                        <div className={"deduction-info"}>
                            {(unAllocated) ? S.getLocaleText("exploreView.moduleDetailedPopup.unallocatedNote")
                                : S.getLocaleText("exploreView.moduleDetailedPopup.reverseNote")}
                        </div>
                    </div>
                    <div className={"button-container"}>
                        <AppButton buttonCls={"close-icon secondary-button"} buttonLabel={"common.cancelButton"}
                                   clickHandler={this.hideWalletDetail}/>
                        <AppButton buttonCls={"close-icon"}
                                   buttonLabel={S.getLocaleText("exploreView.moduleDetailedPopup.enrollButton")}
                                   disabled={(unAllocated || (parseFloat(user.walletBalance) < moduleData.modulePrice))}
                                   clickHandler={function () {
                                       me.hideWalletDetail();
                                       me.state.enrollmentMethod(null, me.state.batchToEnroll);
                                   }}/>
                    </div>
                </div>
            </div>
        }
        return toRender;
    },

    backToModuleDetails: function () {
        this.setState({
            viewState: this.viewState.MODULE_DETAILED_VIEW,
        });
    },

    copySharableLink: function () {
        var me = this;
        if (this.moduleSharableLink) {
            copyToClipboard(this.moduleSharableLink);
            this.setState({
                displayTransientCopiedMessage: true
            }, function () {
                setTimeout(function () {
                    me.setState({
                        displayTransientCopiedMessage: false
                    });
                }, 4000);
            });
        }
    },
    getSharableLink: function () {
        var me = this;
        const { moduleData } = this.state;
        const { name,
                artifactType,
                moduleId } = moduleData;
        var fnUpdateSharelink = function (response) {
            var link = JSON.parse(response);
            me.moduleSharableLink = link;
        };
        var getSharableLinkRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharableLinkForModule/{0}".format(moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: fnUpdateSharelink
        });

        if (moduleData.isArtifact()) {
            getSharableLinkRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                    "api/artifacts/getSharableLinkForArtifact?artifactId={0}&artifactType={1}&artifactName={2}".format(
                        moduleId,
                        artifactType,
                        name
                    )
                ),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: fnUpdateSharelink
            });
        }

        getSharableLinkRequest.submitRequest();
    },
    onPopupclose: function () {
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.removeModuleId();
        this.props.onPopupclose();
    },


    renderTargetGroups: function () {
        var targetGroups = "";
        const { moduleData,tabViewState } = this.state;
        const { user } = this.props;
        if (tabViewState === this.tabViewState.TARGET_LEARNERS_TAB) {
            targetGroups = <SkilltronUI.view.exploration.TargetGroupListingView moduleData={moduleData}
                                                                                user={user}/>;
        }
        return targetGroups;
    },

    getPublicModuleAttributes: function(){
        const { moduleData } = this.state;
        var publicAttributes = [];
        if(moduleData?.discoverabilityData?.moduleAttributeValues){
            publicAttributes = moduleData.discoverabilityData.moduleAttributeValues.filter(function (attribute) {
                if (attribute.attributeMeta) {
                    var moduleAttribute = JSON.parse(attribute.attributeMeta);
                    return !moduleAttribute.isPrivate;
                }
                else {
                    return attribute.attributeValue != "";
                }
            });
        }

        return publicAttributes;
    },

    renderModuleAttributes: function(){
        var attributes = "";
        if(this.state.tabViewState === this.tabViewState.ATTRIBUTES_TAB) {
            var publicAttributes = this.getPublicModuleAttributes();
            if (publicAttributes.length > 0) {
                var attributeValues = publicAttributes.map(function (attribute) {
                    return <div key={attribute.attributeId} className={"udf-target module-attribute"}>
                        <div className={"input-label-item"}>
                            {attribute.attributeName}
                        </div>
                        <SkilltronUI.util.AppTag key={attribute.attributeId} title={attribute.attributeValue}
                                                ctrCls="skill-name"/>
                    </div>;
                });
                attributes = <div className={"col-xs-12 tags-targets discoverability-targets"}>
                    <div className={"learner-section-heading  heading-text"}>
                        {S.getLocaleText("skillDetailedView.creation.moduleSettings.attributesHeading")}
                    </div>
                    <div className={"attribute-values"}>
                        {attributeValues}
                    </div>
                </div>
            }
        }
        return attributes;
    },

    renderModuleType: function () {
        var moduleTypeInfo = this.getModuleTypeInfo();
        const { moduleData } = this.state;
        var toRender;
        if (moduleData.moduleTypeImageUrl) {
            toRender = (
                    <SkilltronUI.util.Tooltip message={moduleData.moocCourseProviderName} position={Skilltron.model.PositionTypes.TOP}
                                            ctrCls={"module-type mooc-type noleft-padding"}>
                        <div className="module-type-name mooc-provider-logo"
                             style={{backgroundImage: "url({0}".format(moduleData.moduleTypeImageUrl)}}/>
                    </SkilltronUI.util.Tooltip>);
        } else {
            toRender = (
                <div className={"module-type noleft-padding"}>
                    <AppIcon ctrCls="module-type-icon" iconCls={moduleTypeInfo.moduleTypeIconCls} isNewIcon={moduleTypeInfo.isNewIcon}/>
                    <div className="module-type-label">
                        {moduleTypeInfo.moduleTypeText}
                    </div>
                </div>);
        }
        return toRender;
    },

    renderInfoTabs: function () {
        const { moduleData,
                tabViewState,
                loadingLearners,
                totalAudienceCount,
                recommendations,
                classroomBatches = [] } = this.state;
        var userTabText = "{0}".format(S.getLocaleText("common.learners"));
        if (totalAudienceCount > 0 || !loadingLearners) {
            userTabText = "{0} ({1})".format(S.getLocaleText("common.learners"), totalAudienceCount);
        }
        var recommendationsCount = recommendations.similar.length + recommendations.sameTrack.length + recommendations.interesting.length;
        var isArtifact = moduleData.isArtifact();
        var isOjt = moduleData.isOJT();
        var tabs = [
            {
                iconCls: "",
                ctrCls: "description-tab",
                name: S.getLocaleText("exploreView.moduleDetailedPopup.tabs.descriptionTabText"),
                active: (tabViewState === this.tabViewState.DESCRIPTION_TAB),
                data: this.tabViewState.DESCRIPTION_TAB
            }];
        if (!isArtifact) {
            tabs = tabs.concat([
                {
                    iconCls: "",
                    ctrCls: "audience-tab",
                    name: userTabText,
                    active: (tabViewState === this.tabViewState.AUDIENCE_TAB),
                    data: this.tabViewState.AUDIENCE_TAB
                }
            ]);
            if(!isOjt){
                tabs.push({
                    iconCls: "",
                    ctrCls: "target-learners-tab",
                    name: S.getLocaleText("exploreView.moduleDetailedPopup.tabs.targetLanersTabText"),
                    active: (tabViewState === this.tabViewState.TARGET_LEARNERS_TAB),
                    data: this.tabViewState.TARGET_LEARNERS_TAB
                })
            }
        }
        if (moduleData.isSelfPaced()) {
            tabs.splice(2, 0, {
                iconCls: "",
                ctrCls: "activities-tab pre-read-module-tab",
                name: "{0} ({1})".format(S.getLocaleText("moduleDetailedView.modulepublish.preRequisiteModulesText"), moduleData.preRequisiteCount),
                active: (tabViewState === this.tabViewState.PRE_READ_MODULE_TAB),
                disabled: moduleData.preRequisiteCount === 0,
                data: this.tabViewState.PRE_READ_MODULE_TAB
            });
        }

        if (moduleData.isSelfPaced() || moduleData.isClassRoomModule()) {
            tabs.splice(1, 0, {
                iconCls: "",
                ctrCls: "activities-tab",
                name: S.getLocaleText("exploreView.moduleDetailedPopup.tabs.activitiesTabText"),
                active: (tabViewState === this.tabViewState.ACTIVITIES_TAB),
                data: this.tabViewState.ACTIVITIES_TAB
            });
        }

        if(!isArtifact && this.getPublicModuleAttributes().length > 0){
            tabs.splice(1, 0, {
                iconCls: "",
                ctrCls: "attributes-tab",
                name: S.getLocaleText("exploreView.moduleDetailedPopup.tabs.attributesTabText"),
                active: (tabViewState === this.tabViewState.ATTRIBUTES_TAB),
                data: this.tabViewState.ATTRIBUTES_TAB
            });
        }

        if (this.isRecommendationAvailable()) {
            tabs.splice(isArtifact ? tabs.length : -1, 0, {
                iconCls: "",
                ctrCls: "recommendations-tab",
                name: S.getLocaleText("exploreView.moduleDetailedPopup.tabs.recommendationsTabText").format(recommendationsCount),
                disabled: (recommendationsCount === 0),
                active: (tabViewState === this.tabViewState.RECOMMENDATION_TAB),
                data: this.tabViewState.RECOMMENDATION_TAB
            });
        }
        if (moduleData.isClassRoomModule()) {
            if (classroomBatches.length > 0) {
                tabs.push({
                    iconCls: "",
                    ctrCls: "classroom-batches-tab",
                    name: S.getLocaleText("common.batches"),
                    active: (tabViewState === this.tabViewState.CLASSROOM_BATCHES_TAB),
                    data: this.tabViewState.CLASSROOM_BATCHES_TAB
                })
            }
            if (this.props.userContext == Skilltron.app.AppHelper.UserContexts.LEARNER) {
                tabs.push({
                    iconCls: "",
                    ctrCls: "classroom-batches-tab",
                    name: S.getLocaleText("skillDetailedView.creation.instructorsheading"),
                    active: (tabViewState === this.tabViewState.CLASSROOM_INSTRUCTORS_TAB),
                    data: this.tabViewState.CLASSROOM_INSTRUCTORS_TAB
                })
            }
        }

        if(this.state.artifactAISummary?.aiGeneratedSummary) {
            tabs.push({
                iconCls: "",
                ctrCls: "ai-summary-tab",
                name: (
                    <div className='ai-summary-tab-title'>
                        <AppIcon isNewIcon={true} iconCls={'ai-icon'} ctrCls={'tab-ai-icon {0}'.format(tabViewState === this.tabViewState.AI_SUMMARY_TAB ? 'active' : '')}/>
                        <span>{S.getLocaleText("exploreView.moduleDetailedPopup.tabs.aiSummaryTabText")}</span>
                        <SkilltronUI.util.SlickImage ctrCls="feedback-item-icon-background"
                                                                 imageUrl={"Images/ai_summary_star.svg"}/>
                    </div>
                ),
                active: (tabViewState === this.tabViewState.AI_SUMMARY_TAB),
                data: this.tabViewState.AI_SUMMARY_TAB
            })
        }

        return (
            <TabbedComponent ctrCls="col-xs-12 classroom-sessions-tabs new-tabs-container" tabs={tabs}
                             onTabSelection={this.changeTab}/>);
    },

    changeTab: function (tabIndex, viewState) {
        this.setState({
            tabViewState: viewState
        }, function () {
            if (viewState === this.tabViewState.PRE_READ_MODULE_TAB) {
                this.getPreRequisiteModules();
            }
            if(viewState === this.tabViewState.AUDIENCE_TAB && this.state.totalAudienceCount === null){
                this.getModuleAudienceDetail();
            }
        });
    },

    openModule: function (batchId,e) {
        var {   moduleData,
                liveClassConfig = {} } = this.state;
        var {   userContext,
                isHostedModule,
                viewSource } = this.props;
        var {   moduleId,
                moduleType,
                hostedModuleInfo = null } = moduleData;

        Skilltron.app.AppHelper.hideUserAlert();
        switch (moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                if (moduleData.isLiveV2()) {
                    Skilltron.app.AppHelper.navigateToUrl("/module/disprzlive/join/{0}".format(moduleId));
                }
                else {
                    this.viewClass(parseInt(moduleId), liveClassConfig);
                }
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                if(moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM)
                {
                    localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.SELECTED_BATCH_ID, batchId);
                }
                this.props.onModuleOpen();
                if (userContext !== 0 && userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
                    var actionUrl = "/module/{0}".format(moduleId);
                    // Pretending this as Notification, to reuse the method to update the UserContext in AppContainer
                    Skilltron.app.AppHelper.fire("corporateflow:learnerNotificationClicked", new Skilltron.model.notification.NotificationEntity({
                        expectedUsercontext: Skilltron.app.AppHelper.UserContexts.LEARNER,
                        actionUrl: actionUrl
                    }));
                } else {
                    sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                    setTimeout(function () {
                        Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(moduleId));
                    }, 1000); // Not perfect
                }
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                if(hostedModuleInfo != null || isHostedModule){
                   sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                   Skilltron.app.AppHelper.navigateToUrl("/module/mooc/{0}".format(moduleId));
                }
                else{
                    Skilltron.app.AppHelper.getPartnerRedirectUrl(moduleId).then(mooc =>{
                        if (mooc?.partnerRedirectUrl) {
                            moduleData.partnerRedirectUrl = mooc.partnerRedirectUrl;
                        }
                        window.open(moduleData.partnerRedirectUrl);
                    });
                }
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT:
                this.props.onModuleOpen(moduleData, viewSource);
        }
    },

    viewClass: function (lessonId, liveClassConfig) {
        const { moduleData } = this.state;
        const { user } = this.props;
        var isExternalProvider = moduleData.isExternalProvider();
        if (moduleData.isSessionRecorded() && !moduleData.isSessionWithInScheduledDuration() && isExternalProvider) {
            if (moduleData.isZoomModule()) {
                Skilltron.app.AppHelper.navigateToUrl("/l/module/live/replay/{0}".format(moduleData.moduleId));
                return;
            }
            else {
                Skilltron.ui.skilldetail.LiveModuleOperationsHelper.viewCompletedClass(
                    lessonId, null, isExternalProvider);
            }
        }
        else {
            var learntronWindow = Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(
                lessonId, user, liveClassConfig, false, isExternalProvider);
            return learntronWindow;
        }
    },

    renderCompletionReport: function () {
        var completionRateText = "";
        const { moduleData } = this.state;
        const { completedLearnersCount:completedCount, allLearnersCount } = moduleData;
        if (moduleData.isSelfPaced()) {
            if (completedCount === 0) {
                completionRateText = S.getLocaleText("skillDetailedView.creation.noneCompleted");
            } else if (completedCount < allLearnersCount) {
                completionRateText = S.getLocaleText("skillDetailedView.creation.someCompleted").format(completedCount, allLearnersCount);
            } else {
                completionRateText = S.getLocaleText("skillDetailedView.creation.allCompleted").format(allLearnersCount);
            }
            return <div className={"completion-report text-center heading-text"}>{completionRateText}</div>;
        }
        return completionRateText;
    },

    renderLearnersList: function () {
        var toRender = "";
        const { moduleData,
                tabViewState,
                learners = [] } = this.state;

        if (tabViewState === this.tabViewState.AUDIENCE_TAB) {
            var learnersToRender = "";
            if(this.state.isLearnerLoading === false){
                if (learners.length > 0) {
                    var remainingLearnerText = "";
                    learnersToRender = (<div className={"learners-container {0}".format(moduleData.isSelfPaced() ? "col-xs-10": "")}>
                        <SkilltronUI.util.UserListingWidget
                            key={"list-confirmed-{0}".format(learners.length)}
                            ctrCls={"learners no-padding"}
                            userList={learners}/>
                        {remainingLearnerText}
                    </div>);
                }
                else{
                    learnersToRender = "";
                }
            }
            else{
                learnersToRender = (<div>
                    <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                               iconCls="icon-module2"
                                               displayMsg={S.getLocaleText("moduleExploration.detailedView.fetchingLearnersMsg")}/>;
                </div>)
            }
            toRender = (<div className={"learners-list"}>
                {learnersToRender}
                {this.renderCompletionReport()}
            </div>);
        }
        return toRender;
    },

    renderModuleBatches: function () {
        var toRender = "";
        const { tabViewState,
                classroomBatches= [],
                batchFetchDetails = {} } = this.state;
        if (tabViewState === this.tabViewState.CLASSROOM_BATCHES_TAB) {
            if(classroomBatches.length === 0 && !batchFetchDetails.isFetching)
            {
                const displayMsg = (batchFetchDetails?.searchText) ? S.getLocaleText("exploreView.moduleDetailedPopup.noSearchLabel") : S.getLocaleText("exploreView.moduleDetailedPopup.noBatchLabel");
                toRender = <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view module-batch-empty-view"
                iconCls="icon-activities"
                displayMsg={displayMsg}/>
            }else
            {
                toRender = this.renderBatchRecords()
            }
        }
        return toRender;
    },

    canRenderBatchEnrollButton (batch, isMultiBatchSupportEnabled = false) {
        const { classroomBatches ,
                enrolledBatchIds ,
                moduleData } = this.state;

        const completedBatches = classroomBatches?.reduce(
            (acc, b) => (b.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED) ? [...acc, b?.batchId] : acc
        , []);
        const isSelfEnrolledModule = isMultiBatchSupportEnabled
                                        && moduleData?.isComplete
                                        && moduleData?.enrollmentType === Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF;
        const isEnrolledBatchCompleted = enrolledBatchIds.length && completedBatches?.contains(batch?.batchId);

        return (!moduleData.isComplete || isSelfEnrolledModule || isEnrolledBatchCompleted) && !this.isModuleAuthor();
    },

    renderBatchRecords: function () {
        var batchRecords = [];
        var batches = this.state.classroomBatches;
        var batchDateFormat = "MMM D, Y hh:mm A";
        const iltFeatureCheck = this.props.user.getPlatformModuleConfiguration();
        const isMultiBatchSupportEnabled = iltFeatureCheck.toEnableMultiBatchSupportForLearners()
        batches.forEach(function (batch) {
            if (this.state.enrolledBatchIds.contains(batch.batchId)
                || batch.batchStatus !== Skilltron.model.skill.SkillModule.States.COMPLETED) {
                var batchDate = "", venue = "",location="",sessionCtrCls="",batchAttendanceCtr="",renderSessionAttendance=[];
                var attendanceStatus=this.getAttendanceStatus(batch);
                if(Array.isArray(attendanceStatus)){
                    var isHybridClassroomEnabled = this.props.user.isHybridClassroomEnabled();
                    attendanceStatus.forEach(function(session){
                        var ctrCls=session.sessionAttendance === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.PRESENT ?"present":session.sessionAttendance === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.ABSENT ? "absent" : "unmarked";
                        var joinNowButton = "";
                        if (isHybridClassroomEnabled) {
                            joinNowButton = this.getJoinNowLinkForSession(session, batch)
                        }

                        renderSessionAttendance.push(
                            <div className="session-card">
                                <div className="card-header">
                                    <div className="session-name" title={session.sessionName}><b>{session.sessionName}</b></div>
                                    <div className={"session-attendance {0}".format(ctrCls)}>{session.sessionAttendance === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.PRESENT ? S.getLocaleText("common.presentLabel") : session.sessionAttendance === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.ABSENT ? S.getLocaleText("common.absentLabel"):S.getLocaleText("common.unmarkedLabel")}</div>
                                </div>
                                <div className="session-start-date session-date">{S.getLocaleText("common.from")} : {moment(session.sessionStartDate).format(batchDateFormat)}</div>
                                <div className="session-date"><span>{S.getLocaleText("common.to")}</span>: {moment(session.sessionEndDate).format(batchDateFormat)}</div>
                                {joinNowButton}
                            </div>
                        );
                    }, this);
                    renderSessionAttendance=this.state.showAllSessions?renderSessionAttendance:renderSessionAttendance.slice(0,4);
                }
                else{
                    batchAttendanceCtr = attendanceStatus === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.PRESENT ? "present" : attendanceStatus === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.ABSENT ? "absent" : "unmarked";
                }
                if(this.state.showAllSessions){
                    sessionCtrCls="rotate180";
                }
                if (batch.batchStartDate !== "" && batch.batchEndDate !== "") {
                    var startDate = moment(batch.batchStartDate);
                    var endDate = moment(batch.batchEndDate);
                    if (startDate.isSame(endDate)) {
                        batchDate = startDate.format(batchDateFormat);
                    } else {
                        batchDate = "{0} to {1}".format(startDate.format(batchDateFormat), endDate.format(batchDateFormat));
                    }
                } else {
                    batchDate = S.getLocaleText("exploreView.moduleDetailedPopup.dateToBeAnnounced");
                }
                var batchMeta = JSON.parse(batch.batchMetaData);
                var isLocationAvailable = (batchMeta.location && Object.keys(batchMeta.location).length > 0 && (batchMeta.location.locationName !== ""
                && batchMeta.location.locationName !== null));
                venue = (batchMeta.venue !== "") ? batchMeta.venue : S.getLocaleText("exploreView.moduleDetailedPopup.venueToBeAnnounced");
                location = isLocationAvailable ? batchMeta.location.locationName : S.getLocaleText("exploreView.moduleDetailedPopup.geolocationNotProvided");
                var moduleEnrollmentInfoTxt = "";

                if (parseInt(batch.costperlearner) > 10000 && (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa")) {
                    moduleEnrollmentInfoTxt = S.getLocaleText("exploreView.moduleDetailedPopup.moduleEnrollmentMessage");
                }

                if (batch.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT) {
                    moduleEnrollmentInfoTxt = S.getLocaleText("exploreView.moduleDetailedPopup.yetToFinalize");
                    if (this.state.moduleData.batchInfo && (this.state.moduleData.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT && this.state.enrolledBatchIds.length > 0 && this.state.enrolledBatchIds.contains(batch.batchId))) {
                        moduleEnrollmentInfoTxt = S.getLocaleText("exploreView.moduleDetailedPopup.draftConfirmation");
                    }
                }
                var moduleEnrollmentInfo = moduleEnrollmentInfoTxt!==""?<div className="skill-enrollment-info module-enrollment-info">
                    <SkilltronUI.util.Tooltip message={moduleEnrollmentInfoTxt} position={"left"} ctrCls={"achiever-tooltip default-cursor"}>
                        <AppIcon iconCls={"icon-info"} ctrCls={"info-icon"} />
                    </SkilltronUI.util.Tooltip>
                </div>:null;

                var registrationClosingDate = "";
                if ((batch.batchStatus !== Skilltron.model.skill.SkillModule.States.DRAFT) && batchMeta.registrationClosingDate) {
                    registrationClosingDate = <div className={"venue-detail"}>
                        <span
                            className={"location-label"}>{S.getLocaleText("exploreView.moduleDetailedPopup.registrationcloselabel")}</span>
                        <div
                            className={"location"}>{moment(batchMeta.registrationClosingDate).format(batchDateFormat)}</div>
                    </div>;
                }
                var batchInformation = <div className="batch-container pending-course-item" key={batch.batchId}>
                    <div className={"batch-record"}>
                        <div className={"batch-info"}>
                            <div className={"batch-name"}>
                                {batch.batchName}
                                {(!Array.isArray(attendanceStatus)&&attendanceStatus!==3)&&<span className={"batch-attendance {0}".format(batchAttendanceCtr)}>{attendanceStatus === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.PRESENT ? S.getLocaleText("common.presentLabel") : attendanceStatus === Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.ABSENT ? S.getLocaleText("common.absentLabel") : S.getLocaleText("common.unmarkedLabel")}</span>}
                            </div>
                            {(batch.batchStatus !== Skilltron.model.skill.SkillModule.States.DRAFT) &&
                            <div className={"venue-detail"}>
                                <div className={"batch-date"}>{batchDate}</div>
                            </div>}
                            {(batch.batchStatus !== Skilltron.model.skill.SkillModule.States.DRAFT) &&
                            <div className={"venue-detail"}>
                                <div className="venue-icon">
                                    <AppIcon iconCls="icon-venue" isNewIcon={true} />
                                </div>
                                <div className={"venue"}>{venue}</div>
                                {batchMeta.venue !== "" && <div className={"venue-copy-wrapper"} onClick={()=>this.copyVenue(venue)}>
                                <AppButton  buttonCls={"venue-copy-icon"}
                                            tooltipText={S.getLocaleText("exploreView.moduleDetailedPopup.copyVenue")}
                                             buttonIconCls="icon-run-in-bg"/>
                                           </div>}
                            </div>
                            }
                            {(batch.batchStatus !== Skilltron.model.skill.SkillModule.States.DRAFT) &&
                            <div className={"batch-location-detail"}>
                                <div className="location-icon">
                                    <AppIcon iconCls="icon-geolocation" isNewIcon={true} />
                                </div>
                                <div className={"location"}>{location}</div>
                                {(isLocationAvailable && this.props.user.isGoogleApiEnabled()) && <div onClick={this.showLocation.bind(null, batchMeta.location)} className="location-marker"><AppIcon iconCls="icon-geomarker" isNewIcon={true} /></div>}
                            </div>
                            }
                        </div>
                        <div className={"enroll-button-container"}>
                            {this.canRenderBatchEnrollButton(batch, isMultiBatchSupportEnabled) ? this.renderBatchEnrollButton(batch, isMultiBatchSupportEnabled) : ""}
                            <div className="registration-info">
                                {registrationClosingDate}
                                {moduleEnrollmentInfo}
                            </div>
                        </div>
                    </div>
                    {Array.isArray(attendanceStatus)&&<div className="session-header">{S.getLocaleText("exploreView.moduleDetailedPopup.sessionsUnderBatch")}</div>}
                    <div className="session-attendance">
                        {renderSessionAttendance}
                        {(Array.isArray(attendanceStatus)&&attendanceStatus.length>4)&&<div className={"session-dropdown {0}".format(sessionCtrCls)} onClick={this.showSessions}>
                                <AppIcon iconCls="icon-dropdown" ctrCls="drag-icon"/>
                            </div>}
                    </div>
                </div>;
                if (batch.isNominationBatch) {
                    batchInformation = <div className="batch-container pending-course-item">
                    <div className={"batch-record"} key={batch.batchId}>
                        <div className={"batch-info"}>
                            <div className={"batch-name"}>
                                {batch.batchName}
                            </div>
                        </div>
                        <div className={"enroll-button-container"}>
                            {!this.state.moduleData.isComplete && !this.isModuleAuthor() ? this.renderBatchEnrollButton(batch, isMultiBatchSupportEnabled) : ""}
                            <div className="registration-info">
                                {registrationClosingDate}
                                {batchMeta.registrationClosingDate &&
                                    <div className="skill-enrollment-info module-enrollment-info">
                                        <SkilltronUI.util.Tooltip message={S.getLocaleText("exploreView.moduleDetailedPopup.registerYourself")} position={"left"} ctrCls={"achiever-tooltip default-cursor"}>
                                            <AppIcon iconCls={"icon-info"} ctrCls={"info-icon"} />
                                        </SkilltronUI.util.Tooltip>
                                    </div>
                                }
                            </div>
                        </div>
                    </div>
                </div>;
                }
                batchRecords.push(batchInformation);
            }
        }, this);

        return (<div className={"col-xs-12 no-padding batches-content"}>
            {batchRecords}
            {this.state.batchFetchDetails.isFetching ? <SkilltronUI.util.LoadingMore/>:""}
        </div>);
    },

    copyVenue: function(venue){
      copyToClipboard(venue);
      this.setState({
        displayTransientCopiedMessage: true,
        isVenueCopied: true
    }, function () {
        var me = this;
        setTimeout(function () {
            me.setState({
                displayTransientCopiedMessage: false,
                isVenueCopied: false
            });
        }, 3000);
    });
    },
    
    joinGameinarSession:function (session){
        var sessionObject = new Skilltron.model.skill.ClassRoomSession(Object.assign({},session));
        if (sessionObject.isGameinarSession()) {
            Skilltron.app.AppHelper.navigateToUrl("/l/classroom/gameinar/join/{0}".format(session.liveProviderDetail.providerMeetingId));
            Skilltron.app.AppHelper.hideUserAlert();
        }else if(sessionObject.isDelegatedMsSession() || sessionObject.isGMeetSession()){
            if (session.joinUrl) {
                window.open(session.joinUrl);
            } else {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.creation.participantJoinLinkAlert")
                });
            }
        } else {
            if (this.props.user.email) {
                if (session.joinUrl) {
                    window.open(session.joinUrl);
                    Skilltron.app.AppHelper.hideUserAlert();
                }}
            else {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.creation.participantEmailAlert")
                });
            }
        }
    },
    getAttendanceStatus:function(batch){
        var currentUserId=this.props.user.userId;
        var iltBatchSessions=batch.iltBatchSessions;
        var batchAttendanceStatus=3;//No need to show batch attendance
        var sessionAttendance=[];
        var currentUser=batch.batchParticipants.find(function (participant) {
            return participant.participantId===currentUserId;
        });
        if(currentUser && moment(batch.batchStartDate).isBefore(moment())){
            var userAttendanceLog=JSON.parse(currentUser.participationLog);
            if(iltBatchSessions && iltBatchSessions.length>0){
                var sessionDetails={};
                userAttendanceLog=this.getAttendanceDetails(userAttendanceLog,batch.batchId);
                if(userAttendanceLog && userAttendanceLog.length > 0){
                    userAttendanceLog.forEach(function(participationLog){
                        sessionDetails=this.getSessionDetails(batch,participationLog.sessionId);
                        sessionDetails["sessionAttendance"]=participationLog.attendance;
                        sessionAttendance.push(sessionDetails);
                    },this);
                    iltBatchSessions.forEach(function(session){
                        var isSessionAttendanceAvailable = sessionAttendance.findIndex((sessionRecord)=>sessionRecord.sessionId === session.moduleSessionRecordId);
                        if(isSessionAttendanceAvailable === -1){
                            sessionDetails={
                                sessionName:session.sessionName,
                                sessionStartDate:session.sessionStartDate,
                                sessionEndDate:session.sessionEndDate,
                                liveProviderDetail:session.liveProviderDetail,
                                joinUrl: session.joinUrl,
                                sessionAttendance: Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.UNMARKED
                            };
                            sessionAttendance.push(sessionDetails);
                        }
                    });
                }
                else{
                    iltBatchSessions.forEach(function(session){
                        sessionDetails={
                            sessionName:session.sessionName,
                            sessionStartDate:session.sessionStartDate,
                            sessionEndDate:session.sessionEndDate,
                            liveProviderDetail:session.liveProviderDetail,
                            joinUrl: session.joinUrl,
                            sessionAttendance: Skilltron.model.skill.ModuleBatch.ParticipantAttendanceStatus.UNMARKED
                        };
                        sessionAttendance.push(sessionDetails);
                    });
                }
            }
            else{
                batchAttendanceStatus=this.getAttendanceDetailsForBatch(userAttendanceLog,batch.batchId);
            }
        }
        return sessionAttendance.length>0 ? sessionAttendance : batchAttendanceStatus;
    },

    getSessionDetails:function(batch,sessionId){
        var sessionDetails={};
        batch.iltBatchSessions.forEach(function(iltSession){
            if(iltSession.moduleSessionRecordId===sessionId){
                sessionDetails={
                    sessionId:iltSession.moduleSessionRecordId,
                    sessionName:iltSession.sessionName,
                    sessionStartDate:moment(iltSession.sessionStartDate),
                    liveProviderDetail:iltSession.liveProviderDetail,
                    joinUrl: iltSession.joinUrl,
                    sessionEndDate:moment(iltSession.sessionEndDate)
                };
            }
        });
        return sessionDetails;
    },

    getAttendanceDetails:function(participantLog,batchId){
        var attendanceDetails=participantLog.sessionParticipationLog;
        if(participantLog.additionalParticipationLogs.length>0){
            var participant=participantLog.additionalParticipationLogs.find(function(participant){
                return participant.batchId===batchId;
            },this);
            if(participant){
                return participant.sessionParticipationLog;
            }
        }
        return attendanceDetails;
    },

    getAttendanceDetailsForBatch:function(participantLog,batchId){
        var attendance;
        if(participantLog.batchId === batchId){
            attendance = participantLog.attendance;
        }
        else{
            if(participantLog.additionalParticipationLogs.length>0){
                attendance = participantLog.additionalParticipationLogs.find(batch=>batch.batchId === batchId).attendance;
            }
        }
        return attendance;
    },

    showSessions:function(){
        this.setState({
            showAllSessions:!this.state.showAllSessions
        });
    },

    renderBatchEnrollButton: function (batch, isMultiBatchSupportEnabled = true) {
        const {batchIdInAction = 0} = this.state;
        var isEnrollingThisBatch = (this.state.batchToEnroll === batch.batchId);
        var batchId = this.state.moduleData.batchInfo ? this.state.moduleData.batchInfo.batchId : 0;
        var confirmedParticipants = batch.getParticipantsInMode(Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED);
        var waitlistedParticipants = batch.getParticipantsInMode(Skilltron.model.skill.SkillModule.ParticipantMode.WAITING);
        var isOnlyWaitListAvailable = (batch.availableEnrollmentMode === Skilltron.model.skill.SkillModule.ParticipantMode.WAITING);
        var clickMethod = this.state.moduleData.isEnrolledInSkill ? this.checkForApprovalAndEnrollToModule : this.enrollToNewSkill;
        if (this.state.enrollStatus !== this.enrollStatus.COMPLETED && this.state.moduleData.modulePrice > 0) // Not Enrolled and priced
        {
            clickMethod = this.showWalletDetail.bind(this, clickMethod, batch.batchId);
        }
        var buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.enrollNowLabel");
        var btnCls = "available";
        var disabled = this.state.enrollStatus === this.enrollStatus.ENROLLING_ON_SERVER_SIDE;
        let registrationClosed=false;
        let isApprovalPending = false;
        if (batch.isNominationBatch) {
            buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.registerYourselfLabel");
            if (this.state.enrolledBatchIds.contains(batch.batchId)) {
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.nominated");
                btnCls = "closed";
                clickMethod = Utils.emptyFn;
            }else
            {
                registrationClosed = this.state.moduleData.isEnrolledAlready;
            }
            if ((this.state.enrollStatus === this.enrollStatus.ENROLLING_ON_SERVER_SIDE || this.state.enrollStatus === this.enrollStatus.ENROLLING_TO_NEW_SKILL) && isEnrollingThisBatch) {
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait");
                btnCls = "closed";
                clickMethod = Utils.emptyFn;
            }
            if ((batch.registrationClosingDate !== "" && moment(batch.registrationClosingDate).isBefore(moment())) || (batch.waitlistCapacity > 0 && batch.waitlistCapacity <= waitlistedParticipants.length)) {
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.nominationsClosed");
                btnCls = "closed";
                clickMethod = Utils.emptyFn;
                registrationClosed= true;
            }
        }
        else
        {

        if ((batch.availableEnrollmentMode === 0) || (batch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED) ||
            (!isOnlyWaitListAvailable && (batch.capacity > 0 && batch.capacity <= confirmedParticipants.length)
                && (!batch.allowWaitList || (batch.allowWaitList && (batch.waitlistCapacity > 0 && batch.waitlistCapacity <= waitlistedParticipants.length)))) ||
            (isOnlyWaitListAvailable && (batch.waitlistCapacity > 0 && batch.waitlistCapacity <= waitlistedParticipants.length))) {
            buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.resistrationsClosed");
            btnCls = "closed";
            clickMethod = Utils.emptyFn;
            registrationClosed= true;
        } else if ((isOnlyWaitListAvailable || (!isOnlyWaitListAvailable
                && ((batch.capacity > 0 && batch.capacity <= confirmedParticipants.length) && (batch.allowWaitList && (batch.waitlistCapacity === 0 ||
                    (batch.waitlistCapacity > 0 && batch.waitlistCapacity > waitlistedParticipants.length)))))
            && (batch.registrationClosingDate !== "" && moment(batch.registrationClosingDate).isAfter(moment())))) {
            btnCls = "waitlist";
            clickMethod = this.state.moduleData.isEnrolledInSkill ? this.checkForApprovalAndEnrollToModule : this.enrollToNewSkill;
            if (this.state.enrollStatus !==  this.enrollStatus.COMPLETED && this.state.moduleData.modulePrice > 0) // Not Enrolled and priced
            {
                clickMethod = this.showWalletDetail.bind(this, clickMethod, batch.batchId);
            }
            buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.waitlistyourself");
        } else if ((batch.registrationClosingDate !== "" && moment(batch.registrationClosingDate).isBefore(moment())) || !this.props.isExploreView && isOnlyWaitListAvailable) {
            buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.resistrationsClosed");
            btnCls = "closed";
            clickMethod = Utils.emptyFn;
            registrationClosed= true;
        }
        if (this.state.enrolledBatchIds.length > 0 && this.state.enrolledBatchIds.contains(batch.batchId)) {
            batch.isEnrolled = true;
            if (this.state.moduleData.audienceMeta) {
                var audienceMeta = Skilltron.model.skill.ClassRoomParticipant.getBatchAudienceMeta(this.state.moduleData.audienceMeta, batch.batchId);
                if (audienceMeta?.participantMode === Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED) {
                    if (isOnlyWaitListAvailable && !this.state.enrolledBatchIds.contains(batchId)) {
                        buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.enrolledasWaitlisted");
                        btnCls = "closed";
                        clickMethod = Utils.emptyFn;
                    } else {
                        buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.learnNowLabel");
                        btnCls = "available";
                        clickMethod = this.openModule.bind(this,batch.batchId);
                    }
                } else if (!this.state.enrolledBatchIds.contains(batchId)) {
                    if (isOnlyWaitListAvailable) {
                        buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.enrolledasWaitlisted");
                        btnCls = "closed";
                        clickMethod = Utils.emptyFn;
                    } else {
                        buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.learnNowLabel");
                        btnCls = "available";
                        clickMethod = this.openModule.bind(this,batch.batchId);
                    }
                } else {
                    buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.enrolledasWaitlisted");
                    btnCls = "closed";
                    clickMethod = Utils.emptyFn;
                }
            } else {
                if (isOnlyWaitListAvailable) {
                    buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.enrolledasWaitlisted");
                    btnCls = "closed";
                    clickMethod = Utils.emptyFn;
                } else {
                    buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.learnNowLabel");
                    btnCls = "available";
                    clickMethod = this.openModule.bind(this,batch.batchId);
                }
            }
        } else {
            if (isOnlyWaitListAvailable) {
                btnCls = "waitlist";
                clickMethod = this.state.moduleData.isEnrolledInSkill ? this.checkForApprovalAndEnrollToModule : this.enrollToNewSkill;
                if (this.state.enrollStatus !== this.enrollStatus.COMPLETED && this.state.moduleData.modulePrice > 0) // Not Enrolled and priced
                {
                    clickMethod = this.showWalletDetail.bind(this, clickMethod, batch.batchId);
                }
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.waitlistyourself");
            }
            if(batch.isApprovalPending){
                buttonText = S.getLocaleText("admin.proctoredApprovalView.pendingApproval");
                btnCls = "closed";
                isApprovalPending = true
            }
            if (batch.registrationClosingDate !== "" && moment(batch.registrationClosingDate).isBefore(moment())) {
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.resistrationsClosed");
                btnCls = "closed";
                clickMethod = Utils.emptyFn;
                registrationClosed= true;
                isApprovalPending = false;
            }
            if (this.state.enrollStatus === this.enrollStatus.ENROLLING_ON_SERVER_SIDE && isEnrollingThisBatch) {
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.enrolling");
                btnCls = "closed";
                clickMethod = Utils.emptyFn;
                isApprovalPending = false;
            }
            if (this.state.enrollStatus === this.enrollStatus.ENROLLING_TO_NEW_SKILL && isEnrollingThisBatch) {
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait");
                btnCls = "closed";
                clickMethod = Utils.emptyFn;
                isApprovalPending = false;
            }
            if (this.state.enrollStatus === this.enrollStatus.COMPLETED && isEnrollingThisBatch) {
                isApprovalPending = false;
                if (batch.batchStartDate !== "" && batch.batchEndDate !== "") {
                    buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.learnNowLabel");
                    btnCls = "available";
                    clickMethod = this.openModule.bind(this,batch.batchId);
                    if (isOnlyWaitListAvailable) {
                        buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.enrolledasWaitlisted");
                        btnCls = "closed";
                        clickMethod = Utils.emptyFn;
                    }
                } else {
                    buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.enrolledasWaitlisted");
                    btnCls = "closed";
                    clickMethod = Utils.emptyFn;
                }
            }
        }

        if (this.props.user.userId !== this.state.moduleData.authorUserId && this.state.enrolledBatchIds.length > 0) {
            var isModuleSelfEnrollable = this.state.moduleData.discoverabilityData.isSelfEnrollmentAllowed;

            //All batches under module is enrollable only if module is self-enrolled and "Allow-self-enroll" setting is enabled
            //Journey check allows  to enable "Enroll btn" for all batches in jounrneyMode only if learner and module is mapped to journey
            if(this.props.isJourneyMode && this.props.journeyEnrollmentType === Skilltron.model.Journey.EnrollmentType.SELF){
                isModuleSelfEnrollable = true;
            }

            var learnerModuleObject = new Skilltron.model.skill.LearnerSkillModule(this.state.moduleData);
            let cannotChangeBatch = false;
            if(!isMultiBatchSupportEnabled)
            {
                //self enrollment is not allowed when
               //the user is push enrolled in the batch
               cannotChangeBatch = this.canSelfenroll();
            }
            else{
            // User cannot change batch
            // if the module is not self enrollable
            // or if the user push enrolled and Present in the batch
            // or if the user Self enrolled and present in the batch
             cannotChangeBatch = !isModuleSelfEnrollable
                // Push enrolled and Batch Not completed OR User Present in Module
                || (!this.state.moduleData.isUserSelfEnrolledToModule() && ((this.state.moduleData.batchInfo && this.state.moduleData.batchInfo.batchStatus !== Skilltron.model.skill.SkillModule.States.COMPLETED) || learnerModuleObject.isUserPresentInModule()))
                // Self enrolled and Present
               || ((this.state.moduleData.isUserSelfEnrolledToModule() && learnerModuleObject.isUserPresentInModule()) || learnerModuleObject.isUserPresentInModule())
            }

            var isNominated = false;
            if (this.state.moduleData.batchInfo && this.state.moduleData.batchInfo.batchMetaData) {
                var batchMetaObject = JSON.parse(this.state.moduleData.batchInfo.batchMetaData);
                isNominated = batchMetaObject.isNominationBatch;
            }
            if ((!isNominated && (cannotChangeBatch && !this.state.enrolledBatchIds.contains(batch.batchId))) || batch.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT) {
                btnCls += " hide";
            }
            if (this.state.moduleData.batchInfo && this.state.moduleData.batchInfo.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT) {
                btnCls += " hide";
            }
        } else if (batch.batchStatus === Skilltron.model.skill.SkillModule.States.DRAFT) {
            btnCls += " hide";
        }

        if (clickMethod !== Utils.emptyFn && clickMethod !== this.openModule) {
            clickMethod = this.checkForPreEnrollCriteria(clickMethod, batch);
        }
    }

        //should work fine for both nomination and actual batch
        if(this.state.enrollStatus === this.enrollStatus.RAISE_APPROVAL_REQUEST && batchIdInAction == batch.batchId){
            buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait");
            btnCls += "closed";
            clickMethod = Utils.emptyFn;
            isApprovalPending = false;
            disabled = true;
        }

        var seatsAvailableText = this.getSeatsAvailabilityOfBatch(batch);
        if(this.props.hideEnrollBtn){
            btnCls += " hide";
        }
         // if multibatchSupport is disabled and User marked present in the batch
        var iltFeatureCheck = this.props.user.getPlatformModuleConfiguration();
        let enrollmentNotallowed =  (!(iltFeatureCheck.toEnableMultiBatchSupportForLearners()) && learnerModuleObject?.isUserPresentInModule(batch.batchId));
        disabled = disabled || isApprovalPending || (registrationClosed && (!this.state.enrolledBatchIds.contains(batch.batchId)));
        let tooltipText = enrollmentNotallowed ? S.getLocaleText("skillsView.errorMessage.enrollError") : "";
        return (<div className={"enroll-panel"}>
            <div className={"enroll-main-btn-container"}>
                <AppButton
                    buttonLabel={buttonText}
                    disabled={disabled}
                    buttonCls={"enroll-button action " + btnCls}
                    clickHandler={clickMethod}
                    buttonData={batch.batchId}
                    tooltipText={tooltipText}/>
                {this.props.user.hasReportees()
                    && (batch.canEnroll() || batch.canUnEnroll())
                    && this.checkAndRenderEnrollReporteesButton(batch.batchId)}
            </div>
            {seatsAvailableText}
        </div>);
    },

    getSeatsAvailabilityOfBatch: function (batch) {
        var availableSeatsElement = "", availableSeatsText = "", availabilityLabel =
            <div className={"seats-available-label"}>
                {S.getLocaleText("exploreView.moduleDetailedPopup.seatsavailablelabel")}
            </div>
        var waitListlabel = "";
        var onlyWaitListedEnrollmentAvailable = (batch.availableEnrollmentMode === Skilltron.model.skill.SkillModule.ParticipantMode.WAITING);
        var isRegistrationDatePassed = (batch.registrationClosingDate !== "" && moment(batch.registrationClosingDate).isBefore(moment()));
        if (batch.isBatchIsNominationBatch()) {
            return availableSeatsText;
        }

        const isUnlimitedWaitlist = batch.waitlistSeatsCount ===  -1;
        const isUnlimitedCapacity = batch.availableSeatsCount === -1;

        if (isRegistrationDatePassed) {
            availabilityLabel = "";
            availableSeatsText = S.getLocaleText("exploreView.moduleDetailedPopup.noseatslabel");
        } else{
            // AvailabilityLabel
            availabilityLabel = onlyWaitListedEnrollmentAvailable
                                ? <div className={"seats-available-label"}>
                                    {S.getLocaleText("exploreView.moduleDetailedPopup.seatsheadinglabel")}
                                    </div>
                                : availabilityLabel;
            // Clear AvailabilityLabel
            availabilityLabel = batch.availableSeatsCount === 0 && batch.waitlistSeatsCount === 0 ?  "" : availabilityLabel;
            // Waitlist lable
            waitListlabel = isUnlimitedWaitlist ? " | {0}: {1}".format(S.getLocaleText("exploreView.moduleDetailedPopup.seatswaitlist"), S.getLocaleText("skillDetailedView.creation.unlimitedlabel"))
                            : batch.waitlistSeatsCount > 0
                                ? " | {0}: {1}".format(S.getLocaleText("exploreView.moduleDetailedPopup.seatswaitlist"), (batch.waitlistSeatsCount))
                                : "";
            // available SeatsText
            var unlimitedLabel = isUnlimitedCapacity && !onlyWaitListedEnrollmentAvailable
                                    ? S.getLocaleText("skillDetailedView.creation.unlimitedlabel") : "";
            availableSeatsText = unlimitedLabel;
            availableSeatsText = onlyWaitListedEnrollmentAvailable
                                    ? batch.allowedEnrollmentType === 1
                                        ? S.getLocaleText("exploreView.moduleDetailedPopup.seatspendingallocation")
                                        : S.getLocaleText("exploreView.moduleDetailedPopup.seatsfull")
                                    : batch.capacity > 0
                                        ? batch.availableSeatsCount > 0
                                            ? batch.availableSeatsCount
                                            : batch.allowWaitlist
                                                ? S.getLocaleText("exploreView.moduleDetailedPopup.seatsfull")
                                                : availableSeatsText
                                        : availableSeatsText;
            availableSeatsText = availabilityLabel === ""
                                    ? S.getLocaleText("exploreView.moduleDetailedPopup.noseatslabel")
                                    : availableSeatsText;

        }
        var hintMsg = "";
        if (availableSeatsText !== "") {
            hintMsg = <div className={"hint-txt"}>
                <SkilltronUI.util.Tooltip message={S.getLocaleText("exploreView.moduleDetailedPopup.seatsavailabilityhint")} position={"left"} ctrCls={"achiever-tooltip default-cursor"}>
                    <AppIcon iconCls={"icon-info"} ctrCls={"info-icon"} />
                </SkilltronUI.util.Tooltip>
            </div>;
        }
        if (availableSeatsText !== "") {
            availableSeatsElement = <div className={"available-seats-count"}>
                <div className={"availability-count-container"}>
                    {availabilityLabel}
                    {availableSeatsText}
                    {waitListlabel}
                    {hintMsg}
                </div>
            </div>
        }
        return availableSeatsElement;
    },

    showLocation: function (location) {
        this.setState({
            viewState: this.viewState.GEO_LOCATION,
            batchLocation:location
        });
    },

    canSelfenroll: function()
    {
        let moduleBatches = this.state.classroomBatches;
        let enrolledBatches = this.state.enrolledBatchIds;
        let filteredBatches = moduleBatches?.filter(batch =>
            enrolledBatches?.includes(batch.batchId)
          );

        let participantRecords = [];
        filteredBatches?.forEach(batch => {
            const matchedParticipants = batch.batchParticipants.filter(participant =>
            participant.participantId === this.props.user.userId
            );
            participantRecords.push(...matchedParticipants);
        });

        let isPushEnrolled = participantRecords?.some(function (participant) {
            return participant.enrollmentType === Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH
        });
        
        return isPushEnrolled;
    },

    isActivitySelected: function (activityId) {
        var isActivitySelected = this.state.selectedActivityCollection.find(function (data) {
            return data.activityId === activityId
        });
        return !!isActivitySelected;
    },

    renderActivities: function () {
        var toRender = "";
        if (this.state.tabViewState === this.tabViewState.ACTIVITIES_TAB) {
            if (this.state.moduleData.isSelfPaced()) {
                if (this.state.loadingActivities) {
                    toRender = <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                               iconCls="icon-activities"
                                                               displayMsg={S.getLocaleText("moduleDetailedView.listing.infoFetchInProgress")}/>;
                } else {
                    var activityListing = [];
                    var activitiesToRender = [];
                    this.state.activities.forEach(function (activity) {
                        var groupIndex = activitiesToRender.findIndex(function (activityToRender) {
                            return activityToRender.groupId === activity.groupId;
                        });
                        if (groupIndex === -1 || activity.groupId === 0) {
                            activitiesToRender.push(activity);
                        }
                    });
                    activitiesToRender.forEach(function (activityData, i) {
                        var key = "activity-{0}".format(activityData.activityId);
                        activityListing.push(
                            <SkilltronUI.view.module.LearnerActivityItemDisplay canAccess={false} key={key}
                                                                                isSelectable={this.props.toAllowActivitySelection}
                                                                                isConciseView={true}
                                                                                isActivitySelected={this.isActivitySelected(activityData.activityId)}
                                                                                onActivitySelection={this.onSelectOrClearActivities}
                                                                                activityData={activityData}/>
                        );
                    }, this);
                    toRender = <div className={"activities-list-container"}>
                        <ul className={"activities-list"}>
                            {activityListing}
                        </ul>
                    </div>;
                }
            } else if (this.state.moduleData.isClassRoomModule()) {
                toRender = <div className={"activities-list-container"}>
                    {/* For Pre-reads*/}
                    {this.renderClassRoomSectionActivities(Skilltron.model.Activity.ActivityMappingTypes.NORMAL)}
                    {this.renderClassRoomSectionActivities(Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE)}
                    {this.renderClassRoomSectionActivities(Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL)}
                    {this.renderClassRoomSectionActivities(Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE)}
                </div>
            }
        }
        return toRender;
    },

    renderPreRequisiteModuleTabContent: function () {
        var toRender = "";
        if (this.state.tabViewState === this.tabViewState.PRE_READ_MODULE_TAB) {
            if (this.state.loadingPreRequisites) {
                toRender = <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                           iconCls="icon-activities"
                                                           displayMsg={S.getLocaleText("skillDetailedView.liveModuleItem.fetchingLabel")}/>;
            } else {
                if (this.state.preRequisites.length > 0) {
                    toRender = <div className={"activities-list-container"}>
                        <ul className={"activities-list pre-read-module-list-container"}>
                            {this.renderPreRequisiteModules()}
                        </ul>
                    </div>
                } else {
                    toRender = <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12 module-detail-empty-view"
                                                               iconCls="icon-activities"
                                                               displayMsg={S.getLocaleText("moduleDetailedView.listing.noprereqlabel")}/>;
                }
            }
        }
        return toRender;
    },

    renderPreRequisiteModules: function () {
        var moduleItems = this.state.preRequisites.map(function (preReadModule) {
            var isExternalProvider = preReadModule.isExternalProvider();
            return <SkilltronUI.view.corporate.ModuleListItem user={this.props.user}
                                                              showModuleImage={true}
                                                              userContext={this.props.userContext}
                                                              moduleData={preReadModule}
                                                              renderLoadingItem={false}
                                                              isDueDateNeeded={true}
                                                              isStatusInfoNeeded={true}
                                                              canAccessModule={true}
                                                              isProgressBarNeeded={true}
                                                              isTypeDurationNeeded={true}
                                                              isExternalProvider={isExternalProvider}
                                                              key={preReadModule.moduleId}/>
        }, this);
        return moduleItems;
    },

    getFilteredActivityCollection: function (toClear) {
        return this.state.selectedActivityCollection.filter(function (activity) {
            var activityIndex = this.state.activities.findIndex(function (data) {
                return data.activityId === activity.activityId
            });
            return toClear === true ? activityIndex === -1 : activityIndex !== -1;
        }, this);
    },

    onSelectOrClearActivities: function (activityData, toClearAll) {
        var selectedActivityData = activityData;
        var selectedActivityCollection = this.state.selectedActivityCollection;
        if (toClearAll === true) {
            selectedActivityCollection = this.getFilteredActivityCollection(true);
        }
        else {
            if(!this.props.toAllowActivitySelection){
                var canAccess= this.canOpenActivityDetail(selectedActivityData.mappingType);
                if(canAccess){
                    Skilltron.app.AppHelper.hideUserAlert();
                    if(this.props.isHostedModule){
                        Skilltron.app.AppHelper.navigateToUrl("/module/mooc/{0}/{1}".format(this.state.moduleData.moduleId, selectedActivityData.activityId), true);
                    }
                    else{
                     Skilltron.app.AppHelper.navigateToUrl("/module/{0}/{1}".format(this.state.moduleData.moduleId, selectedActivityData.activityId), true);
                    }
                }
            }
            else{
                selectedActivityData.moduleId = this.state.moduleData.moduleId;
                var alreadySelectedIndex = selectedActivityCollection.findIndex(function (data) {
                    return data.activityId === selectedActivityData.activityId
                });
                if (alreadySelectedIndex !== -1) {
                    selectedActivityCollection.splice(alreadySelectedIndex, 1);
                }
                else {
                    selectedActivityCollection.push(selectedActivityData);
                }

                var sameGroupOtherActivities = this.state.activities.filter(function (activity) {
                    return activity.groupId === selectedActivityData.groupId && activity.activityId !== selectedActivityData.activityId;
                });

                if (sameGroupOtherActivities.length > 0) {
                    sameGroupOtherActivities.forEach(function (activity) {
                        var alreadySelectedIndex = selectedActivityCollection.findIndex(function (data) {
                            return data.activityId === activity.activityId
                        });
                        if (alreadySelectedIndex !== -1) {
                            selectedActivityCollection.splice(alreadySelectedIndex, 1);
                        }
                        else {
                            selectedActivityCollection.push(activity);
                        }
                    });
                }
            }
        }
        this.setState({
            selectedActivityCollection: selectedActivityCollection
        }, function () {
            Skilltron.app.AppHelper.fire("appflow:activitychosen",selectedActivityCollection);
        })
    },

    renderClassRoomSectionActivities: function (mappingType) {
        var canOpenActivities=this.canOpenActivityDetail(mappingType);
        var activitiesList = this.getActivitiesUnderSection(mappingType,canOpenActivities);
        var sectionHeading = "", openHideCls = "collapsed", toRender = "", mappingTypeCls = "";
        if (activitiesList.length > 0) {
            if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE) {
                sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.preRead.plural");
                if (activitiesList.length === 1) {
                    sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.preRead.singular");
                }
            } else if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.POST_MODULE) {
                sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.postRead.plural");
                if (activitiesList.length === 1) {
                    sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.postRead.singular");
                }
            } else if (mappingType === Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL) {
                sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.trainingMaterials");
                if (activitiesList.length === 1) {
                    sectionHeading = S.getLocaleText("exploreView.moduleDetailedPopup.trainingMaterials");
                }
            }
        }
        if (this.state.preRequisites.length > 0 && mappingType === Skilltron.model.Activity.ActivityMappingTypes.NORMAL) {
            sectionHeading = S.getLocaleText("moduleDetailedView.listing.prereadmodulesheading");
            activitiesList = this.renderPreRequisiteModules();
            mappingTypeCls = " pre-read-module-list-container";
        }
        if (this.state.currentOpenMapping === mappingType) {
            openHideCls = "";
        }

        if (activitiesList.length > 0) {
            toRender = (<div className="pre-module-container mapping-section">
                <div className={"activity-list-header heading-text " + openHideCls}
                     data-mapping={mappingType}
                     onClick={this.showHideActivitiesList}>{"{0} {1}".format(activitiesList.length, sectionHeading)}
                    <AppIcon iconCls="icon-dropdown"/>
                </div>
                <ul className={"activities-list " + openHideCls + mappingTypeCls}>
                    {activitiesList}
                </ul>
            </div>);
        }
        return toRender;
    },

    showHideActivitiesList: function (e) {
        var mappingType = parseInt(e.currentTarget.getAttribute("data-mapping"));
        if(this.state.currentOpenMapping === parseInt(mappingType))
        {
            mappingType = null;
        }
        this.setState({
            currentOpenMapping: mappingType
        });
    },

    showAllLearners: function () {
        this.setState({
            showAllLearners: true
        });
    },

    showBatches: function () {
        this.setState({
            tabViewState: this.tabViewState.CLASSROOM_BATCHES_TAB
        });
    },

    renderDeclineButton: function () {
        var declineButton = "", isRegistrationDatePassed = true;
        const batch = this.state.classroomBatches.find(classroomBatch => classroomBatch.batchId === this.props.invitedBatch?.batchId);
        if (batch) {
            isRegistrationDatePassed = (batch.registrationClosingDate !== "" && moment(batch.registrationClosingDate).isBefore(moment()));
        }
        const isNotEnrolledAlready = this.state.showDeclineBtn && (this.state.enrolledBatchIds.length === 0 || this.state.invitedBatch !== null) && !isRegistrationDatePassed;
        if (isNotEnrolledAlready) {
            declineButton = <AppButton buttonLabel={S.getLocaleText("exploreView.moduleDetailedPopup.declineLabel")}
                                       buttonCls={"enroll-button action "}
                                       clickHandler={this.showDeclineInviteAlert}/>;
        }
        return declineButton;
    },

    showDeclineInviteAlert: function () {
        this.setState({
            showDeclineAlert: true
        });
    },

    hideDeclineInviteAlert: function () {
        this.setState({
            showDeclineAlert: false
        });
    },

    renderDeclineInviteAlert: function () {
        var toRender = "";
        if (this.state.showDeclineAlert) {
            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.util.CorporateUserConfirmationAlert ctrCls={"new-delete-box decline-confirm-box "}
                                                                 displayNoButton={true}
                                                                 yesButtonText={S.getLocaleText("common.yesButton")}
                                                                 noButtonText={S.getLocaleText("common.noButton")}
                                                                 onSubmit={this.declineInvite}
                                                                 onCancel={this.hideDeclineInviteAlert}
                                                                 messageText={S.getLocaleText("exploreView.moduleDetailedPopup.declineInvite")}/>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return toRender;
    },

    declineInvite: function () {
        var me = this;
        this.setState({
            showDeclineAlert: false
        }, function () {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("exploreView.moduleDetailedPopup.updatingResponse")
            });
            var invitedBatchId = this.props.invitedBatch !== null ? this.props.invitedBatch.batchId : 0;
            var declineInviteRequest = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateInviteeStatus/{0}?batchId={1}".format(this.state.moduleData.moduleId, invitedBatchId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.onPopupclose();
                }
            });
            declineInviteRequest.submitRequest();
        });
    },

    renderEnrollButton: function () {
        const { moduleData,
                tabViewState,
                enrollStatus,
                batchToEnroll } = this.state;

        const { hideEnrollBtn,
                userContext,
                user,
                isReadOnly,
                invitedBatch = null } = this.props;

        const { isFixedDueDate,
                moduleDueDate,
                isEnrolledAlready,
                isDueLockNeeded,
                moocPartnerId,
                isCertificateTrack,
                isEnrolledInSkill,
                moduleId,
                isLiveNow,
                modulePrice,
                isComplete } = moduleData

        if (this.isModuleAuthor() || hideEnrollBtn) {
            return "";
        }

        var isArtifact = moduleData.isArtifact();
        var isFixedAndPastDue = (isFixedDueDate && moment(moduleDueDate).isBefore(moment()));
        const isSkillMasterView = Skilltron.model.User.isTeacher(userContext);

        // Do not show Enroll now for non-enrolled users if the module has fixed due
        if (!isSkillMasterView) {
            if (isFixedAndPastDue && !isEnrolledAlready) {
                return "";
            } else if (isFixedAndPastDue && isDueLockNeeded && isEnrolledAlready) {
                return "";
            }
        }

        if (this.isModuleAuthor() || (moduleData.isLiveModule() && userContext === Skilltron.app.AppHelper.UserContexts.LEARNER
            && (moduleData.isModuleTrainer(user.userId)) || moduleData.isModuleModerator(user.userId))) { // Means author/trainer is seeing this link -
            // hide Enrol button
            return "";
        }


        var buttonText = "", clickMethod = Utils.emptyFn, disabled = false, visibleCls = "", enrollBtn = "",
            toCheckForPreEnrol = false;
        if (tabViewState === this.tabViewState.CLASSROOM_BATCHES_TAB) {
            visibleCls = "invisible";
        }
        var paidCourseMsg = "";
        switch (enrollStatus) {
            case 1:
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.enrollNowLabel");
                paidCourseMsg = isCertificateTrack ? <div className="paid-course-warning ">{S.getLocaleText("exploreView.moduleDetailedPopup.paidCourseWarning")}</div> : ""
                if (moduleData.isMOOCMOdule() && moocPartnerId === Skilltron.model.MOOCPartners.Partners.UDEMY) {
                    buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.goToUdemy");
                    clickMethod = this.openUdemyAndEnroll;
                } else if (moduleData.isClassRoomModule()) {
                    clickMethod = this.showBatches;
                } else if (this.isLearnerEvaluatorOnModule() || this.isLearnerHavingInvalidEmailForExternalProvider()) {
                    disabled = true;
                } else {
                    clickMethod = isEnrolledInSkill ? this.checkForApprovalAndEnrollToModule : this.enrollToNewSkill;
                    toCheckForPreEnrol = true;
                }
                break;
            case 2:
            case 4:
                buttonText = enrollStatus === this.enrollStatus.ENROLLING_ON_SERVER_SIDE ? S.getLocaleText("exploreView.moduleDetailedPopup.enrolling") : S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait");
                disabled = true;
                break;
            case 3:
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.learnNowLabel");
                if (moduleData.isMOOCMOdule() && moocPartnerId === Skilltron.model.MOOCPartners.Partners.UDEMY) {
                    buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.goToUdemy");
                } else if (moduleData.isLiveModule()) {
                    var isCurrentModuleInActiveSession = Skilltron.app.LiveSessionsHelper.checkIfCurrentModuleInActiveSessions(moduleId);
                    if (moduleData.isSessionRecordingAvailable() && !isCurrentModuleInActiveSession) {
                        buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.watchRecordingLabel");
                        clickMethod = this.openModule;
                    } else if ((isLiveNow || isCurrentModuleInActiveSession) || (moduleData.isExternalProvider() && !moduleData.isDraft())) {
                        // do nothing
                    } else if (moduleData.isDraft()) {
                        buttonText = S.getLocaleText("moduleListItem.learnerStatus.scheduled");
                        disabled = true;
                    } else {
                        buttonText = S.getLocaleText("common.view");
                    }
                }
                if (moduleData.isNotAllowedToOpenModule()) {
                    disabled = true;
                }
                else {
                    clickMethod = this.openModule;
                }
                break;
        }

        if (enrollStatus !== this.enrollStatus.COMPLETED && modulePrice > 0) // Not Enrolled and priced
        {
            clickMethod = this.showWalletDetail.bind(this, clickMethod, batchToEnroll);
            toCheckForPreEnrol = true;
        }

        if (isArtifact) {
            buttonText = isReadOnly || Skilltron.model.User.isTeacher(userContext) ? S.getLocaleText("trainerView.listing.readOnlyText") : S.getLocaleText("common.view");
            clickMethod = this.openModule;
            toCheckForPreEnrol = false;
            paidCourseMsg = "";
            disabled = Skilltron.model.User.isTeacher(userContext);
        }
        var enrollmentButton = "";
        if (!moduleData.isClassRoomModule()) {
            if (toCheckForPreEnrol) {
                clickMethod = this.checkForPreEnrollCriteria(clickMethod);
            }
            enrollmentButton = <AppButton buttonLabel={buttonText} buttonCls={"enroll-button action " + visibleCls}
                                            disabled={disabled}
                                            clickHandler={clickMethod} buttonData={batchToEnroll}/>;
        } else if (invitedBatch !== null) {
            var batch = this.state.classroomBatches.find(function (classroomBatch) {
                return classroomBatch.batchId === invitedBatch.batchId;
            }, this);
            if (batch) {
                var waitlistedParticipants = batch.batchParticipants.filter(function (participant) {
                    return (participant && participant.participantMode === Skilltron.model.skill.SkillModule.ParticipantMode.WAITING);
                });
                var confirmedParticipants = batch.batchParticipants.filter(function (participant) {
                    return (participant && participant.participantMode === Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED);
                });
                var isOnlyWaitListAvailable = (batch.availableEnrollmentMode === Skilltron.model.skill.SkillModule.ParticipantMode.WAITING);

                var isRegistrationDatePassed = (batch.registrationClosingDate !== "" && moment(batch.registrationClosingDate).isBefore(moment()));

                var isEnrollmentModeNotAvailable = batch.availableEnrollmentMode === 0;
                var isBatchIsCompleted = (batch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED);
                var isEnrollmentCapacityExceeded = (!isOnlyWaitListAvailable && (batch.capacity > 0 && batch.capacity <= confirmedParticipants.length));
                var isWaitListCapacityExceeded = (isOnlyWaitListAvailable && (batch.waitlistCapacity > 0 && batch.waitlistCapacity <= waitlistedParticipants.length));

                var isEnrollmentIsClosed = isEnrollmentModeNotAvailable || isBatchIsCompleted || isEnrollmentCapacityExceeded || isWaitListCapacityExceeded;

                if (isRegistrationDatePassed
                    || isEnrollmentIsClosed) {
                    return "";
                }
            }
            if (this.state.enrolledBatchIds.contains(this.props.invitedBatch.batchId)) {
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.learnNowLabel");
            } else {
                visibleCls = "";
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.acceptInviteLabel");
                if (isEnrolledInSkill) {
                    clickMethod = this.checkForApprovalAndEnrollToModule;
                 } else {
                    clickMethod = this.enrollToNewSkill;
                }
            }
            // this is for when learner invited to batch
            if(enrollStatus === this.enrollStatus.RAISE_APPROVAL_REQUEST){
                buttonText = S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait");
                clickMethod = Utils.emptyFn;
                visibleCls +="closed";
                disabled = true;
            }
            enrollmentButton = <AppButton buttonLabel={buttonText} buttonCls={"enroll-button action " + visibleCls}
                                          disabled={disabled} clickHandler={clickMethod}
                                          buttonData={this.props.invitedBatch.batchId}/>;
        } else {
            var batches = this.state.classroomBatches;
            var batch = batches[0];
            if (batch) {
                if (batch.isNominationBatch) {
                    enrollmentButton=""; // Removed CTA'S at the top of the module popup
                } else {
                    if (isComplete) {
                        enrollmentButton =
                            <AppButton buttonLabel={S.getLocaleText("moduleExploration.itemView.attendedLabel")}
                                       buttonCls={"enroll-button action "}
                                       disabled={true}/>;
                    }
                }
            }
        }

        if ((moduleData.isSelfPaced() || moduleData.isMOOCMOdule()) && user.hasReportees()) {
            enrollBtn = (<div className={"enroll-panel"}>
                <div className={"enroll-main-btn-container"}>
                    {enrollmentButton}
                    {!this.props.isMinifiedView
                        && canShowEnrollMyReportee(moduleData)
                        ? this.checkAndRenderEnrollReporteesButton() : ""}
                </div>
                {paidCourseMsg}
            </div>);
        } else if((moduleData.isSelfPaced() || moduleData.isMOOCMOdule()) && isCertificateTrack) {
            enrollBtn = <div className={"enroll-panel non-reportee"}>
                            {enrollmentButton}
                            {paidCourseMsg}
                        </div>

        }
        else {
            enrollBtn = enrollmentButton;
        }
        if (this.props.includeFiltersInResponse) {
            buttonText = this.props.isReadOnly ? S.getLocaleText("trainerView.listing.readOnlyText") : S.getLocaleText("common.view");
            enrollBtn = <AppButton buttonLabel={buttonText} disabled={this.props.isReadOnly} buttonCls={"enroll-button action "}
                                   clickHandler={this.navigateToModule}/>;
        }

        return enrollBtn;
    },

    checkForPreEnrollCriteria: function (enrolAction, batch) {
        var handler = enrolAction, me = this;
        var preEnrolAPIEndpoint = this.props.user.getWebhookSetting().moduleBeforeEnrolEvent;
        if (preEnrolAPIEndpoint && !batch?.isEnrolled) {
            handler = function () {
                Skilltron.app.AppHelper.showLoadingMask({
                    text: S.getLocaleText("exploreView.moduleDetailedPopup.pleaseWait")
                });
                var batchId = 0;
                if (batch) {
                    batchId = batch.batchId;
                }
                var preEnrolCheck = new Heuristix.AjaxCaller({
                    serviceUrl: "{0}/{1}/{2}".format(preEnrolAPIEndpoint, me.state.moduleData.moduleId, batchId),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    headers: [{
                        name: "Access-Token",
                        value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                    }],
                    excludeCredentials: true,
                    callback: function (response) {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        var data = JSON.parse(response);
                        if (data.proceedToEnrol === true) {
                            if (batchId && me.state.moduleData.isEnrolledInSkill) {
                                enrolAction.call(me, null, batchId, true);
                            } else {
                                enrolAction.call(me, null, batchId);
                            }
                        } else {
                            // show alert
                            me.setState({alertMessage: data.reasonText});
                        }
                    }
                });
                preEnrolCheck.submitRequest();
            };
        }

        return handler;
    },

    navigateToModule: function () {
        const { moduleData } = this.state;
        const { user } = this.props;
        const { skillId,
                skillName,
                programId,
                programName,
                moduleId,
                moduleType } = moduleData;

        Skilltron.app.AppHelper.hideUserAlert();
        var param = {
            skillId: skillId,
            skillName: skillName,
            programId: programId,
            programName: programName,
            skillPermissions: user.skillPermissions
        };
        var urlToNavigate = ""
        if (moduleData.isLiveModule()) {
            urlToNavigate = "/module/create/{0}/{1}/2".format(skillId, moduleId);
        }
        else if (moduleData.isMOOCMOdule()) {

            var moocMeta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
            urlToNavigate = "/mooc/create/{0}/{1}/3/{2}".format(skillId, moduleId, moocMeta)
        }
        else if(moduleData.isOJT()){
            urlToNavigate = "/t/trainerprogramsview/microExperiences/{0}".format(moduleId);
        }
        else {
            var goToModuleItemType = moduleData.isSelfPaced() ? "selfpaced" : "classroom";
            var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
            urlToNavigate = "/{0}/create/{1}/{2}/{3}/{4}".format(goToModuleItemType, skillId, moduleId, moduleType, meta);
        }

        if(this.props.openInNewTab){
            var urlPath = "{0}{1}#!{2}".format(window.location.origin, window.location.pathname, urlToNavigate);
            Skilltron.app.AppHelper.openLinkInBrowser(urlPath);
        }
        else{
            Skilltron.app.AppHelper.navigateToUrl(urlToNavigate);
        }
    },
    showWalletDetail: function (clickMethod, batchId, e) {
        this.setState({
            showWalletDetail: true,
            batchToEnroll: batchId,
            enrollmentMethod: clickMethod
        });
    },

    hideWalletDetail: function () {
        this.setState({
            showWalletDetail: false,
            enrollmentMethod: Utils.emptyFn
        });
    },

    checkAndRenderEnrollReporteesButton: function (batchId= 0) {
        var reporteesEnrollButton = null;
        switch (this.state.moduleData.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                reporteesEnrollButton = (
                    <div className={"enroll-dropdown"}>
                        <AppButton
                            buttonLabel={S.getLocaleText("exploreView.moduleDetailedPopup.enrollOrUnenrollMyReportees")}
                            buttonCls="enroll-button enroll-reportee-btn action classroom"
                            disabled={false}
                            clickHandler={()=>this.displayReporteesForModuleEnrollment(batchId)}/>
                    </div>
                );
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                reporteesEnrollButton = (
                    <div className={"enroll-dropdown"}>
                        <AppButton
                            buttonLabel={S.getLocaleText("exploreView.moduleDetailedPopup.enrollMyReportees")}
                            buttonCls="enroll-button enroll-reportee-btn action"
                            disabled={false}
                            clickHandler={()=>this.displayReporteesForModuleEnrollment(batchId)}/>
                    </div>
                );
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
            default:
                break;
        }
        return reporteesEnrollButton;
    },


    checkForApprovalAndReporteeEnrollToModule: function(selectedLearners) {
        var isApprovalWorkflowEnabled = this.props.user.getApprovalWorkflowConfig().isEnabled;
        var elseFunction = () => this.checkForWorkflowReporteeRaiseRequest(selectedLearners);
        return isApprovalWorkflowEnabled
                ? this.checkForApprovalWorkflows(elseFunction)
                : this.enrollReporteesToModule(selectedLearners);
    },

    checkForWorkflowReporteeRaiseRequest: function (selectedLearners) {
        var {
            approvalWorkflowId,
            approvalWorkflowRequestType,
            approvalWorkflowStatus,
            moduleId,
            name,
            moduleCost
        } = this.state.moduleData;

        var entityModuleType = this.state.moduleData.getEntityModuleType()
        if(approvalWorkflowId
            && approvalWorkflowStatus === ApprovalWorkflowStatus.ACTIVE
            && (approvalWorkflowRequestType === ApprovalWorkflowRequestType.PUSH || approvalWorkflowRequestType === ApprovalWorkflowRequestType.BOTH)){



            var reporteeIds = selectedLearners.map(u => u.userId);
            var currentBatchId = this.state.currentBatchId;
            var payload = {
                workflowId: approvalWorkflowId,
                userIds: reporteeIds,
                entityId: moduleId,
                entityName: name,
                entityType: entityModuleType,
                raisedRequestType: Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.Manager,
                cost: moduleCost,
                timezoneOffsetInMins: new Date().getTimezoneOffset()
            }
            if(this.state.moduleData.isClassRoomModule()) {
                var batchName = this.state.classroomBatches?.find(x => x.batchId == currentBatchId)?.batchName;
                payload.batchId = currentBatchId;
                payload.entityName = `${name}~${batchName}`
            }

            raiseRequestForUserBulk(payload)
                .then(response => {
                    if(response) {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("approvalWorkflow.reporteesPendingApproval")
                        })
                    }
                })
                .catch(()=>{
                    Skilltron.app.AppHelper.hideLoadingMask();
                })
        }
        else {
            this.enrollReporteesToModule(selectedLearners);
        }
    },

    showSnackbarIfApplicable: function (shouldShowSnackbar) {
        if ((this.state.moduleData.isSelfPaced() || this.state.moduleData.isMOOCMOdule()) && shouldShowSnackbar) {
            this.setState(
                {
                    toastMessage: S.getLocaleText("exploreView.moduleDetailedPopup.enrollReportees.enrollingReporteesToModule"),
                },
                () => {
                    setTimeout(() => {
                       if (this.snackbarRef) {
                           this.snackbarRef.show();
                        }
                    }, 100);
                }
            );
        }
    },

    enrollReporteesToModule: function (selectedLearners) {
        const { currentBatchId, classroomBatches, moduleData } = this.state;
        if(currentBatchId > 0 && classroomBatches.length > 0) {   // if only classroom module
            const currentBatch = classroomBatches.find(batch => batch.batchId == currentBatchId);
            const isSeatsAvailable = currentBatch?.canEnrollBulk(selectedLearners.length);
            if (currentBatch && !isSeatsAvailable) {
                Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("skillDetailedView.creation.maxParticipantCapacityMsg")});
                Skilltron.app.AppHelper.hideLoadingMask();
                return;
            }
        }

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("exploreView.moduleDetailedPopup.enrollingReportees").format(moduleData.name)});
        var reporteeIds = selectedLearners.map(u => u.userId);

        var publishConfig = {
            moduleId: moduleData.moduleId,
            selectedLearnerIds: reporteeIds
        };
        if (moduleData.isClassRoomModule()) {
            publishConfig.batchId = currentBatchId;
        }
        const me = this;
        var moduleTypeInfo = this.getModuleTypeInfo();
        var publishModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(moduleTypeInfo.reporteeEnrollingUrl),
            parameterString: JSON.stringify(publishConfig),
            callback: function (data) {
                var batchPayloadParams = me.state.batchFetchDetails;
                batchPayloadParams.totalBatchCount = 0,
                batchPayloadParams.offset = 0;
                me.setState({
                    batchFetchDetails: batchPayloadParams,
                    classroomBatches: []
                }, function() {
                    me.showSnackbarIfApplicable(JSON.parse(data));
                    if(me.state.moduleData.isClassRoomModule()){
                        me.getClassRoomBatches(function(){
                            Skilltron.app.AppHelper.hideLoadingMask();
                            me.backToModuleDetails();
                            Skilltron.app.AppHelper.showToast({
                                toastText: S.getLocaleText(`exploreView.moduleDetailedPopup.enrollReportees.successMsg_${selectedLearners.length > 1 ? 'n' : '1'}`)
                                    .format(selectedLearners.length),
                                toastType: Toast.Type.SUCCESS
                            });
                        });
                    }
                    else {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        me.backToModuleDetails();
                    }
                });
            }
        });
        publishModuleOperation.submitRequest({
            errorHandler: function(status, statusText, responseText) {
                let errorMessage = S.getLocaleText("skillDetailedView.creation.seatAvailabilityUpdated");
                if(status != 417) {
                    errorMessage = S.getLocaleText("connectivityHelper.somethingWentWrong");
                }
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({messageText:errorMessage});
            }
        });
    },

    displayReporteesForModuleEnrollment: function (batchId=0) {
        this.setState({
            viewState: this.viewState.REPORTEES_SELECTION,
        });
        if(batchId !== 0){
            this.state.moduleData.currentBatchId = batchId;
            this.setState({
                currentBatchId : batchId
            });
        }
    },

    openUdemyAndEnroll: function (e, buttonData) {
        window.open(this.state.moduleData.partnerRedirectUrl);
        /*if (this.state.moduleData.isEnrolledInSkill) {
            this.enrollToModule(e, buttonData)
        }
        else {
            this.enrollToNewSkill(e, buttonData);
        }*/
    },

    getActivitiesUnderSection: function (mappingType,canOpenActivity) {
        var activitiesList = [], activities = [];
        //The activities will be grouped based on the group Id
        var groupedElements = this.state.activities && _.groupBy(this.state.activities, 'groupId');
        var arraysOfElements = Object.values(groupedElements)
        //Get completed activities from the grouped elements
        const completedActivities = arraysOfElements?.map(elementsArray =>
            elementsArray.filter(element => element.isCompleted == true)
          );
        //Replacing the completed activity with non completed activities with same group Id
        completedActivities?.forEach((filtered, index) => {
            if (filtered.length > 0) {
                arraysOfElements[index] = filtered;
            }
        });
        const activitiesArray = [].concat(...arraysOfElements);
        if(activitiesArray.length>0){
            activitiesArray.forEach(function (activity) {
                var groupIndex = activities.findIndex(function (activityToRender) {
                    return activityToRender.groupId === activity.groupId;
                });
                if ((groupIndex === -1 || activity.groupId === 0) && activity.isValid) {
                    activities.push(activity);
                }
            });
        }

        if (activities.length > 0) {
            activities = activities.filter(function (activity) {
                return (activity.mappingType === mappingType);
            });

            activities.forEach(function (activityData, i) {

                var availableLanguages=[];
                if(activityData.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ_V2) {
                    availableLanguages = activityData.getActivityTypeDisplayMeta().contentLanguages;
                }
                else if (activityData.groupId !== 0) {
                    availableLanguages = this.state.activities.filter(function (activityRecord) {
                        return activityData.groupId === activityRecord.groupId && activityRecord.isValid;
                    });
                }
                var key = "activity-{0}".format(activityData.activityId);
                activitiesList.push(
                    <SkilltronUI.view.module.LearnerActivityItemDisplay key={key}
                                                                        availableLangCount={availableLanguages.length}
                                                                        isSelectable={this.props.toAllowActivitySelection}
                                                                        canAccess={canOpenActivity}
                                                                        isActivitySelected={this.isActivitySelected(activityData.activityId)}
                                                                        onActivitySelection={this.onSelectOrClearActivities}
                                                                        isConciseView={true}
                                                                        activityData={activityData}/>
                );
            }, this);
        } else {
            var infoEmptyMessage = S.getLocaleText("skillDetailedView.creation.noActivities");
            activitiesList = <div className={"text-center empty-message"}>
                {infoEmptyMessage}
            </div>;
        }
        return activitiesList;
    },

    canOpenActivityDetail:function(mappingType){
        const { moduleData ,classroomBatches:batches} = this.state;
        var audienceMeta=(moduleData.audienceMeta && moduleData.audienceMeta!=="") ? JSON.parse(moduleData.audienceMeta) : null;
        var primaryBatchId=audienceMeta?.batchId || 0;
        var participantMode=audienceMeta?.participantMode || 0;
        var canAccess=false;
        var learnerModuleObject = new Skilltron.model.skill.LearnerSkillModule(moduleData);
        if(moduleData.isClassRoomModule() && moduleData.isEnrolledAlready){
            canAccess=batches.some(function(batch){
                return( (
                            (
                                mappingType===Skilltron.model.Activity.ActivityMappingTypes.TRAINING_MATERIAL &&
                                learnerModuleObject.isUserPresentInModule(batch.batchId)
                                && batch.batchId===primaryBatchId
                            )||
                            (   batch.batchStatus===Skilltron.model.skill.SkillModule.States.COMPLETED &&
                                learnerModuleObject.isUserPresentInModule(batch.batchId) &&
                                batch.batchId===primaryBatchId
                            )||
                            (
                                mappingType===Skilltron.model.Activity.ActivityMappingTypes.PRE_MODULE
                            )
                        ) &&
                        participantMode===Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED
                    );
            });
        }
        return canAccess;
    },

    renderPublishDate: function () {
        var publishDateInfo = "", moduleData = this.state.moduleData;
        var publishDate = moduleData.isArtifact() ? moduleData.publishedOn : moduleData.publishDate;
        if (publishDate) {
            publishDateInfo = <div className={"duration-info other-info"}>
                <AppIcon ctrCls="module-type-icon" iconCls={"icon-calendar"}/>
                {S.getLocaleText("exploreView.moduleDetailedPopup.publishedOn").format(moment(publishDate).format(Skilltron.app.StaticDataHelper.getDateFormatWithSuffix()))}
            </div>
        }
        return publishDateInfo;
    },

    renderActivitiesDuration: function () {
        var canHaveActivities = this.state.moduleData.isSelfPaced() || this.state.moduleData.isClassRoomModule();
        var durationInfo = "";
        if (canHaveActivities) {
            var duration = 0;
            const uniqueActivities = this.getUniqueActivities(this.state.activities)
            uniqueActivities.forEach(function (activity) {
                duration += activity.estimatedDuration;
            });
            duration = Math.floor(duration / 60);
            durationInfo = (<div className={"duration-info other-info"}>
                <AppIcon ctrCls="module-type-icon" iconCls={"icon-clock-new"}/>
                {duration !== 0 ? S.getLocaleText("exploreView.moduleDetailedPopup.duraion").format(duration) : S.getLocaleText("common.unlimitedTime")}
            </div>);
        } else if (this.state.moduleData.isLiveModule()) {
            var metaInformation = JSON.parse(this.state.moduleData.metaInformation);
            var durationText = "-";
            if (typeof (metaInformation.sessionDuration) !== "undefined" && metaInformation.sessionDuration !== "") {
                durationText = metaInformation.sessionDuration + " minutes";
            }
            durationInfo = this.renderDurationText(durationText);
        } else if (this.state.moduleData.isMOOCMOdule() && !!this.state.moduleData.estimatedTime) {
            var moocDurationText = S.getLocaleText("exploreView.moduleDetailedPopup.duraion").format(Math.ceil(this.state.moduleData.estimatedTime));
            durationInfo = this.renderDurationText(moocDurationText);
        } else {
            // do nothing
        }
        return durationInfo;
    },

    getUniqueActivities(activities) {
        const userPreferredLanguage = this.props.user.userPreferredLanguage;

        const uniqueActivities = Object.values(
            activities.reduce((groups, activity) => {
                const groupId = activity.groupId;
                // If the group does not exist or the current activity matches the preferred language, update the group
                if (!groups[groupId] || activity.contentLanguage === userPreferredLanguage) {
                    groups[groupId] = activity;
                }
                return groups;
            }, {})
        );

        return uniqueActivities;
    },

    renderDurationText: function(durationText) {
        return (<div className={"duration-info other-info"}>
            <AppIcon ctrCls="module-type-icon" iconCls={"icon-clock-new"}/>
            {durationText}
        </div>)
    },

    renderLiveModuleScheduleInfo: function () {
        var liveModuleScheduleInfo = "", moduleData = this.state.moduleData,
            isCompletedLiveModule = moduleData.isCompletedLiveModule(),
            isLiveNow = moduleData.isLiveNow || Skilltron.app.LiveSessionsHelper.checkIfCurrentModuleInActiveSessions(moduleData.moduleId) || moduleData.isSessionWithInScheduledDuration(),
            isSessionRecordingAvailable = moduleData.isSessionRecordingAvailable() && !isLiveNow;
        if (moduleData.isLiveModule()) {
            var dateText = "";
            var metaInformation = JSON.parse(moduleData.metaInformation);
            if (moduleData.isDraft()) {
                dateText = "{0} ({1})".format(moment(metaInformation.scheduledDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()), Skilltron.app.AppHelper.getTimeZoneString());
            } else if (isLiveNow) {
                dateText = S.getLocaleText("skillDetailedView.listing.startedOnLabel").format(moment(moduleData.publishDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()), Skilltron.app.AppHelper.getTimeZoneString());
            } else if (isCompletedLiveModule) {
                dateText = S.getLocaleText("skillDetailedView.listing.concludedOnLabel").format(moment(moduleData.publishDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()), Skilltron.app.AppHelper.getTimeZoneString());
            } else {
                dateText = "{0} ({1})".format(moment(moduleData.publishDate).format(Skilltron.app.StaticDataHelper.getReportDateFormat()), Skilltron.app.AppHelper.getTimeZoneString());
            }
            liveModuleScheduleInfo = (<div
                className={"schedule-info other-info {0}".format(isSessionRecordingAvailable ? "recording-available-info" : "")}>
                <AppIcon ctrCls="module-type-icon" iconCls={"icon-schedule"}/>
                {dateText}
            </div>);
        }
        return liveModuleScheduleInfo;
    },

    getModuleTypeInfo: function () {
        var moduleTypeText = "", moduleTypeIconCls = "", enrollingUrl = "", reporteeEnrollingUrl = "",
            changeBatchUrl = "", isNewIcon= false,
            moduleData = this.state.moduleData;
        switch (moduleData.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                moduleTypeText = S.getLocaleText("skillDetailedView.moduletypes.selfpaced");
                moduleTypeIconCls = "icon-self-paced";
                enrollingUrl = "api/module/enrolltoSelfPacedModule/{0}";
                reporteeEnrollingUrl = "api/module/publishToReportees";
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                moduleTypeText = S.getLocaleText("skillDetailedView.moduletypes.classroom");
                moduleTypeIconCls = "icon-whiteboard";
                enrollingUrl = "api/module/enrolltoClassroomModule/{0}/{1}/{2}/{3}";
                changeBatchUrl = "api/module/selfChangeBatch";
                reporteeEnrollingUrl = "api/module/enrollMyReporteesToClassRoomModule";
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                moduleTypeText = S.getLocaleText("skillDetailedView.moduletypes.moocModule");
                moduleTypeIconCls = "icon-mooc2";
                enrollingUrl = "api/module/enrolltoMoocModule/{0}";
                reporteeEnrollingUrl = "api/module/publishToReportees"; // Same API as SP Module re-used
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                moduleTypeText = S.getLocaleText("skillDetailedView.moduletypes.live");
                moduleTypeIconCls = "icon-live-interaction";
                enrollingUrl = "api/module/enrolltoLiveModule"; // This is a POST METHOD on API
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.OJT:
                moduleTypeText = S.getLocaleText("microExperiences.supervisedOjt");
                moduleTypeIconCls = "icon-supervised-ojt";
                isNewIcon = true
                break;
        }
        return {
            moduleTypeText: moduleTypeText,
            moduleTypeIconCls: moduleTypeIconCls,
            isNewIcon: isNewIcon,
            enrollingUrl: enrollingUrl,
            changeBatchUrl: changeBatchUrl,
            reporteeEnrollingUrl: reporteeEnrollingUrl,
        };
    },

    renderScrollLoadingSpinner: function () {
        var toRender = "";
        if (this.state.fetchingAudience && this.state.tabViewState === this.tabViewState.AUDIENCE_TAB && this.state.learners.length < this.state.totalAudienceCount) {
            toRender = <SkilltronUI.util.LoadingMore/>;
        }
        return toRender;
    },

    onContentScroll: function (scrollObject) {
        if (this.state.moduleData.isClassRoomModule() && scrollObject.top >= 0.9 && this.state.tabViewState === this.tabViewState.CLASSROOM_BATCHES_TAB && this.state.batchFetchDetails.offset < this.state.batchFetchDetails.totalCount
         && !this.state.batchFetchDetails.isFetching && this.state.batchFetchDetails.hasData) {
            this.getClassRoomBatches();
        }
    },

    getAudiences: function () {
        if ((!this.state.fetchingAudience && this.state.tabViewState === this.tabViewState.AUDIENCE_TAB) && (this.state.learners.length < this.state.totalAudienceCount || this.state.isLearnersListTruncated)) {
            if(this.state.moduleData.isOJT()){
                this.getOJTMenteeDetail();
            }
            else{
                this.getModuleAudienceDetail();
            }
        }
    },

    getOJTMenteeDetail: function(){
        var me = this;
        this.setState({
            fetchingAudience: true
        }, function(){

            var queryParam = {
                offset: this.state.offset,
                fetchCount: this.state.fetchCount,
                audiencesType:"WITH_OR_WITHOUT_EVALUATOR"
            }
            var apiParamString = Skilltron.app.AppHelper.getJoinQueryString(queryParam)
            var getOJTAudienceDetails = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getOjtMicroServiceApiUrl("/{0}/audiences?{1}".format(this.state.moduleData.moduleId, apiParamString)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callback: function(response){

                    var learners = me.state.learners;
                    var audiencesResponse = JSON.parse(response);
                    audiencesResponse.audiences?.forEach(function (audience) {
                        audience["userId"] = audience.menteeId;
                        audience["userFullName"] = audience.menteeFullname;
                    });
                    if(audiencesResponse.audiences){
                        learners = learners.concat(audiencesResponse.audiences);
                    }
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        offset: me.state.offset + me.state.fetchCount,
                        fetchingAudience: false,
                        learners: learners,
                        loadingLearners: false,
                        isLearnersListTruncated: audiencesResponse.isTruncated
                    })
                }
            })
            getOJTAudienceDetails.submitRequest();
        })
    },

    getModuleAudienceDetail: function () {
        var me = this;
        if (this.state.moduleData.isArtifact()) {
            return;
        }
        this.setState({
            fetchingAudience: true
        }, function () {
            var queryParam = {
                fetchCount: this.state.fetchCount,
                offset: this.state.offset,
                fetchTotalCount: true,
                moduleId: this.state.moduleData.moduleId,
                fetchUdfDetails: true,
                fetchModuleSpecificDetails: true,
                fetchDistinctBatchUsersCount: true,
                includeInActiveUsers: true
            };
            var apiParamString = Skilltron.app.AppHelper.getJoinQueryString(queryParam);
            var apiUrl = "{0}?{1}".format(Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("api/analytics/getLearnerModuleAnalytics"), apiParamString);
            var getModuleAudienceDetailOperation = new Heuristix.AjaxCaller({
                serviceUrl: apiUrl,
                headers: [{
                    name: "Access-Token",
                    value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
                }],
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                suppressEvents: true,
                callback: function (response) {
                    var learners = me.state.learners;
                    var audiencesResponse = JSON.parse(response);
                    var totalCount = me.state.totalAudienceCount ?? 0;
                    if (totalCount === 0 && audiencesResponse && audiencesResponse.length) {
                        totalCount = audiencesResponse[0]?.totalCount;
                    }
                    audiencesResponse.forEach(function (audience) {
                        audience["metadata_1"] = audience.desingation;
                        audience["userFullName"] = audience.userDisplayName;
                    });
                    learners = learners.concat(audiencesResponse);

                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        totalAudienceCount: totalCount,
                        fetchingAudience: false,
                        learners: learners,
                        offset: me.state.offset + me.state.fetchCount,
                        loadingLearners: false,
                        isLearnerLoading: false
                    });
                }
            });
            getModuleAudienceDetailOperation.submitRequest({
                errorHandler: function (errorCode, status, statusText) {
                    var error = JSON.parse(statusText);
                    console.warn("Load of learners under module ID " + me.state.moduleData.moduleId + " failed.")
                    me.setState({
                        totalAudienceCount: 0,
                        fetchingAudience: false,
                        learners: [],
                        loadingLearners: false
                    });
                }
            });
        });
    },

    getModuleRecommendations: function () {
        var me = this;
        if (this.state.moduleData.isArtifact()) {
            var getArtifactRecommendationOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}/similar?skip={1}&limit={2}"
                    .format(this.state.moduleData.moduleId, 0, 30)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    //All the related artifacts fall under same track section
                    var response = JSON.parse(data);
                    var recommendations = {
                        similar: [],
                        sameTrack: (response.results || []).map(Skilltron.model.ArtifactModule.getArtifactModuleData),
                        interesting: []
                    };
                    me.setState({
                        recommendations: recommendations
                    });
                }
            });
            getArtifactRecommendationOperation.submitRequest();
        } else {
            var getModuleRecommendationOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleRecommendations/{0}"
                    .format(this.state.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (response) {
                    var recResponse = JSON.parse(response);
                    var recommendations = {
                        similar: (recResponse.similar || []).map(function (module) {
                            return new Skilltron.model.skill.SkillModule(module);
                        }),
                        sameTrack: (recResponse.sameTrack || []).map(function (module) {
                            return new Skilltron.model.skill.SkillModule(module);
                        }),
                        interesting: (recResponse.interesting || []).map(function (module) {
                            return new Skilltron.model.skill.SkillModule(module);
                        })
                    };
                    me.setState({
                        recommendations: recommendations
                    });
                }
            });
            getModuleRecommendationOperation.submitRequest();
        }
    },

    getPreRequisiteModules: function () {
        var me = this;
        this.setState({
            loadingPreRequisites: true
        }, function () {
            var getPreRequisitesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getPreRequisiteModuleDetails?moduleId={0}".format(this.state.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var preRequisiteResponse = JSON.parse(data), prePrequisites = [];
                    preRequisiteResponse.forEach(function (module) {
                        prePrequisites.push(new Skilltron.model.skill.LearnerSkillModule(module));
                    });
                    prePrequisites.forEach(function (preRead) {
                        preRead.setAllLearnerModules(prePrequisites);
                    });
                    me.setState({
                        preRequisites: prePrequisites,
                        loadingPreRequisites: false,
                        loadingActivities: false
                    });
                }
            });
            getPreRequisitesOperation.submitRequest();
        });
    },

    getActivitiesUnderModule: function () {
        var me = this;
        var getActivitiesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/getActivitiesUnderModuleForLearner/{0}".format(this.state.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var activitiesResponse = JSON.parse(data) || [],
                activities = [],
                moduleData = me.state.moduleData,
                moduleVersions = [...me.state.moduleVersionList];

                activitiesResponse.forEach(function (activity) {
                    activities.push(new Skilltron.model.LearnerActivity(activity));
                });
                if(moduleVersions.length > 0){
                    moduleVersions[0].activities = activities;
                }

                me.setState({
                    moduleData: moduleData,
                    moduleVersionList: moduleVersions,
                    activities: activities,
                    loadingActivities: me.state.moduleData.isClassRoomModule()
                }, function () {
                    if (me.state.moduleData.isClassRoomModule() && me.state.moduleData.preRequisiteCount > 0) {
                        me.getPreRequisiteModules();
                    }
                });
            }
        });
        getActivitiesOperation.submitRequest();
    },

    getClassRoomBatches: function (callback, isFilterChangeNeeded = false) {
        var batchFetchDetails = this.state.batchFetchDetails;
        batchFetchDetails.isFetching = true;
        this.setState({
            batchFetchDetails: batchFetchDetails
        },function()
        {
        var me = this;
        var queryParam = {
            ...this.state.batchFetchDetails,
            excludeDraft: true,
            moduleId: this.state.moduleData.moduleId,
            includeCompletedBatch: false
        };
        var queryString = Skilltron.app.AppHelper.getJoinQueryString(queryParam);
        var getModuleBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleBatchesAndDetail?{0}".format(queryString)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var batchResponse = JSON.parse(data), moduleBatches = me.state.classroomBatches, enrolledBatchIds = [...(me.state.enrolledBatchIds || [])];
                var approvalPendingsList = batchResponse?.approvalPendingsList;
                batchResponse.moduleBatch.forEach(function (batch) {
                    var batchRecord = new Skilltron.model.skill.ModuleBatch(batch);
                    var participantRecord = batchRecord.batchParticipants.find(function (participant) {
                        return participant.participantId === me.props.user.userId;
                    });
                    if(participantRecord && !enrolledBatchIds.contains(batchRecord.batchId)){
                        enrolledBatchIds.push(batchRecord.batchId);
                    }
                    batchRecord.isApprovalPending = approvalPendingsList?.find(x => x.batchId == batchRecord.batchId)?.isApprovalPending || false;
                    moduleBatches.push(batchRecord);
                });

                var batchPayloadParams = me.state.batchFetchDetails;
                batchPayloadParams.offset += batchPayloadParams.fetchCount;
                batchPayloadParams.isFetching = false;
                batchPayloadParams.totalCount = batchResponse.totalBatchCount;
                batchPayloadParams.hasData = batchResponse.moduleBatch.length > 0;

                var showDeclineButton = me.state.showDeclineBtn;
                if (me.props.fromLandingPage && me.props.invitedBatch !== null) {
                    showDeclineButton = !enrolledBatchIds.contains(me.props.invitedBatch.batchId);
                }
                                me.setState({
                    enrolledBatchIds: enrolledBatchIds,
                    classroomBatches: moduleBatches,
                    showDeclineBtn: showDeclineButton,
                    tabViewState: me.tabViewState.CLASSROOM_BATCHES_TAB,
                    batchFetchDetails: batchPayloadParams
                },function(){
                    callback && callback();
                });
                if(me.props.userContext == Skilltron.app.AppHelper.UserContexts.LEARNER && isFilterChangeNeeded)
                {
                   let isPendingEnrolledbatchPresent = moduleBatches?.some(item => item.batchStatus != Skilltron.model.skill.SkillModule.States.COMPLETED && enrolledBatchIds?.includes(item.batchId));
                   if(isPendingEnrolledbatchPresent)
                   {
                    const batchFilters = {
                        ...me.state.batchFetchDetails,
                        filter: me.batchesView.ENROLLED
                    };
                    let enrolledBatches = moduleBatches?.filter(item => enrolledBatchIds.contains(item.batchId))
                    me.setState({
                        batchFetchDetails : batchFilters,
                        classroomBatches : enrolledBatches
                    })
                   }
                }

            }
        });
        getModuleBatchesOperation.submitRequest();
    });
    },

    notifyManagerForApproval: function (batchId) {
        Skilltron.app.AppHelper.hideUserAlert();
        var me = this, currentUser = me.props.user;
        if (currentUser.email === "") {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("exploreView.moduleDetailedPopup.userMailUnavailableMsg"),
                okButtonClickHandler: Utils.emptyFn
            });
            return ;
        }
        var enrollingUrl = Skilltron.app.AppHelper.getServerUrl("api/module/requestEnrollmentApproval/{0}/{1}/{2}/2"
            .format(this.state.moduleData.moduleId));
        if (batchId !== 0) {
            enrollingUrl = enrollingUrl.format(batchId);
        }
        if (this.state.moduleData.isClassRoomModule()) {
            enrollingUrl = enrollingUrl.format(this.props.user.userId);
        }
        var enrollToSelfPacedRequest = new Heuristix.AjaxCaller({
            serviceUrl: enrollingUrl,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var moduleResponse = JSON.parse(responseText);
                if (moduleResponse.errorCode) {
                    var msgText = "";
                    if (moduleResponse.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.APPROVAL_MANAGER_EMAIL_UNAVAILABLE) {
                        msgText = S.getLocaleText("exploreView.moduleDetailedPopup.approvalManagerMailUnavailableMsg");
                    }
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: msgText,
                        okButtonClickHandler: Utils.emptyFn
                    });
                }
            }
        });
        enrollToSelfPacedRequest.submitRequest();
    },

    checkCostApproval: function(batchId)
    {
        if (batchId !== 0) {
            var enrollingBatch = this.state.classroomBatches.find(function (batch) {
                return batch.batchId === batchId;
            });
            var validator = this.props.user.getPlatformModuleConfiguration(),
                batchCost = parseInt(enrollingBatch.costperlearner);
            if (enrollingBatch && !enrollingBatch.isNominationBatch && validator.isClassroomApprovalNeeded(batchCost)) {
                this.onPopupclose();
                this.showApprovalMessagePopup(batchId);
                return false;
            }
        }
        return true;
    },

    showApprovalMessagePopup: function (batchId) {
        var me = this;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={S.getLocaleText("exploreView.moduleDetailedPopup.batchenrollmentMessage")}
                        onSubmit={function () {
                            me.notifyManagerForApproval(batchId);
                        }} onCancel={function () {
                        Skilltron.app.AppHelper.hideUserAlert();
                    }} ctrCls={"enrollment-popup-alert"}/>
                </SkilltronUI.util.LocalizedOverlay>)
        });
    },

    enrollToNewSkill: function (e, batchId) {
        if (!this.checkCostApproval(batchId)) {
            return;
        }
        this.setState({
            enrollStatus: this.enrollStatus.ENROLLING_TO_NEW_SKILL,
            batchToEnroll: batchId
        });
        var me = this;
        var learnersToAdd = {
            skills: [{
                skillId: this.state.moduleData.skillId
            }],
            isSelfEnrolled: true,
            isSkillDrivenEnrolment: false,
            userContext: Skilltron.app.AppHelper.UserContexts.LEARNER,
            moduleIdsToExclude: [this.state.moduleData.moduleId],
            moduleIdToMap: this.state.moduleData.moduleId
        };

        var saveNewLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/mapSpecificSkillsToUser"),
            parameterString: JSON.stringify(learnersToAdd),
            callback: function (data) {
                var result = JSON.parse(data); // true
                me.state.moduleData.isEnrolledInSkill = true;
                me.checkForApprovalAndEnrollToModule(e, batchId);
            }
        });
        saveNewLearnersOperation.submitRequest({
            errorHandler: me.errorHandler
        });
    },

    checkForApprovalAndEnrollToModule: function(e, batchId, checkConflicts) {
        var isApprovalWorkflowEnabled = this.props.user.getApprovalWorkflowConfig().isEnabled;
        var isFromJourney = this.props.isJourneyMode;
        var elseFunction = () => this.checkForWorkflowRaiseRequest(e, batchId, checkConflicts);

        this.updateRaiseApprovalRequest(this.enrollStatus.RAISE_APPROVAL_REQUEST, batchId);
        return isApprovalWorkflowEnabled && !isFromJourney
                ? this.checkForApprovalWorkflows(elseFunction)
                : this.enrollToModule(e, batchId, checkConflicts);
    },

    checkForApprovalWorkflows: function(elseFunction) {
        const { moduleData, isApprovalWorkflowFetched } = this.state;
        if(!isApprovalWorkflowFetched){
            getMappedWorkflowForEntity(moduleData.moduleId, moduleData.getEntityModuleType())
            .then(response => {
                moduleData.setApprovalWorkflowId(response.workflowId);
                moduleData.setApprovalWorkflowRequestType(response.requestType);
                moduleData.setApprovalWorkflowStatus(response.status);
                this.setState({
                    isApprovalWorkflowFetched: true
                })
                elseFunction();
            })
        }
        else{
            elseFunction();
        }
    },

    checkForWorkflowRaiseRequest: function (e, batchId, checkConflicts) {
        var {
            approvalWorkflowId,
            approvalWorkflowRequestType,
            moduleId,
            name,
            moduleCost,
            approvalWorkflowStatus
        } = this.state.moduleData;

        var entityModuleType = this.state.moduleData.getEntityModuleType()
        if(approvalWorkflowId
            && approvalWorkflowStatus === ApprovalWorkflowStatus.ACTIVE
            && (approvalWorkflowRequestType === ApprovalWorkflowRequestType.SELF || approvalWorkflowRequestType === ApprovalWorkflowRequestType.BOTH)){
            var payload = {
                workflowId: approvalWorkflowId,
                userIds: [
                    this.props.user.userId
                ],
                entityId: moduleId,
                entityName: name,
                entityType: entityModuleType,
                raisedRequestType: Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF,
                cost: moduleCost,
                timezoneOffsetInMins: new Date().getTimezoneOffset()
            }
            if(this.state.moduleData.isClassRoomModule()) {
                var batchName = this.state.classroomBatches?.find(x => x.batchId == batchId)?.batchName;
                payload.batchId = batchId;
                payload.entityName = `${name}~${batchName}`
            }

            raiseRequestForSelfEnroll(moduleId, entityModuleType,  payload)
                .then(response => {
                    var messageText = ""
                    switch(response){
                        case ApprovalRequestRaisedType.bypassRequest:
                            this.enrollToModule(e, batchId, checkConflicts)
                        break;
                        case ApprovalRequestRaisedType.requestRaised:
                            messageText = S.getLocaleText("approvalWorkflow.requestRaised");
                        break;
                        case ApprovalRequestRaisedType.requestAlreadyExists:
                            messageText = S.getLocaleText("approvalWorkflow.requestPending");
                        break;

                    }
                    if(messageText){
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText:(<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay user-alert-overlay"}>
                                                <CorporateUserConfirmationAlertV2
                                                    hideHeaderText={true}
                                                    messageText={messageText}
                                                    displayNoButton={false}
                                                    yesButtonText={"common.okay"}
                                                    onSubmit={this.onPopupclose}
                                                    />
                                            </SkilltronUI.util.LocalizedOverlay>
                                        )
                        });
                    }
                    this.updateRaiseApprovalRequest(null, 0);
                }).catch(()=>{
                    this.updateRaiseApprovalRequest(null, 0);
                })
        }
        else {
            this.enrollToModule(e, batchId, checkConflicts)
        }
    },

    updateRaiseApprovalRequest(value, batchId){
        this.setState({
            enrollStatus: value,
            batchIdInAction : batchId
        })
    },

    enrollToModule: function (e, batchId, checkConflicts) {
        this.hideConflictAlert();
        var { moduleData } = this.state;
        var checkBatchConflicts = typeof checkConflicts === "undefined" && moduleData.isClassRoomModule();
        var me = this;
        if (!this.checkCostApproval(batchId)) {
            return;
        }

        this.setState({
             enrollStatus: this.enrollStatus.ENROLLING_ON_SERVER_SIDE,
            batchToEnroll: batchId
        });

        var moduleTypeInfo = this.getModuleTypeInfo(),
            callType = Heuristix.AjaxCaller.MethodTypes.GET,
            parameterString = null;
        var enrollingUrl = Skilltron.app.AppHelper.getServerUrl(moduleTypeInfo.enrollingUrl.format(moduleData.moduleId));
        if (this.props.currentBatchId !== 0) {
            enrollingUrl = Skilltron.app.AppHelper.getServerUrl(moduleTypeInfo.changeBatchUrl);
            callType = Heuristix.AjaxCaller.MethodTypes.POST;
            parameterString = JSON.stringify({
                moduleId: moduleData.moduleId,
                batchId: batchId,
                currentBatchId: this.props.currentBatchId
            });
        } else {
            if (batchId !== 0) {
                enrollingUrl = enrollingUrl.format(batchId);
            }
            if (moduleData.isClassRoomModule()) {
                enrollingUrl = enrollingUrl.format(this.props.user.userId, this.props.isJourneyMode
                                                    && this.props.journeyEnrollmentType === Skilltron.model.Journey.EnrollmentType.PUSH
                                                        ? Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH
                                                            : Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF);
            }
        }
        if (moduleData.isClassRoomModule()) {
            enrollingUrl = "{0}?checkOverlaps={1}".format(enrollingUrl, checkBatchConflicts);
        }
        if (moduleData.isLiveModule()) {
            enrollingUrl = enrollingUrl.format(LogoLoader.getLogoIdentifier());
            callType = Heuristix.AjaxCaller.MethodTypes.POST;
            parameterString = JSON.stringify({
                moduleId: moduleData.moduleId,
                logoIdentifier: LogoLoader.getLogoIdentifier()
            });
        }
        var enrollToSelfPacedRequest = new Heuristix.AjaxCaller({
            serviceUrl: enrollingUrl,
            callType: callType,
            parameterString: parameterString,
            callback: function (responseText) {
                var response = JSON.parse(responseText);
                if(response.errorCode){
                    if (response.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.EVALUATORS_NOT_ALLOWED_TO_SELFENROLL) {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("exploreView.moduleDetailedPopup.noEnrollmentAllowedMessage")
                        });
                    }
                }
                else{
                    var isEnrolled = true, batches = me.state.classroomBatches;
                    var enrolledBatchIds = me.state.enrolledBatchIds;
                    if (moduleData.isClassRoomModule()) {
                        if (response.isCustomValidationFailed) {
                            me.setState({
                                showCustomValidationAlert: true,
                                customValidationErrorObject: response.customValidationErrorObject,
                                enrollStatus: me.enrollStatus.NOT_ENROLLED
                            });
                            return;
                        }
                        if (typeof response.batchId !== "undefined") {
                            me.setState({
                                conflictedBatch: response,
                                showConflictAlert: true,
                                enrollStatus: me.enrollStatus.NOT_ENROLLED
                            });
                            return;
                        }
                        if (!response.status) {
                            isEnrolled = false;
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: Skilltron.model.skill.ClassRoomModule.enrollmentMessages[response.messageCode]
                            });
                        }
                        var enrolledBatch = batches.find(function (batch) {
                            return batch.batchId === me.state.batchToEnroll;
                        });
                        if (enrolledBatchIds.length > 0 && isEnrolled) {
                            var batchId = 0;
                            if (moduleData.batchInfo) {
                                batchId = moduleData.batchInfo.batchId;
                            }
                            else if (me.props.invitedBatch) {
                                batchId = me.props.invitedBatch.batchId;
                            }
                            var previousBatch = batches.find(function (batch) {
                                return batch.batchId === batchId;
                            });

                            var participantTobeRemoved = previousBatch?.batchParticipants?.find(function (participant) {
                                return participant.participantId === me.props.user.userId;
                            });
                            if (participantTobeRemoved) {
                                var metaObject = participantTobeRemoved.metaInfo ? JSON.parse(participantTobeRemoved.metaInfo) : {};
                                metaObject.batchId = enrolledBatch.batchId;
                                metaObject.enrollmentType = Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF;
                                metaObject.participantMode = enrolledBatch.availableEnrollmentMode;
                                participantTobeRemoved.participantMode = enrolledBatch.availableEnrollmentMode;
                                participantTobeRemoved.enrollmentType = Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF;
                                participantTobeRemoved.batchId = enrolledBatch.batchId;
                                participantTobeRemoved.metaInfo = JSON.stringify(metaObject);
                                enrolledBatch.batchParticipants.push(participantTobeRemoved);
                            }
                            if (previousBatch && previousBatch.allowedEnrollmentType === 0) {
                                previousBatch.availableEnrollmentMode = Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED;
                            }
                            var removedParticipant = previousBatch?.batchParticipants.findAndRemove(function (participant) {
                                return participant.participantId === me.props.user.userId;
                            });
                            var audienceMeta = (moduleData.audienceMeta) ? JSON.parse(moduleData.audienceMeta) : {};
                            enrolledBatch.enrollmentType = Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF;
                            moduleData.batchInfo = enrolledBatch;
                            if (enrolledBatch.availableEnrollmentMode === Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED) {
                                me.props.user.setWalletBalance(me.props.user.walletBalance - moduleData.modulePrice);
                            }
                            if (enrolledBatchIds.length > 0 && me.props.currentBatchId !== 0) {
                                let moduleBatchesList = moduleData.moduleBatches || [];
                                if (moduleBatchesList) {
                                    moduleBatchesList = moduleBatchesList.filter(batch => batch.batchId !== me.props.currentBatchId);
                                }
                                moduleBatchesList.push(enrolledBatch)
                                moduleData.moduleBatches = moduleBatchesList;

                                enrolledBatchIds.remove(me.props.currentBatchId);
                                if (audienceMeta.batchId !== me.props.currentBatchId) {
                                    var additionalMeta = audienceMeta.additionalBatches.find(function (batch) {
                                        return batch.batchId === me.props.currentBatchId;
                                    });
                                    if (additionalMeta) {
                                        additionalMeta.batchId = me.state.batchToEnroll;
                                        additionalMeta.participantMode = enrolledBatch.availableEnrollmentMode;
                                    }
                                } else {
                                    audienceMeta.batchId = me.state.batchToEnroll;
                                    audienceMeta.participantMode = enrolledBatch.availableEnrollmentMode;
                                }
                            }
                            var iltFeatureCheck = me.props.user.getPlatformModuleConfiguration();
                            if (iltFeatureCheck.toEnableMultiBatchSupportForLearners()) {
                                if (me.props.currentBatchId === 0) {
                                    var additionalNewMeta = {
                                        enrollmentType: Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF,
                                        participantMode: enrolledBatch.availableEnrollmentMode,
                                        batchId: me.state.batchToEnroll
                                    };
                                    if (audienceMeta.additionalBatches) {
                                        audienceMeta.additionalBatches.push(additionalNewMeta);
                                    } else {
                                        audienceMeta["additionalBatches"] = [additionalNewMeta];
                                    }
                                }
                                enrolledBatchIds = enrolledBatchIds.concat([me.state.batchToEnroll]);
                            } else {
                                audienceMeta.participantMode = enrolledBatch.availableEnrollmentMode;
                                audienceMeta.batchId = me.state.batchToEnroll;
                                enrolledBatchIds = [me.state.batchToEnroll];
                            }
                            moduleData.audienceMeta = JSON.stringify(audienceMeta);
                        } else if (isEnrolled) {
                            var enrolledMetaData = {
                                enrollmentType: Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF,
                                participantMode: enrolledBatch.availableEnrollmentMode,
                                batchId: me.state.batchToEnroll
                            };
                            moduleData.enrollmentType  = Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF;
                            moduleData.audienceMeta = JSON.stringify(enrolledMetaData);
                            enrolledBatchIds = [me.state.batchToEnroll];
                        }

                    } else if (moduleData.isLiveModule()) {
                        me.setState({
                            liveClassConfig: JSON.parse(responseText)
                        });
                    }

                    if (!moduleData.isClassRoomModule()) {
                        me.props.user.setWalletBalance(me.props.user.walletBalance - moduleData.modulePrice);
                    }

                    me.setState({
                        classroomBatches: batches,
                        enrollStatus: isEnrolled ? me.enrollStatus.COMPLETED : me.enrollStatus.ENROLLING_ON_SERVER_SIDE,
                        showDeclineBtn: false,
                        enrolledBatchIds: enrolledBatchIds
                    }, function () {

                        me.hideWalletDetail();
                        if (moduleData.isClassRoomModule()) {
                            enrolledBatch = batches.find(function (batch) {
                                return batch.batchId === me.state.batchToEnroll;
                            });
                            moduleData.batchInfo = enrolledBatch;
                            if (!moduleData.isEnrolledAlready) {
                                var enrolledMetaData = {
                                    enrollmentType: Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF,
                                    participantMode: enrolledBatch.availableEnrollmentMode,
                                    batchId: me.state.batchToEnroll
                                };
                                var participantEntry = new Skilltron.model.skill.ClassRoomParticipant(
                                    {
                                        batchId: me.state.batchToEnroll,
                                        participantMode: enrolledBatch.availableEnrollmentMode,
                                        enrollmentType: Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.SELF,
                                        participationLog: "",
                                        metaInfo: JSON.stringify(enrolledMetaData)
                                    });
                                enrolledBatch.batchParticipants.push(participantEntry);
                                me.setState({
                                    classroomBatches: batches
                                });
                            }
                        }
                        me.props.onEnrolled(moduleData);
                        Skilltron.app.AppHelper.fire("corporateflow:enrolledToModule", moduleData);
                    });
                    moduleData.setEnrollmentState(isEnrolled);
                    if (moduleData.isMOOCMOdule() && moduleData.moocPartnerId === Skilltron.model.MOOCPartners.Partners.UDEMY) {
                        Skilltron.app.AppHelper.hideUserAlert();
                    } else if (moduleData.isMOOCMOdule() && moduleData.moocPartnerId === Skilltron.model.MOOCPartners.Partners.EDX) {
                        var metaInformation = JSON.parse(moduleData.metaInformation);
                        if (typeof metaInformation.isCertificateTrack === "boolean" && metaInformation.isCertificateTrack === true && me.props.user.email) {
                            me.setState({
                                alertMessage: S.getLocaleText("exploreView.moduleDetailedPopup.edxCertTrackEnrollmentMsg").format(me.props.user.email)
                            });
                        }
                    }
                    if(isEnrolled)
                    {
                        me.setState();
                    }
                    /*if (isEnrolled) {
                        me.state.moduleData.setParticipantStatus(Skilltron.model.skill.SkillModule.ParticipantMode.WAITING);
                        setTimeout(function () {
                            me.state.moduleData.setParticipantStatus(Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED);
                            me.setState({});
                        }, 3000);
                    }*/
                }
            }
        });
        enrollToSelfPacedRequest.submitRequest({
            errorHandler: me.errorHandler
        });
    },

    errorHandler: function(status, statusText, responseText){
        var response = JSON.parse(responseText);
        if(response.errorCode === "MODULE_LOCKED_IN_JOURNEY"){
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("exploreView.moduleDetailedPopup.moduleLockedInJourney")
            });
        }
        if(response.errorCode === "USER_MARKED_PRESENT")
        {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillsView.errorMessage.moveUsersError")
            });
        }
    },

    checkAndRenderBannedAlert: function () {
        if (this.state.showCustomValidationAlert) {
            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay conflict-batch-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={this.state.customValidationErrorObject.errorMessage}
                        ctrCls={"enrollment-popup-alert"}
                        displayNoButton={false}
                        yesButtonText={S.getLocaleText("common.okayButton")}
                        onSubmit={this.hideBannedAlert}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }
    },

    hideBannedAlert: function () {
        this.setState({
            showCustomValidationAlert: false
        });
    },

    checkAndRenderConflictAlert: function () {
        if (this.state.showConflictAlert) {
            var conflictedBatch = this.state.conflictedBatch;
            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay conflict-batch-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={S.getLocaleText("exploreView.moduleDetailedPopup.selfenrollbatchConflictmessage").format(conflictedBatch.moduleName, conflictedBatch.batchName, moment(conflictedBatch.batchStartDate).format("MMM D, Y hh:mm A"))}
                        ctrCls={"enrollment-popup-alert"}
                        displayNoButton={true}
                        noButtonText={S.getLocaleText("common.cancelButton")}
                        yesButtonText={S.getLocaleText("exploreView.moduleDetailedPopup.enrollButton")}
                        onCancel={this.hideConflictAlert}
                        onSubmit={this.checkForApprovalAndEnrollToModule.bind(null, null, this.state.batchToEnroll, false)}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }
    },

    hideConflictAlert: function () {
        this.setState({
            conflictedBatch: null,
            showConflictAlert: false
        });
    },

    checkAndRenderEdXCouponMessage: function () {
        if (this.state.alertMessage) {
            var me = this;
            return (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={this.state.alertMessage}
                        ctrCls={"enrollment-popup-alert"}
                        displayNoButton={false}
                        yesButtonText={S.getLocaleText("common.okayButton")}
                        onSubmit={function () {
                            me.setState({alertMessage: null});
                        }}/>
                </SkilltronUI.util.LocalizedOverlay>);
        }
    },

    renderRecommendedModules: function () {
        var toRender = [];
        var sectionCount = 0;
        if (this.state.tabViewState === this.tabViewState.RECOMMENDATION_TAB) {
            if (this.state.recommendations.similar.length > 0) {
                sectionCount++;
                toRender.push(
                    <div ref="similarSection">
                        <div className="heading">
                            Similar ({this.state.recommendations.similar.length})
                            <SkilltronUI.util.Tooltip
                                message={S.getLocaleText("exploreView.moduleDetailedPopup.relatedSkillMsg")}>
                                <AppIcon iconCls="icon-questions" ctrCls="recommendation-help-icon"/>
                            </SkilltronUI.util.Tooltip>
                        </div>
                        {this.renderModuleListing(this.state.recommendations.similar, "similarModules")}
                    </div>
                );
            }
            if (this.state.recommendations.sameTrack.length > 0) {
                sectionCount++;
                toRender.push(
                    <div ref="sameTrackSection">
                        <div className="heading">
                            Same-Track ({this.state.recommendations.sameTrack.length})
                            <SkilltronUI.util.Tooltip
                                message={S.getLocaleText("exploreView.moduleDetailedPopup.relatedTogetherSkillMsg")}>
                                <AppIcon iconCls="icon-questions" ctrCls="recommendation-help-icon"/>
                            </SkilltronUI.util.Tooltip>
                        </div>
                        {this.renderModuleListing(this.state.recommendations.sameTrack, "sameTrackModules")}
                    </div>
                );
            }
            if (this.state.recommendations.interesting.length > 0) {
                sectionCount++;
                toRender.push(
                    <div ref="interestingSection">
                        <div className="heading">
                            Interesting ({this.state.recommendations.interesting.length})
                            <SkilltronUI.util.Tooltip
                                message={S.getLocaleText("exploreView.moduleDetailedPopup.notRelatedSkillMsg")}>
                                <AppIcon iconCls="icon-questions" ctrCls="recommendation-help-icon"/>
                            </SkilltronUI.util.Tooltip>
                        </div>
                        {this.renderModuleListing(this.state.recommendations.interesting, "interestingModules")}
                    </div>
                );
            }
            if (sectionCount == 0) return (null);
            toRender = (
                <div className="module-exploration-recommendation-container">
                    <div className="recommendation-info">
                        {this.state.recommendations.similar.length > 0 ?
                            <span>{this.state.recommendations.similar.length} <a
                                onClick={this.scrollIntoView.bind(this, "similarSection")}>Similar</a></span> : ""}
                        {sectionCount === 3 ? ", " : ""}
                        {this.state.recommendations.sameTrack.length > 0 ?
                            <span>{this.state.recommendations.sameTrack.length} <a
                                onClick={this.scrollIntoView.bind(this, "sameTrackSection")}>Same-Track</a></span> : ""}
                        {sectionCount > 1 ? " and " : ""}
                        {this.state.recommendations.interesting.length > 0 ?
                            <span>{this.state.recommendations.interesting.length} <a
                                onClick={this.scrollIntoView.bind(this, "interestingSection")}>Interesting</a></span> : ""}
                        &nbsp; {S.getLocaleText("common.modules")} found
                    </div>
                    <Scrollbars className="module-exploration-recommendation-listing">
                        {toRender}
                    </Scrollbars>
                </div>
            );
        }
        return toRender;
    },

    scrollIntoView: function (refName) {
        if (this.refs[refName] && this.refs[refName].scrollIntoView) {
            this.refs[refName].scrollIntoView({behavior: 'smooth', block: 'start'})
        }
    },

    renderModuleListing: function (modules, refValue) {
        var me = this;
        return (
            <div className={"module-recommendation-container"}>
                <div
                    className={"full-height recommended-module-container position-relative my-recommendations-landing-page"}>
                    <div className={"modules-container recommendations"}>
                        <div className={"full-height recommended-modules"}>
                            <div className="full-height module-category recommended-modules-row">
                                <AppButton buttonCls="show-more-button" buttonLabel="" buttonIconCls="icon-right-arrow"
                                           clickHandler={this.showMore.bind(null, refValue)}/>
                                <Scrollbars className={"module-recommendation-list-view"} ref={refValue} id={refValue}
                                            autoHide>
                                    <div className="module-listing loaded">
                                        {
                                            modules.map(function (module, i) {
                                                return <SkilltronUI.view.exploration.ModuleExplorationItemView
                                                    key={module.moduleId}
                                                    user={me.props.user}
                                                    userContext={me.props.userContext}
                                                    moduleData={module}
                                                    showSkillInfo={true}
                                                    onModuleItemClick={me.showModuleDetails}/>
                                            })
                                        }
                                    </div>
                                </Scrollbars>
                                <AppButton buttonCls={"show-prev-button"} buttonLabel=""
                                           buttonIconCls="icon-right-arrow"
                                           clickHandler={this.showPrev.bind(null, refValue)}/>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        );
    },

    showMore: function (id) {
        var elementById = ('#{0}'.format(id));
        var element = $(elementById)["0"];
        var scrollLeft = $(elementById).children(":first").scrollLeft();
        var scrollWidth = this.refs[id].getScrollWidth();
        $(elementById).children(":first").animate({
            scrollLeft: "+=" + element.clientWidth
        }, 500);
    },

    showPrev: function (id) {
        var elementById = ('#{0}'.format(id));
        var element = $(elementById)["0"],
            scrollLeft = $(elementById).children(":first").scrollLeft();
        $(elementById).children(":first").animate({
            scrollLeft: scrollLeft - (element.clientWidth)
        }, 500);
    },

    showModuleDetails: function (module) {
        var extraCls = (this.props.isJourneyMode) ? "journey-mode" : "";
        var moduleDetailsRender = (
            <SkilltronUI.view.exploration.ModuleExplorationDetailedView key={module.moduleId}
                                                                        moduleData={module}
                                                                        userContext={this.props.userContext}
                                                                        user={this.props.user}
            />
        )
        if (module.isArtifact()) {
            moduleDetailsRender = (
                <SkilltronUI.view.exploration.ModuleExplorationDetailedView key={module.moduleId}
                                                                            moduleData={module}
                                                                            user={this.props.user}
                                                                            userContext={this.props.userContext}
                                                                            viewSource={Skilltron.model.Artifact.ViewSource.RELATED}
                                                                            onModuleOpen={this.props.onModuleOpen}
                />
            )
        }
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay {0}".format(extraCls)}>
                    {moduleDetailsRender}
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    isModuleAuthor: function () {
        return this.state.moduleData.authorUserId === this.props.user.userId && !this.props.includeFiltersInResponse
    },

    getJoinNowLinkForSession (session, batch) {
        const sessionObject = new Skilltron.model.skill.ClassRoomSession(Object.assign({}, session));
        const { sessionStartDate, sessionEndDate, liveProviderDetail = {} } = session;
        const endDateNotPassed = moment().isSameOrBefore(moment(sessionEndDate), "day");
        let textToDisplay = " - ";
        let onClickFunc = Utils.emptyFn;
        let isDisabled = true;

        // For End Date Passed Sessions - "Session Ended"
        if (!endDateNotPassed) {
            textToDisplay = S.getLocaleText("learningTeams.listing.sessionEnded")
        } else if (
            Object.keys(liveProviderDetail).length !== 0
            && (sessionObject.isGameinarSession() || moment(sessionStartDate) <= moment())
            && batch.batchStatus !== Skilltron.model.skill.SkillModule.States.COMPLETED
        ) {
        // Not completed batch and start date passed - "Join Now"
            onClickFunc = this.joinGameinarSession.bind(this,session);
            isDisabled = false;
            textToDisplay = S.getLocaleText("learningTeams.listing.joinNowButton")
        }

        return <div onClick={onClickFunc} className={`live-join-now ${isDisabled ? "disabled" : ""}`}>
            {textToDisplay}
        </div>
    },

    renderVersionAndInfo: function(){
        const { moduleData } = this.state;
        const { user } = this.props;
        const canRenderVersionDropDown = moduleData.isVersionedModule() && isVersionEnabled(user);

        return canRenderVersionDropDown && (
                    <DetailViewDropdown ctrCls="versioning-ctr module-detailed-view"
                                        moduleData={moduleData}
                                        onVersionChange={this.onVersionChange}/>
                )
    },

    onVersionChange(selectedVersionId) {

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")})

        const { userContext, isLearnerSearchView = false } = this.props;
        const { moduleData, moduleVersionList = [] } = this.state;
        const { versionList = [] } = moduleData;
        const isSkillMaster = userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER;
        const moduleModelClass = isSkillMaster ? Skilltron.model.skill.SkillModule : Skilltron.model.skill.LearnerSkillModule;
        const selectedModuleVersion = moduleVersionList.find(({moduleId}) => (moduleId === selectedVersionId));

        const processModuleAndActivities = (moduleResponse, activitiesResponse) => {
            const activities = activitiesResponse.map(activity => new Skilltron.model.LearnerActivity(activity));
            const moduleVersions = selectedModuleVersion ? [...moduleVersionList] :  [...moduleVersionList , moduleResponse];
            const enrollStatus = moduleResponse?.isEnrolledAlready ? this.enrollStatus.COMPLETED : this.enrollStatus.NOT_ENROLLED;

            this.setState({
                learners: [],
                offset: 0,
                totalAudienceCount: 0,
                loadingLearners: true,
                activities,
                moduleData: moduleResponse,
                moduleVersionList: moduleVersions,
                enrollStatus
            }, () => {
                this.getModuleAndActivitiesDetailsForLearner(false);
            });
        };

        if (selectedModuleVersion) {
          const { activities = [] } = selectedModuleVersion;
          processModuleAndActivities(selectedModuleVersion, activities);
        } else {
          getModuleDetailWithActivities(selectedVersionId, userContext, isLearnerSearchView)
            .then(response => {
                if(response){
                    const moduleResponse = new moduleModelClass(response);
                    const { activities = [] } = moduleResponse;

                    moduleResponse.setVersionList(versionList);
                    moduleResponse.setEnrollmentState(true);

                    processModuleAndActivities(moduleResponse, activities);
                }
            });
        }
    },

    renderModuleBatchInstructors () {
        let toRender = "";
        if (this.state.tabViewState === this.tabViewState.CLASSROOM_INSTRUCTORS_TAB) {
            toRender = <ClassroomInstructorListView moduleId={this.state.moduleData.moduleId}/>
        }
        return toRender;
    },

    enrollStatus:{
        NOT_ENROLLED : 1,
        ENROLLING_ON_SERVER_SIDE : 2,
        COMPLETED : 3,
        ENROLLING_TO_NEW_SKILL : 4,
        RAISE_APPROVAL_REQUEST: 5
    },

    tabViewState : {
        DESCRIPTION_TAB: 1,
        ACTIVITIES_TAB: 2,
        AUDIENCE_TAB: 3,
        CLASSROOM_BATCHES_TAB:4,
        TARGET_LEARNERS_TAB: 5,
        RECOMMENDATION_TAB: 6,
        PRE_READ_MODULE_TAB: 7,
        ATTRIBUTES_TAB: 8,
        AI_SUMMARY_TAB: 9,
        CLASSROOM_INSTRUCTORS_TAB: 10
    },

    viewState:{
        MODULE_DETAILED_VIEW: 1,
        REPORTEES_SELECTION: 2,
        GEO_LOCATION: 3
    },

    batchesView:{
        ALL: 1,
        ENROLLED: 2,
        OPEN_TO_ENROLL: 3
    }

});

const SORT_OPTION = {
    batchNameAsc: {
        sortOrder: Skilltron.model.SortOrder.ASC,
        sortColumn: "batchName",
        label: S.getLocaleText("exploreView.moduleDetailedPopup.batchSortOptions.nameAtoZLbl")
    },
    batchNameDesc: {
        sortOrder: Skilltron.model.SortOrder.DESC,
        sortColumn: "batchName",
        label: S.getLocaleText("exploreView.moduleDetailedPopup.batchSortOptions.nameZtoALbl")
    },
    batchStartDateAsc: {
        sortOrder: Skilltron.model.SortOrder.ASC,
        sortColumn: "batchStartDate",
        label: S.getLocaleText("exploreView.moduleDetailedPopup.batchSortOptions.batchStartDateAscLbl")
    },
    batchStartDateDesc: {
        sortOrder: Skilltron.model.SortOrder.DESC,
        sortColumn: "batchStartDate",
        label: S.getLocaleText("exploreView.moduleDetailedPopup.batchSortOptions.batchStartDateDescLbl")
    },
    batchEndDateAsc: {
        sortOrder: Skilltron.model.SortOrder.ASC,
        sortColumn: "batchEndDate",
        label: S.getLocaleText("exploreView.moduleDetailedPopup.batchSortOptions.batchEndDateAscLbl")
    },
    batchEndDateDesc: {
        sortOrder: Skilltron.model.SortOrder.DESC,
        sortColumn: "batchEndDate",
        label: S.getLocaleText("exploreView.moduleDetailedPopup.batchSortOptions.batchEndDateDescLbl")
    }
}
