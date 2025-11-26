import {setRefreshModule} from "../../../../redux/actions/module/ModuleActions";
import {setRefreshSkill} from "../../../../redux/actions/skill/SkillActions";
import {connect} from "react-redux";
import ViewAttachmentModal from "./ViewAttachmentModal";
import FloatingMessageBox from '../../../../components/FloatingMessageBox';
import InfoIconTooltip from "../../../../components/InfoIconTooltip";
import { isNilOrEmpty } from "../../../../helpers/CommonHelper";
import CorporateUserConfirmationAlertV2 from "../../../../components/CorporateUserConfirmationAlertV2";
import Toast from "../../../../components/Toast";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

const Tabs = {
    CREATE: 1,
    SETTINGS: 2,
};
const ClassroomBatchDetailView = React.createClass({
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        moduleData: React.PropTypes.object,
        batchData: React.PropTypes.object,
        canEdit: React.PropTypes.bool,
        onBatchUpdate: React.PropTypes.func,
        onBack: React.PropTypes.func,
        onInvite: React.PropTypes.func,
        onStatusUpdate: React.PropTypes.func,
        onBatchReload: React.PropTypes.func,
        onSaveBatch: React.PropTypes.func,
        updateBatchKey: React.PropTypes.number,
        moduleBatches: React.PropTypes.array,
        toggleBackDatedBatchInviteToast: React.PropTypes.func,
        programCategoryId: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            canEdit: false,
            onBatchUpdate: Utils.emptyFn,
            onBack: Utils.emptyFn,
            onInvite: Utils.emptyFn,
            onStatusUpdate: Utils.emptyFn,
            toggleBackDatedBatchInviteToast: Utils.emptyFn
        };
    },

    getInitialState: function () {
        var batch = new Skilltron.model.skill.ModuleBatch(this.props.batchData);
        batch.isNew = this.props.batchData.isNew;

        var batchMirror = new Skilltron.model.skill.ModuleBatch(this.props.batchData);
        batchMirror.batchInstructors = batch.batchInstructors.map(function (instructor) {
            return Object.assign({}, instructor);
        });
        const platformConfig = this.props.user.getPlatformModuleConfiguration();
        return {
            batchData: batch,
            batchMirror: batchMirror,
            showAttachmentsList: false,
            attachmentFiles: [],
            attachmentSelector: null,
            showMovingMessage: false,
            isUploading: false,
            linkSessionAttendanceToGameinar: this.props.user.isGameinarWidgetEnabled(),
            showPublishConfirmation: false,
            usersUpdateKey: new Date().valueOf(),
            showAdditionalSettingPopup: false,
            currentTab: Tabs.CREATE, // 1- Create, 2-Settings
            moocPartners: [],
            batchCapacityError: "",
            waitlistCapacityError: "",
            disableWaitlistError: "",
            sessionViewState: 1,
            uiSessionRefreshKey: new Date().valueOf(),
            canEditBatchName: !platformConfig.isAutoBatchNameRuleEnabled(),
            batchNameRefreshKey: new Date().valueOf(),
            scheduledSessions: []
        };
    },

    componentDidMount: function () {
        this.getHybridMoocPartners();
        if(this.props.batchData.iltBatchSessionsCount > 0)
            this.getBatchSessionDetails();
    },
    componentWillReceiveProps: function (nextProps) {
        var me = this;
        if (this.props.updateBatchKey != nextProps.updateBatchKey) {
            var batch = new Skilltron.model.skill.ModuleBatch(nextProps.batchData);
            this.setState({
                batchData: batch,
                batchMirror: new Skilltron.model.skill.ModuleBatch(batch),
                usersUpdateKey: new Date().valueOf()
            });
        }
        if (this.props.uiUpdateSessionKey != nextProps.uiUpdateSessionKey) {
            this.getBatchSessionDetails(true);
        }
    },

    getHybridMoocPartners: function() {
        var me = this;
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(function (allMoocPartners) {
            var moocPartners = allMoocPartners.filter(function (partner) {
                return me.props.moduleData.isPartnerApplicableForModule(partner.partnerId);
            }, me);
            me.setState({
                moocPartners: moocPartners
            });
        });
    },

    getBatchSessionDetails: function(refreshSession){
        var me = this;
        !refreshSession && Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.fetchingSessionDetail")
        });
        var getBatchSessions = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/{0}/batches/{1}/sessions".format(this.props.moduleData.moduleId, this.props.batchData.batchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                let result = JSON.parse(data);
                let batchSessions = (result || []).map(function (session) {
                    return new Skilltron.model.skill.ClassRoomSession(session);
                });

                if(batchSessions.length)
                {
                    // Create a new instance with the same data
                    let scheduledSessions = batchSessions.map(function(session) {
                        return new Skilltron.model.skill.ClassRoomSession(session);
                    });
                    let batchDataWithSessions = me.state.batchData;
                    batchDataWithSessions.iltBatchSessions = batchSessions;
                    batchDataWithSessions.iltBatchSessionsCount = refreshSession ? batchSessions?.length : batchDataWithSessions.iltBatchSessionsCount;
                    let batchMirror = new Skilltron.model.skill.ModuleBatch(batchDataWithSessions);
                    me.setState({
                        batchData: batchDataWithSessions,
                        scheduledSessions: scheduledSessions,
                        batchMirror: batchMirror,
                        uiSessionRefreshKey: refreshSession ? new Date().valueOf() : me.state.uiSessionRefreshKey
                    })
                }
            }
        });
        getBatchSessions.submitRequest();
    },

    canEditOthersBatch: function () {
        return this.state.batchData.canOthersEditThisBatch(this.props.user.userId);
    },

    getBatchParticipantsWithoutFilter: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("courseManagementView.batchDetails.fetchingbatchdetail")
        });
        var me = this;
        var getParticipantsListOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getBatchParticipantList?batchId={0}&moduleId={1}".format(this.state.batchData.batchId, this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var responseData = JSON.parse(data);
                var participantsList = responseData.participantsList.map(function (participant) {
                    return new Skilltron.model.skill.ClassRoomParticipant(participant);
                });
                var batchInstructors = responseData.batchInstructors.map(function (instructor) {
                    return new Skilltron.model.skill.ClassRoomParticipant(instructor);
                });
                var batch = me.state.batchData;
                batch.batchParticipants = participantsList;
                batch.batchInstructors = batchInstructors;
                batch.attachments = responseData.attachments;
                var batchMirror = new Skilltron.model.skill.ModuleBatch(me.state.batchMirror);
                batchMirror.batchParticipants = participantsList;
                batchMirror.batchInstructors = batchInstructors.map(function (instructor) {
                    return Object.assign({}, instructor);
                });
                batchMirror.isNew = batch.isNew;
                me.setState({
                    batchData: batch,
                    batchMirror: batchMirror,
                    usersUpdateKey: new Date().valueOf()
                });
            }
        });
        getParticipantsListOperation.submitRequest();
    },

    render: function () {
        var batchDetail = "", capacityManagement = "";
        var batchUsers = "";
        var containerCls = "";
        if (this.state.currentTab === Tabs.CREATE) {
            if (this.state.batchData.isBatchIsNominationBatch()) {
                batchDetail = this.renderNominationBatchDetail();
            }
            else {
                batchDetail = this.renderRegularBatchDetail();
            }
            batchUsers = <div className={"skill-details-ctr batch-users-container"}>
                <SkilltronUI.view.skilldetail.ClassroomBatchUsersView
                    uiUpdateKey={this.state.usersUpdateKey}
                    batchData={this.state.batchData}
                    loadingState={this.state.usersLoadingState}
                    onUserSelection={this.checkAndSaveBatch}
                    canEdit={this.hasEditBatchDetailsAccess()}
                    moduleData={this.props.moduleData}
                    userContext={this.props.userContext}
                    onBatchUpdate={this.updateSelectedBatch}
                    user={this.props.user}
                    onBatchReload={this.props.onBatchReload}
                    moduleBatches={this.props.moduleBatches}
                    toggleBackDatedBatchInviteToast={this.props.toggleBackDatedBatchInviteToast}
                    programCategoryId={this.props.programCategoryId}/>
            </div>
        } else {
            capacityManagement = this.renderEnrollmentManagement();
            containerCls = " settings-tab-container"
        }

        return (
            <div className={"col-xs-12 full-height batch-creation-view"}>
                <AppButton buttonIconCls={"icon-wrong"} buttonCls={"back-button-container close-icon"}
                                                        clickHandler={this.props.onBack}/>
                <div className="scrollable-container">
                    <Scrollbars>
                        {this.renderTabs()}
                        <div className={"batch-info-container {0}".format(containerCls)}>
                            {batchDetail}
                            {capacityManagement}
                        </div>
                        {batchUsers}
                    </Scrollbars>
                </div>
                {this.renderBatchActionButtons()}
                {this.renderAttachmentsList()}
                {this.state.showPublishConfirmation && this.renderBatchActionConfirmation()}
            </div>
        )
    },

    renderTabs: function () {
        var tabs = [
            {
                iconCls: "",
                ctrCls: "",
                name: S.getLocaleText("common.createButton"),
                active: (this.state.currentTab === Tabs.CREATE),
                data: Tabs.CREATE
            }
        ];
        if (!this.state.batchData.isBatchIsNominationBatch()) {
            tabs.push({
                iconCls: "",
                ctrCls: "",
                name: S.getLocaleText("common.settings"),
                active: (this.state.currentTab === Tabs.SETTINGS),
                data: Tabs.SETTINGS
            });
        }
        return <div className="tab-cover" key={this.props.uiUpdateKey}>
            <TabbedComponent
                key={this.state.currentTab}
                ctrCls="col-xs-12 classroom-sessions-tabs new-tabs-container left-tab-switch"
                tabs={tabs}
                onTabSelection={this.changeTab}/>
        </div>
    },

    changeTab: function (tabNumber) {
        this.setState({
            currentTab: tabNumber
        })
    },

    renderBatchActionButtons: function () {
        var buttons = [], toRender = "";
        var userCanUpdateBatch = this.state.batchData.canOthersEditThisBatch(this.props.user.userId);
        if (!this.state.batchData.isCompleted() && this.hasEditBatchDetailsAccess()) {
            if (!this.canSaveBatch()) {
                buttons.push(
                    <AppButton
                        key="closeButton"
                        buttonLabel={"common.closeButton"}
                        buttonCls="secondary-button capacity-save"
                        disabled={this.canSaveBatch()}
                        buttonIconCls="icon-save"
                        clickHandler={this.props.onBack}/>);
            }
            if (this.props.moduleData.discoverabilityData.isSelfEnrollmentAllowed && this.state.batchData.isPublished()) {
                var inviteBtnCls = this.state.batchData.isBatchIsNominationBatch() ? "" : "normal-batch-invite";
                buttons.push(
                    <AppButton
                        key="inviteButton"
                        buttonLabel={"{0} / {1} {2}".format(S.getLocaleText("skillDetailedView.creation.inviteLabel"), S.getLocaleText("skillDetailedView.creation.reInviteLabel"), S.getLocaleText("common.learners"))}
                        buttonCls={"classroom-main-btn capacity-save {0}".format(inviteBtnCls)}
                        clickHandler={this.showInviteOptions}/>)
            }
            if (this.props.moduleData.canUserEditThisModule(this.props.user.userId)) {
                if (!this.state.batchData.isPublished()) {
                    var batchesWithInvalidSessions = this.state.batchData.getInvalidSessions();
                    if (this.props.canEdit || this.props.user.canAddClassroomBatch()) {
                        buttons.push(
                            <AppButton
                                key="publishButton"
                                buttonLabel="moduleDetailedView.modulepublish.publishButton"
                                buttonCls="classroom-main-btn "
                                disabled={batchesWithInvalidSessions.length > 0
                                    || !this.isValidBatchToPublish() || this.canSaveBatch()}
                                buttonIconCls="icon-okay"
                                clickHandler={this.showPublishConfirmation}/>)
                    }
                }
                if ((this.props.canEdit || this.props.user.canAddClassroomBatch()) && userCanUpdateBatch) {
                    const anySessionWithInvalidDate = this.anyInvalidSession();
                    const toolTipText = (anySessionWithInvalidDate) ? S.getLocaleText("skillDetailedView.creation.sessionInvalidToolTip") : "";
                    let saveBtn = (
                        <AppButton
                            key="saveButton"
                            buttonLabel={"common.saveButton"}
                            buttonCls="classroom-main-btn capacity-save"
                            buttonIconCls="icon-save"
                            disabled={!this.canSaveBatch() || anySessionWithInvalidDate}
                            clickHandler={this.createBatches}/>);
                    if(toolTipText){
                        saveBtn = (
                            <SkilltronUI.util.Tooltip
                                key="saveButtonTooltip"
                                message={toolTipText}
                                position={"top"}
                                ctrCls={"btn-tool-tip"}
                            >
                                {saveBtn}
                            </SkilltronUI.util.Tooltip>)
                    }
                    buttons.push(saveBtn);
                }
            }
            toRender = <div className={"action-buttons-container"}>
                {buttons}
            </div>
        }
        return toRender;
    },

    isValidBatchToPublish: function () {
        const { isNominationBatchValid, isStandardBatchValid } = this.validateBatch();
        const needInstructor = this.state.batchData.iltBatchSessions?.some(session => !session.presenters || session.presenters.length === 0);
        return (isNominationBatchValid || (isStandardBatchValid && !needInstructor));
    },

    validateBatch: function() {
        const { batchData, canEditBatchName } = this.state;
        const isNominationBatch = batchData.isBatchIsNominationBatch();
        const isBatchNameValid = batchData.batchName.trim() !== "" || !canEditBatchName;
        const isRegistrationClosingDateValid = batchData.registrationClosingDate !== "";
        const isBatchStartAndEndDateValid = batchData.batchStartDate !== "" && batchData.batchEndDate !== "";

        const isNominationBatchValid = isNominationBatch && isBatchNameValid && isRegistrationClosingDateValid;
        const isStandardBatchValid = isBatchNameValid && isBatchStartAndEndDateValid;
        return {
            isNominationBatchValid,
            isStandardBatchValid
        }
    },

    renderBatchActionConfirmation: function () {
        const { batchData } = this.state;
        if (batchData.iltBatchSessions?.length === 0 && !batchData.isBatchIsNominationBatch()) {
            return this.renderAlertOnPublishWithoutSession();
        }

        return <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay batch-status-update-overlay"}>
            <SkilltronUI.util.CorporateUserConfirmationAlert
                ctrCls={"batch-operation-confirmation"}
                messageText={S.getLocaleText("skillDetailedView.creation.batchPubishConfirmationMsg")}
                noButtonText={S.getLocaleText("common.cancelButton")}
                yesButtonText={S.getLocaleText("common.proceed")}
                onCancel={this.hidePublishConfirmation}
                onSubmit={() => this.updateBatchStatus()}/>
        </SkilltronUI.util.LocalizedOverlay>;
    },

    setSessionViewState (value = 1, refresh = false) {
        this.setState((prevState) => ({
            sessionViewState: value,
            showPublishConfirmation: false,
            usersUpdateKey: refresh ? new Date().valueOf() : prevState.usersUpdateKey
        }));
    },

    showPublishConfirmation: function () {
        this.setState({
            showPublishConfirmation: true
        });
    },

    hidePublishConfirmation: function () {
        this.setState({
            showPublishConfirmation: false
        });
    },

    updateBatchStatus: function (addInstructor = false) {
        this.hidePublishConfirmation();
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("courseManagementView.batchDetails.updatingBatchStatus")
        });
        var me = this;
        const { moduleData, user } = this.props;
        const { batchData} = this.state;
        if(addInstructor) {
            const newInstructor = new Skilltron.model.skill.ClassRoomParticipant({
                moduleId: moduleData.moduleId,
                batchId: batchData.batchId,
                userName: user.userName,
                userId: user.userId
            })
            batchData.batchInstructors = [...(batchData.batchInstructors || []),newInstructor]
        }
        const moduleBatch = batchData;
        var updateBatchStateRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/updateBatchStatus"),
            parameterString: JSON.stringify({
                batchIds: [this.state.batchData.batchId],
                moduleId: this.props.moduleData.moduleId,
                cancellationReason: this.state.cancellationReason,
                state: Skilltron.model.skill.SkillModule.States.PUBLISHED
            }),
            canHideLoadingMask: false,
            callback: function (data) {
                me.clearCacheOnSkillAndModuleListScreen();
                const isSavingWithoutSession = moduleBatch.iltBatchSessions?.length === 0 && !moduleBatch?.isBatchIsNominationBatch();
                !isSavingWithoutSession && Skilltron.app.AppHelper.hideLoadingMask();
                moduleBatch.batchStatus = Skilltron.model.skill.SkillModule.States.PUBLISHED;
                var batchMirror = new Skilltron.model.skill.ModuleBatch(moduleBatch);
                batchMirror.isNew = moduleBatch.isNew;
                batchMirror.batchInstructors = batchMirror.batchInstructors.map(function (instructor) {
                    return Object.assign({}, instructor);
                });
                me.setState({
                    batchData: moduleBatch,
                    batchMirror: batchMirror,
                    updateKey: new Date().valueOf(),
                    usersUpdateKey: new Date().valueOf()
                }, function () {
                    me.props.onStatusUpdate(moduleBatch);
                    Skilltron.app.AppHelper.showToast({
                        toastText: S.getLocaleText("skillDetailedView.creation.publishToastMsg").format(moduleBatch.batchName),
                        toastType: Toast.Type.SUCCESS
                    });
                });
            }
        });
        updateBatchStateRequest.submitRequest();
    },

    showInviteOptions: function () {
        this.props.onInvite(this.state.batchData);
    },

    renderAttachmentsList: function () {
        var toRender = "";
        if (this.state.showAttachmentsList) {
            const isBatchCompleted = this.state.batchData.batchStatus === Skilltron.model.skill.SkillModule.States.COMPLETED || false;
            toRender = <div className={"setting-overlay attachment-overlay"}>
                <ViewAttachmentModal
                    localAttachments={this.state.batchData.attachments}
                    fetchAttachments={!this.state.batchData.isNew}
                    user={this.props.user}
                    attachmentContextId={this.state.batchData.batchId}
                    onAttachmentDelete={this.removeAttachment}
                    onClose={this.hideAttachmentsList}
                    contextType={Skilltron.model.FileAttachment.ContextTypes.BATCH_ATTACHMENT}
                    isBatchCompleted={isBatchCompleted}/>
            </div>
        }
        return toRender;
    },

    removeAttachment: function (attachments) {
        var batchData = this.state.batchData;
        batchData.attachments = attachments;
        this.setState({
            batchData: batchData
        });
    },

    getVenueOptions: function () {
        return Skilltron.model.skill.SkillModule.venueList.map(function (venue, index) {
            return {label: venue, value: index + 1};
        });
    },

    renderVenueSelector: function () {
        var batch = this.state.batchData;
        var venueOptions = this.getVenueOptions();
        var selectedVenueRecord = venueOptions.find(function (venue) {
            return venue.label.toLowerCase() === (batch.venue?.toLowerCase() ?? '');
        });
        var selectedVenue = selectedVenueRecord ? selectedVenueRecord.value : 0;

        return <div className={"col-xs-6 no-padding input-part"}>
            <div className={"input-label-item dates"}>
                {S.getLocaleText("skillDetailedView.creation.classRoomModuleVenueField")}
            </div>
            <SelectControl
                key={new Date().valueOf()}
                value={selectedVenue}
                ctrCls="col-xs-12 type-selector"
                clearable={false}
                searchable={true}
                onChange={this.onVenueSelection}
                options={venueOptions}/>
        </div>;
    },

    renderVenue: function () {
        var batchData = this.state.batchData;
        var toRender = "";
        if (Skilltron.model.skill.SkillModule.venueList.length > 0) {
            toRender = this.renderVenueSelector();
        } else {
            toRender = <div className={"col-xs-6 no-padding input-part"}>
                <div className={"input-label-item dates"}>
                    {S.getLocaleText("skillDetailedView.creation.classRoomModuleVenueField")}
                </div>
                <input
                    type={"text"}
                    placeholder={S.getLocaleText("skillDetailedView.creation.venuePlaceholder")}
                    className="col-xs-12 no-right-padding input-box venue"
                    onChange={this.onVenueChange}
                    value={batchData.venue}/>
            </div>
        }
        return toRender;
    },

    renderRegularBatchDetail: function () {
        var batchData = this.state.batchData;
        var userCanEdit = this.props.moduleData.canUserEditThisModule(this.props.user.userId);
        var disableCls = (userCanEdit && !batchData.isCompleted() && this.canEditOthersBatch() && this.hasEditBatchDetailsAccess())
            ? ""
            : "disable-edit";

        return (
        <div className={"col-xs-12 no-padding batch-detail-section"}>
            {this.getPIIAlert()}
            <div className={"section-heading"}>
                {S.getLocaleText("skillDetailedView.creation.batchDetail")}
            </div>
            <div className={"col-xs-12 noleft-padding batch-information-container data-input-form"}>
                <div className={"full-width input-row name-attachment-row " + disableCls}>
                    <SkilltronUI.util.ExpandingTextArea
                        key={this.state.batchNameRefreshKey}
                        ref={"batchName"}
                        rows="1"
                        maxCharacter={150}
                        ctrCls="half-width col-xs-6 no-padding input-box batch-name input-item"
                        onChange={this.onBatchNameChange}
                        placeholder={S.getLocaleText("skillDetailedView.creation.batchNamePlaceholder")}
                        labelItem={S.getLocaleText("skillDetailedView.creation.batchNameLabel")}
                        isRequired={true}
                        value={batchData.batchName}
                        isDisabled={!this.state.canEditBatchName}
                        icon={this.renderBatchNameInfo()}/>
                    {this.renderAttachments()}
                </div>
                <div className={"full-width input-row module-dates"}>
                    <div className="half-width no-padding">
                        <div className={"col-xs-6 no-padding " + disableCls}>
                            <SkilltronUI.util.RequiredField
                                ctrCls="input-item"
                                labelItem={S.getLocaleText("skillDetailedView.creation.fromStartDateLabel")}
                            >
                                <SkilltronUI.util.DateTimePicker
                                    ctrCls="col-xs-12 no-padding"
                                    value={batchData.batchStartDate}
                                    includeTimeSelection={true}
                                    timeInterval={(15 * 60)}
                                    onDateChange={this.onBatchStartDateChange}
                                    autoOpenOnValidation={false}
                                    initialValue={batchData.batchStartDate}
                                    placeholder={S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionStartPlaceHolder")}/>
                            </SkilltronUI.util.RequiredField>
                        </div>
                        <div className={"col-xs-6 no-right-padding " + disableCls}>
                            <SkilltronUI.util.RequiredField
                                ctrCls="input-item"
                                labelItem={S.getLocaleText("skillDetailedView.creation.toEndDateLabel")}
                            >
                                <SkilltronUI.util.DateTimePicker
                                    ctrCls="col-xs-12 no-padding"
                                    key={batchData.batchStartDate}
                                    value={batchData.batchEndDate}
                                    includeTimeSelection={true}
                                    timeInterval={(15 * 60)}
                                    autoOpenOnValidation={false}
                                    disabled={batchData.batchStartDate === ""}
                                    minDateValue={moment(batchData.batchStartDate).add(15, 'minutes')}
                                    onDateChange={this.onBatchEndDateChange}
                                    initialValue={batchData.batchEndDate}
                                    placeholder={S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionEndPlaceHolder")}/>
                            </SkilltronUI.util.RequiredField>
                        </div>
                    </div>
                    <div className={"half-width no-padding session-button {0}".format(userCanEdit ? "" : disableCls)}>
                        <SkilltronUI.view.skilldetail.ClassroomBatchSessions
                            ref="classroomBatchSessions"
                            uiSessionRefreshKey={this.state.uiSessionRefreshKey}
                            batchData={batchData}
                            canEdit={this.hasEditBatchDetailsAccess()}
                            liveProviders={this.state.moocPartners}
                            moduleData={this.props.moduleData}
                            user={this.props.user}
                            isInReadOnlyMode={batchData.isCompleted() || !userCanEdit}
                            userContext={this.props.userContext}
                            onSessionUpdate={this.updateSelectedBatch}
                            batchMirror={this.state.batchMirror}
                            onSave={this.createBatches}
                            moduleBatches = {this.props.moduleBatches}
                            viewState={this.state.sessionViewState}
                            onBack={() => this.setSessionViewState(1, true)}
                            onInstructorUpdate={this.updateInstructor}
                            scheduledSessions={this.state.scheduledSessions}
                        />
                    </div>
                </div>
                <div className={"venue-container input-row " + disableCls}>
                    <div className={"half-width input-part"}>
                        {this.renderVenue()}
                        <div className={"col-xs-6 no-right-padding input-part"}>
                            <div className={"input-label-item "}>
                                {S.getLocaleText("skilldetailedView.creation.classroommodulecostlabel")}
                            </div>
                            <SkilltronUI.util.ActionInput
                                key={batchData.batchId}
                                ctrCls="col-xs-6 input-box capacity-input"
                                allowDecimal={true}
                                value={batchData.costperlearner}
                                onChange={this.onCostChange}
                                allowOnlyNumbers={true}
                            />
                        </div>
                    </div>
                    {this.props.user.isGoogleApiEnabled() &&
                        <SkilltronUI.util.GooglePlaceSearch
                            onPlaceSelection={this.setLocation}
                            currentPlace={this.state.batchData.location}/>}
                </div>
            </div>
        </div>)
    },

    updateInstructor: function (instructors) {
        const { batchData } = this.state;
        batchData.batchInstructors = batchData.batchInstructors.concat(instructors);
        this.updateSelectedBatch(batchData);
    },

    setLocation: function (locationObject) {
        var batchData = this.state.batchData;
        batchData.setLocation(locationObject);
        if (locationObject) {
            batchData.locationName = locationObject.locationName;
            batchData.lat = locationObject.lat;
            batchData.lng = locationObject.lng
        } else {
            batchData.locationName = "";
            batchData.lat = 0;
            batchData.lng = 0;
            batchData.isStrictAdherence = false;
            batchData.isStrictAdherenceForLearners = false;
        }
        batchData.batchMetaData = JSON.stringify(batchData.getMetaInformationObject());
        this.updateSelectedBatch(batchData);
    },

    renderNominationBatchDetail: function () {
        var batchData = this.state.batchData;
        var disableCls = (this.props.moduleData.canUserEditThisModule(this.props.user.userId) && this.props.canEdit && !batchData.isCompleted()) ? "" : "disable-edit";
        return <div className={"col-xs-12 batch-detail-section nomination-batch-detail " + disableCls}>
            {this.getPIIAlert()}
            <div className={"section-heading"}>
                {S.getLocaleText("skillDetailedView.creation.batchDetail")}
            </div>
            <div className={"col-xs-8 no-padding data-input-form"}>
                <div className={"input-row name-attachment-row"}>
                    <SkilltronUI.util.ExpandingTextArea
                        key={this.state.batchNameRefreshKey}
                        ref={"batchName"}
                        rows="1"
                        maxCharacter={150}
                        ctrCls="col-xs-6 no-padding input-box batch-name input-item"
                        onChange={this.onBatchNameChange}
                        labelItem={S.getLocaleText("skillDetailedView.creation.batchNameLabel")}
                        isRequired={true}
                        value={this.state.batchData.batchName}
                        isDisabled={!this.state.canEditBatchName}
                        icon={this.renderBatchNameInfo()}/>
                    {this.renderAttachments()}
                </div>
                <div className={"input-row"}>
                    <div className={"batch-name input-label-item"}>
                        {S.getLocaleText("skillDetailedView.creation.nominationCapacityLabel")}
                    </div>
                    <SkilltronUI.util.ActionInput
                        key={this.state.batchData.batchId}
                        ctrCls="input-item waitlist-input"
                        allowDecimal={true}
                        readonly={!this.state.batchData.allowWaitList}
                        value={this.state.batchData.waitlistCapacity}
                        onChange={this.setWaitlistCapacity}/>
                </div>
                <div className={"input-row col-xs-6 noleft-padding close-registration"}>
                    <div className={"batch-name input-label-item"}>
                        <SkilltronUI.util.RequiredField labelItem={S.getLocaleText("skillDetailedView.creation.closeRegLabel")}>
                            <SkilltronUI.util.DateTimePicker
                                ctrCls=" registraion-close-date"
                                value={this.state.batchData.registrationClosingDate}
                                includeTimeSelection={true}
                                autoClose={false}
                                timeInterval={(15 * 60)}
                                autoOpenOnValidation={false}
                                minDateValue={moment()}
                                onDateChange={this.onRegistrationCloseDateChange}
                                initialValue={this.state.batchData.registrationClosingDate}
                                placeholder={""}/>
                            {(this.state.batchData.registrationClosingDate === "") ? "" :
                                <div className={"clear-search"} onClick={this.clearRegistrationDate}>
                                    <AppIcon iconCls="icon-close-delete"/>
                                </div>}
                        </SkilltronUI.util.RequiredField>
                    </div>
                </div>
            </div>
        </div>
    },

    canAddBatch: function () {
        return this.props.user.canAddClassroomBatch();
    },

    renderEnrollmentManagement: function () {
        var movingMessageOverlay = "";
        var batchData = this.state.batchData;
        var disableCls = ((this.props.moduleData.canUserEditThisModule(this.props.user.userId) && (this.props.canEdit || this.canAddBatch()))
         && !batchData.isCompleted() && this.canEditOthersBatch()) ? "" : "disable-edit";

        if (this.state.showMovingMessage) {
            movingMessageOverlay = <div
                className="moved-transient-message text-center">{this.state.transientMessage}</div>;
        }
        return (
        <div className={"col-xs-12 noleft-padding batch-detail-section setting-tab-container data-input-form " + disableCls}>
            <div className={"half-width no-padding enrollment-management"}>
                <div className={"section-heading"}>
                    {S.getLocaleText("skillDetailedView.creation.enrollmentManagementLabel")}
                </div>
                <div className={"col-xs-12 noleft-padding capacity-container data-input-form"}>
                    {this.renderBatchCapacity()}
                    {this.renderWaitlistCapacity()}
                    {this.renderSelfEnrollmentSetting()}
                </div>
            </div>
            {this.renderAdditionalSetting()}
        </div>);
    },

    showAdditionalSetting: function () {
        this.setState({
            showAdditionalSettingPopup: true
        });
    },

    hideAdditionalSetting: function () {
        this.setState({
            showAdditionalSettingPopup: false
        });
    },

    renderAdditionalSetting: function () {
        return <div className={"half-width noright-padding"}>
            <div className={"section-heading"}>
                {S.getLocaleText("skillDetailedView.journey.configure.additionalSettings")}
            </div>
            <div className={"col-xs-12 proof-setting noleft-padding"}>
                <div className={"input-row additional-setting"}>
                    <div className={"full-width noleft-padding gaminar-div"}  >
                        <div className={"half-width noleft-padding "}>
                            {this.props.user.isGameinarWidgetEnabled() &&
                            <SkilltronUI.util.Tooltip
                                message={S.getLocaleText("skillDetailedView.liveModuleItem.basicView.disabledGameinarWidgetInBatch")}
                                position={"bottom"} ctrCls={"tool-tip-icon"}
                            >
                                <SkilltronUI.util.GameinarWidget
                                    moduleId={this.props.moduleData.moduleId}
                                    moduleType={Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM}
                                    batchId={this.state.batchData.batchId}
                                    isScheduled={this.state.batchData.isScheduled()}
                                    onSessionCreated={this.setGameinarDetails}
                                    isPresenter={this.isBatchPresenter()}
                                    metaInfo={this.state.batchData.getMetaInformationObject()} />
                            </SkilltronUI.util.Tooltip> }
                        </div>
                    </div>
                </div>
                {this.props.user.isGameinarWidgetEnabled() &&   <div className={"input-row additional-setting"}>
                    <div className={"full-width noleft-padding attendance-div"}>
                        <div className={"half-width noleft-padding "}>
                             <span onClick={this.updateSyncSettings} className={"checkbox-item"}>
                            <SkilltronUI.util.Checkbox
                                checked={this.state.batchData.linkSessionAttendanceToGameinar}/>
                            <span className="publish-option-text">
                                {S.getLocaleText("skillDetailedView.liveModuleItem.basicView.linkSessionAttendanceToGameinar")}
                            </span>
                        </span>
                        </div>
                    </div>
                </div>}
                <div className={"input-row photo-proof-settings"}>
                    <div className={"col-xs-6 no-padding proofs"}>
                        <SkilltronUI.util.Checkbox
                            cls="no-right-padding enabled-status"
                            onCheckboxChange={this.setPhotoProofRequired}
                            checkBoxLabel={S.getLocaleText("skillDetailedView.creation.includePhotoLabel")}
                            checked={this.state.batchData.isPhotoProofRequired}/>
                        <SkilltronUI.util.Tooltip
                            message={S.getLocaleText("skillDetailedView.creation.photoToolTip")}
                            position={"bottom"}
                            ctrCls={"tool-tip-icon"}
                        >
                            <AppIcon
                                ctrCls="info-status-icon"
                                iconCls={"icon-info-circle"}
                                buttonCls={"import-info"}
                                isNewIcon={true}/>
                        </SkilltronUI.util.Tooltip>
                    </div>
                    {this.props.user.isGoogleApiEnabled() &&
                    <div className={"col-xs-6  no-padding strict-adherence"}>
                        <div className={"proofs"}>
                            <div className={"section-heading"}>
                                {S.getLocaleText("skillDetailedView.creation.strictAdherenceLabel")}
                            </div>
                            <SkilltronUI.util.Tooltip
                                rawHtml={
                                    <div>
                                        <span style={{ display: 'block', marginBottom: '10px' }}>
                                            <b>{S.getLocaleText("skillDetailedView.creation.forTrainersLabel")} : </b>
                                            <span className={"tooltip-text"}>
                                                {S.getLocaleText("skillDetailedView.creation.locationToolTipForTrainers").format(this.props.user.getClassroomGeoLocationRadius())}
                                            </span>
                                        </span>
                                        <span style={{ display: 'block' }}>
                                            <b>{S.getLocaleText("skillDetailedView.creation.forLearnersLabel")} : </b>
                                            <span className={"tooltip-text"}>
                                                {S.getLocaleText("skillDetailedView.creation.locationToolTipForLearners").format(this.props.user.getClassroomGeoLocationRadius())}
                                            </span>
                                        </span>
                                    </div>}
                                position={"bottom"}
                                ctrCls={"tool-tip-icon location-tool-tip"}>
                                <AppIcon
                                    ctrCls="info-status-icon"
                                    iconCls={"icon-info-circle"}
                                    buttonCls={"import-info"}
                                    isNewIcon={true}/>
                            </SkilltronUI.util.Tooltip>
                        </div>
                        <div className={"input-row"}>
                            <div className={"col-xs-6  no-padding proofs"}>
                                <SkilltronUI.util.Checkbox
                                    cls="no-right-padding enabled-status"
                                    onCheckboxChange={this.setStrictAdherence}
                                    data={1}
                                    disabled={this.state.batchData.location === null
                                        || Object.keys(this.state.batchData.location).length === 0}
                                    checkBoxLabel={S.getLocaleText("skillDetailedView.creation.forTrainersLabel")}
                                    checked={this.state.batchData.isStrictAdherence }/>
                            </div>
                            <div className={"col-xs-6  no-padding proofs"}>
                                <SkilltronUI.util.Checkbox
                                    cls="no-right-padding enabled-status"
                                    onCheckboxChange={this.setStrictAdherence}
                                    data={2}
                                    disabled={this.state.batchData.location === null
                                        || Object.keys(this.state.batchData.location).length === 0}
                                    checkBoxLabel={S.getLocaleText("skillDetailedView.creation.forLearnersLabel")}
                                    checked={this.state.batchData.isStrictAdherenceForLearners }/>
                            </div>
                        </div>
                    </div>}
                </div>
            </div>
        </div>;
    },

    isBatchPresenter: function () { //checking for presenter the module author or any one of the presenter can start the session and once delivered the presenter cannot be changed
        var isPresenter = false;
        var metaInfo = this.state.batchData.getMetaInformationObject();
        if (!metaInfo.gameinarDetails.isDelivered) {
            var batchInstructors = this.state.batchData.batchInstructors || [];
            var userPresentInBatchInstructor = batchInstructors.findIndex(function (instructor) {
                return instructor.userId === this.props.user.userId;
            }, this)
            isPresenter = (userPresentInBatchInstructor != -1 || this.props.moduleData.authorUserId === this.props.user.userId);
        }
        else if (metaInfo.gameinarDetails.isDelivered) {
            isPresenter = (metaInfo.gameinarDetails.sessionPresenterUserId === this.props.user.userId);
        }
        return isPresenter;
    },
    renderEnrollmentPreferenceSelector: function () {
        var batchData = this.state.batchData;
        var options = [{
            label: S.getLocaleText("skillDetailedView.creation.enrollIfCapacity"),
            value: Skilltron.model.skill.ClassRoomModule.moduleEnrollmentTypes.ENROLL_AGAINST_CAPACITY
        }];
        if (batchData.allowWaitList) {
            options.push({
                label: S.getLocaleText("skillDetailedView.creation.alwaysWaitlist"),
                value: Skilltron.model.skill.ClassRoomModule.moduleEnrollmentTypes.ALWAYS_WAITLIST
            });
        }
        return <SelectControl
            key={new Date().valueOf()}
            value={batchData.allowedEnrollmentType}
            ctrCls="col-xs-12 type-selector"
            clearable={false}
            searchable={false}
            onChange={this.updateEnrollmentType}
            options={options}/>;
    },

    renderAttachments: function () {
        if (!this.props.moduleData.canUserEditThisModule(this.props.user.userId)) {
            return "";
        }
        const { batchData, isUploading, canEditBatchName }= this.state;
        var attachments = batchData.attachments;
        var attachmentButton = isUploading
            ? <div className="animated-spinner-2"/>
            : <AppButton
                buttonCls={"action-button"}
                disabled={(canEditBatchName && !batchData.isBatchNameValid()) || !this.hasEditBatchDetailsAccess()}
                buttonLabel={S.getLocaleText("skillDetailedView.creation.addAttachmentLabel")}
                clickHandler={this.selectAttachment}/>;
        var attachmentsCountLink = (attachments.length > 0)
            ? <div className={"attachments-count"} onClick={this.openAttachmentsList}>
                {"{0} {1}".format(attachments.length, (attachments.length === 1)
                    ? S.getLocaleText("skillDetailedView.creation.attachmentCountLabel.singular")
                    : S.getLocaleText("skillDetailedView.creation.attachmentCountLabel.plural"))}
            </div> : "";
        return <div className={"col-xs-3 no-padding attachments-container"}>
            {attachmentsCountLink}
            {(!batchData.isCompleted() && !batchData.isCancelled())
                && attachmentButton}
        </div>
    },
    setWaitListPreference: function (checkedState) {
        var batchData = this.state.batchData;
        if (batchData.allowWaitList && batchData.batchParticipantCountDetail && batchData.batchParticipantCountDetail.waitListed > 0) {
            this.setDisableWaitlist(S.getLocaleText("skillDetailedView.creation.unableToDisableWaitlistMsg"));
        } else {
            batchData.allowWaitList = !batchData.allowWaitList;
            batchData.waitlistCapacity = (batchData.allowWaitList) ? batchData.waitlistCapacity : 0;
            if (!batchData.allowWaitList) {
                batchData.autoConfirmWaitlist = batchData.allowWaitList;
            }
            batchData.batchMetaData = JSON.stringify(batchData.getMetaInformationObject());
            this.updateSelectedBatch(batchData);
            if (!batchData.allowWaitList && this.props.moduleData.discoverabilityData.isSelfEnrollmentAllowed) {
                this.updateEnrollmentType({value: Skilltron.model.skill.ClassRoomModule.moduleEnrollmentTypes.ENROLL_AGAINST_CAPACITY});
            }
        }
    },

    setStrictAdherence: function (haveActive, event, data) {
        var batchData = this.state.batchData;      // 1 - for trainers, 2 - for learners
        if( data == 1 ) {
            batchData.isStrictAdherence = !batchData.isStrictAdherence;
        } else if ( data == 2 ) {
            batchData.isStrictAdherenceForLearners = !batchData.isStrictAdherenceForLearners;
        }
        batchData.batchMetaData = JSON.stringify(batchData.getMetaInformationObject());
        this.updateSelectedBatch(batchData);
    },

    setPhotoProofRequired: function () {
        var batchData = this.state.batchData;
        batchData.isPhotoProofRequired = !batchData.isPhotoProofRequired;
        batchData.batchMetaData = JSON.stringify(batchData.getMetaInformationObject());
        this.updateSelectedBatch(batchData);
    },

    setAutoConfirmation: function () {
        var batchData = this.state.batchData;
        batchData.autoConfirmWaitlist = !batchData.autoConfirmWaitlist;
        batchData.batchMetaData = JSON.stringify(batchData.getMetaInformationObject());
        this.updateSelectedBatch(batchData);
    },

    openAttachmentsList: function () {
        this.setState({
            showAttachmentsList: true
        });
    },

    hideAttachmentsList: function () {
        this.setState({
            showAttachmentsList: false
        });
    },

    updateEnrollmentType: function (enrollmentObject) {
        var selectedBatch = this.state.batchData;
        selectedBatch.allowedEnrollmentType = enrollmentObject.value;
        if (selectedBatch.allowedEnrollmentType === Skilltron.model.skill.ClassRoomModule.moduleEnrollmentTypes.ALWAYS_WAITLIST) {
            selectedBatch.autoConfirmWaitlist = false;
        }
        selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
        this.updateSelectedBatch(selectedBatch);
    },

    onBatchNameChange: function (batchName) {
        var selectedBatch = this.state.batchData;
        selectedBatch.batchName = batchName;
        this.updateSelectedBatch(selectedBatch);
    },

    onBatchStartDateChange: function (value) {
        var selectedBatch = this.state.batchData;
        selectedBatch.batchStartDate = value;
        selectedBatch.registrationClosingDate = value;
        if (selectedBatch.batchEndDate === "" || !(moment(selectedBatch.batchEndDate) > moment(value))) {
            selectedBatch.batchEndDate = moment(value).add(15, 'minutes');
        }
        selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
        this.updateSelectedBatch(selectedBatch);
    },

    onBatchEndDateChange: function (value) {
        var selectedBatch = this.state.batchData;
        selectedBatch.batchEndDate = value;
        this.updateSelectedBatch(selectedBatch);
    },

    onCapacityChange: function (value) {
        //Removing Min-Capacity Error check as it is not used currently
        var selectedBatch = this.state.batchData;
        if ((selectedBatch.batchParticipantCountDetail && selectedBatch.batchParticipantCountDetail.confirmed > parseInt(value)) && parseInt(value) !== 0) {
            selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
            this.updateSelectedBatch(selectedBatch);
            this.setBatchCapacityError(S.getLocaleText("skillDetailedView.creation.unableToChangeCapacityMsg"));
        } else {
            selectedBatch.capacity = (value === "") ? 0 : parseInt(value);
            selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
            this.updateSelectedBatch(selectedBatch);
            this.setBatchCapacityError("");
        }
    },

    selectAttachment: function () {
        if (!this.state.attachmentSelector) {
            var attachmentSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: [],
                onFileSelectChange: this.onAttachmentSelection,
                onFileSelectionFailed: this.onAttachmentFileFailed
            });
            this.setState({
                attachmentSelector: attachmentSelector
            }, function () {
                attachmentSelector.openFileBrowser();
            });
        } else {
            this.state.attachmentSelector.openFileBrowser();
        }
    },

    validateCapacity: function () {
        var capacityError = "";
        if ((this.state.batchData.capacity < this.state.batchData.mincapacity) && this.state.batchData.capacity !== 0) {
            capacityError = S.getLocaleText("skillDetailedView.creation.minCapacityMsg");
        }
        this.setState({
            capacityError: capacityError
        });
    },

    onAttachmentFileFailed: function () {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: S.getLocaleText("skillDetailedView.creation.executablefilesErrorMsg")
        });
    },

    onCostChange: function (value) {
        var selectedBatch = this.state.batchData;
        selectedBatch.costperlearner = (value === "") ? 0 : parseInt(value);
        selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
        this.updateSelectedBatch(selectedBatch);
    },

    onVenueSelection: function (selectedVenue) {
        var selectedBatch = this.state.batchData;
        selectedBatch.venue = selectedVenue.label;
        selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
        this.updateSelectedBatch(selectedBatch);
    },

    onVenueChange: function (e) {
        var selectedBatch = this.state.batchData;
        selectedBatch.venue = e.currentTarget.value;
        selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
        this.updateSelectedBatch(selectedBatch);
    },

    setWaitlistCapacity: function (value) {
        var selectedBatch = this.state.batchData;
        if (parseInt(value) > 0 && (selectedBatch.batchParticipantCountDetail && selectedBatch.batchParticipantCountDetail.waitListed > parseInt(value))) {
            this.setWaitlistCapacityError(S.getLocaleText("skillDetailedView.creation.unableToChangeCapacityWaitlistMsg"));
        } else {
            selectedBatch.waitlistCapacity = (value === "") ? 0 : parseInt(value);
            selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
            this.updateSelectedBatch(selectedBatch);
            this.setWaitlistCapacityError("");
        }
    },

    onRegistrationCloseDateChange: function (value) {
        var selectedBatch = this.state.batchData;
        selectedBatch.registrationClosingDate = value;
        selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
        this.updateSelectedBatch(selectedBatch);
    },

    clearRegistrationDate: function () {
        var selectedBatch = this.state.batchData;
        selectedBatch.registrationClosingDate = "";
        if(selectedBatch.isUnenrollRestricted){
            selectedBatch.isUnenrollRestricted = false;
        }
        selectedBatch.batchMetaData = JSON.stringify(selectedBatch.getMetaInformationObject());
        this.updateSelectedBatch(selectedBatch);
    },
    updateSyncSettings:function (){
        var selectedBatch = this.state.batchData;
        selectedBatch.setLinkAttendanceToGameinar();
        this.updateSelectedBatch(selectedBatch);
    },
    setGameinarDetails: function (gameinarDetails) {//updating gameinar session id to the batch data
        var selectedBatch = this.state.batchData;
        selectedBatch.setGameinarDetails(gameinarDetails);
        this.updateSelectedBatch(selectedBatch);
    },

    updateSelectedBatch: function (batchData,updateBatchMirror = false) {
        this.setState({
            batchData: batchData,
            ...(updateBatchMirror && { batchMirror: new Skilltron.model.skill.ModuleBatch(batchData) })
        });
    },

    onAttachmentSelection: function () {
        var fileSize = this.state.attachmentSelector.getFileSize();
        var batch = this.state.batchData;
        var totalAttachmentsSize = fileSize;
        batch.attachments.forEach(function (attachment) {
            totalAttachmentsSize += attachment.fileSize;
        });
        if (totalAttachmentsSize / (1024 * 1024) <= 4) {
            var pickedFile = this.state.attachmentSelector.getFile();
            var attachmentFiles = this.state.attachmentFiles;
            attachmentFiles.push(pickedFile);
            this.setState({
                attachmentFiles: attachmentFiles
            }, function () {
                this.checkAndSaveBatch(this.uploadAttachments);
            });
        } else {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("skillDetailedView.creation.maxAttachmentSizeMsg")
            });
        }
    },

    canSaveBatch: function () {
        var batch = this.state.batchData;
        var batchMirror = this.state.batchMirror;
        var allSessionsValid = true;
        var isPublishedBatch = this.state.batchData.batchStatus === Skilltron.model.skill.SkillModule.States.PUBLISHED;
        if (isPublishedBatch) {
            var invalidSessions = batch.getInvalidSessions();
            allSessionsValid = invalidSessions.length === 0;
        }
        return ((batch.isNew ||
            (typeof batchMirror === "undefined" ||
                (batchMirror && JSON.stringify(batchMirror) !== JSON.stringify(batch)))) &&
                this.isValidBatch() &&
                allSessionsValid)
    },

    isValidBatch: function () {
        const batchData = this.state.batchData;
        const { isNominationBatchValid, isStandardBatchValid } = this.validateBatch();
        const isBatchCompleted = batchData.isCompleted();

        return (!isBatchCompleted && (isNominationBatchValid || isStandardBatchValid));
    },

    checkAndSaveBatch: function (callback, saveChanges) {
        callback = callback || Utils.emptyFn;
        if (this.state.batchData.isNew || (saveChanges && this.canSaveBatch())) {
            this.createBatches(callback);
        } else {
            callback();
        }
    },

    createBatches: function (callback,triggerBatchUpdateEmail) {
        callback = typeof callback === "function" ? callback : Utils.emptyFn;
        var me = this;
        var batchToCreate = this.state.batchData;
        if (batchToCreate.isNew) {
            batchToCreate.batchId = 0;
            batchToCreate.setBatchAuthorId(me.props.user.userId);
        }
        if (batchToCreate.registrationClosingDate) {
            batchToCreate.registrationClosingDate = moment(batchToCreate.registrationClosingDate);
            batchToCreate.batchMetaData = JSON.stringify(batchToCreate.getMetaInformationObject());
        }
        if (batchToCreate.batchStartDate !== "" && batchToCreate.batchEndDate !== "") {
            batchToCreate.batchStartDate = moment(batchToCreate.batchStartDate);
            batchToCreate.batchEndDate = moment(batchToCreate.batchEndDate);
        } else {
            batchToCreate.batchStartDate = "";
            batchToCreate.batchEndDate = "";
        }

        if (batchToCreate.location === null
            || Object.keys(batchToCreate.location).length === 0) {
            batchToCreate.setLocation({});
            batchToCreate.batchMetaData = JSON.stringify(batchToCreate.getMetaInformationObject());
        }

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("courseManagementView.batchDetails.savingBatchesToClassRoomModule")});

        const apiUrl = new URL(Skilltron.app.AppHelper.getServerUrl("api/module/createOrUpdateModuleBatch"));
        const queryParam = {
            triggerBatchUpdate : Boolean(triggerBatchUpdateEmail),
            timezoneOffsetInMins: new Date().getTimezoneOffset()
        }
        apiUrl.search = new URLSearchParams(queryParam).toString();

        const addBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: apiUrl.toString(),
            //checkBy query string set to "name" will help the api to check for existing batches by batchName, else it checks by batchId
            parameterString: JSON.stringify(batchToCreate),
            callback: function (response) {
                me.clearCacheOnSkillAndModuleListScreen();
                Skilltron.app.AppHelper.hideLoadingMask();
                var batchMirror = new Skilltron.model.skill.ModuleBatch(batchToCreate);
                batchMirror.isNew = batchToCreate.isNew;
                if (batchToCreate.isNew) {
                    const newBatch = JSON.parse(response);
                    batchToCreate.setBatchId(newBatch.batchId);
                    batchMirror.setBatchId(newBatch.batchId);
                }
                if(batchToCreate.batchName === null || batchToCreate.batchName === ""){
                    const newBatch = JSON.parse(response);
                    me.onBatchNameChange(newBatch.batchName)
                    batchMirror.batchName = newBatch.batchName;
                }
                batchMirror.batchInstructors = batchMirror.batchInstructors.map(function (instructor) {
                    return Object.assign({}, instructor);
                });
                me.setState({
                    batchData: batchToCreate,
                    batchMirror: batchMirror,
                    batchNameRefreshKey: new Date().valueOf(),
                }, function () {
                    callback();
                    this.props.onSaveBatch(me.state.batchData, this.props.batchData.batchId);
                });
            }
        });
        addBatchesOperation.submitRequest({
            errorHandler: function (statusCode, statusText, responseMessage) {
                if (statusCode === 406) // NOT acceptable
                {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("courseManagementView.batchCreation.duplicateBatchNameError").format(batchToCreate.batchName)
                    });
                }
            }
        });
    },

    uploadAttachments: function () {
        this.setState({
            isUploading: true
        }, function () {
            var me = this;
            var attachmentFiles = this.state.attachmentFiles;
            var fileUploadOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/uploadBatchAttachment"),
                headers: [
                    {
                        name: "batchId",
                        value: this.state.batchData.batchId
                    },
                    {
                        name: "isNomination",
                        value: this.state.batchData.isBatchIsNominationBatch()
                    }
                ],
                multipleFiles: true,
                fileObj: attachmentFiles,
                callback: function (uploadResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var response = JSON.parse(JSON.parse(uploadResponse));
                    response.attachments.forEach(function (attachment) {
                        attachment.isDownloadable = false;
                    });
                    var batch = me.state.batchData;
                    batch.attachments = batch.attachments.filter(function (attachment) {
                        return (typeof (attachment.attachmentContextType) !== "undefined" || attachment.attachmentContextType !== 0);
                    });
                    batch.attachments = batch.attachments.concat(response.attachments);
                    me.setState({
                        attachmentFiles: [],
                        isUploading: false,
                        batchData: batch
                    });
                }
            });
            fileUploadOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var response = JSON.parse(responseText);
                    var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                    me.setState({
                        attachmentFiles: [],
                        isUploading: false,
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                    });
                }
            });
        });
    },

    isValidSession(session) {
        return (session.sessionName !== "" && session.sessionStartDate !== "" && session.sessionEndDate !== "");
    },

    anyInvalidSession() {
        const batch = this.state.batchData;
        return batch.iltBatchSessions.some((session)=>{
            if (this.isValidSession(session)) {
                return ((moment(batch.batchStartDate).isAfter(session.sessionStartDate) || moment(batch.batchEndDate).isBefore(session.sessionEndDate)));
            }
            return true;
        });
    },

    clearCacheOnSkillAndModuleListScreen() {
        this.props.setRefreshModule({
            refreshModule: true
        })
        this.props.setRefreshSkill({
            refreshSkill: true
        })
    },

    getPIIAlert(){
        const isPrivacyControlEnabled = this.props.user.isPrivacyControlEnabled();
        const piiMessageDetails = Skilltron.app.AppHelper.getPIIFloatingMessageDetails();
        return (isPrivacyControlEnabled
            ? (<div className="pii-alert-container">
                <FloatingMessageBox
                    ctrCls="pii-message-udf"
                    type = "info"
                    messageTitle={piiMessageDetails.messageTitle}
                    message={piiMessageDetails.messageForAsset}
                />
            </div>)
            : null);
    },

    setRestrictUnenroll() {
        const { batchData } = this.state;
        batchData.isUnenrollRestricted = !batchData.isUnenrollRestricted;
        batchData.batchMetaData = JSON.stringify(batchData.getMetaInformationObject());
        this.updateSelectedBatch(batchData);
    },

    setBatchCapacityError(value){
        this.setState({
            batchCapacityError:value
        })
    },

    setWaitlistCapacityError(value){
        this.setState({
            waitlistCapacityError:value
        })
    },

    setDisableWaitlist(value){
        var me = this;
        this.setState({
            disableWaitlistError:value
        }, function () {
            setTimeout(function () {
                me.setState({
                    disableWaitlistError: ""
                });
            }, 4000);
        });
    },

    renderBatchCapacity(){
        const { batchData, batchCapacityError, disableWaitlistError} = this.state;
        const infoTooltip = S.getLocaleText("skillDetailedView.creation.batchCapacityTooltip");

        const showBatchCapacityError = !isNilOrEmpty(batchCapacityError);
        const capacityWarningCls = showBatchCapacityError ? "invalid-capacity" : "";
        const batchCapacityWarningTooltip = S.getLocaleText("skillDetailedView.creation.unableToChangeCapacityMsg");

        const showWaitlistDisableError = !isNilOrEmpty(disableWaitlistError);
        const disableWaitlisttooltip = S.getLocaleText("skillDetailedView.creation.unableToDisableWaitlistMsg");
        const disableWaitlistCls = showWaitlistDisableError ? "fixed-waitlist" : "";

        return (
            <div className={"input-row batch-capacity"}>
                <div className={`half-width no-right-padding ${capacityWarningCls}`}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("skillDetailedView.creation.classRoomModuleCapacityField")}
                        <span className={"field-tip"}>
                            {S.getLocaleText("skillDetailedView.creation.capacityUnlimitedCountLabel")}
                        </span>
                        {this.renderInfoTooltip(infoTooltip, Skilltron.model.PositionTypes.RIGHT)}
                        {showBatchCapacityError && this.renderWarningTooltip(batchCapacityWarningTooltip)}
                    </div>
                    {this.renderActionInput(batchData.batchId, this.onCapacityChange, batchData.capacity)}
                </div>
                <div className={`no-padding allow-waitlist ${disableWaitlistCls}`}>
                    <SkilltronUI.util.Checkbox
                        cls="half-width no-right-padding enabled-status"
                        onCheckboxChange={this.setWaitListPreference}
                        checkBoxLabel={S.getLocaleText("skillDetailedView.creation.allowWaitlistLabel")}
                        checked={batchData.allowWaitList}/>
                    {showWaitlistDisableError && this.renderWarningTooltip(disableWaitlisttooltip)}
                </div>
        </div>
        )
    },

    renderWaitlistCapacity(){
        const { batchData, waitlistCapacityError} = this.state;
        const infoTooltipMessage = S.getLocaleText("skillDetailedView.creation.waitlistCapacityTooltip");

        const showWaitlistError = !isNilOrEmpty(waitlistCapacityError);
        const waitlistCapacityWarning = S.getLocaleText("skillDetailedView.creation.unableToChangeCapacityWaitlistMsg");
        const capacityWarningCls = showWaitlistError ? "invalid-capacity" : "";

        return batchData.allowWaitList && (
            <div className={"input-row waitlist-capacity"}>
                <div className={`half-width no-right-padding ${capacityWarningCls}`}>
                    <div className={"input-label-item "}>
                        {S.getLocaleText("skillDetailedView.creation.waitlistCapacityLabel")}
                        <span className={"field-tip"}>
                            {S.getLocaleText("skillDetailedView.creation.capacityUnlimitedCountLabel")}
                        </span>
                        {this.renderInfoTooltip(infoTooltipMessage)}
                        {showWaitlistError && this.renderWarningTooltip(waitlistCapacityWarning)}
                    </div>
                    {this.renderActionInput(batchData.batchId, this.setWaitlistCapacity, batchData.waitlistCapacity)}
                </div>
                <SkilltronUI.util.Checkbox
                        cls="half-width no-right-padding enabled-status"
                        onCheckboxChange={this.setAutoConfirmation}
                        disabled={batchData.allowedEnrollmentType === Skilltron.model.skill.ClassRoomModule.moduleEnrollmentTypes.ALWAYS_WAITLIST}
                        checkBoxLabel={S.getLocaleText("skillDetailedView.creation.waitlistAutoConfirmation")}
                        checked={this.state.batchData.autoConfirmWaitlist}/>
            </div>
        )
    },

    renderSelfEnrollmentSetting(){
        const batchData = this.state.batchData;
        const canShowSelfEnrollmentSetting = this.props.moduleData.discoverabilityData.isSelfEnrollmentAllowed;
        const selfEnrollmentPreferenceTooltip = S.getLocaleText("skillDetailedView.creation.selfEnrollmentPreferenceTooltip");

        return canShowSelfEnrollmentSetting && (
            <div className={"input-row batch-selfenroll-setting"}>
                <div className={"half-width noleft-padding enroll-prefrence"}>
                    <div className="input-label-item">
                        <span>{S.getLocaleText("skillDetailedView.creation.actionWhenSelfEnroll")}</span>
                        {this.renderInfoTooltip(selfEnrollmentPreferenceTooltip, Skilltron.model.PositionTypes.RIGHT)}
                    </div>
                    {this.renderEnrollmentPreferenceSelector()}
                </div>
                {this.renderRegistrationClosingDate(batchData)}
            </div>
        )
    },

    renderRegistrationClosingDate(batchData = {}){
        const isRegistrationDateEmpty = isNilOrEmpty(batchData.registrationClosingDate);
        const isRestrictUnenrollDisabled = isRegistrationDateEmpty|| batchData.isCompleted()
        const restrictUnerollTooltip = S.getLocaleText("skillDetailedView.creation.restrictUnenrollTooltip");
        const closeRegistrationTooltip = S.getLocaleText("skillDetailedView.creation.closeRegistrationTooltip");

        return (
            <div className="registration-setting">
                <div className={"col-xs-6  no-padding closing-date"}>
                    <div className="input-label-item">
                        <span>{S.getLocaleText("skillDetailedView.creation.closeRegLabel")}</span>
                        {this.renderInfoTooltip(closeRegistrationTooltip, Skilltron.model.PositionTypes.RIGHT)}
                    </div>
                    <SkilltronUI.util.DateTimePicker
                        ctrCls="registraion-close-date"
                        key={batchData.batchId}
                        value={batchData.registrationClosingDate}
                        includeTimeSelection={true}
                        timeInterval={(15 * 60)}
                        autoOpenOnValidation={false}
                        maxDateValue={batchData.batchStartDate}
                        onDateChange={this.onRegistrationCloseDateChange}
                        initialValue={batchData.registrationClosingDate}
                        placeholder={""}/>
                    {!isRegistrationDateEmpty && this.renderClearRegistrationDate()}
                </div>
                <div className="restrict-unenroll">
                    <SkilltronUI.util.Checkbox
                        cls="half-width no-right-padding enabled-status"
                        onCheckboxChange={this.setRestrictUnenroll}
                        disabled={isRestrictUnenrollDisabled}
                        checkBoxLabel={S.getLocaleText("skillDetailedView.creation.restrictUnerollLabel")}
                        checked={batchData.isUnenrollRestricted}/>
                    {this.renderInfoTooltip(restrictUnerollTooltip)}
                </div>
            </div>
        )
    },

    renderClearRegistrationDate(){
        return (
            <div className={"clear-search"} onClick={this.clearRegistrationDate}>
                <AppIcon iconCls="icon-close-delete"/>
            </div>
        )
    },

    renderInfoTooltip(tooltipMessage="", position=Skilltron.model.PositionTypes.BOTTOM){
        return (
            <InfoIconTooltip
                tooltipMessage={tooltipMessage}
                position={position}
                tooltipCls={`batch-setting-tab-tooltip `}
            />
        )
    },

    renderActionInput(batchId = 0, onChangeFn = Utils.emptyFn, value = ""){
        return (
            <SkilltronUI.util.ActionInput
                key={batchId}
                ctrCls={`col-xs-3 input-box capacity-input`}
                allowDecimal={true}
                value={value}
                onChange={onChangeFn}/>
        )
    },

    renderWarningTooltip(tooltipMessage="", position=Skilltron.model.PositionTypes.RIGHT){
        return (
            <SkilltronUI.util.Tooltip
                message={tooltipMessage}
                position={position}
                ctrCls={`batch-setting-tab-tooltip warningInfo-tooltip`}
            >
                <AppIcon
                    iconCls={"warning-info"}
                    ctrCls={"warning-tooltip-icon"}
                    isNewIcon={true}
                />
            </SkilltronUI.util.Tooltip>
        )
    },

    renderAlertOnPublishWithoutSession () {
        return <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay batch-status-update-overlay user-alert-overlay"}>
            <CorporateUserConfirmationAlertV2
                messageText= {S.getLocaleText("skillDetailedView.creation.sessionAlertOnPublish")}
                noButtonText= {S.getLocaleText("skillDetailedView.creation.addSessionsButtonLabel")}
                yesButtonText= {S.getLocaleText("moduleDetailedView.modulepublish.publishButton")}
                onCancel= {() => this.setSessionViewState(2)}
                onClose= {this.hidePublishConfirmation}
                toIncludeCloseButton= {true}
                swapButtons= {true}
                headerText={S.getLocaleText(`skillDetailedView.creation.publishBatch.singular`)}
                ctrCls={"batch-operation-confirmation multi-line-texts"}
                onSubmit={this.checkAndUpdateBatchStatus}/>
        </SkilltronUI.util.LocalizedOverlay>
    },

    renderBatchNameInfo() {
        if(this.state.canEditBatchName){
            return null;
        }
        return(
            <InfoIconTooltip
                tooltipMessage={S.getLocaleText("skillDetailedView.creation.autoBatchNameMsg")}
                position={Skilltron.model.PositionTypes.TOP}
            />
        )
    },

    checkAndUpdateBatchStatus: function () {
        const { user } = this.props;
        const batchData = this.props.batchData;
        const { batchInstructors = [] } = batchData;

        const userAlreadyAdded = batchInstructors.some(instructor => instructor.userId === user.userId);
        if (user.getPlatformModuleConfiguration().isTrainerConflictDetectionEnabled()) {
            this.setState({
                showPublishConfirmation: false
            }, () => {
                this.refs.classroomBatchSessions.createDefaultSession(() => this.updateBatchStatus());
            });
        } else {
            this.updateBatchStatus(!userAlreadyAdded);
        }
    },
    //ILT Access control
    hasEditBatchDetailsAccess: function () {
        if(this.state.batchData.isCurrentUserBatchAuthor(this.props.user.userId)) return true;
        
        return this.props.canEdit && this.canEditOthersBatch() && (this.props.user.canAddClassroomModules() || this.props.user.canAddClassroomBatch());
    },
});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshModule: (data) => dispatch(setRefreshModule(data)),
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
})

SkilltronUI.view.skilldetail.ClassroomBatchDetailView = connect(null, mapDispatchToProps)(ClassroomBatchDetailView);
