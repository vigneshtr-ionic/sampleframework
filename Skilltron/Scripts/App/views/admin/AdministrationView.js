import BetaTag from "../../components/BetaTag";
import FederatedMfeStrangler from "../../components/FederatedMfeStrangler";
import ApprovalWorkflowPostMessageType from "../../model/approvalWorkflow/ApprovalWorkFlowPostMessageType";
import QuizAdminAnalytics from "../activity/quizV2/QuizAdminAnalytics";
import ApprovalWorkflowExternalPageView from "../corporate/approvalWorkflow/ApprovalWorkflowExternalPageView";
import { SearchVersions } from "../../model/enum/SearchVersions";
import ESignMfeWeb from "./eSign/ESignMfeWeb";
import PeopleEvaluationPostMessageTypes from "../../model/peopleevaluation/PeopleEvaluationPostMessageTypes";
import CertificatesBuilderView from "./certificatesView/CertificatesBuilderView";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.AdministrationView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        viewType: React.PropTypes.string,
        viewMode: React.PropTypes.any,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    ViewsTobeShownInFullScreen: [
        V.AdminViewTypes.OJT,
        V.AdminViewTypes.EVALUATIONS,
        V.AdminViewTypes.APPROVALWORKFLOWS,
        V.AdminViewTypes.ESIGNATURE
    ],

    getInitialState: function () {
        return {
            isExternalComponentLoaded: false,
            isLiveV1Enabled: false,
            canViewScoreCard: false,
            journeyData: {},
            isMoocAvailable : false,
            quizReportTabState: V.AdminQuizReportTypes.QUIZ_V1
        }
    },

    getDefaultProps: function () {
        return {
            viewType: null,
            viewMode: 1
        }
    },

    componentDidMount: function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getMOOCPartners().then(function (allMoocPartners) {
            var isLiveV1Enabled = allMoocPartners.some(function (p) {
                return p.partnerId === Skilltron.model.MOOCPartners.Partners.DISPRZ;
            });
            me.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                isLiveV1Enabled: isLiveV1Enabled
            }, function () {
                if (me.props.viewType === V.AdminViewTypes.KPIMETRICS && me.props.user.getMetricsApiVersion() === "v2") {
                    me.renderKpiMetrics();
                }
            });
        });
        Skilltron.app.AppHelper.bind("routing:afterRoute", this.afterRoute)
        this.getPaymentDueDate();
        this.checkForMoocContentProviders();
    },

    componentWillUnmount() {
        Skilltron.app.AppHelper.unbind("routing:afterRoute", this.afterRoute)
    },

    componentDidUpdate(prevProps) {
        if (prevProps.viewType !== this.props.viewType) {
            Skilltron.app.AppHelper.fire("paymentalert:show")
            this.setIsUserTeamCoachMarkClosed(prevProps?.viewType);
        }
    },

    afterRoute(currentUrl, newUrl) {
        if (
            newUrl.includes(V.AdminViewTypes.KPIMETRICS) &&     // typeInfo.viewType === V.AdminViewTypes.KPIMETRICS
            this.props.user.getMetricsApiVersion() === "v2"
        ) {
            this.renderKpiMetrics();
        }
    },

    getPaymentDueDate() {
        var getPaymentDueDate = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getPaymentDueDate"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var dueDate = JSON.parse(data);
                var paymentData = JSON.parse(dueDate) || {};
                var paymentOverdueDate = moment(paymentData.paymentOverdueDate).format("DD MMM'YYYY");
                Skilltron.app.AppHelper.fire("paymentalert:show", {
                    paymentDueDate: paymentOverdueDate,
                    paymentAlertEnabled: paymentData.enabled
                })
            }
        });
        getPaymentDueDate.submitRequest();
    },

    checkForMoocContentProviders : function () {
        var me = this;
        var checkForMoocContentProviders = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getLearningArchitectureMicroServiceAPIUrl("v1/content-providers/mooc"),
            headers: [{
                name: "Access-Token",
                value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")
            }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                    me.setState({
                        isMoocAvailable : JSON.parse(data)?.length > 0 ? true : false
                    })
            }
        });
        checkForMoocContentProviders.submitRequest();
    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay(null, S.getLocaleText("common.loading"), true);
    },

    showEmptyData: function () {
        return;
    },

    showData: function () {
        var learningWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        var isLiveFeatureEnabled = this.props.user.isLiveFeatureEnabled();
        var analyticsDashboardConfig = this.props.user.getAnalyticsDashboardConfig();
        var skillImpactDashboardConfig = this.props.user.getSkillImpactDashboard();
        var skillIntelligenceDashboard = this.props.user.getSkillIntelligenceDashboard();
        var isTeamsEnabled = this.props.user.isLearningTeamsEnabled();
        var moduleFilterItems = [
            {
                name: S.getLocaleText("admin.administrationView.dashboard"),
                iconCls: "corp-icon-analytics-36",
                viewType: V.AdminViewTypes.DASHBOARD,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.peopleConfiguration"),
                itemCls: "group-heading",
                nonSelectable: true
            },
            {
                name: S.getLocaleText("admin.administrationView.users"),
                iconCls: "corp-icon-manage-group-36",
                viewType: V.AdminViewTypes.USERS,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.userDefinedFields"),
                iconCls: "corp-icon-user-defined-fields-36",
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.USERDEFINEDFIELDS,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.lndConfiguration"),
                itemCls: "group-heading " + (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                nonSelectable: true
            },
            {
                name: S.getLocaleText("admin.administrationView.leaderboardsettings"),
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                iconCls: "corp-icon-leaderboard-settings-36",
                viewType: V.AdminViewTypes.LEADERBOARDSETTINGS,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.userDefinedFieldsAndSkills"),
                iconCls: "corp-default-course-map-icon-36",
                itemCls: "course-map " + (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.UDFANDSKILLSMAPPING,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.proficiencyScale"),
                iconCls: "corp-default-course-map-icon-36",
                itemCls: "course-map " + (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.PROFICIENCYSCALECONFIGURATION,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.skillassessmentconfiguration"),
                iconCls: "corp-default-course-map-icon-36",
                itemCls: "skill-config " + ((this.props.user.isRestrictedAdminUser() || !this.props.user.isLxpProClient() || !this.props.user.isSkillAssessmentsConfigEnabled()) ? "hide" : ""),
                viewType: V.AdminViewTypes.SKILLASSESSMENTCONFIGURATION,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.terminology"),
                iconCls: "corp-icon-terminology-36",
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.TERMINOLOGY,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.roles"),
                iconCls: "corp-icon-roles-36",
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.ROLES,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.contestsAndBadges"),
                iconCls: "icon-badges",
                itemCls: (this.props.user.getContestsConfig().enabled !== true || this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.CONTESTSANDBADGES,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.configuration"),
                itemCls: "group-heading " + (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                nonSelectable: true
            },
            {
                name: S.getLocaleText("admin.administrationView.notificationHub"),
                iconCls: "corp-email-settings-36",
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.EMAILSETTINGS,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.userDeviceManagement"),
                iconCls: "corp-user-device-mgmnt-36",
                viewType: V.AdminViewTypes.USERDEVICEMANAGEMENT,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.bannerManagement"),
                iconCls: "icon-create-banner",
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.BANNERMANAGEMENT,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.workflows"),
                iconCls: "icon-workflow",
                isNewIcon: true,
                itemCls: ((this.props.user.getWorkflowConfig().enabled && this.props.user.isSuperAdmin()) ? "workflow" : "hide"),
                viewType: V.AdminViewTypes.WORKLOWS
            },
            {
                name: S.getLocaleText("admin.administrationView.evaluationFeedback"),
                iconCls: "icon-evaluation",
                isNewIcon: true,
                itemCls: ((peopleEvalConfig.isPeopleEvaluationEnabled() && this.props.user.isSuperAdmin()) ? "evaluations-admin" : "hide"),
                viewType: V.AdminViewTypes.EVALUATIONS
            },
            {
                name: S.getLocaleText("admin.administrationView.kPIManagement"),
                iconCls: "corp-programs-icon-36",
                isNewIcon: true,
                itemCls: ((this.props.user.isKPIMetricsEnabled() && this.props.user.isSuperAdmin()) ? "kpi-admin" : "hide"),
                viewType: V.AdminViewTypes.KPIMETRICS
            },
            {
                name: S.getLocaleText("admin.administrationView.learningWallet"),
                itemCls: "group-heading {0}".format((learningWalletConfig.isLearningWalletEnabled() && !this.props.user.isRestrictedAdminUser() ? "" : "hide")),
                nonSelectable: true
            },
            {
                name: S.getLocaleText("admin.administrationView.walletBudget"),
                iconCls: "icon-wallet-36",
                isNewIcon: true,
                itemCls: (learningWalletConfig.isBudgetUrlDefined() && !this.props.user.isRestrictedAdminUser() ? "wallet" : "hide"),
                viewType: V.AdminViewTypes.WALLETBUDGET
            },
            {
                name: S.getLocaleText("admin.administrationView.coursePricing"),
                iconCls: "icon-wallet-36",
                isNewIcon: true,
                itemCls: (learningWalletConfig.isPricingUrlDefined() && !this.props.user.isRestrictedAdminUser() ? "wallet" : "hide"),
                viewType: V.AdminViewTypes.WALLETPRICING
            },
            {
                name: S.getLocaleText("admin.administrationView.walletAnalytics"),
                iconCls: "icon-wallet-36",
                isNewIcon: true,
                itemCls: (learningWalletConfig.isAnalyticsUrlDefined() && !this.props.user.isRestrictedAdminUser() ? "wallet" : "hide"),
                viewType: V.AdminViewTypes.WALLETANALYICS
            },
            /*{
             name: "User Search & Filter Configuration",
             iconCls: "icon-filter-search",
             viewType: V.AdminViewTypes.USERSEARCHFILTERCONFIGURATION
             },*/
            {
                name: S.getLocaleText("admin.administrationView.reports"),
                itemCls: "group-heading",
                nonSelectable: true
            },
            /*{ // COMMENTING AS TRAINING CALENDAR IS CHANGED AND DONE ONLY FOR LEARNER
                name: S.getLocaleText("admin.administrationView.trainingCalendar"),
                iconCls: "icon-schedule",
                viewType: V.AdminViewTypes.TRAININGCALENDAR
            },*/
            /*{
                name: S.getLocaleText("admin.administrationView.liveclassanalytics"),
                iconCls: "icon-feedback",
                viewType: V.AdminViewTypes.LIVECLASSANALYTICS
            },*/
            {
                name: S.getLocaleText("analyticsView.completionRatioAnalytics.tabHeading"),
                iconCls: "completion-ratio-analytics-36",
                viewType: V.AdminViewTypes.COMPLETIONRATIOANALYTICS,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("timeSpentAnalytics.headingTxt"),
                iconCls: "content-engagement-analytics-36",
                viewType: V.AdminViewTypes.TIMESPENTANALYTICS,
                itemCls: "timespent-admin-report",
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.leaderboardpointsreport"),
                iconCls: "corp-icon-leaderboard-settings-36",
                viewType: V.AdminViewTypes.LEADERBOARDPOINTSREPORT,
                isNewIcon: true
            },
            {
                name: S.getLocaleText("admin.administrationView.certificates"),
                iconCls: "icon-certificate",
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.CERTIFICATES
            },
            {
                name: S.getLocaleText("admin.administrationView.reportBuilder"),
                iconCls: "av-report-icon-36",
                isNewIcon: true,
                itemCls: (this.props.user.getReportBuilderConfig().isEnabled && this.props.user.isSuperAdmin() ? "report-admin" : "hide"),
                viewType: V.AdminViewTypes.REPORTBUILDER
            },
            {
                name: S.getLocaleText("admin.administrationView.contentPermissions"),
                iconCls: "av-report-icon-36",
                isNewIcon: true,
                viewType: V.AdminViewTypes.CONTENTPERMISSIONS
            },
            {
                name: S.getLocaleText("admin.administrationView.manageContent"),
                iconCls: "av-report-icon-36",
                isNewIcon: true,
                viewType: V.AdminViewTypes.MANAGECONTENT
            },
            {
                name: S.getLocaleText("admin.administrationView.adoptionPlaybook"),
                iconCls: "group-heading",
                isNewIcon: true,
                viewType: V.AdminViewTypes.ADOPTIONTOOLKIT
            },
            {
                name: S.getLocaleText("admin.administrationView.performancevspotentialchart"),
                iconCls: "av-report-icon-36",
                isNewIcon: true,
                viewType: V.AdminViewTypes.PERFORMANCEVSPOTENTIALCHART
            },
            {
                name: S.getLocaleText("admin.administrationView.marketplace"),
                viewType: V.AdminViewTypes.MARKETPLACE
            },
            {
                name: S.getLocaleText("admin.administrationView.auditlog"),
                itemCls: this.props.user.isSuperAdmin() ? "" : "hide",
                viewType: V.AdminViewTypes.AUDITLOG
            },
            {
                name: 'e-signature',
                isNewIcon: true,
                viewType: V.AdminViewTypes.ESIGNATURE
            },
        ];
        var reportConfig = this.props.user.getAdminReportsConfiguration();
        if (reportConfig && reportConfig.adminReportItems.length > 0) {
            var reportItems = reportConfig.adminReportItems.filter(function (item) {
                return item.enabled;
            });
            var groupedReportConfig = reportItems.groupBy(function (report) {
                return report.sectionName;
            });
            var currLanguage = Skilltron.app.AppHelper.retrieveUserLanguage();
            var reportItemsWithSections = [];
            groupedReportConfig.forEach(function (group) {
                var key = JSON.parse(group.key);
                if (key) {
                    var sectionName = key;
                    if (reportConfig.sections.length) {
                        var currentSection = reportConfig.sections.find(function (section) {
                            return section.name === key;
                        });
                        sectionName = (currentSection.localeSettings && currentSection.localeSettings["name"] && currentSection.localeSettings["name"][currLanguage]) ? currentSection.localeSettings["name"][currLanguage] : currentSection.name;
                    }
                    var reportItem = {};
                    reportItem.name = sectionName;
                    reportItem.itemCls = "group-heading";
                    reportItem.nonSelectable = true;
                    reportItemsWithSections.push(reportItem);
                    reportItemsWithSections = reportItemsWithSections.concat(this.getReportItems(group.values)); //TODO: need to handle multiple sections here
                } else {
                    moduleFilterItems = moduleFilterItems.concat(this.getReportItems(group.values)); //adding empty sections first to the reports
                }

            }, this);
            if (reportItemsWithSections.length > 0) {
                moduleFilterItems = moduleFilterItems.concat(reportItemsWithSections);
            }
        }
        // Make Live Monitor available only for Admin user
        if (this.props.user.canPerformOnlyCorpAdministration && this.props.user.canPerformOnlyCorpAdministration()) {
            // COMMENTING SINCE LIVE DASHBOARD HAS BEEN BROUGHT IN FOR CORP FLOW
            /*moduleFilterItems.push(
                {
                    name: S.getLocaleText("admin.administrationView.liveMonitor"),
                    iconCls: "icon-live-interaction",
                    viewType: V.AdminViewTypes.LIVEMONITOR
                }
            );*/
        }
        if (isLiveFeatureEnabled && this.state.isLiveV1Enabled) {
            var reportIndex = this.getItemIndex(moduleFilterItems, S.getLocaleText("admin.administrationView.reports"));
            moduleFilterItems.splice(reportIndex + 1, 0, { // Pushing next to Reports heading
                name: S.getLocaleText("admin.administrationView.liveClassDashboard"),
                iconCls: "live-class-dashboard-36",
                viewType: V.AdminViewTypes.LIVECLASSDASHBOARD,
                isNewIcon: true
            });
            var leaderBoardPointsIndex = this.getItemIndex(moduleFilterItems, S.getLocaleText("admin.administrationView.leaderboardpointsreport"));
            moduleFilterItems.splice(leaderBoardPointsIndex + 1, 0, { // Pushing next to Learderboard Points Report
                name: S.getLocaleText("admin.administrationView.avreport"),
                iconCls: "av-report-icon-36",
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.AVREPORT,
                isNewIcon: true
            });
        }
        if (this.getAdminUrlForSpoc()) {
            moduleFilterItems.splice(8, 0, {
                name: S.getLocaleText("admin.administrationView.spocConfiguration"),
                iconCls: "icon-weblink",
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.SPOCADMIN
            });
        }
        if (this.getCourseReportsUrlForSpoc()) {
            moduleFilterItems.splice(8, 0, {
                name: S.getLocaleText("admin.administrationView.eventsPurchased"),
                iconCls: "icon-weblink",
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.COURSEREPORTS
            });
        }

        if (this.getOverAllAnalyticsUrl()) {
            moduleFilterItems.splice(moduleFilterItems.length, 0, {
                name: S.getLocaleText("admin.administrationView.overAllCourseAnalytics"),
                iconCls: "icon-analytics",
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.OVERALLCOURSEANALYTICS
            });
        }
        if (analyticsDashboardConfig && analyticsDashboardConfig.enabled) {
            moduleFilterItems.push({
                name: analyticsDashboardConfig.name,
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.ANALYTICSDASHBOARD
            });
        }
        if (skillImpactDashboardConfig && skillImpactDashboardConfig.enabled) {
            moduleFilterItems.push({
                name: skillImpactDashboardConfig.name,
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.SKILLIMPACTDASHBOARD
            });
        }
        if (skillIntelligenceDashboard && skillIntelligenceDashboard.enabled) {
            moduleFilterItems.push({
                name: skillIntelligenceDashboard.name,
                itemCls: (this.props.user.isRestrictedAdminUser() ? "hide" : ""),
                viewType: V.AdminViewTypes.SKILLINTELLIGENCEDASHBOARD
            });
        }
        if (isTeamsEnabled) {
            moduleFilterItems.push({
                name: S.getLocaleText("admin.administrationView.userTeams"),
                viewType: V.AdminViewTypes.TEAMS
            })
        }
        var heading = "";
        var viewType = this.props.viewType;
        var viewMode = this.props.viewMode;
        moduleFilterItems.forEach(
            function (item) {
                if (viewType !== null) {
                    if (viewType === item.viewType) {
                        if (viewType === 'reports') {
                            if (viewMode === item.reportId) {
                                heading = Skilltron.app.TerminologyHelper.curateTerms(item.name);
                                return;
                            }
                        } else {
                            heading = item.name;
                            return;
                        }
                    }
                }
            });
        return (
            <div className="admin-container">
                {this.handleAdminRoutes(heading, moduleFilterItems)}
                {this.renderLearnerScorecard()}
            </div>
        );
    },

    getReportItems: function (values) {
        var currLanguage = Skilltron.app.AppHelper.retrieveUserLanguage();
        var reportItems = [];
        values.forEach(function (config) {
            var localeName = (config.localeSettings && config.localeSettings["name"] && config.localeSettings["name"][currLanguage]) ? config.localeSettings["name"][currLanguage] : config.name;
            var reportItem = Utils.extend({}, config);
            reportItem.name = localeName;
            reportItem.isFontIcon = true;
            reportItem.isNewIcon = true;
            reportItem.viewType = config.reportViewType;
            reportItem.itemCls = (config.hideForSubAdmin && this.props.user.isRestrictedAdminUser()) ? "hide" : "";
            reportItems.push(reportItem);
        }, this);
        return reportItems;
    },

    getItemIndex: function (items, itemNameToFind) {
        return items.findIndex(function (item) {
            return item.name === itemNameToFind
        });
    },

    getAdminWebRouteForContentManagement : function () {
       var isNSFWEnabled = this.props.user.isNSFWContentManagementEnabled();
       var isContentRetirementEnabled = this.props.user.isContentRetirementEnabled()
       var isMoocAvailable = this.state.isMoocAvailable;
       if(isNSFWEnabled && isContentRetirementEnabled && isMoocAvailable){
        return Skilltron.app.AppHelper.getAdminWebUrl(`#/manageContent/${parseInt(this.props.viewMode) === 1 || this.props.viewMode === "nsfwreport" ? 1 : 2}`)
       }
       if(isNSFWEnabled){
        return Skilltron.app.AppHelper.getAdminWebUrl("#/nsfwreport")
       }
       if(isContentRetirementEnabled && isMoocAvailable){
        return Skilltron.app.AppHelper.getAdminWebUrl("#/retiredcontent")
       }
    },

    getExternalReport: function(reportConfiguration) {
        if(reportConfiguration.reportId == "assessmentReport" && this.props.user.isQuizV2Enabled() && this.state.quizReportTabState == V.AdminQuizReportTypes.QUIZ_V2) {
            return this.getExternalPageForQuiz();
        }
        let ctrCls = reportConfiguration.reportId == "assessmentReport" && this.props.user.isQuizV2Enabled() ? "with-tab" : "";
        return <SkilltronUI.view.admin.ReportView
                user={this.props.user}
                ctrCls={ctrCls}
                pageUrl={reportConfiguration.url}
                onMessageReceivedFromMfe={this.previewScorecard}
                reportConfiguration={reportConfiguration}
                navigateToAdminLanding={this.backToAdminLandingPage}
            />;
    },

    onQuizTabUpdate: function(tabIndex,viewState) {
        this.setState({
            quizReportTabState: viewState
        })
    },

    getTabForQuizReport: function(reportId) {
        if(reportId == "assessmentReport" && this.props.user.isQuizV2Enabled()) {
            var tabs = [
                {
                    name: S.getLocaleText("admin.administrationView.objectiveQuiz1"),
                    data: V.AdminQuizReportTypes.QUIZ_V1,
                    ctrCls: "quiz-tab",
                    active: this.state.quizReportTabState === V.AdminQuizReportTypes.QUIZ_V1
                },
                {
                    name: S.getLocaleText("admin.administrationView.objectiveQuiz2"),
                    data: V.AdminQuizReportTypes.QUIZ_V2,
                    ctrCls: "quiz-tab",
                    active: this.state.quizReportTabState === V.AdminQuizReportTypes.QUIZ_V2
                }
            ];
            return <TabbedComponent key={this.state.quizReportTabState}
                                ctrCls={"quiz-tabs-view"}
                                tabs={tabs} 
                                onTabSelection={this.onQuizTabUpdate}/>
        }
        return "";
    },

    getExternalPageForQuiz: function () {
        return <QuizAdminAnalytics 
                    user={this.props.user}
                    userContext={this.props.userContext}/>
    },

    showAdminModuleForSelection: function (reportItems) {
        var toRender;
        switch (this.props.viewType) {
            case V.AdminViewTypes.TERMINOLOGY:
                toRender = <SkilltronUI.view.admin.TerminologyMasterView goBack = {this.backToAdminLandingPage} user={this.props.user} ref="terminologyMasterView" />;
                break;
            // TODO: Remove unused key admin.appSettings.title
            /*case V.AdminViewTypes.APPSETTINGS:
                toRender =
                    <div className="text-center center-message">{S.getLocaleText("admin.appSettings.title")}</div>;
                break;*/
            case V.AdminViewTypes.USERS:
                toRender = <SkilltronUI.view.admin.UserAdministration user={this.props.user} />;
                break;
            case V.AdminViewTypes.USERDEFINEDFIELDS:
                toRender = <SkilltronUI.view.admin.UserDefinedFieldsView user={this.props.user} />;
                break;
            case V.AdminViewTypes.EMAILSETTINGS:
                toRender = <SkilltronUI.view.admin.NotificationsView user={this.props.user}
                    userContext={this.props.userContext} />;
                break;
            case V.AdminViewTypes.USERDEVICEMANAGEMENT:
                toRender = <SkilltronUI.view.admin.UserDeviceManagement user={this.props.user} />;
                break;
            case V.AdminViewTypes.CONTENTPERMISSIONS:
                toRender = <SkilltronUI.view.admin.ExternalPageView
                    pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/contentpermissions")}
                    user={this.props.user}
                    ref={"contentPermissionsAdmin"}
                    onMessageReceive={this.reactToContentPermissionsMsgs} />;
                break;
            case V.AdminViewTypes.MANAGECONTENT:
                toRender = <SkilltronUI.view.admin.ExternalPageView
                    ctrCls={'nsfw-report-frame'}
                    pageUrl={this.getAdminWebRouteForContentManagement()}
                    user={this.props.user}
                    ref={"nsfwReport"}
                    onMessageReceive={this.reactToNsfwReport} />;
                break;
            case V.AdminViewTypes.BANNERMANAGEMENT:
                toRender = <SkilltronUI.view.admin.BannerManagement user={this.props.user} />;
                break;
            case V.AdminViewTypes.USERSEARCHFILTERCONFIGURATION:
                toRender = <SkilltronUI.view.admin.UserSearchFilterConfiguration />;
                break;
            case V.AdminViewTypes.UDFANDSKILLSMAPPING:
                toRender = "";
                if (this.props.user.isNewDefaultSKillMappingEnabled()) {
                    toRender = <SkilltronUI.view.admin.UserDefinedFieldsAndSkillsMappingViewV2 user={this.props.user} />;
                } else {
                    toRender = <SkilltronUI.view.admin.UserDefinedFieldsAndSkillsMappingView user={this.props.user} />;
                }
                break;
            case V.AdminViewTypes.PROFICIENCYSCALECONFIGURATION:
                toRender = <SkilltronUI.view.admin.ProficiencyScaleConfiguration user={this.props.user}/>;
                break;
            case V.AdminViewTypes.SKILLASSESSMENTCONFIGURATION:
                toRender = "";
                if (this.props.user.isLxpProClient() && this.props.user.isSkillAssessmentsConfigEnabled()) {
                    toRender = <SkilltronUI.view.admin.ExternalPageView
                        pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/skillassessmentconfiguration")}
                        user={this.props.user}
                        ref={"skillAssessmentConfigurationAdmin"}
                        onMessageReceive={this.reactToSkillAssessmentConfigMsgs} />;
                }
                break;
            case V.AdminViewTypes.ROLES:
                toRender = <SkilltronUI.view.admin.AppLevelRolesView user={this.props.user} />;
                break;
            case V.AdminViewTypes.SPOCADMIN:
                toRender = <iframe className="spoc-admin-frame" src={this.getAdminUrlForSpoc()} />;
                break;
            case V.AdminViewTypes.COURSEREPORTS:
                toRender = <iframe className="spoc-admin-frame" src={this.getCourseReportsUrlForSpoc()} />;
                break;
            case V.AdminViewTypes.LIVEMONITOR:
                toRender = <SkilltronUI.view.admin.LiveMonitorView user={this.props.user}
                    userContext={this.props.userContext} />;
                break;
            case V.AdminViewTypes.TRAININGCALENDAR:
                toRender = <SkilltronUI.view.admin.TrainingModuleCalendar user={this.props.user}
                    userContext={this.props.userContext}
                    ctrCls="admin-calendar" />;
                break;
            case V.AdminViewTypes.LIVECLASSDASHBOARD:
                toRender = <SkilltronUI.view.admin.LiveClassesDashboardView user={this.props.user}
                    userContext={this.props.userContext} />;
                break;
            case V.AdminViewTypes.APPLICATIONSETTINGS:
                toRender = <SkilltronUI.view.admin.ApplicationSettingsView user={this.props.user} />;
                break;
            case V.AdminViewTypes.LIVECLASSANALYTICS:
                toRender =
                    <SkilltronUI.view.admin.FeedbackTabs user={this.props.user} userContext={this.props.userContext} />;
                break;
            case V.AdminViewTypes.COMPLETIONRATIOANALYTICS:
                toRender = <SkilltronUI.view.admin.CompletionRatioAnalytics user={this.props.user}
                    userContext={this.props.userContext} />;
                break;
            case V.AdminViewTypes.LEADERBOARDPOINTSREPORT:
                toRender = <SkilltronUI.view.admin.LeaderboardPointsReport user={this.props.user}
                    userContext={this.props.userContext} />;
                break;
            case V.AdminViewTypes.TIMESPENTANALYTICS:
                toRender = <SkilltronUI.view.admin.ReportView user={this.props.user}
                    pageUrl={Skilltron.app.AppHelper.getAnalyticsWebUrl("#/timespentanalytics")}
                    navigateToAdminLanding={this.backToAdminLandingPage}
                />;
                break;
            case V.AdminViewTypes.AVREPORT:
                toRender =
                    <SkilltronUI.view.admin.AvReport user={this.props.user} userContext={this.props.userContext} />;
                break;
            case V.AdminViewTypes.LEADERBOARDSETTINGS:
                toRender =
                    <SkilltronUI.view.admin.LeaderBoardSettings user={this.props.user} />;
                break;
            case V.AdminViewTypes.CERTIFICATES:
                toRender = "";
                if (!this.props.user.isK12Segment()) {
                    if (this.props.user.isEducationCertificateEnabled()) {
                        toRender = <SkilltronUI.view.admin.EducationCertificatesView user={this.props.user}
                            userContext={this.props.userContext} />;
                    } else if (this.props.user.isCertificateBuilderEnabled()) {
                        toRender = <CertificatesBuilderView user={this.props.user}
                            userContext={this.props.userContext} />;
                    } else {
                        toRender = <SkilltronUI.view.admin.CertificatesView user={this.props.user}
                            userContext={this.props.userContext} />;
                    }
                } else if (this.props.user.isEducationCertificateEnabled()) {
                    toRender = <SkilltronUI.view.admin.EducationCertificatesView user={this.props.user}
                        userContext={this.props.userContext} />;
                }
                break;
            case V.AdminViewTypes.OVERALLCOURSEANALYTICS:
                toRender = <iframe className="overallanalytics-admin-frame"
                    src={this.getOverAllAnalyticsUrl()} />;
                break;
            case V.AdminViewTypes.WALLETBUDGET:
                var learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());
                toRender = <SkilltronUI.view.admin.ExternalPageView
                    pageUrl={"{0}{1}".format(learnerWalletConfig.baseUrl, learnerWalletConfig.budgetUrl)} />;
                break;
            case V.AdminViewTypes.KPIMETRICS:
                var toRender = "";
                var kpiConfig = this.props.user.getKPIConfig();

                if (this.props.user.isKPIMetricsEnabled() && kpiConfig && this.props.user.getMetricsApiVersion() === "v1") {
                    toRender = <SkilltronUI.view.admin.ExternalPageView pageUrl={kpiConfig.kpiWebUrl}
                        user={this.props.user} ref={"kpiAdmin"}
                        onMessageReceive={this.reactToKPIMsgs} />

                } else if (this.props.user.isKPIMetricsEnabled() && this.props.user.getMetricsApiVersion() === "v2") {
                    toRender = <div ref={"microAppContainer"} className={"full-screen micro-app-view admin-view"}>
                        {
                            !this.state.isExternalComponentLoaded
                                ? (
                                    <div className={"loading-container"}>
                                        <div className={"spinner"} />
                                        <span>{S.getLocaleText("common.loading")}</span>
                                    </div>
                                )
                                : (null)
                        }
                    </div>;
                }
                break;
            case V.AdminViewTypes.REPORTBUILDER:
                var toRender = "";
                var reportBuilderConfig = this.props.user.getReportBuilderConfig()
                if (reportBuilderConfig.isEnabled) {
                    toRender = <SkilltronUI.view.admin.ExternalPageView pageUrl={reportBuilderConfig.webUrl}
                        user={this.props.user} ref={"reportAdmin"}
                        onMessageReceive={this.reactToReportMsgs} />;
                }
                break;
            case V.AdminViewTypes.WALLETPRICING:
                learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());
                toRender = <SkilltronUI.view.admin.ExternalPageView
                    pageUrl={"{0}{1}".format(learnerWalletConfig.baseUrl, learnerWalletConfig.pricingUrl)} />;
                break;
            case V.AdminViewTypes.WALLETANALYICS:
                learnerWalletConfig = new Skilltron.model.LearningWalletConfiguration(this.props.user.getLearningWalletConfig());
                toRender = <SkilltronUI.view.admin.ExternalPageView
                    pageUrl={"{0}{1}".format(learnerWalletConfig.baseUrl, learnerWalletConfig.analyticsUrl)} />;
                break;
            case V.AdminViewTypes.ESIGNATURE:
                toRender = (
                    <ESignMfeWeb 
                    user={this.props.user}
                    userContext={this.props.userContext} 
                    onClose={this.backToAdminLandingPage}
                    />
                )
                break;
            case V.AdminViewTypes.WORKLOWS:
                toRender = "";
                var workflowConfig = this.props.user.getWorkflowConfig();
                if (workflowConfig.enabled) {
                    // toRender = <SkilltronUI.view.admin.ExternalPageView user={this.props.user}
                    //     pageUrl={workflowConfig.workflowEditor} />;
                    toRender = (
                        <FederatedMfeStrangler
                            mfeImportName={Skilltron.model.FederatedMicroFrontendName.WORKFLOW_UI}
                            user={this.props.user}
                            userContext={this.props.userContext}>
                            {(WorkflowUI, commonProps) =>
                                <WorkflowUI
                                    baseName={"admin/workflows"}
                                    {...commonProps}
                                />
                            }
                        </FederatedMfeStrangler>
                    );
                }
                break;
            case V.AdminViewTypes.EVALUATIONS:
                toRender = "";
                var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
                if (peopleEvalConfig.isPeopleEvaluationEnabled()) {
                    toRender = <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"evaluationsAdmin"}
                        onMessageReceive={this.reactToEvaluationsMsgs}
                        pageUrl={peopleEvalConfig.evaluationsWebUrl} />;
                }
                break;
            case V.AdminViewTypes.OJT:
                toRender = "";
                var ojtConfig = this.props.user.getOjtConfig()
                if (ojtConfig.isEnabled) {
                    toRender = <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"ojtReport"}
                        onMessageReceive={this.onMessageReceiveOjt}
                        pageUrl={ojtConfig.ojtWebUrl} />;
                }
                break;
            case V.AdminViewTypes.AUDITLOG:
                toRender = <FederatedMfeStrangler
                                mfeImportName={Skilltron.model.FederatedMicroFrontendName.AUDIT_LOG_WEB}
                                user={this.props.user}
                                userContext={this.props.userContext}
                            >
                                {(AuditLogWeb, commonProps) =>
                                    <AuditLogWeb
                                        baseName={"admin/auditlogReport"}
                                        {...commonProps}
                                    />
                                }
                            </FederatedMfeStrangler>
                break;
            case V.AdminViewTypes.EXTERNALREPORTS:
                var reportConfiguration = reportItems.find(function (report) {
                    return report.reportId === this.props.viewMode;
                }, this);
                toRender = <div className="analytics-report">
                            {this.getTabForQuizReport(reportConfiguration.reportId)}
                            {this.getExternalReport(reportConfiguration)}
                        </div>
                break;
            case V.AdminViewTypes.CONTESTSANDBADGES:
                var contestsConfiguration = this.props.user.getContestsConfig();
                toRender = <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"contestAdmin"}
                    pageUrl={"{0}#/contest-listing".format(contestsConfiguration.contestsWebUrl)}
                    onMessageReceive={this.reactToContestsMsg} />
                break;
            case V.AdminViewTypes.DASHBOARD:
                toRender = <SkilltronUI.view.admin.DashboardView user={this.props.user}
                    viewMode={parseInt(this.props.viewMode)} />;
                break;
            case V.AdminViewTypes.ANALYTICSDASHBOARD:
                var analyticsDashboardConfig = this.props.user.getAnalyticsDashboardConfig();
                if (analyticsDashboardConfig.enabled) {
                    toRender = <SkilltronUI.view.admin.ReportView user={this.props.user}
                        pageUrl={"{0}".format(analyticsDashboardConfig.url)}
                        reportConfiguration={analyticsDashboardConfig} />;
                }
                break;
            case V.AdminViewTypes.ADOPTIONTOOLKIT:
                if (this.props.user.isAdoptionToolkitEnabled()) {
                    toRender = <SkilltronUI.view.admin.ExternalPageView
                        user={this.props.user}
                        ref={"adoptionToolkit"}
                        onMessageReceive={this.reactToAdoptionToolkitMsgs}
                        pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/adoptionToolkit", true)} />;
                } else {
                    toRender = (
                        <div className="adoption-toolkit-not-enabled-view">
                            <AppIcon iconCls="icon-adoption-toolkit" ctrCls="adoption-icon" isNewIcon={true} />
                            <span
                                className="not-enabled-text">{S.getLocaleText("admin.administrationView.adoptionToolkitNotEnabledText")}</span>
                        </div>
                    );
                }
                break;
            case V.AdminViewTypes.SKILLIMPACTDASHBOARD:
                var skillImpactDashboardConfig = this.props.user.getSkillImpactDashboard();
                if (skillImpactDashboardConfig.enabled) {
                    toRender = <SkilltronUI.view.admin.ReportView user={this.props.user}
                        pageUrl={"{0}".format(skillImpactDashboardConfig.url)}
                        reportConfiguration={skillImpactDashboardConfig} />;
                }
                break;
            case V.AdminViewTypes.SKILLINTELLIGENCEDASHBOARD:
                var skillIntelligenceDashboardConfig = this.props.user.getSkillIntelligenceDashboard();
                if (skillIntelligenceDashboardConfig.enabled) {
                    toRender = <SkilltronUI.view.admin.ReportView user={this.props.user}
                        pageUrl={"{0}".format(skillIntelligenceDashboardConfig.url)}
                        reportConfiguration={skillIntelligenceDashboardConfig} />;
                }
                break;
            case V.AdminViewTypes.PERFORMANCEVSPOTENTIALCHART:
                toRender = <SkilltronUI.view.admin.PerformanceVsPotential
                    ctrCls="v-span-viewport-below-top-bar gr-full-width learner-onboarding-view"
                    user={this.props.user} />;
                break;
            case V.AdminViewTypes.TEAMS:
                toRender = "";
                if (this.props.user.isLearningTeamsEnabled()) {
                    toRender = <SkilltronUI.view.LearningTeamListingView
                        user={this.props.user}
                        ctrCls="admin-teams-view teams-view team-listing body-below-full-screen-header"
                        userContext={this.props.userContext}
                        hideBackButton={true}
                        isApplicableForContentAssignment={true} />
                }
                break;
            case V.AdminViewTypes.MARKETPLACE:
                toRender = <SkilltronUI.view.admin.ExternalPageView
                                user={this.props.user}
                                ref={"marketplaceMfe"}
                                onMessageReceive={this.reactToMarketplaceMfeMsgs}
                                pageUrl={Skilltron.app.AppHelper.getMarketplaceMicroServiceApiUrl()}
                            />;
                break;
            case V.AdminViewTypes.APPROVALWORKFLOWS:
                var approvalWorkflowConfig = this.props.user.getApprovalWorkflowConfig();
                if(approvalWorkflowConfig?.isEnabled){
                    toRender= <ApprovalWorkflowExternalPageView
                                    user={this.props.user}
                                    userContext={this.props.userContext}
                                    initialPostMessageType={ApprovalWorkflowPostMessageType.APPROVAL_WORKFLOW_WEB_DATA_REQUEST}
                                    onCloseIframe={this.backToAdminLandingPage}
                                    page={"admin"}
                                    postMessage={{
                                        isLearningTeamsEnabled: this.props.user.isLearningTeamsEnabled()
                                    }}
                                />
                }
                break
            default:
                toRender = <SkilltronUI.view.admin.ExternalPageView
                                pageUrl={Skilltron.app.AppHelper.getAdminWebUrl("#/adminLandingPage", false)}
                                ctrCls={"admin-landing-page"}
                                ref={"adminLandingPage"}
                                onMessageReceive={this.reactToLandingPageMsg}
                            />;
                break;
        }
        return toRender;
    },

    closeJourneyScorecard: function () {
        this.setState({
            canViewScoreCard: false
        })
    },

    previewScorecard: function (msg) {
        this.setState({
            userIdToPreview: msg?.userIdToPreview,
            canViewScoreCard: true,
            journeyData: msg?.journeyData
        })
    },

    renderLearnerScorecard: function () {
        return this.state.canViewScoreCard
            ? <SkilltronUI.view.CorpJourneyScoreCard
                journeyData={this.state.journeyData}
                canViewScoreCard={true}
                user={{ userId: this.state.userIdToPreview }}
                scorecardId={this.state.journeyData.scorecardId}
                isLearnerView={true}
                onCloseScoreCard={this.closeJourneyScorecard}
            />
            : ""
    },

    updateApplicationSettings(data = {}) {
        var me = this;
        var applicationSettings = [];

        applicationSettings = this.props.user.applicationSettings.map(function (settingData) {
            if (settingData.settingId === Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION) {
                var tempSettingValue = JSON.parse(settingData.settingValue);
                tempSettingValue.kpiConfiguration = tempSettingValue?.kpiConfiguration || {};
                tempSettingValue.kpiConfiguration.noOfTimesLearnerSkipCoaching = data?.noOfTimesLearnerSkipCoaching;
                tempSettingValue.kpiConfiguration.summaryPeriodCount = data?.summaryPeriodCount;
                settingData.settingValue = JSON.stringify(tempSettingValue);
                return settingData;
            }
            return settingData;
        });

        me.props.user.setUserApplicationSettings(applicationSettings);
    },

    renderKpiMetrics: async function () {
        var me = this;
        Skilltron.app.AppImportHelper
            .importApp("coaching-web-app")
            .then(function (lib) {
                var kpiConfig = me.props.user.getKPIConfig();
                var systemConfiguration = me.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
                var propsToSend = Skilltron.app.MicroAppHelper.getRequestConfig(me.props);
                propsToSend.pageToLoad = SkilltronUI.view.corporate.MyReporteesWidget.PAGES.KPI_ADMIN;
                propsToSend.kpiConfiguration = {
                    ...kpiConfig,
                    kpiScoreLbl: S.getLocaleText("coachingPeopleView.kpiScoreLbl")
                }
                propsToSend.updateApplicationSettings = me.updateApplicationSettings;
                propsToSend.systemConfiguration = systemConfiguration;
                propsToSend.triggerFeatureFeedbackEvent =  Skilltron.app.AppHelper.triggerFeatureFeedbackEvent;
                propsToSend.searchServiceUrl = Skilltron.app.AppHelper.getSearchServiceUrl("");
                propsToSend.trainerSearchPreference = me.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
                propsToSend.searchWebUrl = LogoLoader.getSearchWebUrl();
                propsToSend.isArtifactSearchV2Enabled = me.props?.user?.isArtifactSearchV2Enabled();
                propsToSend.isArtifactSearchEnabled = me.props?.user?.isArtifactSearchEnabled();
                propsToSend.modularMonolithApiUrl = Skilltron.app.AppHelper.getModularMonolithApiUrl("");
                //micro app default method is CreateApp which accepts
                //node and props as parameters
                me.setState({
                    isExternalComponentLoaded: true
                }, () => {
                    const unloadMicroApp = lib.default(me.refs.microAppContainer, propsToSend);
                    me.setState({
                        unloadMicroApp: unloadMicroApp
                    })
                })
            })
            .catch(function (err) {
                console.error(err);
                throw 'Error while rendering micro app';
            });
    },

    routeToViewType: function (typeInfo) {
        if (typeInfo.viewType === V.AdminViewTypes.EXTERNALREPORTS) {
            Skilltron.app.AppHelper.navigateToUrl("/admin/{0}/{1}".format(typeInfo.viewType, typeInfo.reportId));
        } else {
            if (typeInfo.viewType) {
                Skilltron.app.AppHelper.navigateToUrl("/admin/{0}".format(typeInfo.viewType));
            } else {
                Skilltron.app.AppHelper.navigateToUrl("/admin");
            }
        }

    },

    getAdminUrlForSpoc: function () {
        var spocAdminUrl = "";
        var spocConfigString = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.SPOC_CONFIG);
        if (spocConfigString && spocConfigString.length > 0) {
            var spocConfig = JSON.parse(spocConfigString);
            if (spocConfig && spocConfig.spocAdminUrl) {
                spocAdminUrl = spocConfig.spocAdminUrl;
            }
        }
        return spocAdminUrl;
    },

    getCourseReportsUrlForSpoc: function () {
        var orderReportUrl = "";
        var spocConfigString = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.SPOC_CONFIG);
        if (spocConfigString && spocConfigString.length > 0) {
            var spocConfig = JSON.parse(spocConfigString);
            if (spocConfig && spocConfig.orderReportUrl) {
                orderReportUrl = spocConfig.orderReportUrl;
            }
        }
        return orderReportUrl;
    },

    getOverAllAnalyticsUrl: function () {
        return this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.OVERALL_COURSE_ANALYTICS);
    },

    reactToContestsMsg: function (data) {
        data = data || {};
        const themeColor = LogoLoader.getLogoConfig()?.themeColor;
        switch (data.type) {
            case "Contest-Listing-Request":
                this.refs.contestAdmin.sendMessage({
                    type: "Contest-admin-access-token",
                    contestAdminData: {
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        contestApi: Skilltron.app.AppHelper.getContestMicroServiceAPIUrl(""),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        themeColor,
                        user: {
                            userId: this.props.user.userId,
                            userName: this.props.user.userName,
                            dbPointer: this.props.user.dbPointer
                        }
                    }
                });
                break;
        }
    },

    reactToEvaluationsMsgs: function (data) {
        data = data || {};
        const { user, viewMode } = this.props;
        const peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(user.getPeopleEvaluationConfig());
        const allowedContentLanguages = Skilltron.app.AppHelper.getAllowedContentLanguages(user.getAllowedContentLanguages());
        const themeColor = LogoLoader.getLogoConfig().themeColor;
        switch (data.type) {
            case PeopleEvaluationPostMessageTypes.EVALUATION_DATA_REQUEST:
                this.refs.evaluationsAdmin.sendMessage({
                    type: "evaluation-admin-access-token",
                    evaluationAdminData: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: { userId: user.userId, dbPointer: user.dbPointer },
                        availableLanguages: JSON.stringify(allowedContentLanguages),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        evaluationMicroServiceAPIUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                        analyticsMicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""),
                        fileUploadServiceUrl: Skilltron.app.AppHelper.getFileUploadApiUrl(""),
                        videoUploadServiceUrl: Skilltron.app.AppHelper.getVideoUploadServiceApiUrl(""),
                        isSurveyEnabled: peopleEvalConfig.isStandaloneSurveysEnabled(),
                        is360FeedbackEnabled: peopleEvalConfig.isSkillBasedAssessmentEnabled(),
                        isFrontlineUsecase: peopleEvalConfig.isFrontlineUsecaseEnabled(),
                        themeColor: themeColor,
                        allowSkillBasedFeebackCreation: peopleEvalConfig.canAllowSkillBasedFeebackCreation(),
                        isLxpClient: user.isLxpClient(),
                        isLxpEssentialClient: user.getLxpConfigurations()?.isEnabled || false,
                        lxpSkillServiceApiUrl: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(),
                        evaluationType: viewMode == "surveys"
                                            ? Skilltron.model.EvaluationFeedback.EvaluationTypes.STANDALONE_SURVEYS
                                            : Skilltron.model.EvaluationFeedback.EvaluationTypes.FEEDBACK_360,
                        isNon5PLInstance : this.props.user.isNon5PLInstance()
                    }
                });
                break;
            case PeopleEvaluationPostMessageTypes.CLOSE_IFRAME:
                this.backToAdminLandingPage();
                break;
            case PeopleEvaluationPostMessageTypes.SESSION_EXPIRED:
                this.backToAdminLandingPage();
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: S.getLocaleText("connectivityHelper.sessionTimeOut"),
                    okButtonClickHandler: function () {
                        Skilltron.app.AppHelper.checkAndForceLogoutUser();
                    }
                });
                break;
            case PeopleEvaluationPostMessageTypes.TRIGGER_FEATURE_FEEDBACK:
                const { url,event } = data?.message;
                Skilltron.app.AppHelper.triggerFeatureFeedbackEvent(url,{Event_Name:event});
                break;
        }
    },

    onMessageReceiveOjt: function (data) {
        var themeColor = LogoLoader.getLogoConfig().themeColor;
        switch (data?.type) {
            case "OJT_WEB_LOADED":
                this.refs.ojtReport.sendMessage({
                    type: "OJT_ANALYTICS",
                    message: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: { userId: this.props.user.userId, dbPointer: this.props.user.dbPointer },
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        modularMonolithApiUrl: Skilltron.app.AppHelper.getModularMonolithApiUrlFromMSVC(""),
                        evaluationMicroServiceApiUrl: Skilltron.app.AppHelper.getEvaluationMicroServiceAPIUrl(""),
                        ojtMicroServiceApiUrl: Skilltron.app.AppHelper.getOjtMicroServiceApiUrl(""),
                        themeColor: themeColor
                    }
                });
                break;
            case "CLOSE_IFRAME":
                this.backToAdminLandingPage();
                break;
        }
    },

    reactToAdoptionToolkitMsgs: function (data) {
        data = data || {};
        var themeColor = LogoLoader.getLogoConfig().themeColor;
        switch (data.type) {
            case "admin-data-request":
                this.refs.adoptionToolkit.sendMessage({
                    type: "adoption-data-response",
                    msg: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: { userId: this.props.user.userId, dbPointer: this.props.user.dbPointer },
                        availableLanguages: this.props.user.getAllowedContentLanguages(),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        adoptionMicroServiceAPIUrl: Skilltron.app.AppHelper.getAdoptionMicroServiceAPIUrl(""),
                        themeColor: themeColor,
                        type: "adoption-data-response",
                    }
                });
                break;
        }
    },

    reactToKPIMsgs: function (data) {
        data = data || {};
        switch (data.type) {
            case "kpi-data-request":
                this.refs.kpiAdmin.sendMessage({
                    type: "kpi-admin-access-token",
                    kpiAdminData: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        userId: this.props.user.userId
                    }
                });
                break;
        }
    },

    reactToContentPermissionsMsgs: function (data) {
        data = data || {};
        switch (data.type) {
            case "admin-data-request":
                this.refs.contentPermissionsAdmin.sendMessage({
                    type: "content-permissions-admin-access-token",
                    msg: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: { userId: this.props.user.userId, dbPointer: this.props.user.dbPointer },
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        learningArchitectureServiceUrl: Skilltron.app.AppHelper.getLearningArchitectureMicroServiceAPIUrl(""),
                        userId: this.props.user.userId,
                        type: "content-permissions-admin-access-token"
                    }
                });
                break;
        }
    },

    reactToNsfwReport: function (data) {
        data = data || {};
        switch (data.type) {
            case "admin-data-request":
                this.refs.nsfwReport.sendMessage({
                    type: "nsfw-report-admin-access-token",
                    msg: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: { userId: this.props.user.userId, dbPointer: this.props.user.dbPointer },
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        modularAPIUrl: Skilltron.app.AppHelper.getModularMonolithApiUrl(""),
                        learningArchitectureServiceUrl: Skilltron.app.AppHelper.getLearningArchitectureMicroServiceAPIUrl(""),
                        userId: this.props.user.userId,
                        webUrl: window.location.href.replace(window.location.hash,''),
                        type: "nsfw-report-admin-access-token"
                    }
                });
                break;
            case "manage-content-tab-change":
                Skilltron.app.AppHelper.replaceUrl(`/admin/manageContent/${data.activeTabId || "nsfwreport"}`, true);
                break;
        }
    },

    reactToSkillAssessmentConfigMsgs: function (data) {
        data = data || {};
        switch (data.type) {
            case "admin-data-request":
                this.refs.skillAssessmentConfigurationAdmin.sendMessage({
                    type: "skill-assessment-config-request",
                    msg: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: { userId: this.props.user.userId, dbPointer: this.props.user.dbPointer },
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        lxpSkillServiceAPIUrl: Skilltron.app.AppHelper.getLxpSkillServiceAPIUrl(),
                        userId: this.props.user.userId,
                        skillCategoryIds: this.props.user.getConfiguredProgramCategoriesForLXP(),
                        type: "skill-assessment-config-request",
                        isHackerearthAssessmentEnabled: this.props.user.isHackerearthAssessmentEnabled(),
                        isMettlAssessmentEnabled: this.props.user.isMettlAssessmentEnabled(),
                        isIMochaAssessmentEnabled: this.props.user.isIMochaAssessmentEnabled(),
                        peopleEvaluationConfiguration: JSON.stringify(this.props.user.getPeopleEvaluationConfig()),
                        analyticsMicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl("")

                    }
                });
                break;
        }
    },

    reactToReportMsgs: function (data) {
        data = data || {};
        var me = this;
        switch (data.type) {
            case "report-data-request":
                Skilltron.app.StaticDataHelper.getReportBuilderAccessToken().then(function (token) {
                    if (typeof token === 'string') {
                        me.refs.reportAdmin.sendMessage({
                            type: "report-admin-access-token",
                            reportAdminData: {
                                tempToken: token,
                                accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                                skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                                user: me.props.user
                            }
                        });
                    }
                })
                break;
        }
    },

    reactToLandingPageMsg: function (data) {
        data = data || {};
        if (data.routeMessage) {
            this.routeToViewType({ viewType: data.routeMessage });
        } else if (data.type === "admin-data-request") {
            var themeColor = LogoLoader.getLogoConfig().themeColor;
            this.refs.adminLandingPage.sendMessage({
                msg: {
                    type: "admin-landing-config",
                    adminLandingData: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        userInfo: this.props.user,
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        themeColor: themeColor,
                        isLiveV1Enabled: this.state.isLiveV1Enabled,
                        isContentPermissionsEnabled: this.props.user.isContentPermissionsEnabled(),
                        includeAdoptionToolkitInAdminPanel: this.props.user.includeAdoptionToolkitInAdminPanel(),
                        isLxpProClient: this.props.user.isLxpProClient(),
                        isSkillAssessmentsConfigEnabled: this.props.user.isSkillAssessmentsConfigEnabled(),
                        performanceVsPotentialConfig: JSON.stringify(this.props.user.getPerformanceVsPotentialConfig()),
                        analyticsMicroServiceAPIUrl: Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(""),
                        teamsConfiguration: JSON.stringify(this.props.user.getTeamsConfig()),
                        isNSFWEnabled : this.props.user.isNSFWContentManagementEnabled(),
                        isContentRetirementEnabled : this.props.user.isContentRetirementEnabled(),
                        isMoocAvailable : this.state.isMoocAvailable,
                        isLxpEssentialsClient: this.props.user.isLxpEssentialsClient(),
                        userAdministrationConfiguration:Skilltron.app.AppHelper.getUserAdminConfiguration(this.props.user.applicationSettings)
                    }
                }
            });
        }
    },

    reactToMarketplaceMfeMsgs(data = {}){
        switch (data?.type) {
            case "MARKETPLACE_WEB_LOADED":
                this.refs.marketplaceMfe.sendMessage({
                    type: "MARKETPLACE_WEB_ADMIN_DATA",
                    message: {
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        user: {
                            userId: this.props.user.userId,
                            userName: this.props.user.userName,
                            email: this.props.user.email,
                            firstName: this.props.user.firstName,
                            lastName: this.props.user.lastName,
                            dbPointer: this.props.user.dbPointer
                        },
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        themeColor: LogoLoader.getLogoConfig().themeColor
                    }
                });
                break;
            case "CLOSE_IFRAME":
                this.backToAdminLandingPage();
                break;
        }
    },

    backToAdminLandingPage: function (forceNavigation = false) {
        const terminologyView = this.refs.terminologyMasterView;
        const skipBacknavigation = terminologyView && typeof terminologyView.canNavigateAway === "function" && !terminologyView.canNavigateAway()
        if (!forceNavigation && skipBacknavigation) return;

        this.setIsUserTeamCoachMarkClosed(this.props?.viewType);
        if (typeof this.state.unloadMicroApp === "function") this.state.unloadMicroApp();
        this.setState({
            isExternalComponentLoaded: false,
            unloadMicroApp: null
        })
        this.refs.navBackButton.goBack(null, null, true); // Setting this to true to enable History based back navigation always.
    },

    fullScreenView: function () {
        return this.ViewsTobeShownInFullScreen.includes(this.props.viewType);
    },

    getDetailedViewClassName: function () {
        return this.fullScreenView() ? "detailed-view-full-height" : "";
    },

    renderReportHubButton() {
        const reportHubReportNeededInTopbarViewTypes = [
            V.AdminViewTypes.COMPLETIONRATIOANALYTICS,
            V.AdminViewTypes.TIMESPENTANALYTICS,
            V.AdminViewTypes.AUDITLOG,
            V.AdminViewTypes.APPROVALWORKFLOWS,
        ];

        let reportHubReportNeededInTopbarViewModes = [
            "loginreport",
            "journeyreport",
            "learningArchitectureReport",
            "downloadablereport",
            "personalizedJourneyReport",
            "billingreport",
        ];

        if(this.props.user.isQuizV2Enabled())
        {
            reportHubReportNeededInTopbarViewModes.push("assessmentReport");
        }

        if(!reportHubReportNeededInTopbarViewTypes.includes(this.props.viewType) && !reportHubReportNeededInTopbarViewModes.includes(this.props.viewMode)) {
            return null;
        }

        return (
            <AppButton
                buttonCls="report-hub-cta-button"
                buttonLabel={S.getLocaleText("topBar.tooltipMessagess.reportHub")}
                buttonIconCls="reporthub-icon"
                isNewIcon={true}
                clickHandler={() => Skilltron.app.AppHelper.navigateToUrl('/reportHub')} />
        );
    },

    renderHeader: function (heading) {
        const containerHiddenClass = this.fullScreenView() ? "full-screen-header-hide" : ""
        const teamsConfig = this.props?.user?.getTeamsConfig();
        const isBeta = (teamsConfig?.isBeta && this.props?.viewType === V.AdminViewTypes.TEAMS) || false;
        return (
            <div className={`full-screen-header bread-crumb ${containerHiddenClass}`}>
                <SkilltronUI.util.BackNavigationControl
                    ref="navBackButton"
                    ctrCls={"close-icon init-poisitioned-backbtn"}
                    onBack={this.backToAdminLandingPage} />
                <div className="title">{heading}</div>
                {isBeta && <BetaTag tagCls="team-beta-tag" />}
                {this.renderReportHubButton()}
            </div>
        )
    },

    handleAdminRoutes: function (heading, moduleFilterItems) {
        if (this.props.viewType !== null) {
            return (
                <div
                    className={"row v-span-viewport-below-top-bar admin-view-container collapsible-sidebar-container side-menu-collapsed moveFromBottomFade {0}".format(this.props.viewType === V.AdminViewTypes.DASHBOARD ? "dashboard-view" : "")}>
                    {this.renderHeader(heading)}
                    {this.props.viewType === V.AdminViewTypes.TEAMS
                        ? this.showAdminModuleForSelection(moduleFilterItems)
                        :
                        (
                            <div className={`col-xs-12 detailed-view no-padding ${this.getDetailedViewClassName()}`}>
                                {this.showAdminModuleForSelection(moduleFilterItems)}
                            </div>
                        )
                    }
                </div>
            );
        } else {
            return (
                <div className="newadminview">
                    {this.showAdminModuleForSelection(moduleFilterItems)}
                </div>
            );
        }
    },

    setIsUserTeamCoachMarkClosed(viewType) {
        if (viewType === V.AdminViewTypes.TEAMS) {
            sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.IS_USER_TEAM_COACHMARK_CLOSED, 0);
        }
    }
});
