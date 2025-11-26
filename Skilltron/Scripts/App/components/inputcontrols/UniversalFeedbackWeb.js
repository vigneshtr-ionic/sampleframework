import FederatedMfeStrangler from "../FederatedMfeStrangler"
import PropTypes from 'prop-types';
export const UniversalFeedbackWeb = ({user,userContext,isCustomTrigger = false, setUniversalFeedbackRef = () => {}, onClose = () =>{},featureFeedbackConfigs}) => {
    let universalFeedbackconfigs = {
        sid: Skilltron.app.StaticDataHelper.getDataFromCache("sid"),
        userIdentity: Skilltron.app.StaticDataHelper.getDataFromCache("userIdentity"),
    };
    let configs ={
        "universal-feedback" : universalFeedbackconfigs,
        "feature-feedback": featureFeedbackConfigs
    };
    return (
        <FederatedMfeStrangler
            showLoadingMask={true}
            loadingMessage={" "}
            mfeImportName={Skilltron.model.FederatedMicroFrontendName.UNIVERSAL_FEEDBACK_WEB}
            user={user}
            userContext={userContext}
            ctrCls={!isCustomTrigger ? 'universal-feedback-trigger-container' : ''}
            >
            {(Component, commonProps) =>{
                return(
                    <div className= {featureFeedbackConfigs?.isFeatureFeedback ? "feedback-container" : ""}> {/*temporarily wrapping with div to use ref*/}
                        <Component
                            configs={configs}
                            baseName={"/"}
                            {...commonProps}
                            isCustomTrigger={isCustomTrigger}
                            ref={(_ref)=>{
                                setUniversalFeedbackRef(_ref)
                            }}
                            onClose={onClose}
                        />
                    </div>
                )

                }
            }
        </FederatedMfeStrangler>

    )
}

UniversalFeedbackWeb.propTypes = {
    user: PropTypes.object.isRequired,
    userContext: PropTypes.number.isRequired,
    isCustomTrigger: PropTypes.bool,
    setUniversalFeedbackRef: PropTypes.func,
    featureFeedbackConfigs: PropTypes.object,
};