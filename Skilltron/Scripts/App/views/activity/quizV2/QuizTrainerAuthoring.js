import QuizUIMfeWeb from './QuizUIMfeWeb';
const QuizTrainerAuthoring = ({
    user, 
    userContext, 
    quizData, 
    onClose, 
    onDone, 
    moduleInfo, 
    isModulePublished, 
    activitiesListForGenAI,
    defaultToAnalyticsMode
}) => {

    const quizId = JSON.parse(quizData.metaInformation).quizId ?? "";

    const onQuizPublish = (questionCount, estimatedDuration, isValid, quizMetaInformation) => {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("weblinkActivityView.saveInProgress")});
        var metaInformation = JSON.stringify(quizMetaInformation);
        var isActivityValid = quizData.isValid || isValid;
        var volume = questionCount;
        var activityDataToSave = new Skilltron.model.Activity({
            activityId: quizData.activityId,
            activityType : Skilltron.model.Activity.ActivityTypes.QUIZ_V2,
            volume: volume,
            isValid: isActivityValid,
            estimatedDuration: estimatedDuration,
            metaInformation: metaInformation
        });
        var updateActivityOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/activity/update"),
            parameterString: JSON.stringify(activityDataToSave),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();

                onDone({
                    metaInformation: metaInformation,
                    isActivityValid: isActivityValid,
                    activityVolume: volume
                });
            }
        });
        updateActivityOperation.submitRequest();
    }


    return <QuizUIMfeWeb user={user} 
                userContext={userContext}
                expectedComponent={Skilltron.model.FederatedMicroFrontendName.QuizComponents.TRAINER_VIEW}
                quizId={quizId}
                onClose={onClose}
                additionalProps={{
                    onQuizPublish: onQuizPublish,
                    moduleInfo: moduleInfo,
                    isModulePublished: isModulePublished,
                    activitiesListForGenAI: activitiesListForGenAI,
                    defaultToAnalyticsMode: defaultToAnalyticsMode
                }}/>
}

export default QuizTrainerAuthoring;