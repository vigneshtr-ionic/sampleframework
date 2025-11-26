Utils.namespace("Skilltron.model.skill");

Skilltron.model.skill.DiscoverabilityData = (function () {
    var DiscoverabilityDataClass = function (discoverability) {
        discoverability = discoverability || {};
        this.moduleId = discoverability.moduleId || 0;
        this.isSelfEnrollmentAllowed = discoverability.isSelfEnrollmentAllowed || false;
        this.competencyLevel = discoverability.competencyLevel;
        this.moduleTags = discoverability.moduleTags || [];
        this.udfValues = discoverability.udfValues || [];
        this.contentPermissionUdfValues = discoverability.contentPermissionUdfValues || [];
        this.searchKeyWords = discoverability.searchKeyWords || "";
        this.moduleAttributeValues = discoverability.moduleAttributeValues || [];
        this.strictEnforceDiscoverabilityTargets = discoverability.strictEnforceDiscoverabilityTargets !== false;
    };

    Utils.extend(DiscoverabilityDataClass.prototype, {
        areUDFValuesCovered: function (listItems) {
            var fieldAndListValuesList = [];
            listItems.forEach(function (listItem) {
                var existingField = fieldAndListValuesList.find(function (f) {
                    return f.fieldId === listItem.fieldId;
                });
                if (!existingField) {
                    fieldAndListValuesList.push({
                        fieldId: listItem.fieldId,
                        listItemIds: [listItem.listItemId]
                    });
                } else {
                    existingField.listItemIds.push(listItem.listItemId);
                }
            });

            var result = false;
            for (var i = 0; i < this.udfValues.length; i++) {
                var udfValue = this.udfValues[i];
                var existingListItem = fieldAndListValuesList.find(function (fieldAndListValues) {
                    return udfValue.fieldId === fieldAndListValues.fieldId &&
                        fieldAndListValues.listItemIds.contains(udfValue.listItemId);
                });
                if (existingListItem) {
                    result = true;
                    break;
                }
            }
            return result;
        },

        areModuleTagsCovered: function (moduleTagIdsToCheck) {
            var allModuleTagIds = this.moduleTags.map(function (moduleTag) {
                return moduleTag.tagId;
            });

            // Below logic is for filter modules with ResultsFilter
            if (allModuleTagIds.length === 0) {
                allModuleTagIds.push(-1);
                allModuleTagIds.push(-2);
            } else if (allModuleTagIds.length === this.getPrimaryTags().length) {
                allModuleTagIds.push(-2);
            } else if (allModuleTagIds.length === this.getSecondaryTags().length) {
                allModuleTagIds.push(-1);
            }

            var result = false;
            for (var i = 0; i < moduleTagIdsToCheck.length; i++) {
                if (allModuleTagIds.contains(moduleTagIdsToCheck[i])) {
                    result = true;
                    break;
                }
            }
            return result;
        },

        getPrimaryTags: function () {
            return this.moduleTags.filter(function (tag) {
                return tag.isPrimary === true;
            });
        },

        getSecondaryTags: function () {
            return this.moduleTags.filter(function (tag) {
                return tag.isPrimary !== true;
            });
        },

        getSearchKeyWords: function () {
            var searchKeyWords = [];
            if (this.searchKeyWords.trim().indexOf(" ") > -1) {
                searchKeyWords = this.searchKeyWords.split(" ");
            } else if (this.searchKeyWords !== "") {
                searchKeyWords = [this.searchKeyWords];
            }
            return searchKeyWords;
        },

        setPrimaryTags: function (tags) {
            this.moduleTags = [].concat(tags, this.getSecondaryTags());
        },

        setSecondaryTags: function (tags) {
            this.moduleTags = [].concat(tags, this.getPrimaryTags());
        },

        setSearchKeywords: function (keyWords) {
            this.searchKeyWords = keyWords.join(" ");
        }

    });

    DiscoverabilityDataClass.EnforcingOptions = {
        STRICTLY: true,
        OPTIONALLY: false
    };

    return DiscoverabilityDataClass;
})();

module.exports = Skilltron.model.skill.DiscoverabilityData;