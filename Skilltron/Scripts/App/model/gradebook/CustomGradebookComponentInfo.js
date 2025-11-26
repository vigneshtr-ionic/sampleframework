Utils.namespace("Skilltron.model");

Skilltron.model.CustomGradebookComponentInfo = (function () {
    var CustomGradebookComponentInfoClass = function (CustomGradebookComponentInfoData) {
        CustomGradebookComponentInfoData = CustomGradebookComponentInfoData || {};
        this.gradeBookId = CustomGradebookComponentInfoData.gradeBookId || 0;
        this.name = CustomGradebookComponentInfoData.name || "";
        this.maxPoints = CustomGradebookComponentInfoData.maxPoints || 0;

    };

    Utils.extend(CustomGradebookComponentInfoClass.prototype, {

    });

    return CustomGradebookComponentInfoClass;
})();

module.exports = Skilltron.model.CustomGradebookComponentInfo;
