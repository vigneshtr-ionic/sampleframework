const {CertificateError} = require('../model/enum/CertificateError')
    
const downloadCertificate = function (certificateType, moduleId,event,callback ) {
    event.preventDefault();
    event.stopPropagation();
    Skilltron.app.AppHelper.showLoadingMask({
        text: S.getLocaleText("common.preparingCertificate"),
    });
    var downloadMyCertificateOperation = new Heuristix.AjaxCaller({
        serviceUrl: Skilltron.app.AppHelper.getServerUrl(
            "api/admin/generateCertificateForUser?certificateType={0}".format(
                certificateType
            )
        ),
        callType: Heuristix.AjaxCaller.MethodTypes.POST,
        parameterString: JSON.stringify({ courseId: moduleId }),
        callback: function (data) {
            var classWindow = window.open("about:blank", "_blank");
            Skilltron.app.AppHelper.hideLoadingMask();
            var fileData = JSON.parse(data);
            classWindow.location.href = fileData.pdfPath;
        },
    });
    downloadMyCertificateOperation.submitRequest({
            errorHandler: function (errorCode,errorText,errorMessage) {
                const response = JSON.parse(errorMessage);
                if(response?.errorCode===CertificateError.CERTIFICATE_NOT_FOUND){
                    if(typeof callback === 'function'){
                        callback();
                        return
                    }
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("skillDetailedView.creation.certificateNotAvailable")
                    })  
                }
            }
        }
    );
};

const getCertificateError = function (errorMessage){
    const response = JSON.parse(errorMessage);
    if(response?.errorCode===CertificateError.CERTIFICATE_NOT_FOUND){
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("skillDetailedView.creation.certificateTemplateNotAvailable")
                    }); 
    }
};


export {
    downloadCertificate,
    getCertificateError
}