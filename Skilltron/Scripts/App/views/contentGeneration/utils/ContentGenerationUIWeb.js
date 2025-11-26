import FederatedMfeStrangler from "../../../components/FederatedMfeStrangler";

const ContentGenerationUIWeb = ({ user, userContext, expectedComponent, onClose, additionalProps, ctrCls = ""}) => {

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
            {(ContentGenerationComponent, props) => {
                return (<span>
                <ContentGenerationComponent
                    languageOptions={getLanguageOptions()}
                    {...props}
                    {...additionalProps}
                    onClose={onClose}
                />
                </span>)
            }}
        </FederatedMfeStrangler>
    )
   
}


export default ContentGenerationUIWeb;