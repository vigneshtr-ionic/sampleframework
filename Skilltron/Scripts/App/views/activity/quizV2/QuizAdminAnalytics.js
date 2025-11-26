import QuizUIMfeWeb from "./QuizUIMfeWeb";
const QuizAdminAnalytics = ({user, userContext}) => {
    return <QuizUIMfeWeb user={user}
            userContext={userContext}
            ctrCls={"quiz-admin-view"}
            expectedComponent={Skilltron.model.FederatedMicroFrontendName.QuizComponents.ADMIN_QUIZ_V2_ANALYTICS_VIEW}
        />
}

export default QuizAdminAnalytics;