const getDeletionMessage = (isNavigatedFromTrainerSkillsViewV2) => {
        var authorDeletionMsg = !!isNavigatedFromTrainerSkillsViewV2
            ? S.getLocaleText("skillDetailedView.pureSkillAuthorDeletions")
            : S.getLocaleText("skillDetailedView.skillAuthorDeletions");
        var userDeletionMsg = !!isNavigatedFromTrainerSkillsViewV2
            ? S.getLocaleText("skillDetailedView.pureSkillUserDeletionWarning")
            : S.getLocaleText("skillDetailedView.userDeletionWarning");

        return {
            authorDeletionMsg: authorDeletionMsg,
            userDeletionMsg: userDeletionMsg,
        };
    };

export default getDeletionMessage;
