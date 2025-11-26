const { VersionFilterTypes } = require('../../../views/versioning/enum/VersionFilterTypes');

Utils.namespace("Skilltron.activity.model");

Skilltron.activity.model.CompletionFunnelsDrilldownModel = (function () {
    var CompletionFunnelsDrilldownModelClass = function (config) {
        config = config || {};

        this.drilldownInfo = this.drillDownResponse(config);
    };

    Utils.extend(CompletionFunnelsDrilldownModelClass.prototype, {
        getCompletionFunnelDrilldownData: function () {
            return this.drilldownInfo;
        },

        drillDownResponse: function (config) {
          var columnHeaders = this.getTableHeaders(config),
          columnRows = this.getRowsForTheTable(config.drilldownFunnelViewInfo);

          return {"columnHeaders" : columnHeaders, "columnRows" : columnRows}
        },

        getRowsForTheTable: function(value) {
          var customRows = [];

          value.forEach(function(user , index){
            var customObject = {};
            customObject.userName = user.userName;
            customObject.moduleName = user.moduleName;
            customObject.id = index;
            customObject.completionLevel = user.completionLevel;
            user.userDefinedFields.forEach(function(field){
              customObject[field.fieldName] = field.fieldValue;
            })
            customRows.push(customObject);
          })


          return customRows;
        },

        getTableHeaders: function(value){
          var me = this;
          var defaultColumns = [
            {
              key: "userName",
              name: S.getLocaleText("analyticsView.completionRatioAnalytics.username"),
              cls: "col-sm-2 col-xs-2",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
              renderer: function(data) {
                return <div className="text-left">{data.userName}</div>;
              }
            },
            {
              key: "moduleName",
              name: S.getLocaleText("common.module"),
              cls: "col-sm-2 col-xs-2",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING,
              renderer: function(data) {
                return data.moduleName;
              }
            },
            {
              key: "completionLevel",
              name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionLevel"),
              cls: "col-sm-2 col-xs-2",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
              renderer: function(data) {
                return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true} animationDuration={1400} trailAccent="accent1" progressElementType="Circle" height={50} width={50} strokeWidth={10} value={Math.round(data.completionLevel)} identifier={"completionLevel-funnel-drilldown-for{0}".format(data.id)}/>)
              }
            }
          ];


          value.drilldownFunnelViewInfo[0].userDefinedFields.forEach(function(field , index){
            defaultColumns.push({
              key: field.fieldName,
              name: field.fieldName,
              cls: "col-sm-2 col-xs-2",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
              renderer: function(data) {
                return data[field.fieldName];
              }
            })
          })


          return defaultColumns;
        }
    });

    //// STATIC METHOD

    CompletionFunnelsDrilldownModelClass.getModuleAnalyticsQueryString = function (params, userSelectedValues) {
        var params = Utils.extend({}, params), udfString;
        var isUserSelectedFields = userSelectedValues.length > 0;
        if (isUserSelectedFields) {
            var udfSelectedDatas = [];
            userSelectedValues.forEach(function(data){
                data["userName"] = data["userId"] ? data["userId"] : data["userName"];
                delete data["userId"];
                if(data?.teamFilters?.length)
                {
                  data.teamFilterIds = data.teamFilters;
                  delete data.teamFilters;
                }
                if(data?.versionFilterNumbers?.length){
                  data.fetchLatestVersions = data?.versionFilterNumbers?.some(version => version === VersionFilterTypes.LATEST_VERSIONS);
                  data.versionFilterNumbers = data?.versionFilterNumbers?.filter(version => version > VersionFilterTypes.LATEST_VERSIONS);
                }
                if(!data?.moduleTypeValue && data?.moduleTypeValue != 0 && !data?.fyPeriodType) {
                  udfSelectedDatas.push(Skilltron.app.AppHelper.getJoinQueryString(data));
                }
            }, this);
            udfString = udfSelectedDatas.join('&');
        }
        var queryString = Skilltron.app.AppHelper.getJoinQueryString(params);
        return isUserSelectedFields ? [queryString, udfString].join('&') : queryString;
    };

    CompletionFunnelsDrilldownModelClass.getUserFilteredValues = function (selections, udfSelectedValues) {
        var userFilteredValues = {"udfSelectedValues": udfSelectedValues};
        if (selections.fromTimePeriod || selections.toTimePeriod) {
            var timePeriodValues = {
                "fromTimePeriod": selections.fromTimePeriod,
                "toTimePeriod": selections.toTimePeriod
            };
            userFilteredValues.timePeriodValues = timePeriodValues;
            if(selections.datePeriodType){
              userFilteredValues.datePeriodType = selections.datePeriodType;
            }
        }
        if(selections.moduleTypeValue !== null) {
          userFilteredValues.moduleTypeValue = selections.moduleTypeValue;
        }
        if(selections.fyPeriodType !== null) {
          userFilteredValues.fyPeriodType = selections.fyPeriodType;
        }
        if(selections.teamFilters){
          userFilteredValues.teamFilters = selections.teamFilters;
        }
        if(selections.userStatus){
          userFilteredValues.userStatus = selections.userStatus;
        }
        return userFilteredValues;
    };

    CompletionFunnelsDrilldownModelClass.getInitialCombinedSelectedValues = function (maxInitialValues) {
        var userCombinedSelectedValues = [];
        for (var i = 0; i < maxInitialValues; i++) {
            userCombinedSelectedValues.push({
                userFilteredValues: {udfSelectedValues: []},
                userSelectedValues: []
            });
        }
        return userCombinedSelectedValues;
    };

    CompletionFunnelsDrilldownModelClass.getUserSelectedValuesWithTimePeriod = function (userSelectedValues) {
        return userSelectedValues.filter(function(data){
            return data.fieldId || data.fromTimePeriod || data.toTimePeriod  || data.datePeriodType || data.teamFilters || data.teamFilterIds || data;
        }).map(data => {
          if(data.fieldValuesWithNames) {
            return {
              fieldId: data.fieldId,
              fieldValue: data.fieldValue,
            }
          }
          return data;
        });
    };

    return CompletionFunnelsDrilldownModelClass;
})();

module.exports = Skilltron.activity.model.CompletionFunnelsDrilldownModel;
