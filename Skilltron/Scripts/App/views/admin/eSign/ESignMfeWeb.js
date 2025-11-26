import FederatedMfeStrangler from "../../../components/FederatedMfeStrangler";

export const ESignMfeWeb = ({ user, userContext, onClose, expectedComponent ,additionalProps, ctrCls = "" }) => {

    const getLanguageOptions = () => {
        var contentLanguages = user.getAllowedContentLanguages();
        var contentLanguageOptions = Skilltron.app.AppHelper.getLanguageOptions();
        return contentLanguageOptions.filter(lang => contentLanguages.some(allowedLanguage => allowedLanguage === lang.lang));
    }

    return (
        <FederatedMfeStrangler 
            mfeImportName={Skilltron.model.FederatedMicroFrontendName.ESIGN_WEB}
            user={user}
            userContext={userContext}
            ctrCls={ctrCls}
            showLoadingMask={true}
            loadingMessage={" "}
            expectedComponent={expectedComponent}
            >
            {(ESignComponent, props) => {
                return (<span>
                <ESignComponent
                    ref={(_ref)=>{
                        setESignRef(_ref)
                    }}
                    baseName={"admin/eSignature"}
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

export default ESignMfeWeb;