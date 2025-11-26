Utils.namespace("Skilltron.model");

Skilltron.model.UserDefinedFieldsSkillsMappingEntity = (function () {

    var UserDefinedFieldsSkillsMappingEntityClass = function (config) {
        config = config || {};
        this.mappingId =  config.mappingId || 0;
        this.defaultSkills = config.defaultSkills || [];
        this.userCount = config.userCount || 0;
        this.qualifyingFields = (config.qualifyingFields || []).map(function (field) {
            return new Skilltron.model.UserDefinedField(field);
        });
    };

    Utils.extend(UserDefinedFieldsSkillsMappingEntityClass.prototype, {
        isNew: function () {
            return this.mappingId === 0;
        }
    });

    return UserDefinedFieldsSkillsMappingEntityClass;

})();

module.exports = Skilltron.model.UserDefinedFieldsSkillsMappingEntity;
