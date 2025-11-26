import FederatedMfeStrangler from "../../../components/FederatedMfeStrangler";

export const QuizUIMfeWeb = ({ user, userContext, expectedComponent, quizId, onClose, additionalProps, ctrCls = "", setLearnerQuizRef = () => {} }) => {

    const getLanguageOptions = () => {
        var contentLanguages = user.getAllowedContentLanguages();
        var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
        return contentLanguageOptions.filter(lang => contentLanguages.some(allowedLanguage => allowedLanguage === lang.lang));
    }

    return (
        <FederatedMfeStrangler 
            mfeImportName={Skilltron.model.FederatedMicroFrontendName.QUIZ_UI_WEB}
            user={user}
            userContext={userContext}
            ctrCls={ctrCls}
            showLoadingMask={true}
            loadingMessage={" "}
            expectedComponent={expectedComponent}
            >
            {(QuizComponent, props) => {
                return (<span>
                <QuizComponent
                    ref={(_ref)=>{
                        setLearnerQuizRef(_ref)
                    }}
                    languageOptions={getLanguageOptions()}
                    {...props}
                    {...additionalProps}
                    onClose={onClose}
                    quizId={quizId}
                />
                </span>)
            }}
        </FederatedMfeStrangler>
    )
   
}


export default QuizUIMfeWeb;