import React, {PropTypes} from "react";

const EvaluationAnalyticsModal = ({user, onClose, onClickHome, evaluationInfo}) => {
    const {
        evaluationsWebUrl,
        isFrontlineUsecaseEnabled
    } = new Skilltron.model.PeopleEvaluationConfiguration(user.getPeopleEvaluationConfig());
    let feedbackReportRef = null;

    const onReceivePostMessage = (data = {}) => {
        const {userId, dbPointer,} = user;
        const {evaluationId = 0, evaluationRunId = 0, evaluationName = ''} = evaluationInfo;
        const themeColor = LogoLoader.getLogoConfig().themeColor;

        switch (data?.type) {
            case "evaluation-data-request":
                feedbackReportRef.sendMessage({
                    type: "evaluation-analytics-response",
                    evaluationAnalyticsData: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        isFrontlineUsecase: isFrontlineUsecaseEnabled(),
                        evaluationMicroServiceAPIUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                        lxpSkillServiceApi: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(""),
                        userId,
                        dbPointer,
                        themeColor,
                        evaluationId,
                        evaluationRunId,
                        evaluationName,
                        evaluationInfo,
                        user
                    }
                });
                break;
            case "go-home":
                onClickHome();
                break;
            case "close-iframe":
                onClose();
                break;
        }
    }

    return (
            <div className="user-alert full-height">
                <SkilltronUI.view.admin.ExternalPageView
                    user={user}
                    ctrCls={'micro-experience-external-page-iframe'}
                    ref={ref => feedbackReportRef = ref}
                    onMessageReceive={onReceivePostMessage}
                    pageUrl={evaluationsWebUrl}/>
            </div>
    );
}

EvaluationAnalyticsModal.propTypes = {
    user: PropTypes.object.isRequired,
    onClose: PropTypes.func.isRequired,
    evaluationInfo: PropTypes.object
}

EvaluationAnalyticsModal.defaultProps = {
    evaluationInfo: null
}

export default EvaluationAnalyticsModal;
