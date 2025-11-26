Utils.namespace("Skilltron.model");

Skilltron.model.GradebookComponent = (function () {
    var GradebookComponentClass = function (gradeBookComponentData) {
        gradeBookComponentData = gradeBookComponentData || {};
        this.name = gradeBookComponentData.name || "";
        this.componentKey = gradeBookComponentData.componentKey || 0;
        this.componentId = gradeBookComponentData.componentId || 0;
        this.weightage = gradeBookComponentData.weightage || 0;
        this.batchId = gradeBookComponentData.batchId || 0;
        this.parentComponentId = gradeBookComponentData.parentComponentId || 0;
        this.metaData = gradeBookComponentData.metaData || "";
        this.componentType = gradeBookComponentData.componentType || GradebookComponentClass.ComponentTypes.HOMEACTIVITY;
        this.componentInfo = gradeBookComponentData.componentInfo || null;
        this.maxPoints = gradeBookComponentData.maxPoint || 0;
        this.initMaxpoints();
    };

    Utils.extend(GradebookComponentClass.prototype, {
        getComponentName: function () {
            return this.name;
        },

        setComponentName: function (value) {
            this.name = value;
        },

        setWeightage: function (value) {
            this.weightage = value;
        },
        getWeightage: function () {
            return this.weightage;
        },
        initMaxpoints: function () {
            var maxPoint = 0;
            if (this.componentType !== GradebookComponentClass.ComponentTypes.CUSTOMACTIVITY && this.componentType !== GradebookComponentClass.ComponentTypes.CUSTOMWITHSUBCOMPONENT && this.componentType !== GradebookComponentClass.ComponentTypes.LIVEQUIZACTIVITY && (this.componentInfo && this.componentInfo.activityType !== Skilltron.model.Activity.ActivityTypes.QUIZ)) {
                if (this.metaData) {
                    var gradingSettings = (this.metaData) ? JSON.parse(this.metaData) : {};
                    /*if(gradingSettings.quizMetaData){
                        var quizAnalyticData = gradingSettings;
                        if(quizAnalyticData.participantDetails.length > 0){
                            var quizAnalyticsSummary = new Skilltron.model.quiz.QuizAnalyticsSummary(quizAnalyticData);
                            maxPoint = quizAnalyticsSummary.getMaximumScore();
                        }
                    }else{*/
                    if (gradingSettings.grades) {
                        gradingSettings.grades.forEach(function (questionGrade) {
                            maxPoint += parseFloat(questionGrade.maxPoint);
                        });
                    } else {
                        maxPoint = parseFloat(gradingSettings.maxPoints)
                    }
                    //}
                }
                this.maxPoints = maxPoint;
            }
        },
        setComponentId: function (value) {
            this.componentId = value;
        },

        setComponentKey: function (value) {
            this.componentKey = value;
        },

        setComponentType: function (value) {
            this.componentType = value;
        },

        updateActivity: function (activityData) {
            this.componentInfo = activityData;
        },

        setComponentTitle: function (value) {
            this.name = value;
        },

        setComponentMaxPoints: function (value) {
            this.maxPoints = value;
        },

        getComponentMaxPoint: function () {
            return this.maxPoints;
        },

        isCustomComponent: function () {
            return (this.componentType === GradebookComponentClass.ComponentTypes.CUSTOMACTIVITY);
        },

        isCustomComponentWithSubComponents: function () {
            return (this.componentType === GradebookComponentClass.ComponentTypes.CUSTOMWITHSUBCOMPONENT);
        },

        isHomeOrInClassActivity: function () {
            return (this.componentType === GradebookComponentClass.ComponentTypes.HOMEACTIVITY || this.componentType === GradebookComponentClass.ComponentTypes.LIVEQUIZACTIVITY);
        },

        isLiveQuizActivity: function () {
            return (this.componentType === GradebookComponentClass.ComponentTypes.LIVEQUIZACTIVITY);
        },

        isSubComponent: function () {
            return (this.parentComponentId !== 0);
        }
    });

    GradebookComponentClass.ComponentTypes = {
        HOMEACTIVITY: 1,
        CUSTOMACTIVITY: 2,
        WHITEBOARDACTIVITY: 3,
        CUSTOMWITHSUBCOMPONENT: 4,
        LIVEQUIZACTIVITY: 5
    };

    return GradebookComponentClass;
})();


module.exports = Skilltron.model.GradebookComponent;
