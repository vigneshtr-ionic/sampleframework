Utils.namespace("Skilltron.model.skill");

Skilltron.model.skill.AdministratorSkillModule = (function (parentClass) {

    var AdministratorSkillModuleClass = function (moduleData) {
        moduleData = moduleData || {};
        parentClass.call(this, moduleData);

        this.skillDetails = new Skilltron.model.Skill(moduleData.skillDetails);
    };

    Utils.extendClass(parentClass, AdministratorSkillModuleClass);

    Utils.extend(AdministratorSkillModuleClass.prototype, {
    });

    return AdministratorSkillModuleClass;

})(Skilltron.model.skill.LearnerSkillModule);

module.exports = Skilltron.model.skill.AdministratorSkillModule;