let _getErrorMessages = function(){
    return {
        "DIS_Module_001": S.getLocaleText("moocModule.message.noOneHasAccessToMooc"),
        "DIS_Module_002": S.getLocaleText("moocModule.message.oneOrMoreUsersDoNotHaveAccessToMooc"),
        "DIS_Module_003": S.getLocaleText("skillDetailedView.creation.instructorOfBatch")
    };
}

module.exports = {
    getErrorMessages: _getErrorMessages
}