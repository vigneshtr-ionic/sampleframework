const ProgramTypes = require("../enum/ProgramTypes");

Utils.namespace("Skilltron.model");

Skilltron.model.Skill = (function () {
    var SkillClass = function (skillData) {
        skillData = skillData || {};
        this.skillId = skillData.skillId || 0;
        this.name = skillData.name || "";
        this.description = skillData.description || "";
        this.imageUrl = skillData.imageUrl || "";
        this.programCategoryId = skillData.programCategoryId || 0;
        this.programCategoryName = skillData.programCategoryName || "";
        this.programName = skillData.programName || "";
        this.programId = skillData.programId || 0;
        this.programDescription = skillData.programDescription || "";
        this.programType = skillData.programType || ProgramTypes.WORKSPACE;
        this.modulesCount = skillData.modulesCount || 0;
        this.artifactsCount = skillData.artifactsCount || 0;
        this.skillMastersCount = skillData.skillMastersCount || 0;
        this.learnersCount = skillData.learnersCount || 0;
        this.moduleCountsList= skillData.moduleCountsList || [];
        this.peersAheadCount = skillData.peersAheadCount || 0;
        this.peersCount = skillData.peersCount || 0;
        this.completionPercentage = skillData.completionPercentage || 0;
        this.completedLearningMinutes = skillData.completedLearningMinutes || 0;
        this.targetLearningMinutes = skillData.targetLearningMinutes || 0;
        this.competencyLevel = skillData.competencyLevel || 0;
        this.competencyLevels = skillData.competencyLevels || [];
        this.isSelfEnrolled = skillData.isSelfEnrolled === true;
        this.authorUserId= skillData.authorUserId || 0;
        this.isAccessible= skillData.isAccessible || false;
        this.isSkill= skillData.isSkill || false;
        this.authorUserName= skillData.authorUserName || "";
        this.enrollmentType = skillData.enrollmentType || 0;
        this.currentSkillScore = skillData.currentSkillScore;
        this.previousSkillScore = skillData.previousSkillScore;
        this.assessmentId = skillData.assessmentId;
        this.assessmentType = skillData.assessmentType;
        this.assessmentConfig = skillData.assessmentConfig;
        this.assessmentStatus = skillData.status;
        this.assessmentEntityId = skillData.assessmentEntityId;
        this.toAllowSelfAssessment = skillData.toAllowSelfAssessment;
        this.isSkillPinned = skillData.isSkillPinned || false;
        this.disprzSkillId = skillData.disprzSkillId || null;
        this.careerSkillEnrolledOn = skillData.careerSkillEnrolledOn;

        //learner props
        this.explorableModulesCount = skillData.explorableModulesCount || 0;
    };

    Utils.extend(SkillClass.prototype, {
        isNew: function () {
            return this.skillId === 0;
        },

        isNameValid: function () {
            return this.name.length > 0 && this.name.trim() !== "";
        },

        setSkillId: function (skillId) {
            this.skillId = skillId;
        },

        setName: function (name) {
            this.name = name;
        },

        setDescription: function (description) {
            this.description = description;
        },

        setImageUrl: function (imageUrl) {
            this.imageUrl = imageUrl;
        },

        getPosterImage: function () {
            if(!this.imageUrl){
                return SkillClass.getDefaultSkillPlaceHolderImage()
            }
            return Skilltron.app.SimpleFileHelper.getPosterImageUrl(this.imageUrl);
        },

        getPosterImageWithStyle : function (style) {
            if(!this.imageUrl){
                return SkillClass.getDefaultSkillPlaceHolderImage()
            }
            return Skilltron.app.SimpleFileHelper.getPosterImageUrlWithStyle(this.imageUrl, style);
        },

        getThumbnailUrl: function () {
            return Skilltron.app.SimpleFileHelper.getThumbnailUrl(this.imageUrl);
        },

        getThumbnailUrlWithStyle: function () {
            return Skilltron.app.SimpleFileHelper.getThumbnailUrlWithStyle(this.imageUrl);
        },

        getCompetencyLevelName: function () {
            var level = this.competencyLevels.find(function (c) {
                return c.level === this.competencyLevel;
            }, this);

            return level ? level.levelName : "";
        },

        getAllCompetencyLevels: function () {
            return this.competencyLevels;
        },

        getModuleCountOfType:function(moduleType){
            var currentModule=this.moduleCountsList.find(function(module){
                return module.moduleType === moduleType;
            });
            if (currentModule) {
                return currentModule.count;
            }
            return 0;
        },

        toggleSkillPinnedStatus: function () {
          this.isSkillPinned = !this.isSkillPinned;
        },

        isSkillMapped: function () {
            return this.disprzSkillId > 0 ? true : false
        },

        isPureSkillUnderWorkspace : function (){
            return this.isSkill && this.programType === ProgramTypes.WORKSPACE
        },

    });

    SkillClass.getDefaultSkillPlaceHolderImage = function () {
        return "https://disprzblobindia.blob.core.windows.net/skilltronassetspublic/Images/EmptySkillPoster.png";
    };

    SkillClass.defaultToPosterImageStyle = function (url) {
        return Skilltron.app.SimpleFileHelper.defaultToPosterImageStyle(url);
    };

    SkillClass.getLoadingStateMockData = function () {
        return {
            completionPercentage: 0,
            enrolledLearnerCount: 0,
            modulesCount: 0,
            skill: {
                skillId: S.generateRandomNumber(4, true),
                programName: S.generateRandomNumber(7),
                programId: S.generateRandomNumber(1, true),
                name: S.generateRandomNumber(10),
                imageUrl: S.generateRandomNumber(10),
                description: S.generateRandomNumber(500)
            }
        };
    };

    SkillClass.getLoadingStateMockDataForPersonalizedSkill = function () {
        return {
            skillId: S.generateRandomNumber(4, true),
            programName: S.generateRandomNumber(50),
            programId: S.generateRandomNumber(1, true),
            name: S.generateRandomNumber(50),
            imageUrl: S.generateRandomNumber(10),
            description: S.generateRandomNumber(1000),
            programCategoryName: S.generateRandomNumber(50),
            enrollmentType: 1,
            proficiency: [
                {
                    levelId: 1,
                    level: S.generateRandomNumber(1,true),
                    description: S.generateRandomNumber(20)
                },
                {
                    levelId: 2,
                    level: S.generateRandomNumber(1,true),
                    description: S.generateRandomNumber(20)
                }
            ]
        };
    };

    SkillClass.getLoadingStateMockDataForSkillScores = function () {
        return {
            degree360AssessmentScore: S.generateRandomNumber(20,true),
            skillScore: S.generateRandomNumber(2,true),
            learningAgilityScore: S.generateRandomNumber(20,true),
            modules: {
                totalCount: S.generateRandomNumber(6,true),
                completedCount: S.generateRandomNumber(6,true)
            },
            artifacts: {
                totalCount: S.generateRandomNumber(5,true),
                completedCount: S.generateRandomNumber(5,true)
            },
            learningHours: {
                target: S.generateRandomNumber(8,true),
                current: S.generateRandomNumber(8,true)
            },
            proficiency: {
                target: S.generateRandomNumber(1,true),
                current: S.generateRandomNumber(1,true)
            }
        };
    };

    SkillClass.getFilterMockData = function () {
        var filterModuleTypeContainers = [], filterOptions = [];
        for (var i = 0; i < 2; i++) {
            for (var j = 0; j < 3; j++) {
                filterOptions.push(
                    <div key={j} className="filter-option  selectable-filter  module-type-option show-loading-placeholder">
                        <div className="filter-text">{"Lorem Ipsum"}</div>
                    </div>
                );
            }
            filterModuleTypeContainers.push(
                <div key={i} className="module-type-filters-ctr">
                    <div className="filter-type-heading module-types show-loading-placeholder">
                        {"Lorem Ipsum"}
                    </div>
                    {filterOptions}
                </div>
            );
        }
        return (<div className="filter-options-container loading-view">
            <div className="filter-heading show-loading-placeholder">{"Lorem Ipsum"}</div>
            {filterModuleTypeContainers}
        </div>);
    };

    SkillClass.EnrollmentTypes = {
        ROLE_BASED_SKILL: 1,
        INTEREST_BASED_SKILL: 2,
        CAREER_BASED_SKILL: 3,
        USER_ADDED_SKILL: 4
    };

    SkillClass.EnrollmentSource = {
        ADD_SKILL: 1,
        LXP_USER_ONBOARDING: 'lxp-user-onboarding',
        LXP_USER_ONBOARDINGV2:'lxp-user-onboarding-v2'
    };

    return SkillClass;
})();

module.exports = Skilltron.model.Skill;
