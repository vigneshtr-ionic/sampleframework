Utils.namespace("Skilltron.model");

Skilltron.model.StudentGradebookRecord = (function () {
    var StudentGradebookRecordClass = function (studentRow) {
        studentRow = studentRow || {};
        this.studentId = studentRow.studentId;
        this.name = studentRow.name;
        this.firstName = studentRow.firstName;
        this.lastName = studentRow.lastName;
        this.batchId = studentRow.batchId || 0;
        this.batchName = studentRow.batchName || "";
        this.studentScores = (studentRow.studentScores || []).map(function (componentScore) {
            return new Skilltron.model.StudentGradebookComponentScore(componentScore, studentRow.studentId);
        });

    };

    Utils.extend(StudentGradebookRecordClass.prototype, {
        getStudentName: function () {
            return this.name;
        },

        getStudentId: function () {
            return this.studentId;
        },

        getBatchId: function () {
            return this.batchId;
        },

        addScoreForNewlyAddedComponents: function (componentScore) {
            this.studentScores.push(new Skilltron.model.StudentGradebookComponentScore(componentScore, this.studentId))
        },

        getAllSubcomponentScores: function (parentComponentId) {
            var toReturn = this.studentScores.filter(function (componentItem) {
                return (componentItem.parentComponentId === parentComponentId && (componentItem.batchId === this.batchId || componentItem.batchId === 0));
            }, this);
            return toReturn;
        },

        getGradedComponents: function () {
            var actualScores = this.studentScores;
            var gradeFilterScores = this.studentScores.filter(function (score) {
                // Not needed to check scoremeta since the score already calculated using meta.
                return (score.score !== "" && score.score !== null);
            });
            var customComponentParentIds = [];
            gradeFilterScores.forEach(function (score) {
                if (score.parentComponentId !== 0) {
                    customComponentParentIds.push(score.parentComponentId);
                }
            });
            if (customComponentParentIds.length > 0) {
                var parentComponents = actualScores.filter(function (score) {
                    return customComponentParentIds.contains(score.componentId);
                });
                gradeFilterScores = gradeFilterScores.concat(parentComponents);
            }
            return gradeFilterScores;
        },

        isAnyGradebookComponentsPending: function () {
            var totalCustomParentComponents = this.studentScores.filter(function (scoreComponent) {
                return scoreComponent.isCustomComponent() && scoreComponent.batchId === 0 && scoreComponent.parentComponentId === 0;
            });

            var definedCustomBatchComponents = this.studentScores.filter(function (component) {
                return component.isCustomComponent() &&(component.batchId !== 0 && this.batchId === component.batchId);
            }, this);

            if (totalCustomParentComponents.length !== definedCustomBatchComponents.length) {
                return true;
            }

            var gradebookComponents = this.studentScores.filter(function (component) {
                return component.isHomeOrInClassActivity() || (component.batchId !== 0 && this.batchId === component.batchId);
            }, this);
            var filteredGradeBookComponents = gradebookComponents.filter(function (component) {
                return component.isCustomComponent() && component.isSubComponent() || component.isHomeOrInClassActivity() || !this.isParentComponent(component);
            }, this);
            var inCompletedGradeBookComponents = filteredGradeBookComponents.find(function (component) {
                return component.score === null || component.score === "";
            });
            return filteredGradeBookComponents.length === 0 || !!inCompletedGradeBookComponents;
        },

        isParentComponent: function (component) {
            // After defining a component if we didn't fill the max score in fill scores page, its not considered as valid sub/custom component, so added this condition
            var childComponent = this.studentScores.find(function (compRecord) {
                return compRecord.parentComponentId === component.componentId;
            });
            return (component.parentComponentId === 0 && childComponent);
        },

        getStudentOverallScorePercent: function () {
            var percentage = -1, totalScore = 0, totalMaxPoint = 0, consumedWeightage = 0;
            var filteredScores = this.getGradedComponents();
            if (filteredScores.length > 0) {
                filteredScores.forEach(function (componentItem) {
                    if (!componentItem.isSubComponent()) {
                        if (componentItem.isCustomComponentWithSubComponents() || componentItem.isCustomComponent()) {
                            // get all subComponents
                            var subComponentCollection = this.getAllSubcomponentScores(componentItem.componentId);
                            subComponentCollection.forEach(function (subComponent) {
                                var scoreValue = subComponent.getScore();
                                if (typeof scoreValue !== "string") {
                                    consumedWeightage += componentItem.getWeightage();
                                    totalScore += this.computeWeightedPercentage(scoreValue, subComponent.getComponentMaxPoint(), componentItem.getWeightage());
                                    totalMaxPoint += subComponent.getComponentMaxPoint();
                                }
                            }, this);

                        } else {
                            var score = componentItem.getScore();
                            if (score !== "" && score !== null) {
                                consumedWeightage += componentItem.getWeightage();
                                totalMaxPoint += componentItem.getComponentMaxPoint();
                                totalScore += this.computeWeightedPercentage(componentItem.getScore(), componentItem.getComponentMaxPoint(), componentItem.getWeightage());
                            }
                        }
                    }
                }, this);
                percentage = (totalScore / consumedWeightage) * 100;
            }
            return percentage;
        },

        getTotalMaxPoints: function () {

        },

        computeWeightedPercentage: function (score, maxPoints, weightage) {
            return maxPoints !== 0 ? ((score / maxPoints) * weightage) : 0;
        }
    });

    return StudentGradebookRecordClass;
})();

module.exports = Skilltron.model.StudentGradebookRecord;
