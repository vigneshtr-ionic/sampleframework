Utils.namespace("Skilltron.model.admin");

Skilltron.model.admin.ContentEngagementAnalyticsDrilldownModel = (function () {
    var ContentEngagementAnalyticsDrilldownClass = function(config){
        config = config || {};
        this.moduleType = config.moduleType || 1;
        this.moduleData = config.moduleData || [];
    };

    Utils.extend(ContentEngagementAnalyticsDrilldownClass.prototype, {
        getRowsAndColumnsForDrillDownTable : function(){
            var customRows = [] , moduleInfo = Skilltron.model.skill.SkillModule.ModuleTypes;
            for (var index = 0; index < this.moduleData.length; index++) {
              var customObject = {},
                userDefinedFields , userDefinedColumns = [];
              customObject.identifier = index;
              customObject.userName = this.moduleData[index].userName;
              customObject.moduleName = this.moduleData[index].moduleName;
              customObject.skillName = this.moduleData[index].skillName;
              customObject.completionPercentage = this.moduleData[index].completionPercentage;
              customObject.userFullName = this.moduleData[index].userFullName;
              switch (this.moduleType) {
                  case moduleInfo.CLASSROOM:
                  case moduleInfo.SELFPACED:
                      customObject.activityName = this.moduleData[index].activityName;
                      customObject.programName = this.moduleData[index].programName;
                      customObject.isComplete = this.moduleData[index].isComplete;
                      customObject.accessedOn = moment(this.moduleData[index].accessedOn).format('MMM D, YYYY [at] h:mm A');
                      customObject.completedOn = this.moduleData[index].completedOn === null ? 0 : this.moduleData[index].completedOn;
                      break;
                  case moduleInfo.LIVE:
                      customObject.timeSpent = this.moduleData[index].timeSpent;
                      customObject.isComplete = this.moduleData[index].isComplete;
                      break;
                  case moduleInfo.MOOC:
                      customObject.partnerName = this.moduleData[index].partnerName;
                      customObject.numberOfModules = this.moduleData[index].numberOfModules;
                      customObject.programName = this.moduleData[index].programName;
                      customObject.moduleId = this.moduleData[index].moduleId;
                      customObject.isComplete = this.moduleData[index].isComplete;
                      break;
              }
              userDefinedFields = this.moduleData[index].userDefinedFields;
              userDefinedFields.forEach(function(field){
                  customObject[field.fieldName] = field.fieldValue;
                  userDefinedColumns.push(field.fieldName)
              })
              customRows.push(customObject);
            }
            var tableColumns = this.getColumnsDrillDownTable(userDefinedColumns , this.moduleType)
            return {tableRows : customRows, tableColumns : tableColumns};
        },
        getDefaultDrilldownColumns: function(){
            var defaultColumns = [
              {
                  key: "userFullName",
                  name: S.getLocaleText("common.userFullName"),
                  cls: "col-sm-3 col-xs-4 live-classes-ctr text-left half-string-column",
                  sortable: true,
                  searchable: false,
                  filterable: false,
                  type: Skilltron.model.ColumnType.STRING,
                  renderer: function (data) {
                    return Skilltron.app.AppHelper.toTitleCase(data.userFullName)
                }
              },
              {
                  key: "userName",
                  name: S.getLocaleText("common.userName"),
                  cls: "col-sm-3 col-xs-4 live-classes-ctr text-left half-string-column",
                  sortable: true,
                  searchable: false,
                  filterable: false,
                  type: Skilltron.model.ColumnType.STRING
              },
              {
                  key: "moduleName",
                  name: S.getLocaleText("common.module"),
                  cls: "col-sm-3 col-xs-4 live-classes-ctr text-left half-string-column",
                  sortable: false,
                  searchable: false,
                  filterable: false,
                  type: Skilltron.model.ColumnType.STRING
              },
              {
                  key: "skillName",
                  name: S.getLocaleText("common.skill"),
                  cls: "col-sm-3 col-xs-4 live-classes-ctr text-left half-string-column",
                  sortable: false,
                  searchable: false,
                  filterable: false,
                  type: Skilltron.model.ColumnType.STRING
              }
            ];

            return defaultColumns;
        },

        getColumnsDrillDownTable: function(userDefinedColumns , moduleType){
                var moduleInfo = Skilltron.model.skill.SkillModule.ModuleTypes , columns = [] , endColumns = [] , startColumns = [] , defaultColumns = this.getDefaultDrilldownColumns() , me = this;

                switch (moduleType) {
                    case (moduleInfo.CLASSROOM):
                    case (moduleInfo.SELFPACED):
                        var startColumn = {
                              key: "activityName",
                              name: S.getLocaleText("common.activity"),
                              cls: "col-sm-2 col-xs-4 live-classes-ctr text-left half-string-column",
                              sortable: false,
                              searchable: false,
                              filterable: false,
                              type: Skilltron.model.ColumnType.STRING
                            };
                        endColumns = [
                            {
                                key: "programName",
                                name: S.getLocaleText("common.program"),
                                cls: "col-sm-2 col-xs-3 live-classes-ctr text-center half-string-column",
                                sortable: false,
                                searchable: false,
                                filterable: false,
                                type: Skilltron.model.ColumnType.STRING
                            },
                            {
                                key: "accessedOn",
                                name: S.getLocaleText("common.accessedOn"),
                                cls: "col-sm-2 col-xs-3 live-classes-ctr text-center",
                                sortable: false,
                                searchable: false,
                                filterable: false,
                                type: Skilltron.model.ColumnType.STRING
                            },
                            {
                                key: "completedOn",
                                name: S.getLocaleText("analyticsView.contentEngagementAnalytics.completedOnLabel"),
                                cls: "col-sm-1 col-xs-1 student-name-ctr course-name-ctr row-padding completed-status text-center",
                                sortable: true,
                                searchable: false,
                                filterable: false,
                                type: Skilltron.model.ColumnType.COMPLETION_INDICATOR,
                                assessCompletionStatus: function (data) {
                                    if (data.isComplete && data.completedOn) {
                                        return 1;
                                    }
                                    else if (data.accessedOn) {
                                        return -1;
                                    } else {
                                        return 0;
                                    }
                                }
                            }
                        ];
                        defaultColumns.splice(1, 0, startColumn);
                        columns = defaultColumns.concat(endColumns);
                        break;
                    case (moduleInfo.LIVE):
                        columns = [
                            {
                              key: "timeSpent",
                              name: S.getLocaleText("analyticsView.contentEngagementAnalytics.timeSpent"),
                              cls: "col-sm-2 col-xs-4 live-classes-ctr text-left half-string-column",
                              sortable: false,
                              searchable: false,
                              filterable: false,
                              type: Skilltron.model.ColumnType.STRING,
                              renderer: function(data) {
                                return <span>{"{0} minutes".format(data.timeSpent)}</span> ;
                              }
                            },
                            {
                                key: "isComplete",
                                name: S.getLocaleText("analyticsView.contentEngagementAnalytics.isComplete"),
                                cls: "col-sm-2 col-xs-3 live-classes-ctr text-center half-string-column",
                                sortable: false,
                                searchable: false,
                                filterable: false,
                                type: Skilltron.model.ColumnType.STRING,
                                renderer: function(data) {
                                  var iconCls = data.isComplete ? "icon-correct" : "icon-wrong";
                                  return <AppIcon ctrCls={iconCls} iconCls={iconCls} />;
                                }
                            }
                        ];
                        columns = defaultColumns.concat(columns);
                        break;
                    case (moduleInfo.MOOC):
                        columns = [
                            {
                              key: "programName",
                              name: S.getLocaleText("common.program"),
                              cls: "col-sm-2 col-xs-4 live-classes-ctr text-left half-string-column",
                              sortable: false,
                              searchable: false,
                              filterable: false,
                              type: Skilltron.model.ColumnType.STRING
                            },
                            {
                                key: "completionPercentage",
                                name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatio"),
                                cls: "col-sm-2 col-xs-3 live-classes-ctr progress-circle-ctr half-string-column",
                                sortable: false,
                                searchable: false,
                                filterable: false,
                                type: Skilltron.model.ColumnType.STRING,
                                emptyText: "-",
                                renderer: function(data) {
                                  return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true} animationDuration={1400} trailAccent="accent1" progressElementType="Circle" value={data.completionPercentage} identifier={"progress-display-for-activity-{0}-{1}".format(data.identifier , data.moduleId)} height={40} width={40} strokeWidth={8} />);
                                }
                            }
                        ];
                        columns = defaultColumns.concat(columns);
                        break;
                    }

              if (userDefinedColumns) {
                  userDefinedColumns.forEach(function(fieldName){
                      columns.push({
                          key: fieldName,
                          name: fieldName,
                          cls: "col-sm-2 col-xs-3 live-classes-ctr text-center half-string-column",
                          sortable: false,
                          searchable: false,
                          filterable: false,
                          type: Skilltron.model.ColumnType.STRING,
                          renderer: function(data) {
                              return <span>{data[fieldName] === "" ? "-" : data[fieldName]}</span>;
                          }
                      })
                  })
              }

              return columns;

        }
    });

    return ContentEngagementAnalyticsDrilldownClass;
})();

module.exports = Skilltron.model.ContentEngagementAnalyticsDrilldownModel;
