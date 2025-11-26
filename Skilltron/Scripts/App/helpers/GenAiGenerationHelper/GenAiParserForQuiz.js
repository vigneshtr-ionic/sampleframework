export const parseContentForQuizGeneration = (payload) => {
    return new Promise((resolve, reject) => {
        new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getParserSubmissionApiUrl("clientContentParser"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(payload),
            callback: () => {
                resolve();
            }
        })
        .submitRequest()
    })
    
}