Utils.namespace("Skilltron.model.skill");

Skilltron.model.ExplorableSkill = (function (parentClass) {

    var ExplorableSkillClass = function (skillData) {
        skillData = skillData || {};
        parentClass.call(this, skillData);

        this.programId = skillData.programId;
        this.programCategoryId = skillData.programCategoryId;
        this.competencyLevel =  skillData.competencyLevel || 0;
        this.competencyLevels =  skillData.competencyLevels || [];
        this.allProgramCategories =  skillData.allProgramCategories || [];
        this.isEnrolled = skillData.isEnrolled || false;
        this.isMandatory = false;
        this.assignableToUser = false;

        this.isSelectedOnUI = this.isEnrolled; // Used for UI
    };

    Utils.extendClass(parentClass, ExplorableSkillClass);

    Utils.extend(ExplorableSkillClass.prototype, {
        setCompetencyLevel:function(level){
            this.competencyLevel = level;
        },

        getCurrentCompetencyLevel:function(){
            return this.competencyLevel;
        },

        checkAndSetBasicCompetencyLevel: function () {
            if (!this.competencyLevel) {
                this.competencyLevel = 1;
            }
        },

        isAlreadyEnrolled:function(){
            return this.isEnrolled;
        },

        setEnrolled: function (isEnrolled){
            this.isEnrolled = isEnrolled;
        },

        setSelected: function (isSelected) {
            this.isSelectedOnUI = isSelected;
        },

        isSelected: function () {
            return this.isSelectedOnUI;
        },

        getCompetencyLevels:function(){
            return this.competencyLevels;
        },

        getProgramCategories: function(){ // Implemented as this will be called from Exploration
            return this.allProgramCategories;
        },

        getAllUserDefinedFieldsForFilteration: function () { // Implemented as this will be called from Exploration
            return [];
        },

        getAllModuleTagsForFilteration: function () { // Implemented as this will be called from Exploration
            return [];
        },

        getModuleDatesForFilteration: function () { // Implemented as this will be called from Exploration
            return [];
        },

        setAssignableToUser: function (assignableToUser) {
            this.assignableToUser = assignableToUser;
        },

        isAssignableToUser: function () {
            return this.assignableToUser;
        },

        setMandatory: function (isMandatory) {
            this.isMandatory = isMandatory;
        }

    });

    return ExplorableSkillClass;
})(Skilltron.model.Skill);

module.exports = Skilltron.model.ExplorableSkill;
