import { isJSON } from "../JsonHelper";

/**
 * Executes an API request with the given parameters.
 *
 * @param {string} serviceUrl - The full service URL for the API request.
 * @param {string} method - The HTTP method (e.g., 'GET', 'POST', 'PUT', 'DELETE').
 * @param {object|null} payload - The payload data for the request (default is null).
 * @param {boolean} authenticate - Whether to include an authentication token in the headers.
 * @returns {Promise<object>} - A Promise that resolves with the API response or rejects with an error.
 */
export function apiRequestHandler(serviceUrl, method = "GET", payload = null, authenticate = true) {
    if (!serviceUrl) {
        throw new Error("Service URL is required to initialize the API request handler.");
    }

    return new Promise((resolve, reject) => {
        const headers = authenticate
            ? [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }]
            : null;

        new Heuristix.AjaxCaller({
            serviceUrl,
            callType: method,
            parameterString: payload ? JSON.stringify(payload) : null,
            headers: headers,
            callback: (response) => {
                const responseData = isJSON(response) ? JSON.parse(response) : null;
                resolve(responseData);
            },
        })
        .submitRequest({
            errorHandler: (status, statusText, responseText) => {
                reject({ status, statusText, responseText });
            },
        });
    });
}
