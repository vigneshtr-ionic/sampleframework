const getApprovalWorkflowApiResponse = (serviceUrl, httpMethod, resolve, reject, payload = null) => {
    new Heuristix.AjaxCaller({
        serviceUrl: serviceUrl,
        callType: httpMethod,
        headers: [{
            name: "Access-Token",
            value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
        }],
        parameterString: JSON.stringify(payload),
        callback: response => {
            
            try{
                var responseData = JSON.parse(response);
                resolve(responseData);
            }
            catch (error) {
                reject(error);
            }
        }
    }).submitRequest();
}

const getMappedWorkflowForEntity = (entityId, entityType) => {
    return new Promise((resolve, reject) =>{ 
        const apiUrl = "api/workflows/entity/{0}/entityType/{1}/entity-mappings".format(entityId, entityType);
        const serviceUrl = Skilltron.app.AppHelper.getApprovalWorkflowAPIUrl(apiUrl);
        getApprovalWorkflowApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.GET, resolve, reject);
    }) 
}

const getManagerTypeDefination = () => {
    return new Promise((resolve, reject) => {
        const serviceUrl = Skilltron.app.AppHelper.getServerUrl("api/user/getManagerTypeDefinitions");
        getApprovalWorkflowApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.GET, resolve, reject)
    })
}

const getWorkflowList = () => {
    return new Promise((resolve, reject) =>{
        const apiUrl = "api/workflows/names";
        const serviceUrl = Skilltron.app.AppHelper.getApprovalWorkflowAPIUrl(apiUrl)
        getApprovalWorkflowApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.GET, resolve, reject)
    })
}

const updatedApprovalWorkflowForEntity = (payload) => {
    return new Promise((resolve, reject) => {
        const apiUrl = "api/workflows/entity-mappings";
        const serviceUrl = Skilltron.app.AppHelper.getApprovalWorkflowAPIUrl(apiUrl)
        getApprovalWorkflowApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.POST, resolve, reject, payload);
    })
}

const getWorkflowDetails = (workflowId) => {
    return new Promise((resolve, reject) => {
        const apiUrl = "api/workflows/" + workflowId;
        const serviceUrl = Skilltron.app.AppHelper.getApprovalWorkflowAPIUrl(apiUrl)
        getApprovalWorkflowApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.GET, resolve, reject)
    })
}

const raiseRequestForSelfEnroll = (entityId, entityType, payload) => {
    return new Promise((resolve, reject) => {
        const apiUrl = "api/workflows/entity/{0}/entityType/{1}/raise-request".format(entityId, entityType);
        const serviceUrl = Skilltron.app.AppHelper.getApprovalWorkflowAPIUrl(apiUrl);
        getApprovalWorkflowApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.POST, resolve, reject, payload);
    })
} 

const getPendingRequestForUser = (queryParams) => {
    return new Promise((resolve, reject) => {
        const apiUrl = "api/workflows/request?{0}".format(Skilltron.app.AppHelper.getJoinQueryString(queryParams));
        const serviceUrl = Skilltron.app.AppHelper.getApprovalWorkflowAPIUrl(apiUrl);
        getApprovalWorkflowApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.GET, resolve, reject)
    }) 
}

const raiseRequestForUserBulk = (payload) => {
    return new Promise((resolve, reject) =>{
        const apiUrl = "api/workflows/bulk/raise-request";
        const serviceUrl = Skilltron.app.AppHelper.getApprovalWorkflowAPIUrl(apiUrl);
        getApprovalWorkflowApiResponse(serviceUrl, Heuristix.AjaxCaller.MethodTypes.POST, resolve, reject, payload)
    })
}

export {
    getWorkflowList,
    getMappedWorkflowForEntity,
    getManagerTypeDefination,
    updatedApprovalWorkflowForEntity,
    getWorkflowDetails,
    raiseRequestForSelfEnroll,
    getPendingRequestForUser,
    raiseRequestForUserBulk
};
