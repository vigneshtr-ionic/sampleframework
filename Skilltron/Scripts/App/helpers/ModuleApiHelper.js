/**
 * Makes an API call with the given URL and HTTP method.
 * Returns a Promise.
 *
 * @param {string} serviceUrl - The URL for the API service.
 * @param {string} httpMethod - The HTTP method for the API call (e.g., 'GET', 'POST').
 * @param {function} resolve - The callback function to be executed on a successful API response.
 * @param {function} reject - The callback function to be executed if there is an error in the API call.
 * @param {object} [payload=null] - The payload data to be sent with the API request (default is null).
 */
const getModuleApiResponse = (serviceUrl, httpMethod, resolve, reject, payload = null) => {
    new Heuristix.AjaxCaller({
        serviceUrl: serviceUrl,
        callType: httpMethod,
        headers: [{
            name: "Access-Token",
            value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
        }],
        parameterString: JSON.stringify(payload),
        callback: response => {
            var responseData = JSON.parse(response);
            resolve(responseData);
        }
    })
    .submitRequest({
        errorHandler: function(status, statusText, responseText){
            reject(responseText)
        }        
    });
}



/**
 * Calls the API to clone a module to a new skill.
 * Creates a new module from an existing module under the given skill ID.
 * Returns the newly created module ID.
 *
 * @param {number} skillId - The ID of the skill from which the module is cloned.
 * @param {number} moduleId - The ID of the module to be cloned.
 * @returns {Promise<number>} - A Promise that resolves with the newly created module ID.
 */
export const createNewVersion = (skillId, moduleId) => {
    return new Promise((resolve, reject) => {
        const queryString = `fromSkillId=${skillId}&toSkillId=${skillId}&moduleId=${moduleId}&versioning=true`
        const apiUrl = "api/module/cloneModuleToNewSkill?{0}".format(queryString);
        const serviceUrl = Skilltron.app.AppHelper.getServerUrl(apiUrl);
        getModuleApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.GET, resolve, reject);
    })
}


/**
 * Calls the API to delete a module.
 * Removes the module from the skill based on the given module ID.
 * Returns true on successful deletion.
 *
 * @param {number} moduleId - The ID of the module to be deleted.
 * @returns {Promise<boolean>} - A Promise that resolves with true on successful deletion.
 */
export const deleteModuleVersion = (moduleId) => {
    return new Promise((resolve, reject) => {
        const apiUrl = "api/module/delete/{0}".format(moduleId);
        const serviceUrl = Skilltron.app.AppHelper.getServerUrl(apiUrl);
        getModuleApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.GET, resolve, reject);
    })
}


/**
 * Calls the API to get module acticities details.
 * Fetch the module activities details based on moduleId and user context.
 * Returns module details with list of module activities.
 *
 * @param {number} moduleId - The ID of the module to be retrieved.
 * @returns {Promise<boolean>} - A Promise that resolves with true on successful details retrieval.
 */
export const getModuleDetailWithActivities = (moduleId, userContext, isLearnerSearchView = false) => {
    return new Promise((resolve,reject)=>{
        const isSkillMaster = userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER;
        const methodName = isSkillMaster ? "getModuleWithActivities" : "getModuleWithActivitiesForLearner";
        const serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/activity/{0}/{1}/{2}?isLearnerSearchView={3}".format(methodName, moduleId, userContext,isLearnerSearchView));
        getModuleApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.GET, resolve, reject);
    });
}

/**
 * Calls the API to get list of module versions available for an user
 * Fetch the module versions based on moduleId.
 * Returns list of module version.
 *
 * @param {number} moduleId - The ID of the module to be retrieved.
 * @param {boolean} isLearnerSearchView - Is the API call is from learner serach view
 * @returns {Promise<boolean>} - A Promise that resolves with true on successful details retrieval.
 */
export const getVersionList = (moduleId, isLearnerSearchView = false) => {
    return new Promise((resolve, reject) => {
        const serviceUrl = Skilltron.app.AppHelper.getModularMonolithApiUrl("v1/api/module/{0}/versions?isLearnerSearchView={1}".format(moduleId,isLearnerSearchView));
        getModuleApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.GET, resolve, reject);
    });
}
