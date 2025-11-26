Utils.namespace("Skilltron.app");

Skilltron.app.ImageServiceHelper = (function () {
    var _updateUnsplashImageTracker = function (imageId){
        var apiParamString = Skilltron.app.AppHelper.getJoinQueryString({
            ImageId: imageId
        });
        var getRecommendedImageUrl = new Heuristix.AjaxCaller({
            serviceUrl: "{0}?{1}".format(Skilltron.app.AppHelper.getImageSearchMicroServiceAPIUrl("license"),apiParamString),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callback: function (response) {
                console.log('unsplash url', response);
            }
        });
        getRecommendedImageUrl.submitRequest({
            errorHandler: function (errorCode, status, statusText) {
                console.warn('Failed', statusText);
            }
        });
    };
    return {
        updateUnsplashImageTracker: _updateUnsplashImageTracker
    }
})();

module.exports = Skilltron.app.ImageServiceHelper;
