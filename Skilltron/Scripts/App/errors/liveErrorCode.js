
const _getErrorMessages = () => ({
    "JS_Common_301": S.getLocaleText("skillDetailedView.creation.sessionValidationAlertMessage"),
    "JS_MsTeams_001": S.getLocaleText("skillDetailedView.creation.invalidAppId"),
    "JS_MsTeams_002": S.getLocaleText("skillDetailedView.creation.expiredClientSecret"),
    "JS_MsTeams_003": S.getLocaleText("skillDetailedView.creation.readPermission"),
    "JS_MsTeams_004": S.getLocaleText("skillDetailedView.creation.apiPermissionList"),
    "JS_MsTeams_006": S.getLocaleText("skillDetailedView.creation.invalidMeetingDetails"),
    "JS_MsTeams_007": S.getLocaleText("skillDetailedView.creation.noRecordForUser"),
    "JS_MsTeams_008": S.getLocaleText("skillDetailedView.creation.inactiveMail"),
    "JS_MsTeams_013": S.getLocaleText("skillDetailedView.creation.invalidClientSecret"),
    "JS_MsTeams_014": S.getLocaleText("skillDetailedView.creation.invalidTenantId"),
    "JS_Zoom_200": S.getLocaleText("skillDetailedView.creation.inActiveAccount"),
    "JS_Zoom_201": S.getLocaleText("skillDetailedView.creation.zoomInvalidCredentials"),
    "JS_Zoom_203": S.getLocaleText("skillDetailedView.creation.invalidAccountId"),
    "JS_Zoom_210": S.getLocaleText("skillDetailedView.creation.zoomScope"),
});


module.exports = {
    getErrorMessages: _getErrorMessages
}