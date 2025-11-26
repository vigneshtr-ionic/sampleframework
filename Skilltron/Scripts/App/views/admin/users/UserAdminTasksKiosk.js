var UserBulkActionOperationState = require("../../../model/enum/UserBulkActionOperationState");

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.UserAdminTasksKiosk = React.createClass({
    mixins: [SkilltronUI.mixin.ProgressExportMixinForMicroService],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        onSearch: React.PropTypes.func,
        onAddNewUser: React.PropTypes.func,
        onProctored: React.PropTypes.func,
        onBulkAddNewUsers: React.PropTypes.func,
        onBulkAddParentUsers: React.PropTypes.func,
        onBulkManagerMapping: React.PropTypes.func,
        canImportManagers: React.PropTypes.bool

    },

    getDefaultProps: function () {
        return {
            onSearch: Utils.emptyFn,
            onAddNewUser: Utils.emptyFn,
            onProctored: Utils.emptyFn,
            onBulkAddNewUsers: Utils.emptyFn,
            onBulkAddParentUsers: Utils.emptyFn,
            onBulkManagerMapping: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            localFileSelector: null,
            fileSelectionFailureMessage: null,
            isParsing: false,
            uploadType: 0,// 1. new user add 2. parent add.
            showUserOptions: false,
            extractFilterOptions: {
                includeActiveUser: false,
                includeInactiveUser: false,
                includeLockedUser: false,
                includeGuestUser: false,
                includeDeletedUser: false
            }
        };
    },

    isMobileDevice: function(){
        return Heuristix.support.isTablet() || Heuristix.support.isMobilePhone();
    },


    renderSearchUser: function(){
            return (
                this.props.user.hasViewUserAccess() ? (
                    <li className="list-item" onClick={this.props.onSearch}>
                        <AppIcon ctrCls="task-type-icon" iconCls="icon-users-search" isNewIcon={true}/>
                        <div className="task-type-description">
                            {S.getLocaleText("admin.userAdministration.kioskTask.searchUsers")}
                        </div>
                    </li>
            ) : null
        )
    },

    renderAddUser: function(){
            return (
                this.props.user.hasAddUserAccess() ? (
                    <li className={"list-item "} onClick={this.props.onAddNewUser}>
                        <AppIcon ctrCls="task-type-icon" iconCls="icon-add-users" isNewIcon={true}/>
                        <div className="task-type-description">
                            {S.getLocaleText("admin.userAdministration.kioskTask.addUser")}
                        </div>
                    </li>
            ) : null
        )
    },
    renderBulkImportSection: function(){
        return(
            this.props.user.hasAddOrEditOrViewAccess() ? (
                S.getLocaleText("admin.userAdministration.kioskTask.bulkAddUsers")
            ) : null
        )
    },

    renderFileSelectionError: function(){
        return(
            !this.state.fileSelectionFailureMessage ? "" :
            <div className="file-selection-error">
                <AppIcon ctrCls="user-warning" iconCls="icon-alert"/>
                <span className="error-text">{this.state.fileSelectionFailureMessage}</span>
            </div>
        )
    },

    renderBulkManagerMappingIcon: function(){
        if(this.props.user.hasEditUserAccess()){
            return(
                <li className={"list-item manager-mapping " + (this.isMobileDevice() || !this.props.canImportManagers ? "hide" : "")}
                    onClick={this.allowFileSelectionForManagerMapping}>
                    <AppIcon ctrCls="task-type-icon manager-mapping-icon" iconCls="icon-bulk-manager-mapping" isNewIcon={true}/>
                    <div className="task-type-description">
                        <span
                            className="single-line">{S.getLocaleText("admin.userAdministration.kioskTask.importManagerMapping")}</span>
                        <span className="single-line small-text excel-text">
                            <AppIcon ctrCls="note-icon-cls" iconCls="icon-warning" isNewIcon={true}/>
                            <span>
                                {S.getLocaleText("admin.userAdministration.kioskTask.excelTemplateNote")}
                                <a onClick={this.downloadManagerMappingExcelTemplate}>{S.getLocaleText("common.downloadHere")}</a>.
                            </span>
                        </span>
                        <span className="single-line small-text additional-msg">{S.getLocaleText("admin.userAdministration.kioskTask.DeleteUnusedManagerColumn")}</span>
                    </div>
                    {this.renderFileSelectionError()}
                </li>
            )
        }
    },

    renderBulkImportIcon: function (status, user, progressedData, processToken, isUserUpdate = false) {
        const isDisabled = status === UserBulkActionOperationState.IN_PROGRESS;

        if ((isUserUpdate && !user.hasEditUserAccess()) || (!isUserUpdate && !user.hasAddUserAccess())) return null;

        let message = null;
        switch (status) {
            case UserBulkActionOperationState.IN_PROGRESS:
                message = isUserUpdate
                    ? S.getLocaleText("admin.userAdministration.kioskTask.userUpdateInProgress")
                    : S.getLocaleText("admin.userAdministration.kioskTask.userCreationInProgress");
                break;
            case UserBulkActionOperationState.UPLOADING_FAILED_REPORT:
                message = (
                    <span>
                        {isUserUpdate
                            ? S.getLocaleText("admin.userAdministration.kioskTask.userUpdateError")
                            : S.getLocaleText("admin.userAdministration.kioskTask.userCreationError")}
                    </span>
                );
            break;
            case UserBulkActionOperationState.COMPLETE:
                message = isUserUpdate
                    ? S.getLocaleText("admin.userAdministration.kioskTask.userUpdateComplete")
                    : S.getLocaleText("admin.userAdministration.kioskTask.userCreationComplete");
                break;
            case UserBulkActionOperationState.ERROR:
                message = (
                    <span>
                        {isUserUpdate
                            ? S.getLocaleText("admin.userAdministration.kioskTask.userUpdateError")
                            : S.getLocaleText("admin.userAdministration.kioskTask.userCreationError")}
                        {progressedData?.fileUrl && (
                            <span>
                                {S.getLocaleText("admin.userAdministration.kioskTask.moreDetails")}
                                <span className="excel-link-icon">
                                    <a href="#" onClick={(event) => this.handleDownloadClick(processToken, event, isUserUpdate, progressedData)}>
                                        {S.getLocaleText("admin.userAdministration.kioskTask.clickHere")}
                                    </a>
                                    <AppIcon ctrCls="open-in-new-tab" iconCls="open-in-new-tab" isNewIcon={true} />
                                </span>
                            </span>
                        )}
                    </span>
                );
                break;
            default:
                break;
        }

        return (
            <li
                className={`list-item bulk-import ${this.isMobileDevice() ? "hide" : ""} ${isDisabled ? "disabled" : ""}`}
                onClick={!isDisabled ? (isUserUpdate ? this.allowFileSelectionForBulkUdfUpdate : this.allowFileSelectionForUserUpload) : null}
            >
                <div className="bulk-import-progress-container">
                    <div className={`icon-description-container ${isDisabled ? "disabled" : ""}`}>
                        <AppIcon ctrCls="task-type-icon" iconCls={isUserUpdate ? "icon-bulk-users-update" : "icon-bulk-users-import"} isNewIcon={true} />
                        <div className="task-type-description">
                            <span className="single-line">
                                {isUserUpdate
                                    ? S.getLocaleText("admin.userAdministration.kioskTask.bulkUpdateUsers")
                                    : S.getLocaleText("admin.userAdministration.kioskTask.importUsers")}
                            </span>
                            <span className="single-line small-text excel-text">
                                <AppIcon ctrCls="note-icon-cls" iconCls="icon-warning" isNewIcon={true} />
                                <span>
                                    {S.getLocaleText("admin.userAdministration.kioskTask.excelTemplateNote")}
                                    <a onClick={this.downloadExcelTemplate}>
                                        {S.getLocaleText("common.downloadHere")}
                                    </a>
                                    .
                                </span>
                            </span>
                            {!isUserUpdate ? (
                                <span className="single-line small-text additional-msg">
                                    {S.getLocaleText("admin.userAdministration.kioskTask.sensitiveFieldsNotSupportedOnImportMsg")}
                                </span>
                                ) :
                                (
                                    <span className="small-text-segment">
                                        <span className="single-line small-text additional-msg">
                                            {S.getLocaleText("admin.userAdministration.kioskTask.DeleteUnusedColumn")}
                                        </span>
                                        <span className="single-line small-text additional-msg">
                                            {S.getLocaleText("admin.userAdministration.kioskTask.sensitiveFieldsNotSupportedOnUpdateMsg")}
                                        </span>
                                    </span>
                                )
                            }
                        </div>
                    </div>
                    {(status === UserBulkActionOperationState.IN_PROGRESS ||
                        status === UserBulkActionOperationState.COMPLETE ||
                        status === UserBulkActionOperationState.UPLOADING_FAILED_REPORT ||
                        status === UserBulkActionOperationState.ERROR) && (
                        <SkilltronUI.util.Tooltip message={message} position={Skilltron.model.PositionTypes.BOTTOM} ctrCls="bulk-process-tooltip">
                        <AppIcon
                            ctrCls={`user-import-icon ${status === UserBulkActionOperationState.IN_PROGRESS || status === UserBulkActionOperationState.UPLOADING_FAILED_REPORT
                                ? "in-progress"
                                : status === UserBulkActionOperationState.COMPLETE
                                ? "complete"
                                : "failed"}`}
                            iconCls={status === UserBulkActionOperationState.IN_PROGRESS || status === UserBulkActionOperationState.UPLOADING_FAILED_REPORT
                                ? "user-import-inprogress"
                                : status === UserBulkActionOperationState.COMPLETE
                                ? "user-import-complete"
                                : "user-import-failed"}
                            isNewIcon={true} />
                        </SkilltronUI.util.Tooltip>
                    )}
                </div>
                {this.renderFileSelectionError()}
            </li>
        );
    },

    renderAddBulkUserIcon: function () {
        const { bulkImportStatus, user, bulkImportProgressedData, bulkImportProcessToken } = this.props;
        return this.renderBulkImportIcon(bulkImportStatus, user, bulkImportProgressedData, bulkImportProcessToken, false);
    },

    renderBulkUsersUpdateIcon: function () {
        const { bulkUpdateStatus, user, bulkUpdateProgressedData, bulkUpdateProcessToken } = this.props;
        return this.renderBulkImportIcon(bulkUpdateStatus, user, bulkUpdateProgressedData, bulkUpdateProcessToken, true);
    },
    handleDownloadClick: function (processToken, event, isUserUpdate, progressedData) {
        event.preventDefault();
        event.stopPropagation();

        const downloadUrl = progressedData?.fileUrl;
        if (!downloadUrl || !processToken) return;

        var me = this;

        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/process/removeUserImportProcessData?processToken=" + encodeURIComponent(processToken)),
            callType: Heuristix.AjaxCaller.MethodTypes.DELETE,
            callback: function () {
                me.props.resetBulkImportState(isUserUpdate);
                window.open(downloadUrl, "_blank");
            }
        }).submitRequest();
    },

    renderViewUserDumpIcon: function(){
        if(this.props.user.hasViewUserAccess()){
            return(
                <li className={"list-item extract-user-dump" + (this.isMobileDevice() ? "hide" : "")}
                    onClick={this.showExportOptions}>
                    <AppIcon ctrCls="task-type-icon" iconCls="icon-extract-user" isNewIcon={true}/>
                    <div className="task-type-description">
                        <span className="extract-users-desc">{S.getLocaleText("admin.userAdministration.kioskTask.extractUsersDump")}</span>
                    </div>
                </li>
            )
        }
    },



    render: function () {
        if (this.state.isParsing) {
            return (
                <div className="text-center center-message">
                    <div className="loading-spinner" />
                    <br/>
                    {S.getLocaleText("common.readFileInProgress")}
                </div>);
        }


        return (
            <div>
                <div className="user-admin-tasks-selector kiosk-admin-task">
                    <div className="kioskTask-title">
                    {S.getLocaleText("admin.userAdministration.kioskTask.title")}
                        <ul className="kioskTask-list-set">
                            {this.renderSearchUser()}
                            {this.renderAddUser()}
                            {this.props.user.isProctoringEnabled() && <li className={"list-item "} onClick={this.props.onProctored}>
                                <AppIcon ctrCls="task-type-icon" iconCls="icon-proctored-dashboard" isNewIcon={true}/>
                                <div className="task-type-description">
                                    {S.getLocaleText("admin.userAdministration.kioskTask.updateProctoredUser")}
                                </div>
                            </li>}
                        </ul>
                    </div>
                </div>
                <div className="user-admin-tasks-selector kiosk-admin-task">
                    {this.renderUserTypesForDownload()}
                    <div className="kioskTask-title" >
                        {this.renderBulkImportSection()}
                        <ul className="kioskTask-list-set">
                            {this.renderAddBulkUserIcon()}
                            {this.renderBulkManagerMappingIcon()}
                            {this.renderBulkUsersUpdateIcon()}
                            {this.renderViewUserDumpIcon()}
                        </ul>
                    </div>
                </div>
            </div>
        )
        ;
    },

    showExportOptions: function() {
        this.setState({
            showUserOptions: true
        })
    },

    hideExportOptions: function() {
        this.setState({
            showUserOptions: false,
            extractFilterOptions:{
                includeActiveUser: false,
                includeInactiveUser: false,
                includeLockedUser: false,
                includeGuestUser: false,
                includeDeletedUser: false
            }
        })
    },

    selectOptions: function (checked, e, data) {
        var extractFilterOptions = this.state.extractFilterOptions;
        extractFilterOptions[data] = !extractFilterOptions[data]
        this.setState({
            extractFilterOptions: extractFilterOptions
        })
    },

    renderUserTypesForDownload: function () {
        var toRender = "";
        if (this.state.showUserOptions) {
            var filterOptions = [
                {
                    key: "active",
                    checkBoxLabel: S.getLocaleText("common.userTypes.activeUsers"),
                    checked: this.state.extractFilterOptions.includeActiveUser,
                    onCheckboxChange: this.selectOptions,
                    value: SkilltronUI.view.admin.UserAdminTasksKiosk.ReportingUserStatus.ACTIVE,
                    data: "includeActiveUser"
                },
                {
                    key: "Inactive",
                    checkBoxLabel: S.getLocaleText("common.userTypes.inActiveUsers"),
                    checked: this.state.extractFilterOptions.includeInactiveUser,
                    onCheckboxChange: this.selectOptions,
                    value: SkilltronUI.view.admin.UserAdminTasksKiosk.ReportingUserStatus.INACTIVE,
                    data: "includeInactiveUser"
                },
                {
                    key: "locked",
                    checkBoxLabel: S.getLocaleText("common.userTypes.lockedUsers"),
                    checked: this.state.extractFilterOptions.includeLockedUser,
                    onCheckboxChange: this.selectOptions,
                    value: SkilltronUI.view.admin.UserAdminTasksKiosk.ReportingUserStatus.LOCKED,
                    data: "includeLockedUser"
                },
                {
                    key: "guest",
                    checkBoxLabel: S.getLocaleText("common.userTypes.guestUsers"),
                    checked: this.state.extractFilterOptions.includeGuestUser,
                    onCheckboxChange: this.selectOptions,
                    value: SkilltronUI.view.admin.UserAdminTasksKiosk.ReportingUserStatus.GUEST,
                    data: "includeGuestUser"
                },
                {
                    key: "deleted",
                    checkBoxLabel: S.getLocaleText("common.userTypes.deletedUsers"),
                    checked: this.state.extractFilterOptions.includeDeletedUser,
                    onCheckboxChange: this.selectOptions,
                    value: SkilltronUI.view.admin.UserAdminTasksKiosk.ReportingUserStatus.DELETED,
                    data: "includeDeletedUser"
                }
            ]
            var checkBoxList = filterOptions.map(function (userType) {
                return <SkilltronUI.util.Checkbox key={userType.key} data={userType.data} checked={userType.checked} onCheckboxChange={userType.onCheckboxChange} checkBoxLabel={userType.checkBoxLabel} />
            })
            var isFilterSelected = Object.values(this.state.extractFilterOptions).filter(function (value) {
                return value === true
            })

            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls="filter-option-overlay">
                <div className="filter-option-popup">
                    <div className="filter-heading">{S.getLocaleText("admin.userAdministration.kioskTask.extractFilesOptions")}</div>
                    <div className="check-box-container">
                        {checkBoxList}
                    </div>
                    <div className="action-btn">
                        <AppButton key="Export-btn" buttonLabel="Export" disabled={isFilterSelected.length === 0} clickHandler={this.downloadBulkUsers} buttonData={filterOptions} />
                        <AppButton key="cancel-btn" buttonLabel="cancel" buttonCls="secondary-button" clickHandler={this.hideExportOptions} />
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return toRender;
    },

    downloadBulkUsers: function (e, filterOptions) {
        var request = Utils.extend({}), params = Utils.extend({}), summary = {};
        request.bodyParams = {"workSheetName":"Users-Extract", "fileName": "{0}-{1}.xlsx".format("Users-Extract", Skilltron.app.SimpleFileHelper.getTimestampForFileExport(), Skilltron.app.SimpleFileHelper.getTimestampForFileExport()), "summary": summary};
        params.timeZoneOffsetInMins = new Date().getTimezoneOffset();

        var selectedOptions = []
        filterOptions.forEach(function (option) {
            if (option.checked === true && option.value !== SkilltronUI.view.admin.UserAdminTasksKiosk.ReportingUserStatus.DELETED) {
                selectedOptions.push(option.value)
            }
        })
        params.userStatus = selectedOptions.length > 0 ? "[{0}]".format(selectedOptions.join(',')) : null;

        params.includeDeletedUser = false;
        if(this.state.extractFilterOptions.includeDeletedUser){
            params.includeDeletedUser = true;
        }
        let toIncludeSensitiveFields = this.props.user.productPermissions.contains(Skilltron.model.User.ProductPermissions.MANAGE_SENSITIVE_FIELDS) ?? false;
        request.urlWithParams = "{0}?userStatus={1}&includeDeletedUser={2}&timeZoneOffsetInMins={3}&toIncludeSensitiveFields={4}".format(Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl('users/report'), params.userStatus, params.includeDeletedUser, params.timeZoneOffsetInMins, toIncludeSensitiveFields);

        this.setState({
            showUserOptions: false,
            extractFilterOptions: {
                includeActiveUser: false,
                includeInactiveUser: false,
                includeLockedUser: false,
                includeGuestUser: false,
                includeDeletedUser: false
            }
        })

        var logData = {
            logSender: "Bulk User Download",
            reportLevel: "",
            reportPage: 1
        };

        this.getExcelExport(request, true, logData, this.props.user);
    },


    allowFileSelectionForUserUpload: function () {
        this.allowFileSelectionForImport(SkilltronUI.view.admin.UserAdminTasksKiosk.UploadType.USERS_IMPORT);
    },

    allowFileSelectionForBulkUdfUpdate: function () {
        this.allowFileSelectionForImport(SkilltronUI.view.admin.UserAdminTasksKiosk.UploadType.USERS_SPECIFIC_FIELD_UPDATE);
    },

    allowFileSelectionForManagerMapping: function(){
        this.allowFileSelectionForImport(SkilltronUI.view.admin.UserAdminTasksKiosk.UploadType.USERS_MANAGER_MAPPING);
    },

    allowFileSelectionForImport: function (uploadType) {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector,
                uploadType: uploadType
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null,
                uploadType: uploadType
            }, function () {
                this.state.localFileSelector.openFileBrowser();
            });
        }
    },

    parseUserFileSelection: function (isBulkUpdateSpecificFields = false) {
        this.setState({
            isParsing: true
        }, function () {
            var me = this;
            var parseUserListOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/user/parseUserImport?isUpdateSpecificFields=${isBulkUpdateSpecificFields}`),
                fileObj: this.state.localFileSelector.getFile(),
                callback: function (parseResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                    var parsedResult = JSON.parse(result); // parsedResult contains a stringified object

                    var users = JSON.parse(parsedResult), usersToImport = [];
                    users.forEach(function (userData) {
                        var userObject = new Skilltron.model.User(userData);
                        userObject.uniqueId = _.uniqueId();

                        // Adding this to handle updation of system defined udf value
                        userObject.systemDefinedFieldChanged = userData.systemDefinedFieldChanged;

                        // Allowing only learner context in a Hard-coded way
                        if (me.props.user.isK12Segment()) {
                            userObject.setAllowedContexts([Skilltron.app.AppHelper.UserContexts.STUDENT]);
                        } else {
                            userObject.setAllowedContexts([Skilltron.app.AppHelper.UserContexts.LEARNER]);
                        }
                        usersToImport.push(userObject);
                    });
                    //me.setState({
                    //    isParsing: false
                    //}, function () {
                    me.props.onBulkAddNewUsers(usersToImport, isBulkUpdateSpecificFields);
                    //});
                }
            });
            parseUserListOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    var errorMessage = S.getLocaleText("admin.userAdministration.kioskTask.invalidInputExcelMessage").format(me.state.localFileSelector.getFileName());
                    var errorCodeObject = JSON.parse(response?.message);
                    if(response?.errorCode === "ACCESS_DENIED_CREATE_OR_EDIT_USER"){
                        errorMessage = S.getLocaleText("common.accessDeniedErrorMessage");
                    }
                    else if(errorCodeObject?.errorCode){
                        errorMessage = me.parseFileErrorMessage(errorCodeObject);
                    }
                    me.setState({
                        isParsing: false
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({ messageText: errorMessage });
                    });
                }
            });
        });
    },

    parseManagerMappingFileSelection: function () {
        this.setState({
            isParsing: true
        }, function () {
            var me = this;
            var parseManagerMappingOperation = new Heuristix.AjaxFileUploader({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/parseManagerMapping"),
                fileObj: this.state.localFileSelector.getFile(),
                callback: function (parseResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                    var parsedResult = JSON.parse(result);
                    me.setState({
                        isParsing: false
                    })
                    var managerMappingList = JSON.parse(parsedResult);
                    managerMappingList.forEach(function (managerDetail) {
                        managerDetail.uniqueId = parseInt(Math.random() * 100000);
                    })
                    me.props.onBulkManagerMapping(managerMappingList);
                }
            });
            parseManagerMappingOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    var response = JSON.parse(responseText);
                    var errorMessage = S.getLocaleText("admin.userAdministration.kioskTask.invalidInputExcelMessage").format(me.state.localFileSelector.getFileName());
                    var errorCodeObject = JSON.parse(response?.message);
                    if(response.errorCode === "ACCESS_DENIED_EDIT_USER"){
                        errorMessage = S.getLocaleText("common.accessDeniedErrorMessage")
                    }
                    else if(errorCodeObject?.errorCode){
                        errorMessage = me.parseFileErrorMessage(errorCodeObject);
                    }
                    me.setState({
                        isParsing: false
                    }, function () {
                        Skilltron.app.AppHelper.showUserAlert({ messageText: errorMessage });
                    });
                }
            });
        })
    },

    parseFileErrorMessage: function (errorCodeObject){
        switch (errorCodeObject.errorCode) {
            case SkilltronUI.view.admin.UserAdminTasksKiosk.ParseFileErrorCode.USER_ID_COLUMN_NOT_FOUND:
                return S.getLocaleText("admin.userAdministration.kioskTask.invalidInputExcelErrorCode1");
            case SkilltronUI.view.admin.UserAdminTasksKiosk.ParseFileErrorCode.NO_VALID_COLUMNS_BESIDES_USER_ID:
                return S.getLocaleText("admin.userAdministration.kioskTask.invalidInputExcelErrorCode2");
            case SkilltronUI.view.admin.UserAdminTasksKiosk.ParseFileErrorCode.SYSTEM_DEFINED_FIELDS_MODIFIED_ERROR:
                return errorCodeObject.errorMessage;
            case SkilltronUI.view.admin.UserAdminTasksKiosk.ParseFileErrorCode.NO_DATA_TO_IMPORT:
                return S.getLocaleText("admin.userAdministration.kioskTask.noDataMessage");
            case SkilltronUI.view.admin.UserAdminTasksKiosk.ParseFileErrorCode.USER_EMAIL_COLUMN_NOT_FOUND:
                return S.getLocaleText("admin.userAdministration.kioskTask.invalidInputExcelErrorCode3");
            case SkilltronUI.view.admin.UserAdminTasksKiosk.ParseFileErrorCode.INVALID_INPUT_FILE:
                break;
            case SkilltronUI.view.admin.UserAdminTasksKiosk.ParseFileErrorCode.INVALID_FIRST_NAME:
            case SkilltronUI.view.admin.UserAdminTasksKiosk.ParseFileErrorCode.INVALID_LAST_NAME:
                return S.getLocaleText("admin.userAdministration.kioskTask.invalidFirstOrLastName");
            default:
                break;
        }
    },

    onLocalFileSelected: function () {
        switch (this.state.uploadType) {
            case SkilltronUI.view.admin.UserAdminTasksKiosk.UploadType.USERS_IMPORT:
                this.parseUserFileSelection();
                break;
            case SkilltronUI.view.admin.UserAdminTasksKiosk.UploadType.USERS_MANAGER_MAPPING:
                this.parseManagerMappingFileSelection();
                break;
            case SkilltronUI.view.admin.UserAdminTasksKiosk.UploadType.USERS_SPECIFIC_FIELD_UPDATE:
                this.parseUserFileSelection(true);
                break;
        }
    },

    onFileSelectionFailed: function (fileformat) {
        this.setState({
            fileSelectionFailureMessage: S.getLocaleText("admin.userAdministration.kioskTask.unsupportedFilesAlert").format(fileformat.toUpperCase())
        });
    },

    downloadExcelTemplate: function (e) {
        e.stopPropagation();
        var excelTemplateUrl = Skilltron.app.AppHelper.getServerUrl("api/account/getUsersImportTemplate/{0}"
            .format(this.props.user.dbPointer));
        window.open(excelTemplateUrl);
    },

    downloadParentExcelTemplate: function (e) {
        e.stopPropagation();
        var excelTemplateUrl = Skilltron.app.AppHelper.getServerUrl("api/account/getParentUsersImportTemplate/{0}"
            .format(this.props.user.dbPointer));
        window.open(excelTemplateUrl);
    },

    downloadManagerMappingExcelTemplate: function (e) {
        e.stopPropagation();
        var excelTemplateUrl = Skilltron.app.AppHelper.getServerUrl("api/account/getManagerMappingImportTemplate/{0}"
            .format(this.props.user.dbPointer));
        window.open(excelTemplateUrl);
    }


});

SkilltronUI.view.admin.UserAdminTasksKiosk.ReportingUserStatus = {
    ACTIVE: 1,
    INACTIVE: 2,
    LOCKED: 3,
    GUEST: 4,
    DELETED: 5
}

SkilltronUI.view.admin.UserAdminTasksKiosk.UploadType = {
    USERS_IMPORT: 1,
    USERS_MANAGER_MAPPING: 3,
    USERS_SPECIFIC_FIELD_UPDATE: 4
}

SkilltronUI.view.admin.UserAdminTasksKiosk.ParseFileErrorCode = {
    USER_ID_COLUMN_NOT_FOUND: "USER_ID_COLUMN_NOT_FOUND",
    USER_EMAIL_COLUMN_NOT_FOUND: "USER_EMAIL_COLUMN_NOT_FOUND",
    NO_VALID_COLUMNS_BESIDES_USER_ID: "NO_VALID_COLUMNS_BESIDES_USER_ID",
    SYSTEM_DEFINED_FIELDS_MODIFIED_ERROR: "SYSTEM_DEFINED_FIELDS_MODIFIED_ERROR",
    NO_DATA_TO_IMPORT: "NO_DATA_TO_IMPORT",
    INVALID_INPUT_FILE: "INVALID_INPUT_FILE",
    INVALID_FIRST_NAME :"DIS_User_003",
    INVALID_LAST_NAME : "DIS_User_004"
}
