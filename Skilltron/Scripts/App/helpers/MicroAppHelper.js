Utils.namespace("Skilltron.app");

Skilltron.app.MicroAppHelper=(function () {

    _getRequestConfig=function(props) {
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(props.user.getPeopleEvaluationConfig());
        var msg={};
        msg.accessToken =  Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
        msg.reportConfiguration = props.reportConfiguration;
        msg.exportInProgress = Skilltron.app.AppHelper.isExportInProgress();
        msg.skilltronAPIUrl = Skilltron.app.AppHelper.getServerUrl("");  //needed in user filter for reports
        msg.analyticsMicroServiceAPIUrl=Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""); // needed for report downloads
        msg.skillLearningServiceAPIUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(""); // needed for journey analytics
        msg.metricsMicroServiceAPIUrl = Skilltron.app.AppHelper.getMetricsMicroServiceAPIUrl(""); //needed for metrics
        msg.coachingMicroServiceAPIUrl = Skilltron.app.AppHelper.getCoachingMicroServiceAPIUrl(""); //needed for kpi coaching
        msg.fileuploadMicroServiceAPIUrl = Skilltron.app.AppHelper.getFileUploadApiUrl("");
        msg.videouploadMicroServiceAPIUrl = Skilltron.app.AppHelper.getVideoUploadServiceApiUrl("");
        msg.languageKey = Skilltron.app.AppHelper.retrieveUserLanguage();
        msg.terminologyInfoString = JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology());
        msg.peerCoachingEnabled = props.user.isPeerCoachingEnabled();
        msg.canShowCoachingModule = props.user.canShowCoachingModule();
        msg.canShowRecommendedModuleSection = props.user.canShowRecommendedModuleSection();
        msg.skillBasedAssessmentsEnabled = peopleEvalConfig.isSkillBasedAssessmentEnabled();
        msg.canShowMetrics = props.user.isKPIMetricsEnabled();
        msg.user = { //passing basic user info to report view, needed for filter request
            userId:props.user.userId,
            dbPointer:props.user.dbPointer,
            userName:props.user.userName,
            firstName:props.user.firstName,
            lastName:props.user.lastName
        }
        return msg;
    }
    return{
        getRequestConfig:_getRequestConfig
    }

})();

module.exports = Skilltron.app.MicroAppHelper;