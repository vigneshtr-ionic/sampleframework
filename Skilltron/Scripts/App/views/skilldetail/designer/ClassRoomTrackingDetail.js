Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

import ClassRoomBuzzPostView from "./classroommodule/ClassroomBuzzPostView";
import SelectDropDown from '../../../components/inputcontrols/SelectDropDown';
import { SyncStatuses, SyncTypes } from "../../../helpers/ILTLiveHelper/DelegatesMsTeamsHelper";

SkilltronUI.view.skilldetail.ClassRoomTrackingDetail = React.createClass({
    propTypes: {
        moduleData: React.PropTypes.object,
        batchData: React.PropTypes.object,
        isReadOnly: React.PropTypes.bool,
        onUpdateAttendance: React.PropTypes.func,
        onCommentUpdate: React.PropTypes.func,
        isCompleted: React.PropTypes.bool,
        batchParticipants: React.PropTypes.array,
        selectedSessionId: React.PropTypes.number,
        batchKey: React.PropTypes.string,
        selectedBatchId: React.PropTypes.number,
        user: React.PropTypes.object,
        onBuzzPostAdd: React.PropTypes.func,
        onScroll: React.PropTypes.func,
        onSortChange: React.PropTypes.func,
        totalCount: React.PropTypes.number,
        sortBy: React.PropTypes.object,
        isFetching: React.PropTypes.bool,
        checkProviderIsBasicGmeet: React.PropTypes.func,
        toggleLearnersAttendance: React.PropTypes.func,
        onApplyFilter: React.PropTypes.func,
        onClearFilter: React.PropTypes.func,
        authenticateDelegatedProvider: React.PropTypes.func,
        isSyncBtnRequired: React.PropTypes.bool,
        syncStatus: React.PropTypes.number,
        syncType: React.PropTypes.number,
        attendanceMarkedOn: React.PropTypes.string,
        attendanceMarkedBy: React.PropTypes.string,
        syncInitiatedTime: React.PropTypes.string,
    },

    getDefaultProps: function () {
        return {
            isCompleted: false,
            isReadOnly: false,
            batchParticipants: [],
            onScroll: Utils.emptyFn,
            onSortChange: Utils.emptyFn,
            isFetching: false,
            checkProviderIsBasicGmeet: Utils.emptyFn,
            toggleLearnersAttendance: Utils.emptyFn,
            onApplyFilter: Utils.emptyFn,
            onClearFilter: Utils.emptyFn,
            authenticateDelegatedProvider: Utils.emptyFn,
            isSyncBtnRequired: false,
            syncType: 0,
            syncStatus: 0,
            attendanceMarkedOn: "",
            attendanceMarkedBy: "",
            syncInitiatedTime: ""
        };
    },

    getInitialState() {
        return {
            selectedUserDetail: null,
            buzzPostType: null,
            allowedSkills: [],
            allowedPrograms: [],
            selectedLearners: [],
            selectedFilter: null,
            selectedRowIds: [],
        }
    },

    componentDidMount() {
        if (this.props.user.isBuzzEnabled()) {
            this.getBuzzPostType();
            this.getAllowedSkills();
        }
    },

    render: function () {
        var columns = this.getGridColumns();
        return (
            <div className="completion-report-details-ctr" onScroll={this.props.onScroll}>
                <SkilltronUI.util.SearchWidgetV2
                    key={this.props.batchKey}
                    title={""}
                    ref={"searchWidget"}
                    ctrCls="completion-report-details classroom-attendance-marking"
                    columns={columns}
                    nonSelectable={this.props.selectedBatchId !== 0 ? false : true}
                    searchable={false}
                    hideBottomButtons={true}
                    serverSideSorting={true}
                    sortColumn={this.props.sortBy?.orderBy}
                    sortOrder={this.props.sortBy?.orderByType}
                    identifierColumn={"identifierColumn"}
                    rowsData={this.props.batchParticipants}
                    onSortChange={this.props.onSortChange}
                    totalCount={this.props.totalCount}
                    isRecordLoading={this.props.isFetching}
                    isFilterRequired={this.isFilterRequired()}
                    onRowChecked={this.onLearnersSelection}
                    onClearFilter={this.props.onClearFilter}
                    getFilterTab={this.getFilterTab}
                    getAdditionalBtns={this.getAdditionalBtns}
                    getSelectedRows={this.getSelectedRows}
                    additionalInfoText={this.getAdditionalInfoText}
                    isCheckBoxdisabled = {this.checkWhetherTrainerCanMarkAttendance()}
                />
                {this.state.selectedUserDetail
                    && (<ClassRoomBuzzPostView
                            user={this.props.user}
                            data={this.state.selectedUserDetail}
                            programId={this.props.moduleData.programId}
                            skillName={this.props.moduleData.skillName}
                            moduleId={this.props.moduleData.moduleId}
                            allowedSkills={this.state.allowedSkills}
                            allowedPrograms={this.state.allowedPrograms}
                            buzzPostType={this.state.buzzPostType}
                            onClose={this.onBuzzPostClose}
                        />)}
            </div>);
    },

    isFilterRequired: function() {
        if (this.props.selectedBatchId !== 0) {
            if (!this.checkWhetherTrainerCanMarkAttendance()) {
                var selectedSession = this.props.batchData.iltBatchSessions.find(function (batch) {
                    return batch.moduleSessionRecordId === this.props.selectedSessionId;
                }, this);
                var isLiveProviderMeetingEnabled = false;
                var isLiveProviderMeetingStarted =false;
                var isLiveProviderMeetingSyncCompleted = false;
                let isManualSync = selectedSession?.syncType == SyncTypes.MANUAL
                let isMsTeamsDManualSync = selectedSession?.liveProviderDetail?.providerType ===  Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D && isManualSync;
                if (selectedSession?.liveProviderDetail && selectedSession?.liveProviderDetail.providerMeetingId) {
                    const isBasicGmeet = this.props.checkProviderIsBasicGmeet(selectedSession.liveProviderDetail?.providerType);
                        if (!isBasicGmeet && !isMsTeamsDManualSync) {
                            isLiveProviderMeetingEnabled = true;

                            if (selectedSession.isProviderMeetingDelivered()) {
                                isLiveProviderMeetingStarted = true;
                            }
                            if (selectedSession.isProviderMeetingSynced()) {
                                isLiveProviderMeetingSyncCompleted = true;
                            }
                        }
                    }
                  return (!(isLiveProviderMeetingEnabled && !isLiveProviderMeetingStarted) || (isLiveProviderMeetingEnabled && isLiveProviderMeetingStarted && !isLiveProviderMeetingSyncCompleted) )
            }
            return false;
        }
    },

    getFilter: function (filterOption){
        return <div className="filter-tab">
            <SelectDropDown
                placeholder={S.getLocaleText("common.filterButton")}
                ctrCls="col-xs-12 type-selector"
                onSelect={this.updateSelectedFilter}
                options={filterOption}
                optionRenderer={this.optionRenderer}
                isArrowIconNeeded={false}
            />
            {this.state.selectedFilter != null
                && <span className="attendance-clear-filter" onClick={this.clearFilter}>
                    {S.getLocaleText("common.clearFilterLabel")}
                </span>}
        </div>
    },

    clearFilter: function(){
        this.setState({
           selectedFilter: null
        })
        var columns = this.getGridColumns();
        this.props.onClearFilter(columns[0]);
    },

    optionRenderer (option = {}) {
        const optionDiv = (
            <div className={`select-item`}>
            <div className={`select-label-ctr`}>
                {option.label}
            </div>
            <div className="select-option-icons">
            {option.value === this.state.selectedFilter
                && <div className="tick-icon">
                    <AppIcon iconCls={"tick-mark-icon"} isNewIcon={true} />
                </div>}
            </div>
        </div>
        )
        return optionDiv;
    },

    getAdditionalBtns: function() {
       if(this.props.isSyncBtnRequired){
            return this.getSyncBtn();
        }

       if(this.isFilterRequired()){
        return this.getFilterTab();
       }
       return this.getAdditionalInfoText()

    },

    getAdditionalInfoText: function () {
        let selectedSession = null;
        if (this.props.selectedBatchId !== 0) {
             selectedSession = this.props.batchData.iltBatchSessions.find(function (batch) {
                return batch.moduleSessionRecordId === this.props.selectedSessionId;
            }, this);
        }
        const isLiveProviderSync = selectedSession?.syncType == SyncTypes.LIVE_PROVIDER;
        const syncCompletedTime = selectedSession?.syncCompletedTime;
        const attendanceMarkedOn = this.props.attendanceMarkedOn;
        const attendanceMarkedBy = this.props.attendanceMarkedBy;
        const isMsTeamsD = selectedSession?.liveProviderDetail?.providerType ===  Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D;
        let infoText = S.getLocaleText("skillDetailedView.delegatedTeams.syncAttendanceInfo");
        const defaultDateString = "0001-01-01T00:00:00";
        if(isMsTeamsD && isLiveProviderSync && syncCompletedTime && (defaultDateString != syncCompletedTime)){
            infoText = infoText.format(moment.utc(syncCompletedTime).local().format('D MMM, YYYY [at] h:mm A'));
            return <div className="sync-info-text">{infoText}</div>
        }
        else if(isMsTeamsD && !isLiveProviderSync && defaultDateString != attendanceMarkedOn && attendanceMarkedBy != "" ) {
            infoText = S.getLocaleText("skillDetailedView.delegatedTeams.attendanceUpdatedInfo").format(attendanceMarkedBy, moment.utc(attendanceMarkedOn).local().format('D MMM, YYYY [at] h:mm A'));
            return <div className="sync-info-text">{infoText}</div>
        }
    },

    getFilterTab: function() {
        var filterOption=[
            {
                value: Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED,
                label: S.getLocaleText("courseManagementView.batchDetails.unmarkedFilterLabel")
            },
            {
                value: Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.PRESENT,
                label: S.getLocaleText("courseManagementView.batchDetails.markedFilterLabel")
            }
        ];
        var isNoRowsSelected = this.refs?.searchWidget.getSelectedRows()?.length == 0
        var batchSelector = [
            <div key={1} className='learner-selector'>
                {!this.props.isCompleted && this.getFilter(filterOption)}
            </div>,
            <div key={2} className= "users-selected-count">
                {!isNoRowsSelected ? S.getLocaleText("widgets.userSelectionWidget.usersSelectedCount").format(this.state.selectedRowIds?.length, this.props.totalCount) : ""}
            </div>,
            <div key={3} className="additional-buttons">
                {this.getAdditionalInfoText()}
                <AppButton
                    buttonLabel={S.getLocaleText("courseManagementView.batchDetails.markLearnersPresentLabel")}
                    buttonCls="secondary-button cancel-btn"
                    buttonIconCls="icon-close-delete"
                    disabled={isNoRowsSelected}
                    clickHandler={()=>{this.markAttendanceAsPresent(),this.refs?.searchWidget.clearSelection()}}/>
                <AppButton
                    buttonLabel={S.getLocaleText("courseManagementView.batchDetails.markLearnersAbsentLabel")}
                    buttonCls="secondary-button cancel-btn"
                    buttonIconCls="icon-close-delete"
                    disabled={isNoRowsSelected}
                    clickHandler={()=>{this.markAttendanceAsAbsent(),this.refs?.searchWidget.clearSelection()}}/>
            </div>
        ];
        if(this.props.selectedBatchId !== 0)
        {
            return <div className="learners-selector-filter" >{batchSelector}</div>
        }
    },

    getSyncBtn: function() {
        let btncls = "";
        let message = "";
        let iconcls = "";
        let {syncStatus, syncInitiatedTime} = this.props;

        const defaultDateString = "0001-01-01T00:00:00";

        if(syncInitiatedTime != defaultDateString && syncStatus === SyncStatuses.INITIATED)
        {
            const syncInitiatedTimeDiff = moment.duration(moment().diff(moment(syncInitiatedTime)));
            if(syncInitiatedTimeDiff && syncInitiatedTimeDiff.asMinutes() >= 45){
                syncStatus = SyncStatuses.ERROR;
            }
            else if(syncInitiatedTimeDiff && syncInitiatedTimeDiff.asMinutes() >= 10){
                syncStatus = SyncStatuses.SYNC_PENDING_ERROR;
            }
        }
        if (syncStatus > 0) {

            const syncMap = new Map([
                [1, {
                  messageKey: "skillDetailedView.delegatedTeams.syncInitiatedMsg",
                  btnCls: "sync-inprogress",
                  iconCls: "icon-success-tick"
                }],
                [2, {
                  messageKey: "skillDetailedView.delegatedTeams.syncStartedMsg",
                  btnCls: "sync-inprogress",
                  iconCls: "icon-success-tick"
                }],
                [3, {
                  messageKey: "skillDetailedView.delegatedTeams.syncCompleted",
                  btnCls: "success-v2",
                  iconCls: "icon-success-tick"
                }],
                [4, {
                  messageKey: "skillDetailedView.delegatedTeams.syncFailedMsg",
                  btnCls: "sync-icon",
                  iconCls: "fail-v2"
                }],
                [5, {
                  messageKey: "skillDetailedView.delegatedTeams.syncFailedMsg",
                  btnCls: "sync-icon",
                  iconCls: "fail-v2"
                }],
                [6, {
                    messageKey: "skillDetailedView.delegatedTeams.syncInprogressMsg",
                    btnCls: "sync-inprogress",
                    iconCls: "icon-warning-toast"
                  }]
              ]);

              if (syncMap.has(syncStatus)) {
                const { messageKey, btnCls, iconCls } = syncMap.get(syncStatus);
                message = S.getLocaleText(messageKey);
                btncls = btnCls;
                iconcls = iconCls;
              }
        }
        let htmlRawContent = (<div className="tooltip-sync-status">
            <AppIcon iconCls={iconcls} isNewIcon={true} ctrCls={iconcls}/>
            {message}
        </div>);

        const isDisabled = [SyncStatuses.INITIATED, SyncStatuses.REPORT_RECEIVED, SyncStatuses.SYNC_PENDING_ERROR].includes(syncStatus);
        const syncBtn = (
            <SkilltronUI.util.Tooltip
            ctrCls="classroom-main-btn tooltip-dark"
            rawHtml = {htmlRawContent}
            position={Skilltron.model.PositionTypes.BOTTOM}
            hideTooltip={!message}>
                <AppButton
                    buttonCls={`cta-button sync-btn ${btncls}`}
                    buttonLabel={S.getLocaleText("skillDetailedView.creation.syncAttendance")}
                    buttonIconCls={btncls}
                    disabled={isDisabled}
                    buttonIconCtrCls={btncls}
                    isNewIcon={true}
                    clickHandler={this.props.authenticateDelegatedProvider}>
                </AppButton>
            </SkilltronUI.util.Tooltip>)
        return <div className="sync-btn-container" >{[syncBtn, this.getAdditionalInfoText()]}</div>
    },

    checkWhetherTrainerCanMarkAttendance: function(){
        const {syncType} = this.props;
        if (this.props.selectedBatchId !== 0) {
            var selectedSession = this.props.batchData.iltBatchSessions.find(function (batch) {
                return batch.moduleSessionRecordId === this.props.selectedSessionId;
            }, this);
            const isManualSync = syncType != SyncTypes.LIVE_PROVIDER
            if(selectedSession?.liveProviderDetail?.providerType == Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D &&  !isManualSync)
            {
               return true;
            }
            var now = moment();
            var startDate = selectedSession ? selectedSession.sessionStartDate : this.props.batchData.batchStartDate;
            return (this.props.isReadOnly || moment(startDate).isAfter(now))
        }
    },

    getSelectedRows: function(selectedRows){
      this.setState({
          selectedRowIds:  selectedRows
      })
    },

    updateSelectedFilter: function(event, option){
      this.setState({
          selectedFilter: option.value
      })
      this.props.onApplyFilter(option.value);
    },

    getGridColumns: function () {
        var columns = [], me = this;
        columns = [
            {
                key: "userName",
                sortColumnKey: "user_name",
                name: S.getLocaleText("common.userName"),
                sortable: !this.props.user.isPIIDataEncrypted(),
                type: Skilltron.model.ColumnType.STRING,
                cls: "participant-id-col half-string-column"
            },
            {
                key: "participantName",
                sortColumnKey: "Display_name",
                name: S.getLocaleText("skillDetailedView.creation.participantNameLabel"),
                sortable: !this.props.user.isPIIDataEncrypted(),
                type: Skilltron.model.ColumnType.STRING,
                cls: "break-long-text heading participant-name-col half-string-column",
            }, {
                key: "userStatus",
                sortColumnKey: "user_status",
                name: S.getLocaleText("common.userStatus"),
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                cls: "half-string-column participant-id-col ",
                renderer: function (data) {
                    return data.getUserStatus();
                }
            }
        ];
        if (me.props.moduleData.preModuleCount > 0) {
            columns.push({
                key: "preModuleCompletionCount",
                name: S.getLocaleText("skillDetailedView.creation.prereadLabel"),
                cls: (this.props.isReadOnly) ? "preread heading" : " text-center heading",
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return me.renderPercentDisplay(me.props.moduleData.preModuleCount, data.preModuleCompletionCount);
                }
            });
        }
        if (me.props.selectedBatchId === 0) {
            columns.push({
                key: "batchName",
                name: S.getLocaleText("common.batch"),
                cls: " text-center heading",
                sortable: false
            });
        }
        if (me.props.selectedBatchId !== 0) {
            var selectedSession = this.props.batchData.iltBatchSessions.find(function (batch) {
                return batch.moduleSessionRecordId === this.props.selectedSessionId;
            }, this);
            let isDelegatedMsSession = selectedSession?.liveProviderDetail?.providerType == Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D ;
            var isLiveProviderMeetingEnabled = false;
            var isLiveProviderMeetingStarted =false;
            var isLiveProviderMeetingSyncCompleted = false;

            if (selectedSession &&
                selectedSession.liveProviderDetail &&
                selectedSession.liveProviderDetail.providerMeetingId) {
                const isBasicGmeet = this.props.checkProviderIsBasicGmeet(selectedSession.liveProviderDetail?.providerType);
                if (!isBasicGmeet) {
                    isLiveProviderMeetingEnabled = true;

                    if (selectedSession.isProviderMeetingDelivered()) {
                        isLiveProviderMeetingStarted = true;
                    }
                    if (selectedSession.isProviderMeetingSynced()) {
                        isLiveProviderMeetingSyncCompleted = true;
                    }
                }
            }

            var isCommentFieldReadOnly = (isLiveProviderMeetingEnabled && !isLiveProviderMeetingSyncCompleted);

            var now = moment(),
                startDate = selectedSession ? selectedSession.sessionStartDate : this.props.batchData.batchStartDate,
                readonlyCls = (this.props.isReadOnly || moment(startDate).isAfter(now) || (isDelegatedMsSession && me.props.syncType !== SyncTypes.MANUAL) ) ? "read-only" : "";
            columns.splice(3, 0, {
                key: "attendance",
                name: S.getLocaleText("skillDetailedView.creation.attendanceLabel"),
                cls: " break-long-text attendance heading",
                type: Skilltron.model.ColumnType.NUMBER,
                sortable: false,
                renderer: function (data) {
                    var participantId = data.participantId;
                    if (data.sessionParticipationLog && data.sessionParticipationLog.length > 0) {
                        var currentSessionLog = data.sessionParticipationLog.find(function (log) {
                            return log.sessionId === me.props.selectedSessionId;
                        });
                        if (currentSessionLog) {
                            data = currentSessionLog;
                        }
                    }
                    var presentCls = "", absentCls = "", unmarkedCls = "";
                    if (data.attendance === Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.PRESENT) {
                        presentCls = "selected";
                    } else if (data.attendance === Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.ABSENT) {
                        absentCls = "selected";
                    } else {
                        unmarkedCls = "selected";
                    }
                    const {syncType, syncStatus} = me.props;
                    const isSyncCompleted = syncType === SyncTypes.LIVE_PROVIDER && syncStatus === SyncStatuses.SYNC_COMPLETED
                    var toRender = "";
                    const isMarkAttendanceTextNeeded = isDelegatedMsSession ? me.props.syncType != SyncTypes.MANUAL && (isLiveProviderMeetingEnabled && !isLiveProviderMeetingStarted) : isLiveProviderMeetingEnabled && !isLiveProviderMeetingStarted;
                    const isComputingAttendanceTextNeeded = isDelegatedMsSession ? me.props.syncType != SyncTypes.MANUAL && (isLiveProviderMeetingEnabled && !isSyncCompleted) :  isLiveProviderMeetingEnabled && isLiveProviderMeetingStarted && !isLiveProviderMeetingSyncCompleted;

                    if (isMarkAttendanceTextNeeded) {
                        toRender = <div className={"attendance-present " + presentCls}>
                            {S.getLocaleText("skillDetailedView.creation.markAttendanceSyncFromGameinarMsg")}
                        </div>;
                    }
                    else if (isComputingAttendanceTextNeeded) {
                        toRender = <div className={"attendance-present " + presentCls}>
                            {S.getLocaleText("skillDetailedView.creation.computingAttendanceSyncFromGameinarMsg")}
                        </div>;
                    }

                    else if (!me.props.isReadOnly) {
                        let unmarkedOption = "";
                        const isCompleted = me.props.isCompleted;
                        const isStrict = me.props.batchData.isStrictAdherenceForLearners || me.props.batchData.isStrictAdherence;
                        const updateAttendance = (!isStrict || isCompleted) ? me.updateAttendance : Utils.emptyFn;

                        if (!isCompleted) {
                            unmarkedOption =
                                <div className={"attendance-present text-uppercase " + unmarkedCls}
                                     data-value={Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED}
                                     data-participantId={participantId}
                                     onClick={updateAttendance}>
                                    <div className="attendance-radio">
                                        <span className={"attendance-inner " + unmarkedCls}/>
                                    </div>
                                    {S.getLocaleText("common.unmarkedLabel")}
                                </div>;
                        }

                        toRender = <div className={"attendance-container " + readonlyCls}>
                            {unmarkedOption}
                            <div className={"attendance-present text-uppercase " + presentCls}
                                 data-value={Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.PRESENT}
                                 data-participantId={participantId}
                                 onClick={updateAttendance}>
                                <div className="attendance-radio">
                                    <span className={"attendance-inner " + presentCls}/>
                                </div>
                                {S.getLocaleText("common.presentLabel")}
                            </div>
                            <div className={"attendance-present text-uppercase " + absentCls}
                                 data-value={Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.ABSENT}
                                 data-participantId={participantId}
                                 onClick={updateAttendance}>
                                <div className="attendance-radio">
                                    <span className={"attendance-inner " + absentCls}/>
                                </div>
                                {S.getLocaleText("common.absentLabel")}
                            </div>
                        </div>;
                    } else {
                        var attendanceTxt = Skilltron.model.skill.ClassRoomParticipant.getAttendanceStatus(data.attendance);
                        toRender = <div className={"attendance-container " + readonlyCls}>
                            <div className={"attendance-present text-uppercase " + presentCls}>
                                {attendanceTxt}
                            </div>
                        </div>
                    }
                    return toRender;
                }
            });
            columns.splice(3, 0, {
                key: "comments",
                name: S.getLocaleText("skillDetailedView.creation.commentsLabel"),
                cls: " comments break-long-text heading ",
                type: Skilltron.model.ColumnType.STRING,
                sortable: false,
                renderer: function (data) {
                    var participantId = data.participantId;
                    if (data.sessionParticipationLog && data.sessionParticipationLog.length > 0) {
                        var currentSessionLog = data.sessionParticipationLog.find(function (log) {
                            return log.sessionId === me.props.selectedSessionId;
                        });
                        if (currentSessionLog) {
                            data = currentSessionLog;
                        }
                    }
                    var comment = data.comments;
                    if (me.props.isReadOnly && comment === "") {
                        comment = S.getLocaleText("skillDetailedView.creation.noCommentsYetLabel");
                    }
                    var toRender = "";
                    if (!me.props.isReadOnly) {
                        toRender = <SkilltronUI.util.ExpandingTextArea
                            rows="1"
                            maxCharacter={150}
                            placeholder={S.getLocaleText("skillDetailedView.creation.addCommentsLabel")}
                            ctrCls="input-item"
                            readonly={me.props.isReadOnly || isCommentFieldReadOnly}
                            data={participantId}
                            ref="commentsRef"
                            onChange={me.onCommentsChange}
                            value={comment || ""} />;

                    } else {
                        toRender = comment === "" ? "-" : comment;
                    }
                    return toRender;
                }
            });
            if (me.props.moduleData.materialCount > 0) {
                columns.push({
                    key: "materialCompletionCount",
                    name: S.getLocaleText("skillDetailedView.creation.trainingMaterialLabel"),
                    cls: "trainingmaterial text-center heading",
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return me.renderPercentDisplay(me.props.moduleData.materialCount, data.materialCompletionCount);
                    }
                });
            }
            if (me.props.moduleData.postModuleCount > 0) {
                columns.push({
                    key: "postModuleCompletionCount",
                    name: S.getLocaleText("skillDetailedView.creation.postreadLabel"),
                    cls: " postread text-center heading",
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return me.renderPercentDisplay(me.props.moduleData.postModuleCount, data.postModuleCompletionCount);
                    }
                });
            }

            if (this.props.moduleData.evaluationId > 0) {
                columns.push({
                    key: "isSurveyTaken",
                    name: S.getLocaleText("common.survey"),
                    cls: "survey heading",
                    type: Skilltron.model.ColumnType.NUMBER,
                    sortable: true,
                    renderer: function (data) {
                        var completionIcon = (data.isSurveyTaken) ? "icon-okay" : "icon-close-delete";
                        return <AppIcon ctrCls={completionIcon} iconCls={completionIcon}/>
                    }
                });
            }

            if (!this.props.isReadOnly && this.props.user.isBuzzEnabled()) {
                columns.push({
                    key: "participantId",
                    name: "",
                    cls: "document-share heading",
                    type: Skilltron.model.ColumnType.STRING,
                    sortable: false,
                    renderer: (data)=> (data.buzzPostId > 0
                        ? (<p onClick={()=> me.navigateToBuzzPost(data.buzzPostId)}>
                            {S.getLocaleText("skillDetailedView.creation.sharedDocumentLabel")}
                        </p>)
                        :(<AppButton buttonLabel={S.getLocaleText("skillDetailedView.creation.shareDocumentLabel")}
                            buttonCls="classroom-main-btn"
                            buttonIconCls="icon-share2"
                            clickHandler= {() =>me.setSelectedUserDetail(data)}/>)
                        )
                });
            }
        }
        return columns;
    },

    onCommentsChange: function (comment, participantId) {
        this.props.onCommentUpdate(comment, participantId);
    },

    updateAttendance: function (e) {
       e.stopPropagation();
       this.props.onUpdateAttendance(e);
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

    setSelectedUserDetail(data){
        this.setState({
            selectedUserDetail: data
        })
    },

    onLearnersSelection(selectedRows, affectedRows ) {
       var selectedRows = selectedRows?.filter((row, index, self) => self.findIndex(r => r.data === row.data) === index);
       var learnerData = selectedRows?.map(s=>s.data);
       this.setState({
        selectedLearners: { learnerData },
        selectedRowIds: selectedRows
       })
    },

    markAttendanceAsPresent() {
        this.props.toggleLearnersAttendance(false,null,Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.PRESENT, this.state.selectedLearners);
    },

    markAttendanceAsAbsent() {
        this.props.toggleLearnersAttendance(false,null,Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.ABSENT, this.state.selectedLearners);
    },

    getBuzzPostType() {
        const me  = this;
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/getBuzzPostTypes"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (response)=> {
                const data = JSON.parse(response);
                if(Array.isArray(data)){
                    const buzzPostType = _.find(data,['buzzPostTypeId',Skilltron.model.BuzzPostItem.BuzzPostType.BUZZ_POST]);
                    me.setState({
                        buzzPostType
                    })
                }
            }
        }).submitRequest();
    },

    getAllowedSkills() {
        const me = this;
        const apiToCall = "{0}/{1}".format(this.props.user.getSubjectsMethodName(this.props.user.baseUserContext), this.props.moduleData.programId);
        let subjectModelClass = this.props.user.getSubjectModelClass(); // Subject represents Skills or Courses

        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: (responseText)=> {
                let skillData = JSON.parse(responseText);
                const skills = _.map(skillData, skill=> new subjectModelClass(skill));
                let programs = _.uniqBy(skillData, 'programId');
                programs = _.map(programs , skill=> ({
                                        programId: skill.programId,
                                        programName:  skill.programName
                                    }));

                me.setState({
                    allowedSkills: skills,
                    allowedPrograms: programs,
                });
            }
        }).submitRequest();
    },

    onBuzzPostClose() {
        this.props.onBuzzPostAdd();
        this.setSelectedUserDetail(null);
    },

    navigateToBuzzPost(buzzPostId)  {
        window.open("/#!/programs/{0}/buzz/{1}".format(this.props.moduleData.programId, buzzPostId),"_blank");
    }
});
