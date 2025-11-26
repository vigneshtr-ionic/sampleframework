import React, { Component } from "react";
import Toast from "../../../../components/Toast";
import { BrowserStorageItems, getJoinQueryString, isMoocPartnerAvailable } from "../../../../AppHelper";

const SYNC_STATUS = Object.freeze({
    NOT_STARTED: 1,
    IN_PROGRESS: 2,
    FAILED: 4,
    SUCCEED: 3
});
const { FETCHED_AND_AVAILABLE, FETCHED_BUT_EMPTY, FETCHING } = SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates;
const { NOT_STARTED, IN_PROGRESS, FAILED, SUCCEED } = SYNC_STATUS;

class ClassroomAttendanceListModal extends Component {
    constructor(props) {
        super(props);
        this.state = {
            moduleBatchList: [],
            isTruncated: false,
            loadingState: FETCHING,
            fetchingNewData: true,
            offset: 0,
            syncingSessionIds: [],
            syncedSessionIds: [],
            syncAllSessionStatus: NOT_STARTED,
            isSyncAllClicked: false,
            isMsTeamDAvailableForSync: false,
            showRequestInProgressToast: false,
            isMSDMoocPartnerAvailable: false,
            totalUnSyncedSessionCount: 0
        }
        this.syncStatusTimeInterval = null;
    }

    componentWillUnmount = () => {
        this.clearSyncStausTimeInterval();
    }

    componentWillReceiveProps = (nextProps) => {
        const { appView: nextPropAppView } = nextProps;
        if (nextPropAppView !== this.props.appView && nextPropAppView !== Skilltron.app.AppHelper.AppViews.MODULE) {
            this.setState({
                loadingState: FETCHING,
                moduleBatchList: [],
                offset: 0,
                isTruncated: false
            }, () => {
                this.getClassroomModuleBatches();
                this.checkSyncProcessStatus();
            })
        } else {
            this.clearSyncStausTimeInterval();
        }
    }

    componentDidMount = () => {
        this.getClassroomModuleBatches();
        this.checkSyncProcessStatus();
        this.checkMSDMoocPartnerAvailable();
        this.bindMixins();
        this.initializeAuthenticators();
    }

    checkMSDMoocPartnerAvailable = async () => {
        isMoocPartnerAvailable(Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D)
            .then(isMSDMoocPartnerAvailable => {
                this.setState({
                    isMSDMoocPartnerAvailable
                })
            });
    }

    bindMixins = () => {
        const { MSAuthenticationMixin, GMeetAuthenticationMixin, ExternalAuthenticationMixin } = SkilltronUI.mixin;
        Object.assign(this, MSAuthenticationMixin);
        Object.assign(this, GMeetAuthenticationMixin);
        Object.assign(this, ExternalAuthenticationMixin);
    }

