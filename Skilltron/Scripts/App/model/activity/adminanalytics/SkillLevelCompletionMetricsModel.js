Utils.namespace("Skilltron.activity.model");

Skilltron.activity.model.SkillLevelCompletionMetricsModel = (function () {
    var SkillLevelCompletionMetricsModelClass = function (config) {
        config = config || {};

        this.tableData = this.parsedResponse(config);
    };

    Utils.extend(SkillLevelCompletionMetricsModelClass.prototype, {
        getSkillLevelCompletionMetrics: function () {
            return this.tableData;
        },
        parsedResponse: function (config) {
          /*var columnHeaders = this.getTableHeaders(config.completionRatioByPrograms),
          columnRows = this.getRowsForTheTable(config.completionRatioByPrograms);
          return {"columnHeaders" : columnHeaders, "columnRows" : columnRows}*/



          var analyticsForProgramInfo = this.getAnalyticsbyProgramInfo(config.completionRatioByPrograms),
          mainTableHeaders = this.getMainTableHeaders(config),
          mainTableRows = this.getRowsForTheMainTable(analyticsForProgramInfo.analyticsByProgramInfo);
          drillDownTableData = analyticsForProgramInfo.analyticsDrilldownByProgramInfo;
          drillDownTableHeaders = this.getDrillDownTableHeaders(config)

          return({"mainTableHeaders" : mainTableHeaders ,
                  "mainTableRows" : mainTableRows ,
                  "drillDownTableData" : drillDownTableData ,
                  "drillDownTableHeaders" : drillDownTableHeaders,
                    "allProgramsData":config.completionRatioByPrograms})
        },

        getAnalyticsbyProgramInfo: function(config) {

          var programInfo = [] ,
          groupedByProgramName = config.reduce(function (r, a) {
                  r[a.programName] = r[a.programName] || {"skills" : [] , "programId" : a.programId};
                  r[a.programName].skills.push(a);
                  return r;
              }, Object.create(null));


            Object.keys(groupedByProgramName).forEach(function(program){
              var programData = groupedByProgramName[program];
              var totalModuleCount = 0 , sumOfWeightedAveragesForLevels = 0,
              totalModuleAssignments = 0 , sumOfWeightedAveragesForRatios = 0,
              averageCompletionRatio , averageCompletionLevel, totalCompletedAudiences = 0 ;
              programData.skills.forEach(function(skill){
                totalModuleCount = totalModuleCount + skill.modulesCount;
                sumOfWeightedAveragesForLevels = sumOfWeightedAveragesForLevels + (skill.moduleAudiencesCount * skill.averageCompletionPercentage);
                totalModuleAssignments = totalModuleAssignments + skill.moduleAudiencesCount;
                sumOfWeightedAveragesForRatios += skill.completionRatio;
                totalCompletedAudiences += skill.completedAudiencesCount;
              });
              averageCompletionRatio = totalModuleAssignments !== 0 ?  Math.round(sumOfWeightedAveragesForRatios/totalModuleAssignments) : 0 ;
              averageCompletionLevel = totalModuleCount !== 0 ?  Math.round(sumOfWeightedAveragesForLevels/totalModuleAssignments) : 0 ;

              programInfo.push({
                programName: program,
                id : programData.programId,
                averageCompletionRatio : averageCompletionRatio,
                averageCompletionLevel : averageCompletionLevel,
                moduleCount : totalModuleCount,
                totalModuleAssignments : totalModuleAssignments
              })

            });

            return({
              analyticsByProgramInfo : programInfo,
              analyticsDrilldownByProgramInfo : groupedByProgramName
            })

        },

        getRowsForTheMainTable: function(value) {
          var customRows = [];
          value.forEach(function(user){
            var customObject = {};
            customObject.programName = user.programName;
            customObject.modulesCount = user.moduleCount;
            customObject.totalModuleAssignments = user.totalModuleAssignments;
            customObject.averageCompletionRatio = user.averageCompletionRatio;
            customObject.averageCompletionLevel = user.averageCompletionLevel;
            customObject.id = user.id;
            customRows.push(customObject);
          });

          return customRows;
        },

        getMainTableHeaders: function(config){
          var defaultColumns = [
            {
              key: "programName",
              name: S.getLocaleText("common.conditionalProgram"),
              cls: "col-sm-3 col-xs-3 ",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING,
              isClickable: function(){
                return true;
              },
              onClick: function(data){
                config.onDrilldown(data.programName, data.id);
              }
            },
            {
              key: "modulesCount",
              name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleCount"),
              cls: "col-sm-3 col-xs-3 text-center",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
              renderer: function(data) {
                return data.modulesCount;
              }
            },
            {
              key: "averageCompletionRatio",
              name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatio"),
              cls: "col-sm-3 col-xs-3",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
              renderer: function(data) {
                  return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true} animationDuration={1400} trailAccent="accent1" progressElementType="Circle" height={50} width={50} strokeWidth={10}  value={Math.round(data.averageCompletionRatio)} identifier={"completionRatio-for{0}-{1}".format(data.id, data.moduleId)}/>)
              }
            }
          ];


          return defaultColumns;
        },

        getDrilldownLevel2TableHeaders: function (config) {
            var defaultColumns = [
                {
                  key: "userFullName",
                  name: S.getLocaleText("common.userFullName"),
                  cls: "",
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
                    cls: "half-string-column",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "moduleName",
                    name: S.getLocaleText("common.module"),
                    cls: "",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "moduleTypeName",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleTypeLabel"),
                    cls: "half-string-column",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "completionLevel",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionLevel"),
                    cls: "align-left half-string-column",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                         animationDuration={1400} trailAccent="accent1"
                                                                         progressElementType="Circle" height={50}
                                                                         width={50} strokeWidth={10}
                                                                         value={Math.round(data.completionLevel)}
                                                                         identifier={"completionRatio-UDF-for-{0}-{1}".format(data.id , data.moduleId)}/>)
                    }
                },
                {
                    key: "enrolledOn",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.enrolledOnLabel"),
                    cls: "align-left",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.DATE
                },
                {
                    key: "completedOn",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.completedOnLabel"),
                    cls: "align-left",
                    sortable: true,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.DATE
                }
            ];

            return defaultColumns;
        },

        getDrillDownTableHeaders: function(config){
          var defaultColumns = [
            {
              key: "skillName",
              name: S.getLocaleText("common.conditionalSkill"),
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
              key: "modulesCount",
              name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleCount"),
              cls: "col-sm-2 col-xs-2 text-center",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
            },
            {
              key: "learnersCount",
              name: S.getLocaleText("analyticsView.completionRatioAnalytics.learnerCount"),
              cls: "col-sm-3 col-xs-3 text-center",
              sortable: true,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.NUMBER,
            },
            {
              key: "completionRatio",
              name: S.getLocaleText("analyticsView.completionRatioAnalytics.CompletionRatio"),
              cls: "col-sm-2 col-xs-2 half-string-column",
              sortable: true ,
              searchable: false,
              filterable: false,
              type: Skilltron.model.ColumnType.STRING,
              renderer: function(data) {
                return (<SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true} animationDuration={1400} trailAccent="accent1" progressElementType="Circle" height={50} width={50} strokeWidth={10}  value={data.completionRatio} identifier={"completionRatio-for-{0}-{1}-{2}".format(data.skillId , data.programId , data.moduleAudiencesCount)}/>)
              }
            }
          ];


          return defaultColumns;
        }

    });
    return SkillLevelCompletionMetricsModelClass;
})();

module.exports = Skilltron.activity.model.SkillLevelCompletionMetricsModel;
