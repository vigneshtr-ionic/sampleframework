Utils.namespace("Skilltron.activity.model");

Skilltron.activity.model.UDFModuleConpletionMetricsModel = (function () {
    var UDFModuleConpletionMetricsModelClass = function (config) {
        config = config || {};
        this.isJourneyView = config.isJourneyView || false;
        this.tableData = this.parsedResponse(config);
    };

    Utils.extend(UDFModuleConpletionMetricsModelClass.prototype, {
        getUDFModuleConpletionMetrics: function () {
            return this.tableData;
        },

        parsedResponse: function (config) {

            var columnHeaders = this.getMainTableHeaders(config),
                columnRows = this.getRowsForTheTable(config.UDFModuleConpletionMetrics),
                drilldownAnalyticsByUDF = [],
                drilldownTableHeaders = this.getDrilldownTableHeaders(config),
                mainTableAnalyticsInfo = [];

            config.metaDataFieldList.forEach(function (field) {
                var groupedByUDFValue = columnRows.reduce(function (r, a) {

                    var z = (a[field.fieldName] === "" ? "Not Assigned" : a[field.fieldName]);
                    r[z] = r[z] || {"fieldData": [], "fieldName": field.fieldName};
                    r[z].fieldData.push(a);
                    return r;
                }, Object.create(null));
                drilldownAnalyticsByUDF.push(groupedByUDFValue)
            })

            drilldownAnalyticsByUDF.forEach(function (userField) {
                var fieldAnalyticsForColumns = {"fieldValue": "", "fieldName": "", "columnData": [], "rowData": []};
                Object.keys(userField).forEach(function (fieldValue, index) {
                        var fieldValueData = userField[fieldValue],
                        totalModuleCount = 0, totalModuleAssignments = 0,
                        sumOfWeightedAveragesForLevels = 0, sumOfWeightedAveragesForRatios = 0;
                    fieldValueData.fieldData.forEach(function (fieldDataValue) {
                        totalModuleCount = fieldDataValue.moduleCount + totalModuleCount;
                        totalModuleAssignments = fieldDataValue.moduleAssignmentCount + totalModuleAssignments;
                        sumOfWeightedAveragesForLevels = (fieldDataValue.averageCompletionPercentage * fieldDataValue.moduleAssignmentCount) + sumOfWeightedAveragesForLevels;
                        sumOfWeightedAveragesForRatios = fieldDataValue.averageCompletionRatio + sumOfWeightedAveragesForRatios;
                    })
                    var userFieldColumnHeader = {
                            key: "fieldValue",
                            name: fieldValueData.fieldName,
                            cls: "col-sm-3 col-xs-3 align-left",
                            sortable: true,
                            searchable: false,
                            filterable: false,
                            type: 2,
                            isClickable: function(){
                              return true
                            },
                            onClick: function(data){
                              config.onDrilldown(data.fieldValue)
                            }
                        },
                        fieldValueColumnHeader = {
                            key: fieldValueData.fieldName,
                            name: fieldValueData.fieldName,
                            cls: "col-sm-3 col-xs-3",
                            sortable: false,
                            searchable: false,
                            filterable: false,
                            type: 1,
                            renderer: function (data) {
                                return data[fieldValueData.fieldName];
                            }
                        },
                        FieldColumnHeaders = columnHeaders.slice();
                    FieldColumnHeaders.splice(0, 0, userFieldColumnHeader);

                    analyticsForFieldData = {
                        "totalModuleCount": totalModuleCount,
                        "totalModuleAssignments": totalModuleAssignments,
                        "averageCompletionRatio": (totalModuleAssignments !== 0 ? sumOfWeightedAveragesForRatios / totalModuleAssignments : 0),
                        "averageCompletionPercentage": (totalModuleCount !== 0 ? sumOfWeightedAveragesForLevels / totalModuleAssignments : 0),
                        "totalUserCount": fieldValueData.fieldData.length,
                        "columnData": drilldownTableHeaders,
                        "associatedManagerLevel": fieldValueData.fieldData.associatedManagerLevel,
                        "fieldValue": fieldValue,
                        "id": index
                    }
                    fieldValueData = Object.assign(fieldValueData, analyticsForFieldData)
                    fieldAnalyticsForColumns.columnData = FieldColumnHeaders;
                    fieldAnalyticsForColumns.rowData.push(fieldValueData);
                    fieldAnalyticsForColumns.fieldValue = fieldValue
                    fieldAnalyticsForColumns.fieldName = fieldValueData.fieldName
                }, this)
                mainTableAnalyticsInfo.push(fieldAnalyticsForColumns);
            });

            return {
                "analyticsDrilldownInfo": drilldownAnalyticsByUDF,
                "analyticsInfo": mainTableAnalyticsInfo,
                "currentUDFselected": mainTableAnalyticsInfo[0]
            }
        },

        getRowsForTheTable: function (value) {
            var customRows = [];

            value.forEach(function (user, index) {
                var customObject = {};
                customObject.userName = user.userName;
                customObject.id = index;
                customObject.userId = user.userId;
                customObject.averageCompletionPercentage = user.averageCompletionPercentage;
                customObject.averageCompletionRatio = user.completionRatio;
                customObject.moduleAssignmentCount = user.moduleAssignmentCount;
                customObject.moduleCount = user.moduleCount;
                customObject.skillCount = user.skillCount;
                customObject.associatedManagerLevel = user.associatedManagerLevel;
                if(this.isJourneyView){
                    customObject.journeyStartDate = user.journeyStartDate;
                    customObject.journeyDuration = user.journeyDuration;
                    customObject.journeyModules = user.journeyModules;
                }
                user.userDefinedFields.forEach(function (field) {
                    customObject[field.fieldName] = field.fieldValue;
                })
                customRows.push(customObject);
            }, this)

            return customRows;
        },

        getMainTableHeaders: function (config) {
            var me = this;
            var defaultColumns = [
                {
                    key: "totalUserCount",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.learnerCount"),
                    cls: "col-sm-2 col-xs-2 text-center",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "totalModuleCount",
                    name: "{0} Count".format(S.getLocaleText("common.modules")),
                    cls: "col-sm-2 col-xs-2 text-center",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER
                },
                {
                    key: "averageCompletionRatio",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatio"),
                    cls: "col-sm-2 col-xs-2",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                         animationDuration={1400} trailAccent="accent1"
                                                                         progressElementType="Circle" height={50}
                                                                         width={50} strokeWidth={10}
                                                                         value={Math.round(data.averageCompletionRatio)}
                                                                         identifier={"completionRatio-UDF-for{0}".format(data.id)}/>)
                    }
                },
                {
                    key: "averageCompletionPercentage",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionLevel"),
                    cls: "col-sm-2 col-xs-2",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                         animationDuration={1400} trailAccent="accent1"
                                                                         progressElementType="Circle" height={50}
                                                                         width={50} strokeWidth={10}
                                                                         value={Math.round(data.averageCompletionPercentage)}
                                                                         identifier={"completionLevel-UDF-for{0}".format(data.id)}/>)
                    }
                }
            ];

            return defaultColumns;
        },

        getDrilldownLevel2TableHeaders: function (config) {
            var me = this;
            var defaultColumns = [
                {
                    key: "skillName",
                    name: S.getLocaleText("common.skill"),
                    cls: "col-sm-2 col-xs-2 align-left",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "moduleName",
                    name: S.getLocaleText("common.module"),
                    cls: "col-sm-2 col-xs-2 align-left",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "moduleTypeName",
                    name: "{0} type".format(S.getLocaleText("common.module")),
                    cls: "col-sm-2 col-xs-2 align-left",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "completionLevel",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionLevel"),
                    cls: "col-sm-2 col-xs-2 align-left",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                         animationDuration={1400} trailAccent="accent1"
                                                                         progressElementType="Circle" height={50}
                                                                         width={50} strokeWidth={10}
                                                                         value={Math.round(data.completionLevel)}
                                                                         identifier={"completionRatio-UDF-for{0}".format(data.moduleId)}/>)
                    }
                },
                {
                    key: "enrolledOn",
                    name: "Enrolled On",
                    cls: "col-sm-2 col-xs-2 align-left",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.DATE
                },
                {
                    key: "completedOn",
                    name: "Completed On",
                    cls: "col-sm-2 col-xs-2 align-left",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.DATE
                }

            ];

            return defaultColumns;
        },

        getDrilldownTableHeaders: function (config) {
            var me = this, defaultColumns = [];
            if(this.isJourneyView){
                defaultColumns = [
                    {
                        key: "userName",
                        name: S.getLocaleText("analyticsView.completionRatioAnalytics.username"),
                        cls: "col-sm-2 col-xs-2",
                        sortable: false,
                        searchable: false,
                        filterable: false,
                        type: 1
                    },
                    {
                        key: "skillCount",
                        name: "Skill Count",
                        cls: "col-sm-2 col-xs-2",
                        sortable: false,
                        searchable: false,
                        filterable: false,
                        type: 1
                    },
                    {
                        key: "moduleCount",
                        name: "Modules Count",
                        cls: "col-sm-2 col-xs-2",
                        sortable: false,
                        searchable: false,
                        filterable: false,
                        type: 1,
                        renderer: function (data) {
                            return <span>{data.moduleCount}</span>;
                        }
                    },
                    {
                        key: "journeyStartDate",
                        name: "Journey Start Date",
                        cls: "col-sm-2 col-xs-2",
                        sortable: false,
                        searchable: false,
                        filterable: false,
                        type: 4,
                        renderer:function (data) {
                            return <span>{data.journeyStartDate ? moment(data.journeyStartDate).format("Do MMM, YYYY") : "-"}</span>;
                        }
                    },
                    {
                        key: "journeyDuration",
                        name: "Journey Duration",
                        cls: "col-sm-2 col-xs-2",
                        sortable: false,
                        searchable: false,
                        filterable: false,
                        type: 4,
                        renderer:function (data) {
                            return <span>{data.journeyDuration ? data.journeyDuration : "-"}</span>;
                        }
                    },
                    {
                        key: "journeyModules",
                        name: "Journey Modules",
                        cls: "col-sm-2 col-xs-2",
                        sortable: false,
                        searchable: false,
                        filterable: false,
                        type: 4,
                        renderer:function (data) {
                            return <span>{data.journeyModules ? data.journeyModules : "-"}</span>;
                        }
                    },
                    {
                        key: "completionPercentage",
                        name: "Completion Percentage",
                        cls: "col-sm-2 col-xs-2",
                        sortable: false,
                        searchable: false,
                        filterable: false,
                        type: 3,
                        renderer: function (data) {
                            return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                             animationDuration={1400} trailAccent="accent1"
                                                                             progressElementType="Circle" height={50}
                                                                             width={50} strokeWidth={10}
                                                                             value={data.completionRatio > 0 ? Math.round(data.completionRatio) : 0}
                                                                             identifier={"completionRatio-UDF-drilldown-for{0}".format(data.id)}/>)
                        }
                    }
                ];

            }
            else{
                defaultColumns = [
                    {
                        key: "userName",
                        name: S.getLocaleText("analyticsView.completionRatioAnalytics.username"),
                        cls: "col-sm-3 col-xs-3 align-left half-string-column",
                        sortable: true,
                        searchable: false,
                        filterable: false,
                        type: Skilltron.model.ColumnType.STRING,
                        isClickable: function(){
                          return true
                        },
                        onClick: function(data){
                          config.onDrilldownLevel2(data)
                        }
                    },
                    {
                        key: "moduleCount",
                        name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleCount"),
                        cls: "col-sm-3 col-xs-3 text-center",
                        sortable: true,
                        searchable: false,
                        filterable: false,
                        type: Skilltron.model.ColumnType.NUMBER
                    },
                    {
                        key: "averageCompletionRatio",
                        name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatio"),
                        cls: "col-sm-3 col-xs-3 text-center half-string-column",
                        sortable: true,
                        searchable: false,
                        filterable: false,
                        type: Skilltron.model.ColumnType.STRING,
                        renderer: function (data) {
                            return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                             animationDuration={1400} trailAccent="accent1"
                                                                             progressElementType="Circle" height={50}
                                                                             width={50} strokeWidth={10}
                                                                             value={data.moduleAssignmentCount > 0 ? Math.round(data.averageCompletionRatio / data.moduleAssignmentCount) : 0}
                                                                             identifier={"completionRatio-UDF-drilldown-for{0}".format(data.id)}/>)
                        }
                    },
                    {
                        key: "averageCompletionPercentage",
                        name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionLevel"),
                        cls: "col-sm-3 col-xs-3 text-center half-string-column",
                        sortable: true,
                        searchable: false,
                        filterable: false,
                        type: Skilltron.model.ColumnType.STRING,
                        renderer: function (data) {
                            return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                             animationDuration={1400} trailAccent="accent1"
                                                                             progressElementType="Circle" height={50}
                                                                             width={50} strokeWidth={10}
                                                                             value={Math.round(data.averageCompletionPercentage)}
                                                                             identifier={"completionLevel-UDF-drilldown-for{0}".format(data.id)}/>)
                        }
                    }
                ];
            }
            return defaultColumns;
        }
    });
    return UDFModuleConpletionMetricsModelClass;
})();

module.exports = Skilltron.activity.model.UDFModuleConpletionMetricsModel;
