import { isJSON } from "../../../helpers/JsonHelper";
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
const fetchCustomNotificationApiResponse = (serviceUrl, httpMethod, resolve, reject, payload = null) => {
    new Heuristix.AjaxCaller({
        serviceUrl: serviceUrl,
        callType: httpMethod,
        headers: [{
            name: "Access-Token",
            value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
        }],
        parameterString: JSON.stringify(payload),
        callback: response => {
            let responseData = isJSON(response) ? JSON.parse(response) : {};
            resolve(responseData);
        }
    })
    .submitRequest({
        errorHandler: function(status, statusText, responseText){
            reject({responseText, status, statusText});
        }
    });
}

/**
 * Constructs the API route URL based on the moduleId and notificationId.
 *
 * @param {number} moduleId - The ID of the module.
 * @param {number} notificationId - The ID of the notification.
 * @returns {string} - The constructed API route URL.
 */
const getRouteUrl = (moduleId = 0, notificationId = "") => {
    let urlPath = `v1/modules/${moduleId}/custom-notifications/${notificationId}`;
    if (!notificationId) {
        urlPath = `v2/modules/${moduleId}/custom-notifications`;
    }
    return Skilltron.app.AppHelper.getSelfpacedModuleApiUrl(urlPath)
}

/**
 * Calls the API to get module activities details.
 * Fetches the module activities details based on moduleId and user context.
 * Returns module details with a list of module activities.
 *
 * @param {number} moduleId - The ID of the module to be retrieved.
 * @returns {Promise<object>} - A Promise that resolves with the module details.
 */
export const getCustomNotification = (moduleId = 0) => {
    return new Promise((resolve, reject) => {
        const apiUrl = getRouteUrl(moduleId);
        fetchCustomNotificationApiResponse(apiUrl, Heuristix.AjaxCaller.MethodTypes.GET, resolve, reject);
    });
}

/**
 * Calls the API to create a custom notification.
 * Creates a new custom notification under the given module ID.
 * Returns the newly created notification details.
 *
 * @param {number} moduleId - The ID of the module for the custom notification.
 * @param {object} payload - The payload data for the custom notification.
 * @returns {Promise<object>} - A Promise that resolves with the newly created custom notification details.
 */
export const createCustomNotification = (moduleId = 0, payload = null) => {
    return new Promise((resolve, reject) => {
        const apiUrl = getRouteUrl(moduleId);
        fetchCustomNotificationApiResponse(apiUrl, Heuristix.AjaxCaller.MethodTypes.POST, resolve, reject, payload);
    });
}

/**
 * Calls the API to update a custom notification.
 * Updates the custom notification based on moduleId, notificationId, and payload.
 * Returns true on successful update.
 *
 * @param {number} moduleId - The ID of the module.
 * @param {number} notificationId - The ID of the notification to be updated.
 * @param {object} payload - The payload data for the update.
 * @returns {Promise<boolean>} - A Promise that resolves with true on successful update.
 */
export const updateCustomNotification = (moduleId = 0, notificationId = "", payload = null) => {
    return new Promise((resolve, reject) => {
        const apiUrl = getRouteUrl(moduleId, notificationId);
        fetchCustomNotificationApiResponse(apiUrl, Heuristix.AjaxCaller.MethodTypes.PUT, resolve, reject, payload);
    });
}


/**
 * Calls the API to delete a custom notification.
 * Removes the custom notification based on the given module ID and notification ID.
 * Returns true on successful deletion.
 *
 * @param {number} moduleId - The ID of the module.
 * @param {number} notificationId - The ID of the notification to be deleted.
 * @returns {Promise<boolean>} - A Promise that resolves with true on successful deletion.
 */
export const deleteCustomNotification = (moduleId = 0, notificationId = 0) => {
    return new Promise((resolve, reject) => {
        const apiUrl = getRouteUrl(moduleId, notificationId);
        fetchCustomNotificationApiResponse(apiUrl, Heuristix.AjaxCaller.MethodTypes.DELETE, resolve, reject);
    });
}