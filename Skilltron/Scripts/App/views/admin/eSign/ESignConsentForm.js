import ESignMfeWeb from './ESignMfeWeb';
const ESignConsentForm = ({
    user,
    userContext,
    onClose,
    learnerId,
    entityId,
    entityType,
    onSubmit,
    onCancel,
    viewType=null,
    signatureId=null

}) => {

    const onOkButtonClick = () => {
        onSubmit();
    }
    const onCloseButtonClick = () => {
        onCancel();
    }

    return <ESignMfeWeb user={user}
        userContext={userContext}
        expectedComponent={Skilltron.model.FederatedMicroFrontendName.ESignComponents.E_SIGN_CONSENT_FORM_POPUP}
        onClose={onClose}
        additionalProps={{
            learnerId: learnerId,
            entityId: entityId,
            entityType: entityType,
            onOkButtonClick: onOkButtonClick,
            onCloseButtonClick: onCloseButtonClick,
            viewType: viewType,
            signatureId:signatureId
        }}
    />
}

export default ESignConsentForm;