Utils.namespace("Skilltron.model");

Skilltron.model.AppViewTypes = {
    ProgramsViewTypes: {
        DEFAULT: 1,
        PROGRAM_ADDITION: 2,
        PROGRAM_EDIT_VIEW: 3
    },

    WelcomeViewTypes: {
        DEFAULT: 1,
        SKILL_ADDITION: 2,
        BUZZPOST_CREATION: 3,
        BUZZPOST_EDIT_VIEW: 4,
        SKILL_EDIT: 5
    },

    MobileWelcomeViewTypes: {
        DEFAULT: 1,
        SKILLS: 2,
        BUZZ: 3,
        UPCOMINGLIVECLASSES: 4
    },

    SkillDetailedViewTypes: {
        MODULES: 1,
        BUZZ: 2,
        ANALYTICS: 3,
        USERLISTING: 4
    },

    AdminViewTypes: {
        DASHBOARD: "dashboard",
        TERMINOLOGY: "terminology",
        LEADERBOARDSETTINGS: "leaderboardsettings",
        USERS: "users",
        USERDEFINEDFIELDS: "userfields",
        UDFANDSKILLSMAPPING: "userdefinedfieldsandskills",
        PROFICIENCYSCALECONFIGURATION:'ProficiencyScaleConfiguration',
        SKILLASSESSMENTCONFIGURATION: 'skillassessmentconfiguration',
        ROLES: "roles",
        SPOCADMIN: "spocadmin",
        COURSEREPORTS: "coursereports",
        LIVEMONITOR: "livemonitor",
        EMAILSETTINGS: "emailsettings",
        NOTIFICATIONHUB:"notificationHub",
        TRAININGCALENDAR: "trainingcalendar",
        USERDEVICEMANAGEMENT: "userdevicemanagement",
        CONTENTPERMISSIONS: "contentpermissions",
        MANAGECONTENT: "manageContent",
        BANNERMANAGEMENT: "bannerManagement",
        USERSEARCHFILTERCONFIGURATION: "usersearchfilterconfiguration",
        LIVECLASSDASHBOARD: "liveclassdashboard",
        APPLICATIONSETTINGS: "applicationsettings",
        COMPLETIONRATIOANALYTICS: "completionratioanalytics",
        LEADERBOARDPOINTSREPORT: "leaderboardpointsreport",
        TIMESPENTANALYTICS: "timespentanalytics",
        LIVECLASSANALYTICS: "liveclassanalytics",
        AVREPORT: "avreport",
        CERTIFICATES: "certificates",
        EDUCATIONCERTIFICATES: "certificates",
        OVERALLCOURSEANALYTICS: "overallcourseanalytics",
        WALLETBUDGET: "learningwallet",
        WALLETPRICING: "walletPricing",
        WALLETANALYICS: "walletAnalytics",
        WORKLOWS:"workflows",
        EVALUATIONS: "evaluations",
        KPIMETRICS:"kpimetrics",
        REPORTBUILDER:"reportbuilder",
        EXTERNALREPORTS:"reports",
        CONTESTSANDBADGES: "contestsandbadges",
        ANALYTICSDASHBOARD:"analyticsdashboard",
        ADOPTIONTOOLKIT: "adoptiontoolkit",
        SKILLIMPACTDASHBOARD: "skillimpactdashboard",
        SKILLINTELLIGENCEDASHBOARD: "skillintelligencedashboard",
        OJT: "ojt",
        PERFORMANCEVSPOTENTIALCHART: "performancevspotential",
        TEAMS: "teams",
        MARKETPLACE: "marketplace",
        APPROVALWORKFLOWS: "approvalworkflows",
        AUDITLOG: "auditlogReport",
        ESIGNATURE: "eSignature"
    },

    AdminQuizReportTypes: {
        QUIZ_V1: 1,
        QUIZ_V2: 2
    },

    AdminDashboardViewTypes: {
        DEFAULT: 1,
        USAGE_SUMMARY: 2,
        USAGE_SUMMARY_DETAILED: 3,
        ACTIVE_USER_SUMMARY_BY_ROLE: 4
    },
    AdminSkillConfiguration: {
        DELETION_NOT_ALLOWED:"DELETION_NOT_ALLOWED",
        MAPPED_WITH_KPI : "MAPPED_WITH_KPI",
        MAPPED_WITH_CONTENT_PERMISSION : "MAPPED_WITH_CONTENT_PERMISSION"
    }
};

module.exports = Skilltron.model.AppViewTypes;
