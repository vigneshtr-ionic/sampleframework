import TrainerNavigationHelper from "../helpers/Trainer/TrainerNavigationHelper";
const reactToMessage = (data, reportViewFrame, params) => {
    var themeColor = LogoLoader.getLogoConfig().themeColor;
    if(data && data.type) {
        if (data.type === "reportview-data-request") {
            var msg = {};
            msg.accessToken =  Skilltron.app.StaticDataHelper.getDataFromCache("accessToken");
            msg.reportConfiguration = params.reportConfiguration;
            msg.exportInProgress = Skilltron.app.AppHelper.isExportInProgress();
            msg.skilltronAPIUrl = Skilltron.app.AppHelper.getServerUrl("");  //needed in user filter for reports
            msg.analyticsMicroServiceAPIUrl=Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""); // needed for report downloads
            msg.analyticsDotNet5MicroServiceAPIUrl=Skilltron.app.AppHelper.getAnalyticsDotNet5MicroServiceAPIUrl("");
            msg.modularMonolithAPIUrl = Skilltron.app.AppHelper.getModularMonolithApiUrl("")
            msg.skillLearningServiceAPIUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl(""); // needed for journey analytics
            msg.languageKey = Skilltron.app.AppHelper.retrieveUserLanguage();
            msg.terminologyInfoString = JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology());
            msg.journeyServiceUrl = Skilltron.app.AppHelper.getJourneyServiceUrl("");
            msg.invoicingServiceAPIUrl=Skilltron.app.AppHelper.getInvoicingServiceApiUrl("");
            msg.classroomMicroServiceAPIUrl=Skilltron.app.AppHelper.getClassroomMicroServiceApiUrl("");
            msg.user = { //passing basic user info to report view, needed for filter request
                userId:params.user.userId,
                dbPointer:params.user.dbPointer,
                userName:params.user.userName,
                firstName:params.user.firstName,
                lastName:params.user.lastName,
                allowedContexts:params.user.allowedContexts,
            };
            msg.isRestrictedAdminUser = params.user.isRestrictedAdminUser();
            msg.applicationSettings = JSON.stringify(params.user.applicationSettings)
            msg.themeColor = themeColor;

            if (reportViewFrame) {
                reportViewFrame.sendMessage({
                    type: "reportview-data-response",
                    msg: msg
                });
            }
        }
        else if(data.type === "reportview-userstatus-request") {
            var userStatus = Skilltron.model.User.getUserStatusOptions(true); // Including Guest users
            if(reportViewFrame) {
                reportViewFrame.sendMessage({
                    type: "reportview-userstatus-response",
                    msg: userStatus
                });
            }
        }
        else if(data.type === "reportview-moduleType-request") {
            var moduleType = Skilltron.model.skill.SkillModule.getModuleTypeOptionsForReporting(params.user.isArtifactSearchEnabled());
            if(reportViewFrame) {
                reportViewFrame.sendMessage({
                    type: "reportview-moduleType-response",
                    msg: moduleType
                });
            }
        }
        else if(data.type === "reportview-activityType-request") {
            var activityType = Skilltron.model.Activity.getActivityTypeOptionsForReporting(params.user.isGo1Enabled());
            if(reportViewFrame) {
                reportViewFrame.sendMessage({
                    type: "reportview-activityType-response",
                    msg: activityType
                });
            }
        }
        else if(data.type === "send-post-msg"){
            params.onMessageReceivedFromMfe(data.msg)
        }
        else if (data.type === "navigate-to-module-trainer-screen"){
            TrainerNavigationHelper.navigateToTrainerModuleScreen(data.msg, params.user, true);
        }
        else if(data.type === "close-iframe"){
            params.navigateToAdminLanding && params.navigateToAdminLanding()
        }
        else if(data.type==='navigate-to-reportHub'){
            params.navigateToAdminLanding && params.navigateToAdminLanding()
            Skilltron.app.AppHelper.navigateToUrl("/reportHub");
        }
        else if(data.type==='open-reportHub-in-new-tab'){
           window.open("{0}/#!{1}".format(window.location.origin, "/reportHub"));
        }
        else if(data.type === "organizational-report-data-request") {
            if(reportViewFrame) {
                reportViewFrame.sendMessage({
                    type: "organizational-report-data-response",
                    msg: params.additionalReportData
                });
            }
        }
    }
}

export {reactToMessage};
