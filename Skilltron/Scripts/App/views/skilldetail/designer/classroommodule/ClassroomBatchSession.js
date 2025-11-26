import Toast from "../../../../components/Toast";
import UserBadge from "../../../../components/UserBadge";
import getErrorMessage from "../../../../errors/baseErrorCode";
import GenericConfirmationModal from "../../../../components/modals/GenericConfirmationModal";
import { ActionTypeEnum } from "../../../../components/modals/GenericConfirmationModal";
import { checkAuthorCredentials, AuthErrorTypes } from "../../../../helpers/ILTLiveHelper/DelegatesMsTeamsHelper";
import { connect } from "react-redux";
import TrainerUtilizationDialog from "../TrainerUtilizationDialog";
import moment from "moment";

const {
    JOIN_SESSION,
    MAXIMIZE_SESSION,
    CONTINUE_TO_GAMEINAR
} = require("../../../livev2/GameinarActionTypes");

const { SessionInstructorType } = Skilltron.model.skill.ClassRoomSession;

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

const ClassroomBatchSession = React.createClass({
    mixins: [SkilltronUI.mixin.ExternalAuthenticationMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        batch: React.PropTypes.object.isRequired,
        session: React.PropTypes.object.isRequired,
        onSessionUpdate: React.PropTypes.func.isRequired,
        liveProviders: React.PropTypes.array,
        moduleData: React.PropTypes.object,
        canEdit: React.PropTypes.bool,
        isDelivered: React.PropTypes.bool,
        isSessionOverlapped: React.PropTypes.bool,
        isLastChildOfRecurring: React.PropTypes.bool,
        editSaveSessionState: React.PropTypes.func,
        canStartSession: React.PropTypes.bool,
        conflictUserIds: React.PropTypes.instanceOf(Set),
        onConflictClick: React.PropTypes.func,
        onInvalidSessionChange: React.PropTypes.func,
        scheduledSessions: React.PropTypes.array
    },

    getDefaultProps: function () {
        return {
            liveProviders: [],
            canEdit: false,
            isDelivered: false,
            isSessionOverlapped: false,
            isLastChildOfRecurring: false,
            canStartSession: false,
            conflictUserIds: new Set(),
            onConflictClick: () => {},
            editSaveSessionState: Utils.emptyFn,
            onInvalidSessionChange: () => {}
        }
    },

    getInitialState: function () {
        this.PresenterSelectionView = {
            Primary: "primary",
            Secondary: "secondary"
        }
        const trainerUtilization = {};
        const { session } = this.props;
        session?.presenters?.forEach((presenter)=> {
            trainerUtilization[presenter.userId] = presenter.attendance_Percentage;
        });
        return {
            presenterSelectionView: null,
            selectedPresenter: null,
            isDefaultPresenter: false,
            isMeHaveCreateMeetingPermission: true,
            showTrainerUtilization: false,
            unavailableInstructorIds: [],
            trainerUtilization
        }
    },

    getUniqueId: function(uniqueId) {
        return `Session-${this.props.index + 1}-${uniqueId}`;
    },

    handleOnFocus(ele) {
        if (ele.target.getBoundingClientRect().y > (window.innerHeight / 2 + 20)) {
            ele.target.nextElementSibling.classList.add("rd-container-attachment-top")
        } else {
            ele.target.nextElementSibling.classList.remove("rd-container-attachment-top")
        }
    },

    isRecurringOrParent: function () {
        const { session, batch } = this.props;
        return session.isRecurring || batch.iltBatchSessions.some(
            (s) => s.parentSessionId === session.moduleSessionRecordId && s.isRecurring
        );
    },

    renderPresenterSelection: function () {
        const { presenterSelectionView } = this.state;
        if(!presenterSelectionView){
            return null;
        }
        const { unavailableInstructorIds } = this.state;
        const { user, batch, moduleData, session } = this.props;
        const permissionIds = [
            Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_MODULES,
            Skilltron.model.CorpUser.SkillLevelPermissions.DELIVER_CLASSROOM_MODULES,
            Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_BATCHES
        ];
        const { primaryInstructor, secondaryInstructor } = this.getInstructors();
        const isPrimaryInstructor = presenterSelectionView === this.PresenterSelectionView.Primary;
        const isSecondaryInstructor = presenterSelectionView === this.PresenterSelectionView.Secondary;
        const isPresenterValidationNeeded = this.isPresenterValidationNeeded();
        const preferredInstructors = new Set([user.userId]);
        if(session.creator.userId) {
            preferredInstructors.add(session.creator.userId);
        }

        const userIdToExclude = isPrimaryInstructor
            ? secondaryInstructor?.userId ? secondaryInstructor?.userId : null
                : isSecondaryInstructor
                    ? primaryInstructor?.userId ? primaryInstructor?.userId : null : null;
        preferredInstructors.delete(userIdToExclude);

        const title = isPrimaryInstructor
            ? S.getLocaleText("skillDetailedView.sessionView.selectInstructor")
            : S.getLocaleText("skillDetailedView.sessionView.selectCoInstructor");
        const getProceedLabel = (count) => S.getLocaleText("skillDetailedView.creation.proceedWithInstructorsLabel").format(count);
        const onProcessSelection = (selectedValue) => {
            this.onInstructorSelection(selectedValue[0]);
        }
        const isTrainerConflictDetectionEnabled = user.getPlatformModuleConfiguration().isTrainerConflictDetectionEnabled();

        const customColumns = isTrainerConflictDetectionEnabled ? [
            {
                fieldIndex: 1,
                config: {
                    fieldDisplayName: '',
                    fieldKey: '',
                    ctrCls: 'indicator-ctr',
                    columnHeaderRenderer: () => null,
                    renderer: (data) => {
                        const isAvailable = !unavailableInstructorIds.includes(data.userId);
                        return <AppIcon iconCls="icon-calendar"
                            isNewIcon={true}
                            ctrCls={isAvailable ? "success-icon" : "danger-icon"}
                            tooltipText={isAvailable
                                ? S.getLocaleText("widgets.userSelectionWidget.openToSchedule")
                                : S.getLocaleText("widgets.userSelectionWidget.alreadyScheduled")}
                        />
                    }
                }
            }
        ] : [];

        const additionalButtons = isTrainerConflictDetectionEnabled ? [
            <div key="info" className="info-wrapper">
                <AppIcon iconCls="icon-calendar" isNewIcon={true} ctrCls="success-icon"/>
                <span className="info-text">
                    {S.getLocaleText("widgets.userSelectionWidget.openToSchedule")}
                </span>
                <AppIcon iconCls="icon-calendar" isNewIcon={true} ctrCls="danger-icon"/>
                <span className="info-text">
                    {S.getLocaleText("widgets.userSelectionWidget.alreadyScheduled")}
                </span>
            </div>
        ] : [];

        const apiParams = {
            MeetingStartTime: moment(session.sessionStartDate),
            MeetingEndTime: moment(session.sessionEndDate),
            MeetingEntityId: session.moduleSessionRecordId,
            MeetingEntityType: "Session",
        }

        const onResponseParser = (result) => {
            this.setState({
                unavailableInstructorIds: result.unAvailableUserIds,
            })
            return result.userSearchResult;
        }

        const onBeforeRowSelect = (user) => !unavailableInstructorIds.includes(user.userId);

        return (<div className={"setting-overlay participant-selection-overlay"}>
            <div className="col-xs-12 participants-invite-selection presenter-selection">
                <SkilltronUI.util.UserSelectionWidget
                    key={"userselection-{0}".format(moduleData.moduleId)}
                    user={user}
                    apiUrl="api/user/searchUserForMeeting"
                    apiParams={apiParams}
                    instructorBatchId={batch.batchId}
                    proceedButtonLabel={getProceedLabel}
                    onProcessSelection={onProcessSelection}
                    onCancel={this.hidePresenterSelection}
                    onBeforeRowSelect={onBeforeRowSelect}
                    allowMultiSelect={false}
                    windowHeading={title}
                    additionalButtons={additionalButtons}
                    customColumns={customColumns}
                    toValidateEmailIds={isPresenterValidationNeeded}
                    excludeLockedUsers={true}
                    excludeSelectedUsers={userIdToExclude !== null}
                    userIdsToExclude={userIdToExclude !== null ? [userIdToExclude] : []}
                    sortSelectedUsers={[...preferredInstructors]}
                    onResponseParser={onResponseParser}
                    extraQueryParams={{
                        restrictToMyUsers: user.isRestrictedAdminUser(),
                        skillFilterInfo: {
                            skillId: moduleData.skillId,
                            permissionIds: permissionIds
                        }
                    }}/>
            </div>
        </div>);
    },

    onInstructorSelection: function (selectedPresenter) {
        const { session, batch } = this.props;
        const { presenterSelectionView } = this.state;
        const presenter = {
            userId: selectedPresenter.userId,
            firstName: selectedPresenter.userFirstName,
            lastName: selectedPresenter.userLastName,
            userName: selectedPresenter.userName,
            email: selectedPresenter.email,
            profilePic: selectedPresenter.profilePic
        };

        const isPrimaryInstructor = presenterSelectionView === this.PresenterSelectionView.Primary;
        if (session.isDelegatedMsSession() || session.isGMeetSession()) {
            this.setState({
                selectedPresenter: presenter,
                isDefaultPresenter: isPrimaryInstructor
            }, () => {
                this.authenticateProvider(batch);
            });
        } else {
            this.checkPresenterCanCreateMeetingAndSet(presenter);
        }
    },

    renderMissingScopes: function (missingScopes) {
        if (missingScopes?.length == 0) return null;
         return (
            <div className="permissions-list">
                <ul className="permissions-list-values">
                    {missingScopes?.map((perm, idx) => (
                <li key={idx}>{perm}</li>))}
                </ul>
            </div>
         )
    },

    closeAuthErrorPopup: function (){
         const me = this;
         me.props.editSaveSessionState(true);
         Skilltron.app.AppHelper.hideUserAlert()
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
                    secondaryAction = {this.closeAuthErrorPopup}
                    >{this.renderMissingScopes(scopes)}
                    </GenericConfirmationModal>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    handleRefreshToken: function (refreshTokenResponse) {
        const { isDefaultPresenter, selectedPresenter } = this.state;
        const {user} = this.props;
        const isDelegatedAuthCheckEnabled = user.getPlatformModuleConfiguration().isDelegatedAuthCheckEnabled();
        if(this.isDelegatedMsTeamsSession() && isDelegatedAuthCheckEnabled)
        {
            let isValidPresenter = checkAuthorCredentials(refreshTokenResponse, this.props.user.email);
            if (!isValidPresenter.result) {
                if (isValidPresenter.errorCode === AuthErrorTypes.EMAIL_MISMATCH) {
                    let headerText = S.getLocaleText("skillDetailedView.delegatedTeams.emailMismatchHeading")
                    let msgText = S.getLocaleText("skillDetailedView.delegatedTeams.invalidCredentialsMsg")
                    this.renderAuthErrors(headerText, msgText, [])

                } else if (isValidPresenter.errorCode === AuthErrorTypes.SCOPE_NOT_MET) {
                    let headerText = S.getLocaleText("skillDetailedView.delegatedTeams.permissionsRequired")
                    let msgText = S.getLocaleText("skillDetailedView.delegatedTeams.scopeNotMetMsg")
                    this.renderAuthErrors(headerText, msgText, isValidPresenter.missingScopes)
                }
                return;
              }
        }
        this.checkPresenterCanCreateMeetingAndSet(selectedPresenter, isDefaultPresenter, refreshTokenResponse.accessToken);
    },

    handleError: function (error) {
        Skilltron.app.AppHelper.hideLoadingMask();
        this.setLiveProviderType({value: 0})
        console.log(error);
    },

    checkPresenterCanCreateMeetingAndSet: function (selectedPresenter, isDefaultPresenter = false, msAuthToken = null) {
        const { presenterSelectionView } = this.state;
        const { session, moduleData } = this.props;
        this.setState({
            selectedPresenter: null,
            isDefaultPresenter: false,
        }, () => {
            if(!this.isPresenterValidationNeeded()) {
                this.setPresenters(selectedPresenter, isDefaultPresenter);
            } else {
                Skilltron.app.AppHelper.showLoadingMask({
                    text: S.getLocaleText("skillDetailedView.liveModuleItem.checkingPresenter")
                });
                const instructorId = selectedPresenter.userId;
                new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/livemodule/canPresenterCreateMeeting?moduleId={0}&userId={1}&providerType={2}"
                        .format(moduleData.moduleId, instructorId, session.liveProviderDetail.providerType)),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    headers: [{
                        name: "Graph-Access-Token",
                        value: msAuthToken
                    }],
                    callback: (data) => {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        const isPresenterCanCreateMeating = JSON.parse(data);
                        if (isPresenterCanCreateMeating) {
                            this.setPresenters(selectedPresenter, isDefaultPresenter);
                            this.props.editSaveSessionState(false);
                            this.props.onInvalidSessionChange(null, session.moduleSessionRecordId);
                        }
                        else {
                            this.props.onInvalidSessionChange(session.moduleSessionRecordId, null);
                            if(!isDefaultPresenter) {
                                Skilltron.app.AppHelper.fire("dialogbox:show", {
                                    title: <div className="dialog-title">
                                        <AppIcon iconCls="fail-v2" isNewIcon={true} ctrCls="warning-icon"/>
                                        {S.getLocaleText("skillDetailedView.liveModuleItem.emailNotRegistered")}
                                    </div>,
                                    children: <p>{S.getLocaleText("skillDetailedView.liveModuleItem.presenterUnRegisteredEmailAlert")}</p>,
                                    okButtonLabel: S.getLocaleText("common.gotIt"),
                                    onOkButtonClick: ()=> Skilltron.app.AppHelper.fire("dialogbox:hide"),
                                });
                            }
                        }
                        const isPrimaryInstructor = presenterSelectionView === this.PresenterSelectionView.Primary || isDefaultPresenter;
                        if(isPrimaryInstructor) {
                            this.setState({
                                isMeHaveCreateMeetingPermission: isPresenterCanCreateMeating
                            });
                        }
                    }
                }).submitRequest({
                    errorHandler: (status, statusText, responseText) => {
                        Skilltron.app.AppHelper.hideLoadingMask();
                        const response = JSON.parse(responseText);
                        let errorMessage = response.errorcode;
                        try {
                            const {Message="",ErrorCode=""} = JSON.parse(response.message);
                            errorMessage = getErrorMessage(ErrorCode) ?? Message;
                            if (ErrorCode === "JS_MsTeams_004" || ErrorCode === "JS_Zoom_210" ){
                                errorMessage += Message;
                            }
                        } catch (error) {
                            errorMessage = response.message
                        }

                        Skilltron.app.AppHelper.fire("dialogbox:show", {
                            title: <div className="dialog-title">
                                <AppIcon iconCls="fail-v2" isNewIcon={true} ctrCls="warning-icon"/>
                                {S.getLocaleText("common.warning")}
                            </div>,
                            children: <p>{errorMessage}</p>,
                            okButtonLabel: S.getLocaleText("common.gotIt"),
                            onOkButtonClick: ()=> Skilltron.app.AppHelper.fire("dialogbox:hide"),
                        });

                        this.setLiveProviderType({value: 0})
                        this.setState({
                            isMeHaveCreateMeetingPermission: true
                        });
                    }
                });
            }
        });
    },

    setPresenters: function (selectedPresenter, isDefaultPresenter = false) {
        const { presenterSelectionView } = this.state;
        const {session} = this.props;
        const isPrimaryInstructor = presenterSelectionView === this.PresenterSelectionView.Primary || isDefaultPresenter;
        const isSecondaryInstructor = presenterSelectionView === this.PresenterSelectionView.Secondary;
        let presenters = session.presenters || [];
        let primaryInstructor = null;

        if (isPrimaryInstructor || isDefaultPresenter) {
            presenters = presenters.filter(({type}) => type !== SessionInstructorType.PRIMARY);
            presenters.push({
                ...selectedPresenter,
                type: SessionInstructorType.PRIMARY,
            });
            primaryInstructor = selectedPresenter;
        } else if (isSecondaryInstructor) {
            presenters = presenters.filter(({type}) => type !== SessionInstructorType.SECONDARY);
            presenters.push({
                ...selectedPresenter,
                type: SessionInstructorType.SECONDARY,
            });
        }

        if(primaryInstructor){
            session.liveProviderDetail.presenterId = primaryInstructor.userId;
            session.liveProviderDetail.presenterName = primaryInstructor.userName;
            session.liveProviderDetail.presenterFullName = primaryInstructor.firstName + ' ' + primaryInstructor.lastName;
            session.liveProviderDetail.persenterImage = primaryInstructor.profilePic;
        }

        session.presenters = presenters;
        this.hidePresenterSelection();
    },

    isLiveProviderCreated: function () {
        const { session } = this.props;
        return Boolean(session.liveProviderDetail && session.liveProviderDetail.providerMeetingId);
    },

    renderGameinarSessionDetails: function () {
        const { session } = this.props;
        if(!session.liveProviderDetail?.guestUrl) {
            return null;
        }
        let classLinkRender = "";
        if (session.liveProviderDetail?.providerMeetingId) {
            classLinkRender = (<div
                className={"url-text col-xs-8"}>
                <span className={"label-text"}>
                    {S.getLocaleText("skillDetailedView.creation.sessionLink")}
                    :
                </span>
                <div className={"copy-wrapper"}>
                    <span className={"text"}>
                        {session.liveProviderDetail.guestUrl}
                    </span>
                    <AppButton
                        buttonCls={"copy-url cta-button"}
                        buttonIconCls="icon-copy-url-filled"
                        isNewIcon={true}
                        tooltipText={S.getLocaleText("skillDetailedView.liveModuleItem.copyUrlLabel")}
                        clickHandler={() => this.onClickCopySessionUrl(session.liveProviderDetail.guestUrl)}
                        uniqueId={this.getUniqueId('COPY_URL')}/>
                </div>
                <div className={"meeting-number"}>
                    <span className={"left-text"}>
                        {S.getLocaleText("skillDetailedView.creation.gameinarMeetingNumberPlaceHolder")}
                        :
                    </span>
                    <span className={"text"}>
                        {session.moduleSessionRecordId}
                    </span>
                </div>
            </div>)
        }
        var buttonRenderer = "";
        if (!session.isProviderMeetingDelivered()) {
            if(this.hasGameinarEditAccess()){
            buttonRenderer = (<div className={"buttons col-xs-4"}>
                <AppButton
                    buttonIconCls={"calendar-icon-36"}
                    clickHandler={this.planSession.bind(this, session)}
                    buttonCls={"plan-button secondary-button"}
                    isNewIcon={true}
                    buttonLabel={S.getLocaleText("skillDetailedView.listing.liveModuleOperations.planButtonLabel")}
                    uniqueId={this.getUniqueId('PLAN_SESSION')}/>
                <AppButton
                    buttonIconCls={"corp-trash-icon-36"}
                    clickHandler={this.deleteSession.bind(this, session)}
                    buttonCls={"delete-button secondary-button"}
                    isNewIcon={true}
                    buttonLabel={S.getLocaleText("common.delete")}
                    uniqueId={this.getUniqueId('DELETE_SESSION')}/>
            </div>)
            }
        } else {
            buttonRenderer = (<div className={"buttons col-xs-4 session-delivered"}>
                <div className={"deliver-text-wrapper"}>
                    <span className={"text-title"}>
                        {S.getLocaleText("analyticsView.sessionAnalytics.attendanceReport.sessionHighlights.deliveredOn")}
                    </span>
                    <span className={"text"}>
                        {moment(session.getProviderDeliveredDate()).format("Do MMM,YYYY hh:mm a")}
                    </span>
                </div>
            </div>)
        }
        return (<div key={"session_child_{0}".format(this.props.index)} className="child-row">
            <div className={"session-name"}>
                <div className={"link-wrapper"}>
                    {classLinkRender}
                    {buttonRenderer}
                </div>
            </div>
        </div>)
    },

    renderRecordingSetting: function () {
        const { session, isLastChildOfRecurring } = this.props;
        if (!this.isDelegatedMsTeamsSession() || session.isRecurring) {
            return null;
        }
        return (
            <div className="record-setting-container">
                <SkilltronUI.util.Tooltip
                    message={S.getLocaleText("skillDetailedView.liveModuleItem.basicView.recordhint")}
                    position={Skilltron.model.PositionTypes.TOP}
                    ctrCls={`tool-tip-icon tooltip-dark`}
            >
                <SkilltronUI.util.Checkbox
                    checkBoxLabel={S.getLocaleText("skillDetailedView.liveModuleItem.basicView.autoRecord")}
                    checked={session.autoRecord}
                    onCheckboxChange={this.setRecordingSetting}/>
                </SkilltronUI.util.Tooltip>
            </div>
        );
    },

    renderCopySessionLink: function () {
        const { joinUrl = null, liveProviderDetail } = this.props.session;
        const isCopyLinkEnabled = this.isDelegatedMsTeamsSession() || this.isGMeetSession() || this.isZoomSession();
        const registrationUrl = liveProviderDetail?.registrationUrl;
        const sessionJoinLink = this.isZoomSession() ? registrationUrl : joinUrl;

        if (isCopyLinkEnabled && sessionJoinLink) {
            return (
                <div className={"copy-link-container"}>
                    <AppButton
                        buttonCls="copy-icon cta-button"
                        buttonIconCls="icon-copy-url-filled"
                        isNewIcon={true}
                        buttonLabel={S.getLocaleText("skillDetailedView.liveModuleItem.basicView.copySessionLink")}
                        clickHandler={() => this.onClickCopySessionUrl(sessionJoinLink)}
                        uniqueId={this.getUniqueId('COPY_SESSION_LINK')}
                    />
                    <div className={"copy-link-tool-tip-icon"}>
                        <SkilltronUI.util.Tooltip
                            message={S.getLocaleText("skillDetailedView.liveModuleItem.basicView.copySessionLinkInfo")}
                            position={Skilltron.model.PositionTypes.TOP}
                            ctrCls="tooltip-dark">
                            <AppIcon iconCls="icon-info" ctrCls=""/>
                        </SkilltronUI.util.Tooltip>
                    </div>
                </div>
            )
        }
        return null;
    },

    onClickCopySessionUrl: function (joinUrl) {
        copyToClipboard(joinUrl);
        Skilltron.app.AppHelper.showToast({
            toastText: S.getLocaleText("skillDetailedView.liveModuleItem.basicView.linkCopiedToClipboard"),
            toastType: Toast.Type.INFO,
            showTitle: false
        });
    },

    setRecordingSetting: function (isChecked) {
        var sessionRecord = this.props.session;
        sessionRecord.autoRecord = !isChecked;
        this.props.onSessionUpdate(sessionRecord);
        this.setState({});
    },

    isGameinarSession: function () {
        return this.props.session.isGameinarSession();
    },

    isMsTeamsSession: function () {
        return this.props.session.isMsTeamsSession();
    },

    isDelegatedMsTeamsSession: function () {
        return this.props.session.isDelegatedMsSession();
    },

    isZoomSession: function () {
        return this.props.session.isZoomSession();
    },

    isGMeetSession: function () {
        return this.props.session.isGMeetSession();
    },

    planSession: function (session) {
        Skilltron.app.AppHelper.navigateToUrl("/classroom/gameinar/prepare/{0}/{1}/{2}/{3}/{4}"
            .format(this.props.batch.moduleId, this.props.batch.batchId, session.moduleSessionRecordId, 1, session.liveProviderDetail.providerMeetingId));
    },

    startGameinarSession: function (session) {
        Skilltron.app.AppHelper.navigateToUrl("/classroom/gameinar/start/{0}/{1}/{2}/{3}/{4}"
            .format(this.props.batch.moduleId, this.props.batch.batchId, session.moduleSessionRecordId, 1, session.liveProviderDetail.providerMeetingId));
    },

    joinGameinarSession: function (session) {
        Skilltron.app.AppHelper.navigateToUrl("/l/classroom/gameinar/join/{0}".format(session.liveProviderDetail.providerMeetingId));
    },

    startSession: function (session) {
        if (this.isGameinarSession()) {
            const { isDelivered, user } = this.props;
            if(isDelivered && session.liveProviderDetail.presenterId != user.userId) {
                this.joinGameinarSession(session);
                return;
            }
            else if (this.props.gameinar.moduleSessionRecordId !== session.moduleSessionRecordId) {
                if (!this.props.gameinar.moduleSessionRecordId) {
                    this.startGameinarSession(session);
                    let gameinarSession = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA)
                    let gameinarData = JSON.parse(gameinarSession || "{ }");
                    gameinarData.moduleSessionRecordId = session.moduleSessionRecordId
                    sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.GAMEINAR_DATA, JSON.stringify(gameinarData))

                    this.props.sessionStart({moduleSessionRecordId: session.moduleSessionRecordId})
                } else {
                    Skilltron.app.AppHelper.showToast({
                        toastText: S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionAlreadyRunningSession")
                    });
                }
            } else if (this.props.gameinar.moduleSessionRecordId === session.moduleSessionRecordId) {
                Skilltron.app.AppHelper.maximizeSession({
                    maximizeSession: this.props.maximizeSession,
                    continueTogameinar: this.props.maximizeSession,
                })
            }
        } else {
            if (session.status === Skilltron.model.skill.ClassRoomSession.SessionStatus.DELIVERED) {
                window.open(session.liveProviderDetail.presentUrl, "_blank");
            } else {
                this.updateSessionStatusAndOpenLink();
            }
        }
    },

    updateSessionStatusAndOpenLink: function () {
        var sessionRecord = this.props.session;
        var me = this;
        var updateSessionStatusOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/batch/sessions/publish/{0}".format(sessionRecord.moduleSessionRecordId)),
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                sessionRecord.status = Skilltron.model.skill.ClassRoomSession.SessionStatus.DELIVERED;

                me.props.onSessionUpdate(sessionRecord);
                window.open(sessionRecord.liveProviderDetail.presentUrl, "_blank");
            }
        });
        updateSessionStatusOperation.submitRequest();
    },

    getLiveSessionDetail: function () {
        const { session, batch, user, isDelivered, canStartSession } = this.props;
        let disabledCls = this.isValidToCreateGameinarSession(session) ? "" : "disabled";
        const disableStartSessionCls = batch.isPublished() ? "" : "disabled";
        const sessionStartMoment = moment(session.sessionStartDate);
        const deliverButtonText = isDelivered
            ? S.getLocaleText("skillDetailedView.creation.gameinarContinueButtonText")
            : S.getLocaleText("skillDetailedView.sessionView.startSession");

        const renderTooltip = (message, disabledCls) => {
            return (
                <SkilltronUI.util.Tooltip
                    message={S.getLocaleText(message)}
                    position="bottom"
                    ctrCls="tool-tip-icon tooltip-dark">
                        {this.getStartButton(session, disabledCls, disableStartSessionCls, deliverButtonText)}
                </SkilltronUI.util.Tooltip>)
        }

        if (this.isLiveProviderCreated()) { // TODO: This should eventually change to respective live provider info
            if (batch.isPublished()) {
                const isMS_TEAMS_D = this.isDelegatedMsTeamsSession();
                let canIStart = session.presenters.some(presenter => presenter.userId === user.userId);
                if(isMS_TEAMS_D)
                {
                    canIStart = session.creator?.userId === user.userId || canIStart
                }
                const canIStartNow = sessionStartMoment.isAfter(moment()) && sessionStartMoment.diff(moment(), 'minutes') > 60;
                if (!canStartSession) {
                    disabledCls = "disabled";
                    return renderTooltip("skillDetailedView.creation.sessionChangedAlert", disabledCls);
                } else if (!canIStart) {
                    disabledCls = "disabled";
                    return renderTooltip("skillDetailedView.creation.presenterStartSessionAlert", disabledCls);
                } else if (!this.isGameinarSession() && canIStartNow) {
                    disabledCls = "disabled";
                return renderTooltip("skillDetailedView.creation.sessionStartTimeAlert", disabledCls);
                }
                return this.getStartButton(session, disabledCls, disableStartSessionCls, deliverButtonText)
            } else {
                return renderTooltip("skillDetailedView.creation.startSessionToolTip", disabledCls);
            }
        }

        const isPastDated = moment(session.sessionStartDate) < moment()
            && (!session.liveProviderDetail
                || Object.keys(session.liveProviderDetail).length === 0
                || session.liveProviderDetail?.providerType === 0);
        const liveProviderSelector = this.getLiveProviderSelector(isPastDated);

        return (
            <div className="session-input">
                {liveProviderSelector}
            </div>
        );
    },

    getLiveProviderSelector: function (isPastDated) {
        const { session, liveProviders, user } = this.props;
        const isHybridClassroomEnabled = user.isHybridClassroomEnabled();
        const activeLiveProviders = isHybridClassroomEnabled ? liveProviders : [];
        const isCompleted = session.status === Skilltron.model.skill.ClassRoomSession.SessionStatus.COMPLETED;

        const options = [
            {
                value: -1,
                label: S.getLocaleText("skillDetailedView.sessionView.physicalSession")
            },
            ...activeLiveProviders.map(provider => ({
                value: provider.partnerId,
                label: provider.partnerName
            }))
        ];

        const appIcon = this.getLogoClsForProvider(session.liveProviderDetail?.providerType);

        const valueRenderer = (data) => (
            <span className="provider-value-label"
                data-dz-unique-id={this.getUniqueId(`LIVE_PROVIDER_${data.label.replace(/\s+/g, '_')}`)}>
                {appIcon && (
                    <img
                        className="premium-points-icon"
                        src={appIcon}
                        alt={data.label}
                    />
                )}
                <div className="text">{data.label}</div>
            </span>
        );

        const optionRenderer = (data) => (
            <span className="provider-value-label"
                data-dz-unique-id={this.getUniqueId(`LIVE_PROVIDER_${data.label.replace(/\s+/g, '_')}`)}>
                {appIcon && (
                    <img
                        className="premium-points-icon"
                        src={this.getLogoClsForProvider(data.value)}
                        alt={data.label}
                    />
                )}
                <div className="text">{data.label}</div>
            </span>
        );
        const isDisabled = !session.sessionStartDate || !session.sessionEndDate || isPastDated;
        const liveProviderSelector = (
            <SelectControl
                key={session.liveProviderDetail?.providerType}
                clearable={false}
                searchable={false}
                placeholder={S.getLocaleText("common.selectLabel")}
                valueRenderer={valueRenderer}
                optionRenderer={optionRenderer}
                disabled={isDisabled || isCompleted}
                className="no-padding enforce-selector live-provider-selector"
                onChange={this.setLiveProviderType}
                value={session.liveProviderDetail?.providerType || -1}
                options={options}
                id={this.getUniqueId('LIVE_PROVIDER_SELECTOR')}
            />
        );
        if(isPastDated && !isCompleted && isHybridClassroomEnabled) {
            return (
                <SkilltronUI.util.Tooltip
                    message={S.getLocaleText("skillDetailedView.liveModuleItem.pastDateValidation")}
                    position="bottom"
                    ctrCls="tool-tip-icon tooltip-dark disable">
                        {liveProviderSelector}
                </SkilltronUI.util.Tooltip>);
        }
        return liveProviderSelector;
    },

    setLiveProviderType: function (selectedItem) {
        const { session, user } = this.props;
        const selectedProvider = { ...selectedItem };
        let selectedProviderType = selectedProvider.value;
        const isProviderChanged = session.liveProviderDetail.providerType !== selectedProviderType;
        if(!isProviderChanged) {
            return;
        }

        let presenters = session.presenters || [];
        if(selectedProviderType === -1 || selectedProviderType === 0) {
            selectedProviderType = 0;
            presenters = [{
                type: SessionInstructorType.PRIMARY,
                userId: user.userId,
                firstName: user.firstName,
                lastName: user.lastName,
                userName: user.userName,
                email: user.email,
                profilePic: user.userImage
            }];
        }

        session.liveProviderDetail.providerType = selectedProviderType;
        session.liveProviderDetail.toAddGameinarLinkToSession = selectedProviderType !== 0;
        session.presenters = presenters;


        if (selectedProviderType !== 0) {
            this.setDefaultPresenter();
        } else {
            this.props.onSessionUpdate(session);
            this.props.onInvalidSessionChange(null, session.moduleSessionRecordId);
            this.setState({});
        }
    },

    setDefaultPresenter: function () {
        const { user, session, liveProviders } = this.props;
        const selectedPresenter = {
            userId: user.userId,
            firstName: user.firstName,
            lastName: user.lastName,
            userName: user.userName,
            email: user.email,
            profilePic: user.userImage,
        };
        const isDelegatedMsSession = session.isDelegatedMsSession();
        if (isDelegatedMsSession || session.isGMeetSession()) {
            const sessionRecord = session;
            if (isDelegatedMsSession) {
                const delegatedMsTeams = liveProviders.find(function (provider) {
                    return provider.partnerId === Skilltron.model.MOOCPartners.Partners.MS_TEAMS_D;
                });
                if (delegatedMsTeams) {
                    const partnerMetaData = JSON.parse(delegatedMsTeams.partnerMeta);
                    sessionRecord.autoRecord = partnerMetaData.autoRecord;
                    this.props.onSessionUpdate(sessionRecord);
                    this.setState({});
                }
            }
            this.setState({
                selectedPresenter: selectedPresenter,
                isDefaultPresenter: true
            }, () => {
                this.authenticateProvider(this.props.batch)
            });
        } else {
            this.checkPresenterCanCreateMeetingAndSet(selectedPresenter, true);
        }
    },

    openPresenterSelection: function (view) {
        this.setState({
            presenterSelectionView: view
        });
    },

    hidePresenterSelection: function () {
        const { session } = this.props;
        this.setState({
            presenterSelectionView: null,
            unavailableInstructorIds: []
        }, function () {
            this.props.onSessionUpdate(session);
        });
    },

    getLogoClsForProvider: function (providerType = 0) {
        if(providerType && providerType > 0) {
            return Skilltron.model.MOOCPartners.PartnerLogos[providerType];
        }
        return "Images/physical.png";
    },

    getStartButton: function (session, disabledCls, disableStartSessionCls, deliverButtonText) {
        const appIcon = this.getLogoClsForProvider(session.liveProviderDetail?.providerType);
        return (
            <div key="userInputReq" className={"item-row {0} {1}".format(disabledCls, disableStartSessionCls)}>
                <span className={"wrapper"} onClick={this.startSession.bind(this, session)}>
                    <img className="premium-points-icon" src={appIcon}/>
                    <div className="text">{deliverButtonText}</div>
                </span>
            </div>)
    },

    isValidToCreateGameinarSession: function (session) {
        return (session.sessionName
            && session.sessionEndDate
            && session.sessionStartDate
            && (moment(session.sessionEndDate) > moment(session.sessionStartDate)))
    },

    updateGameinarSettings: function () {
        var sessionRecord = this.props.session;
        if (!sessionRecord.liveProviderDetail) {
            sessionRecord.liveProviderDetail = {
                toAddGameinarLinkToSession: false
            };
        }
        sessionRecord.liveProviderDetail.providerType = Skilltron.model.MOOCPartners.Partners.DISPRZ_LIVE_V2;
        sessionRecord.liveProviderDetail.toAddGameinarLinkToSession = !sessionRecord.liveProviderDetail.toAddGameinarLinkToSession;
        this.props.onSessionUpdate(sessionRecord);
        this.setState({})
    },

    setNote: function (e) {
        var sessionRecord = this.props.session;
        sessionRecord.additionalNote = e.currentTarget.value;
        this.props.onSessionUpdate(sessionRecord);
        this.setState({});
    },

    setEndDate: function (endDate, isMsd) {
        var sessionRecord = this.props.session;
        sessionRecord.sessionEndDate = endDate;
        this.props.onSessionUpdate(sessionRecord, false, true);
        if(isMsd) {
            this.validateSessionTimings(sessionRecord);
        }
        this.setState({});
    },

    validateSessionTimings: function (session) {
        let isValidSession = true;
        // Valid MsD session start date and end date is same day for started sessions.
        const isMsDSessionStarted = moment(session.sessionStartDate).isBefore(moment());
        const scheduledStartDate = this.props.scheduledSessions.find(a => a.moduleSessionRecordId == session.moduleSessionRecordId)?.sessionStartDate;
        const scheduledEndDate = this.props.scheduledSessions.find(a => a.moduleSessionRecordId == session.moduleSessionRecordId)?.sessionEndDate;
        const isSessionEdited = (!moment(session.sessionStartDate).isSame(scheduledStartDate)) || (!moment(session.sessionEndDate).isSame(scheduledEndDate));
        
        if(isMsDSessionStarted && isSessionEdited) {
            const isSameStartDay = moment(session.sessionStartDate).isSame(scheduledStartDate, 'day');
            const isSameEndDay = moment(session.sessionEndDate).isSame(scheduledStartDate, 'day');
            isValidSession = (!isSameStartDay) || (!isSameEndDay)  ? false : true;
        }
        let toDisableSave = !isValidSession ? true : false;
        this.props.editSaveSessionState(toDisableSave); // Disable the save btn
        
    },

    setStartDate: function (startDate, isMsd) {
        var sessionRecord = this.props.session;
        sessionRecord.sessionStartDate = startDate;
        if (sessionRecord.sessionEndDate === "" || !(moment(sessionRecord.sessionEndDate) > moment(startDate))) {
            sessionRecord.sessionEndDate = moment(startDate).add(15, 'minutes');
        }
        this.props.onSessionUpdate(sessionRecord, false, true);

        if(isMsd) {
            this.validateSessionTimings(sessionRecord);
        }
        this.setState({});
    },

    deleteSession: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        ctrCls={"delete-session"}
                        onSubmit={this.deleteGameinarSession}
                        onCancel={()=> Skilltron.app.AppHelper.hideUserAlert()}
                        messageText={S.getLocaleText("skillDetailedView.liveModuleItem.deleteSessionLabel")}/>
                </SkilltronUI.util.LocalizedOverlay>)
        });
    },

    deleteGameinarSession: function () {
        Skilltron.app.AppHelper.hideUserAlert();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.liveModuleItem.deletingSession")
        });
        const me = this;
        const sessionRecord = this.props.session;
        sessionRecord.liveProviderDetail = { providerType: 0 };
        const deleteSessionOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/sessions/entity/{0}".format(sessionRecord.moduleSessionRecordId)),
            callType: Heuristix.AjaxCaller.MethodTypes.DELETE,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.onSessionUpdate(sessionRecord);
            }
        });
        deleteSessionOperation.submitRequest();
    },

    updateSessionName: function (e) {
        var sessionRecord = this.props.session;
        sessionRecord.sessionName = e.currentTarget.value.trimStart();
        this.props.onSessionUpdate(sessionRecord);
        this.setState({});
    },

    renderSessionName: function (isDisabled) {
        return (
            <div className={`col-xs-3 session-name ${isDisabled ? "disable-edit":""}`}>
                <SkilltronUI.util.RequiredField
                    ctrCls="input-item"
                    labelItem={S.getLocaleText("skillDetailedView.sessionView.sessionName")}
                />
                <div className="session-input">
                    <input
                        type="text"
                        className="input-item batch-name"
                        value={this.props.session.sessionName}
                        onChange={this.updateSessionName}
                        readOnly={isDisabled}
                        data-dz-unique-id={this.getUniqueId('SESSION_NAME')}
                        placeholder={S.getLocaleText('skillDetailedView.sessionView.sessionNamePlaceHolder')}/>
                </div>
            </div>
        );
    },

    renderStartDate: function (isOverlapped, isDisabled) {
        const { session, batch } = this.props;
        const isMS_D = this.isDelegatedMsTeamsSession();
        let minDate = session.liveProviderDetail == null || (session.liveProviderDetail?.providerType > 0 && !isMS_D)
            ? moment() : batch.batchStartDate;
        let isValidStartDate = !session.sessionStartDate
            || moment(session.sessionStartDate).isBetween(batch.batchStartDate, batch.batchEndDate, null, '[)');
        let maxDate = null, isMsDSessionStarted = false;
        if(isMS_D) {
            isMsDSessionStarted = moment(session.sessionStartDate).isBefore(moment());
            const scheduledStartDate = this.props.scheduledSessions.find(a => a.moduleSessionRecordId == session.moduleSessionRecordId)?.sessionStartDate;
            const isSessionEdited = !moment(session.sessionStartDate).isSame(scheduledStartDate);
            if(isMsDSessionStarted) {
                minDate = scheduledStartDate;
                maxDate = moment(scheduledStartDate)?.add(1, 'days');
                if(isSessionEdited) {
                    const isSameDay = moment(session.sessionStartDate).isSame(scheduledStartDate, 'day');
                    isValidStartDate = isSameDay ? true : false;
                }
            }
        }
        return (
            <div className={`col-xs-3 session-name ${isDisabled ? "disable-edit":""}`}>
                <SkilltronUI.util.RequiredField
                    ctrCls="input-item"
                    labelItem={S.getLocaleText("skillDetailedView.sessionView.sessionStart")}
                    invalidMessage = {( isMsDSessionStarted && !isValidStartDate ? S.getLocaleText("skillDetailedView.creation.sessionStartedAlertMsg") : "")}
                />
                <div className="session-input">
                    <SkilltronUI.util.DateTimePicker
                        ctrCls={`registraion-close-date ${(!isValidStartDate || isOverlapped) ? "invalid-date" : ""}`}
                        value={session.sessionStartDate}
                        includeTimeSelection={true}
                        autoClose={false}
                        timeInterval={15 * 60}
                        minDateValue={minDate}
                        maxDateValue={maxDate}
                        onDateChange={(date) => this.setStartDate(date, isMS_D)}
                        disabled={isDisabled}
                        autoOpenOnValidation={false}
                        initialValue={session.sessionStartDate}
                        placeholder={S.getLocaleText('skillDetailedView.sessionView.sessionStartPlaceHolder')}
                        onFocusHandler={this.handleOnFocus}
                        uniqueId={this.getUniqueId('SESSION_START_DATE')}
                    />
                </div>
            </div>
        );
    },

    renderEndDate: function (isOverlapped, isDisabled) {
        const { session, batch } = this.props;
        let minEndDate = moment(session.sessionStartDate).add(15, 'minutes');
        let isValidEndDate = !session.sessionEndDate || moment(session.sessionEndDate).isBetween(batch.batchStartDate, batch.batchEndDate, null, '(]');
        const isMS_D = this.isDelegatedMsTeamsSession();
        let maxDate;
        let isMsDSessionStarted = false;
        
        if(isMS_D) {
            isMsDSessionStarted = moment(session.sessionStartDate).isBefore(moment());
            const scheduledEndDate = this.props.scheduledSessions.find(a => a.moduleSessionRecordId == session.moduleSessionRecordId)?.sessionEndDate;
            const isSessionEdited = !moment(session.sessionEndDate).isSame(scheduledEndDate);
            if(isMsDSessionStarted) {
                minEndDate = scheduledEndDate;
                maxDate = moment(minEndDate).add(1, 'days');
                if(isSessionEdited) {
                    const isSameDay = moment(session.sessionEndDate).isSame(scheduledEndDate, 'day');
                    isValidEndDate = isSameDay ? true : false;
                }
            }
        }

        return (
            <div className={`col-xs-3 session-name ${isDisabled ? "disable-edit":""}`}>
                <SkilltronUI.util.RequiredField
                    ctrCls="input-item"
                    labelItem={S.getLocaleText("skillDetailedView.sessionView.sessionEnd")}
                    invalidMessage = {( isMsDSessionStarted && !isValidEndDate ? S.getLocaleText("skillDetailedView.creation.sessionStartedAlertMsg") : "")}
                />
                <div className="session-input">
                    <SkilltronUI.util.DateTimePicker
                        ctrCls={`registraion-close-date ${(!isValidEndDate || isOverlapped) ? "invalid-date" : ""}`}
                        key={session.sessionStartDate}
                        value={session.sessionEndDate}
                        includeTimeSelection={true}
                        autoClose={false}
                        timeInterval={15 * 60}
                        minDateValue={minEndDate}
                        maxDateValue={maxDate}
                        onDateChange={(date) => this.setEndDate(date, isMS_D)}
                        disabled={isDisabled}
                        autoOpenOnValidation={false}
                        initialValue={session.sessionEndDate}
                        placeholder={S.getLocaleText('skillDetailedView.sessionView.sessionEndPlaceHolder')}
                        onFocusHandler={this.handleOnFocus}
                        uniqueId={this.getUniqueId('SESSION_END_DATE')}
                    />
                </div>
            </div>
        );
    },

    renderLiveProvider(isDisabled) {
        const isLiveProviderCreated = this.isLiveProviderCreated();

        return (
            <div className={`col-xs-3 live-detail session-name ${isLiveProviderCreated ? "session-created" : ""} ${isDisabled ? "disable-edit":""}`}>
                <div className="required-field input-item">
                    <div className="input-label-item inline-block">
                        {S.getLocaleText("skillDetailedView.sessionView.meetType")}
                    </div>
                </div>
                {this.getLiveSessionDetail()}
            </div>
        );
    },

    isPresenterValidationNeeded() {
        const { session, user, isLastChildOfRecurring, isDelivered } = this.props;
        const isRecurringOrParent = !isLastChildOfRecurring && this.isRecurringOrParent();
        const isGameinarSession = this.isGameinarSession();
        return !isRecurringOrParent && user.isHybridClassroomEnabled()
            && (isGameinarSession
                    ? isDelivered
                    : session.liveProviderDetail?.providerType > 0)
    },

    getInstructors() {
        const { session } = this.props;
        const presenters = session.presenters || [];
        let primaryInstructor, secondaryInstructor;
        for (const presenter of presenters) {
            if (presenter.type === SessionInstructorType.PRIMARY) {
                primaryInstructor = presenter;
            } else {
                secondaryInstructor = presenter;
            }
        }
        return { primaryInstructor, secondaryInstructor };
    },

    removeSecondaryInstructor(e) {
        e.stopPropagation();
        const { session } = this.props;
        const presenters = session.presenters.filter(presenter => presenter.type !== SessionInstructorType.SECONDARY);
        session.presenters = presenters;
        this.props.onSessionUpdate(session);
        this.setState({});
    },

    renderPresenters() {
        const { user, session, canEdit, isDelivered, conflictUserIds, onConflictClick } = this.props;
        const { isMeHaveCreateMeetingPermission } = this.state;
        const { creator, isRecurring } = session;
        const isPresenterValidationNeeded = this.isPresenterValidationNeeded();
        let { primaryInstructor, secondaryInstructor } = this.getInstructors();
        const providerType = session.liveProviderDetail?.providerType ?? 0;
        const isMS_D = this.isDelegatedMsTeamsSession();
        const meSelected = primaryInstructor?.userId === user.userId || secondaryInstructor?.userId === user.userId;
        const isMePrimaryInstructor  = primaryInstructor?.userId === user.userId;
        const isTrainerConflictDetectionEnabled = user.getPlatformModuleConfiguration().isTrainerConflictDetectionEnabled();
        const isSessionUtilizationEnabled = user.getPlatformModuleConfiguration().isSessionUtilizationEnabled();
        const canSelectInstructor = !isTrainerConflictDetectionEnabled || (session.sessionStartDate && session.sessionEndDate);

        const replaceInstructorIcon = {
            type: 'info',
            position: 'bottom-right',
            tooltip: canSelectInstructor
                ? S.getLocaleText("skillDetailedView.sessionView.replaceDefaultInstructor")
                : S.getLocaleText("skillDetailedView.sessionView.replaceDefaultInstructorDisabled"),
            element: (
                <span onClick={canSelectInstructor ? () => this.openPresenterSelection(this.PresenterSelectionView.Primary) : Utils.emptyFn}
                    data-dz-unique-id={this.getUniqueId('REPLACE_PRIMARY_INSTRUCTOR')}
                >
                    <AppIcon iconCls="replace-icon" isNewIcon={true}/>
                </span>),
        };
        const removeSecondaryInstructorIcon = {
            type: 'failure',
            position: 'bottom-right',
            tooltip: S.getLocaleText("skillDetailedView.sessionView.removeAdditionalInstructor"),
            element: (<span onClick={this.removeSecondaryInstructor} data-dz-unique-id={this.getUniqueId('REMOVE_CO_INSTRUCTOR')}>-</span>),
        };
        const alertIcon = {
            type: 'alert',
            position: 'top-right',
            tooltip: S.getLocaleText("skillDetailedView.liveModuleItem.presenterValidationMsg"),
            element: <AppIcon iconCls="triangle-alert" isNewIcon={true} data-dz-unique-id={this.getUniqueId('ALERT')}/>,
        };
        const conflictIcon = (userId, uniqueId) =>({
            type: 'neutral',
            position: 'top-right',
            tooltip: S.getLocaleText("skillDetailedView.sessionView.conflictInfoMsg"),
            element: <span className="conflict-icon" onClick={() => onConflictClick(userId)}
                data-dz-unique-id={this.getUniqueId(uniqueId)}
            >
                <AppIcon iconCls="icon-calendar" isNewIcon={true}/>
            </span>
        });

        const isRecurringParent = this.isRecurringOrParent();
        const isLiveProviderCreated = this.isLiveProviderCreated();
        const isMeHaveCreateMeetPermission = !isPresenterValidationNeeded || isMeHaveCreateMeetingPermission;
        const sessionCompleted = session.status === Skilltron.model.skill.ClassRoomSession.SessionStatus.COMPLETED;
        const isLiveSessionDelivered = isMS_D ? isDelivered : isLiveProviderCreated;
        const canEditInstructor = canEdit && !sessionCompleted && !isDelivered && !isRecurringParent && !isRecurring &&
            (isPresenterValidationNeeded ? !isLiveSessionDelivered : true);

        const primaryInstructorIcons = primaryInstructor && canEditInstructor ? [replaceInstructorIcon] : [];
        const secondaryInstructorIcons = secondaryInstructor && canEditInstructor ? [replaceInstructorIcon] : [];

        if(conflictUserIds.has(primaryInstructor?.userId)) {
            primaryInstructorIcons.push(conflictIcon(primaryInstructor?.userId, 'PRIMARY_INSTRUCTOR_CONFLICT_ICON'));
        } else if(!isMeHaveCreateMeetPermission) {
            primaryInstructorIcons.push(alertIcon);
        }
        if(conflictUserIds.has(secondaryInstructor?.userId)) {
            secondaryInstructorIcons.push(conflictIcon(secondaryInstructor?.userId, 'CO_INSTRUCTOR_CONFLICT_ICON'));
        }

        const getInstructorLabel = (label, uniqueId) => {
            return (
                <div className="label-text">
                    <label>{label}</label>
                    <SkilltronUI.util.Tooltip
                        message={S.getLocaleText("common.knowMoreClickHere")}
                        position={Skilltron.model.PositionTypes.TOP}
                        ctrCls="tooltip-dark">
                        <div>
                            <AppButton
                                buttonIconCls="icon-info"
                                clickHandler={() => this.props.onInfoClick(providerType)}
                                uniqueId={this.getUniqueId(uniqueId)}
                            />
                        </div>
                    </SkilltronUI.util.Tooltip>
                </div>
            );
        }
        const showAttendanceChip = sessionCompleted && isSessionUtilizationEnabled;
        return (
            <div className="instructor-container child-row">
                <div className="instructor-list">
                    <div className="instructor-badge">
                        {getInstructorLabel(S.getLocaleText("skillDetailedView.sessionView.organizer"), 'ORGANIZER')}
                        <UserBadge
                            uniqueId={this.getUniqueId('ORGANIZER')}
                            ctrCls={meSelected ? "active-badge" : ""}
                            user={creator}
                            tooltipPosition={Skilltron.model.PositionTypes.RIGHT}
                        />
                        {showAttendanceChip && <div className="attendance-chip"></div>}
                    </div>
                    <hr/>
                    <div className="instructor-badge">
                        {getInstructorLabel(S.getLocaleText("skillDetailedView.sessionView.instructor"), 'PRIMARY_INSTRUCTOR')}
                        <UserBadge
                            uniqueId={this.getUniqueId('PRIMARY_INSTRUCTOR')}
                            ctrCls={(canSelectInstructor ? "" : "disable-click") + (isMePrimaryInstructor ? "" : " default-instructor")}
                            user={primaryInstructor}
                            onClick={(primaryInstructor || !canEditInstructor || !canSelectInstructor)
                                ? Utils.emptyFn
                                : () => this.openPresenterSelection(this.PresenterSelectionView.Primary)}
                            icons={primaryInstructorIcons}
                        />
                        {showAttendanceChip &&
                            <div className="attendance-chip">
                                <span>{primaryInstructor.attendance_Percentage}{"%"}</span>
                            </div>}
                    </div>
                    {(((primaryInstructor && canEditInstructor) || secondaryInstructor)) && [
                        <hr key="hr-1"/>,
                        <div className="instructor-badge" key="co-instructor-badge">
                            {getInstructorLabel(S.getLocaleText("skillDetailedView.sessionView.coInstructor"), 'CO_INSTRUCTOR')}
                            <UserBadge
                                uniqueId={this.getUniqueId('CO_INSTRUCTOR')}
                                ctrCls={secondaryInstructor?.userId === user.userId
                                    ? "" : canSelectInstructor ? "additional-instructor" : "disable-click"}
                                user={secondaryInstructor}
                                onClick={(secondaryInstructor || !canEditInstructor || !canSelectInstructor)
                                    ? Utils.emptyFn
                                    : () => this.openPresenterSelection(this.PresenterSelectionView.Secondary)}
                                tooltip={secondaryInstructor ? "" : canSelectInstructor
                                    ? S.getLocaleText("skillDetailedView.sessionView.addAdditionalInstructor")
                                    : S.getLocaleText("skillDetailedView.sessionView.addAdditionalInstructorDisabled")}
                                icons={secondaryInstructor && canEditInstructor ? [removeSecondaryInstructorIcon] : []}
                            />
                            {showAttendanceChip &&
                                <div className="attendance-chip">
                                    <span>{secondaryInstructor.attendance_Percentage}{"%"}</span>
                                </div>}
                        </div>
                    ]}
                </div>
            </div>
        );
    },

    renderAdditionalNote: function(isDisabled) {
        const { session } = this.props;
        return (
            <div className="note">
                <label>
                    {S.getLocaleText("skillDetailedView.sessionView.additionalNotes")}
                </label>
                <textarea
                    className="input-item batch-name"
                    onChange={this.setNote}
                    value={session.additionalNote}
                    disabled={isDisabled}
                    data-dz-unique-id={this.getUniqueId('ADDITIONAL_NOTE')}
                />
            </div>
        );
    },

    renderEditUtilization() {
        const { session, user } = this.props;
        const isSessionUtilizationEnabled = user.getPlatformModuleConfiguration().isSessionUtilizationEnabled();
        const sessionCompleted = session.status === Skilltron.model.skill.ClassRoomSession.SessionStatus.COMPLETED;
        const editUtilization = sessionCompleted && isSessionUtilizationEnabled && session.creator.userId === user.userId;
        if(!editUtilization) return null;

        const handleEditClick = () => {
            this.setState({
                showTrainerUtilization: true,
            });
        };

        const lastUpdatedBy = session.presenters[0]?.updated_By;
        const lastUpdatedOn = session.presenters[0]?.updated_On;
        const formattedLastUpdatedOn = moment.utc(lastUpdatedOn).local().format('D MMM, YYYY [at] h:mm A');

        return (
            <div className="edit-utilization">
                <AppButton
                    buttonLabel={S.getLocaleText("skillDetailedView.sessionView.editUtilization")}
                    buttonCls={"edit-utilization-button"}
                    clickHandler={handleEditClick}
                    disabled={session.presenters == null || session.presenters.length <= 1}
                    uniqueId={this.getUniqueId('EDIT_UTILIZATION')}
                />
                <div className="utilization-info">
                    <span>{S.getLocaleText("common.lastUpdatedBy")} : <b>{lastUpdatedBy}</b></span>
                    <span>{S.getLocaleText("common.modifiedOn")} : <b>{formattedLastUpdatedOn}</b></span>
                </div>
            </div>
        );
    },

    renderRecurringChildInfo() {
        const { session } = this.props;
        const { isRecurring } = session;
        const sessionCompleted = session.status === Skilltron.model.skill.ClassRoomSession.SessionStatus.COMPLETED;
        if(!isRecurring || sessionCompleted) return null;
        return (
            <div className="recurring-session-details">
                <div className="recurring-session-details-icon">
                    <AppIcon iconCls="icon-info-toast" isNewIcon={true}/>
                </div>
                <span>{S.getLocaleText("skillDetailedView.liveModuleItem.recurringSessionDetails")}</span>
            </div>
        );
    },

    render: function () {
        const { batch, user, isSessionOverlapped, index, isDelivered, session } = this.props;
        const { isRecurring } = session;
        const isCompleted = session.status === Skilltron.model.skill.ClassRoomSession.SessionStatus.COMPLETED;
        const isMS_D = this.isDelegatedMsTeamsSession();
        const isDisabled = !batch.canOthersEditThisBatch(user.userId) || (isDelivered && !isMS_D) || isCompleted;
        const isLiveProviderCreated = this.isLiveProviderCreated();

        let toRender = (
            <div key={`session_${index}`} className="session-row" data-dz-unique-id={this.getUniqueId('container')}>
                {this.renderSessionName(isDisabled)}
                {this.renderStartDate(isSessionOverlapped, isDisabled)}
                {this.renderEndDate(isSessionOverlapped, isDisabled)}
                {this.renderLiveProvider(isDisabled)}
                <div className="second-row">
                    {this.renderPresenters()}
                    {this.renderEditUtilization()}
                    {isLiveProviderCreated && !isDelivered && this.isGameinarSession() && this.renderGameinarSessionDetails()}
                    {isRecurring && this.renderRecurringChildInfo()}
                    {this.renderCopySessionLink()}
                    {this.renderRecordingSetting()}
                    {this.renderAdditionalNote(isDisabled)}
                </div>
            </div>
        );

        return (<div className="session-wrapper">
            {toRender}
            {this.renderPresenterSelection()}
            {this.renderTrainerUtilization()}
        </div>);
    },


    handleUtilizationChange: function(e, userId) {
        const value = e.target.value || 0;
        const newValue = parseInt(value);
        if(newValue > 100 || newValue < 0) {
            return;
        }
        const { session } = this.props;
        const otherPresenters = session.presenters.filter(p => p.userId !== userId);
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

    onUtilizationSubmit: function(session) {
        this.setState({
            showTrainerUtilization: false
        }, () => {
            const { trainerUtilization } = this.state;
            const { user } = this.props;
            Skilltron.app.AppHelper.showLoadingMask({
                message: S.getLocaleText("common.saveInProgress")
            });
            const attendanceData = Object.keys(trainerUtilization).map((key)=> {
                return {
                    UserId: key,
                    Attendance_Percentage: trainerUtilization[key]
                }
            });
            new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateSessionInstructorAttendance/{0}".format(session.moduleSessionRecordId)),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(attendanceData),
                callback: (response) => {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    session.presenters.forEach(presenter => {
                        presenter.attendance_Percentage = trainerUtilization[presenter.userId];
                        presenter.updated_By = user.firstName + " " + user.lastName;
                        presenter.updated_On = new Date().toISOString();
                    });
                    this.props.onSessionUpdate(session, true);
                }
            }).submitRequest();
        });
    },

    renderTrainerUtilization: function() {
        if (!this.state.showTrainerUtilization) {
            return null;
        }
        const { session } = this.props;
        const { trainerUtilization } = this.state;

        const onSubmit = () => {
            this.onUtilizationSubmit(session);
        }

        const onClose = () => {
            this.setState({
                showTrainerUtilization: false
            });
        }

        return (
            <TrainerUtilizationDialog
                isVisible={true}
                selectedSession={session}
                trainerUtilization={trainerUtilization}
                onUtilizationChange={this.handleUtilizationChange}
                onSubmit={onSubmit}
                onClose={onClose}
            />
        );
    },
    //ILT Access control
    hasGameinarEditAccess: function () {
        return this.props.user.canAddClassroomBatch() || this.props.user.canAddClassroomModules() || this.props.user.canDeliverClassroomModules();
    },
});

const mapStateToProps = (state) => {
    return {
        ...{ gameinar: state.GameinarReducer }
    }
}

const mapDispatchToProps = (dispatch) => {
    return {
        sessionStart: (payload) => dispatch({type: JOIN_SESSION, payload}),
        maximizeSession: () => dispatch({type: MAXIMIZE_SESSION}),
        continueTogameinar: () => dispatch({type: CONTINUE_TO_GAMEINAR})
    }
}

SkilltronUI.view.skilldetail.ClassroomBatchSession = connect(mapStateToProps, mapDispatchToProps)(ClassroomBatchSession);
