Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

import FloatingMessageBox from '../../../components/FloatingMessageBox';
import Toast from '../../../components/Toast';
import CorporateUserConfirmationAlertV2 from "../../../components/CorporateUserConfirmationAlertV2";
import { checkAuthorCredentials, AuthErrorTypes, SyncStatuses, SyncTypes } from '../../../helpers/ILTLiveHelper/DelegatesMsTeamsHelper';
import GenericConfirmationModal from '../../../components/modals/GenericConfirmationModal';
import TrainerUtilizationDialog from './TrainerUtilizationDialog';
import { ActionTypeEnum } from '../../../components/modals/GenericConfirmationModal';

SkilltronUI.view.skilldetail.ClassRoomModuleTrackingManager = React.createClass({
    mixins: [
        SkilltronUI.mixin.DataFetchAndDisplayMixin,
        SkilltronUI.mixin.ExternalAuthenticationMixin,
        SkilltronUI.mixin.ProgressExportMixin
    ],

    propTypes: {
        moduleData: React.PropTypes.object,
        onModuleStateUpdate: React.PropTypes.func,
        onNavigationClick: React.PropTypes.func,
        canEdit: React.PropTypes.bool,
        user: React.PropTypes.object,
        onDataFectched: React.PropTypes.func,
        queryParams: React.PropTypes.object
    },

    getDefaultProps: function() {
        return {
            canEdit: true,
            onDataFectched: Utils.emptyFn,
            queryParams: {}
        }
    },

    getInitialState: function() {
        return {
            viewState: 1, // 1 - Completion Marking, 2 - Attendance Marking
            sessionParticipants: [],
            sessionParticipantsMirror: [],
            moduleBatches: [],
            selectedBatchId: 0,
            selectedSessionId: 0,
            updateKey: new Date().valueOf(),
            showQRCode: false,
            localFileSelector: null,
            currentBatchProofs: [],
            offset: 0,
            totalCount: 0,
            isFetching: false,
            fetchCount: 0,
            showSyncFailedToast: false,
            sortBy: {},
            isDownloading: false,
            moocPartners: [],
            filterValue: null,
            isAttendanceChanged: false,
            attendanceMarkedLearnersCount: 0,
            showAttendanceMarkedAlert: false,
            batchSessionToBeChanged: null,
            showTrainerUtilization: false,
            trainerUtilization: null,
            syncStatus: 0,
            syncType: 0,
            attendanceMarkedOn: null,
            attendanceMarkedBy: "",
            syncInitiatedTime: null,
            isUnmarkedUserPresent: 0,
            attendanceMarkingStatus: 0
        }
    },

    componentDidMount: function() {
        this.getAllMoocPartners();
        this.getModuleBatches();
        this.updateBatch = setInterval(() => {
            this.checkAndUpdateSelectedbatch();
          }, 60000); //updating the batch every 1 min if the sync is in progress or attendance marking is on going
    },


    checkAndUpdateSelectedbatch: function (){
        const { syncStatus, selectedBatchId, selectedSessionId, syncType, attendanceMarkingStatus } = this.state;
        if ((syncType === SyncTypes.LIVE_PROVIDER &&
            (syncStatus === SyncStatuses.INITIATED || syncStatus === SyncStatuses.REPORT_RECEIVED)) || attendanceMarkingStatus > 0) {
            this.updateSelectedBatchAndSession(selectedBatchId, selectedSessionId);
        }
    },

    componentWillUnmount: function() {
        if (this.updateBatch) {
            clearInterval(this.updateBatch); // Clear the interval if it's set
        }
    },

    showEmptyData: function() {},

    showFetchingMessage: function() {
        var infoFetchMessage = S.getLocaleText("skillDetailedView.creation.fetchingCompletionReportText").format(this.props.moduleData.name);
        return <SkilltronUI.util.EmptyDataView
            ctrCls="col-xs-12 class-room-view classroom-engage-container"
            iconCls="icon-module2"
            displayMsg={infoFetchMessage}
            displayAddBtn={false}/>;
    },

    showData: function() {
        const { user, canEdit, onNavigationClick } = this.props;
        const { selectedBatchId, sessionParticipants, moduleBatches, attendanceMarkingStatus} = this.state;
        if (!user.canDeliverClassroomModules() && !user.canAddClassroomBatch()) {
            if (!canEdit) {
                return <SkilltronUI.util.EmptyDataView
                    ctrCls="col-xs-12 class-room-view classroom-engage-container"
                    iconCls="icon-module2"
                    btnIconCls={"icon-completedmodule"}
                    displayMsg={S.getLocaleText("skillDetailedView.creation.notHaveAccessMsg")}/>;
            }
        }
        let buttonContainerCls = "creation-btns", buttons = "", isCompleted = false, exportBtn = "", importBtn = "";
        let selectedSession;
        const selectedBatch = moduleBatches?.find((batch)=> batch.batchId === selectedBatchId);
        const canSaveAttendance = attendanceMarkingStatus == 0;
        if (moduleBatches.length > 0) {
            selectedSession = this.renderSelectedSession(selectedBatch);
            isCompleted = (selectedBatchId === 0 || selectedBatch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED);
        } else {
            return <SkilltronUI.util.EmptyDataView
                ctrCls="col-xs-12 class-room-view classroom-engage-container"
                iconCls="icon-module2"
                btnLabel={S.getLocaleText("skillDetailedView.creation.markAsCompleteLabel")}
                btnIconCls={"icon-completedmodule"}
                displayMsg={S.getLocaleText("skillDetailedView.creation.noBatchAvailableLabel")}
                displayAddBtn={false}/>;
        }
        let toRender = this.renderReport();
        if (this.isSaveNeeded()) {
            buttonContainerCls += " highlighted";
        } else {
            exportBtn = <AppButton buttonLabel={S.getLocaleText("common.export")}
                                   buttonCls="classroom-main-btn"
                                   disabled={!this.canEnableExport()}
                                   buttonIconCls="icon-importnexport"
                                   clickHandler={this.exportDrilldownData}/>
            if (selectedBatchId !== 0) {
                importBtn = <AppButton buttonLabel={S.getLocaleText("common.import")}
                                       buttonCls="classroom-main-btn"
                                       buttonIconCls="icon-download"
                                       clickHandler={this.checkSyncTypeAndProceedImport}/>
            }
        }

        let previousBtn = "";
        if (user.canAddClassroomModules()) {
            previousBtn = <AppButton
                buttonLabel={S.getLocaleText("common.previousButton")}
                buttonCls={"classroom-main-btn previous-step"}
                buttonData={1}
                clickHandler={onNavigationClick}
                buttonIconCls="icon-previous"/>;
        }

        buttons = (
            <div className={"text-center buttons-ctr creation-btns highlighted"}>
                {previousBtn}
                {exportBtn}
                {importBtn}
                <AppButton
                    buttonLabel={S.getLocaleText("common.saveButton")}
                    buttonCls="classroom-main-btn"
                    disabled={!canSaveAttendance}
                    buttonIconCls="icon-save"
                    clickHandler={this.updateParticipationLog}/>
            </div>);

        const batchSelector = this.renderBatchSelector();
        let publishedBatchCls = this.isSelectedBatchPublished() ? "published-batch " : "";
        publishedBatchCls += selectedBatchId === 0 ? "all-batches " : "";
        publishedBatchCls += sessionParticipants.length === 0 ? "empty-participants": " ";

        const isPrivacyControlEnabled = user.isPrivacyControlEnabled();
        const piiMessageDetails = Skilltron.app.AppHelper.getPIIFloatingMessageDetails();
        const piiAlert = isPrivacyControlEnabled
            ? (<div className="pii-alert-container">
                <FloatingMessageBox
                    ctrCls="pii-message-udf"
                    type = "info"
                    messageTitle={piiMessageDetails.messageTitle}
                    message={piiMessageDetails.messageForAsset}
                />
            </div>)
            : null;

        return <div className="survey-container">
                <Scrollbars className={"survey-analytics-container"}>
                    <div className="col-xs-12 col-md-10 col-sm-12 col-md-offset-1 analytics-details">
                    {batchSelector}
                    {piiAlert}
                    {this.renderStrictAdherenceMessage(selectedBatch)}
                    {this.renderQRCode()}
                    </div>
                    <div className={`col-xs-12 col-md-10 col-md-offset-1 data-input-form classroom-creation classroom-tracking-container ${publishedBatchCls}`}>
                        {toRender}
                    </div>
                    {this.showAttendanceMarkedAlert()}
                    {this.showChangesAlert()}
                    {this.checkAndRenderAbsentUnmarkedParticipantsAlert()}
                </Scrollbars>
                {this.state.showSyncFailedToast && this.renderSyncFailedToast()}
                {this.renderTrainerUtilization(selectedBatch)}
            </div>;
    },

    isSelectedBatchPublished: function() {
        return this.isPublishedBatch() && this.state.selectedBatchId !== 0;
    },

    renderStrictAdherenceMessage: function(selectedBatch){
        if (selectedBatch && (selectedBatch.isStrictAdherence || selectedBatch.isStrictAdherenceForLearners)) {
            return (
                <div className={"strict-adherence-display"}>
                    <div className={"strict-adherence-message"}>
                        <div className="info-message-icon">
                            <AppIcon iconCls={"corp-info-icon"} isNewIcon={true}/>
                        </div>
                        {
                            selectedBatch.isStrictAdherence
                                ? S.getLocaleText("skillDetailedView.creation.strictTrackMessage")
                                : selectedBatch.isStrictAdherenceForLearners
                                    ? S.getLocaleText("skillDetailedView.creation.strictTrackMessageForLearner")
                                    : null
                        }
                    </div>
                </div>);
        }
        return "";
    },

    toggleAllLearnersAttendance: function (isNotChecked, event, attendanceToSet, selectedParticipants= {}) {
        let participants = selectedParticipants?.learnerData;
        this.setState({
            isAttendanceChanged: true,
            attendanceMarkedLearnersCount : participants?.length
        });
        const allParticipants = this.state.sessionParticipants;
        const { UNMARKED } = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus;
        const { selectedSessionId } = this.state;
        const filteredParticipants = allParticipants.filter(item => !participants.some(userName => userName === item.userName));

        if (!isNotChecked) {
            participants?.forEach(participant => {
                if (typeof participant.participationLog === "string") {
                    var participationLog = JSON.parse(participant.participationLog);
                    participationLog.attendance = attendanceToSet;
                    if (selectedSessionId !== 0) {
                        var currentSessionLog = participant.sessionParticipationLog.find(log => log.sessionId === selectedSessionId);
                        currentSessionLog.attendance = attendanceToSet;
                        participationLog.sessionParticipationLog = participant.sessionParticipationLog;
                    }
                    participant.participationLog = JSON.stringify(participationLog);
                }
                else {
                    participant.participationLog.attendance = attendanceToSet;
                }

                participant.attendance = attendanceToSet;
            });
        } else {
            participants?.forEach(participant => {
                if (typeof participant.participationLog === "string") {
                    var participationLog = JSON.parse(participant.participationLog);
                    participationLog.attendance = UNMARKED;
                    if (selectedSessionId !== 0) {
                        var currentSessionLog = participant.sessionParticipationLog.find(log => log.sessionId === selectedSessionId);
                        currentSessionLog.attendance = UNMARKED;
                        participationLog.sessionParticipationLog = participant.sessionParticipationLog;
                    }
                    participant.participationLog = JSON.stringify(participationLog);
                }
                else {
                    participant.participationLog.attendance = UNMARKED;
                }

                participant.attendance = UNMARKED;
            });
        }
        participants=participants.concat(filteredParticipants).sort((a, b) => a.userName.localeCompare(b.userName));
        this.setState({
            sessionParticipants: participants
        }, () => {
            const { selectedBatchId, moduleBatches } = this.state;
            const currentBatch = moduleBatches.find(batch => batch.batchId === selectedBatchId);
            if (currentBatch) {
                currentBatch.batchParticipants = participants;
                this.setIsAttendanceMarked(currentBatch);
            }
        });
    },

    renderQRCode: function() {
        if (!this.state.showQRCode) {
            return null;
        }
        const {selectedBatchId, selectedSessionId, moduleBatches} = this.state;
        const { moduleData } = this.props;
        const qrCodeValue = JSON.stringify({
            moduleId: moduleData.moduleId,
            batchId: selectedBatchId,
            sessionId: selectedSessionId
        });
        const curBatch = moduleBatches.find(({batchId}) => batchId === selectedBatchId);
        const curSession = curBatch.iltBatchSessions
            .find(({moduleSessionRecordId}) => moduleSessionRecordId === selectedSessionId);
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.view.skilldetail.ClassRoomModuleBatchQRCodeView
                    moduleName={moduleData.name}
                    batchName={curBatch.batchName}
                    sessionName={curSession.sessionName}
                    sessionStartDate={curSession.sessionStartDate}
                    sessionEndDate={curSession.sessionEndDate}
                    qrCodeValue={qrCodeValue}
                    qrValiditySetting={moduleData.qrValiditySetting}
                    onClose={this.hideQRCode}/>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    isBatchCompleted: function() {
        var selectedBatch = this.state.moduleBatches.find(function (batch) {
            return batch.batchId === this.state.selectedBatchId;
        }, this);
        return (this.state.selectedBatchId === 0 || selectedBatch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED);
    },

    isSessionCompleted: function(){
        const { COMPLETED } = Skilltron.model.skill.ClassRoomSession.SessionStatus;
        let selectedSession = this.getCurrentSessionDetails();
        return (selectedSession && selectedSession.status === COMPLETED);
    },

    isAttendanceMarked: function() {
        const selectedBatch = this.state.moduleBatches.find((batch)=> batch.batchId === this.state.selectedBatchId);
        return (selectedBatch && selectedBatch.isAttendanceMarked);
    },

    isBatchHasLearners: function() {
        return this.state.sessionParticipants.length > 0;
    },

    isStrictAdherenceOfDateAndLocation: function (type) {
        const { selectedBatchId } = this.state;
        const selectedBatch = this.state.moduleBatches.find((batch)=> batch.batchId === selectedBatchId);
        if (type == 'LEARNERS'){
            return selectedBatch && selectedBatch.isStrictAdherenceForLearners;
        }
        return selectedBatch && selectedBatch.isStrictAdherence;
    },

    getCurrentSessionDetails: function(){
        var selectedBatch = this.state.moduleBatches?.find(function (batch) {
            return batch.batchId === this.state.selectedBatchId;
        }, this);
        return selectedBatch ? this.renderSelectedSession(selectedBatch) : null;
    },

    toDisableImport: function(){
        const {syncType, syncStatus} = this.state;
        var selectedSession = this.getCurrentSessionDetails();
        return (selectedSession && selectedSession?.isDelegatedMsSession()
             && syncType == SyncTypes.LIVE_PROVIDER
              && [SyncStatuses.INITIATED, SyncStatuses.REPORT_RECEIVED].includes(syncStatus))
    },

    updateBatchProofs: function (proofs) {
        this.setState({
            currentBatchProofs: proofs
        }, function() {
            this.props.onDataFectched();
        });
    },

    isProofAttached: function() {
        const selectedBatch = this.state.moduleBatches.find((batch)=> batch.batchId === this.state.selectedBatchId);
        return ((selectedBatch && !selectedBatch.isPhotoProofRequired) || this.state.currentBatchProofs.length > 0);
    },

    isPublishedBatch: function() {
        const selectedBatch = this.state.moduleBatches.find((batch)=> batch.batchId === this.state.selectedBatchId);
        return selectedBatch && (selectedBatch.batchStatus === Skilltron.model.skill.SkillModule.States.PUBLISHED);
    },

    exportToExcel: function() {
        var summary = {};
        if (this.state.selectedBatchId !== 0) {
            var selectedBatch = this.state.moduleBatches.find((batch)=> batch.batchId === this.state.selectedBatchId);

            var instructors = "", instructorUserNames = "";
            if (selectedBatch.batchInstructors.length > 0) {
                var instructorNames = selectedBatch.batchInstructors.map(function (instructor) {
                    return instructor.instructorName;
                });
                var instructorIds = selectedBatch.batchInstructors.map(function (instructor) {
                    return instructor.userName;
                });
                instructors = instructorNames.join(", ");
                instructorUserNames = instructorIds.join(", ");
            }
            summary[S.getLocaleText("skillDetailedView.creation.batchInstructors")] = instructors;
            summary[S.getLocaleText("skillDetailedView.creation.batchInstructorIdsLabel")] = instructorUserNames;
            summary[S.getLocaleText("skillDetailedView.creation.sectionNeedstobeRemovedifAttendanceUpload")] = "";
        } else {
            var instructorsDetails = [];

            this.state.moduleBatches.forEach(function(batch) {
                var instructors = batch.batchInstructors.map(function(instructor){
                    return instructor.instructorName
                }).join(", ");
                var instructorUserNames = batch.batchInstructors.map(function(instructor){
                    return instructor.userName
                }).join(", ");

                instructorsDetails.push({
                    batchId: batch.batchId,
                    instructors: instructors,
                    instructorUserNames: instructorUserNames
                });
            })
        }

        var reporteeData = {
            requestData: {
                moduleId: this.props.moduleData.moduleId,
                batchId: this.state.selectedBatchId
            },
            summary: summary,
            timezoneOffsetInMins: new Date().getTimezoneOffset(),
            workSheetName: S.getLocaleText("skillDetailedView.creation.attendanceLabel")
        };

        if(this.state.selectedBatchId == 0){
            reporteeData.instructorsDetails = instructorsDetails;
        }

        this.setState({
            isDownloading: true
        }, function() {
            this.getExcelExport("exportIltParticipantAttendance", reporteeData);
        })

    },

    getSyncAlertMsgs: function () {
       let texts = [];
       texts.push(S.getLocaleText("skillDetailedView.delegatedTeams.manualSyncTexts.text1"));
       texts.push(S.getLocaleText("skillDetailedView.delegatedTeams.manualSyncTexts.text2"));
       texts.push(S.getLocaleText("skillDetailedView.delegatedTeams.manualSyncTexts.text3"));
       return texts;
    },

    checkSyncTypeAndProceedImport: function (){
        var selectedSession = this.getCurrentSessionDetails();
        const sanitizedText = S.getLocaleText("skillDetailedView.delegatedTeams.attIrreversibleText").sanitizeForXSS();
        if(selectedSession?.liveProviderDetail?.providerType == Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D && this.state.syncType != SyncTypes.MANUAL){
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"authentication-pop-up"}>
                        <GenericConfirmationModal
                        actionType={ActionTypeEnum.WARNING}
                        headerText = {S.getLocaleText("skillDetailedView.delegatedTeams.switchToManualLabel")}
                        description = {S.getLocaleText("skillDetailedView.delegatedTeams.manualAttendanceAlert")}
                        primaryBtnText= {S.getLocaleText("common.yesProceedLabel")}
                        primaryAction={this.checkAndProceedUpload}
                        secondaryBtnText = {S.getLocaleText("common.cancelButton")}
                        secondaryAction = {()=>{Skilltron.app.AppHelper.hideUserAlert()}}
                        >{this.renderAdditionalTexts(this.getSyncAlertMsgs(), sanitizedText)}
                        </GenericConfirmationModal>
                    </SkilltronUI.util.LocalizedOverlay>
                )
            });
        }
        else{
            this.promptForProgramImportExcelFileSelection();
        }
    },

    checkAndProceedUpload: function () {
        Skilltron.app.AppHelper.hideUserAlert();
        let me =this;
        const obj =  {
            learnerData: me.state.sessionParticipants
        };
        const {
            sessionParticipants,
            moduleBatches,
            selectedBatchId,
            selectedSessionId
        } = this.state;

        let moduleAudience = {
            moduleId: this.props.moduleData.moduleId,
            batchId: selectedBatchId,
            sessionId: selectedSessionId,
            attendanceToMarkForAllLearners: Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED
        };

        this.toggleAllLearnersAttendance(false, null, Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED, obj, true)
        let parTicipationLogOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateAudienceAttendance"),
            parameterString: JSON.stringify(moduleAudience),
            callback: function() {
                const sessionParticipantsMirror = sessionParticipants.map((participant) => Object.assign({}, participant));
                me.setState({
                    displayAttendanceChangedAlert: false,
                    isAttendanceChanged: false,
                    sessionParticipantsMirror: sessionParticipantsMirror
                }, function() {
                    const selectedBatch = moduleBatches.find((batch) => batch.batchId === selectedBatchId);
                    if (selectedBatch) {
                        selectedBatch.batchParticipants = sessionParticipants;
                        me.setIsAttendanceMarked(selectedBatch);
                    }

                });
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        parTicipationLogOperation.submitRequest();

        this.setState({
            syncType: SyncTypes.MANUAL
        })


        this.promptForProgramImportExcelFileSelection();
    },

    promptForProgramImportExcelFileSelection: function() {
        var selectedBatch = this.state.moduleBatches.find(function (batch) {
            return batch.batchId === this.state.selectedBatchId;
        }, this);
        var selectedSession = this.renderSelectedSession(selectedBatch);
        var now = moment(),
            startDate = selectedSession ? selectedSession.sessionStartDate : selectedBatch.batchStartDate;
        var msg = S.getLocaleText("skillDetailedView.creation.importConfirmation");
        if (moment(startDate).isAfter(now)) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: msg
            });
        }
        else if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function() {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function() {
                this.state.localFileSelector.openFileBrowser();
            });
        }
    },

    onLocalFileSelected: function() {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.processingExcel")});
        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/importParticipantAttendance?moduleId={0}&batchId={1}&sessionId={2}".format(this.props.moduleData.moduleId,this.state.selectedBatchId, this.state.selectedSessionId)),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                const parsedResponse = response ? JSON.parse(JSON.parse(response)) : null;
                var parsedResult = parsedResponse.participantLogRequest;
                if(!parsedResponse || parsedResponse.totalRecordImported == 0 ){
                    Skilltron.app.AppHelper.showUserAlert({messageText:S.getLocaleText("common.emptyExcel")});
                    return;
                } else {
                    Skilltron.app.AppHelper.fire("dialogbox:show", {
                        title: <div className="dialog-title">
                            <AppIcon iconCls="fail-v2" isNewIcon={true} ctrCls="warning-icon"/>
                            {S.getLocaleText("skillDetailedView.creation.attendanceImportSummary")}
                        </div>,
                    children: (
                        <div className="attendance-report-ctr">
                            <div className="attendance-report-info">
                                <span>{S.getLocaleText("skillDetailedView.creation.totalLearnersLabel")}</span>
                                <span className="value">{parsedResponse.totalLearnersInSession}</span>
                                <span>{S.getLocaleText("skillDetailedView.creation.totalRecordsImported")}</span>
                                <span className="value">{parsedResponse.totalRecordImported}</span>
                                <div className="attendance-report-info-left-container">
                                    <span>{S.getLocaleText("skillDetailedView.creation.validRecords")}</span>
                                    <span className="value">{parsedResponse.validUsersCount}</span>

                                    <span>{S.getLocaleText("skillDetailedView.creation.invalidRecords")}</span>
                                    <div className="invalid-records-icon-wrapper">
                                        <span className="value">{parsedResponse.invaidUsersCount}</span>
                                        {parsedResponse.invaidUsersCount > 0 ? (
                                            <SkilltronUI.util.Tooltip
                                                message={S.getLocaleText("skillDetailedView.creation.downloadInvalidrRecordTooltip")}
                                                position={Skilltron.model.PositionTypes.TOP}
                                                ctrCls={"batch-info-tooltip tooltip-dark"}
                                            >
                                                <a href={parsedResponse.invalidUsersExcelLink}>
                                                    <AppIcon iconCls="corp-download-icon" isNewIcon={true} ctrCls="download-icon" />
                                                </a>
                                            </SkilltronUI.util.Tooltip>
                                        ) : (
                                            <AppIcon iconCls="corp-download-icon" isNewIcon={true} ctrCls="download-icon-disabled" />
                                        )}
                                    </div>
                                </div>
                            </div>
                            <ul className="attendance-report-list">
                                <li>
                                {S.getLocaleText("skillDetailedView.creation.attendanceReportDescription.validRecordUpdateDescription")}
                                </li>
                                <li>
                                {S.getLocaleText("skillDetailedView.creation.attendanceReportDescription.invalidRecordDescription")}
                                </li>
                                <li>
                                {S.getLocaleText("skillDetailedView.creation.attendanceReportDescription.validRecordReviewDescription")}
                                </li>
                            </ul>
                        </div>
                    ),
                    ctrCls:'attendance-dialogboxCtr',
                    bodyCtrCls:'dialogbox attendance-dialogbox',
                    isDisabledOkButton: parsedResponse.validUsersCount == 0,
                    okButtonLabel: S.getLocaleText("skillDetailedView.creation.ProceedImport"),
                    onOkButtonClick: ()=> {
                        if(me.state.offset < me.state.totalCount){
                            me.getClassRoomParticipants(false, true, me.mapImportedAttendanceToLearner.bind(null, parsedResult));
                        }
                        else{
                            me.mapImportedAttendanceToLearner(parsedResult);
                        }
                        Skilltron.app.AppHelper.fire("dialogbox:hide");
                    },
                    closeButtonLabel: S.getLocaleText("skillDetailedView.creation.cancelImport"),
                    canShowCloseButton : true,
                    onCloseButtonClick: ()=> Skilltron.app.AppHelper.fire("dialogbox:hide"),
                    })
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = null;
                let errorCode;
                try {
                    const responseObj = JSON.parse(response.message);
                    errorCode = responseObj && responseObj?.errorCode ? responseObj.errorCode : null;
                } catch (e) {
                    errorCode = null;
                }
                switch (errorCode) {
                    case "COMMENT_LENGTH_EXCEEDS":
                        errorMessage =  S.getLocaleText("common.commentExceedErrorMessage");
                        break;
                    default:
                        errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                        break;
                }

                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },

    mapImportedAttendanceToLearner: function(parsedResult){
        var participants = this.state.sessionParticipants;
        participants.forEach(function (participant) {
            var newLogRecord = parsedResult.find(function (result) {
                return result.userName.toLowerCase() === participant.userName.toLowerCase();
            });
            if (newLogRecord) {
                if (this.state.selectedSessionId > 0) {
                    var currentSessionLog = (participant.sessionParticipationLog.length > 0)
                        && participant.sessionParticipationLog.find(function (log) {
                            return log.sessionId === this.state.selectedSessionId;
                        }, this);
                    if (newLogRecord.sessionParticipationLog && newLogRecord.sessionParticipationLog.length > 0) {
                        newLogRecord = newLogRecord.sessionParticipationLog.find(function (record) {
                            return record.sessionId === this.state.selectedSessionId;
                        }, this);
                    }
                    if (currentSessionLog) {
                        currentSessionLog.attendance = newLogRecord.attendance;
                        currentSessionLog.comments = newLogRecord.comments;
                    } else {
                        participant.sessionParticipationLog.push({
                            sessionId: this.state.selectedSessionId,
                            attendance: newLogRecord.attendance,
                            comments: newLogRecord.comments
                        });
                    }

                    participant.participationLog = JSON.stringify({
                        attendance: newLogRecord.attendance,
                        batchId: participant.batchId,
                        comments: newLogRecord.comments,
                        sessionParticipationLog: participant.sessionParticipationLog
                    });
                } else {
                    participant.attendance = newLogRecord.attendance;
                    participant.comments = newLogRecord.comments;
                    var participantLogObject = {
                        attendance: participant.attendance,
                        batchId: participant.batchId,
                        isByQrCode: participant.isByQrCode,
                        scannedOn: participant.scannedOn,
                        comments: participant.comments
                    };
                    participant.participationLog = JSON.stringify(participantLogObject);
                }
            }
        }, this);
        this.setState({
            updateKey: new Date().valueOf(),
            sessionParticipants: participants
        }, function() {
            var currentBatch = this.state.moduleBatches.find(function (batch) {
                return batch.batchId === this.state.selectedBatchId;
            }, this);
            if (currentBatch) {
                currentBatch.batchParticipants = participants;
                this.setIsAttendanceMarked(currentBatch);
            }
            this.updateParticipationLog();
        });
    },

    renderSelectedSession: function (selectedBatch) {
        const { selectedSessionId } = this.state;
        return selectedBatch?.iltBatchSessions?.find((s)=> s.moduleSessionRecordId === selectedSessionId);
    },

    onBatchOrSessionDropdownChange (ref, isOpen) {
        if (this.refs[ref]) {
            if (isOpen) {
                this.refs[ref]?.classList?.add("is-open")
            } else {
                this.refs[ref]?.classList?.remove("is-open")
            }
        }
    },

    onBatchChange: function  (batch) {
        if(this.state.isAttendanceChanged && this.state.selectedBatchId != batch.value) {
            this.setState({displayAttendanceChangedAlert: true,
                batchSessionToBeChanged: batch });
        } else {
            this.updateSelectedBatch(batch)
        }
    },

    renderBatchSelectorDropdown (selectedBatch, batchOptions) {
        return <SkilltronUI.util.Tooltip
            key={this.state.selectedBatchId}
            message={selectedBatch?.batchName || ""}
            position={Skilltron.model.PositionTypes.BOTTOM}
            ctrCls={"batch-info-tooltip tooltip-dark"}
        >
            <SelectControl
                key={new Date().valueOf()}
                value={this.state.selectedBatchId}
                ctrCls="col-xs-12 type-selector"
                clearable={false}
                searchable={true}
                onChange={this.onBatchChange}
                options={batchOptions}
                onOpen={() => this.onBatchOrSessionDropdownChange("batch_selector", true)}
                onClose={() => this.onBatchOrSessionDropdownChange("batch_selector", false)}/>
        </SkilltronUI.util.Tooltip>
    },

    authenticateDelegatedProvider: function () {
        const { selectedBatchId } = this.state;
        const selectedBatch = this.state.moduleBatches.find((b)=> b.batchId === selectedBatchId);
        this.authenticateProvider(selectedBatch)
    },

    renderBatchSelector: function() {
        const moduleBatches = this.state.moduleBatches.filter((b)=> !b.isNominationBatch);
        if(moduleBatches.length === 0) {
            return null;
        }
        const { selectedSessionId, selectedBatchId, isFetching, attendanceMarkingStatus } = this.state;
        let batchStart = "", batchEnd = "", sessionStart = "",
            sessionEnd = "", selectedSession = null,allCls = selectedBatchId === 0 ? "all-batch":"";

        const isPublishedBatch = this.isPublishedBatch();
        const selectedBatch = this.state.moduleBatches.find((b)=> b.batchId === selectedBatchId);
        if (selectedBatch) {
            selectedSession = this.renderSelectedSession(selectedBatch);
            batchStart = moment(selectedBatch.batchStartDate).format('MMM DD,YYYY HH:mm');
            batchEnd = moment(selectedBatch.batchStartDate).isSame(moment(selectedBatch.batchEndDate), 'day')
                ? moment(selectedBatch.batchEndDate).format('HH:mm')
                : moment(selectedBatch.batchEndDate).format('MMM DD,YYYY HH:mm');
        }

        if (selectedSession) {
            sessionStart = moment(selectedSession.sessionStartDate).format('MMM DD,YYYY HH:mm');
            sessionEnd = moment(selectedSession.sessionStartDate).isSame(moment(selectedSession.sessionEndDate), 'day')
                ? moment(selectedSession.sessionEndDate).format('HH:mm')
                : moment(selectedSession.sessionEndDate).format('MMM DD,YYYY HH:mm');
        }

        let batchOptions = [];
        if (moduleBatches.length > 1) {
            batchOptions.push({value: 0, label: S.getLocaleText("common.all")});
        }
        batchOptions = batchOptions.concat(moduleBatches.map((b)=> ({value: b.batchId, label: b.batchName})));
        const toRenderBatch = (
            <div className={`batch-selector ${selectedBatchId === 0 ? "all-selected" : ""}`} ref={"batch_selector"}>
                <span className='selector-label'>{S.getLocaleText("common.publishedBatch")}</span>
                {this.renderBatchSelectorDropdown(selectedBatch, batchOptions)}
                {batchStart && <div className="batch-selector-date">{batchStart} - {batchEnd}</div>}
            </div>
        );
        const toRenderSession = (
            <div className="batch-selector" ref={"session_selector"}>
                {selectedSession && <span className='selector-label'>{S.getLocaleText("common.publishedBatchSession")}</span>}
                {this.renderSessionSelector(selectedSession)}
                {selectedSession && <div className="batch-selector-date">{sessionStart} - {sessionEnd}</div>}
            </div>
        );

        let isLiveProviderMeetingEnabled = false;
        let isLiveProviderMeetingStarted =false;
        let isLiveProviderMeetingSyncCompleted = false;
        let isProviderAuthNeeded = false;
        let isDelegatedProviderSession = false;
        let durationAfterSessionEnd = null;

        if (selectedBatch) {
            isProviderAuthNeeded = selectedBatch.isExternalAuthenticationNeeded();

            if (selectedSession &&
                selectedSession.liveProviderDetail &&
                selectedSession.liveProviderDetail.providerMeetingId) {
                const isBasicGmeet = this.checkProviderIsBasicGmeet(selectedSession.liveProviderDetail.providerType);
                isLiveProviderMeetingEnabled = true;
                if (!isBasicGmeet) {
                    isDelegatedProviderSession = selectedSession.isDelegatedMsSession();
                    durationAfterSessionEnd = moment.duration(moment().diff(moment(selectedSession.sessionEndDate)));
                    if (selectedSession.isProviderMeetingDelivered() || selectedSession.status === Skilltron.model.skill.ClassRoomSession.SessionStatus.DELIVERED) {
                        isLiveProviderMeetingStarted = true;
                    }
                    if (selectedSession.isProviderMeetingSynced()) {
                        isLiveProviderMeetingSyncCompleted = true;
                    }
                }
            }
        }
        const isProofAttached = this.isProofAttached();
        const { COMPLETED } = Skilltron.model.skill.ClassRoomSession.SessionStatus;
        const isSessionCompleted = selectedSessionId && selectedSession && selectedSession.status === COMPLETED;
        const hasSessionCompletionAccess = this.hasSessionCompletionAccess()
        let canCompleteSession = true;
        let errorTip = null;
        if (!isPublishedBatch) {
            errorTip = S.getLocaleText("skillDetailedView.creation.onlyPublishedBatchesCanComplete");
            canCompleteSession = false;
        } else if (!this.isBatchHasLearners()) {
            errorTip = S.getLocaleText("skillDetailedView.creation.onlyBatchesWithUsersCanComplete");
            canCompleteSession = false;
        } else if (!isProofAttached) {
            errorTip = S.getLocaleText("skillDetailedView.creation.proofRequired");
            canCompleteSession = false;
        }
        else if (!hasSessionCompletionAccess){
            errorTip = S.getLocaleText("skillDetailedView.creation.noSessionCompletionAccess");
            canCompleteSession = false;
        }
        else if(attendanceMarkingStatus > 0){
          canCompleteSession = false;
          errorTip = S.getLocaleText("courseManagementView.batchDetails.attendanceMarkingTooltip")
        }
        const canShowBtns = selectedBatchId !== 0 && selectedSessionId !== 0 && this.props.canEdit && !isFetching;
        return (
        <div className={"data-input-form batch-selector-container tracking-batches no-padding"}>
            <div className='batch-selector-inner-container'>
                <div className='batch-session-selector'>
                    {toRenderBatch}
                    {toRenderSession}
                </div>
                <div className='mark-attendance-and-buttons'>
                    {(
                        <div className="all-buttons">
                            {this.getAttendanceProgressIndicator()}
                            { canShowBtns && <SkilltronUI.view.skilldetail.ModuleBatchProofAttachmentsView
                                key={`${selectedBatchId}-${selectedSessionId}`}
                                moduleData={this.props.moduleData}
                                onProofUpdate={this.updateBatchProofs}
                                selectedBatch={selectedBatch}
                                selectedSessionId={selectedSessionId}
                                user={this.props.user}
                            /> }
                            {canShowBtns && !isSessionCompleted &&
                                <SkilltronUI.util.Tooltip
                                    ctrCls="primary-btn tooltip-dark"
                                    message={errorTip}
                                    position={Skilltron.model.PositionTypes.TOP}
                                    hideTooltip={canCompleteSession}
                                >
                                    <AppButton
                                        uniqueId={'MARK_SESSION_COMPLETE'}
                                        buttonCls={canCompleteSession ? "primary-btn" : ""}
                                        disabled={!canCompleteSession}
                                        buttonLabel={S.getLocaleText("skillDetailedView.creation.markSessionComplete")}
                                        clickHandler={()=> this.saveAndMarkAsComplete(true)}
                                    />
                                </SkilltronUI.util.Tooltip>
                            }

                            {canShowBtns && !isLiveProviderMeetingEnabled && !isSessionCompleted &&
                                <AppButton
                                    uniqueId={'GENERATE_QR_CODE'}
                                    buttonCls="primary-btn"
                                    buttonLabel={S.getLocaleText("skillDetailedView.creation.generateQRCodeLabel")}
                                    clickHandler={this.showQRCodeForCurrentSelection}
                                    disabled={!this.hasGenerateQRAccess()}
                                />
                            }
                        </div>
                    )}
                </div> 
            </div>
        </div>);
    },

    handleError: function (error) {
        console.log(error);
    },

    renderAdditionalTexts: function (additionalTexts, secondaryText) {
        if (additionalTexts?.length == 0) return null;
         return (
            <div className="permissions-list">
                <ul className="permissions-list-values">
                    {additionalTexts?.map((perm, idx) => (
                <li key={idx}>{perm}</li>))}
                </ul>
                {secondaryText && <div className="secondary-text" dangerouslySetInnerHTML={{ __html: secondaryText }}/>}
            </div>
         )
    },

    renderAuthErrors: function (headerText, msgText, scopes){
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"authentication-pop-up"}>
                    <GenericConfirmationModal
                    actionType={ActionTypeEnum.WARNING}
                    headerText = {headerText}
                    description = {msgText}
                    secondaryBtnText = {S.getLocaleText("learningTeams.listing.gotItLbl")}
                    secondaryAction = {()=>{Skilltron.app.AppHelper.hideUserAlert()}}
                    >{this.renderAdditionalTexts(scopes)}
                    </GenericConfirmationModal>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    handleRefreshToken(refreshTokenResponse)
    {
        var selectedBatch = this.state.moduleBatches.find(function (batch) {
            return batch.batchId === this.state.selectedBatchId;
        }, this);
        var selectedSession = selectedBatch.iltBatchSessions.find(function (batchSession) {
            return batchSession.moduleSessionRecordId === this.state.selectedSessionId;
        }, this);
        var me = this;
        const {user} = me.props;
        const isDelegatedAuthCheckEnabled = user.getPlatformModuleConfiguration().isDelegatedAuthCheckEnabled();
        let isDelegatedMsSession = selectedSession?.liveProviderDetail?.providerType == Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D;
        const organizerEmail = selectedSession?.creator?.email || "";
        if(isDelegatedMsSession  && isDelegatedAuthCheckEnabled)
        {
            let isValidPresenter = checkAuthorCredentials(refreshTokenResponse, organizerEmail);
            if (!isValidPresenter.result) {
                if (isValidPresenter.errorCode === AuthErrorTypes.EMAIL_MISMATCH) {
                    let headerText = S.getLocaleText("skillDetailedView.delegatedTeams.emailMismatchHeading")
                    let msgText = S.getLocaleText("skillDetailedView.delegatedTeams.invalidCredentialsMsgForSync")
                    this.renderAuthErrors(headerText, msgText, [])

                } else if (isValidPresenter.errorCode === AuthErrorTypes.SCOPE_NOT_MET) {
                    let headerText = S.getLocaleText("skillDetailedView.delegatedTeams.permissionsRequired")
                    let msgText = S.getLocaleText("skillDetailedView.delegatedTeams.scopeNotMetMsg")
                    this.renderAuthErrors(headerText, msgText, isValidPresenter.missingScopes)
                }
                return;
                }
        }
        me.setState({
            syncStatus: SyncStatuses.INITIATED,
            syncInitiatedTime: null
        })
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.syncingAttendance")});
        var completeModuleOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/classroom/session/{0}/attendance/{1}/sync".format(me.state.selectedSessionId,selectedSession.liveProviderDetail.providerType)),
            headers: [{
                name: "Graph-Access-Token",
                value: refreshTokenResponse.accessToken
            }],
            callback: function() {
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.creation.attendanceUpdateAlert")
                });
            }
        });
        completeModuleOperation.submitRequest(
            {
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    if (selectedSession?.isDelegatedMsSession()) {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        me.setState({
                            showSyncFailedToast: true
                        })
                    } else {
                        const errorMessage = me.getErrorMessage(selectedSession,response.ErrorCode);
                        Skilltron.app.AppHelper.showUserAlert({ messageText: errorMessage });
                    }
                }
            });
    },

    getErrorMessage: function(selectedSession,errorCode) {
        var errorMessage = "";
        switch (errorCode) {
            case "LIVE_ATTENDANCE_001":
                if(selectedSession.isGMeetSession()) {
                    errorMessage = S.getLocaleText("skillDetailedView.creation.attendanceUnauthorizedError")
                } else {
                    errorMessage = S.getLocaleText("common.genericErrorMessage")
                }
                break;
            default:
                errorMessage = S.getLocaleText("common.genericErrorMessage")
                break;
        }
        return errorMessage;
    },

    renderSyncFailedToast () {
        return <Toast toastId={new Date().valueOf()}
                      message={S.getLocaleText("skillDetailedView.creation.syncFailed")}
                      autoDismiss={true}
                      type={Toast.Type.FAIL}
                      showTitle={true}
                      position={Toast.Position.BOTTOM_RIGHT}
                      showCloseIcon={true}
                      title={S.getLocaleText("assignmentView.failLabel")}
                      onClose={() => this.setState({ showSyncFailedToast: false })}/>
    },

    showQRCodeForCurrentSelection: function() {
        this.setState({
            showQRCode: true
        });
    },

    hideQRCode: function() {
        this.setState({
            showQRCode: false
        });
    },

    renderSessionSelector: function (selectedSession) {
        const { moduleBatches, selectedBatchId, selectedSessionId } = this.state;
        const currentBatch = moduleBatches.find((batch) => batch.batchId === selectedBatchId);
        if (currentBatch && currentBatch.iltBatchSessions.length > 0) {
            const sessionOptions = currentBatch.iltBatchSessions.map((session) => {
                return {value: session.moduleSessionRecordId, label: session.sessionName};
            });
            return (
                <SkilltronUI.util.Tooltip
                    key={selectedSessionId}
                    message={selectedSession?.sessionName || ""}
                    position={Skilltron.model.PositionTypes.BOTTOM}
                    ctrCls={"batch-info-tooltip tooltip-dark"}
                >
                    <SelectControl
                        key={selectedBatchId}
                        value={selectedSessionId}
                        ctrCls="col-xs-12 type-selector"
                        clearable={false}
                        searchable={true}
                        onChange={this.updateSelectedSession}
                        options={sessionOptions}
                        onOpen={() => this.onBatchOrSessionDropdownChange("session_selector", true)}
                        onClose={() => this.onBatchOrSessionDropdownChange("session_selector", false)}/>
                </SkilltronUI.util.Tooltip>
            )
        }
        return null;
    },

    updateSelectedSession: function (selectedOption) {
        const prevFilter = this.state.filterValue;
        const { moduleBatches, selectedBatchId } = this.state;
        const selectedBatch = moduleBatches.find((batch)=> batch.batchId === selectedBatchId);
        const sessionTobeUpdated = selectedBatch?.iltBatchSessions?.find((s)=> s.moduleSessionRecordId === selectedOption.value);
        const isFilterApplied = prevFilter !== null;
        this.setState({
            selectedSessionId: selectedOption.value,
            offset: isFilterApplied ? 0 : this.state.offset,
            filterValue: isFilterApplied ? null : prevFilter,
            syncStatus: sessionTobeUpdated ? sessionTobeUpdated.syncStatus : 0,
            syncType: sessionTobeUpdated ? sessionTobeUpdated.syncType : 0,
            attendanceMarkedOn: sessionTobeUpdated ? sessionTobeUpdated.attendanceMarkedOn : null,
            attendanceMarkedBy: sessionTobeUpdated ? sessionTobeUpdated.attendanceMarkedBy : "",
            syncInitiatedTime: sessionTobeUpdated ? sessionTobeUpdated.syncInitiatedTime : null
        },()=>{
            isFilterApplied && this.getClassRoomParticipants();
            this.getAttendanceMarkingStatus();
        })
    },

    checkAndRenderAbsentUnmarkedParticipantsAlert: function() {
        if (this.state.showAbsentUnmarkedPariticipantsAlert) {
            return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    ctrCls={""}
                    messageText={S.getLocaleText("skillDetailedView.creation.canAbsentUnmarkedText")}
                    displayNoButton={true}
                    noButtonText={S.getLocaleText("common.cancelButton")}
                    yesButtonText={S.getLocaleText("common.confirmButton")}
                    onSubmit={this.hideAndAbsentUnmarkedPariticipantsAlert}
                    onCancel={() => this.setState({ showAbsentUnmarkedPariticipantsAlert: false })}>
                </SkilltronUI.util.CorporateUserConfirmationAlert>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return null;
    },

    hideAndAbsentUnmarkedPariticipantsAlert: function() {
        this.setState({showAbsentUnmarkedPariticipantsAlert: false});
        this.updateParticipationLog(false,null,true,false,true);
    },

    checkAndAbsentUnmarkedParticipants: function() {
        const { selectedSessionId, sessionParticipants, moduleBatches, selectedBatchId } = this.state;
        const currentBatch = moduleBatches.find((batch)=> batch.batchId === selectedBatchId);
        currentBatch.batchParticipants.forEach((participant, index) => {
            if (currentBatch.batchParticipants[index].attendance === Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED) {
                currentBatch.batchParticipants[index].attendance = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.ABSENT
                if(typeof participant.participationLog === "string") {
                    const participantionLogObject = JSON.parse(participant.participationLog);
                    participantionLogObject.attendance = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.ABSENT;
                    currentBatch.batchParticipants[index].participationLog = JSON.stringify(participantionLogObject);
                }
            }
        });
        sessionParticipants.forEach((participant, index) => {
            if (sessionParticipants[index].attendance === Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED) {
                sessionParticipants[index].attendance = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.ABSENT
                if(typeof participant.participationLog === "string") {
                    const participantionLogObject = JSON.parse(participant.participationLog);
                    participantionLogObject.attendance = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.ABSENT;
                    if (selectedSessionId !== 0) {
                        var currentSessionLog = participant.sessionParticipationLog.find((log)=> log.sessionId === selectedSessionId);
                        currentSessionLog.attendance = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.ABSENT;
                        participantionLogObject.sessionParticipationLog = participant.sessionParticipationLog;
                    }
                    sessionParticipants[index].participationLog = JSON.stringify(participantionLogObject);
                }
            }
        });
        if (currentBatch) {
            this.setIsAttendanceMarked(currentBatch);
        }
        this.setState({
            sessionParticipants: sessionParticipants,
            showAbsentUnmarkedPariticipantsAlert: false
        });
    },

    saveAndMarkAsComplete: function(isSessionComplete = false){
         const callBack = () => this.markAsCompleted(isSessionComplete); 
         isSessionComplete ? this.updateParticipationLog(false, callBack, true, true) : callBack();   
    },

    getUnmarkedUsersCount: function() {
       this.getClassRoomParticipants(true);
    },

    checkAndShowUnmarkedAlert: function(){ 
       const {isUnmarkedUserPresent} = this.state;
       if (isUnmarkedUserPresent) {
           this.setState({
            showAbsentUnmarkedPariticipantsAlert: true
           });
        }
        else{
           const callBack = () => this.markAsCompleted(isSessionComplete); 
           isSessionComplete ? this.updateParticipationLog(true, callBack, true) : callBack();
        }
    },


    showUnMarkedUserAlert: function(isSessionComplete = false){
        const errorMessage = isSessionComplete
            ? S.getLocaleText("skillDetailedView.creation.sessionattendanceAlert")
            : S.getLocaleText("skillDetailedView.creation.batchattendanceAlert");
        Skilltron.app.AppHelper.fire("dialogbox:show", {
            title: <div className="dialog-title">
                <AppIcon iconCls="fail-v2" isNewIcon={true} ctrCls="warning-icon"/>
                {S.getLocaleText("common.warning")}
            </div>,
            children: <p>{errorMessage}</p>,
            okButtonLabel: S.getLocaleText("common.gotIt"),
            onOkButtonClick: ()=> Skilltron.app.AppHelper.fire("dialogbox:hide"),
        });
    },

    markAsCompleted: function(isSessionComplete = false) {
        if(isSessionComplete) {
            this.checkAndUpdateTrainerUtilization();
        } else {
            var isAttendanceMarked = this.isAttendanceMarked();
            !isAttendanceMarked ? this.showUnMarkedUserAlert() : this.onMarkAsCompleted(isSessionComplete);  
        }
    },

    onMarkAsCompleted: function(isSessionComplete) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: isSessionComplete
                ? S.getLocaleText("skillDetailedView.creation.markingSessionCompletedMsg")
                : S.getLocaleText("skillDetailedView.creation.markingBatchCompletedMsg")
        });

        const { selectedBatchId, selectedSessionId, trainerUtilization, attendanceMarkedLearnersCount } = this.state;
        const { COMPLETED } = Skilltron.model.skill.SkillModule.States;
        const endpoint = isSessionComplete
            ? "api/module/markSessionAsCompleted/{0}/{1}".format(selectedBatchId, selectedSessionId)
            : "api/module/markBatchAsCompleted/{0}/{1}".format(this.props.moduleData.moduleId, selectedBatchId);
        const callType = isSessionComplete ? Heuristix.AjaxCaller.MethodTypes.POST : Heuristix.AjaxCaller.MethodTypes.GET;

        let attendanceData;
        if(isSessionComplete && trainerUtilization){
            attendanceData = Object.keys(trainerUtilization).map((key)=> {
                return {
                    UserId: key,
                    Attendance_Percentage: trainerUtilization[key]
                }
            });
        }
        const parameterString = isSessionComplete ? JSON.stringify(attendanceData) : undefined;

        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(endpoint),
            callType: callType,
            parameterString: parameterString,
            callback: () => {
                const batches = this.state.moduleBatches;
                const selectedBatch = batches.find((batch)=> batch.batchId === selectedBatchId);
                if(isSessionComplete){
                    const selectedSession = selectedBatch.iltBatchSessions.find((s)=> s.moduleSessionRecordId === selectedSessionId);
                    selectedSession.status = Skilltron.model.skill.ClassRoomSession.SessionStatus.COMPLETED;
                }
                else {
                    selectedBatch.batchStatus = COMPLETED;
                }
                this.setState({
                    moduleBatches: batches,
                    attendanceMarkedLearnersCount: isSessionComplete ? 0 : attendanceMarkedLearnersCount
                }, ()=> {
                    const callBack = ()=> this.props.onModuleStateUpdate();
                    if(!isSessionComplete)
                    {
                      this.updateParticipationLog(true, callBack);
                    }
                    else{
                      callBack();  
                    }
                    Skilltron.app.AppHelper.hideLoadingMask();
                    if(selectedBatch.isStrictAdherenceForLearners){
                        this.checkAndAbsentUnmarkedParticipants();
                    }
                });
            }
        }).submitRequest({
            errorHandler: this.errorHandler
        });
    },

    errorHandler: function(status, statusText, responseText){
        var response = JSON.parse(responseText);
        if(response.errorCode === "UNMARKED_USERS_PRESENT"){
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.creation.sessionattendanceAlert")
            });
        }

    },

    getClassRoomParticipants: function (isAbsentAlert, canFetchAllRecord, callBack, fromSorting) {
        callBack = callBack || Utils.emptyFn;
        var me = this;
        var moduleBatches = this.state.moduleBatches;
        const { selectedBatchId, selectedSessionId, offset, totalCount, filterValue, sortBy } = this.state;
        this.setState({
            isFetching: true
        }, function() {
            const selectedBatch = moduleBatches.find((batch) => batch.batchId === selectedBatchId);
            if(!(isAbsentAlert || (offset !== 0 && !canFetchAllRecord))) {
                Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.fetchingParticipants")});
            }
            let offsetString = offset;
            let fetchCountForData = canFetchAllRecord ? totalCount - offsetString : 100;
            // Reset offset and make data count as offset if from sorting
            //it fetch the new value instead of sort
            if(fromSorting && !(offsetString == 0)){
                offsetString = 0;
                fetchCountForData = offset;
            }
            const params = {
                moduleId: this.props.moduleData.moduleId,
                batchId: selectedBatchId,
                offset: offsetString,
                fetchCount: fetchCountForData,
                orderBy: sortBy?.orderBy,
                orderByType: sortBy?.orderByType,
                sessionId: (filterValue != null && selectedSessionId > 0) || isAbsentAlert ? selectedSessionId : null,
                filter: filterValue,
                toGetUnmarkedUsersCount: isAbsentAlert ? true : false
            }

            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/classroom/participants/attendance?{0}".format(Skilltron.app.AppHelper.getJoinQueryString(params))),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var response = JSON.parse(data);
                    var learerModuleCompletiondata = response.data;
                    var isUnmarkedUserPresent = response.isUnmarkedUserPresent ?? 0;
                    if(isAbsentAlert)
                    {
                       if(isUnmarkedUserPresent){
                            me.setState(
                                { isUnmarkedUserPresent: isUnmarkedUserPresent },
                                () => {
                                    me.checkAndShowUnmarkedAlert();
                                }
                            );
                            return;
                        }
                        else{
                            me.markAsCompleted(true);
                        }
                    }
                    
                    var trackingDetails = Skilltron.model.skill.ClassRoomParticipant.getTrackingDetails(learerModuleCompletiondata, moduleBatches, selectedBatchId, true);
                    var { sessionParticipants, sessionParticipantsMirror, updateKey } = me.state;
                    let currentTotalCount = totalCount;
                    if (selectedBatch) {
                        trackingDetails.audiences.forEach(function (audience) {
                            audience.iltBatchSessions = selectedBatch.iltBatchSessions;
                        });
                        selectedBatch.batchParticipants = trackingDetails.audiences.map(value=>{
                            return sessionParticipants?.find(({ participantId }) => participantId === value.participantId) || value;
                        });
                    }

                    if(offsetString === 0){
                        currentTotalCount = response.totalUserCount;
                        sessionParticipants = trackingDetails.audiences.map(value=>{
                            return sessionParticipants?.find(({ participantId }) => participantId === value.participantId) || value;
                        });
                        sessionParticipantsMirror = trackingDetails.sessionParticipantsMirror.map(value=>{
                            return sessionParticipantsMirror?.find(({ participantId }) => participantId === value.participantId) || value;
                        });
                        updateKey = new Date().valueOf();
                    }
                    else {
                        sessionParticipants = [...sessionParticipants, ...trackingDetails.audiences];
                        sessionParticipantsMirror = [...sessionParticipantsMirror, ...trackingDetails.sessionParticipantsMirror];
                    }

                    let currentOffset = canFetchAllRecord ? currentTotalCount : offset + 100;
                    if(fromSorting){
                        currentOffset = offset;
                    }

                    me.setState({
                        totalCount: currentTotalCount,
                        offset: currentOffset,
                        moduleBatches: moduleBatches,
                        sessionParticipants: sessionParticipants,
                        sessionParticipantsMirror: sessionParticipantsMirror,
                        isFetching: false,
                        updateKey: updateKey,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    }, function() {
                        if(!isAbsentAlert) {
                            me.props.onDataFectched();
                            selectedBatch && me.setIsAttendanceMarked(selectedBatch);
                        }
                        callBack()
                    });
                }
            }).submitRequest();
        })
    },

    canEnableExport: function() {
        return this.state.sessionParticipants.length > 0 && !this.state.isDownloading
    },

    isSyncBtnRequired: function() {
        const { moduleBatches, selectedBatchId, syncStatus, syncType} = this.state;
        const selectedBatch = moduleBatches.find((batch)=> batch.batchId === selectedBatchId);
        let selectedSession = null ;
        let isLiveProviderMeetingEnabled = false;
        let isLiveProviderMeetingStarted =false;
        let isLiveProviderMeetingSyncCompleted = false;
        let isDelegatedProviderSession = false;
        let durationAfterSessionEnd = null;
        let isProviderAuthNeeded = false;
        let isManuallySynced = 0;
        if(selectedBatch)
        {
            isProviderAuthNeeded = selectedBatch?.isExternalAuthenticationNeeded();
            selectedSession = this.renderSelectedSession(selectedBatch);
            isManuallySynced = syncType === SyncTypes.MANUAL;
            if (selectedSession && selectedSession.liveProviderDetail && selectedSession.liveProviderDetail.providerMeetingId) {
                const isBasicGmeet = this.checkProviderIsBasicGmeet(selectedSession.liveProviderDetail.providerType);
                isLiveProviderMeetingEnabled = true;
                if (!isBasicGmeet) {
                    isDelegatedProviderSession = selectedSession.isDelegatedMsSession();
                    durationAfterSessionEnd = moment.duration(moment().diff(moment(selectedSession.sessionEndDate)));
                    if (selectedSession.isProviderMeetingDelivered() || selectedSession.status === Skilltron.model.skill.ClassRoomSession.SessionStatus.DELIVERED) {
                        isLiveProviderMeetingStarted = true;
                    }
                    if (selectedSession.isProviderMeetingSynced()) {
                        isLiveProviderMeetingSyncCompleted = true;
                    }
                }
            }
        }
        const canSyncSessionAttendance = !isManuallySynced && !this.isSessionCompleted() && (durationAfterSessionEnd && durationAfterSessionEnd.asMinutes() >= 30 && durationAfterSessionEnd.asDays() <= 30); // Can sync attendance after 30 minutes from session end time and within 30 days or untill the batch completion
        const syncButtonRequired = (canSyncSessionAttendance && isDelegatedProviderSession && isProviderAuthNeeded && selectedBatch.batchAuthorId === this.props.user.userId);
        return syncButtonRequired;
    },

    renderReport: function() {
        const { moduleBatches, selectedBatchId, updateKey, selectedSessionId, sessionParticipants } = this.state;
        const selectedBatch = moduleBatches.find((batch)=> batch.batchId === selectedBatchId);
        let selectedSession = null;
        if(selectedSessionId > 0 && selectedBatch){
            selectedSession = selectedBatch.iltBatchSessions?.find((s)=> s.moduleSessionRecordId === selectedSessionId);
        }
        const batchKey = `${selectedBatchId || 0}-${updateKey}`;
        const isCompleted = (selectedBatch && selectedBatch.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED)
            || (selectedSession && selectedSession.status === Skilltron.model.skill.ClassRoomSession.SessionStatus.COMPLETED);

        let batchCls = (moduleBatches.length > 1) ? "with-batch " : "";
        if(selectedBatch && (selectedBatch.isStrictAdherence || selectedBatch.isStrictAdherenceForLearners)){
            batchCls += "strict-adherence ";
        }

        return (<div className={"module-completion-report " + batchCls}>
            <SkilltronUI.view.skilldetail.ClassRoomTrackingDetail
                key={`${selectedBatchId}-${selectedSessionId}`}
                isCompleted={isCompleted}
                batchData={selectedBatch}
                batchKey={batchKey}
                user={this.props.user}
                selectedSessionId={selectedSessionId}
                selectedBatchId={selectedBatchId}
                batchParticipants={sessionParticipants}
                moduleData={this.props.moduleData}
                onUpdateAttendance={this.updateAttendance}
                onCommentUpdate={this.onCommentsChange}
                onBuzzPostAdd={this.onBuzzPostAdd}
                onScroll={this.fetchParticipants}
                onSortChange={this.onSortChange}
                totalCount={this.state.totalCount}
                sortBy={this.state.sortBy}
                isFetching={this.state.isFetching}
                checkProviderIsBasicGmeet={this.checkProviderIsBasicGmeet}
                toggleLearnersAttendance={this.toggleAllLearnersAttendance}
                onApplyFilter={this.onApplyFilter}
                onClearFilter={this.onClearFilter}
                filterValue={this.state.filterValue}
                authenticateDelegatedProvider={this.authenticateDelegatedProvider}
                isSyncBtnRequired={this.isSyncBtnRequired()}
                syncStatus={this.state.syncStatus}
                syncType={this.state.syncType}
                attendanceMarkedOn={this.state.attendanceMarkedOn}
                attendanceMarkedBy={this.state.attendanceMarkedBy}
                syncInitiatedTime={this.state.syncInitiatedTime}
                isReadOnly={!this.hasMarkAttendanceAccess()}
                />
        </div>);
    },

    toggleAllLearnersAttendance: function (isNotChecked, event, attendanceToSet, selectedParticipants= {}, isOnlyUIReflection=false) {
        var participants = selectedParticipants?.learnerData;
        this.setState({
            isAttendanceChanged: !isOnlyUIReflection,
            attendanceMarkedLearnersCount : participants?.length
        });
        var allParticipants = this.state.sessionParticipants;
        const filteredParticipants = allParticipants.filter(item => !participants?.some(userName => userName === item.userName));
        if (!isNotChecked) {
            participants?.forEach(function (participant) {
                if (typeof participant.participationLog === "string") {
                    var participationLog = JSON.parse(participant.participationLog);
                    participationLog.attendance = attendanceToSet;
                    if (this.state.selectedSessionId !== 0) {
                        var currentSessionLog = participant.sessionParticipationLog.find(function (log) {
                            return log.sessionId === this.state.selectedSessionId;
                        }, this);
                        currentSessionLog.attendance = attendanceToSet;
                        participationLog.sessionParticipationLog = participant.sessionParticipationLog;
                    }
                    participant.participationLog = JSON.stringify(participationLog);
                }
                else {
                    participant.participationLog.attendance = attendanceToSet;
                }

                participant.attendance = attendanceToSet;
            }, this);
        } else {
            participants?.forEach(function (participant) {
                if (typeof participant.participationLog === "string") {
                    var participationLog = JSON.parse(participant.participationLog);
                    participationLog.attendance = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED;
                    if (this.state.selectedSessionId !== 0) {
                        var currentSessionLog = participant.sessionParticipationLog.find(function (log) {
                            return log.sessionId === this.state.selectedSessionId;
                        }, this);
                        currentSessionLog.attendance = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED;
                        participationLog.sessionParticipationLog = participant.sessionParticipationLog;
                    }
                    participant.participationLog = JSON.stringify(participationLog);
                }
                else {
                    participant.participationLog.attendance = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED;
                }

                participant.attendance = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED;
            }, this);
        }
        participants=participants.concat(filteredParticipants).sort((a, b) => a.userName.localeCompare(b.userName));
        this.setState({
            sessionParticipants: participants
        }, function() {
            var currentBatch = this.state.moduleBatches.find(function (batch) {
                return batch.batchId === this.state.selectedBatchId;
            }, this);
            if (currentBatch) {
                currentBatch.batchParticipants = participants;
                this.setIsAttendanceMarked(currentBatch);
            }
        });
    },

    onSortChange: function(column, sortorder){
        this.setState({
            sortBy: {
                orderBy: column.sortColumnKey ?? column.key,
                orderByType: sortorder
            },
        }, function() {
            this.getClassRoomParticipants(null,null,null,true);
        })
    },

    onClearFilter: function(column) {
        this.setState({
            sortBy: {
                orderBy: column.sortColumnKey ?? column.key,
                orderByType: Skilltron.model.SortOrder.ASC
            },
            filterValue: null,
            offset: 0
           }, function() {
            this.getClassRoomParticipants();
        })
    },

    onApplyFilter: function(filterValue){
        this.setState({
            filterValue: filterValue,
            offset: 0
        }, function() {
            this.getClassRoomParticipants();
        });
    },

    fetchParticipants: function() {
        if(!this.state.isFetching && this.state.offset < this.state.totalCount){
            this.getClassRoomParticipants();
        }
    },

    isSaveNeeded: function() {
        return JSON.stringify(this.state.sessionParticipants) !== JSON.stringify(this.state.sessionParticipantsMirror);
    },

    renderPercentDisplay: function (total, completed) {
        var completionIcon = "icon-close-delete";
        if (completed !== 0) {
            if (completed === total) {
                completionIcon = "icon-okay";
            } else {
                completionIcon = "icon-medium-meter";
            }
        }
        return <AppIcon ctrCls={completionIcon} iconCls={completionIcon}/>;
    },

    updateAttendance: function (e) {
        var value = parseInt(e.currentTarget.getAttribute("data-value"));
        var participantId = parseInt(e.currentTarget.getAttribute("data-participantId"));
        var participants = this.state.sessionParticipants;
        var participantToUpdate = participants.find(function (participant) {
            return participantId === participant.participantId;
        });
        if (this.state.selectedSessionId > 0) {
            if (participantToUpdate.sessionParticipationLog.length > 0) {
                var currentSessionLog = participantToUpdate.sessionParticipationLog.find(function (log) {
                    return log.sessionId === this.state.selectedSessionId;
                }, this);
                if (currentSessionLog) {
                    currentSessionLog.attendance = value;
                } else {
                    participantToUpdate?.sessionParticipationLog.push({
                        sessionId: this.state.selectedSessionId,
                        attendance: value,
                        comments: ""
                    });
                }
            } else {
                participantToUpdate.sessionParticipationLog.push({
                    sessionId: this.state.selectedSessionId,
                    attendance: value,
                    comments: ""
                });
            }
            participantToUpdate.participationLog = JSON.stringify({
                attendance: participantToUpdate.attendance,
                batchId: participantToUpdate.batchId,
                comments: participantToUpdate.comments,
                sessionParticipationLog: participantToUpdate.sessionParticipationLog
            });
        } else {
            participantToUpdate.attendance = value;
            var participantLogObject = {
                attendance: participantToUpdate.attendance,
                batchId: participantToUpdate.batchId,
                isByQrCode: participantToUpdate.isByQrCode,
                scannedOn: participantToUpdate.scannedOn,
                comments: participantToUpdate.comments
            };
            participantToUpdate.participationLog = JSON.stringify(participantLogObject);
        }
        this.setState({
            isAttendanceChanged: true,
            sessionParticipants: participants
        }, function() {
            var currentBatch = this.state.moduleBatches.find(function (batch) {
                return batch.batchId === this.state.selectedBatchId;
            }, this);
            if (currentBatch) {
                currentBatch.batchParticipants = participants;
                this.setIsAttendanceMarked(currentBatch);
            }
        });
    },

    getAttendanceMarkingStatus: function(){
        const {selectedBatchId, selectedSessionId} = this.state;
        const me=this;
        var getAttendanceStatusOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/session/getAttendanceMarkingStatus?batchId={0}&sessionId={1}".format(selectedBatchId,selectedSessionId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function(response) {
                const markingStatus = JSON.parse(response);
                me.setState({
                    attendanceMarkingStatus: markingStatus
                });
            }
        });
        getAttendanceStatusOperation.submitRequest();

    },

    onCommentsChange: function (comment, participantId) {
        var participants = this.state.sessionParticipants;
        var participantToUpdate = participants.find(function (participant) {
            return participantId === participant.participantId;
        });
        if (this.state.selectedSessionId > 0) {
            if (participantToUpdate.sessionParticipationLog.length > 0) {
                var currentSessionLog = participantToUpdate.sessionParticipationLog.find(function (log) {
                    return log.sessionId === this.state.selectedSessionId;
                }, this);
                if (currentSessionLog) {
                    currentSessionLog.comments = comment;
                } else {
                    participantToUpdate.sessionParticipationLog.push({
                        sessionId: this.state.selectedSessionId,
                        attendance: 0,
                        comments: comment
                    });
                }
            } else {
                participantToUpdate.sessionParticipationLog.push({
                    sessionId: this.state.selectedSessionId,
                    attendance: 0,
                    comments: comment
                });
            }
            var participantLogObject = {
                attendance: participantToUpdate.attendance,
                comments: participantToUpdate.comments,
                batchId: participantToUpdate.batchId,
                sessionParticipationLog: participantToUpdate.sessionParticipationLog
            };
            participantToUpdate.participationLog = JSON.stringify(participantLogObject);
        } else {
            participantToUpdate.comments = comment;
            participantToUpdate.participationLog = JSON.stringify({
                attendance: participantToUpdate.attendance,
                batchId: participantToUpdate.batchId,
                isByQrCode: participantToUpdate.isByQrCode,
                scannedOn: participantToUpdate.scannedOn,
                comments: participantToUpdate.comments
            });
        }
        this.setState({
            sessionParticipants: participants
        });
    },

    renderCompletionTableHeading: function() {
        return <div className="completion-record">
            <div className="col-xs-2 row-item participant-name">
                {S.getLocaleText("skillDetailedView.creation.participantNameLabel")}
            </div>
            <div className="col-xs-3 row-item participant-name">
                {S.getLocaleText("skillDetailedView.creation.attendanceLabel")}
            </div>
            <div className="col-xs-4 row-item participant-comments">
                {S.getLocaleText("skillDetailedView.creation.commentsLabel")}
            </div>
            <div className="col-xs-1 row-item participant-preread">
                {S.getLocaleText("skillDetailedView.creation.prereadLabel")}
            </div>
            <div className="col-xs-1 row-item participant-postread">
                {S.getLocaleText("skillDetailedView.creation.postreadLabel")}
            </div>
            <div className="col-xs-1 row-item participant-material">
                {S.getLocaleText("skillDetailedView.creation.trainingMaterialLabel")}
            </div>
        </div>;
    },

    onAttendanceUpdate: function (participantData) {
        var participants = this.state.sessionParticipants;
        var participantToUpdate = participants.find(function (participant) {
            return participantData.participantId === participant.participantId;
        });
        participantToUpdate.participationLog = participantData.participationLog;
        this.setState({
            sessionParticipants: participants
        });
    },

    onCloseAlert: function() {
        this.setState({
            attendanceMarkedLearnersCount : 0,
            showAttendanceMarkedAlert: false
        })
    },

    showAttendanceMarkedAlert : function() {
        if(this.state.attendanceMarkedLearnersCount > 0 && this.state.showAttendanceMarkedAlert) {
            return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    ctrCls={""}
                    messageText={S.getLocaleText("skillDetailedView.creation.attendanceMarkedAlert").format(this.state.attendanceMarkedLearnersCount)}
                    displayNoButton={false}
                    yesButtonText={S.getLocaleText("common.okayButton")}
                    onSubmit={this.onCloseAlert}>
                </SkilltronUI.util.CorporateUserConfirmationAlert>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return null;
    },

    attendanceAlertNoOnPress: function() {
        this.setState({
            displayAttendanceChangedAlert: false,
        })
    },

    attendanceAlertYesOnPress: function() {
        if(this.state.isAttendanceChanged) {
            this.updateSelectedBatch(this.state.batchSessionToBeChanged)
        }
        this.setState({
            displayAttendanceChangedAlert: false,
            isAttendanceChanged: false,
            batchSessionToBeChanged: null
        })
    },

    showChangesAlert: function() {
        if(this.state.isAttendanceChanged && this.state.displayAttendanceChangedAlert) {
            return <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                <CorporateUserConfirmationAlertV2
                    ctrCls={""}
                    headerText={"common.warning"}
                    messageText={S.getLocaleText("skillDetailedView.creation.attendanceChangedAlert")}
                    displayNoButton={true}
                    yesButtonText={S.getLocaleText("common.okayButton")}
                    noButtonText={S.getLocaleText("common.cancelButton")}
                    onCancel={this.attendanceAlertNoOnPress}
                    onSubmit={this.attendanceAlertYesOnPress}/>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return null;
    },

    updateParticipationLog: function (loader = false, callback = null, isSessionComplete = false, toCheckAbsentAlert=false, toMarkUnmarkedUsersAsAbsent = false) {
        const me = this;
        const showLoader = (loader === true) ? loader : false;
        const {
            sessionParticipants,
            moduleBatches,
            selectedBatchId,
            selectedSessionId,
            attendanceMarkedLearnersCount
        } = this.state;
        var moduleAudience = {
            moduleId: this.props.moduleData.moduleId,
            batchId: selectedBatchId,
            sessionId: selectedSessionId,
            classRoomAudiences: sessionParticipants,
            isUnmarkedUserCountCheck: isSessionComplete ? true : false,
            toMarkUnmarkedUsersAsAbsent: toMarkUnmarkedUsersAsAbsent ? true : false
        };
        const selectedBatch = moduleBatches.find((batch)=> batch.batchId === selectedBatchId);
        const isStrict = selectedBatch.isStrictAdherenceForLearners;
        if(toCheckAbsentAlert && isStrict)
        {
            this.getUnmarkedUsersCount();
        }
        else{
            moduleAudience.isUnmarkedUserCountCheck = toMarkUnmarkedUsersAsAbsent ? false : moduleAudience.isUnmarkedUserCountCheck;
            if(isStrict && isSessionComplete)
                me.setState({attendanceMarkingStatus: 1})
            if (!showLoader) {
                Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.updatingParticipantLog")});
            }
            var parTicipationLogOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateAudienceAttendance"),
                parameterString: JSON.stringify(moduleAudience),
                callback: function(response) {
                    const sessionParticipantsMirror = sessionParticipants.map((participant) => Object.assign({}, participant));
                    const responseValue = JSON.parse(response);
                    me.setState({
                        displayAttendanceChangedAlert: false,
                        isAttendanceChanged: false,
                        sessionParticipantsMirror: sessionParticipantsMirror
                    }, function() {
                        const selectedBatch = moduleBatches.find((batch) => batch.batchId === selectedBatchId);
                        if (selectedBatch) {
                            selectedBatch.batchParticipants = sessionParticipants;
                            me.setIsAttendanceMarked(selectedBatch);
                        }
                        if(responseValue && isSessionComplete && !isStrict){
                            callback = null;
                            me.showUnMarkedUserAlert(true);
                        }
                        if (callback && typeof callback === "function") {
                            callback.call();
                        }
                    });
                    Skilltron.app.AppHelper.hideLoadingMask();
                    if(attendanceMarkedLearnersCount > 0 && !isSessionComplete) {
                        me.setState({
                            showAttendanceMarkedAlert: true
                        })
                    }
                }
            });
            parTicipationLogOperation.submitRequest();
        }
        
    },

    updateSelectedBatch: function(selectedBatch) {
        if(this.state.selectedBatchId != selectedBatch.value){
            var currentBatch = this.state.moduleBatches.find(function (batch) {
                return batch.batchId === selectedBatch.value;
            }, this);
            var selectedSessionId = 0;
            let selectionSession = null;
            if (currentBatch && currentBatch.iltBatchSessions.length > 0) {
                selectionSession = currentBatch.iltBatchSessions[0];
                selectedSessionId = selectionSession?.moduleSessionRecordId;
            }
            this.setState({
                selectedBatchId: selectedBatch.value,
                selectedSessionId: selectedSessionId,
                sessionParticipants: [],
                offset: 0,
                filterValue: null,
                syncStatus: selectionSession?.syncStatus,
                syncType: selectionSession?.syncType,
                attendanceMarkedBy: selectionSession?.attendanceMarkedBy,
                attendanceMarkedOn: selectionSession?.attendanceMarkedOn,
                syncInitiatedTime: selectionSession?.syncInitiatedTime
            }, function() {
                this.getClassRoomParticipants();
                this.getAttendanceMarkingStatus();
                this.props.onBatchChange(selectedBatch.value);
            });
        }
    },

    getModuleBatches: function() {
        if (this.props.canEdit || this.props.user.canDeliverClassroomModules() || this.props.user.canAddClassroomBatch()) {
            var me = this;
            var getBatchesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleBatches/{0}?excludeDraftBatches=true".format(this.props.moduleData.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (response) {
                    var batches = JSON.parse(response), moduleBatches = [];
                    if (batches.length > 0) {
                        batches.forEach(function (batch) {
                            var batchRecord = new Skilltron.model.skill.ModuleBatch(batch);
                            batchRecord.batchInstructors = batch.batchInstructors;
                            if (!batchRecord.isNominationBatch && batchRecord.batchStatus !== Skilltron.model.skill.SkillModule.States.DRAFT) {
                                moduleBatches.push(batchRecord);
                            }
                        });
                    }
                    me.setState({
                        moduleBatches: moduleBatches
                    }, function() {
                        const { selectedBatchId, selectedSessionId, isToShowQRCode, syncStatus, syncType, attendanceMarkedOn, attendanceMarkedBy, syncInitiatedTime } = me.getInitialBatchAndSessionId(moduleBatches);
                        me.setState({
                            selectedBatchId,
                            selectedSessionId,
                            showQRCode: isToShowQRCode,
                            syncType,
                            syncStatus,
                            attendanceMarkedOn,
                            attendanceMarkedBy,
                            syncInitiatedTime,
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                        }, function() {
                            me.getClassRoomParticipants();
                            me.getAttendanceMarkingStatus();
                        });
                    });
                }
            });
            getBatchesOperation.submitRequest();
        } else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        }
    },

     getAttendanceProgressIndicator: function () {
      if (this.state.attendanceMarkingStatus > 0) { 
            return  <div
                     className={"classroom-attendance-assign-msg"}>
                     <div className='classroom-attendance-spinner'> <div className="loading-spinner"/>  </div>
                     <span className='classroom-attendance-msg'>{S.getLocaleText("courseManagementView.batchDetails.attendanceMarking")}</span> 
                    </div>
     }
       return "";
    },

    updateSelectedBatchAndSession(batchId, sessionId){
        this.setState({
            selectedBatchId: batchId,
            selectedSessionId: sessionId,
            sessionParticipants: [],
            offset: 0,
            filterValue: null
        }, function() {
            this.onBatchUpdate(batchId, sessionId);
            this.getAttendanceMarkingStatus();
        });
    },

    onBatchUpdate: function (batchId, sessionId ) {
        const me =this;
        const { moduleData } = me.props;
        var getBatchSessions = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/{0}/batches/{1}/sessions?sessionId={2}".format(moduleData.moduleId, batchId, sessionId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                let result = JSON.parse(data);
                let batchSessions = (result || []).map(function (session) {
                    return new Skilltron.model.skill.ClassRoomSession(session);
                });
                const session = batchSessions?.find(function (session) {
                    return session.moduleSessionRecordId === sessionId;
                });
                if(session)
                {
                    me.setState({
                        syncStatus : session.syncStatus,
                        syncType: session.syncType
                    })
                }
            }
        });
        getBatchSessions.submitRequest();
        me.getClassRoomParticipants(false, false);
        me.props.onBatchChange(batchId);
    },

    getInitialBatch (selectedBatchIdFromProps) {
        const { moduleBatches } = this.state;
        const selectedBatchId = Number(selectedBatchIdFromProps);
        if (!!selectedBatchId) {
            return moduleBatches?.find(batch => batch?.batchId === selectedBatchId);
        }
        return moduleBatches[0];
    },

    getInitialSession (selectedSessionIdFromProps, currentBatch) {
        const selectedSessionId = Number(selectedSessionIdFromProps);
        if (!!selectedSessionId) {
            return currentBatch?.iltBatchSessions?.find(session => session?.moduleSessionRecordId === selectedSessionId);
        }
        return currentBatch?.iltBatchSessions[0];
    },

    getInitialBatchAndSessionId () {
        const {
            selectedBatchId = 0,
            selectedSessionId = 0,
            showQRCode = false
        } = this.props.queryParams;
        const currentBatch = this.getInitialBatch(selectedBatchId);
        const selectedSession = this.getInitialSession(selectedSessionId, currentBatch);
        const isToShowQRCode = showQRCode && !selectedSession?.liveProviderDetail?.providerMeetingId;

        return {
            selectedBatchId: currentBatch?.batchId || 0,
            selectedSessionId: selectedSession?.moduleSessionRecordId || 0,
            isToShowQRCode,
            syncStatus: selectedSession?.syncStatus,
            syncType: selectedSession?.syncType,
            attendanceMarkedOn: selectedSession?.attendanceMarkedOn,
            attendanceMarkedBy: selectedSession?.attendanceMarkedBy,
            syncInitiatedTime: selectedSession?.syncInitiatedTime
        };
    },

    getAllCurrentBatchSessionIds: function (batch) {
        return batch.iltBatchSessions.map(session => session.moduleSessionRecordId);
    },

    setIsAttendanceMarked: function (batch) {
        let attendanceMarkedCountForBatch = 0;
        let attendanceMarkedCountForSelectedSession = 0;
        const selectedSessionIds = this.getAllCurrentBatchSessionIds(batch);
        const { selectedSessionId } = this.state;
        const selectedSession = batch.iltBatchSessions.find(session => session.moduleSessionRecordId === selectedSessionId);
        const { UNMARKED } = Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus;
        const participantCount = batch.batchParticipants.length;
        batch.batchParticipants.forEach(participant => {
            if (participant.participationLog != null) {
                var participantLogObject = JSON.parse(participant.participationLog);
                const sessionCount = batch.iltBatchSessions.length;
                if (batch.iltBatchSessions.length > 0) {
                    if (participantLogObject.sessionParticipationLog && participantLogObject.sessionParticipationLog.length > 0) {
                        const attendanceMarkedSessionIds = participantLogObject.sessionParticipationLog.reduce((acc, sessionLog) => {
                            if (selectedSessionIds.includes(sessionLog.sessionId) && sessionLog.attendance !== null && sessionLog.attendance !== UNMARKED) {
                                acc.add(sessionLog.sessionId);
                            }
                            return acc;
                        }, new Set());
                        if(attendanceMarkedSessionIds.has(selectedSessionId)) {
                            attendanceMarkedCountForSelectedSession++;
                        }
                        if (attendanceMarkedSessionIds.size === sessionCount) {
                            attendanceMarkedCountForBatch++;
                        }
                    }
                }
                else {
                    if (participantLogObject.attendance !== null && participantLogObject.attendance !== UNMARKED) {
                        attendanceMarkedCountForBatch++;
                    }
                }
            }
        });
        batch.isAttendanceMarked = (attendanceMarkedCountForBatch === participantCount);
        selectedSession.isAttendanceMarked = (attendanceMarkedCountForSelectedSession === participantCount);
    },

    onBuzzPostAdd(){
        this.setState({
            offset: 0
        }, ()=>{
            this.getClassRoomParticipants();
        })
    },

    getAllMoocPartners () {
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(allMoocPartners => {
            const moocPartners = allMoocPartners?.filter(partner => this.props.moduleData?.isPartnerApplicableForModule(partner.partnerId))
            if (moocPartners?.length) {
                this.setState({
                    moocPartners: moocPartners
                })
            }
        })
    },

    checkProviderIsBasicGmeet(providerType) {
        const gmeetProvider = this.state.moocPartners?.find(partner => partner.partnerId === Skilltron.model.MOOCPartners.Partners.GMEET);
        const isGmeetProvider = providerType === Skilltron.model.MOOCPartners.Partners.GMEET;
        let isBasicGmeet = false;
        if (isGmeetProvider && gmeetProvider) {
            const providerMetaData = JSON.parse(gmeetProvider?.partnerMeta || '{}');
            isBasicGmeet = providerMetaData?.isBasicGmeet || false;
        }
        return isBasicGmeet;
    },

    isAllSessionsCompleted: function() {
        const { moduleBatches } = this.state;
        const { COMPLETED } = Skilltron.model.skill.ClassRoomSession.SessionStatus;
        const selectedBatch = moduleBatches.find((batch)=> batch.batchId === this.state.selectedBatchId);
        return selectedBatch?.iltBatchSessions?.every((s)=> s.status === COMPLETED);
    },

    checkAndUpdateTrainerUtilization: function() {
        const { user } = this.props;
        const { selectedBatchId, selectedSessionId, moduleBatches } = this.state;
        const selectedBatch = moduleBatches.find((batch)=> batch.batchId === selectedBatchId);
        const selectedSession = selectedBatch.iltBatchSessions.find((s)=> s.moduleSessionRecordId === selectedSessionId);
        const isSessionUtilizationEnabled = user.getPlatformModuleConfiguration().isSessionUtilizationEnabled();

        if (isSessionUtilizationEnabled) {
            if(selectedSession?.presenters?.length > 1) {
                const trainerUtilization = selectedSession.presenters.reduce((acc, presenter) => {
                    acc[presenter.userId] = 100 / selectedSession.presenters.length;
                    return acc;
                }, {});
                this.setState({
                    trainerUtilization,
                    showTrainerUtilization: true
                });
            } else {
                let trainerUtilization = null;
                if(selectedSession?.presenters?.length > 0) {
                    trainerUtilization = {
                        [selectedSession.presenters[0].userId]: 100
                    };
                }
                this.setState({
                    trainerUtilization,
                    showTrainerUtilization: false
                }, () => {
                    this.onMarkAsCompleted(true);
                });
            }
        } else {
            this.onMarkAsCompleted(true);
        }
    },

    renderTrainerUtilization: function(selectedBatch) {
        if (!this.state.showTrainerUtilization) {
            return null;
        }
        const { trainerUtilization } = this.state;
        const selectedSession = this.renderSelectedSession(selectedBatch);

        const onClose = () => {
            this.setState({
                showTrainerUtilization: false
            });
        }

        const onSubmit = () => {
            this.setState({
                showTrainerUtilization: false
            },()=> {
                this.onMarkAsCompleted(true);
            });
        }

        return (
            <TrainerUtilizationDialog
                isVisible={true}
                selectedSession={selectedSession}
                trainerUtilization={trainerUtilization}
                onUtilizationChange={this.handleUtilizationChange}
                onClose={onClose}
                onSubmit={onSubmit}
            />
        );
    },

    handleUtilizationChange: function(e, userId) {
        const value = e.target.value || 0;
        const newValue = parseInt(value);
        if(newValue > 100 || newValue < 0) {
            return;
        }
        const selectedSession = this.renderSelectedSession(this.state.moduleBatches.find(batch => batch.batchId === this.state.selectedBatchId));
        const otherPresenters = selectedSession.presenters.filter(p => p.userId !== userId);
        const remainingPercentage = 100 - newValue;
        const perPresenterShare = Math.floor(remainingPercentage / otherPresenters.length);

        const newUtilization = {
            ...this.state.trainerUtilization,
            [userId]: newValue
        };
        otherPresenters.forEach(presenter => {
            newUtilization[presenter.userId] = perPresenterShare;
        });

        this.setState({
            trainerUtilization: newUtilization
        });
    },
    //ILT Access control
    hasMarkAttendanceAccess: function () {
        return this.props.user.canDeliverClassroomModules() || this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch();
    },
    
    hasGenerateQRAccess: function () {
        return this.props.user.canDeliverClassroomModules() || this.props.user.canAddClassroomModules();
    },

    hasSessionCompletionAccess: function () {
        return this.props.user.canManageClassroomModulesCompletion();
    }
});
