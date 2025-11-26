
const _getErrorMessages = () => ({
    "DIS_User_001": S.getLocaleText("admin.userAdministration.userManipulationScreen.basicUserValidationError.email"),
    "DIS_User_002": S.getLocaleText("admin.userAdministration.userManipulationScreen.basicUserValidationError.mobileNumber"),
    "DIS_User_003": S.getLocaleText("admin.userAdministration.userManipulationScreen.basicUserValidationError.firstName"),
    "DIS_User_004": S.getLocaleText("admin.userAdministration.userManipulationScreen.basicUserValidationError.lastName"),
    "USER_HAS_REPORTEES" : S.getLocaleText("admin.userAdministration.userManipulationScreen.userDeactivationErrorMsg")
})

module.exports = {
    getErrorMessages: _getErrorMessages 
}