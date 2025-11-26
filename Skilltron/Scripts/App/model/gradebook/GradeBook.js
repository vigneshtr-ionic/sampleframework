Utils.namespace("Skilltron.model");

Skilltron.model.GradeBook = (function () {
    var GradeBookClass = function (gradeBookData) {
        gradeBookData = gradeBookData || {};
        this.gradebookId = gradeBookData.gradebookId || 0;
        this.name = gradeBookData.name || "";
        this.initComponents(gradeBookData.componentListing || []);
        this.applicableBatches = [];
        this.courseId = gradeBookData.courseId;
        this.status = gradeBookData.status || GradeBookClass.Status.DRAFT;
        this.lastRunOn = gradeBookData.lastRunOn || null;
        this.isCertificatePublished = gradeBookData.isCertificatePublished === true;
        this.certificatePublishedOn = gradeBookData.certificatePublishedOn || null;
    };

    Utils.extend(GradeBookClass.prototype, {
        setTitle: function (text) {
            this.name = text;
        },
        setGradebookId: function (value) {
            this.gradebookId = value;
        },

        initComponents: function (gradebookComponents) {
            this.gradebookComponents = gradebookComponents.map(function (componentItem) {
                return new Skilltron.model.GradebookComponent(componentItem);
            });
        },
        updateBatches: function (toAddBatch) {
            this.applicableBatches = toAddBatch;
        },

        getLastRunOnDate: function () {
            if (this.lastRunOn) {
                return moment(this.lastRunOn).format("MMM Do, YYYY");
            }
            return "";
        },

        getBatchIds: function () {
            return this.applicableBatches.map(function (batchItem) {
                return batchItem.batchId;
            });
        },
        getActivityIds: function () {
            return this.gradebookComponents.map(function (componentItem) {
                return componentItem.componentId;
            });
        },

        addEmptyComponent: function () {
            var newlyAddedComponent = new Skilltron.model.GradebookComponent({});
            this.gradebookComponents.push(newlyAddedComponent);
            return newlyAddedComponent;
        },

        addNewComponent: function (component) {
            this.gradebookComponents.push(component);
        },

        removeComponent: function (componentIdToRemove) {
            // removing all subcomponents
            var toRetainComponents = this.gradebookComponents.filter(function (componentItem) {
                var isRetained;
                if (componentIdToRemove !== 0) {
                    isRetained = (componentItem.componentId !== componentIdToRemove && componentItem.parentComponentId !== componentIdToRemove);
                } else {
                    isRetained = (componentItem.componentId !== componentIdToRemove);
                }
                return isRetained;
            });
            this.gradebookComponents = toRetainComponents;
        },

        isNew: function () {
            return (this.gradebookId === 0);
        },

        isDraft: function () {
            return this.status === GradeBookClass.Status.DRAFT;
        },

        setAsPublish: function () {
            this.status = GradeBookClass.Status.PUBLISHED;
            this.lastRunOn = moment();
        },

        getTotalWeightage: function () {
            var totalWeightage = 0;
            this.gradebookComponents.forEach(function (componentItem) {
                if (!componentItem.isSubComponent()) {
                    totalWeightage += componentItem.weightage;
                }
            });
            return totalWeightage;
        },

        getSubComponent: function (parentComponentId, batchId) {
            var toReturn = this.gradebookComponents.find(function (componentItem) {
                return (componentItem.parentComponentId === parentComponentId && componentItem.batchId === batchId);
            });
            return toReturn;
        },

        // get subcomponents for custom Activity with subcomponents
        getSubComponentsForType4: function (parentComponentId, batchId) {
            var toReturn = this.gradebookComponents.filter(function (componentItem) {
                return (componentItem.parentComponentId === parentComponentId && componentItem.batchId === batchId);
            });
            return toReturn;
        },


        getParentComponent: function (parentComponentId) {
            var toReturn = this.gradebookComponents.find(function (componentItem) {
                return (componentItem.componentId === parentComponentId);
            });
            return toReturn;
        },

        getAllSubcomponents: function (parentComponentId) {
            var toReturn = this.gradebookComponents.filter(function (componentItem) {
                return (componentItem.parentComponentId === parentComponentId);
            });
            return toReturn;
        },

        getTotalWeightageForCustomComponent: function (parentComponentId) {
            var subComponentCollection = this.gradebookComponents.filter(function (componentItem) {
                return (componentItem.parentComponentId === parentComponentId);
            });
            var totalWeightage = 0;
            subComponentCollection.forEach(function (componentItem) {
                totalWeightage += componentItem.weightage;
            });

        }
    });


    // ENUMS

    GradeBookClass.Status = {
        DRAFT: 1,
        PUBLISHED: 2
    };


    return GradeBookClass;
})();

module.exports = Skilltron.model.GradeBook;
