Utils.namespace("Skilltron.model");

Skilltron.model.UserDefinedField = (function () {
    var UserFieldClass = function (config) {
        config = config || {};
        this.fieldId = config.fieldId || 0;
        this.fieldName = config.fieldName || "";
        this.fieldType = config.fieldType || UserFieldClass.FieldTypes.STRING;
        this.isMandatory = config.isMandatory === true;
        this.fieldValue = config.fieldValue || null;
		this.values = config.values || []; // this is array of strings

        this.allowedValues = config.allowedValues || []; // Array of { listItemId, listItemValue }
        this.dependent = false;
        this.isSensitive = config?.isSensitive ?? false;
        this.init();
    };

    Utils.extend(UserFieldClass.prototype, {

        init: function () {
            var dependent = false;
            this.allowedValues.forEach(function (value) {
                // var fieldCondition = value.listItemCondition ? JSON.parse(value.listItemCondition) : null;
                var fieldCondition = null;
                if (value.listItemCondition) {
                    try {
                        fieldCondition = JSON.parse(value.listItemCondition);
                    } catch (e) {
                        console.warn("Check the listItemCondition for listItemId " + value.listItemId);
                    }
                }
                if (fieldCondition && (fieldCondition.criteria || fieldCondition.description)) {
                    dependent = true;
                }
            });
            this.dependent = dependent;
        },

        isNew: function () {
            return this.fieldId === 0;
        },

        isListType: function () {
            return this.fieldType.toLowerCase() === UserFieldClass.FieldTypes.LIST.toLowerCase();
        },

        isStringType: function () {
            return this.fieldType.toLowerCase() === UserFieldClass.FieldTypes.STRING.toLowerCase();
        },

        getListItemValueObjects: function () {
            var intValues = this.values.map(function (value) {
                return parseInt(value);
            });

            var listItemValues = [];
            this.allowedValues.forEach(function (allowedValue) {
                if (intValues.contains(allowedValue.listItemId)) {
                    listItemValues.push(allowedValue);
                }
            });
            return listItemValues;
        },

        getAllowedValueObject: function (value) {
            value = value || this.fieldValue;
            var obj = this.allowedValues.find(function (allowedValue) {
                return allowedValue.listItemId === parseInt(value);
            });
            return obj;
        },

        setAllowedValues: function (allowedValues) {
            this.allowedValues = allowedValues;
        },

        setFieldName: function (value) {
            this.fieldName = value;
        },

        getFieldName: function () {
            return this.fieldName;
        },

        getFieldType: function () {
            return this.fieldType;
        },

        setFieldType: function (value) {
            // Check value belongs to UserFieldClass.FieldTypes and assign. If not, default to String.
            var availableFieldTypes = Object.values(UserFieldClass.FieldTypes);
            var matchingFieldType = availableFieldTypes.find(function (fieldType) {
                return fieldType === value;
            }, this) || UserFieldClass.FieldTypes.STRING;
            this.fieldType = matchingFieldType;
        },

        setMandatory: function (value) {
            this.isMandatory = value;
        },

        curateForCssClassname: function () {
            return this.fieldName.replaceAll("\"", "").replaceAll("'", "").replaceAll(" ", "-").toLowerCase();
        },

        setSensitivity: function (value) {
            this.isSensitive = value;
        }
    });

    //// STATIC Methods


    //// ENUMs

    UserFieldClass.constructUserSearchWidgetConfig = function (fieldNames) {
        // First 2 fields are always userName and userFullName
        var userSearchConfig = [
            {
                key: "userName",
                name: S.getLocaleText("admin.common.userName"),
                searchable: true,
                filterable: false,
                sortable: true,
                type: 2,
                cls: "col-xs-2 break-long-text"
            },
            {
                key: "userFullName",
                name: S.getLocaleText("admin.common.userFullName"),
                searchable: true,
                filterable: false,
                sortable: true,
                type: 2,
                cls: "col-xs-3 break-long-text",
                renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
                }
            }
        ];

        var getColumnKey = function (columnName) {
            var parts = columnName.split(" ");
            parts[0] = parts[0].toLowerCase();
            return parts.join("_");
        };

        var fieldCount = fieldNames.length, columnCls = "", fieldName;
        if (fieldCount <= 3) {
            switch (fieldCount) {
                case 1:
                    columnCls = "col-xs-6 break-long-text";
                    break;
                case 2:
                    columnCls = "col-xs-3 break-long-text";
                    break;
                case 3:
                    columnCls = "col-xs-2 break-long-text ";
                    break;
            }
            fieldNames.forEach(function (fieldName) {
                userSearchConfig.push({
                    key: getColumnKey(fieldName),
                    name: fieldName,
                    searchable: false,
                    filterable: true,
                    sortable: true,
                    type: Skilltron.model.ColumnType.STRING,
                    cls: columnCls
                });
            });
        } else { /// Break at 4 columns - 2 + 2 + 1 + 1
            for (var i = 0; i < 4; i++) {
                var fieldName = fieldNames[i];
                userSearchConfig.push({
                    key: getColumnKey(fieldName),
                    name: fieldName,
                    searchable: false,
                    filterable: true,
                    sortable: true,
                    type: Skilltron.model.ColumnType.STRING,
                    cls: i < 2 ? "col-xs-2 break-long-text" : "col-xs-1 break-long-text"
                });
            }
        }

        return userSearchConfig;
    };

    UserFieldClass.FieldTypes = {
        STRING: "String",
        LIST: "List"
    };

    UserFieldClass.getFormattedFieldKey = function (fieldName) {
        if (fieldName.indexOf(" ") !== -1) {
            var splittedNames = fieldName.split(" ");
            splittedNames[0] = splittedNames[0].toLowerCase();
            return splittedNames.join("_");
        }
        else {
            return fieldName.toLowerCase();
        }
    };

    UserFieldClass.getCuratedUserDefinedFieldCollection = function (userDefinedFieldData, leaderboardConfig, userMetaInfo) {
        var userMetaKeys = Object.keys(userMetaInfo);
        var curatedUserMetaInfo = {};
        userMetaKeys.forEach(function(metaKey){
            curatedUserMetaInfo[metaKey.toLowerCase()] = userMetaInfo[metaKey]; // In order to match userMetaInfo keys to userDefinedFieldData keys, making both to lower case
        });
        return userDefinedFieldData.map(function (item) {
            if (leaderboardConfig.leaderboardFields.length !== 0) {
                var fieldConfig = leaderboardConfig.leaderboardFields.find(function (config) {
                    return config.fieldId === item.fieldId;
                });
                if (fieldConfig === undefined) {
                    fieldConfig = {
                        fieldId: item.fieldId,
                        displayed: false,
                        defaultToUserValue: false
                    }
                }// if admin added user defined field post config capture
                var formattedUdfKey = curatedUserMetaInfo[Skilltron.model.UserDefinedField.getFormattedFieldKey(item.fieldName.toLowerCase())];
                if (formattedUdfKey !== undefined) {
                    var userMetaFieldValue = item.allowedValues.find(function (allowedValues) {
                        return allowedValues.listItemId === Number(formattedUdfKey);
                    });
                    if (userMetaFieldValue) {
                        item["fieldValues"] = [userMetaFieldValue.listItemId];
                    }
                }
                item.allowedValues.unshift({
                    isAssignedToUsers: false,
                    listItemCondition: "",
                    listItemId: 0,
                    listItemValue: S.getLocaleText("corpLandPageView.leaderboardView.defaultUDFValue")
                });
                item.fieldValues = item.fieldValues && fieldConfig.defaultToUserValue ? item.fieldValues : [0]; // Make default Value as "All"
                return item;
            }
        });
    };

    return UserFieldClass;
})();

module.exports = Skilltron.model.UserDefinedField;