    getClassroomModuleBatches = () => {
        const paramString = this.getParamString();
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/module/batch-sessions/attendance?${paramString}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (response) => {
                const data = response ? JSON.parse(response) : {};
                const { moduleBatchList, offset } = this.state;
                const fetchCount = 10;
                let batchesList = [...moduleBatchList, ...data.batchSessions];
                this.setState({
                    moduleBatchList: batchesList,
                    isTruncated: data?.isTruncated,
                    offset: offset + fetchCount,
                    loadingState: data.batchSessions.length > 0 ? FETCHED_AND_AVAILABLE : FETCHED_BUT_EMPTY,
                    fetchingNewData: false,
                    isMsTeamDAvailableForSync: data?.isMsTeamDAvailableForSync,
                    totalUnSyncedSessionCount: data.totalCount
                })
            }
        }).submitRequest();
    }

    getParamString = () => {
        const dateFormat = "YYYY-MM-DD HH:mm:ss";
        const startOfCurrentDate = moment().startOf('day').format(dateFormat);
        const endOfCurrentDate = moment().endOf('day').format(dateFormat)
        const params = {
            startDate: startOfCurrentDate,
            endDate: endOfCurrentDate,
            userId: this.props.user.userId,
            status: Skilltron.model.skill.SkillModule.States.PUBLISHED,
            offset: this.state.offset,
            fetchCount: 10,
            timezoneOffsetInMins: new Date().getTimezoneOffset()
        }
        return getJoinQueryString(params);
    }

    getAttendanceSyncStatus = () => {
        if (!this.syncStatusTimeInterval) {
            this.setState({
                syncAllSessionStatus: IN_PROGRESS
            }, () => this.setSyncStatusTimeInterval())
        }
    }

    getSyncAllProcessKey = () => {
        const { userId, dbPointer } = this.props.user;
        return `cva-sync-${userId}-${dbPointer.toLowerCase()}`;
    }

    setSyncStatusTimeInterval = () => {
        this.syncStatusTimeInterval = setInterval(() => this.checkSyncProcessStatus(), 10000);
    }

    checkSyncProcessStatus = () => {
        const syncAllProcessKey = this.getSyncAllProcessKey();
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/process/status?processKey=${syncAllProcessKey}`),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: (response) => {
                this.handleSyncProcessStatus(response);
            }
        }).submitRequest()
    }

    handleSyncProcessStatus = (response) => {
        const { processStatus, progressedData } = JSON.parse(response) || {};
        const { completedSessions = [], totalSessionCount } = JSON.parse(progressedData || '{}');

        if (processStatus) {
            const isAllSessionSynced = completedSessions?.length === totalSessionCount;
            const syncedSessions = completedSessions?.map(b => b?.sessionId) || [];
            const syncedSessionIds = [...new Set([...this.state.syncedSessionIds, ...syncedSessions])]
            switch (processStatus) {
                case SUCCEED:
                case FAILED:
                    this.setState({
                        syncAllSessionStatus: isAllSessionSynced ? SUCCEED : FAILED,
                        isSyncAllClicked: false,
                        syncedSessionIds
                    })
                    this.clearSyncStausTimeInterval();
                    setTimeout(() => this.setSyncAllSessionStatus(NOT_STARTED), 5000);
                    break;
                case IN_PROGRESS:
                    this.getAttendanceSyncStatus();
                    break;
            }
        }
    }

    clearSyncStausTimeInterval = () => {
        if (this.syncStatusTimeInterval) {
            clearInterval(this.syncStatusTimeInterval);
            this.syncStatusTimeInterval = null;
        }
    }

    setSyncAllSessionStatus = (value, callback = Utils.emptyFn) => {
        this.setState({
            syncAllSessionStatus: value
        }, () => callback())
    }

    handlePaginationOnScroll = (frame) => {
        const { isTruncated, fetchingNewData } = this.state;
        const isToFetchMore = frame.top >= 0.9 && isTruncated && !fetchingNewData;
        if (isToFetchMore) {
            this.setState({
                fetchingNewData: true
            }, () => this.getClassroomModuleBatches())
        }
    }

    renderEmptyView = () => {
        return <div className="session-empty-view">
            <img className="empty-session-img" src="Images/illustrations/corp-empty-session.svg"/>
            <h6 className="no-session">{S.getLocaleText("skillDetailedView.creation.noSessionFound")}</h6>
        </div>
    }

    getSyncButtonIconClassAndTooltipText = () => {
        let iconClass = "sync-icon";
        let tooltipText = "";
        switch(this.state.syncAllSessionStatus) {
            case SUCCEED:
                iconClass = "success-tick-icon";
                tooltipText = S.getLocaleText("skillDetailedView.creation.syncedLbl")
                break;
            case FAILED:
                iconClass = "warning-icon";
                tooltipText = S.getLocaleText("skillDetailedView.creation.someOrAllSyncFailedLbl")
                break;
            case NOT_STARTED:
                if(this.state.totalUnSyncedSessionCount >= 50){
                    tooltipText = S.getLocaleText("skillDetailedView.creation.syncMeeting");
                    break;
                }
                break;
        }
        return { iconClass, tooltipText }
    }

    onSyncAllSessionClick = () => {
        Skilltron.app.AppHelper.showLoadingMask();
        this.setState({
            isSyncAllClicked: true
        }, () => this.authenticateProvider(_, true))
    }

    renderSyncAllSessionBtn = () => {
        const { syncAllSessionStatus, loadingState, isMsTeamDAvailableForSync } = this.state;
        const { iconClass, tooltipText } = this.getSyncButtonIconClassAndTooltipText();
        const isDisabled = loadingState === FETCHING || loadingState === FETCHED_BUT_EMPTY || !isMsTeamDAvailableForSync;
        const disabledCls = isDisabled ? "disabled" : "";
        let isNotStarted = !isDisabled && syncAllSessionStatus === NOT_STARTED;
        const onClickFunc = (isNotStarted) ? this.onSyncAllSessionClick : Utils.emptyFn;
        let tooltipHover = isNotStarted && this.state.totalUnSyncedSessionCount >= 50;
        return (
            <div className={`sync-all-attendance-btn ${disabledCls} ${tooltipHover && "synctooltip"}`} onClick={onClickFunc}>
                <div className="sync-icon-ctr">
                    <AppIcon
                        iconCls={iconClass}
                        ctrCls={syncAllSessionStatus === IN_PROGRESS ? "rotate" : ""}
                        isNewIcon={true}
                    />
                    {tooltipText && <span className={`tooltip-label ${!tooltipHover && "show"}`}>{tooltipText}</span>}
                </div>
                {S.getLocaleText("skillDetailedView.creation.syncAllSessionsLbl")}
            </div>
        )
    }

    renderRequestInProgressToast = () => {
        return <Toast toastId={new Date().valueOf()}
                      message={S.getLocaleText("skillDetailedView.creation.requestInProgress")}
                      autoDismiss={true}
                      type={Toast.Type.INFO}
                      showTitle={true}
                      position={Toast.Position.BOTTOM_LEFT}
                      showCloseIcon={true}
                      onClose={() => this.setState({ showRequestInProgressToast: false })}/>
    }

    getParamStringForSyncSession = (sessionId) => {
        const params = {
            timezoneOffsetInMins: new Date().getTimezoneOffset(),
            ...(sessionId && { sessionId })
        };
        return getJoinQueryString(params);
    }

    syncSession = (sessionId, authToken, refreshToken) => {
        const paramString = this.getParamStringForSyncSession(sessionId);
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getClassroomMicroServiceApiUrl(`api/module/batch-sessions/attendance/sync?${paramString}`),
            callType: Heuristix.AjaxCaller.MethodTypes.PUT,
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            },{
                name: "Graph-Access-Token",
                value: authToken
            },{
                  name: "Graph-Refresh-Token",
                  value: authToken
              }],
            callback: (response) => {
                if (this.state.isSyncAllClicked) {
                    this.getAttendanceSyncStatus();
                }
            }
        }).submitRequest();
    }

    handleRefreshToken = (refreshTokenRespnose) => {
        Skilltron.app.AppHelper.hideLoadingMask();
        const { isSyncAllClicked, syncingSessionIds } = this.state;
        let sessionId = [...syncingSessionIds].pop();
        if (isSyncAllClicked) {
            sessionId = null;
        } else {
            this.setState({
                showRequestInProgressToast: true
            })
        }
        this.syncSession(sessionId, refreshTokenRespnose.accessToken, this.getRefreshTokenFromSession());
    }
    getRefreshTokenFromSession=()=>{
        try{
          for(var key in sessionStorage){
                    if(key.indexOf("login.windows.net-refreshtoken") != - 1 && sessionStorage.getItem(key)){
                        return JSON.parse(sessionStorage.getItem(key)).secret;
                    }
                }
        }
        catch(e){
            return "";
        }
    }
    handleError = (error) => {
        const { isSyncAllClicked, syncingSessionIds } = this.state;
        if (!isSyncAllClicked) {
            this.setState({
                syncingSessionIds: syncingSessionIds.slice(0, -1)
            })
        }
        Skilltron.app.AppHelper.hideLoadingMask();
    }

    getFormattedDate = (date, format) => {
        return date ? moment(date).format(format) : ""
    }

    rendeBatchOrSessionDate = (startDate, endDate, isVirtualSession) => {
        const atLabel = S.getLocaleText("moduleDetailedView.modulepublish.atLabel");
        const dateFormat = `MMM DD, YYYY [${atLabel}] h:mm a`;
        const formattedStartDate = this.getFormattedDate(startDate, dateFormat);
        const formattedEndDate = this.getFormattedDate(endDate, dateFormat);
        const iconClass = isVirtualSession ? "icon-virtual" : "icon-physical";

        return <div className="bottom-date-ctr">
            <span className="tooltip-ctr">
                <SkilltronUI.util.Tooltip
                    ctrCls="session-type-tooltip tooltip-dark"
                    message={S.getLocaleText(`skillDetailedView.creation.${isVirtualSession ? "virtualLbl" : "physicalLbl"}`)}
                    position={Skilltron.model.PositionTypes.TOP}
                    containerStyles={{
                        containerAllignment: "15px",
                    }}
                >
                    <AppIcon iconCls={iconClass}
                            isNewIcon={true} />
                </SkilltronUI.util.Tooltip>
            </span>
            <p className="batch-date">{formattedStartDate} - {formattedEndDate}</p>
        </div>
    }

    navigateToClassroomModuleBatch = (programSkillDetails, showQRCode = false) => {
        sessionStorage.setItem(BrowserStorageItems.MODULE_TAB_VIEW, 5);
        const { skillId, skillName, programId, programName, moduleId, selectedBatchId = 0, selectedSessionId = 0 }  = programSkillDetails;
        const param = {
            skillId,
            skillName,
            programId,
            programName,
            skillPermissions: this.props.user.skillPermissions
        };
        const meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
        const queryParams = `selectedBatchId=${selectedBatchId}&selectedSessionId=${selectedSessionId}` + (showQRCode ? `&showQRCode=${showQRCode}` : "");
        Skilltron.app.AppHelper.navigateToUrl(`/classroom/create/${skillId}/${moduleId}/4/${meta}?${queryParams}`);
    }

    renderAppButton = (batch, showQRCode, label, btnCls = "") => {
        const { skillId, skillName, programId, programName, moduleId, batchId, sessionId } = batch;
        return <AppButton
            buttonCls={btnCls}
            buttonLabel={label}
            clickHandler={() => this.navigateToClassroomModuleBatch({
                skillId,
                skillName,
                programId,
                programName,
                moduleId,
                selectedBatchId: batchId,
                selectedSessionId: sessionId
            }, showQRCode)}
        />
    }

    onSyncAttendanceClick = (sessionId) => {
        const { syncingSessionIds } = this.state;
        Skilltron.app.AppHelper.showLoadingMask();
        this.setState({
            isSyncAllClicked: false,
            syncingSessionIds: [...syncingSessionIds, sessionId]
        }, () => this.authenticateProvider(_, true));
    }

    getSyncAttendanceButtonLabel = (isSynced) => {
        return isSynced
                    ? S.getLocaleText("skillDetailedView.creation.syncedLbl")
                    : S.getLocaleText("skillDetailedView.creation.syncAttendance");
    }

    isSyncAttendanceButtonDisabled = (batch, isSynced) => {
        const { sessionId, isMSDSyncAvailable } = batch;
        const { syncAllSessionStatus, syncingSessionIds } = this.state;
        return (syncAllSessionStatus === IN_PROGRESS || syncingSessionIds.includes(sessionId) || !isMSDSyncAvailable) && !isSynced;
    }

    renderSyncAttendaceButton = (batch) => {
        const { sessionId, isAlreadySync, isMSTeamsD } = batch;
        if (isMSTeamsD || isAlreadySync) {
            const isSynced = isAlreadySync || this.state.syncedSessionIds.includes(sessionId);
            const onClickFunc = isSynced ? Utils.emptyFn : () => this.onSyncAttendanceClick(sessionId);
            return <AppButton
                buttonCls={`secondary-button ${isSynced ? "success-button" : ""}`}
                disabled={this.isSyncAttendanceButtonDisabled(batch, isSynced)}
                buttonLabel={this.getSyncAttendanceButtonLabel(isSynced)}
                clickHandler={onClickFunc}
            />
        }
        return null;
    }

    renderButtons = (batch = {}) => {
        const { isVirtualSession } = batch;
        return <div className="button-ctr">
            {isVirtualSession
                ? this.renderSyncAttendaceButton(batch)
                : this.renderAppButton(batch, true, S.getLocaleText("skillDetailedView.creation.generateQRCodeLabel"), "secondary-button")}
            {this.renderAppButton(batch, false, S.getLocaleText("skillDetailedView.creation.markAttendanceLbl"))}
        </div>
    }

    renderBatchOrSessionCard = (batch = {}) => {
        const { batchName, moduleName, startDate, endDate, batchId, sessionId, sessionName, isVirtualSession } = batch;
        return <div className="batch-and-session-row-ctr" key={sessionId || batchId}>
            <div className="top-batch-details-ctr">
                <div className="batch-details">
                    <h5 className="batch-name">{batchName}</h5>
                    {sessionName && <p className="session-name">{sessionName}</p>}
                    <p className="module-name" title={moduleName}>{moduleName}</p>
                </div>
                {this.renderButtons(batch)}
            </div>
            {this.rendeBatchOrSessionDate(startDate, endDate, isVirtualSession)}
        </div>
    }

    renderBatchAndSessionList = () => {
        let batchesList = this.state.moduleBatchList.map(batch => this.renderBatchOrSessionCard(batch))
        return <div className="batches-session-scrollbar">
            {batchesList}
        </div>
    }

    renderLoadingSpinner = (ctrCls) => {
        return <div className={`spinner-container ${ctrCls}`}>
            <div className="loading-spinner"/>
        </div>
    }

    renderViewBasedOnLoadingState = () => {
        switch (this.state.loadingState) {
            case FETCHING:
                return this.renderLoadingSpinner();
            case FETCHED_AND_AVAILABLE:
                return this.renderBatchAndSessionList();
            case FETCHED_BUT_EMPTY:
                return this.renderEmptyView();
        }
    }

    renderHeader = () => {
        const { isMSDMoocPartnerAvailable } = this.state;
        return <div className="popup-header">
            <h3 className="popup-heading">{S.getLocaleText("skillDetailedView.creation.classroomAttendance")}</h3>
            {isMSDMoocPartnerAvailable && this.renderSyncAllSessionBtn()}
        </div>
    }

    renderBody = () => {
        const { fetchingNewData, loadingState } = this.state;
        return <div className="popup-body">
            <Scrollbars className="batches-list-scrollbar" onScrollFrame={this.handlePaginationOnScroll}>
                {this.renderViewBasedOnLoadingState()}
                {(fetchingNewData && loadingState !== FETCHING) && this.renderLoadingSpinner("fetching-spinner")}
            </Scrollbars>
        </div>
    }

    render() {
        const { showRequestInProgressToast } = this.state;
        return <SkilltronUI.util.LocalizedOverlay ctrCls="batch-list-overlay">
            <div className="local-overlay-batch-and-session-ctr">
                <AppButton buttonCls="close-alert-button"
                            buttonIconCls="icon-popup-close"
                            isNewIcon={true}
                            clickHandler={this.props.onClose}/>
                <div className="batches-and-session-popup-ctr">
                    {this.renderHeader()}
                    {this.renderBody()}
                </div>
            </div>
            {showRequestInProgressToast && this.renderRequestInProgressToast()}
        </SkilltronUI.util.LocalizedOverlay>
    }
}

ClassroomAttendanceListModal.propTypes = {
    user: React.PropTypes.object,
    onClose: React.PropTypes.func,
    appView: React.PropTypes.number
}

ClassroomAttendanceListModal.defaultProps = {
    user: {},
    onClose: Utils.emptyFn
}

export default ClassroomAttendanceListModal;
