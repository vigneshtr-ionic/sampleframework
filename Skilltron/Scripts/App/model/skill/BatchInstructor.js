Utils.namespace("Skilltron.model.skill");

Skilltron.model.skill.BatchInstructor = (function () {
    var BatchInstructorClass = function (instructor) {
        instructor = instructor || {};
        this.moduleId = instructor.moduleId || 0;
        this.batchId = instructor.batchId || 0;
        this.instructorId = instructor.instructorId || 0;
        this.instructorName = instructor.instructorName || "";
    };

    Utils.extend(BatchInstructorClass.prototype, {
        setBatchId: function (batchId) {
            this.batchId = batchId;
        }
    });
    return BatchInstructorClass;
})();

module.exports = Skilltron.model.skill.BatchInstructor;