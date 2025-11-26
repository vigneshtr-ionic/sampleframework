import CorporateUserConfirmationAlertV2 from "../components/CorporateUserConfirmationAlertV2";

const INVALID_USER_COLUMN_NAMES = {
    USER_ID: "User ID",
    EMAIL: "Email",
    USERNAME: "User Name",
    REASON: "Reason for Invalidation"
}

const INVALID_USER_REASONS = {
    VALID_USER: 0,
    INVALID: 1,
    DEACTIVATED: 2,
    LOCKED: 3,
    NO_LEARNER_ACCESS: 4,
    NON_ADMIN_RESTRICTED_USER: 5,
    ALREADY_PRESENT_IN_THE_BATCH: 6,
    ALREADY_PRESENT_IN_THE_MODULE: 7
}

const getInvalidUserReason = (reasonCode) => {
    switch (reasonCode) {
        case INVALID_USER_REASONS.INVALID: 
            return S.getLocaleText("skillDetailedView.exportInvalidLearners.userAccountDoesNotExists");
        case INVALID_USER_REASONS.LOCKED: 
            return S.getLocaleText("skillDetailedView.exportInvalidLearners.userAccountLocked");
        case INVALID_USER_REASONS.DEACTIVATED: 
            return S.getLocaleText("skillDetailedView.exportInvalidLearners.userAccountDeactivated");
        case INVALID_USER_REASONS.ALREADY_PRESENT_IN_THE_MODULE:
            return S.getLocaleText("skillDetailedView.exportInvalidLearners.userAlreadyEnrolled");
        case INVALID_USER_REASONS.ALREADY_PRESENT_IN_THE_BATCH: 
            return S.getLocaleText("skillDetailedView.exportInvalidLearners.userAlreadyInvitedLabel");
        case INVALID_USER_REASONS.NO_LEARNER_ACCESS: 
            return S.getLocaleText("skillDetailedView.exportInvalidLearners.userWithNoLearnerAccess"); 
        case INVALID_USER_REASONS.NON_ADMIN_RESTRICTED_USER: 
            return S.getLocaleText("skillDetailedView.exportInvalidLearners.unAuthorizedUserEnrollmentlabel");
        default: 
            return S.getLocaleText("skillDetailedView.exportInvalidLearners.userAccountDoesNotExists");
    }
}

const getColumnsForExport = () => {
    const { USERNAME, USER_ID, EMAIL, REASON } = INVALID_USER_COLUMN_NAMES;
    return [
        { fieldName: "userFullName", fieldDisplayName: USERNAME },
        { fieldName: "userName", fieldDisplayName: USER_ID },
        { fieldName: "email", fieldDisplayName: EMAIL },
        { fieldName: "reason", fieldDisplayName: REASON }
    ]
}

const getInactiveAndEnrolledUsers = (userList = []) => {
    let inactiveUsers = [];
    let enrolledUsers = [];
    let validUsers = [];
    let invalidUsers = [];
    userList?.forEach((user) => {
        const { reasonCode } = user;
        switch (reasonCode) {
            case INVALID_USER_REASONS.VALID_USER:
                validUsers.push(user);
                break;
            case INVALID_USER_REASONS.LOCKED: 
            case INVALID_USER_REASONS.DEACTIVATED: 
                user.reason = getInvalidUserReason(reasonCode);
                inactiveUsers.push(user);
                break;
            case INVALID_USER_REASONS.INVALID:
            case INVALID_USER_REASONS.NO_LEARNER_ACCESS:
            case INVALID_USER_REASONS.NON_ADMIN_RESTRICTED_USER:
                user.reason = getInvalidUserReason(reasonCode);
                invalidUsers.push(user);
                break;
            case INVALID_USER_REASONS.ALREADY_PRESENT_IN_THE_MODULE:
            case INVALID_USER_REASONS.ALREADY_PRESENT_IN_THE_BATCH: 
                user.reason = getInvalidUserReason(reasonCode);
                enrolledUsers.push(user);
                break;
        }
    })
    return {
        validUsers,
        inactiveUsers,
        invalidUsers: [ ...invalidUsers, ...inactiveUsers, ...enrolledUsers ],
        enrolledUsers
    }
}

const getExcelDataToExport = (invalidUsersToExport) => {
    let excelData = invalidUsersToExport.map(user => {
        const { userFullName, email, userName, reason } = user;
        return {
            userName,
            email,
            userFullName,
            reason
        }
    });
    return excelData;
}

const exportInvalidUserAsExcel = (exportRequest) => {
    var getExcelReport = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
        callType: Heuristix.AjaxCaller.MethodTypes.POST,
        parameterString: (JSON.stringify(exportRequest)),
        callback: function (data) {
            Skilltron.app.AppHelper.hideLoadingMask();
            var fileData = [data];
            var fileName = "Invalid-Users.xlsx"
            Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
        }
    });
    getExcelReport.submitRequest({responseType: "arraybuffer"});
}

const showInValidUsersAlert = (invalidUsers, exportInvalidUsersToExcel) => {
    const downloadLinkText = invalidUsers?.length > 1 
                                ? S.getLocaleText("skillDetailedView.exportInvalidLearners.downloadInvalidUserListLabel._plural") 
                                : S.getLocaleText("skillDetailedView.exportInvalidLearners.downloadInvalidUserListLabel._singular");
    const messageText = S.getLocaleText("skillDetailedView.exportInvalidLearners.containsInvalidUsers");
    Skilltron.app.AppHelper.showUserAlert({
        messageText: (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"invalid-batch-users-overlay user-alert-overlay"}>
                <CorporateUserConfirmationAlertV2 
                    ctrCls={"invalid-batch-users-popup"}
                    yesButtonText={"common.okay"}
                    displayNoButton={false}
                    onSubmit={() => Skilltron.app.AppHelper.hideUserAlert()}
                    messageText={messageText}
                    canDownloadReport={true}
                    downloadReportText={downloadLinkText}
                    onExcelExport={exportInvalidUsersToExcel}/>
            </SkilltronUI.util.LocalizedOverlay>
        )
    }) 
}

export { 
    INVALID_USER_REASONS,
    getInvalidUserReason,
    getColumnsForExport,
    getInactiveAndEnrolledUsers,
    getExcelDataToExport,
    exportInvalidUserAsExcel,
    showInValidUsersAlert
}