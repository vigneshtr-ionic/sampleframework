import CorporateUserConfirmationAlertV2 from '../../../../components/CorporateUserConfirmationAlertV2';
import { getBatchInstructorIdsToExclude } from '../../../../helpers/ClassroomHelper';
import { exportInvalidUserAsExcel, getColumnsForExport, getExcelDataToExport, getInactiveAndEnrolledUsers } from '../../../../helpers/ExportInvalidUsersWithReasonHelper';
import { ApprovalWorkflowRequestType, ApprovalWorkflowStatus } from '../../../../model/enum/ApprovalWorkflowEnum';
import { raiseRequestForUserBulk } from '../../../corporate/approvalWorkflow/ApprovalWorkflowEntityMappingHelper';
import ClassroomAddLearnersModal from "./ClassrooomAddLearnersModal";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

SkilltronUI.view.skilldetail.ClassroomBatchUsersView = React.createClass({
    mixins: [SkilltronUI.mixin.SearchWidgetUdfRefreshMixin,
        SkilltronUI.mixin.ClassroomBatchoverlapMixin,
        SkilltronUI.mixin.ILTCustomValidationMixin,
        SkilltronUI.mixin.ExternalAuthenticationMixin,
        SkilltronUI.mixin.LXPTrainerViewNavigationMixin
    ],

    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        moduleData: React.PropTypes.object,
        batchData: React.PropTypes.object,
        canEdit: React.PropTypes.bool,
        onUserSelection: React.PropTypes.func,
        onBatchUpdate: React.PropTypes.func,
        uiUpdateKey: React.PropTypes.number,
        onBatchReload: React.PropTypes.func,
        moduleBatches: React.PropTypes.array,
        toggleBackDatedBatchInviteToast: React.PropTypes.func,
        programCategoryId: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            uiUpdateKey: new Date().valueOf(),
            toggleBackDatedBatchInviteToast: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            currentTab: 1,
            updateKey: new Date().valueOf(),
            currentTabUsers: [],
            usersCount: 0,
            moduleUserCounts: null,
            selectedUsers: [],
            currentUser: null,
            isMultiSelectEnabled: true,
            searchTriggered: false,
            searchCount: 0,
            showDeleteConfirmation: false,
            localFileSelector: null,
            showParticipantSelection: false,
            showAllParticipantSelection:false,
            showAddLearnersModal:false,
            showImportedUsers: false,
            showAvailableBatches: false,
            inviteesListParsingInProgress: false,
            showNotifyOptions: false,
            canEdit: false,
            usersForImport: [],
            learnersToAdd: [],
            checkOverlaps: false,
            currentAction: null,
            invalidUsersToExport: [],
            showInstructorSelection: false
        };
    },

    componentWillReceiveProps: function (nextProps) {
        const {batchData, uiUpdateKey} = this.props;
        const nextBatchData = nextProps.batchData;
        const isNominationBatch = batchData.isBatchIsNominationBatch();
        const isUIUpdateKeyChanged = uiUpdateKey !== nextProps.uiUpdateKey;

        if (!isNominationBatch &&(((batchData.allowWaitList !== nextBatchData.allowWaitList) && !nextBatchData.allowWaitList) || isUIUpdateKeyChanged)) {
            this.setState({
                currentTab: 1
            });
        }
        if (isNominationBatch && isUIUpdateKeyChanged) {
            this.setState({
                updateKey: new Date().valueOf()
            })
        }
    },
    reloadBatch: function () {
        this.props.onBatchReload();
    },
    render: function () {
        return <div className={"skill-roles-listing users-section"} key={this.state.updateKey}>
            <div className={"batch-users-tab tabs-cover"}>
                {this.renderTabs()}
            </div>
            {this.renderCurrentTabUsers()}
            {this.renderParticipantSelection()}
            {this.renderAllParticipantSelection()}
            {this.renderAddParticpantsModal()}
            {this.renderImportedUsersForSelection()}
            {this.renderDeleteConfirmation()}
            {this.checkAndRenderNotifyOptions()}
            {this.renderAvailableBatches()}
            {this.renderOverlapConfirmationAlert()}
            {this.renderValidationConfirmationAlert()}
            {this.renderInstructorSelection()}
        </div>
    },

    renderCurrentTabUsers: function () {
        const { user, moduleData, batchData } = this.props;
        const { currentTab } = this.state;
        var batchToCreate = batchData;
        var isNonEmptyNormalBatch = (!batchData.isBatchIsNominationBatch() && currentTab === 1 && ((batchToCreate.batchParticipantCountDetail && batchToCreate.batchParticipantCountDetail.confirmed > 0)));
        var isInstructorList = (currentTab === 5 && !batchToCreate.isNew);
        const disableUserImport = !this.isBatchNameValid();
        const canEditModule = moduleData.canUserEditThisModule(user.userId);

        if (isNonEmptyNormalBatch || isInstructorList || ((currentTab !== 1 && currentTab !== 5) || batchData.isBatchIsNominationBatch())) {
            let participantMode = currentTab;
            let isInviteSection = false;
            const apiUrl = "api/module/getBatchParticipants";
            switch (currentTab) {
                case 1:
                    if (batchData.isBatchIsNominationBatch()) {
                        participantMode = 1;
                    }
                    break;
                case 3:
                    participantMode = 0;
                    isInviteSection = true;
                    break;
                case 4:
                    participantMode = 2;
                    isInviteSection = true;
                    break;
            }
            const apiParams = {
                moduleId: moduleData.moduleId,
                batchId: batchData.batchId,
                participantMode: participantMode,
                isInviteSection: isInviteSection,
                timezoneOffsetInMins: new Date().getTimezoneOffset(),
                isInstructorList: currentTab === 5
            };
            let sessionInstructorIds = [];
            const isBatchLevelInstructorUpdateEnabled = user.getPlatformModuleConfiguration().isBatchLevelInstructorUpdateEnabled();
            if (isBatchLevelInstructorUpdateEnabled && currentTab === 5) {
                const instructorSet = batchData.iltBatchSessions.reduce((acc, session) => {
                    session.presenters.forEach(presenter => acc.add(presenter.userId));
                    return acc;
                }, new Set());
                sessionInstructorIds = Array.from(instructorSet);
            }
            const allowSelect = !batchData.isBatchIsNominationBatch() && currentTab !== 4 && (currentTab !== 5 || isBatchLevelInstructorUpdateEnabled);

            return (
                <SkilltronUI.util.UserSelectionWidget
                    key={currentTab}
                    ctrCls={"batch-user-listing"}
                    apiUrl={apiUrl}
                    apiParams={apiParams}
                    onProcessSelection={Utils.emptyFn}
                    allowMultiSelect={true}
                    onRowChecked={this.addRowToSelection}
                    onSelectAll={this.addRowToSelection}
                    user={user}
                    rowSelectable={false}
                    proceedButtonLabel={this.getProceedButtonLabel}
                    extraQueryParams={{
                        restrictToMyUsers: user.isRestrictedAdminUser()
                    }}
                    proceedButtonIconCls="icon-emailsettings"
                    userDefinedFields={user.organizationalMetaDataFields}
                    udfFromSummary={true}
                    onCancel={Utils.emptyFn}
                    moduleId={moduleData.moduleId}
                    fetchOnlyActiveUsers={false}
                    allowSelect={allowSelect}
                    additionalOptions={this.getBatchActionOptions()}
                    toIncludeTeamFilter={true}
                    toIncludeUserStatusFilter={true}
                    userIdsToDisable={sessionInstructorIds}
                    />);
        } else if (currentTab === 5 && canEditModule) {
            const emptyListLabel = S.getLocaleText("skillDetailedView.creation.noInstructorAddedMsg");

            return <div className={"empty-data-view"}>
                <div className={"empty-text"}>
                    {emptyListLabel}
                </div>
            </div>
        } else if (currentTab === 1 && canEditModule) {
            return <div className={"empty-data-view"}>
                <div className={"empty-text"}>
                    {S.getLocaleText("skillDetailedView.creation.noConfirmedParticipant")}
                </div>
                {(!batchData.isCompleted() && batchData.canOthersEditThisBatch(user.userId) && (user.canAddClassroomBatch() || user.canAddClassroomModules())) &&
                <div className={"add-btn"}>
                    <AppButton
                        buttonCls={"close-icon "}
                        buttonLabel={"skillDetailedView.creation.addLearnersButton"}
                        disabled={disableUserImport}
                        clickHandler={this.showAddLearnersModal}/>
                </div>}
            </div>
        }
    },

    isBatchNameValid: function () {
        const platformConfig = this.props.user.getPlatformModuleConfiguration();
        return this.props.batchData.isBatchNameValid() || platformConfig.isAutoBatchNameRuleEnabled();
    },

    renderParticipantSelection: function () {
        if(!this.state.showParticipantSelection) {
            return null;
        }
        const { user, moduleData, batchData, moduleBatches } = this.props;
        const iltFeatureCheck = user.getPlatformModuleConfiguration();

        const instructorIds = getBatchInstructorIdsToExclude(moduleBatches, batchData);

        return <div className={"setting-overlay participant-selection-overlay"}>
            <div className="col-xs-12 participants-invite-selection">
                <SkilltronUI.util.UserSelectionWidget
                    key={"userselection-{0}".format(moduleData.moduleId)}
                    ctrCls=""
                    proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                    onProcessSelection={this.onParticipantSelection}
                    user={user}
                    onCancel={this.hideUserSelection}
                    moduleId={moduleData.moduleId}
                    excludeSelectedUsers={!iltFeatureCheck.toEnableMultiBatchSupportForLearners()}
                    extraQueryParams={{
                        restrictToMyUsers: user.isRestrictedAdminUser(),
                        batchFilterInfo:{
                            batchId: batchData.batchId
                        },
                        skillFilterInfo: {
                            skillId: moduleData.skillId,
                            permissionIds: [Skilltron.model.CorpUser.SkillLevelPermissions.LEARNING_SKILLS]
                        }
                    }}
                    toIncludeTeamFilter={true}
                    userIdsToExclude = {instructorIds}
                    instructorBatchId = {batchData.batchId}
                    />
            </div>
        </div>;
    },

    renderAddParticpantsModal: function(){
            const {
                showAddLearnersModal,
                showAllParticipantSelection,
                showParticipantSelection,
            } = this.state;

        const showUserSelectionModal = showAllParticipantSelection || showParticipantSelection;
         if(!showAddLearnersModal || showUserSelectionModal) {
            return null;
        }
        return (
            <ClassroomAddLearnersModal
                onClose={this.hideAddLearnersModal}
                openFileSelector={this.promptForUserImportExcelFileSelection}
                openAllUserSelection={this.openAllUserSelection}
                openUserSelection={this.openUserSelection}
            />
        );
    },

    renderAllParticipantSelection: function () {
        if(!this.state.showAllParticipantSelection) {
            return null;
        }
        const { user, moduleData, batchData, moduleBatches } = this.props;
        const iltFeatureCheck = user.getPlatformModuleConfiguration();

        const instructorIds = getBatchInstructorIdsToExclude(moduleBatches, batchData);

        return <div className={"setting-overlay participant-selection-overlay"}>
            <div className="col-xs-12 participants-invite-selection">
                <SkilltronUI.util.UserSelectionWidget
                    key={"userselection-{0}".format(moduleData.moduleId)}
                    ctrCls=""
                    proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                    onProcessSelection={this.onParticipantSelection}
                    user={user}
                    onCancel={this.hideAllUserSelection}
                    moduleId={moduleData.moduleId}
                    excludeSelectedUsers={!iltFeatureCheck.toEnableMultiBatchSupportForLearners()}
                    extraQueryParams={{
                        restrictToMyUsers: user.isRestrictedAdminUser(),
                        batchFilterInfo:{
                            batchId: batchData.batchId
                        },
                        fetchAllLearners: true,
                    }}
                    toIncludeTeamFilter={true}
                    userIdsToExclude = {instructorIds}
                    instructorBatchId = {batchData.batchId}
                    />
            </div>
        </div>;
    },

    renderImportedUsersForSelection: function () {
        var popUpContent = "";
        if (this.state.showImportedUsers) {
            var toRender = "";
            var usersForImport = this.state.usersForImport;

            var defaultUsers = [];
            var sessionInstructorIds = [];

            var availableLearners = [], me = this;
            const instructorIds = getBatchInstructorIdsToExclude(this.props.moduleBatches, this.props.batchData);
            const isLXPSkillCategory = me.isNavigatedFromTrainerSkillsViewV2(me.props.programCategoryId);
            if (!this.state.inviteesListParsingInProgress && usersForImport.length > 0) {
                usersForImport.forEach(function (user) {
                    if (!defaultUsers.contains(user.userId) && !sessionInstructorIds.contains(user.userId)) {
                        availableLearners.push(user);
                    }
                });
                if (availableLearners.length > 0) {
                    this.fetchAndUpdateUDFValuesForUsers([],availableLearners);
                    availableLearners.forEach(function (user) {
                        user.isSelectable = function (data) {
                            return (me.props.moduleData.authorUserId !== data.userId && data.userStatus !== 3 && !instructorIds.contains(data.userId));
                        };
                        user.notSelectableReason = function (data) {
                            if (data.userStatus === 2) {
                                return isLXPSkillCategory ?
                                  S.getLocaleText("skillDetailedView.creation.pureSkillclassroomimportMessage")
                                : S.getLocaleText("skillDetailedView.creation.classroomimportMessage");
                            }
                            if (data.userStatus === 3) {
                                return S.getLocaleText("skillDetailedView.creation.classroomExistWarning")
                            }
                            if (data.userName.length === 0) {
                                return S.getLocaleText("admin.userAdministration.columnsEmptyAlert");
                            }
                            if (me.props.moduleData.authorUserId === data.userId) {
                                return S.getLocaleText("moduleDetailedView.moduleAnalytics.authorOfModule");
                            }
                            if (instructorIds.contains(data.userId)){
                                return S.getLocaleText("skillDetailedView.creation.instructorOfBatch");
                            }
                            return "";
                        };
                    });
                }
                toRender = <SkilltronUI.util.SearchWidget
                    ctrCls={"col-xs-12 participants-invite-selection"}
                    rowsData={availableLearners}
                    identifierColumn="userId"
                    needHorizontalScroll={true}
                    onRecordSetRendered={this.fetchAndUpdateUDFValuesForUsers}
                    isPagingNeeded={true}
                    markDefaultSelectionAsReadonly={true}
                    title={this.getSearchWidgetTitleProceedButtonLabel}
                    proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                    onProcessSelection={this.onParticipantSelection}
                    onCancel={this.hideImportUsers}
                    columns={Skilltron.model.User.getUserSearchWidgetConfig()}>
                        {this.state.invalidUsersToExport.length > 0 &&
                            <AppButton
                            buttonCls="export-invalid-users"
                            buttonLabel={S.getLocaleText("skillDetailedView.exportInvalidLearners.downloadInvalidUsersButtonLabel")}
                            clickHandler={this.exportInvalidUsersToExcel}
                            />
                        }
                    </SkilltronUI.util.SearchWidget>;
            } else {
                toRender = <SkilltronUI.util.EmptyDataView ctrCls="col-xs-12  "
                                                           iconCls="icon-whiteboard"
                                                           displayMsg={S.getLocaleText("common.processingExcel")}
                                                           displayAddBtn={false}/>;
            }
            popUpContent = <div className={"setting-overlay participant-selection-overlay"}>
                <div className="col-xs-12 participants-invite-selection">
                    {toRender}
                </div>
            </div>;
        }
        return popUpContent;
    },

    getBatchParticipants: function () {
        var batchToCreate = this.props.batchData;
        return batchToCreate.batchParticipants.map(function (participant) {
            return participant.participantId;
        });
    },

    onParticipantSelection: function (participantData) {
         if (
             this.state.showAllParticipantSelection &&
             participantData?.length > 500
         ) {
             Skilltron.app.AppHelper.showToast({
                 toastText: S.getLocaleText(
                     "skillDetailedView.creation.allLearnersWarningMsg"
                 ),
             });
             return;
         }
        var me = this;
        var learnersToAdd = [];
        var batchToCreate = Object.assign({}, this.props.batchData);
        var batchParticipants = batchToCreate.batchParticipants.map(function (participant) {
            return Object.assign({}, participant);
        });
        var participantIds = batchParticipants.map(function (participant) {
            return participant.participantId;
        });
        var audienceMetaData = {
            batchId: batchToCreate.batchId,
            enrollmentType: Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH,
            participantMode: Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED
        };
        var participationLog = {
            batchId: batchToCreate.batchId,
            attendance: Skilltron.model.skill.ClassRoomParticipant.AttendanceStatus.UNMARKED,
            comments: ""
        };
        if (this.state.showAllParticipantSelection) {
            me.hideAllUserSelection();
            var count = batchToCreate.batchParticipantCountDetail["confirmed"] ?? 0 + participantData.length;
            if (count > 20000) {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText(
                        "skillDetailedView.creation.warningMessageForMoreLearnersEnrolled"
                    ),
                });
            }
        } else {
            me.hideUserSelection();
        }
        me.hideAddLearnersModal();
        const confirmedParticipantsCount = batchToCreate.batchParticipantCountDetail["confirmed"] ?? 0;
        const batchCapacity = parseInt(batchToCreate.capacity)
        if ((batchCapacity > 0) && (participantData.length + confirmedParticipantsCount) > batchCapacity) {
            Skilltron.app.AppHelper.hideLoadingMask();
            Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("skillDetailedView.creation.maxParticipantCapacityMsg")});
        } else {

                participantData.forEach(function (participantRecord) {
                    if (me.state.showImportedUsers) { // Data from older search widget handled here
                        participantRecord = participantRecord.data;
                    }
                    if (!participantIds.contains(participantRecord)) {
                        var participant = {};
                        participant.moduleId = me.props.moduleData.moduleId;
                        participant.participantId = participantRecord.userId;
                        participant.userId = participantRecord.userId;
                        participant.enrollmentType = Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH;
                        participant.participantMode = Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED;
                        participant.metaInfo = JSON.stringify(audienceMetaData);
                        participant.participationLog = JSON.stringify(participationLog);
                        learnersToAdd.push(new Skilltron.model.skill.ClassRoomParticipant(participant));
                        batchParticipants.push(new Skilltron.model.skill.ClassRoomParticipant(participant));
                    }
                });
                batchToCreate.batchParticipants = batchParticipants;
                me.setState({
                    learnersToAdd: learnersToAdd,
                    checkOverlaps: true
                },function()
                {
                    if (me.isExternalAuthenticationRequired(this.props.batchData)) {
                        me.authenticateProvider(this.props.batchData);
                    } else {
                        me.checkAndAddParticipants(batchToCreate, true);
                    }
                });
        }
    },

    isWorkflowMappedToModule: function() {
        let { approvalWorkflowId, approvalWorkflowRequestType, approvalWorkflowStatus } = this.props.moduleData;
        return approvalWorkflowId
        && approvalWorkflowStatus === ApprovalWorkflowStatus.ACTIVE
        && (approvalWorkflowRequestType === ApprovalWorkflowRequestType.PUSH || approvalWorkflowRequestType === ApprovalWorkflowRequestType.BOTH)
    },

    checkAndAddParticipants: function (batchToCreate, checkOverlaps, msAuthToken) {
        if(this.isWorkflowMappedToModule()){
            this.addUsersForApproval(batchToCreate);
        }
        else {
            this.addParticipants(batchToCreate, checkOverlaps, msAuthToken);
        }
    },

    addUsersForApproval: function (batchToCreate) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.addingUsersToBatch")
        });

        let { approvalWorkflowId, moduleId, name, moduleCost } = this.props.moduleData;
        let { batchId, batchName, batchParticipants } = batchToCreate;
        let participantIds = batchParticipants.map(function (participant) {
            return participant.participantId;
        });
        var payload = {
            workflowId: approvalWorkflowId,
            userIds: participantIds,
            entityId: moduleId,
            entityName: `${name}~${batchName}`,
            batchId: batchId,
            entityType: this.props.moduleData.getEntityModuleType(),
            raisedRequestType: Skilltron.model.skill.SkillModule.ModuleEnrollmentTypes.PUSH,
            cost: moduleCost,
            timezoneOffsetInMins: new Date().getTimezoneOffset()
        }

        raiseRequestForUserBulk(payload)
            .then(response => {
                if(response) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("approvalWorkflow.addedToPendingApproval"),
                        okButtonClickHandler: this.hideImportUsers
                    })
                }
            })
    },

    handleRefreshToken: function(refreshTokenRespnose) {
        if(this.state.currentAction === this.userAction.DELETE)
        {
            this.deleteSelectedUsers(refreshTokenRespnose.accessToken);
        }else
        {
            var batchToCreate = Object.assign({}, this.props.batchData);
            batchToCreate.batchParticipants = batchToCreate.batchParticipants.concat(this.state.learnersToAdd);
            this.checkAndAddParticipants(batchToCreate,this.state.checkOverlaps,refreshTokenRespnose.accessToken);
        }
    },

    addParticipants: function (batchToCreate, checkOverlaps, msAuthToken) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.addingUsersToBatch")
        });
        var addBatchesOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/addUsersToBatch?checkOverlaps={0}".format(checkOverlaps)),
            parameterString: JSON.stringify(batchToCreate),
            headers: [{
                name: "Graph-Access-Token",
                value: msAuthToken
            }],
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var data = JSON.parse(response);
                if (data.isCustomValidationFailed) {
                    me.setState({
                        showValidationAlert: true,
                        customValidationErrorObject: data.customValidationErrorObject
                    });
                } else if (data !== true) {
                    var overlapRecords = data.map(function (user) {
                        user.userFields.forEach(function (field) {
                            user[field.fieldName] = field.fieldValue;
                        });
                        return user;
                    });
                    me.setState({
                        showOverlapConfirmation: true,
                        overlapRecords: overlapRecords
                    });
                } else {
                    me.props.batchData.batchParticipants = batchToCreate.batchParticipants;
                    var existingCount = me.props.batchData.batchParticipantCountDetail ? me.props.batchData.batchParticipantCountDetail["confirmed"] : 0;
                    me.props.batchData.updatebatchParticipantCountDetail(existingCount ? existingCount + me.state.learnersToAdd.length : 0 + batchToCreate.batchParticipants.length,"confirmed");
                }
                me.setState({
                    showImportedUsers: false,
                    checkOverlaps: false,
                    updateKey: new Date().valueOf()
                }, function () {
                    me.hideUserSelection();
                });
            }
        });
        addBatchesOperation.submitRequest({
            errorHandler: function(status, statusText, responseText) {
                let errorMessage = S.getLocaleText("skillDetailedView.creation.seatAvailabilityUpdated");
                if(status != 417){
                    errorMessage = S.getLocaleText("connectivityHelper.somethingWentWrong");
                }
                me.setState({
                    updateKey: new Date().valueOf()
                });
                Skilltron.app.AppHelper.hideLoadingMask();
                const options = {
                    yesButtonText: S.getLocaleText("common.refreshButton"),
                    noButtonText: S.getLocaleText("common.cancelButton"),
                    displayNoButton:true,
                    onCancel:() => {Skilltron.app.AppHelper.hideUserAlert()},
                    onSubmit:() => {window.location.reload()}
                }
                me.showUserAlert(errorMessage,"",options)
            }
        });
    },

    removeOverlapsAndEnroll: function () {
        var batchToCreate = Object.assign({}, this.props.batchData);
        var overlappingUserIds = this.state.overlapRecords.map(function (record) {
            return record.userId;
        });
        batchToCreate.batchParticipants = this.state.learnersToAdd.filter(function (learner) {
            return !overlappingUserIds.contains(learner.userId);
        });
        this.hideOverlapConfirmation();
        if (this.props.batchData.isExternalAuthenticationNeeded()) {
            this.setState({
                checkOverlaps: false
            },()=>{
                this.authenticateProvider(this.props.batchData);
            });

        } else {
            this.addParticipants(batchToCreate, false);
        }
    },

    removeUnApprovedUsersAndEnroll: function () {
        var batchToCreate = Object.assign({}, this.props.batchData);
        batchToCreate.batchParticipants = this.state.learnersToAdd.filter(function (learner) {
            return !this.state.customValidationErrorObject.bannedUserIds.contains(learner.userId);
        }, this);
        this.hideValidationConfirmation();
        if (this.props.batchData.isExternalAuthenticationNeeded()) {
            this.setState({
                checkOverlaps: true
            },()=>{
                this.authenticateProvider(this.props.batchData);
            });

        } else {
            this.addParticipants(batchToCreate, true);
        }
    },

    enrollAll: function () {
        var batchToCreate = Object.assign({}, this.props.batchData);
        batchToCreate.batchParticipants = batchToCreate.batchParticipants.concat(this.state.learnersToAdd);
        this.hideOverlapConfirmation();
        if (this.props.batchData.isExternalAuthenticationNeeded()) {
            this.setState({
                checkOverlaps: false
            },()=>{
                this.authenticateProvider(this.props.batchData);
            });

        } else {
            this.addParticipants(batchToCreate, false);
        }
    },

    notifySelectedGroup: function () {
        var participantMode = this.state.currentTab;
        switch (this.state.currentTab) {
            case 3:
                participantMode = 0;
                break;
            case 4:
                participantMode = 2;
                break;
        }
        var params = {
            moduleId: this.props.moduleData.moduleId,
            nominationStatus: participantMode,
            batchId: this.props.batchData.batchId
        };
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.notifyingUsers")
        });
        var queryString = Object
            .keys(params)
            .reduce(function (r, k) {
                if (typeof params[k] !== "undefined") {
                    r.push("{0}={1}".format(k, params[k]))
                }
                return r;
            }, [])
            .join('&');

        var notifySelectedGroupOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/notifyNominations?{0}".format(queryString)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: () => {
                Skilltron.app.AppHelper.hideLoadingMask();
                this.props.toggleBackDatedBatchInviteToast(true);
            }
        });
        notifySelectedGroupOperation.submitRequest();
    },

    getSearchWidgetTitleProceedButtonLabel: function (selectedLearnerCount) {
        if (this.state.showInstructorSelection) {
            return S.getLocaleText("skillDetailedView.creation.proceedWithInstructorsLabel")
                .format(selectedLearnerCount);
        }
        else if (this.state.showImportedUsers) {
            return S.getLocaleText("skillDetailedView.addLearners.searchWidgetProceedButton", null, selectedLearnerCount)
                .format(selectedLearnerCount);
        }
        return S.getLocaleText("skillDetailedView.liveModuleInvitees.searchWidgetProceedButton", null, selectedLearnerCount)
        .format(selectedLearnerCount);
    },

    addRowToSelection: function (selectedUsers) {
        this.setState({
            selectedUsers: selectedUsers
        });
    },

    getProceedButtonLabel: function () {
        return S.getLocaleText("common.proceed");
    },

    getBatchActionOptions: function () {
        const { user, moduleData, batchData } = this.props;
        const { currentTab } = this.state;
        var options = [];
        var removeOption = {
            value: "deleteLearner",
            displayValue: S.getLocaleText("skillDetailedView.creation.deleteLearnersLabel"),
            ctrCls: " delete-learner",
            iconCls: "icon-user",
            trigger: this.showDeleteConfirmation,
            disableItem: true,
            attemptRenderOutsideMenu: true
        };
        if (moduleData.canUserEditThisModule(user.userId)) {
            const platformConfig = user.getPlatformModuleConfiguration();
            const isBatchLevelInstructorUpdateEnabled = platformConfig.isBatchLevelInstructorUpdateEnabled();
            if (!batchData.isNew &&
                (currentTab === 1 || currentTab === 2)
                && !batchData.isBatchIsNominationBatch()) {
                if (batchData.isMsAuthNeeded()) {
                    if (batchData.batchAuthorId === user.userId) {
                        options.push(removeOption);
                    }
                } else {
                    options.push(removeOption);
                }
            }
            var addOption = {
                    value: "addLearner",
                    displayValue: S.getLocaleText("skillDetailedView.creation.addLearnersButton"),
                    ctrCls: " add-learner",
                    iconCls: "icon-user",
                    trigger: this.showAddLearnersModal,
                    disableItem: false,
                    attemptRenderOutsideMenu: true
                }, downloadOption = {
                    value: "downloadLearner",
                    displayValue: S.getLocaleText("skillDetailedView.creation.downloadImportTemplateLabel"),
                    ctrCls: " download-template",
                    iconCls: "icon-download",
                    trigger: this.downloadExcelTemplate,
                    disableItem: false,
                    attemptRenderOutsideMenu: true
                },
                moveOption = {
                    value: "moveLearner",
                    displayValue: S.getLocaleText("skillDetailedView.creation.moveLearnersLabel"),
                    ctrCls: " move-learner",
                    iconCls: "icon-user",
                    trigger: this.saveAndOpenMoveBatch,
                    disableItem: true,
                    attemptRenderOutsideMenu: true
                }, inviteOption = {
                    value: "inviteLearner",
                    displayValue: S.getLocaleText("skillDetailedView.creation.inviteLearnersLabel"),
                    ctrCls: " invite-learner",
                    iconCls: "icon-user",
                    trigger: this.showNotifyOptions,
                    disableItem: currentTab === 3 && !batchData.isBatchIsNominationBatch(),
                    attemptRenderOutsideMenu: true
                }, exportInviteesOption = {
                    value: "exportInvitee",
                    displayValue: S.getLocaleText("skillDetailedView.creation.exportInviteesLabel"),
                    ctrCls: " export-invitees",
                    iconCls: "icon-user",
                    trigger: this.exportInvitees,
                    disableItem: false,
                    attemptRenderOutsideMenu: true
                }, exportParticipantsOption = {
                    value: "export",
                    displayValue: S.getLocaleText("common.export"),
                    ctrCls: " export-participants",
                    iconCls: "icon-user",
                    trigger: this.exportParticipants,
                    disableItem: false,
                    attemptRenderOutsideMenu: true
                }, refreshOption = {
                    value: "refresh",
                    displayValue: " ",
                    ctrCls: " reload-btn",
                    iconCls: "corp-refresh-icon",
                    isNewIcon: true,
                    trigger: this.reloadBatch,
                    disableItem: false,
                    attemptRenderOutsideMenu: true
                };

            const instructorAddOption = {
                value: "addInstructor",
                displayValue: S.getLocaleText("skillDetailedView.creation.addInstructorsLabel"),
                ctrCls: " add-instructor",
                iconCls: "icon-user",
                trigger: this.openInstructorSelection,
                disableItem: false,
                attemptRenderOutsideMenu: true
            };
            const instructorDeleteOption = {
                value: "deleteInstructor",
                displayValue: S.getLocaleText("skillDetailedView.creation.deleteInstructorsLabel"),
                ctrCls: " delete-instructor",
                iconCls: "icon-user",
                trigger: this.showDeleteConfirmation,
                disableItem: true,
                attemptRenderOutsideMenu: true
            };

            if (!moduleData.isNew() && !batchData.isNew) {
                if (!batchData.isBatchIsNominationBatch()) {
                    if ((user.canAddClassroomBatch() || user.canAddClassroomModules()) &&
                    (batchData.canOthersEditThisBatch(user.userId))) { // Delegated MS teams can be edited by Author only
                        if (!batchData.isCompleted()) {
                            if (currentTab === 1) {
                                var tempOptions = [];
                                if (batchData.isMsAuthNeeded()) {
                                    if (batchData.batchAuthorId === user.userId) {
                                        tempOptions = [addOption];
                                    } else {
                                        tempOptions = [downloadOption];
                                    }
                                } else {
                                    tempOptions = [addOption];
                                }
                                options = tempOptions.concat(options);
                            } else {
                                options = [].concat(options);
                            }
                        }
                        if (currentTab === 1 || currentTab === 2) {
                            if (batchData.isMsAuthNeeded()) {
                                if (batchData.batchAuthorId === user.userId) {
                                    options = options.concat([moveOption]);
                                }
                            } else {
                                options = options.concat([moveOption]);
                            }
                            let modeToUpdate = Skilltron.model.skill.ModuleBatch.getParticipantModeText(currentTab);
                            if (batchData.batchParticipantCountDetail && batchData.batchParticipantCountDetail[modeToUpdate] > 0) {
                                options = options.concat([exportParticipantsOption]);
                            }
                        }
                    } else {
                        options = [];
                    }
                }
                if (!batchData.isDraft() && (user.canAddClassroomBatch() || user.canAddClassroomModules())) {
                    inviteOption.displayValue = S.getLocaleText("skillDetailedView.creation.inviteAgainLabel");
                    inviteOption.trigger = this.notifySelectedGroup;
                    if (moduleData.discoverabilityData.isSelfEnrollmentAllowed) {
                        if (batchData.batchNominationCounts) {
                            if (currentTab === 1 && batchData.isBatchIsNominationBatch()) {
                                if (batchData.batchNominationCounts.confirmed > 0) {
                                    options = [exportInviteesOption];
                                }
                            } else if (currentTab === 3) {
                                if (!batchData.isBatchIsNominationBatch()) {
                                    inviteOption.trigger = this.notifySelectedLearner;
                                }
                                if (batchData.batchNominationCounts.ignored > 0) {
                                    options = [inviteOption, exportInviteesOption];
                                }
                            } else if (currentTab === 4) {
                                if (batchData.batchNominationCounts.declined > 0) {
                                    options = [inviteOption, exportInviteesOption];
                                }
                            }
                        }
                        if (batchData.isBatchIsNominationBatch()) {
                            options.unshift(refreshOption);
                        }
                    }
                }
            }
            if (currentTab === 5 && (user.canAddClassroomBatch() || user.canAddClassroomModules()) && isBatchLevelInstructorUpdateEnabled && !batchData.isCompleted()) {
                options = [instructorAddOption, instructorDeleteOption];
            }
            if (!moduleData.canUserEditThisModule(user.userId) && !user.canAddClassroomBatch()) {
                options = [];
            }
        }
        return options;
    },

    downloadExcelTemplate: function () {
        var excelTemplateUrl = Skilltron.app.AppHelper.getServerUrl("api/account/getModuleUserImportTemplate");
        window.open(excelTemplateUrl);
    },

    exportParticipants: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.exporting")
        });
        var participantMode = this.state.currentTab;
        var participantModeTxt = this.state.currentTab === 1
            ? S.getLocaleText("courseManagementView.batchDetails.confirmedLabel")
            : S.getLocaleText("courseManagementView.batchDetails.waitlistedLabel");
        var exportParticipantsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/exportParticipants?batchId={0}&mode={1}&timeZoneOffset={2}&moduleId={3}".format(this.props.batchData.batchId, participantMode,new Date().getTimezoneOffset(),this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var fileData = [response];
                var fileName = "{0}-{1}-Participants-{2}.xlsx".format(me.props.batchData.batchName, participantModeTxt, moment().format(Skilltron.app.StaticDataHelper.getReportDateFormat()));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            }
        });
        exportParticipantsOperation.submitRequest({responseType: "arraybuffer"});
    },

    exportInvitees: function () {
        var inviteeType = 0;
        switch (this.state.currentTab) {
            case 1:
                inviteeType = 1;
                break;
            case 3:
                inviteeType = 0;
                break;
            case 4:
                inviteeType = 2;
                break;
        }
        var me = this;
        this.setState({
            currentExportType: inviteeType,
            isExporting: true
        }, function () {
            var params = {
                moduleId: this.props.moduleData.moduleId,
                batchId: this.props.batchData.batchId,
                nominationStatus: inviteeType,
                timeZoneOffset: new Date().getTimezoneOffset()
            };
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("skillDetailedView.creation.exportingInviteeLabel")
            });
            var queryString = Object
                .keys(params)
                .reduce(function (r, k) {
                    if (typeof params[k] !== "undefined") {
                        r.push("{0}={1}".format(k, params[k]))
                    }
                    return r;
                }, [])
                .join('&');

            var notifySelectedGroupOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/exportInvitees?{0}".format(queryString)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (response) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var fileData = [response];
                    var fileName = "{0}-{1}.xlsx".format("Invitees", moment().format('MM-DD-YYYY HH:MM'));
                    Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                    me.setState({
                        currentExportType: 0,
                        isExporting: false
                    });
                }
            });
            notifySelectedGroupOperation.submitRequest({responseType: "arraybuffer"});
        });
    },

    showDeleteConfirmation: function () {
        if (this.state.selectedUsers.length > 0) {
            this.setState({
                showDeleteConfirmation: true
            });
        }
    },

    hideDeleteConfirmation: function () {
        this.setState({
            showDeleteConfirmation: false
        });
    },

    preventClick: function (e) {
        e.stopPropagation();
        e.preventDefault();
    },

    showNotifyOptions: function () {
        this.setState({
            showNotifyOptions: true
        });
    },

    hideNotifyOptions: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({
            showNotifyOptions: false
        });
    },

    checkAndRenderNotifyOptions: function () {
        var toRender = "";
        if (this.state.showNotifyOptions) {
            toRender = (
                <div onClick={this.preventClick}>
                    <SkilltronUI.util.LocalizedOverlay ctrCls="module-migration-view module-notify-view">
                        <SkilltronUI.view.skilldetail.ClassroomUsersNotifyView
                            skillId={this.props.moduleData.skillId}
                            moduleData={this.props.moduleData}
                            batchData={this.props.batchData}
                            onClose={this.hideNotifyOptions}
                            user={this.props.user}
                            userContext={this.props.userContext}
                        />
                    </SkilltronUI.util.LocalizedOverlay>
                </div>
            );
        }
        return toRender;
    },

    renderDeleteConfirmation: function () {
        if(!this.state.showDeleteConfirmation) {
            return null;
        }
        let messageText = S.getLocaleText("skillDetailedView.creation.deleteLearnerConfirmationinBatch")
            .format(this.state.selectedUsers.length === 1
                ? S.getLocaleText("common.learner")
                : S.getLocaleText("common.learners"));
        let confirmAction = this.checkThirdPartyAuthAndRemove;
        if (this.state.currentTab === 5) {
            messageText = S.getLocaleText("skillDetailedView.creation.deleteSelectedLearnerConfirmationinBatch").format(this.state.selectedUsers.length === 1 ? S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionInstructor") : S.getLocaleText("skillDetailedView.creation.classRoomModuleSessionInstructors"));
            confirmAction = this.deleteSelectedInstructors;
        }
        return <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay batch-status-update-overlay"}>
            <SkilltronUI.util.CorporateUserConfirmationAlert
                ctrCls={"batch-operation-confirmation"}
                messageText={messageText}
                noButtonText={S.getLocaleText("common.cancelButton")}
                yesButtonText={S.getLocaleText("common.proceed")}
                onCancel={this.hideDeleteConfirmation}
                onSubmit={confirmAction}/>
        </SkilltronUI.util.LocalizedOverlay>
    },

    checkThirdPartyAuthAndRemove: function() {
        if (this.isExternalAuthenticationRequired(this.props.batchData)) {
            this.setState({
                currentAction: this.userAction.DELETE
            },function()
            {
                this.authenticateProvider(this.props.batchData);
            })
        } else {
            this.deleteSelectedUsers();
        }
    },

    deleteSelectedUsers: function (msAuthToken) {
        var me = this;
        this.hideDeleteConfirmation();
        var userIds = this.state.selectedUsers.map(function (selectedRow) {
            return {UserId: selectedRow.userId};
        });

        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("admin.userAdministration.deleteUsersInProgress")});
        var removeParticipantsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/removeClassroomModuleAudiences"),
            parameterString: JSON.stringify({
                moduleId: this.props.moduleData.moduleId,
                batchId: this.props.batchData.batchId,
                classRoomAudiences: userIds
            }),
            headers: [{
                name: "Graph-Access-Token",
                value: msAuthToken
            }],
            callback: function (response) {
                var apiResponse = JSON.parse(response);
                Skilltron.app.AppHelper.hideLoadingMask();
                if (apiResponse === true) {
                    me.setState({
                        updateKey: new Date().valueOf()
                    }, function () {
                        var batchToCreate = me.props.batchData;
                        userIds.forEach(function (participant) {
                            batchToCreate.batchParticipants.findAndRemove(function (participantRecord) {
                                return participantRecord.userId === participant.UserId;
                            });
                        });
                        if (!batchToCreate.isBatchIsNominationBatch() && me.state.currentTab === 1 && batchToCreate.autoConfirmWaitlist) {
                            var waitListParticipants = batchToCreate.getParticipantsInMode(Skilltron.model.skill.SkillModule.ParticipantMode.WAITING);
                            var confirmedParticipants = waitListParticipants.slice(0, userIds.length);
                            confirmedParticipants.forEach(function (participant) {
                                participant.setParticipantMode(Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED);
                            });
                        }
                        var modeToUpdate = Skilltron.model.skill.ModuleBatch.getParticipantModeText(this.state.currentTab);
                        batchToCreate.updatebatchParticipantCountDetail(batchToCreate.batchParticipantCountDetail[modeToUpdate] - userIds.length, modeToUpdate);
                        me.setState({
                            updateKey: new Date().valueOf(),
                            currentAction: null
                        });
                    });
                } else {
                    var names = apiResponse.map(function (user) {
                        return user.userFullName;
                    });
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"present-user-overlay full-app-overlay"}>
                            <SkilltronUI.util.CorporateUserConfirmationAlert
                                ctrCls={"add-team-alert"}
                                messageText={
                                    <div className={"present-user-list"}>
                                        <div className={"error-message"}>
                                            {S.getLocaleText("skillsView.errorMessage.presentUserError")}
                                        </div>
                                        <div className={"user-list"}>
                                            {names.join(", ")}
                                        </div>
                                    </div>}
                                displayNoButton={false}
                                yesButtonText={S.getLocaleText("common.okayButton")}
                                onSubmit={function () {
                                    Skilltron.app.AppHelper.hideUserAlert();
                                }}/>
                        </SkilltronUI.util.LocalizedOverlay>)
                    });
                    me.setState({
                        updateKey: new Date().valueOf()
                    }, function () {
                        var batchToCreate = me.props.batchData;
                        userIds.forEach(function (participant) {
                            var nonDeletableUser = apiResponse.find(function (user) {
                                return user.userId === participant.UserId;
                            });
                            if (typeof nonDeletableUser === "undefined" || nonDeletableUser === null) {
                                batchToCreate.batchParticipants.findAndRemove(function (participantRecord) {
                                    return participantRecord.userId === participant.UserId;
                                });
                            }
                        });
                        me.setState({
                            updateKey: new Date().valueOf(),
                            currentAction: null
                        });
                    });
                }
            }
        });
        removeParticipantsOperation.submitRequest();
    },

    openUserSelection: function () {
        this.props.onUserSelection(this.showUserSelection, false);
    },

    openAllUserSelection: function () {
        this.props.onUserSelection(this.showAllUserSelection, false);
    },

    showUserSelection: function () {
        this.setState({
            showParticipantSelection: true
        });
    },

    hideUserSelection: function () {
        this.setState({
            showParticipantSelection: false
        });
    },

    showAllUserSelection:function (){
         this.setState({
            showAllParticipantSelection: true
        });
    },

    hideAllUserSelection:function (){
         this.setState({
            showAllParticipantSelection: false
        });
    },

    showAddLearnersModal:function () {
        this.setState({
            showAddLearnersModal: true
        });
    },

    hideAddLearnersModal: function () {
        this.setState({
            showAddLearnersModal: false
        });
    },

    openInstructorSelection: function () {
        this.props.onUserSelection(this.showInstructorSelectionPopup, false);
    },

    saveAndOpenMoveBatch: function () {
        if (this.state.selectedUsers.length > 0) {
            this.props.onUserSelection(this.openBatchMovePopup, true);
        }
    },

    openBatchMovePopup: function () {
        if (this.state.selectedUsers.length > 0) {
            this.setState({
                showAvailableBatches: true
            });
        }
    },

    hideBatchMovePopup: function () {
        this.setState({
            showAvailableBatches: false
        });
    },

    promptForUserImportExcelFileSelection: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function () {
                this.props.onUserSelection();
                localFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.state.localFileSelector.openFileBrowser();
            });
        }
    },

    hideImportUsers: function () {
        this.setState({
            showImportedUsers: false
        });
    },

    onLocalFileSelected: function () {
        var me = this;
        this.setState({
            participantSelection: false,
            showImportedUsers: true,
            inviteesListParsingInProgress: true
        }, function () {
            var parseUserListOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/importUserForModule/{0}/{1}?batchId={2}&canReturnInvalidUsers={3}".format(this.props.moduleData.moduleId, this.props.moduleData.skillId, this.props.batchData.batchId,true)),
                fileObj: this.state.localFileSelector.getFile(),
                callback: function (parseResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                    var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                    if (parsedResult.message !== "[]") { //parsedResult.message is not available
                        var resultUsers = JSON.parse(parsedResult), usersForImport = [];
                        var batchToCreate = me.props.batchData;
                        var batchParticipants = batchToCreate.batchParticipants;
                        var participantIds = batchParticipants.map(function (participant) {
                            return participant.participantId;
                        });
                        let { validUsers, inactiveUsers, invalidUsers } = getInactiveAndEnrolledUsers(resultUsers)

                        validUsers.forEach(userData => {
                            if (!participantIds.contains(userData.userId)) {
                                usersForImport.push(userData);
                            }
                        });

                        if (!validUsers.length || inactiveUsers.length > 0 || !usersForImport.length) {
                            me.setState({
                                showImportedUsers: false,
                                inviteesListParsingInProgress: false,
                                invalidUsersToExport: invalidUsers
                            }, () => {
                                let invalidUsersText = S.getLocaleText("skillDetailedView.exportInvalidLearners.containsInvalidUsers");
                                let downloadLinkText = invalidUsers.length > 1
                                    ? S.getLocaleText("skillDetailedView.exportInvalidLearners.downloadInvalidUserListLabel._plural")
                                    : S.getLocaleText("skillDetailedView.exportInvalidLearners.downloadInvalidUserListLabel._singular");
                                me.showUserAlert(invalidUsersText, downloadLinkText);
                            });
                        } else {
                            me.setState({
                                usersForImport: usersForImport,
                                inviteesListParsingInProgress: false,
                                invalidUsersToExport: invalidUsers
                            });
                        }
                    } else {
                        me.setState({
                            showImportedUsers: false,
                            inviteesListParsingInProgress: false
                        }, function () {
                            Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("common.emptyExcel")});
                        });
                    }
                }
            });
            parseUserListOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                    me.setState({
                        showImportedUsers: false,
                        inviteesListParsingInProgress: false
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                    });
                }
            });
        });
    },

    showUserAlert: function(message,downloadReportText,additionalOptions = {}){
        let me = this;
        const options = {
            yesButtonText:"common.okay",
            displayNoButton:false,
            onSubmit: ()=>{Skilltron.app.AppHelper.hideUserAlert()},
            messageText :message,
            canDownloadReport : true,
            downloadReportText : downloadReportText,
            onExcelExport : me.exportInvalidUsersToExcel,
            ...additionalOptions
        }
        Skilltron.app.AppHelper.showUserAlert({
            messageText: <SkilltronUI.util.LocalizedOverlay ctrCls={"invalid-batch-users-overlay user-alert-overlay"}>
                <CorporateUserConfirmationAlertV2
                    ctrCls={"invalid-batch-users-popup"}
                    {...options}
                />
            </SkilltronUI.util.LocalizedOverlay>
        })
    },

    changeTab: function (index, tabNumber) {
        this.setState({
            updateKey: new Date().valueOf(),
            currentTab: tabNumber
        });
    },

    renderTabs: function () {
        const {currentTab} = this.state;
        const {batchData, uiUpdateKey} = this.props;
        let tabs = [];
        const batchToCreate = this.props.batchData;
        if (batchData.isBatchIsNominationBatch()) {
            let nominatedText = S.getLocaleText("skillDetailedView.creation.nominatedLabel");
            let notRespondedText = S.getLocaleText("courseManagementView.batchDetails.ignoredLabel");
            let declinedText = S.getLocaleText("courseManagementView.batchDetails.declinedLabel");
            if (batchToCreate.batchNominationCounts) {
                if (batchToCreate.batchNominationCounts.confirmed > 0) {
                    nominatedText = "{0} ({1})".format(S.getLocaleText("skillDetailedView.creation.nominatedLabel"), batchToCreate.batchNominationCounts.confirmed);
                }
                if (batchToCreate.batchNominationCounts.ignored > 0) {
                    notRespondedText = "{0} ({1})".format(S.getLocaleText("courseManagementView.batchDetails.ignoredLabel"), batchToCreate.batchNominationCounts.ignored);
                }
                if (batchToCreate.batchNominationCounts.declined > 0) {
                    declinedText = "{0} ({1})".format(S.getLocaleText("courseManagementView.batchDetails.declinedLabel"), batchToCreate.batchNominationCounts.declined);
                }
            }

            tabs = [
                {
                    iconCls: "",
                    ctrCls: "",
                    name: nominatedText,
                    active: (currentTab === 1),
                    data: 1
                },
                {
                    iconCls: "",
                    ctrCls: "",
                    name: notRespondedText,
                    active: (currentTab === 3),
                    data: 3
                },
                {
                    iconCls: "",
                    ctrCls: "",
                    name: declinedText,
                    active: (currentTab === 4),
                    data: 4
                }
            ];
        } else {
            let confirmedTabText = S.getLocaleText("courseManagementView.batchDetails.confirmedLabel");
            if (batchData.isBatchIsNominationBatch()) {

            } else if (batchToCreate.batchParticipantCountDetail && batchToCreate.batchParticipantCountDetail.confirmed > 0) {
                confirmedTabText = "{0} ({1})".format(S.getLocaleText("courseManagementView.batchDetails.confirmedLabel"), batchToCreate.batchParticipantCountDetail.confirmed);
            }

            tabs = [
                {
                    iconCls: "",
                    ctrCls: "",
                    name: confirmedTabText,
                    active: (currentTab === 1),
                    data: 1
                }
            ];

            if (batchToCreate.allowWaitList && batchToCreate.batchParticipantCountDetail && batchToCreate.batchParticipantCountDetail.waitListed > 0) {
                tabs.push({
                    iconCls: "",
                    ctrCls: "",
                    name: "{0} ({1})".format(S.getLocaleText("courseManagementView.batchDetails.waitlistedLabel"), batchToCreate.batchParticipantCountDetail.waitListed),
                    active: (currentTab === 2),
                    data: 2
                });
            }
        }

        if (!batchData.isBatchIsNominationBatch()) {
            let notRespondedText = S.getLocaleText("courseManagementView.batchDetails.ignoredLabel");
            let declinedText = S.getLocaleText("courseManagementView.batchDetails.declinedLabel");

            if (batchToCreate.batchNominationCounts) {
                if (batchToCreate.batchNominationCounts.ignored > 0) {
                    notRespondedText = "{0} ({1})".format(S.getLocaleText("courseManagementView.batchDetails.ignoredLabel"), batchToCreate.batchNominationCounts.ignored);
                }
                if (batchToCreate.batchNominationCounts.declined > 0) {
                    declinedText = "{0} ({1})".format(S.getLocaleText("courseManagementView.batchDetails.declinedLabel"), batchToCreate.batchNominationCounts.declined);
                }
            }
            const instructorCount = batchToCreate.batchInstructors.length > 0 ? `(${batchToCreate.batchInstructors.length})` : "";
            tabs = tabs.concat([
                {
                    iconCls: "",
                    ctrCls: " normal-batch-invite",
                    name: notRespondedText,
                    active: (currentTab === 3),
                    data: 3
                },
                {
                    iconCls: "",
                    ctrCls: " normal-batch-invite",
                    name: declinedText,
                    active: (currentTab === 4),
                    data: 4
                },
                {
                    iconCls: "",
                    ctrCls: "",
                    name: `${S.getLocaleText("skillDetailedView.creation.instructorsheading")} ${instructorCount}`,
                    active: (currentTab === 5),
                    data: 5
                }
            ]);
        }

        return <div className="tab-cover" key={uiUpdateKey}>
            <TabbedComponent
                key={currentTab}
                ctrCls="col-xs-12 classroom-sessions-tabs new-tabs-container left-tab-switch"
                tabs={tabs}
                onTabSelection={this.changeTab}/>
        </div>
    },

    renderAvailableBatches: function () {
        var toRender = "";
        var currentMode = this.state.currentTab === 1
            ? Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED
            : Skilltron.model.skill.SkillModule.ParticipantMode.WAITING;
        if (this.state.showAvailableBatches) {
            toRender = <div className={"setting-overlay attachment-overlay batch-available-overlay"}>
                <SkilltronUI.view.skilldetail.BatchMoveComponent
                    moduleData={this.props.moduleData}
                    batchData={this.props.batchData}
                    currentMode={currentMode}
                    onClose={this.hideBatchMovePopup}
                    onMoveCompletion={this.onMoveCompletion}
                    user={this.props.user}
                    selectedUsers={this.state.selectedUsers}
                    userContext={this.props.userContext}/>
            </div>;
        }
        return toRender;
    },

    onMoveCompletion: function (movedBatchId, mode, userIds) {
        var batchToCreate = this.props.batchData;
        var currentTabUsers = [];
        userIds.forEach(function (userId) {
            if (parseInt(movedBatchId) !== batchToCreate.batchId) {
                batchToCreate.batchParticipants.findAndRemove(function (participantRecord) {
                    return participantRecord.userId === userId;
                });
            } else {
                var participantEntry = batchToCreate.batchParticipants.find(function (participantRecord) {
                    return participantRecord.userId === userId;
                });
                if (participantEntry) {
                    participantEntry.setParticipantMode(mode);
                }
            }
        });
        if (parseInt(movedBatchId) !== batchToCreate.batchId) {
            var modeToUpdate = Skilltron.model.skill.ModuleBatch.getParticipantModeText(this.state.currentTab);
            batchToCreate.updatebatchParticipantCountDetail(batchToCreate.batchParticipantCountDetail[modeToUpdate] - userIds.length, modeToUpdate);
            currentTabUsers = batchToCreate.batchParticipants;
            if (!batchToCreate.isBatchIsNominationBatch() && this.state.currentTab === 1 && batchToCreate.autoConfirmWaitlist) {
                var waitListParticipants = batchToCreate.getParticipantsInMode(Skilltron.model.skill.SkillModule.ParticipantMode.WAITING);
                var confirmedParticipants = waitListParticipants.slice(0, userIds.length);
                confirmedParticipants.forEach(function (participant) {
                    participant.setParticipantMode(Skilltron.model.skill.SkillModule.ParticipantMode.CONFIRMED);
                });
            }
        } else {
            var currentMode = Skilltron.model.skill.ModuleBatch.getParticipantModeText(this.state.currentTab);
            var modeToUpdate = Skilltron.model.skill.ModuleBatch.getParticipantModeText(mode);
            batchToCreate.updatebatchParticipantCountDetail(batchToCreate.batchParticipantCountDetail[currentMode] - userIds.length,currentMode);
            batchToCreate.updatebatchParticipantCountDetail(batchToCreate.batchParticipantCountDetail[modeToUpdate] ?
                batchToCreate.batchParticipantCountDetail[modeToUpdate]:0 + userIds.length,modeToUpdate);
            currentTabUsers = batchToCreate.batchParticipants.filter(function (user) {
                return user.participantMode !== mode;
            });
        }
        this.setState({
            showAvailableBatches: false,
            currentTab: currentTabUsers.length > 0 ? this.state.currentTab : 1,
            updateKey: new Date().valueOf()
        }, function () {
            this.props.onBatchUpdate(batchToCreate);
        });
    },

    exportInvalidUsersToExcel: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("analyticsView.completionRatioAnalytics.excelReport.exportingInProgress")
        });

        exportInvalidUserAsExcel({
            excelFields: getColumnsForExport(),
            data: getExcelDataToExport(this.state.invalidUsersToExport),
            workSheetName: "Invalid-Users"
        })
    },

    notifySelectedLearner (userDetails,_,cb) {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.notifyingUsers")
        });
        const userIdsToNotify = [...userDetails].map(user => user?.userId);
        const notificationData = {
            moduleId: this.props.moduleData.moduleId,
            batchId: this.props.batchData.batchId,
            notifyType: 3,
            usersToNotify: userIdsToNotify,
            isNominationBatch: this.props.batchData?.isBatchIsNominationBatch(),
            isReInvite: true
        };
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/notifyClassroomToLearners"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(notificationData),
            callback: () => {
                Skilltron.app.AppHelper.hideLoadingMask();
                this.props.toggleBackDatedBatchInviteToast(true);
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("skillDetailedView.creation.notResponsedNotificationSent", null, userIdsToNotify.length).format(userIdsToNotify.length)
                })
                this.setState({
                    selectedUsers: []
                }, cb?.())
            }
        }).submitRequest();
    },

    showInstructorSelectionPopup: function () {
        this.setState({
            showInstructorSelection: true
        });
    },

    hideInstructorSelection: function () {
        this.setState({
            showInstructorSelection: false
        });
    },

    renderInstructorSelection: function () {
        if (!this.state.showInstructorSelection) {
            return null;
        }
        const {user, moduleData, batchData} = this.props;
        const permissionIds = [
            Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_MODULES,
            Skilltron.model.CorpUser.SkillLevelPermissions.DELIVER_CLASSROOM_MODULES,
            Skilltron.model.CorpUser.SkillLevelPermissions.ADD_CLASSROOM_BATCHES
        ];
        return <div className={"setting-overlay participant-selection-overlay"}>
            <div className="col-xs-12 participants-invite-selection">
                <SkilltronUI.util.UserSelectionWidget
                    key={"userselection-{0}".format(moduleData.moduleId)}
                    user={user}
                    ctrCls=""
                    moduleId={moduleData.moduleId}
                    instructorBatchId={batchData.batchId}
                    proceedButtonLabel={this.getSearchWidgetTitleProceedButtonLabel}
                    onProcessSelection={this.onInstructorSelection}
                    onCancel={this.hideInstructorSelection}
                    extraQueryParams={{
                        restrictToMyUsers: user.isRestrictedAdminUser(),
                        skillFilterInfo: {
                            skillId: moduleData.skillId,
                            permissionIds: permissionIds
                        }
                    }}
                    toIncludeTeamFilter={true}
                    excludeLockedUsers={true}
                    />
            </div>
        </div>;
    },

    onInstructorSelection: function (instructorsData) {
        const {moduleData, batchData} = this.props;
        const batchInstructors = batchData.batchInstructors;
        instructorsData.forEach((instructorRecord) => {
            const instructor = {
                moduleId: moduleData.moduleId,
                batchId: (batchData.isNew) ? 0 : batchData.batchId,
                userName: instructorRecord.userName,
                userId: instructorRecord.userId,
                email: instructorRecord.email,
                metaInfo: ""
            };
            batchInstructors.push(new Skilltron.model.skill.ClassRoomParticipant(instructor));
        });
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("skillDetailedView.creation.addingInstructorsToBatch")
        });
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/addInstructorsToBatch"),
            parameterString: JSON.stringify(batchData),
            callback: () => {
                Skilltron.app.AppHelper.hideLoadingMask();
                this.setState({
                    currentTab: 5,
                    updateKey: new Date().valueOf()
                }, () => {
                    this.hideInstructorSelection();
                });
            }
        }).submitRequest();
    },

    deleteSelectedInstructors: function () {
        const { batchData} = this.props;
        const {selectedUsers} = this.state;
        this.hideDeleteConfirmation();
        const instructors = selectedUsers.map((selectedRow) => {
            return {batchId: batchData.batchId, instructorId: selectedRow.userId};
        });
        selectedUsers.forEach((selectedRow) => {
            batchData.batchInstructors.findAndRemove((instructorRecord) => {
                return instructorRecord.userId === selectedRow.userId;
            });
        });
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.creation.deletingInstructors")});
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/removeBatchInstructors"),
            parameterString: JSON.stringify(instructors),
            callback: () => {
                Skilltron.app.AppHelper.hideLoadingMask();
                this.setState({
                    updateKey: new Date().valueOf()
                });
            }
        }).submitRequest();
    },

    userAction: {
        ADD: 1,
        DELETE: 1
    }

});
