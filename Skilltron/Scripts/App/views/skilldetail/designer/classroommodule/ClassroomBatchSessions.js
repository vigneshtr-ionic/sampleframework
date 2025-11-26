import AppDrawerTrigger from "../../../../components/AppDrawer";
import Toast from "../../../../components/Toast";
import {
    getBatchIdsToExclude,
    checkSessionWithinBatchSchedule,
} from "../../../../helpers/ClassroomHelper";
import NetworkResponseCode from "../../../../model/enum/NetworkResponseCode";
import SessionProviderDoc from "./SessionProviderDoc";
import GenericConfirmationModal from "../../../../components/modals/GenericConfirmationModal";
import { ActionTypeEnum } from "../../../../components/modals/GenericConfirmationModal";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

const ClassroomBatchSessions = React.createClass({
    mixins: [SkilltronUI.mixin.ExternalAuthenticationMixin],
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        moduleData: React.PropTypes.object,
        batchData: React.PropTypes.object,
        batchMirror: React.PropTypes.object,
        canEdit: React.PropTypes.bool,
        onSessionUpdate: React.PropTypes.func,
        onBack: React.PropTypes.func,
        isInReadOnlyMode: React.PropTypes.bool,
        liveProviders: React.PropTypes.array,
        onSave: React.PropTypes.func,
        moduleBatches: React.PropTypes.array,
        viewState: React.PropTypes.number,
        uiSessionRefreshKey: React.PropTypes.number,
        onInstructorUpdate: React.PropTypes.func,
        scheduledSessions: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            isInReadOnlyMode: false,
            liveProviders: [],
            onSave: Utils.emptyFn,
            viewState: 1,
            onBack: Utils.emptyFn,
            onInstructorUpdate: Utils.emptyFn,
        };
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Button 2 - Popup
            batchData: this.props.batchData,
            optionsClicked: false,
            moduleBatches: [],
            selectedBatches: [],
            updateKey: new Date().valueOf(),
            searchText: "",
            currentAction: null,
            clonedSessionId: 0,
            showRecurringConfirmation: false,
            deleteChildSessions: false,
            showParentDeletionConfirmation: false,
            selectedSessionIds: [],
            selectedSessions: [],
            activeDocTab: null,
            conflictSessions: new Map(),
            selectedConflict: null,
            toDisableSessionSave: false,
            invalidSessionsIds: new Set(),
        };
    },

    componentWillReceiveProps(nextProps) {
        if (this.props.viewState != nextProps.viewState) {
            const currentViewState = nextProps.viewState || this.state.viewState;
            if (currentViewState === 2) {
                this.showSessionsPopup();
            }
        }
        if (this.props.uiSessionRefreshKey != nextProps.uiSessionRefreshKey) {
            this.setState({
                batchData: nextProps.batchData,
            });
        }
    },

    render: function () {
        var toRender = null;
        switch (this.state.viewState) {
            case 1:
                toRender = this.renderBatchSessions();
                break;
            case 2:
                toRender = this.renderSessionsPopup();
                break;
            case 3:
                toRender = this.renderCloningPopup();
                break;
        }
        return toRender;
    },

    getSessionsInRenderOrder: function () {
        var batchData = this.state.batchData;
        var sessionsInOrder = [];
        batchData.iltBatchSessions.forEach(function (session) {
            if (!session.isRecurring && !sessionsInOrder.includes(session)) {
                // session.parentSessionId = session.moduleSessionRecordId;
                sessionsInOrder.push(session);
                var childSessions = batchData.iltBatchSessions.filter(function (childSession) {
                    return (childSession.isRecurring && childSession.parentSessionId === session.moduleSessionRecordId);
                });
                if (childSessions) {
                    sessionsInOrder = sessionsInOrder.concat(childSessions);
                }
            }
        });
        return sessionsInOrder;
    },

    renderBatchSessions: function () {
        var batchData = this.state.batchData;
        var sessionsBtn = null, invalidSessionsAlertIcon = "", warningCls = "";
        const platformConfig = this.props.user.getPlatformModuleConfiguration();
        const isAutoBatchNameRuleEnabled = platformConfig.isAutoBatchNameRuleEnabled();
        if (platformConfig.toEnableSessionsForBatches() && (batchData.isBatchNameValid() || isAutoBatchNameRuleEnabled)) {
            if (batchData.iltBatchSessionsCount > 0) {
                var editButton = "", clickMethod = this.showSessionsPopup;
                var invalidSessions = this.getInvalidSessions(batchData);
                const needInstructor = batchData.iltBatchSessions.some(session => !session.presenters || session.presenters.length === 0);
                if (invalidSessions.length > 0 || needInstructor) {
                    warningCls = "invalid-warning";
                    clickMethod = needInstructor ? this.renderNeedInstructorAlert : this.showInvalidSessionPopup;
                    invalidSessionsAlertIcon = (
                        <AppIcon
                            ctrCls="session-invalid-icon"
                            iconCls="icon-alert"
                        />
                    );
                    editButton = (
                        <AppButton
                            buttonCls="session-edit-btn "
                            isNewIcon={true}
                            buttonIconCls={"corp-icon-edit-18"}
                            clickHandler={clickMethod}
                        />
                    );
                }
                sessionsBtn = (
                    <div className={"no-padding session-records sessions-container "}>
                        <div className={"session-content " + warningCls}>
                            {invalidSessionsAlertIcon}
                            <AppButton
                                uniqueId="session-button"
                                clickHandler={clickMethod}
                                disabled={batchData.iltBatchSessions.length === 0}
                                buttonLabel={
                                    batchData.iltBatchSessionsCount === 1
                                        ? S.getLocaleText("courseManagementView.batchDetails.sessionsWithCount.singular")
                                            .format(batchData.iltBatchSessionsCount)
                                        : S.getLocaleText("courseManagementView.batchDetails.sessionsWithCount.plural")
                                            .format(batchData.iltBatchSessionsCount)
                                }
                            />
                            <AppIcon
                                ctrCls="required-field-icon"
                                iconCls="icon-required-field"
                            />
                            {editButton}
                        </div>
                    </div>
                );
            } else if (!batchData.isCompleted() && this.hasAddSessionAccess()) {
                var toolTip = "";
                var isBatchDateNotValid = (
                    batchData.batchStartDate === "" ||
                    batchData.batchEndDate === "");
                if (isBatchDateNotValid) {
                    toolTip = S.getLocaleText("skillDetailedView.creation.batchSessionTooltip");
                }

                sessionsBtn = (
                    <div className={"no-padding session-button-container sessions-container "}>
                        <AppButton
                            buttonCls="batch-delete-btn add-session-btn number-session"
                            buttonLabel={"skillDetailedView.creation.addSessionsButtonLabel"}
                            tooltipText={toolTip}
                            disabled={
                                batchData.batchStartDate === "" ||
                                batchData.batchEndDate === ""
                            }
                            clickHandler={this.showSessionsPopup}
                        />
                        <AppIcon
                            ctrCls="required-field-icon"
                            iconCls="icon-required-field"
                        />
                    </div>
                );
            }
        }
        return sessionsBtn;
    },

    editSaveSessionState: function (toDisable) {
       this.setState({
        toDisableSessionSave: toDisable
       })
    },

    renderSessionsPopup: function () {
        if(!this.state.showSessionPopup) {
            return null;
        }
        const { batchData, optionsClicked } = this.state;
        const { canEdit, isInReadOnlyMode } = this.props;
        const selectedBatch = batchData;
        const isCompleted = selectedBatch.isCompleted();
        const invalidSessions = this.getInvalidSessions(selectedBatch);
        const overlappedSessions = this.getAvailableOverlappedSessions(selectedBatch);
        const hasAnyChanges = this.hasAnyChanges();
        const saveMethod = selectedBatch.isExternalAuthenticationNeeded()
            ? () => this.authenticateProvider(selectedBatch)
            : this.saveBatchSessions;
        const toolTipText =
            overlappedSessions.length > 0
                ? S.getLocaleText("skillDetailedView.creation.sessionOverlapToolTip")
                : invalidSessions.length > 0
                ? S.getLocaleText("skillDetailedView.creation.sessionInvalidToolTip")
                : "";
        const canSave = this.canSaveSessions();
        const {toDisableSessionSave} = this.state;

        let saveBtn = (
            <AppButton
                buttonCls={"save-btn"}
                buttonLabel={"common.saveButton"}
                disabled={
                    !hasAnyChanges ||
                    !canSave ||
                    invalidSessions.length > 0 ||
                    overlappedSessions.length > 0 ||
                    toDisableSessionSave
                }
                clickHandler={saveMethod}
            />
        );
        if (toolTipText) {
            saveBtn = (
                <SkilltronUI.util.Tooltip
                    message={toolTipText}
                    position={"top"}
                    ctrCls={"btn-tool-tip invalid-session-tooltip"}
                >
                    {saveBtn}
                </SkilltronUI.util.Tooltip>
            );
        }
        const canShowEdit = selectedBatch.iltBatchSessions.length > 0 && !isInReadOnlyMode && this.hasAddSessionAccess() && !isCompleted;
        
        return (
        <div className={"setting-overlay sessions-overlay session-overlay"}>
            <div className="col-xs-12 advance-setting-alert sessions-screen">
                <header>
                    <AppButton
                        buttonCls={"back-button"}
                        buttonIconCls={"icon-next-resp"}
                        clickHandler={this.hideSessionsPopup}
                        isNewIcon={true}
                    />
                    <div className="vl"/>
                    <h1>
                        {S.getLocaleText("skillDetailedView.creation.sessionsUnderLabel")
                            .format(selectedBatch.batchName)}
                    </h1>
                    {canShowEdit && [
                        <AppButton
                            key="add-session-btn"
                            buttonCls={"action-button"}
                            buttonLabel={"skillDetailedView.creation.addSessionsButtonLabel"}
                            clickHandler={this.addSession}
                        />,
                        <AppButton
                            key="more-button"
                            buttonCls={"more-button"}
                            buttonIconCls={"icon-more"}
                            clickHandler={this.expandOptions}
                        />
                    ]}

                    {optionsClicked &&
                    <div className="more-menu">
                        <div
                            className="setting-overlay"
                            onClick={this.collapseOptions}
                        />
                        {this.renderExpandedOptions()}
                    </div>
                    }
                </header>
                {this.renderSessionRecords(overlappedSessions)}
                {!isCompleted &&
                    <div className={"button-container session-button-container"}>
                        <AppButton
                            buttonCls={"cancel-btn secondary-button"}
                            buttonLabel={hasAnyChanges ? "common.cancelButton" : "common.closeButton"}
                            clickHandler={this.hideSessionsPopup}
                        />
                        {canEdit && saveBtn}
                    </div>
                }
                {this.checkAndProceedRecurringEntries()}
                {this.displayParentDeletionAlert()}
                {this.renderSessionDoc()}
                {this.renderConflictAlert()}
            </div>
        </div>);
    },

    displayParentDeletionAlert: function () {
        var deletionPopup = "";
        if (this.state.showParentDeletionConfirmation) {
            deletionPopup = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        ctrCls="session-recurring-alert"
                        messageText={S.getLocaleText("skillDetailedView.listing.parentSessionDeletion")}
                        yesButtonText={S.getLocaleText("common.yesButton")}
                        noButtonText={S.getLocaleText("common.noButton")}
                        onCancel={this.hideDeletionConfirmation}
                        onSubmit={this.saveDeletionPreferenceAndProceed.bind(this, true)}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            );
        }
        return deletionPopup;
    },

    saveDeletionPreferenceAndProceed: function (deleteChildSessions) {
        this.setState({
            deleteChildSessions: deleteChildSessions,
        }, function () {
            this.deleteSelectedSession();
        });
    },

    handleError: function (error) {
        console.log("Error on accessing token", error);
        Skilltron.app.AppHelper.hideLoadingMask();
    },

    handleRefreshToken: function (refreshTokenRespnose) {
        Skilltron.app.AppHelper.hideLoadingMask();
        if (this.state.currentAction === this.sessionActions.DELETE) {
            const session = this.state.selectedSessionIds;
            this.setState({
                optionsClicked: false,
                currentAction: null,
            }, function () {
                this.removeSession(session, refreshTokenRespnose.accessToken);
            });
        } else {
            this.saveBatchSessions(refreshTokenRespnose.accessToken);
        }
    },

    renderCloningPopup: function () {
        const batchListingUrl = Skilltron.app.AppHelper.getServerUrl("api/module/getBatchListWithCounts");
        const queryParam = {
            moduleId: this.props.moduleData.moduleId,
            excludeBatchIds: getBatchIdsToExclude(this.props.moduleBatches, this.state.batchData),
            limit: 20,
            searchText: this.state.searchText,
            fetchFutureBatches: true,
        };
        return (
            <div className={"setting-overlay sessions-overlay session-overlay"}>
                <div className="col-xs-10 advance-setting-alert sessions-alert session-cloning-popup">
                    <div className={"popup-heading"}>
                        <div className={"heading-text"}>
                            <span
                                className="session-text"
                                onClick={this.hideCloningPopup}
                            >
                                <AppIcon
                                    iconCls="icon-right-arrow"
                                    ctrCls="arrow-icon"
                                />
                            </span>
                            {S.getLocaleText("skillDetailedView.creation.availableBatchesForCloning")}
                        </div>
                        <SkilltronUI.util.ExpandingSearchBox
                            value={this.state.searchText}
                            isLoading={false}
                            isClearable={true}
                            onClear={this.clearSearch}
                            onChange={this.onSearchTextChange}
                            placeholder={S.getLocaleText("courseManagementView.batchDetails.searchForBatchLabel")}
                            onSearchSubmit={this.onSearchSubmit}
                            noCollapse={true}
                            isExpanded={true}
                            onKeyDown={this.handleSearchKeyDown}
                        />
                    </div>
                    <div className="batch-list">
                        <SkilltronUI.view.skilldetail.ClassroomBatchListingWidget
                            user={this.props.user}
                            key={this.state.updateKey}
                            queryParams={queryParam}
                            onRowChecked={this.addRecordInSelection}
                            rowsData={this.getFilteredBatches()}
                            analyticsColumns={this.getBatchesListColumns()}
                            onReportDataFetch={this.reportDataFetch}
                            url={batchListingUrl}
                            allowMultiSelect={false}
                        />
                    </div>
                    {!this.props.isInReadOnlyMode && (
                        <div className={"button-container"}>
                            <AppButton
                                buttonCls={"cancel-btn secondary-button"}
                                buttonLabel={"common.cancelButton"}
                                clickHandler={this.closeSessionPopup}
                            />
                            <AppButton
                                buttonCls={"clone-btn"}
                                buttonLabel={"admin.certificatesView.cloneButtonLabel"}
                                disabled={this.state.selectedBatches.length !== 1}
                                clickHandler={this.cloneToOtherBatches}
                            />
                        </div>
                    )}
                </div>
            </div>
        );
    },

    onSearchTextChange: function (e) {
        var me = this;
        me.setState({
            searchText: e.target.value.toLowerCase(),
        }, function () {
            if (me.state.searchText === "") {
                me.setState({
                    updateKey: new Date().valueOf(),
                });
            }
        });
    },

    clearSearch: function () {
        this.setState({
            searchText: "",
            updateKey: new Date().valueOf(),
        });
    },

    handleSearchKeyDown: function (e) {
        if (e.keyCode === 13) {
            this.onSearchSubmit();
        }
    },

    onSearchSubmit: function () {
        var isValidSearch = this.state.searchText.trim().length > 0;
        if (isValidSearch) {
            this.setState({
                updateKey: new Date().valueOf(),
            });
        }
    },

    addSession: function () {
        const {user, moduleData} = this.props;
        const { batchData } = this.state;
        const sessions = batchData.iltBatchSessions;
        const creator = {
            userId: user.userId,
            firstName: user.firstName,
            lastName: user.lastName,
            userName: user.userName,
            email: user.email,
            profilePic: user.profilePic,
        };
        const { SessionInstructorType } = Skilltron.model.skill.ClassRoomSession;
        sessions.push(
            new Skilltron.model.skill.ClassRoomSession({
                moduleId: moduleData.moduleId,
                batchId: batchData.batchId,
                isNew: true,
                creator,
                presenters: [{...creator, type: SessionInstructorType.PRIMARY}],
            })
        );
        this.setState({
            selectedBatch: {
                ...batchData,
                iltBatchSessions: sessions,
            },
        });
    },

    canSaveSessions() {
        const { batchData, invalidSessionsIds } = this.state;
        return batchData.iltBatchSessions.every((session) => session.isValidSession() && !invalidSessionsIds.has(session.moduleSessionRecordId));
    },

    hasAnyChanges() {
        return JSON.stringify(this.props.batchMirror) !== JSON.stringify(this.props.batchData);
    },

    renderSessionRecords: function (overlappedSessions) {
        const sessionRecords = this.getSessionsInRenderOrder();
        const sessions = sessionRecords.groupBy((r)=>(r.parentSessionId || (!r.isRecurring && r.moduleSessionRecordId)));
        if (sessions.length === 0) {
            return (
                <SkilltronUI.util.EmptyDataView
                    ctrCls="col-xs-12 "
                    iconCls="icon-whiteboard"
                    displayMsg={S.getLocaleText("skillDetailedView.creation.emptyBatchSessionMsg")}
                    btnLabel={"skillDetailedView.creation.addSessionsButtonLabel"}
                    onAdd={this.addSession}
                    displayAddBtn={true}
                />
            );
        }
        const { DELIVERED, COMPLETED } = Skilltron.model.skill.ClassRoomSession.SessionStatus;
        const { user, liveProviders, moduleData, isInReadOnlyMode } = this.props;
        const { batchData, updateKey, conflictSessions } = this.state;
        const canEdit = !isInReadOnlyMode;
        const hasAnyChanges = this.hasAnyChanges();

        const sessionsToRender = sessions.reduce((acc, group, index) => {
            const sessionElements = group.values.map((session, valueIndex) => {
                const isLastChildOfRecurring = group.values.length - 1 === valueIndex && session.isRecurring;
                const isSelected = this.state.selectedSessionIds.includes(session.moduleSessionRecordId);
                let ctrCls = isLastChildOfRecurring ? "recurring-child" : "";
                ctrCls += (isSelected ? " isSelected": "");

                const isSessionOverlapped = overlappedSessions?.some((s) => s.moduleSessionRecordId === session.moduleSessionRecordId);
                const isDelivered = session.isProviderMeetingDelivered() || session.getSessionMetaData()?.status === DELIVERED;
                const isCompleted = session.status === COMPLETED;
                const conflictUserIds = conflictSessions.get(index);
                const entityIndex = batchData.iltBatchSessions.findIndex(s => s.moduleSessionRecordId === session.moduleSessionRecordId);
                return (
                    <div
                        className={`session-record ${ctrCls}`}
                        key={session.moduleSessionRecordId}
                    >
                        <SkilltronUI.util.Checkbox
                            data={session}
                            checked={isSelected}
                            disabled={!canEdit || isCompleted}
                            onCheckboxChange={this.setSessionId}
                            uniqueId={`session-${index+1}`}
                        />
                        <SkilltronUI.view.skilldetail.ClassroomBatchSession
                            key={updateKey}
                            index={index}
                            user={user}
                            moduleData={moduleData}
                            batch={batchData}
                            session={session}
                            canEdit={canEdit}
                            isDelivered={isDelivered}
                            isSessionOverlapped={isSessionOverlapped}
                            liveProviders={liveProviders}
                            isLastChildOfRecurring={isLastChildOfRecurring}
                            canStartSession={!hasAnyChanges}
                            onSessionUpdate={this.updateSession}
                            onInfoClick={this.updateActiveDocTab}
                            editSaveSessionState={this.editSaveSessionState}
                            conflictUserIds={conflictUserIds || new Set()}
                            onConflictClick={(userId) => this.setState({ selectedConflict: {
                                userId,
                                entityIndex,
                            }})}
                            onInvalidSessionChange={this.updateInvalidSessionsIds}
                            scheduledSessions={this.props.scheduledSessions}
                        />
                    </div>
                );
            });

            if (sessionElements.length > 1) {
                return [...acc, <div className="recurring-group" key={`recurring-group-${index}`}>{sessionElements}</div>];
            } else {
                return [...acc, ...sessionElements];
            }
        }, []);
        return (
            <div className="setting-container">
                <Scrollbars className="setting-container-scrollbar">
                    {sessionsToRender}
                </Scrollbars>
            </div>
        );
    },

    setSessionId(action, event, data) {
        let selectedIds = [...this.state.selectedSessionIds];
        let selectedSessionsData = [...this.state.selectedSessions];
        const selectedId = data.moduleSessionRecordId;
        const sessionIdIndex = selectedIds.indexOf(selectedId);
        const sessionIndex = selectedSessionsData?.findIndex(
            (session) => session.moduleSessionRecordId === selectedId
        );

        if (sessionIdIndex > -1 && sessionIndex > -1) {
            selectedIds.splice(sessionIdIndex, 1);
            selectedSessionsData.splice(sessionIndex, 1);
        } else {
            selectedIds.push(selectedId);
            selectedSessionsData.push(data);
        }

        this.setState({
            selectedSessions: selectedSessionsData,
            selectedSessionIds: [...new Set(selectedIds)],
        });
    },

    getWarningMessage(errorType) {
        if (errorType == this.errorTypes.OVERLAP_AND_SPAN) {
            return S.getLocaleText("skillDetailedView.listing.spanningandOverlapAlert");
        } else if (errorType == this.errorTypes.OVERLAP) {
            return S.getLocaleText("skillDetailedView.liveModuleItem.overlapSessionWarning");
        } else if (errorType == this.errorTypes.SPAN) {
            return S.getLocaleText("skillDetailedView.listing.sessionSpanAlert");
        }
    },

    openRecurringConfirmation: function () {
        const currentSession = this.getCurrentSessionById();
        if (currentSession.isSingleDatedSession()) {
            this.setState({
                showRecurringConfirmation: true,
            });
        } else {
            var me = this;
            this.setState({
                optionsClicked: false,
            }, function () {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.listing.sessionSpanAlert"),
                    okButtonClickHandler: function () {
                        me.hideRecurringConfirmation();
                    },
                });
            });
        }
    },

    hideRecurringConfirmation: function () {
        this.setState({
            showRecurringConfirmation: false,
            selectedSessionIds: [],
            selectedSessions: [],
        });
    },

    checkAndProceedRecurringEntries: function () {
        if(!this.state.showRecurringConfirmation) {
            return null;
        }

        var selectedBatch = this.state.batchData;
        const currentSession = this.getCurrentSessionById();
        var numberOfDaysLeft = moment(selectedBatch.batchEndDate).diff(currentSession.sessionEndDate,"days");
        var recurringStart = moment(currentSession.sessionEndDate)
            .add(1, "days")
            .format("MMM DD, yyyy");
        var recurringEnd = moment(currentSession.sessionEndDate)
            .add(numberOfDaysLeft, "days")
            .format("MMM DD, yyyy");
        var startTime = moment(currentSession.sessionStartDate).format("h:mm a");
        var endTime = moment(currentSession.sessionEndDate).format("h:mm a");
        var fromToText = S.getLocaleText("skillDetailedView.listing.barchFromToDate").format(recurringStart, recurringEnd);
        var timeText = S.getLocaleText("skillDetailedView.listing.fromToTime").format(startTime, endTime);
        var message = (
            <div className="message-text">
                <div className="context-label">
                    {S.getLocaleText("courseManagementView.batchDetails.sessionRecurringLabel")}
                </div>
                <div className="session-detail">
                    <p>
                        <b>
                            {S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.classDuration")}
                            :{" "}
                        </b>
                        {fromToText}
                    </p>
                    <p>
                        <b>
                            {S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionTimePlaceHolder")}
                            :{" "}
                        </b>
                        {timeText}
                    </p>
                    <p>
                        <b>
                            {S.getLocaleText("courseManagementView.batchDetails.additionalSessionLabel")}{" "}
                        </b>
                        {numberOfDaysLeft}
                    </p>
                </div>
                <div className="confirmation-label">
                    {S.getLocaleText("quizView.confirmationProceed")}
                </div>
            </div>
        );
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <SkilltronUI.util.CorporateUserConfirmationAlert
                    ctrCls="session-recurring-alert"
                    messageText={message}
                    yesButtonText={S.getLocaleText("common.yesButton")}
                    noButtonText={S.getLocaleText("common.noButton")}
                    onCancel={this.hideRecurringConfirmation}
                    onSubmit={this.makeRecurringEntries}
                />
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    makeRecurringEntries: function () {
        var selectedBatch = this.state.batchData;
        var sessions = selectedBatch.iltBatchSessions;
        const currentSession = this.getCurrentSessionById();
        var numberOfDaysLeft = moment(selectedBatch.batchEndDate).diff(currentSession.sessionEndDate,"days");
        const creator = {
            userId: this.props.user.userId,
            firstName: this.props.user.firstName,
            lastName: this.props.user.lastName,
            userName: this.props.user.userName,
            email: this.props.user.email,
            profilePic: this.props.user.profilePic,
        };
        Array.from({ length: numberOfDaysLeft }, (_, index) => {
            sessions.push(new Skilltron.model.skill.ClassRoomSession({
                sessionName: currentSession.sessionName,
                moduleId: this.props.moduleData.moduleId,
                batchId: selectedBatch.batchId,
                sessionStartDate: moment(currentSession.sessionStartDate).add(index + 1, "days"),
                sessionEndDate: moment(currentSession.sessionEndDate).add(index + 1, "days"),
                isNew: true,
                isRecurring: true,
                additionalNote: currentSession.additionalNote,
                parentSessionId: currentSession.moduleSessionRecordId,
                autoRecord: currentSession.autoRecord,
                liveProviderDetail: currentSession.liveProviderDetail,
                moduleSessionRecordId: index + 1,
                creator,
                presenters: currentSession.presenters,
            }));
        });
        this.setState({
            optionsClicked: false,
            selectedBatch: selectedBatch,
        }, this.hideRecurringConfirmation);
    },

    checkUnSavedChildSessionsAndProceedDelete() {
        const sessionRecordIds = this.state.selectedSessionIds;
        const sessions = this.state.batchData.iltBatchSessions;
        const isDeletingLastSession = this.isDeletingLastAvailableSession(sessionRecordIds);
        if (isDeletingLastSession) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.creation.lastAvailableSessionDeletionAlert"),
            });
            return;
        }
        var childSessions = sessions.filter(
            (session) =>
                sessionRecordIds?.includes(session.parentSessionId) &&
                session.isNew
        );

        if (childSessions.length > 0) {
            this.showDeletionConfirmation();
        } else {
            this.saveDeletionPreferenceAndProceed(false);
        }
    },

    isDeletingLastAvailableSession(selectedSessionIds = []) {
        let isDeletingLastSession = false;
        const iltSessions = this.props.batchMirror?.iltBatchSessions;
        if (
            this.state.batchData?.batchStatus ===
            Skilltron.model.skill.SkillModule.States.PUBLISHED
        ) {
            const savedSessionIds = iltSessions?.map((session) => session?.moduleSessionRecordId);
            const selectedSavedSessionIds = selectedSessionIds.filter((id) => savedSessionIds.includes(id));
            isDeletingLastSession = savedSessionIds?.length === selectedSavedSessionIds?.length;
        }
        return isDeletingLastSession;
    },

    showDeletionConfirmation: function () {
        this.setState({
            showParentDeletionConfirmation: true,
        });
    },

    hideDeletionConfirmation: function () {
        this.setState({
            showParentDeletionConfirmation: false,
        });
    },

    removeSession(sessionRecordIds, authToken) {
        var selectedBatch = this.state.batchData;
        var sessions = selectedBatch.iltBatchSessions;
        var removedSession = sessions.filter((session) =>
            sessionRecordIds.includes(session?.moduleSessionRecordId)
        );
        // Remove selected sessions
        removedSession.forEach((removeSession) =>
            sessions.findAndRemove(
                (session) =>
                    session?.moduleSessionRecordId ===
                    removeSession?.moduleSessionRecordId
            )
        );

        // Get saved and unsaved childs of selected sessions
        let [savedChildSessions, unsavedChildSessions] =
            this.getSavedAndUnsavedChildSessionsById(
                sessionRecordIds,
                sessions
            );

        // Remove the unsaved child sessions while the user try to delete parent session
        if (unsavedChildSessions?.length) {
            unsavedChildSessions.map((child) => {
                sessions.findAndRemove(
                    (session) =>
                        child.moduleSessionRecordId ===
                        session.moduleSessionRecordId
                );
            });
        }

        var isUpdateRequired = false;
        const groupedChildSessions = savedChildSessions.groupBy((session) => session?.parentSessionId);

        // Change isRecurring value if parent session selected to be deleted by user
        if (savedChildSessions.length) {
            isUpdateRequired = true;
            groupedChildSessions?.forEach((groupedSession) => {
                groupedSession?.values.forEach((session, index) => {
                    let childSession = sessions.find(
                        (s) => s?.moduleSessionRecordId === session?.moduleSessionRecordId);
                    if (index > 0) {
                        childSession.parentSessionId = groupedSession?.values[0]?.moduleSessionRecordId;
                    } else {
                        childSession.parentSessionId = null;
                        childSession.isRecurring = false;
                    }
                });
            });
        }

        selectedBatch.iltBatchSessionsCount = selectedBatch.iltBatchSessions.length;
        if (removedSession.length > 0) {
            let sessionIdsToDelete = [];
            removedSession?.forEach(
                (session) => !session.isNew && sessionIdsToDelete.push(session?.moduleSessionRecordId)
            );
            if (sessionIdsToDelete?.length) {
                // Make API call to delete sessions
                this.deleteBatchSessionsById(
                    sessionIdsToDelete,
                    selectedBatch,
                    isUpdateRequired,
                    authToken
                );
            }
            this.setState({
                batchData: selectedBatch,
                selectedSessionIds: [],
                selectedSessions: [],
            });
            this.props.onSessionUpdate(selectedBatch, true);
        }
    },

    updateSession: function (sessionToUpdate, isUpdate = false, revalidateConflict = false) {
        let { batchData, conflictSessions, selectedConflict } = this.state;
        let sessionIndex = batchData.iltBatchSessions.findIndex((session) => session.moduleSessionRecordId === sessionToUpdate.moduleSessionRecordId);
        if (sessionIndex > -1) {
            batchData.iltBatchSessions[sessionIndex] = sessionToUpdate;
            if (revalidateConflict || isUpdate) {
                conflictSessions.delete(sessionIndex);
                selectedConflict = null;
            }
        } else {
            batchData.iltBatchSessions.push(sessionToUpdate);
        }
        this.setState({
            batchData: batchData,
            ...(isUpdate ? { updateKey: new Date().valueOf() } : {}),
            ...(revalidateConflict || isUpdate ? { conflictSessions, selectedConflict } : {}),
        });
    },

    saveBatchSessions: function (msAuthToken, callback) {
        msAuthToken = msAuthToken || "";
        var selectedBatch = this.state.batchData;
        var sessions = selectedBatch.iltBatchSessions;
        const { showSessionPopup } = this.state;
        var sessionsToSave = [];
        var sessionStartedCount = 0;
        sessions.forEach((session) => {
            if (session.isValidSession()) {
                // check if session start date is passed the current date and increment the counter for msteams D
                if(session.isDelegatedMsSession() && moment(session.sessionStartDate).isBefore(moment())){
                    sessionStartedCount++;
                }
                session.iltBatchSessionMeta = JSON.stringify(session.getSessionMetaData());
                session.sessionStartDate = moment(session.sessionStartDate);
                session.sessionEndDate = moment(session.sessionEndDate);
                sessionsToSave.push(session);
            }
        });
        // if any msteamsD session is started then show warning
        if (sessionStartedCount > 0) {
           // Proceed with saving the batch sessions
           const onProceedCallback = () => { 
                Skilltron.app.AppHelper.hideUserAlert();
                this.continueSaveBatchSessions(msAuthToken, callback, selectedBatch, sessionsToSave);
           }
           this.renderSessionStartAlert(onProceedCallback, sessionStartedCount);
           return; // Exit the function early if any session is started
        }

        // if no session is started then save the batch sessions
        this.continueSaveBatchSessions(msAuthToken, callback, selectedBatch, sessionsToSave);
    },

    continueSaveBatchSessions: function (msAuthToken, callback, selectedBatch, sessionsToSave) {
        if (selectedBatch.isNew) {
            selectedBatch.batchId = 0;
            selectedBatch.setBatchAuthorId(this.props.user.userId);
        }
        if (selectedBatch.registrationClosingDate) {
            selectedBatch.registrationClosingDate = moment(selectedBatch.registrationClosingDate);
            selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
        }
        if (selectedBatch.batchStartDate !== "" && selectedBatch.batchEndDate !== "") {
            selectedBatch.batchStartDate = moment(selectedBatch.batchStartDate);
            selectedBatch.batchEndDate = moment(selectedBatch.batchEndDate);
        } else {
            selectedBatch.batchStartDate = "";
            selectedBatch.batchEndDate = "";
        }
        selectedBatch.iltBatchSessions = sessionsToSave;
        var recurringBatchSessions = selectedBatch?.iltBatchSessions.filter(
            (session) => session.parentSessionId > 0
        );
        var filteredRecurringSessions = recurringBatchSessions?.map(session => session.parentSessionId);
        recurringBatchSessions = selectedBatch?.iltBatchSessions?.filter(
            (value) => filteredRecurringSessions?.includes(value.parentSessionId || value.moduleSessionRecordId)
        );
        var errorType = this.isSessionsOverlapByDate(recurringBatchSessions);
        if (errorType > 0) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: this.getWarningMessage(errorType),
            });
        } else {
            var me = this;
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("skillDetailedView.creation.updatingSessionsMsg"),
            });
            const apiUrl = new URL(Skilltron.app.AppHelper.getServerUrl("api/module/createBatchSessions"));
            const queryParam = {
                timezoneOffsetInMins: new Date().getTimezoneOffset(),
            };
            apiUrl.search = new URLSearchParams(queryParam).toString();

            new Heuristix.AjaxCaller({
                serviceUrl: apiUrl.toString(),
                parameterString: JSON.stringify(selectedBatch),
                headers: [
                    {
                        name: "Graph-Access-Token",
                        value: msAuthToken,
                    },
                ],
                callback: (data) => {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var savedBatchSessions = JSON.parse(data);
                    if (selectedBatch.isNew) {
                        selectedBatch.setBatchId(savedBatchSessions[0].batchId, true);
                    }
                    selectedBatch.iltBatchSessions = savedBatchSessions.map(
                         (session)=> {
                            if (session.liveProviderDetail) {
                                session.liveProviderDetail.toAddGameinarLinkToSession = false;
                            }
                            return new Skilltron.model.skill.ClassRoomSession(session);
                        }
                    );
                    selectedBatch.iltBatchSessionsCount = selectedBatch.iltBatchSessions.length;
                    me.setState({
                        batchData: selectedBatch,
                        selectedSessionIds: [],
                        selectedSessions: [],
                        conflictSessions: new Map(),
                        selectedConflict: null,
                    }, () => {
                        me.props.onSessionUpdate(selectedBatch, true);
                        me.removeUnSavedSessions();
                        me.props.onSave(null, true);
                        typeof callback === "function" && callback();
                    });
                },
            }).submitRequest({
                errorHandler: (errorCode, errorText, errorMessage) => {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    if (errorCode === NetworkResponseCode.CONFLICT){
                        const response = JSON.parse(errorMessage);
                        const conflicts = response.reduce((acc, s) => {
                            const conflict = acc.get(s.EntityIndex) || new Set();
                            conflict.add(s.UserId);
                            acc.set(s.EntityIndex, conflict);
                            return acc;
                        }, new Map());

                        const firstConflict = response.length > 0 ? response[0] : null;

                        if (selectedBatch.isNew) {
                            selectedBatch.setBatchId(firstConflict.BatchId, true);
                            selectedBatch.iltBatchSessions?.forEach(session => session.batchId = firstConflict.BatchId);
                        }
                        this.setState({
                            conflictSessions: conflicts,
                            batchData: selectedBatch,
                            selectedConflict: {
                                userId: firstConflict.UserId,
                                entityIndex: firstConflict.EntityIndex,
                            },
                            ...(showSessionPopup ? {} : { showSessionPopup: conflicts.size > 0, viewState: 2 }),
                        }, () => {
                            if(selectedBatch.isNew) {
                                this.props.onSessionUpdate(selectedBatch, true);
                            }
                        });
                    }
                },
            });
        }
    },

    getInvalidSessions: function (batch) {
        var invalidSessions = [];
        batch.iltBatchSessions.forEach(function (session) {
            if (session.isValidSession()) {
                if (moment(batch.batchStartDate).isAfter(session.sessionStartDate) ||
                    moment(batch.batchEndDate).isBefore(session.sessionEndDate)) {
                    invalidSessions.push(session);
                }
            }
        }, this);
        return invalidSessions;
    },

    isSessionOverlap: function (currentSession, otherSession, toFindOverlapByDate = false) {
        var startDateA = currentSession.startDate;
        var endDateA = currentSession.endDate;
        var startDateB = otherSession.sessionStartDate;
        var endDateB = otherSession.sessionEndDate;
        if (toFindOverlapByDate) {
            return (
                moment(startDateA).format("L") == moment(endDateB).format("L") ||
                moment(startDateA).format("L") == moment(startDateB).format("L")
            );
        }
        return (
            moment(startDateA).isBefore(moment(endDateB)) &&
            moment(startDateB).isBefore(moment(endDateA))
        );
    },

    sessionRangeOverlaps: function (sessions, currentSessionDetails, toFindOverlapByDate = false) {
        let sessionsLength = sessions.length;
        var parentId = currentSessionDetails.parentId;
        var sessionId = currentSessionDetails.sessionId;
        for (
            let sessionIterator = 0;
            sessionIterator < sessionsLength;
            sessionIterator++
        ) {
            if (toFindOverlapByDate) {
                var isSameBatch = sessions[sessionIterator].parentSessionId === parentId;
                var isParent = sessions[sessionIterator].moduleSessionRecordId === parentId;
                var isAnotherBatch = sessions[sessionIterator].parentSessionId === 0 && parentId === 0;
                var isSameSession = sessions[sessionIterator].moduleSessionRecordId === sessionId;
                if (
                    this.isSessionOverlap(currentSessionDetails, sessions[sessionIterator], true) &&
                    (isSameBatch ||
                        isParent ||
                        currentSessionDetails.sessionId === sessions[sessionIterator].parentSessionId) &&
                    !isSameSession &&
                    !isAnotherBatch
                ) {
                    return sessions[sessionIterator];
                }
            }
            if (
                sessions[sessionIterator].isValidSession() &&
                this.isSessionOverlap(currentSessionDetails, sessions[sessionIterator]) &&
                sessions[sessionIterator].moduleSessionRecordId !== currentSessionDetails.sessionId
            ) {
                return sessions[sessionIterator];
            }
        }
        return null;
    },

    isSessionsOverlapByDate: function (batch) {
        var errorType = 0, sessionsCount = 0;
        batch?.forEach((session) => {
            if (!session.isSingleDatedSession()) {
                sessionsCount++;
            }
        });
        var result = this.getAvailableOverlappedSessions(batch, true);
        if (result.length > 0) {
            errorType = this.errorTypes.OVERLAP;
        }
        if (sessionsCount !== 0) {
            errorType = this.errorTypes.SPAN;
        }
        if (result.length > 0 && sessionsCount !== 0) {
            errorType = this.errorTypes.OVERLAP_AND_SPAN;
        }
        return errorType;
    },

    getAvailableOverlappedSessions: function (batch, toFindOverlapByDate = false) {
        let overlappedSessions = new Set([]);
        let sessions = toFindOverlapByDate
            ? batch
            : this.getValidSessions(batch?.iltBatchSessions);
        let sessionsLength = sessions.length;

        /*Overlap happens when it has more than one session*/
        if (sessionsLength > 1) {
            for (let sessionIterator = 0; sessionIterator < sessionsLength; sessionIterator++) {
                var overlappedSession;
                let currentSessionDetails = {
                    startDate: sessions[sessionIterator].sessionStartDate,
                    endDate: sessions[sessionIterator].sessionEndDate,
                    sessionId: sessions[sessionIterator].moduleSessionRecordId,
                    parentId: sessions[sessionIterator].parentSessionId,
                };
                if (toFindOverlapByDate) {
                    overlappedSession = this.sessionRangeOverlaps(sessions, currentSessionDetails, true);
                } else {
                    overlappedSession = this.sessionRangeOverlaps(sessions, currentSessionDetails);
                }
                if (overlappedSession) {
                    overlappedSessions.add(overlappedSession);
                    overlappedSessions.add(sessions[sessionIterator]);
                }
            }
        }
        return [...overlappedSessions];
    },

    isValidSessionTime: function (session) {
        return session.sessionStartDate !== "" && session.sessionEndDate !== "";
    },

    getValidSessions: function (sessions) {
        let validSessions = [];
        sessions?.forEach((session) => {
            if (this.isValidSessionTime(session)) {
                validSessions.push(session);
            }
        });
        return validSessions;
    },

    isNonClonableSessionAvailable: function () {
        var batchData = this.state.batchData;
        var msTeamsOrZoomSessionsCount = 0;
        batchData.iltBatchSessions.forEach(function (session) {
            if (
                session.liveProviderDetail &&
                (session.isZoomSession() ||
                    session.isMsTeamsSession() ||
                    session.isDelegatedMsSession() ||
                    session.isGMeetSession())
            ) {
                msTeamsOrZoomSessionsCount += 1;
            }
        }, this);
        return msTeamsOrZoomSessionsCount > 0;
    },

    canMakeRecurring: function () {
        const hasAnyChanges = this.hasAnyChanges();
        var isCurrentUserAuthor = this.props.batchData.batchAuthorId === this.props.user.userId;
        if (hasAnyChanges || !isCurrentUserAuthor) {
            return false;
        }
        var canDoRecurring = false;
        if (this.state.selectedSessionIds?.length) {
            const batchData = this.state.batchData;
            const currentSession = this.getCurrentSessionById();

            if ( currentSession &&
                !currentSession.isNew &&
                currentSession.isValidSession()
            ) {
                var willCreatePastDatedSession = moment(currentSession.sessionEndDate).add(1, "days").diff(moment(), "days") < 1;
                var hasDatesLeftToCreateSession = moment(batchData.batchEndDate).diff(currentSession.sessionEndDate, "days") >= 1;
                canDoRecurring =
                    hasDatesLeftToCreateSession &&
                    !hasAnyChanges &&
                    !willCreatePastDatedSession &&
                    !this.isRecurringOrDuplicatedSession() &&
                    currentSession.isDelegatedMsSession();
            }
        }
        return canDoRecurring;
    },

    isRecurringOrDuplicatedSession: function () {
        const selectedBatch = this.state.batchData;
        const currentSession = this.getCurrentSessionById();
        const childSessions = selectedBatch.iltBatchSessions.filter(
            (session) => session.parentSessionId === currentSession.moduleSessionRecordId && session.isRecurring
        );
        return currentSession.isRecurring || childSessions.length > 0;
    },

    showInvalidSessionPopup: function () {
        const selectedBatch = this.state.batchData;
        Skilltron.app.AppHelper.fire("dialogbox:show", {
            title: <div className="dialog-title">
                <AppIcon iconCls="fail-v2" isNewIcon={true} ctrCls="warning-icon"/>
                {S.getLocaleText("common.warning")}
            </div>,
            children: <p>{S.getLocaleText("skillDetailedView.creation.invalidBatchSessionMsg")
                .format(moment(selectedBatch.batchStartDate).format("Do, MMM YYYY, h:mm a"),
                    moment(selectedBatch.batchEndDate).format("Do, MMM YYYY, h:mm a"))}</p>,
            canShowCloseButton: true,
            closeButtonLabel: S.getLocaleText("common.closeButton"),
            onCloseButtonClick: ()=> Skilltron.app.AppHelper.fire("dialogbox:hide"),
            okButtonLabel: S.getLocaleText("skillDetailedView.creation.updateSession"),
            onOkButtonClick: ()=> {
                Skilltron.app.AppHelper.fire("dialogbox:hide");
                this.showSessionsPopup();
            },
        });
    },

    getDefaultSession: function (withBatchDetails = false) {
        const { user, moduleData, batchData } = this.props;
        const { SessionInstructorType } = Skilltron.model.skill.ClassRoomSession;
        const creator = {
            userId: user.userId,
            firstName: user.firstName,
            lastName: user.lastName,
            userName: user.userName,
            email: user.email,
            profilePic: user.profilePic,
        };
        const session = {
            moduleId: moduleData.moduleId,
            batchId: batchData.batchId,
            isNew: true,
            creator,
            presenters: [{...creator, type: SessionInstructorType.PRIMARY}],
        };
        if(withBatchDetails) {
            session.sessionName = `Session - ${batchData.batchName}`;
            session.sessionStartDate = batchData.batchStartDate;
            session.sessionEndDate = batchData.batchEndDate;
        }
        return new Skilltron.model.skill.ClassRoomSession(session);
    },

    showSessionsPopup: function () {
        const { batchData } = this.state;
        const sessions = batchData.iltBatchSessions;

        if (sessions.length === 0) {
            sessions.push(this.getDefaultSession());
        }
        this.setState({
            viewState: 2,
            batchData: batchData,
            showSessionPopup: true,
        });
    },

    hideSessionsPopup: function () {
        let newBatch = this.state.batchData;
        newBatch.iltBatchSessions = this.props.batchMirror.iltBatchSessions.map(
            (session, index) => {
                let newSession = new Skilltron.model.skill.ClassRoomSession(session);
                if (newBatch?.iltBatchSessions[index]?.liveProviderDetail === null) {
                    newSession.liveProviderDetail = null;
                }
                return newSession;
            }
        );
        this.setState({
            viewState: 1,
            showSessionPopup: false,
            batchData: newBatch,
            selectedSessionIds: [],
            selectedSessions: [],
            activeDocTab: null,
            conflictSessions: new Map(),
            selectedConflict: null,
        }, () => {
            this.removeUnSavedSessions();
            this.props.onBack();
        });
    },

    removeUnSavedSessions: function () {
        const { clonedSessionId } = this.state;
        const instructorIds = new Set();
        const newInstructors = [];
        const { batchData } = this.state;
        const sessions = batchData.iltBatchSessions;
        batchData.iltBatchSessions = sessions.filter((s) => !s.isNew && s.moduleSessionRecordId !== clonedSessionId);
        batchData.iltBatchSessionsCount = batchData.iltBatchSessions.length;
        batchData.batchInstructors?.forEach((instructor) => {
            instructorIds.add(instructor.userId);
        });
        batchData.iltBatchSessions.forEach((session) => {
            session.presenters?.forEach((presenter) => {
                if (!instructorIds.has(presenter.userId)) {
                    instructorIds.add(presenter.userId);
                    const instructor = {
                        userId: presenter.userId,
                        userFirstName: presenter.firstName,
                        userLastName: presenter.lastName,
                        userName: presenter.userName,
                        userEmail: presenter.email,
                        profilePic: presenter.profilePic,
                        batchId: batchData.batchId,
                    };
                    newInstructors.push(new Skilltron.model.skill.ClassRoomParticipant(instructor));
                }
            });
        });
        this.setState({
            batchData: batchData,
            clonedSessionId: 0,
        }, () => {
            this.props.onInstructorUpdate(newInstructors);
        });
    },

    cloneBatchSessions: function (toOtherBatch) {
        var me = this;
        const { moduleData } = this.props;
        const { selectedBatches, batchData, selectedSessionIds } = this.state;
        var toBatchId = selectedBatches.length > 0
                ? selectedBatches[0].batchId
                : batchData.batchId;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("courseManagementView.batchDetails.cloningSession"),
        });
        var batchSessionIds = batchData.iltBatchSessions.map(
            ({ moduleSessionRecordId }) => moduleSessionRecordId
        );
        var cloneBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/module/{0}/batch/{1}/session/{2}/clone/{3}".format(
                    moduleData.moduleId,
                    batchData.batchId,
                    selectedSessionIds?.[0],
                    toBatchId
                )
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                var sessions = JSON.parse(response);
                var batchData = me.state.batchData;
                var clonedSessionId = 0;
                if (!toOtherBatch) {
                    clonedSessionId = sessions.find(({ moduleSessionRecordId }) => !batchSessionIds.includes(moduleSessionRecordId))?.moduleSessionRecordId || 0;
                    const clonedSessions = sessions?.filter((s) => !batchSessionIds.includes(s.moduleSessionRecordId))?.map((s) => {
                        s.isNew = s.moduleSessionRecordId === 0;
                        return new Skilltron.model.skill.ClassRoomSession(s);
                    });
                    if(clonedSessions?.length) {
                        batchData.iltBatchSessions = batchData.iltBatchSessions?.concat(clonedSessions);
                    }
                    batchData.iltBatchSessionsCount = batchData.iltBatchSessions.length;
                }
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    selectedBatches: [],
                    moduleBatches: [],
                    batchData: batchData,
                    selectedSessionIds: [],
                    selectedSessions: [],
                    optionsClicked: false,
                    clonedSessionId: clonedSessionId,
                });
            },
        });
        cloneBatchesOperation.submitRequest();
    },

    cloneSelectedSessionWithOtherBatches: function () {
        this.setState({
            viewState: 3,
        });
    },

    deleteSelectedSession: function () {
        this.hideDeletionConfirmation();
        if (this.isExternalAuthenticationRequired(this.props.batchData)) {
            this.setState({
                currentAction: this.sessionActions.DELETE,
            }, function () {
                this.authenticateProvider(this.props.batchData);
            });
        } else {
            const session = this.state.selectedSessionIds;
            this.setState({
                optionsClicked: false,
            }, () => {
                this.removeSession(session);
            });
        }
    },

    expandOptions: function (e) {
        e.stopPropagation();
        this.setState({
            optionsClicked: !this.state.optionsClicked,
        });
    },

    collapseOptions: function (e) {
        e.stopPropagation();
        this.setState({
            optionsClicked: false,
        });
    },

    reportDataFetch: function (batches, isEmpty) {
        var me = this;
        if (batches.length > 0) {
            batches = batches.map(function (batch) {
                batch.isAttendanceMarked = batch.batchParticipantCountDetail.isAttendanceMarked;
                return new Skilltron.model.skill.ModuleBatch(batch);
            });
        }
        me.setState({
            moduleBatches: batches,
        });
    },

    addRecordInSelection: function (selectedBatches) {
        selectedBatches = selectedBatches.map(function (batch) {
            return batch.data;
        });
        this.setState({
            selectedBatches: selectedBatches,
        });
    },

    getFilteredBatches: function () {
        var batches = this.state.moduleBatches;
        batches = batches.map(function (batch) {
            var batchObject = Object.assign({}, batch);
            // For sorting Purpose
            batchObject.batchStartDate = batchObject.batchStartDate.toString();
            batchObject.batchEndDate = batchObject.batchEndDate.toString();
            return batchObject;
        });
        return batches;
    },

    getBatchStatusText: function (batch) {
        var batchStatusText = "";
        if (batch.isAttendanceMarked) {
            batchStatusText = S.getLocaleText("courseManagementView.batchDetails.attendenceMarkedLabel");
        } else {
            switch (batch.batchStatus) {
                case Skilltron.model.skill.SkillModule.States.DRAFT:
                    batchStatusText = S.getLocaleText("courseManagementView.batchDetails.draftLabel");
                    break;
                case Skilltron.model.skill.SkillModule.States.PUBLISHED:
                    batchStatusText = S.getLocaleText("courseManagementView.batchDetails.publishedLabel");
                    break;
                case Skilltron.model.skill.SkillModule.States.COMPLETED:
                    batchStatusText = S.getLocaleText("courseManagementView.batchDetails.completedLabel");
                    break;
                case Skilltron.model.skill.SkillModule.States.CANCELLED:
                    batchStatusText = S.getLocaleText("courseManagementView.batchDetails.cancelledLabel");
                    break;
            }
        }
        return batchStatusText;
    },

    getBatchesListColumns: function () {
        var me = this;
        var nominationBatch = me.state.moduleBatches.find(function (batch) {
            return batch.isBatchIsNominationBatch();
        });
        var columns = [
            {
                key: "batchName",
                name: S.getLocaleText("courseManagementView.batchCreation.batchNameField"),
                cls: "break-long-text string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
            },
            {
                key: "batchStatus",
                name: S.getLocaleText("courseManagementView.batchDetails.batchStatus"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: (data) => me.getBatchStatusText(data),
            },
            {
                key: "batchAuthorName",
                name: S.getLocaleText("courseManagementView.batchDetails.batchAuthor"),
                cls: "break-long-text half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
            },
            {
                key: "batchStartDate",
                name: S.getLocaleText("courseManagementView.batchDetails.batchStardDate"),
                cls: "break-long-text",
                sortable: true,
                type: Skilltron.model.ColumnType.DATE,
                renderer: function (data) {
                    var batchDatesString = "-";

                    if (data.batchStartDate !== "" && data.batchEndDate !== "") {
                        var startDate = moment(data.batchStartDate);
                        var endDate = moment(data.batchEndDate);
                        var numberOfDays = endDate.diff(startDate, "days") + 1;
                        var daysText =
                            numberOfDays === 1
                                ? S.getLocaleText("common.dayText")
                                : S.getLocaleText("common.daysText");
                        batchDatesString = "{0} to {1} ({2} {3})".format(
                            startDate.format("DD MMM, Y hh:mm a"),
                            endDate.format("DD MMM, Y hh:mm a"),
                            numberOfDays,
                            daysText
                        );
                    }
                    return batchDatesString;
                },
            },
            {
                key: "confirmed",
                name: nominationBatch
                    ? S.getLocaleText("courseManagementView.batchDetails.confirmornominatedLabel")
                    : S.getLocaleText("courseManagementView.batchDetails.confirmedLabel"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    if (data.isNominationBatch) {
                        return data.batchNominationCounts &&
                            data.batchNominationCounts.confirmed > 0
                            ? "{0}".format(data.batchNominationCounts.confirmed)
                            : "-";
                    } else {
                        data = new Skilltron.model.skill.ModuleBatch(data);
                        return data.batchParticipantCountDetail &&
                            data.batchParticipantCountDetail.confirmed > 0
                            ? data.batchParticipantCountDetail.confirmed
                            : "-";
                    }
                },
            },
            {
                key: "waitListed",
                name: S.getLocaleText("courseManagementView.batchDetails.waitlistedLabel"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    var waitListedParticipants = "-";
                    if (!data.isNominationBatch) {
                        data = new Skilltron.model.skill.ModuleBatch(data);
                        waitListedParticipants =
                            data.batchParticipantCountDetail &&
                            data.batchParticipantCountDetail.waitListed > 0
                                ? data.batchParticipantCountDetail.waitListed
                                : "-";
                    }
                    return waitListedParticipants;
                },
            },
        ];

        var iltFeatureCheck = this.props.user.getPlatformModuleConfiguration();
        if (iltFeatureCheck.toEnableSessionsForBatches()) {
            columns.splice(5, 0, {
                key: "sessionsCount",
                name: S.getLocaleText("courseManagementView.batchDetails.batchSessionsCountLabel"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var sessionCount = "-";
                    if (data.iltBatchSessions.length > 0) {
                        sessionCount = "{0} Sessions".format(data.iltBatchSessions.length);
                    }
                    return sessionCount;
                },
            });
        }

        columns = columns.concat([
            {
                key: "ignored",
                name: S.getLocaleText("courseManagementView.batchDetails.ignoredLabel"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.batchNominationCounts &&
                        data.batchNominationCounts.ignored > 0
                        ? data.batchNominationCounts.ignored
                        : "-";
                },
            },
            {
                key: "declined",
                name: S.getLocaleText("courseManagementView.batchDetails.declinedLabel"),
                cls: "break-long-text  half-string-column one-third-string-column",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return data.batchNominationCounts &&
                        data.batchNominationCounts.declined > 0
                        ? data.batchNominationCounts.declined
                        : "-";
                },
            },
        ]);
        return columns;
    },

    hideCloningPopup: function () {
        this.setState({
            viewState: 2,
        });
    },

    cloneToOtherBatches: function () {
        const { selectedSessions = [], selectedBatches = [] } = this.state;

        const result = checkSessionWithinBatchSchedule(
            selectedSessions?.[0],
            selectedBatches
        );

        if (result?.isSessionWithinSchedule) {
            this.cloneSessionToOtherBatches();
        } else {
            const alertMessage = S.getLocaleText("courseManagementView.batchDetails.sessionNotWithinBatchSchedule").format(result?.batchName);

            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay
                        ctrCls={"full-app-overlay"}
                    >
                        <SkilltronUI.util.CorporateUserConfirmationAlert
                            messageText={alertMessage}
                            yesButtonText={S.getLocaleText("skillDetailedView.listing.cloneText")}
                            noButtonText={S.getLocaleText("common.closeButton")}
                            onSubmit={() => {
                                Skilltron.app.AppHelper.hideUserAlert();
                                this.cloneSessionToOtherBatches();
                            }}
                            onCancel={() => {
                                Skilltron.app.AppHelper.hideUserAlert();
                            }}
                        />
                    </SkilltronUI.util.LocalizedOverlay>
                ),
            });
        }
    },

    cloneSessionToOtherBatches: function () {
        this.setState({
            optionsClicked: false,
            viewState: 2,
            searchText: "",
        }, function () {
            this.cloneBatchSessions(true);
        });
    },

    closeSessionPopup: function () {
        this.setState({
            selectedBatches: [],
            selectedSessionIds: [],
            selectedSessions: [],
            optionsClicked: false,
            viewState: 2,
            searchText: "",
        });
    },

    disableActions: function () {
        return this.state.selectedSessions?.some(
            ({ sessionName, sessionStartDate, sessionEndDate }) =>
                !sessionName || !sessionStartDate || !sessionEndDate
        );
    },

    renderExpandedOptions: function() {
        const { batchData, selectedSessionIds } = this.state;
        const { iltBatchSessions } = batchData;
        const selectedIds = [...selectedSessionIds];

        const selectedSessions = iltBatchSessions.filter(session =>
            selectedIds.includes(session.moduleSessionRecordId)
        );

        const isNew = selectedSessions.some(session => session.isNew);
        const isSessionNotSelected = selectedIds.length === 0 && iltBatchSessions.length > 0;
        const isNonClonableSessionAvailable = this.isNonClonableSessionAvailable();
        const hasAnyChanges = this.hasAnyChanges();
        const disableCloneActions = isSessionNotSelected || this.disableActions() || isNew || selectedIds.length > 1 || hasAnyChanges;
        const cloneItemClassName = `option-item list-group-item ${disableCloneActions ? "read-only" : ""}`;

        return (
            <div className="options-container">
                {[
                    <li
                        key="1"
                        className={`option-item list-group-item ${isSessionNotSelected ? "read-only" : ""}`}
                        onClick={this.checkUnSavedChildSessionsAndProceedDelete}
                    >
                        {S.getLocaleText(`skillDetailedView.creation.${selectedIds.length > 1 ? "deleteSessions" : "deleteSession"}`)}
                    </li>,

                    !isNonClonableSessionAvailable && (
                        <li
                            key="2"
                            className={cloneItemClassName}
                            onClick={() => this.cloneBatchSessions(false)}
                        >
                            {S.getLocaleText("skillDetailedView.creation.cloneSession")}
                        </li>
                    ),

                    !isNonClonableSessionAvailable && (
                        <li
                            key="3"
                            className={cloneItemClassName}
                            onClick={this.cloneSelectedSessionWithOtherBatches}
                        >
                            {S.getLocaleText("skillDetailedView.creation.cloneSessionToAnotherBatch")}
                        </li>
                    ),

                    this.canMakeRecurring() && (
                        <SkilltronUI.util.Tooltip
                            key="4"
                            message={S.getLocaleText("skillDetailedView.creation.recurringInfoToolTip")}
                            position="left"
                            ctrCls="btn-tool-tip invalid-session-tooltip"
                        >
                            <li className={cloneItemClassName} onClick={this.openRecurringConfirmation}>
                                {S.getLocaleText("skillDetailedView.creation.makeRecurring")}
                            </li>
                        </SkilltronUI.util.Tooltip>
                    ),
                ]}
            </div>
        );
    },

    deleteBatchSessionsById(sessionIdsToDelete, selectedBatch, isUpdateRequired, authToken) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.updatingSessionsMsg"),
        });
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/removeBatchSession"),
            callType: Heuristix.AjaxCaller.MethodTypes.DELETE,
            parameterString: JSON.stringify(sessionIdsToDelete),
            headers: [
                {
                    name: "Graph-Access-Token",
                    value: authToken,
                },
                {
                    name: "Content-type",
                    value: "application/json",
                },
            ],
            callback: (data) => {
                if (isUpdateRequired) {
                    if (selectedBatch?.isExternalAuthenticationNeeded()) {
                        this.authenticateProvider(selectedBatch);
                    } else {
                        this.saveBatchSessions();
                    }
                } else {
                    Skilltron.app.AppHelper.hideLoadingMask();
                }
            },
        }).submitRequest();
    },

    getCurrentSessionById() {
        const sessions = this.state.batchData?.iltBatchSessions;
        const currentSession = sessions?.find((session) =>
            this.state.selectedSessionIds?.includes(session.moduleSessionRecordId)
        );
        return currentSession;
    },

    getSavedAndUnsavedChildSessionsById(sessionRecordIds, sessions) {
        let savedChildSessions = [];
        let unsavedChildSessions = [];
        sessions?.forEach((session) => {
            if (sessionRecordIds.includes(session?.parentSessionId)) {
                session?.isNew
                    ? unsavedChildSessions.push(session)
                    : savedChildSessions.push(session);
            }
        });
        return [savedChildSessions, unsavedChildSessions];
    },

    updateActiveDocTab(tabKey){
        this.setState({ activeDocTab: tabKey });
    },

    renderSessionDoc(){
        const { activeDocTab } = this.state;
        const { liveProviders } = this.props;
        return <AppDrawerTrigger
            title={S.getLocaleText("skillDetailedView.sessionView.guideline")}
            triggerIconCls={"icon-note"}
            drawerWidth={'50vw'}
            open={activeDocTab !== null}
            onClose={() => this.updateActiveDocTab(null)}
        >
            <SessionProviderDoc
                activeTab={activeDocTab}
                liveProviders={liveProviders}
            />
        </AppDrawerTrigger>
    },

    downloadConflictReport(selectedConflict) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.downloading")
        });

        const { batchData } = this.state;
        const session = batchData.iltBatchSessions[selectedConflict.entityIndex];

        const payload = {
            UserIds : [selectedConflict.userId],
            StartTime : session.sessionStartDate,
            EndTime : session.sessionEndDate,
            EntityId : session.isNew ? 0 : session.moduleSessionRecordId,
            EntityType : "Session",
        }

        const apiUrl = new URL(Skilltron.app.AppHelper.getClassroomMicroServiceApiUrl("api/calendar/generate-conflict-report"));
        const queryParam = {
            timeZoneOffset: new Date().getTimezoneOffset()
        }
        apiUrl.search = new URLSearchParams(queryParam).toString();
        new Heuristix.AjaxCaller({
            serviceUrl: apiUrl.toString(),
            parameterString: JSON.stringify(payload),
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: (response) => {
                Skilltron.app.AppHelper.hideLoadingMask();
                const reportUrl = JSON.parse(response);
                Skilltron.app.SimpleFileHelper.downloadUrlAsFile(reportUrl, true);
            }
        }).submitRequest();
    },

    renderConflictAlert() {
        const { conflictSessions, selectedConflict } = this.state;
        if(conflictSessions == null || conflictSessions?.size === 0 || !selectedConflict) {
            return null;
        }
        return <Toast
            toastId={selectedConflict.userId}
            type={Toast.Type.NEUTRAL}
            showTitle={false}
            autoDismiss={false}
            position={Toast.Position.BOTTOM_LEFT}
            children={<div className="conflict-toast-container">
                <span>{S.getLocaleText("skillDetailedView.sessionView.conflictAlertMsg")}</span>
                <div className="button-ctr">
                    <AppButton
                        uniqueId="conflict-dismiss-button"
                        buttonCls="plain-button"
                        buttonLabel={S.getLocaleText("common.dismissButton")}
                        clickHandler={() => {
                            this.setState({ selectedConflict: null });
                        }}
                    />
                    <AppButton
                        uniqueId="conflict-download-button"
                        buttonCls="download-button"
                        buttonIconCls="icon-download"
                        buttonLabel={S.getLocaleText("widgets.userSelectionWidget.downloadReportLabel")}
                        clickHandler={() => this.downloadConflictReport(selectedConflict)}
                    />
                </div>
            </div>}
        />
    },

    renderNeedInstructorAlert() {
        Skilltron.app.AppHelper.fire("dialogbox:show", {
            title: <div className="dialog-title">
                <AppIcon iconCls="fail-v2" isNewIcon={true} ctrCls="warning-icon"/>
                {S.getLocaleText("common.warning")}
            </div>,
            children: <p>{S.getLocaleText("skillDetailedView.creation.needInstructorAlert")}</p>,
            canShowCloseButton: true,
            closeButtonLabel: S.getLocaleText("common.closeButton"),
            onCloseButtonClick: ()=> Skilltron.app.AppHelper.fire("dialogbox:hide"),
            okButtonLabel: S.getLocaleText("skillDetailedView.creation.updateSession"),
            onOkButtonClick: ()=> {
                Skilltron.app.AppHelper.fire("dialogbox:hide");
                this.showSessionsPopup();
            },
        });
    },

    renderSessionStartAlert: function (onProceedCallback, startedSessionCount) {
        let secondaryText = S.getLocaleText("skillDetailedView.delegatedTeams.sessionPassedSecondaryText");
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"authentication-pop-up"}>
                    <GenericConfirmationModal
                    actionType={ActionTypeEnum.WARNING}
                    headerText = {S.getLocaleText("skillDetailedView.delegatedTeams.sessionPassedAlertHeader")}
                    description = {S.getLocaleText("skillDetailedView.delegatedTeams.sessionPassedAlertBody").format(startedSessionCount)}
                    primaryBtnText= {S.getLocaleText("common.yesProceedLabel")}
                    primaryAction={onProceedCallback}
                    secondaryBtnText = {S.getLocaleText("common.cancelButton")}
                    secondaryAction = {()=>{Skilltron.app.AppHelper.hideUserAlert()}}
                    >{this.renderAdditionalTexts(this.getSessionPassedAlertTexts(), secondaryText)}
                    </GenericConfirmationModal>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

     renderAdditionalTexts: function (additionalTexts, secondaryText) {
        if (additionalTexts?.length == 0) return null;
         return (
            <div className="permissions-list">
                <ul className="permissions-list-values">
                    {additionalTexts?.map((perm, idx) => (
                <li key={idx}>{perm}</li>))}
                </ul>
                {secondaryText && <div className="secondary-text">{secondaryText}</div>}
            </div>
         )
    },

    getSessionPassedAlertTexts: function () {
        return [
            S.getLocaleText("skillDetailedView.delegatedTeams.sessionPassedTexts.text1"),
            S.getLocaleText("skillDetailedView.delegatedTeams.sessionPassedTexts.text2"),
            S.getLocaleText("skillDetailedView.delegatedTeams.sessionPassedTexts.text3")
        ];
    },

    createDefaultSession: function (callback = Utils.emptyFn) {
        const { batchData } = this.state;
        const session = this.getDefaultSession(true);
        batchData.iltBatchSessions.push(session);
        this.setState({ batchData }, () => {
            this.saveBatchSessions(null, callback);
        });
    },

    updateInvalidSessionsIds(addSessionId, removeSessionId) {
        const { invalidSessionsIds } = this.state;
        if (addSessionId) {
            invalidSessionsIds.add(addSessionId);
        } else if (removeSessionId) {
            invalidSessionsIds.delete(removeSessionId);
        }
        this.setState({ invalidSessionsIds });
    },

    sessionActions: {
        ADD: 1,
        DELETE: 1,
    },

    errorTypes: {
        OVERLAP: 1,
        SPAN: 2,
        OVERLAP_AND_SPAN: 3,
    },
    //ILT Access control
    hasAddSessionAccess: function () {
        return this.props.canEdit || this.props.user.canDeliverClassroomModules();
    },
});

SkilltronUI.view.skilldetail.ClassroomBatchSessions = ClassroomBatchSessions;
