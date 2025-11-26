import { apiRequestHandler } from "./ApiCaller";
import { SelfpacedServicEndPoints } from "./EndPoints";

/**
 * Constructs a full service URL by ensuring proper formatting.
 *
 * @param {string} endpoint - The relative API endpoint.
 * @returns {string} - The fully formatted service URL.
 */
const _GetServiceUrl = (endpoint) =>{
    const selfpacedServiceUrl =  Skilltron.app.AppHelper.getSelfpacedModuleApiUrl("");
    return`${selfpacedServiceUrl.replace(/\/$/, "")}/${endpoint.replace(/^\//, "")}`;
}

/**
 * Get the eSignature template for a specific module.
 * 
 * @param {string} moduleId - The ID of the module for which the eSignature template is being retrieved.
 * @returns {Promise<object>} - A promise resolving to the eSignature template data.
 */
const GetEsignatureTemplate = async (moduleId) => {
    let url = `${SelfpacedServicEndPoints.Esignature.SP_TEMPLATE}?EntityId=${moduleId}`;
    try {
        const response = await apiRequestHandler(_GetServiceUrl(url));
        return response;
    } catch {}
};

/**
 * Get all available eSignature templates.
 * 
 * @returns {Promise<object[]>} - A promise resolving to an array of eSignature templates.
 */
const GetAlleSignatureTemplate = async () => {
    try {
        const url = `${SelfpacedServicEndPoints.Esignature.SP_TEMPLATE}?FetchCount=1000`;
        const response = await apiRequestHandler(_GetServiceUrl(url));
        return response;
    } catch {}
};

/**
 * Update the eSignature template for a specific module.
 * 
 * @param {string} moduleId - The ID of the module for which the eSignature template is being updated.
 * @param {string} templateId - The ID of the eSignature template to associate with the module.
 * @returns {Promise<object>} - A promise resolving to the response of the update operation.
 */
const UpdateEsignatureTemplateForModule = async (moduleId, templateId) => {
    const payload = {
        signatureId: templateId,
        entityId: moduleId,
    };
    const url = SelfpacedServicEndPoints.Esignature.SP_TEMPLATE;
    try {
        const response = await apiRequestHandler(_GetServiceUrl(url), Heuristix.AjaxCaller.MethodTypes.POST, payload);
        return response;
    } catch {}
};


/**
 * Fetches the e-signature consent status for a learner.
 * 
 * @param {string} userId - The unique identifier of the learner.
 * @param {string} entityId - The unique identifier of the entity.
 * @param {string} entityType - The type of the entity.
 * @returns {Promise<Object>} - The response object containing consent status.
 */
const GetLearnerEsignatureConsentForLearner =  async (userId, entityId,entityType) => {
    const url= SelfpacedServicEndPoints.Esignature.GET_LEARNER_CONSENT.format(userId,entityId,entityType)
    try{

        const response =  await apiRequestHandler(_GetServiceUrl(url))
        return response;
    }
    catch(ex){
        throw ex
    }
}


export { GetEsignatureTemplate, UpdateEsignatureTemplateForModule, GetAlleSignatureTemplate, GetLearnerEsignatureConsentForLearner };
