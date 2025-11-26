import AppHelper from "../../../AppHelper";
import FloatingMessageBox from "../../../components/FloatingMessageBox";
import Tag from "../../../components/disprz-components/Tag";
import { TagColor } from '@disprz/components';
import UserBulkActionOperationState from "../../../model/enum/UserBulkActionOperationState";


Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserAdministration = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.SearchWidgetUdfRefreshMixin],

    propTypes: {
        user: React.PropTypes.object
    },

    getInitialState: function () {
        this.userContextEnum = {
            1: S.getLocaleText("common.skillMaster"),
            2: S.getLocaleText("common.learner"),
            3: S.getLocaleText("common.administrator")
        };

        return {
            viewState: Skilltron.model.UserAdministrationViewTypes.ADMIN_TASKS_KIOSK, // 1 - Kiosk, 2 - Listing, 3 - Add / Edit Form, 4 - Add from Kiosk, 5 - List of Parsed Users from Excel, 6 - User import success, 7 - permission selection, 8 - parent users for import, 9 - Bulk users deactivate, 10 - parse manager mapping, 11- import bulk managers
            transitioningMessage: null,
            users: null,
            usersForImport: null,
            allContextsAndPermissions: [],
            organizationMetaFields: [],
            userSelectionsOnMainList: [], // Details on user selections in the list
            key: new Date().valueOf(),
            showUsersWithoutEmailModal: false,
            userStatusObject: { showUserStatusUpdateAlert: false, userStatus: "" },
            toShowUserDeletionAlert: false,
            toShowSendSMSAlert: false,
            selectedUsers: [], // to trigger welcome email
            usersImported: 0,
            toShowSendEmailForUnusedAccountAlert: false,
            unUsedUserAccountCount: 0,
            sendEmailForUnusedAccountParams: null,
            managerMappingListForImport: [],
            canImportManagers: false,
            editedUserId: null,
            toBulkUpdateStatusForUsers: false,
            usersToBulkUpdateStatus: null,
            showToast: false,
            statusForBulkUpdate: null,
            reporteesOfUsersSelectedForDeletionOrDeactivation: null,
            bulkImportStatus: UserBulkActionOperationState.NOT_STARTED,
            bulkUpdateStatus: UserBulkActionOperationState.NOT_STARTED,
            bulkImportProgressedData: null,
            bulkUpdateProgressedData: null,
            bulkImportProcessToken: null,
            bulkUpdateProcessToken: null
        };
    },

    componentDidMount: function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getManagerTypeDefinitions().then(function (managerTypes) {
            me.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                pageLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                canImportManagers: managerTypes.length > 0
            })
        });
        this.fetchBulkProcessStatus("BulkUserImport", "bulkImportStatus", "bulkImportProgressedData");
        this.fetchBulkProcessStatus("BulkUserUpdate", "bulkUpdateStatus", "bulkUpdateProgressedData");
    },
    fetchBulkProcessStatus(processName, importStatusStateKey, progressedDataStateKey) {
        const processRequest = {
            processToken: `${processName}-${this.props.user.userId}-${this.props.user.dbPointer}`,
        };
        const processTokenStateKey = processName === "BulkUserImport" ? "bulkImportProcessToken" : "bulkUpdateProcessToken";

        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/process/getUserImportProgressStatus"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(processRequest),
            callback: (data) => {
                const response = JSON.parse(data);
                this.setState({
                    [importStatusStateKey]: response?.processStatus,
                    [progressedDataStateKey]: response?.progressedData,
                    [processTokenStateKey]: processRequest.processToken
                });
            },
        }).submitRequest({
            errorHandler: function (status, statusText, responseText) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: responseText
            })}
        });
    },

    goBack: function () {
        this.setState({
            viewState: Skilltron.model.UserAdministrationViewTypes.IMPORTED_USER_LIST
        });
    },

    showFetchingMessage: function () {
        if (this.state.transitioningMessage)
        {
            return this.getCenteredMessageDisplay("col-xs-12 user-admin-section", this.state.transitioningMessage, true);
        }
        return this.getCenteredMessageDisplay("col-xs-12 user-admin-section", S.getLocaleText("admin.userAdministration.fetchingMessage"), true);
    },

    showEmptyData: function () {
        return null;
    },

    showData: function () {
        switch (this.state.viewState)
        {
            case Skilltron.model.UserAdministrationViewTypes.ADMIN_TASKS_KIOSK:
                return this.showKiosk();
            case Skilltron.model.UserAdministrationViewTypes.USER_LIST:
                return this.showUserSearchWidget();
            case Skilltron.model.UserAdministrationViewTypes.ADD_USER_VIEW_FROM_USER_LIST:
                return this.showUserManipulationScreen(this.backToListing, Skilltron.model.UserAdministrationViewTypes.USER_LIST, true);
            case Skilltron.model.UserAdministrationViewTypes.EDIT_USER_VIEW:
                return this.showUserManipulationScreen(this.backToListing, Skilltron.model.UserAdministrationViewTypes.USER_LIST, false, true);
            case Skilltron.model.UserAdministrationViewTypes.ADD_USER_VIEW:
                return this.showUserManipulationScreen(this.backToKiosk, Skilltron.model.UserAdministrationViewTypes.ADMIN_TASKS_KIOSK, true);
            case Skilltron.model.UserAdministrationViewTypes.IMPORTED_USER_LIST:
                return this.showUserListForImport();
            case Skilltron.model.UserAdministrationViewTypes.USER_PERMISSION_SELECTION:
                return this.showPermissionSelection();
            case Skilltron.model.UserAdministrationViewTypes.IMPORTED_MANAGER_MAPPING_LIST:
                return this.showManagerMappingListForImport();
            case Skilltron.model.UserAdministrationViewTypes.MANGER_MAPPING_IMPORT_SUCCESS_MESSAGE:
                return this.showManagerMappingSuccessMessage();
            case Skilltron.model.UserAdministrationViewTypes.PROCTORED_DASHBOARD:
                return <SkilltronUI.view.admin.ProctoredDashboard />;
            case Skilltron.model.UserAdministrationViewTypes.BULK_USERS_STATUS_UPDATE_VIEW:
                return (<div className="full-height">
                    {this.showUserListForBulkStatusUpdate()}
                    {this.checkAndRenderBulkStatusUpdateUsersConfirmation()}
                </div>);
            case Skilltron.model.UserAdministrationViewTypes.BULK_UPDATE_SPECIFIC_FIELDS:
                return this.showUserListForImport(true);
        }
    },

    promptForUserImportExcelFileSelection: function (userStatusToUpdate) {
        this.setState({ statusForBulkUpdate: userStatusToUpdate });
        if (!this.state.localFileSelector)
        {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else
        {
            this.state.localFileSelector.openFileBrowser();
        }
    },

    onLocalFileSelected: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({ text: S.getLocaleText("common.processingExcel") });
        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/user/fetchExistingUsersByImport?excludeUserStatus=${this.state.statusForBulkUpdate}`),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result); // parsedResult contains a stringified object
                var resultUsers = JSON.parse(parsedResult);
                if (resultUsers.length > 0)
                {
                    me.setState({
                        viewState: Skilltron.model.UserAdministrationViewTypes.BULK_USERS_STATUS_UPDATE_VIEW,
                        usersToBulkUpdateStatus: resultUsers
                    })
                } else
                {
                    me.state.statusForBulkUpdate === Skilltron.model.User.UserStatus.INACTIVE ?
                        Skilltron.app.AppHelper.showUserAlert({ messageText: S.getLocaleText("widgets.userSelectionWidget.notExistingUsersMsg") }) :
                        Skilltron.app.AppHelper.showUserAlert({ messageText: S.getLocaleText("admin.userAdministration.userAlreadyActivatedMessage") });
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage;
                try
                {
                    switch (response.errorCode)
                    {
                        case "USER_COUNT_LIMIT_EXCEEDED":
                            errorMessage = S.getLocaleText("admin.userAdministration.bulkUploadLimitExceedMessage");
                            break;
                        case "USERS_HAVE_REPORTEES":
                            let message = JSON.parse(response.message)
                            me.setState({
                                reporteesOfUsersSelectedForDeletionOrDeactivation: message.usersWithReportees
                            }, function () {
                                errorMessage = (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                                    <SkilltronUI.util.CorporateUserConfirmationAlert
                                        messageText={<span>{S.getLocaleText("admin.userAdministration.usersDeactivationErrorMsg1").format(message.usersWithReportees.length, message.totalUsersCount)}
                                            <a onClick={this.downloadExcelTemplate}>{S.getLocaleText("admin.userAdministration.excel")}</a>{S.getLocaleText("admin.userAdministration.usersDeactivationErrorMsg2")}</span>}
                                        displayNoButton={false}
                                        yesButtonText="common.okayButton"
                                        onSubmit={function () {
                                            Skilltron.app.AppHelper.hideUserAlert();
                                        }} />
                                </SkilltronUI.util.LocalizedOverlay>)
                            })
                            break;
                        case "EMPTY_EXCEL":
                            errorMessage = S.getLocaleText("common.emptyExcel")
                            break;
                        case "ACCESS_DENIED_CREATE_OR_EDIT_USER":
                            errorMessage = S.getLocaleText("common.accessDeniedErrorMessage")
                        default:
                            errorMessage = S.getLocaleText("common.genericErrorMessage");
                            break;
                    }
                } catch (error)
                {
                    errorMessage = S.getLocaleText("common.genericErrorMessage");
                }
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({ messageText: errorMessage });
            }
        });
    },

    getProceedButtonLabel: function () {
        return S.getLocaleText("admin.userAdministration.triggerMail");
    },

    resetBulkImportState: function (isUserUpdate) {
        this.setState({
            [isUserUpdate ? "bulkUpdateStatus" : "bulkImportStatus"]: UserBulkActionOperationState.NOT_STARTED,
            [isUserUpdate ? "bulkUpdateProgressedData" : "bulkImportProgressedData"]: null,
            [isUserUpdate ? "bulkUpdateProcessToken" : "bulkImportProcessToken"]: null,
        });
    },

    checkAndRendererForListTypeMetaFields: function (columns) {
        columns.forEach(function (column) {
            var metaFieldDetail = this.state.organizationMetaFields.find(function (metaField) {
                return column.name === metaField.fieldName;
            });
            if (metaFieldDetail)
            {
                if (metaFieldDetail.isListType())
                {
                    column.renderer = function (data) {
                        var metaValue = metaFieldDetail.allowedValues.find(function (allowedValue) {
                            // There maybe an assumption here that list item values are unique
                            return allowedValue.listItemValue ===
                                data[Skilltron.model.UserDefinedField.getFormattedFieldKey(metaFieldDetail.fieldName)];
                        });
                        return (metaValue) ? metaValue.listItemValue : "";
                    };
                }
            }
        }, this);
        return columns;
    },

    checkUserEmailForAction: function (selectedUsers) {
        this.sendEmailForSelectedUsers(selectedUsers);
        /**
         * COMMENTED BELOW CODE: Ignore validation for user email.
         * It will be handled in backend. Only users with email id will be sent mail.
         var usersWithoutEmail = selectedUsers.filter(function (user) {
            return !user.email;
        });

         if (usersWithoutEmail.length !== 0) {
            this.setState({
                showUsersWithoutEmailModal: true,
                selectedUsers: selectedUsers
            });
        } else {
            this.sendEmailForSelectedUsers(selectedUsers);
        }
         */
    },

    getUserWelcomeEmailCheckModal: function () {
        if (!this.state.showUsersWithoutEmailModal)
        {
            return "";
        }

        var selectedUsers = this.state.selectedUsers;
        var usersWithoutEmail = [];
        selectedUsers.forEach(function (user) {
            if (!user.email)
            {
                usersWithoutEmail.push(user.userFullName);
            }
        });

        var windowMessage = usersWithoutEmail.length === selectedUsers.length
            ? S.getLocaleText("admin.userAdministration.allUsersWithoutEmailMsg")
            : S.getLocaleText("admin.userAdministration.belowUsersWithoutEmailMsg"),
            windowHeading = usersWithoutEmail.length === selectedUsers.length ? <h2>Sorry!</h2> : null;

        var usersList = usersWithoutEmail.length !== selectedUsers.length ?
            <div className="users-list">{usersWithoutEmail.join(' , ')}</div> : null;

        return (
            <div className="user-without-email-modal-overlay">
                <div className="user-without-email-modal">
                    {windowHeading}
                    <div className="desc-text">{windowMessage}</div>
                    {usersList}
                    <AppButton buttonLabel={S.getLocaleText("common.okayButton")} buttonIconCls="icon-okay"
                        clickHandler={this.hideUserEmailCheckModal} />
                </div>
            </div>
        );
    },

    hideUserEmailCheckModal: function () {
        var selectedUsers = this.state.selectedUsers;

        var usersWithoutEmail = selectedUsers.filter(function (user) {
            return !user.email;
        });
        this.setState({
            showUsersWithoutEmailModal: false
        });
        if (usersWithoutEmail.length !== selectedUsers.length)
        {
            var me = this;
            setTimeout(function () {
                me.sendEmailForSelectedUsers(selectedUsers);
            }, 300);
        }
    },

    sendEmailForUnusedUsers: function () {
        var userCount = this.state.unUsedUserAccountCount;

        if (userCount === 0)
        {
            Skilltron.app.AppHelper.showUserAlert({ messageText: S.getLocaleText("admin.userAdministration.selectUsers") });
            return;
        }

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("admin.userAdministration.triggerMailForUnusedAccountsInProgress")
        });

        var me = this;
        var sendEmailForUnusedUsers = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/triggerUnusedEmailForUsers"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(me.state.sendEmailForUnusedAccountParams),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    key: new Date().valueOf(),
                    toShowSendEmailForUnusedAccountAlert: false
                });
            }
        });
        sendEmailForUnusedUsers.submitRequest();
    },

    sendEmailForSelectedUsers: function (selectedUsers) {
        var userCount = selectedUsers.length;

        if (userCount === 0)
        {
            Skilltron.app.AppHelper.showUserAlert({ messageText: S.getLocaleText("admin.userAdministration.selectUsers") });
            return;
        }

        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("admin.userAdministration.triggerMailInProgress").format(userCount)
        });

        var selectedUserIds = selectedUsers.map(function (user) {
            return user.userId;
        });
        var me = this;
        var sendWelcomeEmailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/triggerWelcomeEmailForUsers"),
            parameterString: JSON.stringify(selectedUserIds),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({
                    userSelectionsOnMainList: [],
                    key: new Date().valueOf(),
                    toShowSendEmailForUnusedAccountAlert: false
                });
            }
        });
        sendWelcomeEmailOperation.submitRequest();
    },

    displayUserStatusUpdateAlert: function (selectedUsers, status) {
        if (selectedUsers.length > 0)
        {
            var usersList = this.state.toBulkUpdateStatusForUsers === true ? selectedUsers : this.state.userSelectionsOnMainList;
            var selectedUserIds = usersList.map(function (user) {
                return parseInt(user.userId);
            });
            if (selectedUserIds.contains(this.props.user.userId))
            {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("admin.userAdministration.cannotIncludeOwnAccountMsg")
                });
                return;
            }

            this.setState({
                userStatusObject: { showUserStatusUpdateAlert: true, userStatus: status },
                selectedUsers: selectedUsers
            });
        }
    },

    displayDeleteUsersAlert: function (selectedUsers) {
        if (selectedUsers.length > 0)
        {
            var selectedUserIds = this.state.userSelectionsOnMainList.map(function (user) {
                return parseInt(user.userId);
            });
            if (selectedUserIds.contains(this.props.user.userId))
            {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("admin.userAdministration.cannotIncludeOwnAccountMsg")
                });
                return;
            }

            this.setState({
                toShowUserDeletionAlert: true,
                selectedUsers: selectedUsers
            });
        }
    },

    displaySendSMSAlert: function (selectedUsers) {
        if (selectedUsers.length > 0)
        {
            this.setState({
                toShowSendSMSAlert: true,
                selectedUsers: selectedUsers
            });
        }
    },

    displaySendEmailForUnusedAccountAlert: function (selectedUsers, searchData) {
        var me = this, params = null, userSearchRequest = {};
        if (searchData !== "notify")
        {
            userSearchRequest = Utils.extend(userSearchRequest, searchData);
        }
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("admin.userAdministration.checkingUnusedAccountsMsg")
        });
        if (searchData !== "notify" || selectedUsers.length > 0)
        {
            params = {
                userSearchRequest: searchData !== "notify" ? userSearchRequest : null,
                selectedUsers: selectedUsers.length > 0 ? selectedUsers.map(u => u.userId) : null
            }
        }
        var getUnusedAccountUsersDetailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUnusedAccountOfUsers"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(userSearchRequest),
            callback: function (data) {
                var response = JSON.parse(data);
                me.setState({
                    toShowSendEmailForUnusedAccountAlert: true,
                    unUsedUserAccountCount: response,
                    sendEmailForUnusedAccountParams: params
                }, function () {
                    Skilltron.app.AppHelper.hideLoadingMask();
                });
            }
        });
        getUnusedAccountUsersDetailOperation.submitRequest();
    },

    hideUserStatusUpdateAlert: function () {
        this.setState({
            userStatusObject: { showUserStatusUpdateAlert: false, userStatus: "" }
        });
    },

    checkAndRenderUserStatusUpdateConfirmation: function () {
        var toRender = "";
        if (this.state.userStatusObject.showUserStatusUpdateAlert)
        {
            var confirmationMsg = '';
            if (this.state.userStatusObject.userStatus === "active")
            {
                confirmationMsg = S.getLocaleText("admin.userAdministration.accountActivateConfirmationMsg");
            } else if (this.state.userStatusObject.userStatus === "inactive-360users")
            {
                confirmationMsg = S.getLocaleText("admin.userAdministration.accountDeactivateFor360UsersConfirmationMsg").format(this.state.selectedUsers.length);
            } else
            {
                confirmationMsg = S.getLocaleText("admin.userAdministration.accountDeactivateConfirmationMsg");
            }

            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={confirmationMsg}
                        onCancel={this.hideUserStatusUpdateAlert}
                        onSubmit={this.triggerUserStatusUpdate.bind(null, this.state.userStatusObject.userStatus)} />
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    checkAndRenderBulkStatusUpdateUsersConfirmation: function () {
        var toRender = "";
        if (this.state.toBulkUpdateStatusForUsers)
        {
            var confirmationMsg = "";
            if (this.state.statusForBulkUpdate === Skilltron.model.User.UserStatus.INACTIVE)
                confirmationMsg = this.state.usersToBulkUpdateStatus.length === 1 ? S.getLocaleText("admin.userAdministration.bulkDeactivationConfirmationAlertMsg.singular") :
                    S.getLocaleText("admin.userAdministration.bulkDeactivationConfirmationAlertMsg.plural").format(this.state.usersToBulkUpdateStatus.length);
            else
                confirmationMsg = this.state.usersToBulkUpdateStatus.length === 1 ? S.getLocaleText("admin.userAdministration.bulkActivationConfirmationAlertMsg.singular") :
                    S.getLocaleText("admin.userAdministration.bulkActivationConfirmationAlertMsg.plural").format(this.state.usersToBulkUpdateStatus.length);
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={confirmationMsg}
                        onCancel={this.hideBulkUserStatusUpdateAlert}
                        onSubmit={this.triggerUserStatusUpdate.bind(null, this.state.userStatusObject.userStatus)} />
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    hideUserDeletionAlert: function () {
        this.setState({
            toShowUserDeletionAlert: false
        });
    },

    hideBulkUserStatusUpdateAlert: function () {
        this.setState({
            toBulkUpdateStatusForUsers: false,
            userStatusObject: { showUserStatusUpdateAlert: false, userStatus: "" }
        });
    },

    checkAndRenderUserDeletionConfirmation: function () {
        var message = (
            <div>
                <div className="title alert-text">
                    {
                        this.state.selectedUsers.length === 1 ?
                            S.getLocaleText("admin.userAdministration.accountDeleteConfirmationMsg.title.singular").format(this.state.selectedUsers[0]?.userName) :
                            this.state.selectedUsers[0]?.hasOwnProperty('userName') ?
                                S.getLocaleText("admin.userAdministration.accountDeleteConfirmationMsg.title.pluralWithName").format(this.state.selectedUsers[0]?.userName, this.state.selectedUsers.length - 1) :
                                S.getLocaleText("admin.userAdministration.accountDeleteConfirmationMsg.title.plural").format(this.state.selectedUsers.length)
                    }
                </div>
                <div>
                    {
                        this.state.selectedUsers.length === 1 ?
                            S.getLocaleText("admin.userAdministration.accountDeleteConfirmationMsg.message.singular").format(this.state.selectedUsers[0]?.userName) :
                            this.state.selectedUsers[0]?.hasOwnProperty('userName') ?
                                S.getLocaleText("admin.userAdministration.accountDeleteConfirmationMsg.message.pluralWithName").format(this.state.selectedUsers[0]?.userName, this.state.selectedUsers.length - 1) :
                                S.getLocaleText("admin.userAdministration.accountDeleteConfirmationMsg.message.plural").format(this.state.selectedUsers.length)
                    }
                    <span className="alert-text"> {S.getLocaleText("admin.userAdministration.accountDeleteConfirmationMsg.highlightMsg")}</span>
                </div>
            </div>
        );
        var toRender = "";
        if (this.state.toShowUserDeletionAlert)
        {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={message}
                        yesButtonText={S.getLocaleText("common.cancelButton").toLocaleUpperCase()}
                        noButtonText={S.getLocaleText("common.delete").toLocaleUpperCase()}
                        onSubmit={this.hideUserDeletionAlert}
                        onCancel={this.deleteSelectedUsers.bind(null, this.state.selectedUsers)} />
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    hideSendSMSAlert: function () {
        this.setState({
            toShowSendSMSAlert: false
        });
    },

    hideSendEmailForUnusedAccountAlert: function () {
        this.setState({
            toShowSendEmailForUnusedAccountAlert: false
        });
    },

    checkAndRenderSendSMSConfirmation: function () {
        var toRender = "";
        if (this.state.toShowSendSMSAlert)
        {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={S.getLocaleText("admin.userAdministration.sendSMSConfirmationMsg")}
                        onCancel={this.hideSendSMSAlert}
                        onSubmit={this.sendSMSToSelectedUsers.bind(null, this.state.selectedUsers)} />
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    checkAndRenderSendEmailForUnusedAccountAlert: function () {
        var toRender = "";
        var isSelectedUserHasUnusedAccount = this.state.unUsedUserAccountCount > 0;
        var sendEmailForUnusedAccountParams = this.state.sendEmailForUnusedAccountParams;
        let selectedUsersCountLimitExceeded = sendEmailForUnusedAccountParams?.selectedUsers?.length > 0 && sendEmailForUnusedAccountParams?.selectedUsers?.length > 100;
        var msg = "";
        if (!isSelectedUserHasUnusedAccount)
        {
            msg = S.getLocaleText("admin.userAdministration.noUnusedAccountsMsg");
        }
        else
        {
            if (sendEmailForUnusedAccountParams == null)
                msg = S.getLocaleText("admin.userAdministration.triggerEmailUnusedAccountMsg1");
            else if (selectedUsersCountLimitExceeded)
                msg = S.getLocaleText("admin.userAdministration.triggerEmailUnusedAccountMsg4");
            else if (sendEmailForUnusedAccountParams.selectedUsers?.length > 0)
                msg = S.getLocaleText("admin.userAdministration.triggerEmailUnusedAccountMsg2");
            else
                msg = S.getLocaleText("admin.userAdministration.triggerEmailUnusedAccountMsg3");
        }
        var clickHandler = !selectedUsersCountLimitExceeded && isSelectedUserHasUnusedAccount ? this.sendEmailForUnusedUsers : this.hideSendEmailForUnusedAccountAlert;

        if (this.state.toShowSendEmailForUnusedAccountAlert)
        {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={msg}
                        onCancel={this.hideSendEmailForUnusedAccountAlert}
                        onSubmit={clickHandler}
                        yesButtonText={!selectedUsersCountLimitExceeded && isSelectedUserHasUnusedAccount ? "common.proceed" : "common.okayButton"}
                        displayNoButton={!selectedUsersCountLimitExceeded && isSelectedUserHasUnusedAccount}
                        noButtonText={"common.cancelButton"} />
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },

    triggerUserStatusUpdate: function (userStatus) {
        this.hideUserStatusUpdateAlert();
        var isActive = userStatus === "active";
        var toBulkUpdateStatusForUsers = this.state.toBulkUpdateStatusForUsers;
        Skilltron.app.AppHelper.showLoadingMask({
            text: isActive ? S.getLocaleText("admin.userAdministration.updatingUsersToActiveMsg") : S.getLocaleText("admin.userAdministration.updatingUsersToInactiveMsg")
        });
        var userStatusToBeChanged = isActive ? Skilltron.model.User.UserStatus.ACTIVE : Skilltron.model.User.UserStatus.INACTIVE;
        var request = {
            userStatus: userStatusToBeChanged,
            userIds: this.state.selectedUsers.map(function (user) {
                return user.userId;
            })
        };

        var me = this;
        var userStatusUpdateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/{0}".format(toBulkUpdateStatusForUsers ? "updateUserStatusForUsersInThread" : "updateUserStatusForUsers")),
            parameterString: JSON.stringify(request),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(responseText);

                me.setState({
                    userSelectionsOnMainList: [],
                    key: new Date().valueOf(),
                    viewState: Skilltron.model.UserAdministrationViewTypes.USER_LIST,
                    toBulkUpdateStatusForUsers: false,
                    statusForBulkUpdate: null,
                    userStatusObject: { showUserStatusUpdateAlert: false, userStatus: "" }
                }, function () {
                    if (toBulkUpdateStatusForUsers)
                    {
                        if (userStatus === Skilltron.model.user.userStatus.INACTIVE)
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: S.getLocaleText("admin.userAdministration.bulkDeactivationInBackgroundMsg")
                            });
                        else
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: S.getLocaleText("admin.userAdministration.bulkActivationInBackgroundMsg")
                            });
                    }
                });
            }
        });
        userStatusUpdateOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var result = JSON.parse(responseText);
                var messagetoShow = result.exceptionMessage != null ? result.exceptionMessage : result.message;
                if (result?.errorCode == "USERS_HAVE_REPORTEES")
                {
                    let errorMessage = JSON.parse(result.message);
                    me.setState({
                        reporteesOfUsersSelectedForDeletionOrDeactivation: errorMessage.usersWithReportees
                    }, function () {
                        messagetoShow = (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                            <SkilltronUI.util.CorporateUserConfirmationAlert
                                messageText={<span>{S.getLocaleText("admin.userAdministration.usersDeactivationErrorMsg1").format(errorMessage.usersWithReportees.length, request.userIds.length)}
                                    <a onClick={this.downloadExcelTemplate}>{S.getLocaleText("admin.userAdministration.excel")}</a>{S.getLocaleText("admin.userAdministration.usersDeactivationErrorMsg2")}</span>}
                                displayNoButton={false}
                                yesButtonText="common.okayButton"
                                onSubmit={function () {
                                    Skilltron.app.AppHelper.hideUserAlert();
                                }} />
                        </SkilltronUI.util.LocalizedOverlay>)
                    })
                }
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: messagetoShow
                })
            }
        });
    },

    getUserListingWidgetTitle: function (totalUserCount) {
        return S.getLocaleText("admin.userAdministration.userListTitle").format(totalUserCount, totalUserCount === 1 ? S.getLocaleText("common.singleUser") : S.getLocaleText("common.multipleUsers"));
    },

    showKiosk: function () {
        const piiMessageDetails = AppHelper.getPIIFloatingMessageDetails();
        const isPrivacyControlEnabled = this.props.user.isPrivacyControlEnabled()
        return <div className={isPrivacyControlEnabled ? "pii-message" : "pii-message-hidden"}>
            {isPrivacyControlEnabled && <FloatingMessageBox
                ctrCls="pii-message-user"
                type="info"
                messageTitle={piiMessageDetails.messageTitle}
                message={piiMessageDetails.message}
                includeDefinition={true}
                definitionTitle={piiMessageDetails.definitionTitle}
                definition={piiMessageDetails.definition}
            />}
            <Scrollbars>
                <SkilltronUI.view.admin.UserAdminTasksKiosk user={this.props.user}
                    onSearch={this.enterSearchAndListingMode}
                    onAddNewUser={this.enterUserAdditionFromKiosk}
                    onProctored={this.enterProctoredMode}
                    onBulkAddNewUsers={this.proceedToDisplayUserListForImport}
                    onBulkManagerMapping={this.proceedToDisplayManagerMappingListForImport}
                    canImportManagers={this.state.canImportManagers}
                    bulkImportStatus={this.state.bulkImportStatus}
                    bulkUpdateStatus={this.state.bulkUpdateStatus}
                    bulkImportProgressedData={this.state.bulkImportProgressedData}
                    bulkUpdateProgressedData={this.state.bulkUpdateProgressedData}
                    bulkImportProcessToken={this.state.bulkImportProcessToken}
                    bulkUpdateProcessToken={this.state.bulkUpdateProcessToken}
                    resetBulkImportState={this.resetBulkImportState}/>
            </Scrollbars>
        </div>
    },

    enterSearchAndListingMode: function () {
        this.setState({
            viewState: Skilltron.model.UserAdministrationViewTypes.USER_LIST,
            allContextsAndPermissions: []
        });
    },
    enterProctoredMode: function () {
        this.setState({
            viewState: Skilltron.model.UserAdministrationViewTypes.PROCTORED_DASHBOARD
        });
    },
    enterUserAdditionFromKiosk: function () {
        this.setState({
            viewState: Skilltron.model.UserAdministrationViewTypes.ADD_USER_VIEW,
            allContextsAndPermissions: []
        });
    },

    proceedToDisplayUserListForImport: function (usersForImport, isBulkUpdateSpecificFields = false) {
        const userLicenseUdfId = this.props.user.getUserLicenseUdfId();
        var me = this;
        this.setState({
            viewState: isBulkUpdateSpecificFields ? Skilltron.model.UserAdministrationViewTypes.BULK_UPDATE_SPECIFIC_FIELDS : Skilltron.model.UserAdministrationViewTypes.IMPORTED_USER_LIST,
            usersForImport: usersForImport,
            showToast: userLicenseUdfId > 0
        }, function () {
            if (!!me.state.showToast)
            {
                this.toastTimeout = setTimeout(() => {
                    this.hideToast();
                }, 10000);
            }
        });
    },

    proceedToDisplayManagerMappingListForImport: function (managerMappingListForImport) {

        if (managerMappingListForImport.length === 0 || managerMappingListForImport[0].managers.length === 0)
        {
            this.setState({
                viewState: Skilltron.model.UserAdministrationViewTypes.ADMIN_TASKS_KIOSK,
                userSelectionsOnMainList: [],
                allContextsAndPermissions: []
            }, function () {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay">
                            <SkilltronUI.util.CorporateUserConfirmationAlert
                                ctrCls={"new-delete-box delete-confirm-box"}
                                displayNoButton={false}
                                yesButtonText={S.getLocaleText("common.okayButton")}
                                onSubmit={this.hideAlertOverlay}
                                messageText={S.getLocaleText("admin.userAdministration.emptyManagerMappingList")} />
                        </SkilltronUI.util.LocalizedOverlay>
                    )
                })
            });
        } else
        {
            this.setState({
                viewState: Skilltron.model.UserAdministrationViewTypes.IMPORTED_MANAGER_MAPPING_LIST,
                managerMappingListForImport: managerMappingListForImport
            })
        }
    },

    enterUserAddition: function () {
        this.setState({
            viewState: Skilltron.model.UserAdministrationViewTypes.ADD_USER_VIEW_FROM_USER_LIST,
            allContextsAndPermissions: []
        });
    },

    updateUserSelectionsOnMainList: function (selectedRows) {
        this.setState({
            userSelectionsOnMainList: selectedRows
        });
    },

    enterUserModification: function (userToModify) {
        this.setState({
            viewState: Skilltron.model.UserAdministrationViewTypes.EDIT_USER_VIEW,
            editedUserId: userToModify.userId,
        });
    },

    deleteSelectedUsers: function (selectedRows) {
        this.setState({
            toShowUserDeletionAlert: false
        });
        if (selectedRows.length > 0)
        {
            var me = this;
            var userIds = selectedRows.map(function (selectedRow) {
                return selectedRow.userId;
            });
            if (userIds.contains(this.props.user.userId))
            {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("admin.userAdministration.cannotIncludeOwnAccountMsg")
                });
                return;
            }

            Skilltron.app.AppHelper.showLoadingMask({ text: S.getLocaleText("admin.userAdministration.deleteUsersInProgress") });

            var deleteUserOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/deleteUser"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(userIds),
                suppressEvents: true, // In order to explicitly handle any error from server-side operation
                callback: function (response) {
                    var result = JSON.parse(response);
                    if (result.executed)
                    {
                        if (result.adminUserNameIfExists)
                        {
                            const confirmationMsg = <div>
                                {S.getLocaleText("skillsView.errorMessage.transferTrainerAuthority")}
                                <span className="alert-text">{result.adminUserNameIfExists}</span>
                            </div>
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                                    <SkilltronUI.util.CorporateUserConfirmationAlert
                                        messageText={confirmationMsg}
                                        yesButtonText={S.getLocaleText("common.okayButton")}
                                        displayNoButton={false}
                                        onSubmit={Skilltron.app.AppHelper.hideUserAlert}
                                    />
                                </SkilltronUI.util.LocalizedOverlay>
                            });
                        }
                        if (result.presenterInLiveModuleUsers.length > 0)
                        {
                            var userNames = result.presenterInLiveModuleUsers.map(function (presenterUserInfo) {
                                return presenterUserInfo.firstName + " " + presenterUserInfo.lastName;
                            });
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: S.getLocaleText("skillsView.errorMessage.presenterUserDeleteByAdmin", null, result.presenterInLiveModuleUsers.length).format(userNames.join(","))
                            });
                        }
                        if (result.assignmentGradedUsers.length > 0)
                        {
                            userNames = result.assignmentGradedUsers.map(function (presenterUserInfo) {
                                return presenterUserInfo.firstName + " " + presenterUserInfo.lastName;
                            });
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: S.getLocaleText("skillsView.errorMessage.assignmentGradedUserDeleteByAdmin", null, result.assignmentGradedUsers.length).format(userNames.join(","))
                            });
                        }
                        if (result.evaluatorIn360FeedbackUsers.length > 0)
                        {
                            me.displayUserStatusUpdateAlert(result.evaluatorIn360FeedbackUsers, "inactive-360users");
                        }
                        me.setState({
                            viewState: Skilltron.model.UserAdministrationViewTypes.USER_LIST,
                            userSelectionsOnMainList: [],
                            key: new Date().valueOf()
                        });
                        Skilltron.app.AppHelper.hideLoadingMask();
                    }
                }
            });
            deleteUserOperation.submitRequest({
                scope: this,
                errorHandler: function (status, statusText, responseText) {
                    var result = JSON.parse(responseText);
                    if(result.errorCode == "ACCESS_DENIED_DELETE_USER"){
                        let errorMessage = S.getLocaleText("common.accessDeniedErrorMessage")
                        Skilltron.app.AppHelper.showUserAlert({ messageText: errorMessage });
                    }
                    else if (result.errorCode == "USERS_HAVE_REPORTEES")
                    {
                        let errorMessage = JSON.parse(result?.message);
                        me.setState({
                            reporteesOfUsersSelectedForDeletionOrDeactivation: errorMessage.usersWithReportees
                        }, function () {
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: (<SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                                    <SkilltronUI.util.CorporateUserConfirmationAlert
                                        messageText={<span>{S.getLocaleText("admin.userAdministration.usersDeletionErrorMsg1").format(errorMessage.usersWithReportees.length, selectedRows.length)}
                                            <a onClick={this.downloadExcelTemplate}>{S.getLocaleText("admin.userAdministration.excel")}</a>{S.getLocaleText("admin.userAdministration.usersDeletionErrorMsg2")}</span>}
                                        displayNoButton={false}
                                        yesButtonText="common.okayButton"
                                        onSubmit={function () {
                                            Skilltron.app.AppHelper.hideUserAlert();
                                        }} />
                                </SkilltronUI.util.LocalizedOverlay>)
                            });
                        })
                    }
                    else
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: result?.exceptionMessage || S.getLocaleText("connectivityHelper.somethingSeemsToBeAmiss")
                        });
                }
            });
        }
    },

    sendSMSToSelectedUsers: function (selectedRows) {
        this.setState({
            toShowSendSMSAlert: false
        });
        if (selectedRows.length > 0)
        {
            var userIds = selectedRows.map(function (selectedRow) {
                return selectedRow.userId;
            });

            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("admin.userAdministration.sendSMSOperationInProgress")
            });

            var smsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/triggerWelcomeSmsForUsers"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(userIds),
                suppressEvents: true, // In order to explicitly handle any error from server-side operation
                callback: function (response) {
                    var result = JSON.parse(response); // boolean
                    if (result)
                    {
                        Skilltron.app.AppHelper.hideLoadingMask();
                    }
                }
            });
            smsOperation.submitRequest();
        }
    },

    showUserSearchWidget: function () {
        var me = this;
        var additionalOptions = [];
        if(this.props.user.hasAddUserAccess()){
            additionalOptions.push({
                value: "add",
                displayValue: S.getLocaleText("admin.userAdministration.addUser"),
                ctrCls: "add-user-option",
                iconCls: "icon-add",
                trigger: this.enterUserAddition,
                disableItem: false
            })
        }
        //notify option is available to all admins
        additionalOptions.push({
            value: "notify",
            displayValue: S.getLocaleText("admin.userAdministration.notifyUnusedAccounts"),
            ctrCls: "notify-user-option",
            iconCls: "icon-invite",
            trigger: this.displaySendEmailForUnusedAccountAlert,
            toIncludeSelectedFilters: true,
            disableItem: false
        })
        if(this.props.user.hasEditUserAccess()){
            additionalOptions.push({
                value: "active",
                displayValue: S.getLocaleText("admin.userAdministration.activeUser"),
                ctrCls: "make-user-active-option",
                iconCls: "icon-correct",
                trigger: this.displayUserStatusUpdateAlert,
                disableItem: true
            })
        }
        if(this.props.user.hasEditUserAccess()){
            additionalOptions.push({
                value: "inactive",
                displayValue: S.getLocaleText("admin.userAdministration.inactiveUser"),
                ctrCls: "make-user-inactive-option",
                iconCls: "icon-not-allowed",
                trigger: this.displayUserStatusUpdateAlert,
                disableItem: true
            })
        }
        if(this.props.user.hasDeleteUserAccess()){
            additionalOptions.push({
                value: "delete",
                displayValue: S.getLocaleText("common.delete"),
                ctrCls: "delete-user-option",
                iconCls: "icon-trash",
                trigger: this.displayDeleteUsersAlert,
                disableItem: true
            })
        }
        if (this.props.user.isSMSNotificationsEnabled())
        {
            additionalOptions.push({
                value: "welcomesms",
                displayValue: S.getLocaleText("admin.userAdministration.welcomesms"),
                ctrCls: "welcome-sms-option",
                iconCls: "icon-unread-message",
                trigger: this.displaySendSMSAlert,
                disableItem: true
            });
        }

        var additionalColumns = [
            {
                fieldDisplayName: S.getLocaleText("admin.userAdministration.allowedViews"),
                sortable: false,
                fieldKey: "views",
                renderer: function (data) {
                    var views = "";
                    var allowedViews = [];
                    var allowedContexts = JSON.parse(data.userContexts);
                    allowedContexts.forEach(function (id) {
                        var allowedContextInfo = me.userContextEnum[id];
                        if (!!allowedContextInfo)
                        {
                            allowedViews.push(S.getLocaleText("admin.userAdministration.allowedContextViewLabel")
                                .format(Skilltron.app.TerminologyHelper.curateTerms(allowedContextInfo)));
                        }
                    });
                    views = allowedViews.join(", ");
                    return views;
                }
            }, {
                fieldDisplayName: S.getLocaleText("common.userStatus"),
                fieldKey: "status",
                renderer: function (data) {
                    var status = Object.keys(Skilltron.model.User.UserStatus)
                        .filter(function (k) {
                            return Skilltron.model.User.UserStatus[k] == data.status;
                        })[0];
                    if (!status)
                    {
                        return '-';
                    }
                    return status.charAt(0).toUpperCase() + status.substring(1).toLowerCase();
                }
            }, {
                fieldDisplayName: S.getLocaleText("admin.userAdministration.userManipulationScreen.mobileNumberLabel"),
                fieldKey: 'mobileNumber'
            }];

        var additionalUserFilters = [{
            type: "list",
            key: "userContexts",
            label: S.getLocaleText("admin.userAdministration.allowedViews"),
            multiSelect: true,
            options: Object.keys(me.userContextEnum).map(function (contextId) {
                return {
                    label: S.getLocaleText("admin.userAdministration.allowedContextViewLabel").format(Skilltron.app.TerminologyHelper.curateTerms(me.userContextEnum[contextId])),
                    value: parseInt(contextId)
                }
            })
        }, {
            type: "list",
            key: "userStatus",
            label: S.getLocaleText("common.userStatus"),
            multiSelect: false,
            options: Skilltron.model.User.getUserStatusOptions()
        }, {
            key: "mobileNumber",
            label: S.getLocaleText("admin.userAdministration.userManipulationScreen.mobileNumberLabel"),
            placeHolder: S.getLocaleText("admin.userAdministration.userManipulationScreen.mobileNumberPlaceholder"),
            type: "text",
        }];

        var additionalButtons = [];
        if(this.props.user.hasEditUserAccess()){
            additionalButtons = [<SkilltronUI.util.UserImportButton
            buttonLabel="admin.userAdministration.deactivateUsersBtnLbl"
            ctrCls="bulk-deactivate-btn"
            clickHandler={this.promptForUserImportExcelFileSelection.bind(null, Skilltron.model.User.UserStatus.INACTIVE)}
            toolTipLabel={S.getLocaleText("skillDetailedView.creation.downloadUserImportTemplate")} />,
        <SkilltronUI.util.UserImportButton
            buttonLabel="admin.userAdministration.activateUsersBtnLbl"
            ctrCls="bulk-deactivate-btn"
            clickHandler={this.promptForUserImportExcelFileSelection.bind(null, Skilltron.model.User.UserStatus.ACTIVE)}
            toolTipLabel={S.getLocaleText("skillDetailedView.creation.downloadUserImportTemplate")} />];
        }

        return (
            <div className="col-xs-12 col-lg-12 user-admin-section">
                <SkilltronUI.util.UserSelectionWidget key={this.state.key}
                    showStratifiedUserCount={true}
                    onProcessSelection={this.checkUserEmailForAction}
                    user={this.props.user}
                    rowSelectable={true}
                    onRowSelection={this.enterUserModification}
                    proceedButtonLabel={this.getProceedButtonLabel}
                    timePeriodFilterLabels={{
                        fromPeriodLabel: S.getLocaleText("admin.userAdministration.fromTimePeriodLabel"),
                        toPeriodLabel: S.getLocaleText("admin.userAdministration.toTimePeriodLabel")
                    }}
                    isTimePeriodFilterAllowed={true}
                    extraQueryParams={{
                        restrictToMyUsers: this.props.user.isRestrictedAdminUser()
                    }}
                    proceedButtonIconCls="icon-emailsettings"
                    onCancel={this.backToKiosk}
                    fetchOnlyActiveUsers={false}
                    additionalOptions={additionalOptions}
                    additionalButtons={additionalButtons}
                    additionalColumns={additionalColumns}
                    additionalUserFilters={additionalUserFilters}
                    toIncludeTeamFilter={true}
                    toIncludeSensitiveFields={this.props.user?.productPermissions.contains(Skilltron.model.User.ProductPermissions.MANAGE_SENSITIVE_FIELDS) ?? false} />
                {/* Removed below code to ignore check for user without email. */}
                {/* {this.getUserWelcomeEmailCheckModal()} */}
                {this.checkAndRenderUserStatusUpdateConfirmation()}
                {this.checkAndRenderUserDeletionConfirmation()}
                {this.checkAndRenderSendSMSConfirmation()}
                {this.checkAndRenderSendEmailForUnusedAccountAlert()}
            </div>);
    },

    showUserManipulationScreen: function (backFunction, viewStatePostManipulation, isUserCreation, isEditUser) {
        backFunction = backFunction || this.backToKiosk;
        viewStatePostManipulation = viewStatePostManipulation || Skilltron.model.UserAdministrationViewTypes.ADMIN_TASKS_KIOSK;
        var onDone = Utils.bindFunction(this.updateUserList, this, [viewStatePostManipulation], true);
        return <SkilltronUI.view.admin.UserManipulationScreen key={1}
            isUserView={false}
            user={this.props.user}
            editedUserId={this.state.editedUserId}
            onDone={onDone}
            onCancel={backFunction}
            onAddNewUser={this.enterUserAdditionFromKiosk}
            isUserCreation={isUserCreation}
            fromProfile={false}
            isEditUser={isEditUser}
            />
    },

    updateUserList: function (isCreation, updatedUserInfo, viewStatePostManipulation) {
        this.setState({
            viewState: viewStatePostManipulation,
            userSelectionsOnMainList: [],
            allContextsAndPermissions: [],
            key: new Date().valueOf()
        });
    },

    backToKiosk: function () {
        this.setState({
            viewState: Skilltron.model.UserAdministrationViewTypes.ADMIN_TASKS_KIOSK,
            userSelectionsOnMainList: [],
            allContextsAndPermissions: [],
        });
    },

    backToListing: function () {
        this.setState({
            viewState: Skilltron.model.UserAdministrationViewTypes.USER_LIST,
            selectedUsers: [],
            userSelectionsOnMainList: [],
            userToManipulate: null
        });
    },

    renderEmptyTag: function (uniqueId) {
        return <Tag label={S.getLocaleText("common.empty")} ctrCls="empty-tag" uniqueId={uniqueId} color={TagColor.DANGER} />
    },

    showUserListForImport: function (isBulkUpdateSpecificFields = false) {
        if (this.state.showUserImportProgress)
        {
            return this.renderBlockingUserImportProgressWindow();
        }
        var columns = [
            {
                key: "userName",
                name: S.getLocaleText("admin.common.userName"),
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false,
                emptyText: this.renderEmptyTag(`1870926039517-userName`)
            },
            {
                key: "password",
                name: S.getLocaleText("admin.userAdministration.passwordColumnHeading"),
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false,
                emptyText: this.renderEmptyTag(`1870926039517-password`)
            },
            {
                key: "userFullName",
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.getFullName());
                },
                name: S.getLocaleText("admin.common.userFullName"),
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false,
                emptyText: this.renderEmptyTag(`1870926039517-userFullName`)
            },
            {
                key: "email",
                name: S.getLocaleText("admin.common.userEmail"),
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false
            },
            {
                key: "mobileNumber",
                name: S.getLocaleText("admin.common.userMobileNumber"),
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false
            }
        ];
        if (this.props.user.isCreatorEconomyEnabled())
        {
            columns.push(
                {
                    key: "profileHeadline",
                    name: S.getLocaleText("admin.common.profileHeadline"),
                    cls: "raw-column-data break-long-text",
                    sortable: false,
                    searchable: true,
                    filterable: false
                },
                {
                    key: "profileDescription",
                    name: S.getLocaleText("admin.common.profileDescription"),
                    cls: "raw-column-data break-long-text",
                    sortable: false,
                    searchable: true,
                    filterable: false
                });
        }

        // Add to columns pertaining to the usersForImport's organizationalMetaDataFields, to the columns config
        var usersForImport = this.state.usersForImport;
        var me = this;

        if (usersForImport.length > 0)
        {
            usersForImport[0].organizationalMetaDataFields.forEach(function (metaDataField) {
                columns.push({
                    key: "metaField_{0}".format(metaDataField.fieldId),
                    renderer: function (data) {
                        var thisField = data.organizationalMetaDataFields.find(function (field) {
                            return this.key == "metaField_{0}".format(field.fieldId);
                        }, this);
                        if (data.restrictedUdfsOnUserCreation.indexOf(thisField.fieldName) > -1)
                        {
                            return (
                                <div className="value-not-permitted">
                                    <div className="highlighter">{thisField.fieldValue}</div>
                                    <div key={"tooltip"} className={"tooltip-bubble tooltip-position-bottom"}
                                        ref={(e) => e && e.style.setProperty('--arrowAllignment', 'top')}
                                    >
                                        <div className="tooltip-message">
                                            {S.getLocaleText("admin.userAdministration.valueNotPermittedText")}
                                        </div>
                                    </div>
                                </div>
                            );
                        }
                        return thisField.fieldValue;
                    },
                    name: metaDataField.fieldName,
                    cls: "raw-column-data break-long-text",
                    sortable: true,
                    searchable: true,
                    filterable: false,
                    emptyText: metaDataField.isMandatory && me.renderEmptyTag(`1870926039517-metaField_${metaDataField.field}`)
                });
            });
        }
        columns.forEach(function (column) {
            column.cls += " half-string-column";
        });

        var allowedValues = []; // Will have values of List type Udfs
        if (me.props.user.isRestrictedAdminUser())
        {
            me.props.user.restrictedAdminConfiguration.forEach(function (restrictedConfig) {
                var orgField = me.state.organizationMetaFields.find(function (orgMetaField) {
                    return orgMetaField.fieldId === restrictedConfig.fieldId
                });
                if (orgField)
                {
                    orgField.allowedValues.forEach(function (allowedValue) {
                        if (restrictedConfig.listItemIds.contains(allowedValue.listItemId))
                        {
                            var restrictedRecord = restrictedConfig;
                            if (restrictedRecord.values)
                            {
                                restrictedRecord.values.push(allowedValue.listItemValue.toLowerCase())
                            } else
                            {
                                restrictedRecord['values'] = [allowedValue.listItemValue.toLowerCase()];
                            }
                            allowedValues.push(restrictedRecord);
                        }
                    });
                }
            });
        }
        //updating columns to display firstname and lastname separately for delta update
        if (isBulkUpdateSpecificFields)
        {
            columns.splice(2, 1, ...[
                {
                    key: "firstName",
                    name: S.getLocaleText("admin.common.firstName"),
                    cls: "raw-column-data break-long-text",
                    sortable: false,
                    searchable: true,
                    filterable: false,
                    emptyText: me.renderEmptyTag(`1870926039517-firstName`)
                },
                {
                    key: "lastName",
                    name: S.getLocaleText("admin.common.lastName"),
                    cls: "raw-column-data break-long-text",
                    sortable: false,
                    searchable: true,
                    filterable: false
                }]);
            // excluding non-existing users from users for updation list
            usersForImport = usersForImport.filter((user) => {
                return user.userId !== 0;
            })
        }

        // Set the criteria for invalid rows that should not be selectable
        usersForImport.forEach(function (user) {
            var isUdfMatching = true, notMatchedUdfsCount = 0;
            if (me.props.user.isRestrictedAdminUser())
            {
                user.organizationalMetaDataFields.forEach(function (organizationalMetaField) {
                    if (organizationalMetaField.fieldType.toLowerCase() === "list")
                    {
                        var conditionUdf = allowedValues.find(function (value) {
                            return value.fieldId === organizationalMetaField.fieldId;
                        });
                        if (conditionUdf && (organizationalMetaField.fieldValue === null || !conditionUdf.values.contains(organizationalMetaField.fieldValue.toLowerCase())))
                        {
                            notMatchedUdfsCount++;
                        }
                    }
                });
                if (notMatchedUdfsCount > 0)
                {
                    isUdfMatching = false;
                }
            }
            const userLicenseUdfId = me.props.user.getUserLicenseUdfId();
            let isUserLicenseFilled = true;
            let isUserLicenseUpdated = false;
            let errorTextForUserLicense = "";
            if (userLicenseUdfId > 0)
            {
                const userLicenseUdfOfUser = user.organizationalMetaDataFields.find((organizationalMetaField) => organizationalMetaField.fieldId === userLicenseUdfId);
                if (user.userStatus === 2)
                {
                    isUserLicenseUpdated = userLicenseUdfOfUser?.fieldValue?.toLowerCase() !== user.userLicenseValue?.toLowerCase() || !userLicenseUdfOfUser.fieldValue?.length;
                    errorTextForUserLicense = S.getLocaleText("admin.userAdministration.contactCSForLicenseUpdateText");
                } else
                {
                    isUserLicenseFilled = userLicenseUdfOfUser?.fieldValue?.length > 0;
                    errorTextForUserLicense = S.getLocaleText("admin.userAdministration.userLicenseNotFilledErrText").format(userLicenseUdfOfUser?.allowedValues?.map(item => item.listItemValue).join(", "));
                }
            }

            user.setUserImage(""); // Ignore default user image getting saved to DB for users when imported
            /* user.isSelectable = function (data) { // Commenting this block, since we are updating the user detail using excel import
                 return data.userStatus === 1;
             };*/
            user.isSelectable = function (data) {
                if(data.userStatus == 2 && !isBulkUpdateSpecificFields){
                    return false;
                }
                if (user.systemDefinedFieldChanged && user.systemDefinedFieldChanged.length > 0) {
                    return false;
                }
                if (isBulkUpdateSpecificFields)
                {
                    return data.userName.length !== 0;
                }
                var emptyMandatoryUdfs = data.organizationalMetaDataFields.filter(function (orgMeta) {
                    return orgMeta.isMandatory && (orgMeta.fieldValue === "" || orgMeta.fieldValue === null);
                });
                var isPasswordValid = data.userStatus !== 2 ? data.password.length !== 0 : true;
                return (isUdfMatching && data.userName.length !== 0 && data.restrictedUdfsOnUserCreation.length === 0
                    && isPasswordValid
                    && data.firstName.length !== 0
                    && emptyMandatoryUdfs.length === 0 && isUserLicenseFilled && !isUserLicenseUpdated);
            };

            user.notSelectableReason = function (data) {
                if (user.systemDefinedFieldChanged && user.systemDefinedFieldChanged.length > 0) {
                    let systemDefinedFields = "";
                    user.systemDefinedFieldChanged.forEach((value, index) => {
                        systemDefinedFields += (value + ((user.systemDefinedFieldChanged.length -1 > index) ? ", " : ""));
                    })
                    let errorMessageToDisplay = S.getLocaleText("admin.userAdministration.notSelectableReason.systemdefinedFieldUpdate").replace('{field-name}',systemDefinedFields);
                    errorMessageToDisplay = (user.systemDefinedFieldChanged.length > 1) ? errorMessageToDisplay.replace('{value}', S.getLocaleText("admin.userAdministration.notSelectableReason.values")) : errorMessageToDisplay.replace('{value}', S.getLocaleText("admin.userAdministration.notSelectableReason.value"));
                    return errorMessageToDisplay;
                }
                if (isBulkUpdateSpecificFields)
                {
                    if (data.userName.length === 0)
                    {
                        return S.getLocaleText("admin.userAdministration.columnsEmptyAlert")
                    }
                    return "";
                }
                var emptyMandatoryUdfs = data.organizationalMetaDataFields.filter(function (orgMeta) {
                    return orgMeta.isMandatory && (orgMeta.fieldValue === "" || orgMeta.fieldValue === null);
                });
                if (!isUserLicenseFilled || isUserLicenseUpdated)
                {
                    return errorTextForUserLicense;
                }
                if (data.userName.length === 0 || (data.userStatus !== 2 && data.password.length === 0)
                    || data.firstName.length === 0 || emptyMandatoryUdfs.length > 0)
                {
                    return S.getLocaleText("admin.userAdministration.columnsEmptyAlert")
                }
                if (!isUdfMatching)
                {
                    return S.getLocaleText("admin.userAdministration.privilegeToImportAlert");
                }
                if(data.userStatus === 2 && !me.props.user.hasEditUserAccess()){
                    return S.getLocaleText("admin.userAdministration.userNameExistsAlertForUserWithoutEditPermission")
                }
                if (data.userStatus === 2)
                { // This means user is already existing in the Database
                    return S.getLocaleText("admin.userAdministration.userNameExistAlert")
                }
                if (data.restrictedUdfsOnUserCreation.length > 0)
                {
                    return S.getLocaleText("admin.userAdministration.addUserPermissionDeniedText");
                }
                return "";
            };
        });

        return (
            <div className="parsed-users-list">
                <SkilltronUI.util.SearchWidget title={this.getWidgetTitleForImportUsers}
                    rowsData={usersForImport}
                    columns={columns}
                    identifierColumn="uniqueId"
                    ctrCls="col-xs-12 col-lg-12 parsed-users-list"
                    onCancel={this.backToKiosk}
                    needHorizontalScroll={true}
                    isPagingNeeded={true}
                    proceedButtonLabel={this.getProceedToImportButtonLabel}
                    onProcessSelection={isBulkUpdateSpecificFields ? this.getSelectedUsersForBulkUpdateSpecificFields : this.getSelectedUsers} />
                {
                    this.state.showToast &&
                    (
                        <div className="toast-container bottom-right">
                            <div className="toast-message">
                                {S.getLocaleText("admin.userAdministration.userLicenseFirstTimeToast")}
                            </div>
                            <div
                                className="close-btn-text"
                                onClick={this.hideToast}
                            >
                                {S.getLocaleText("common.okay")}
                            </div>
                        </div>
                    )
                }
            </div>
        );
    },

    hideAlertOverlay: function (e) {

        Skilltron.app.AppHelper.hideUserAlert();
        if (e)
        {
            e.nativeEvent.stopImmediatePropagation();
            e.preventDefault();
            e.stopPropagation();
        }
    },

    showManagerMappingListForImport: function () {

        if (this.state.showUserImportProgress)
        {
            return this.renderBlockingUserImportProgressWindow();
        }

        var columns = [
            {
                key: "userName",
                name: S.getLocaleText("common.userName"),
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: false,
                filterable: false
            }
        ];

        var managerMappingList = this.state.managerMappingListForImport;

        if (managerMappingList.length > 0)
        {
            managerMappingList[0].managers.forEach(function (managerType) {
                columns.push({
                    key: "managerType_{0}".format(managerType.managerTypeId),
                    renderer: function (data) {
                        var thisField = data.managers.find(function (manager) {
                            return this.key == "managerType_{0}".format(manager.managerTypeId);
                        }, this);

                        return thisField.managerUserName;
                    },
                    name: managerType.managerTypeName,
                    cls: "raw-column-data break-long-text",
                    sortable: false,
                    searchable: false,
                    filterable: false
                })
            })
        }

        var inValidManagerList = [], me = this;
        managerMappingList.forEach(function (managerMapItem) {

            var inValidManagerStatus = [SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.DUPLICATE_MANAGER,
            SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.SELF_MAP_TO_MANAGER,
            SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.INVAILD_MANAGER,
            SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.MAPPING_TO_MANAGER_OF_OTHER_TYPE,
            SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.IN_ACTIVE_MANAGER]
            var invaildData = managerMapItem.managers.find(function (manager) {
                return inValidManagerStatus.contains(manager.managerStatus)
            })

            if (invaildData || managerMapItem.userStatus === SkilltronUI.view.admin.UserAdministration.ManagerMappingUserStatus.INVALID_USER
                || managerMapItem.userStatus === SkilltronUI.view.admin.UserAdministration.ManagerMappingUserStatus.DUPLICATE_USER)
            {
                inValidManagerList.push(managerMapItem.uniqueId)
            }

            managerMapItem.isSelectable = function (data) {
                return !inValidManagerList.contains(data.uniqueId)
            }

            managerMapItem.notSelectableReason = function (data) {

                if (managerMapItem.userStatus === SkilltronUI.view.admin.UserAdministration.ManagerMappingUserStatus.INVALID_USER)
                {
                    return S.getLocaleText("admin.userAdministration.invalidUser").format(managerMapItem.userName)
                } else if (managerMapItem.userStatus === SkilltronUI.view.admin.UserAdministration.ManagerMappingUserStatus.DUPLICATE_USER)
                {
                    return S.getLocaleText("admin.userAdministration.duplicateUser").format(managerMapItem.userName);
                }

                var invalidManagerList = [], selfMapManagerList = [], selfMapManagerList = [],
                    existingManagersOfOtherType = [],
                    duplicateManagerList = [], existingManagerTypeList = [], inactiveManagerList = [];

                managerMapItem.managers.forEach(function (manager) {
                    switch (manager.managerStatus)
                    {
                        case SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.INVAILD_MANAGER:
                            invalidManagerList.push(manager.managerTypeName);
                            break;
                        case SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.SELF_MAP_TO_MANAGER:
                            selfMapManagerList.push(manager.managerTypeName);
                            break;
                        case SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.MAPPING_TO_MANAGER_OF_OTHER_TYPE:
                            existingManagersOfOtherType.push(manager.managerUserName);
                            break;
                        case SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.DUPLICATE_MANAGER:
                            duplicateManagerList.push(manager.managerTypeName);
                            break;
                        case SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.USER_ALREADY_MAP_TO_MANAGER:
                            existingManagerTypeList.push(manager.managerTypeName);
                            break;
                        case SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus.IN_ACTIVE_MANAGER:
                            inactiveManagerList.push(manager.managerUserName)
                            break;
                    }
                })

                if (invalidManagerList.length > 0)
                {
                    return S.getLocaleText("admin.userAdministration.invalidManagers").format(me.getArrayFormatTest(invalidManagerList));
                }

                if (selfMapManagerList.length > 0)
                {
                    selfMapManagerList.splice(0, 0, S.getLocaleText("common.userName"));
                    return S.getLocaleText("admin.userAdministration.selfMapToManager").format(me.getArrayFormatTest(selfMapManagerList));
                }

                if (inactiveManagerList.length > 0)
                {
                    return S.getLocaleText("admin.userAdministration.inActiveManager").format(me.getArrayFormatTest(inactiveManagerList))
                }

                if (existingManagersOfOtherType.length > 0)
                {
                    return S.getLocaleText("admin.userAdministration.existingManagersOfOtherType").format(me.getArrayFormatTest(existingManagersOfOtherType))
                }

                if (duplicateManagerList.length > 0)
                {
                    return S.getLocaleText("admin.userAdministration.duplicateManagers").format(me.getArrayFormatTest(duplicateManagerList));
                }

                if (existingManagerTypeList.length > 0)
                {
                    return S.getLocaleText("admin.userAdministration.userMappedToManagerAlert").format(me.getArrayFormatTest(existingManagerTypeList));
                }

                return "";
            };
        })


        return (
            <SkilltronUI.util.SearchWidget title={this.getWidgetTitleForImportUsers}
                rowsData={managerMappingList}
                columns={columns}
                identifierColumn="uniqueId"
                ctrCls="col-xs-12 col-lg-12 parsed-users-list parsed-manager-list"
                onCancel={this.backToKiosk}
                needHorizontalScroll={true}
                isPagingNeeded={true}
                pageSize={25}
                searchable={false}
                sortable={false}
                proceedButtonLabel={this.getProceedToImportButtonLabel}
                onProcessSelection={this.renderManagerMappingConfirmation} />);

    },

    getArrayFormatTest: function (array) {
        if (array.length === 1)
        {
            return array[0];
        }
        return array.slice(0, array.length - 1).join(", ") + " " + S.getLocaleText("common.and") + " " + array.slice(-1);
    },

    showUserListForBulkStatusUpdate: function () {
        var columns = [
            {
                key: "userName",
                name: S.getLocaleText("admin.common.userName"),
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false
            },
            {
                key: "userFullName",
                name: S.getLocaleText("admin.common.userFullName"),
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false,
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userFullName);
                },
            },
            {
                key: "email",
                name: S.getLocaleText("admin.common.userEmail"),
                cls: "raw-column-data break-long-text",
                sortable: false,
                searchable: true,
                filterable: false
            }
        ];

        // Add to columns pertaining to the usersForImport's organizationalMetaDataFields, to the columns config
        columns = columns.concat(Skilltron.app.UserDefinedFieldHelper.getUdfColumns(this.state.usersToBulkUpdateStatus[0], columns, "userId"));
        var usersToBulkUpdateStatus = this.state.usersToBulkUpdateStatus;
        var children = [<AppButton buttonLabel={"common.proceed"} buttonCls="action use-btn"
            key={2} clickHandler={this.getSelectedUsersToBulkStatusUpdate}
        />];
        return (
            <div className="bulk-deactivate-list">
                <div className="bulk-deactivate-title">
                    {this.getWidgetTitleForBulkStatusUpdateUsers()}
                </div>
                <SkilltronUI.util.SearchWidget rowsData={usersToBulkUpdateStatus}
                    columns={columns}
                    identifierColumn="userId"
                    ctrCls="col-xs-12 col-lg-12 parsed-users-list"
                    onCancel={this.backToListing}
                    nonSelectable={true}
                    needHorizontalScroll={true}
                    allowMultiSelect={false}
                    isPagingNeeded={true}
                    searchable={false}
                    children={children} />
            </div>);
    },

    getSelectedUsersToBulkStatusUpdate: function () {
        this.setState({
            toBulkUpdateStatusForUsers: true
        }, function () {
            if (this.state.statusForBulkUpdate === Skilltron.model.User.UserStatus.ACTIVE)
                this.displayUserStatusUpdateAlert(this.state.usersToBulkUpdateStatus, "active");
            if (this.state.statusForBulkUpdate === Skilltron.model.User.UserStatus.INACTIVE)
                this.displayUserStatusUpdateAlert(this.state.usersToBulkUpdateStatus, "inactive");
        });
    },

    renderBlockingUserImportProgressWindow: function () {
        var popUpMessage = "", progressingMessage = "", totalRecords = "";
        switch (this.state.viewState)
        {
            case Skilltron.model.UserAdministrationViewTypes.IMPORTED_USER_LIST:
                popUpMessage = S.getLocaleText("admin.userAdministration.importingSelectedUsersMessage");
                progressingMessage = S.getLocaleText("admin.userAdministration.processingImportMessage").format(this.state.usersImported, this.state.selectedUsers.length);
                break;
            case Skilltron.model.UserAdministrationViewTypes.BULK_UPDATE_SPECIFIC_FIELDS:
                popUpMessage = S.getLocaleText("admin.userAdministration.updatingSelectedUsersMessage");
                progressingMessage = S.getLocaleText("admin.userAdministration.processingImportMessage").format(this.state.usersImported, this.state.selectedUsers.length);
                break;
            case Skilltron.model.UserAdministrationViewTypes.IMPORTED_MANAGER_MAPPING_LIST:
                popUpMessage = S.getLocaleText("admin.userAdministration.mappingManagerMessage");
                var managerMappingList = this.state.selectedUsers.map(function (selectedUser) {
                    return selectedUser.data;
                })
                totalRecords = managerMappingList.length * managerMappingList[0].managers.length;
                progressingMessage = S.getLocaleText("admin.userAdministration.managerMappingProgressingMessage").format(this.state.usersImported, totalRecords)
                break;
        }
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay user-import-loading-overlay">
                <div className="blocking-user-import-progress-window">
                    <div className="message-with-progress-ctr">
                        <div className="message">
                            {popUpMessage}
                        </div>
                        <div className="progress-container">
                            <div className="processed-message">{progressingMessage}</div>
                            <div id="import-progress-bar" className="import-progress-bar" />
                        </div>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    getWidgetTitleForImportUsers: function (totalUserCount) {
        return S.getLocaleText("admin.userAdministration.widgetTitleImportUsers").format(totalUserCount, totalUserCount === 1 ? S.getLocaleText("common.singleUser") : S.getLocaleText("common.multipleUsers"));
    },

    getWidgetTitleForBulkStatusUpdateUsers: function () {
        var totalUserCount = this.state.usersToBulkUpdateStatus.length;
        if (this.state.statusForBulkUpdate === Skilltron.model.User.UserStatus.INACTIVE)
            return S.getLocaleText("admin.userAdministration.widgetTitleDeactivateUsers").format(totalUserCount, totalUserCount === 1 ? S.getLocaleText("common.singleUser") : S.getLocaleText("common.multipleUsers"));
        else
            return S.getLocaleText("admin.userAdministration.widgetTitleActivateUsers").format(totalUserCount, totalUserCount === 1 ? S.getLocaleText("common.singleUser") : S.getLocaleText("common.multipleUsers"));
    },

    getProceedToImportButtonLabel: function (selectedUserCounts) {
        return S.getLocaleText("admin.userAdministration.importUsersConfirmation").format(selectedUserCounts, selectedUserCounts === 1 ? S.getLocaleText("common.singleUser") : S.getLocaleText("common.multipleUsers"));
    },

    showPermissionSelection: function () {
        return (
            <div className="import-permission-container data-input-form user-profile-form admin">
                <Scrollbars>
                    <div className="import-permission-view">
                        <div className="form-heading text-center">
                            <AppIcon ctrCls="required-field-icon" iconCls="icon-required-field" />
                            {S.getLocaleText("admin.userAdministration.permissionSelectionHeading")}
                        </div>
                        <div className="input-item permission-container">
                            <SkilltronUI.view.admin.UserPermissionSelection
                                allContextsAndPermissions={this.state.allContextsAndPermissions}
                                includeButtons={true}
                                user={this.props.user}
                                onCancel={this.backToKiosk}
                                onSelectionChange={this.onContextChange}
                                onSelected={this.checkAndPromptAlertForSkillAddition}
                                onBack={this.goBack}
                            />
                        </div>
                    </div>
                </Scrollbars>
            </div>);
    },


    onContextChange: function (newContextAndPermissions) {
        this.setState({
            allContextsAndPermissions: newContextAndPermissions
        });
    },

    getSelectedUsersForBulkUpdateSpecificFields: function (selectedUsers) {
        var me = this;
        this.setState({
            selectedUsers: selectedUsers
        }, function () {
            me.importSelectedUsersInQue(null, false, false, true, false);
        })
    },

    getSelectedUsers: function (selectedUsers) {
        this.setState({
            selectedUsers: selectedUsers,
            viewState: Skilltron.model.UserAdministrationViewTypes.USER_PERMISSION_SELECTION
        });
    },

    renderManagerMappingConfirmation: function (selectedUsers) {
        this.setState({
            selectedUsers: selectedUsers
        })
        var managerMappingListForImport = this.state.managerMappingListForImport;

        var existingManagers = this.state.managerMappingListForImport[0].managers.map(function (manager) {
            return manager.managerTypeName
        })

        var emptyCellExists = false;
        for (var i = 0; i < managerMappingListForImport.length; i++)
        {

            var isManagerNull = managerMappingListForImport[i].managers.find(function (manager) {
                return manager.managerUserName === "";
            })

            if (isManagerNull)
            {
                emptyCellExists = true;
                break;
            }
        }

        var msg = "{0} {1} {2}".format(S.getLocaleText("admin.userAdministration.ManagerToMap").format(this.getArrayFormatTest(existingManagers)),
            emptyCellExists ? S.getLocaleText("admin.userAdministration.emptycellExist") : "",
            S.getLocaleText("common.proceed") + "?")


        var me = this;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={msg}
                        yesButtonText={"common.okayButton"}
                        noButtonText={"common.cancelButton"}
                        onCancel={this.hideAlertOverlay}
                        onSubmit={function () {
                            me.hideAlertOverlay();
                            me.importManagerMappingInQue();
                        }}>
                    </SkilltronUI.util.CorporateUserConfirmationAlert>
                </SkilltronUI.util.LocalizedOverlay>
            )
        })
    },

    importManagerMappingInQue: function () {
        var me = this;
        var managerMappingList = this.state.selectedUsers.map(function (selectedUser) {
            return selectedUser.data;
        })

        this.setState({
            viewState: Skilltron.model.UserAdministrationViewTypes.IMPORTED_MANAGER_MAPPING_LIST,
            showUserImportProgress: true
        }, function () {
            var themelist = new Skilltron.model.ThemeList();
            var accentColor = themelist.getCurrentAccentColor();
            me.progressBar = new ProgressBar.Line("#import-progress-bar", {
                trailColor: '#d9d9d9',
                color: accentColor,
                strokeWidth: 5,
                trailWidth: 5,
                duration: 500,
                svgStyle: {
                    "height": "10px",
                    "border-radius": "5px",
                    "width": "70%"
                }
            });
            me.importPercentage = 1;
            me.progressBar.animate(1 / 100);
        })

        var payload = {
            request: JSON.stringify({
                managerMappingList: managerMappingList
            }),
            methodName: "importManagerMapping"
        };
        var saveNewLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/process/initiateGenericProcess"),
            parameterString: JSON.stringify(payload),
            callback: function (data) {
                var processMeta = JSON.parse(data);
                me.pollServerForImportStatus(processMeta);
            }
        });
        saveNewLearnersOperation.submitRequest();

    },

    checkAndPromptAlertForSkillAddition: function (contextAndPermissionsToSave) {
        if (contextAndPermissionsToSave.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) && contextAndPermissionsToSave.allowedContexts.includes(Skilltron.app.AppHelper.UserContexts.SKILLMASTER))
        {
            var me = this;
            var approvalMessage = S.getLocaleText("admin.userAdministration.userManipulationScreen.bulkUserSkillAdditionConfirmation").format("{0} {1}".format(this.state.firstName, this.state.lastName));
            Skilltron.app.AppHelper.showUserAlert({
                messageText: (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert
                            messageText={approvalMessage}
                            onSubmit={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                                Skilltron.app.AppHelper.showUserAlert({
                                    messageText: S.getLocaleText("admin.userAdministration.userManipulationScreen.skillAdditionBgMessage"),
                                    okButtonClickHandler: function () {
                                        me.importSelectedUsersInQue(contextAndPermissionsToSave, true, true);
                                    }
                                });
                            }} onCancel={function () {
                                Skilltron.app.AppHelper.hideUserAlert();
                                me.importSelectedUsersInQue(contextAndPermissionsToSave, false, true);
                            }} ctrCls={"enrollment-popup-alert"} />
                    </SkilltronUI.util.LocalizedOverlay>)
            });
        } else
        {
            this.importSelectedUsersInQue(contextAndPermissionsToSave, false, false);
        }
    },


    importSelectedUsersInQue: function (contextAndPermissionsToSave, toAddInAllSkills, canUpdateSkillMapping, isDeltaUpdate = false, isPermissionsUpdate = true) {
        var me = this,
            contextAndPermissions = contextAndPermissionsToSave,
            usersToSave = this.state.selectedUsers.map(function (selectedUser) {
                // Saving user per revised Permissions framework
                //selectedUser.data.contexts = JSON.stringify(selectedUser.data.allowedContexts);
                if (!isDeltaUpdate)
                {
                    selectedUser.data.contexts = contextAndPermissions.allowedContexts;
                    selectedUser.data.productPermissions = contextAndPermissions.productPermissions;
                    selectedUser.data.userStatus = 1; // Hard coding this to 1 - This will set the user active
                }
                selectedUser.data.adminRestrictionsData = selectedUser.data.adminRestrictionsData.udfValues || [];
                return selectedUser.data;
            });
        this.setState({
            viewState: isDeltaUpdate ? Skilltron.model.UserAdministrationViewTypes.BULK_UPDATE_SPECIFIC_FIELDS : Skilltron.model.UserAdministrationViewTypes.IMPORTED_USER_LIST,
        });
        var payload = {
            request: JSON.stringify({
                users: usersToSave,
                toAddInAllSkills: toAddInAllSkills,
                canUpdateSkillMapping: canUpdateSkillMapping
            }),
            methodName: "importUsers",
            isDeltaUpdate: isDeltaUpdate,
            isPermissionsUpdate: isPermissionsUpdate
        };
        Skilltron.app.AppHelper.showLoadingMask();
        var saveNewLearnersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/process/initiateGenericProcess"),
            parameterString: JSON.stringify(payload),
            callback: function () {
                Skilltron.app.AppHelper.hideLoadingMask();
                if (isDeltaUpdate){
                    me.setState({
                        bulkUpdateStatus: UserBulkActionOperationState.IN_PROGRESS
                    })
                }
                else {
                    me.setState({
                        bulkImportStatus: UserBulkActionOperationState.IN_PROGRESS
                    })
                }
                me.closeExcelImportWindowAndClearTimer();
            }
        });
        saveNewLearnersOperation.submitRequest();

    },

    getImportPercentage: function () {
        var totalRecords;
        if (this.state.viewState === Skilltron.model.UserAdministrationViewTypes.IMPORTED_MANAGER_MAPPING_LIST)
        {
            var managerMappingList = this.state.selectedUsers.map(function (selectedUser) {
                return selectedUser.data;
            })
            totalRecords = managerMappingList.length * managerMappingList[0].managers.length;
        } else
        {
            totalRecords = this.state.selectedUsers.length;
        }
        var importedRecords = this.state.usersImported;
        var percentageCompleted = Math.ceil(importedRecords / totalRecords * 100);
        return percentageCompleted > 0 ? percentageCompleted : 1;
    },

    pollServerForImportStatus: function (processMeta) {
        var me = this;
        var totalUsers = this.state.selectedUsers.length;
        var pollServerOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/process/getExcelUserImportStatus"),
            parameterString: processMeta,
            callback: function (data) {
                var newProcessMeta = JSON.parse(data);
                var progressBar = me.progressBar;
                var prevCompletedPercentage = me.importPercentage;
                me.setState({
                    usersImported: newProcessMeta.statusMessage ? JSON.parse(newProcessMeta.statusMessage).completedRecords : 1
                }, function () {
                    var completedPercentage = me.getImportPercentage();
                    var percentageToUpdate;
                    var approxPercentageCompletion = prevCompletedPercentage + 0.25;
                    if ((approxPercentageCompletion - completedPercentage) > 10)
                    {
                        percentageToUpdate = completedPercentage;
                    } else
                    {
                        percentageToUpdate = Math.max(completedPercentage, approxPercentageCompletion); //Visually informing the user that the process is happening and not stuck
                    }
                    progressBar.animate(percentageToUpdate / 100);
                    me.importPercentage = percentageToUpdate;
                });
                var recordsCompleted = newProcessMeta.completedRecords;
                if (recordsCompleted === me.state.selectedUsers.length || newProcessMeta.exportStatus === 3)
                {
                    if (me.state.viewState === Skilltron.model.UserAdministrationViewTypes.IMPORTED_MANAGER_MAPPING_LIST)
                    {
                        var managerMappingList = me.state.selectedUsers.map(function (selectedUser) {
                            return selectedUser.data;
                        })
                        totalUsers = managerMappingList.length * managerMappingList[0].managers.length;
                    }
                    me.setState({
                        usersImported: totalUsers
                    });
                    progressBar.animate(100 / 100);
                    me.importPercentage = 100;
                    setTimeout(me.closeExcelImportWindowAndClearTimer, 2000);
                    clearTimeout(me.pollingTimeout);
                } else if (newProcessMeta.exportStatus === 4)
                { //if exportStatus is error
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: newProcessMeta.errorMessage,
                        okButtonClickHandler: me.closeExcelImportWindowAndClearTimer
                    });
                } else
                {
                    var pollingIntervalInSeconds = 4;
                    me.pollingTimeout = setTimeout(function () {
                        me.pollServerForImportStatus(JSON.stringify(newProcessMeta));
                    }, pollingIntervalInSeconds * 1000);
                }
            }

        });
        pollServerOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: responseText
                });
                clearTimeout(me.pollingTimeout);
            }
        });
    },

    closeExcelImportWindowAndClearTimer: function () {
        var me = this;
        switch (this.state.viewState)
        {
            case Skilltron.model.UserAdministrationViewTypes.IMPORTED_MANAGER_MAPPING_LIST:
                this.setState({
                    showUserImportProgress: false,
                    viewState: Skilltron.model.UserAdministrationViewTypes.MANGER_MAPPING_IMPORT_SUCCESS_MESSAGE,
                    usersImported: 0
                })
                break;
            case Skilltron.model.UserAdministrationViewTypes.BULK_UPDATE_SPECIFIC_FIELDS:
                this.setState({
                    showUserImportProgress: false,
                }, function () {
                    me.showUserImportSuccessMessage(true);
                });
                break;
            default:
                this.setState({
                    showUserImportProgress: false,
                }, function () {
                    me.showUserImportSuccessMessage();
                });
                break;
        }
        clearTimeout(this.pollingTimeout);
    },

    showUserImportSuccessMessage: function (isBulkUpdateSpecificFields) {
        var me = this;
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                    <SkilltronUI.util.CorporateUserConfirmationAlert
                        messageText={isBulkUpdateSpecificFields ? S.getLocaleText("admin.userAdministration.usersUpdateBgMessage") : S.getLocaleText("admin.userAdministration.usersImportBgMessage")}
                        yesButtonText={"common.doneButton"}
                        displayNoButton={false}
                        onSubmit={function () {
                            me.hideAlertOverlay();
                            me.backToKiosk()
                        }}>
                    </SkilltronUI.util.CorporateUserConfirmationAlert>
                </SkilltronUI.util.LocalizedOverlay>
            )
        })
    },

    showManagerMappingSuccessMessage: function () {

        var messageText = <div className="popup-success-msg">
            <div className="upload-msg">
                <AppIcon ctrCls="success-tick-icon-cls" iconCls="icon-success-tick" isNewIcon={true} />
                <span className="upload-txt">{S.getLocaleText("common.uploadSuccess")}</span>
            </div>
            <div className="popup-txt">{S.getLocaleText("admin.userAdministration.successManagerImport")}</div>
        </div>

        return <SkilltronUI.util.UserConfirmationAlert
            ctrCls={"success-popup"}
            messageText={messageText}
            yesButtonText={"common.closeButton"}
            displayNoButton={false}
            onSubmit={this.backToKiosk}
            displayIcon={false}>
        </SkilltronUI.util.UserConfirmationAlert>
    },

    downloadExcelTemplate: function (e) {
        e.stopPropagation();
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.downloading")
        });
        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/account/getManagerMappingImportTemplateForUsers/{0}".format(this.props.user.dbPointer)),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(me.state.reporteesOfUsersSelectedForDeletionOrDeactivation)),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var fileData = [data];
                var fileName = "Excel-Template-For-Bulk-Manager-Mapping.xlsx";
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
            }
        });
        getExcelReport.submitRequest({ responseType: "arraybuffer" });
    }

});

SkilltronUI.view.admin.UserAdministration.ManagerMappingManagerStatus = {
    VALID_MANAGER: 1,
    USER_ALREADY_MAP_TO_MANAGER: 2,
    DUPLICATE_MANAGER: 3,
    SELF_MAP_TO_MANAGER: 4,
    INVAILD_MANAGER: 5,
    MAPPING_TO_MANAGER_OF_OTHER_TYPE: 6,
    IN_ACTIVE_MANAGER: 7
}

SkilltronUI.view.admin.UserAdministration.ManagerMappingUserStatus = {
    VAILD_USER: 1,
    INVALID_USER: 2,
    DUPLICATE_USER: 3
}
