Utils.namespace("Skilltron.model");

Skilltron.model.CorpUser = (function (parentClass) {

    var CorpUserClass = function (config) {
        config = config || {};
        config.clientSegment = Skilltron.model.User.ClientSegments.CORPORATE;
        parentClass.call(this, config);

        this.hasReporteesUnderUser = config.hasReporteesUnderUser || false;
        this.hasManagersAboveUser = config.hasManagersAboveUser || false;
        this.hasJourneysUnderUser = config.isAssignedJourneys || false;
        this.isAssignedSkills = true;
        this.skillPermissions = null;
        this.skillPermissionsWithMeta = null;
        this.managerTypeDefinitions = config.managerTypeDefinitions || [];
        this.reportees = config.reportees || [];
        this.managers = config.managers || [];
        this.walletBalance = config.walletBalance;
        this.targetAudienceForBanners = config.targetAudienceForBanners || [];
        this.isUserOnboarded = config.isUserOnboarded;
        this.userLoginESignatureConfig=config.userLoginESignatureConfig
    };

    Utils.extendClass(parentClass, CorpUserClass);

    Utils.extend(CorpUserClass.prototype, {
        // Inherited methods

        determineUserContext: function (preference) {
            var baseUserContext;
            if (preference.lastLoggedInMode == 0) {
                if (this.allowedContexts.length === 0) {
                    throw "Authenticated user {0} has NO allowed contexts!".format(this.userName);
                }
                baseUserContext = this.allowedContexts[0];
            } else {
                baseUserContext = preference.lastLoggedInMode;
            }

            return baseUserContext;
        },

        getStartPageForUser: function (userContext, fromLogin) {
            var startPageRoute, userContext = userContext || this.baseUserContext;
            switch (userContext) {
                case Skilltron.app.AppHelper.UserContexts.SKILLMASTER:
                    // startPageRoute = "{0}/s/welcome".format(isMobile ? "/mobile" : "");
                    startPageRoute = "/t/trainerprogramsview/programs";
                    break;
                case Skilltron.app.AppHelper.UserContexts.LEARNER:
                    // startPageRoute = "{0}/l/welcome".format(isMobile ? "/mobile" : "");
                    /* if (fromLogin === true) {
                        startPageRoute = "/l/programspage/{0}".format(1);
                    } else {
                        startPageRoute = "/l/landingpage";
                    } */
                    startPageRoute = "/l/landingpage";
                    break;
                case Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR:
                    startPageRoute = "/admin";
                    break;
            }

            return startPageRoute;
        },

        getProgramLandingPageUrl: function (programId, isCorpLearner) {
            var url = (isCorpLearner === true) ? "/l/landingpage" : "/t/trainerskillsview/skills/{0}".format(programId);
            if (Heuristix.support.isMobilePhone()) {
                url = "/mobile/{0}/skills".format(programId);
            }
            return url;
        },

        getPermittedUserContexts: function () {
            return this.allowedContexts;
        },

        getSubjectsMethodName: function (userContext) {
            var apiMethod = "api/skill/";
            if (userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER) {
                apiMethod += "getSkillsForSkillMaster";
            } else if (userContext === Skilltron.app.AppHelper.UserContexts.LEARNER) {
                apiMethod += "getSkillsForLearner";
            }
            return apiMethod;
        },

        getSubjectInfoMethodName: function () {
            return "api/skill/getSkillById";
        },

        getSubjectModelClass: function () {
            return Skilltron.model.Skill;
        },

        // Sub-class methods

        setSubjectLevelPermissions: function (subjectLevelPermissions) {
            this.skillPermissions = subjectLevelPermissions;
        },

        setSubjectLevelPermissionsWithMeta: function (subjectLevelPermissionsWithMeta) {
            this.skillPermissionsWithMeta = subjectLevelPermissionsWithMeta;
        },

        setHasJourneys: function (hasJourneys) {
            this.hasJourneysUnderUser = hasJourneys;
        },

        setWalletBalance: function (currentBalance) {
            this.walletBalance = currentBalance;
        },

        canAddPrograms: function () {
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.ADDING_PROGRAMS);
        },

        canAddSubjects: function () {
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.ADDING_SKILLS);
        },

        canCreateStandardJourneys: function(){
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.CREATE_JOURNEY);
        },

        canViewOthersStandardJourneys: function(){
            var allowedPermissions = [Skilltron.model.User.ProductPermissions.CONFIG_AND_SEQUENCE_OTHER_JOURNEYS,
                Skilltron.model.User.ProductPermissions.MANAGE_LEARNERS_IN_OTHER_JOURNEYS,
                Skilltron.model.User.ProductPermissions.ANALYTICS_OF_OTHER_JOURNEYS,
                Skilltron.model.User.ProductPermissions.DELETE_OTHER_JOURNEYS
            ]
            var permissions = this.productPermissions;
            return allowedPermissions.some(function(permission) {
                return permissions.indexOf(permission) !== -1;
            });
        },

        canEditOtherStandardJourneys: function(){
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.CONFIG_AND_SEQUENCE_OTHER_JOURNEYS);
        },

        canManageLearnersInOtherStandardJourneys: function(){
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.MANAGE_LEARNERS_IN_OTHER_JOURNEYS);
        },

        canViewAnalyticsOfOtherStandardJourneys: function(){
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.ANALYTICS_OF_OTHER_JOURNEYS);
        },

        canDeleteOtherStandardJourneys: function(){
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.DELETE_OTHER_JOURNEYS);
        },

        canEditActivity: function (activityObject, moduleType = null) {
            return this.getValueByModuleType(moduleType);
        },

        canEditActivitySettings: function (moduleType = null) {
            return this.getValueByModuleType(moduleType);
        },

        getValueByModuleType (moduleType = null) {
            switch (moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                    return this.canAddSelfPacedModules();
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                    return this.canAddClassroomModules();
                default:
                    return false;
            }
        },

        canPerformAdministration: function () {
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.APP_ADMINISTRATION);
        },

        canPerformCorpAdministration: function () {
            return this.productPermissions.contains(Skilltron.model.User.ProductPermissions.APP_ADMINISTRATION);
        },

        canPerformOnlyCorpAdministration: function () {
            return this.canPerformCorpAdministration() && this.productPermissions.length === 1;
        },

        canLearn: function () {
            return (this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.LEARNING_SKILLS));
        },

        canSelfEnroll: function () {
            return (this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.SELF_ENROLLING_SKILLS));
        },

        canAddSelfPacedModules: function () {
            return (this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.ADD_SELFPACED_MODULES));
        },

        canPublishSelfPacedModules: function () {
            return (this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.PUBLISH_SELFPACED_MODULES));
        },

        canAddClassroomModules: function () {
            return (this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.ADD_CLASSROOM_MODULES));
        },

        canAddClassroomBatch: function () {
            return (this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.ADD_CLASSROOM_BATCHES));
        },

        canViewClassroomModules: function () {
            return (this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.VIEW_CLASSROOM_MODULES));
        },

        canDeliverClassroomModules: function () {
            return (this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.DELIVER_CLASSROOM_MODULES));
        },

        canManageClassroomModulesCompletion: function () {
            return (this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.MANAGE_CLASSROOM_MODULES_COMPLETION));
        },

        canDeleteClassroomBatches: function () {
            return (this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.DELETE_CLASSROOM_BATCHES));
        },
        
        hasPermissions: function () {
            return typeof this.skillPermissions !== "undefined" && this.skillPermissions !== null;
        },

        canAddBuzz: function () {
            if (typeof this.skillPermissions !== "undefined" && this.skillPermissions !== null) {
                return (this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.ADDING_BUZZ) ||
                    this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.LEARNER_ADDING_BUZZ));
            } else {
                return false;
            }
        },

        canRespondToBuzz: function () {
            if (typeof this.skillPermissions !== "undefined" && this.skillPermissions !== null) {
                return (this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.REPLY_TO_BUZZ) ||
                    this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.LEARNER_REPLY_TO_BUZZ));
            } else {
                return false;
            }
        },

        canScheduleLiveModules: function () {
            return this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.SCHEDULE_LIVE_MODULES);
        },

        canDeliverLiveModules: function () {
            return this.hasPermissions() && (this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.DELIVER_LIVE_MODULES) ||
                this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.LEARNER_DELIVER_LIVE_MODULES));
        },

        canModerateLiveModules: function () {
            return this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.MODERATE_LIVE_MODULES);
        },

        canAddMoocModules: function () {
            return this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.ADD_MOOC_MODULES);
        },

        canViewSkillAnalytics: function () {
            return this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.VIEW_SKILL_ANALYTICS);
        },

        canManageSkillUsers: function () {
            return this.hasPermissions() && this.skillPermissions.contains(CorpUserClass.SkillLevelPermissions.MANAGE_SKILL_USERS);
        },

        getBuzzPermissionMetaData: function () {
            if (this.skillPermissionsWithMeta) {
                var permissionData = this.skillPermissionsWithMeta.find(function (skillPermission) {
                    return skillPermission.permissionId === CorpUserClass.SkillLevelPermissions.ADDING_BUZZ
                        || skillPermission.permissionId === CorpUserClass.SkillLevelPermissions.LEARNER_ADDING_BUZZ;
                });
                return (permissionData && permissionData != "") ? JSON.parse(permissionData.permissionMetaData) : {};
            }
            return {};
        },

        // Own methods

        setReporteesFlag: function (hasReportees) {
            this.hasReporteesUnderUser = hasReportees;
        },

        hasReportees: function () {
            return this.hasReporteesUnderUser;
        },

        hasJourneys: function () {
            return this.hasJourneysUnderUser;
        },

        setSkillsAssigned: function (isAssignedSkills) {
            this.isAssignedSkills = isAssignedSkills;
        },


        setAvailableManagerTypeDefinitions: function (managerTypeDefinitions) {
            this.managerTypeDefinitions = managerTypeDefinitions;
        },

        hasSkillsAssigned: function () {
            return this.isAssignedSkills;
        },

        getTargetAudienceForBanner: function (bannerId) {
            return (this.targetAudienceForBanners || []).find(function (banner) {
                return banner.contextId === bannerId;
            });
        },

        setTargetAudienceForBanner: function (bannerId, targetAudience) {
            var existingTargetAudience = this.getTargetAudienceForBanner(bannerId);
            if (existingTargetAudience) {
                existingTargetAudience.udfAssociations = targetAudience;
            } else {
                this.targetAudienceForBanners.push({
                    contextId: bannerId,
                    udfAssociations: targetAudience || []
                });
            }
        },

        getUserUdfAssociation: function () {
            return this.organizationalMetaDataFields?.reduce((mappedUdfAssociation, field) => {
                if (field.fieldValue) {
                    mappedUdfAssociation[field.fieldId] = field.fieldValue;
                }
                return mappedUdfAssociation;
            }, {}) || {};
        },

        getWidgetVisibilityBasedOnUdfAssociation: function () {
            const widgetVisibility = {};
            const widgets = this.getLearnerLandingPageConfiguration()?.widgets;
            const usersUdfData = this.getUserUdfAssociation();

            widgets?.forEach(widget => {
                if (!widget.udfAssociations || Object.keys(widget.udfAssociations).length === 0) {
                    widgetVisibility[widget.componentId] = { canShow: true }
                } else {
                    const canShow = Object.entries(widget.udfAssociations).every(([fieldId, fieldValues]) => {
                        const userUdfValue = usersUdfData[fieldId];
                        return userUdfValue !== undefined && fieldValues.includes(userUdfValue);
                    });

                    widgetVisibility[widget.componentId] = { canShow }
                }
            })
            return widgetVisibility
        }

    });

    // The Permissions ENUM mirrors values in the Constants_Role_Permissions table. MANIPULATE WITH CARE!
    CorpUserClass.SkillLevelPermissions = {
        // Corporate
        ADD_SELFPACED_MODULES: 2,
        LEARNING_SKILLS: 3,
        SELF_ENROLLING_SKILLS: 4,
        SCHEDULE_LIVE_MODULES: 13,
        DELIVER_LIVE_MODULES: 14,
        MODERATE_LIVE_MODULES: 15,
        ADD_MOOC_MODULES: 16,
        ADD_CLASSROOM_MODULES: 25,
        DELIVER_CLASSROOM_MODULES: 26,
        VIEW_SELFPACED_MODULES: 27,
        VIEW_MOOC_MODULES: 28,
        VIEW_LIVE_MODULES: 29,
        VIEW_CLASSROOM_MODULES: 30,
        PUBLISH_SELFPACED_MODULES: 31,
        ADD_CLASSROOM_BATCHES: 32,
        VIEW_SKILL_ANALYTICS: 17,
        LEARNER_DELIVER_LIVE_MODULES: 19,
        MANAGE_SKILL_USERS: 20,
        ADDING_BUZZ: 21,
        LEARNER_ADDING_BUZZ: 22,
        REPLY_TO_BUZZ: 23,
        LEARNER_REPLY_TO_BUZZ: 24,
        MANAGE_CLASSROOM_MODULES_COMPLETION: 155,
        DELETE_CLASSROOM_BATCHES: 156
    };

    CorpUserClass.LearningContextTypes =
        {
            MODULE: 1
        };

    return CorpUserClass;
})(Skilltron.model.User);

module.exports = Skilltron.model.CorpUser;
