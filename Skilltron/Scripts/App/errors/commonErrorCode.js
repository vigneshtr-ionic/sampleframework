let _getErrorMessages = function(){
    return {
        "DIS_Common_001": S.getLocaleText("fileProcessor.uploadFailed").format(S.getLocaleText("fileProcessor.invalidFile")),
        "DIS_Common_002": S.getLocaleText("fileProcessor.maliciousFileDetected"),
        "DIS_Common_003": S.getLocaleText("common.emptyExcel"),
        "DIS_Common_007": S.getLocaleText("skillDetailedView.journey.journeyUserAddForbbidenError")
    };
}

module.exports = {
    getErrorMessages: _getErrorMessages
}
