Utils.namespace("Skilltron.model.assignment");

Skilltron.model.assignment.AssignmentRubrics = (function () {
    var AssignmentRubricsClass = function (config) {
        config = config || {};
        this.rubricId = config.rubricId || 0;
        this.questionId = config.questionId || 0;
        this.rubricDefinition = config.rubricDefinition || "";
        this.targetScore = config.targetScore || "";
        this.weightage = config.weightage || 0;
    }

    Utils.extend(AssignmentRubricsClass.prototype, {

        getElementText: function () {
            return this.rubricDefinition;
        },

        getTargetScore: function () {
            return this.targetScore;
        },

        getWeightage: function () {
            return this.weightage;
        },

        setElementText: function (text) {
            this.rubricDefinition = text;
        },

        setTargetScore: function (score) {
            this.targetScore = score;
        },

        setWeightage: function (weightage) {
            this.weightage = weightage;
        }
    });

    return AssignmentRubricsClass;

})();

module.exports = Skilltron.model.assignment.AssignmentRubrics;