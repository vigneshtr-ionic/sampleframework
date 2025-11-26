Utils.namespace("Skilltron.activity.model");

Skilltron.activity.model.ModuleCompletionMetricsModel = (function () {
    var ModuleCompletionMetricsModelClass = function (config) {
        config = config || {};

        this.parsedAnalyticsResponse = this.parseAnalyticsResponse(config);
        this.completionLevelsByModuleType = this.calcCompletionLevelsByModuleType();
        this.completionRatiosByModuleType = this.calcCompletionRatiosByModuleType();
        this.completionLevelBreakdownsByModuleType = this.calcCompletionLevelBreakdownsByModuleType();
    };

    Utils.extend(ModuleCompletionMetricsModelClass.prototype, {
        getCompletionLevelsByModuleType: function () {
            return this.completionLevelsByModuleType;
        },

        getCompletionRatiosByModuleType: function () {
            return this.completionRatiosByModuleType;
        },

        getCompletionLevelBreakdownsByModuleType: function () {
            return this.completionLevelBreakdownsByModuleType;
        },

        calcCompletionLevelBreakdownsByModuleType: function () {
            var funnelBreakdowns = this.parsedAnalyticsResponse , analyticsInfo = [];
            var columnLabels = [];

            Object.keys(funnelBreakdowns.completionBreakdownsForFunnels).forEach(function(category){
                var categoryBreakdown = funnelBreakdowns.completionBreakdownsForFunnels[category]
                var moduleTypes = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
                funnelBreakdowns.moduleInfo.forEach(function(moduleType){
                  if(columnLabels.length !== funnelBreakdowns.moduleInfo.length){
                    var currentModuletype = moduleTypes.find(function(type){return type.moduleType === moduleType.moduleType});
                    columnLabels.push({
                        "labelName" : moduleType.moduleTypeName.length === 0 ? currentModuletype.typeName : moduleType.moduleTypeName,
                        "moocPartnerId" : moduleType.moocPartnerId,
                        "aggregatorId" : moduleType.aggregatorId,
                        "moduleType" : moduleType.moduleType,
                        "moduleCount" : moduleType.count,
                        "enrolledModuleCount" : moduleType.enrolledCount
                    });
                  }
                    categoryBreakdown.forEach(function(modulebyType){
                        if(moduleType.moduleType === modulebyType.moduleType && moduleType.moocPartnerId === modulebyType.moocPartnerId){
                            var columnInfo = {
                                rowId : modulebyType.moduleType,
                                aggregatorId : moduleType.aggregatorId,
                                cellValue : modulebyType.moduleAssignments,
                                cellFullValue : moduleType.totalModuleAssignments,
                                param1: moduleType.moduleType,
                                param2: Number(category.substr(category.length -1)), // gets the breakdown category for getting the drilldown detail
                                param3: modulebyType.moduleAssignments
                            }
                            Object.assign(modulebyType , columnInfo);
                        }
                    });
                });

            });

            return {"analyticsInfo" : funnelBreakdowns.completionBreakdownsForFunnels,
                "columnLabels" : columnLabels};

        },

        calcCompletionRatiosByModuleType: function () {
            var analyticsInfo = [];
            var moduleTypes = Skilltron.model.skill.SkillModule.ModuleTypes;
            Object.keys(this.moduleInfo).forEach(function(moduleType){
                var moduleType = this.moduleInfo[moduleType];
                analyticsInfo.push({
                    circleValue : isNaN(moduleType.averageCompletionRatio) ? 0 : moduleType.averageCompletionRatio,
                    count : moduleType.count,
                    enrolledCount : moduleType.enrolledCount,
                    moduleType : moduleType.moduleType,
                    groupedModuleType : moduleType.moduleType === moduleTypes.SELFPACED && moduleType.moocPartnerId > 0 
                        ? moduleTypes.MOOC 
                        : moduleType.moduleType,
                    moocPartnerId : moduleType.moocPartnerId,
                    circleLabelValue : moduleType.moduleTypeName,
                    aggregatorId: moduleType.aggregatorId,
                    aggregatorName: moduleType.aggregatorName,
                })
            }, this);

            var analyticsInfoByModuleType = analyticsInfo.groupBy(function (item) {
                return item.groupedModuleType;
            });

            return ({
                "analyticsInfo" : analyticsInfoByModuleType,
                "overallCompletionRatio" : this.parsedAnalyticsResponse.overallCompletionRatio,
                "totalModuleCount" : this.parsedAnalyticsResponse.totalModuleCount
            });
        },

        calcCompletionLevelsByModuleType: function () {
            var analyticsInfo = [];
            Object.keys(this.moduleInfo).forEach(function(moduleType){
                var moduleType = this.moduleInfo[moduleType];
                analyticsInfo.push({
                    circleValue : moduleType.averageCompletionPercentage,
                    count : moduleType.count,
                    enrolledCount : moduleType.enrolledCount,
                    moduleType : moduleType.moduleType,
                    moocPartnerId : moduleType.moocPartnerId,
                    circleLabelValue : moduleType.moduleTypeName
                })
            }, this);

            var analyticsInfoByModuleType = analyticsInfo.groupBy(function (item) {
                return item.moduleType;
            });


            return ({
                "analyticsInfo" : analyticsInfoByModuleType,
                "overallCompletionLevel" : this.parsedAnalyticsResponse.overallCompletionLevel,
                "totalModuleCount" : this.parsedAnalyticsResponse.totalModuleCount
            });
        },

        getModuleTypeCount: function (config,moduleType , moocPartnerId) {
            for (var i = 0; i < config.modulesCountByType.length; i++) {
                if (config.modulesCountByType[i].moduleType === moduleType && config.modulesCountByType[i].moocPartnerId === moocPartnerId) {
                    return config.modulesCountByType[i].count;
                }
            }
        },
        parseAnalyticsResponse: function (config) {
            var moduleData = [], moduleTypesAndNames = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
            var moduleDatasWithType = {}, totalModuleAssignments = 0, overallCompletionLevel = 0,
                overallCompletionRatio = 0, sumOfOverallCompletionLevel = 0, sumOfOverallCompletionRatio = 0, totalModuleAssignmentCount = 0, totalModuleCount = 0;

            for (var category in config.completionLevelSummary) {
                var modulesForCategory = config.completionLevelSummary[category];
                for (var i = 0 ; i < modulesForCategory.length; i++){
                    var moduleObj = modulesForCategory[i],
                    moduleBreakdownName = "{0}-{1}".format(moduleObj.moduleType , moduleObj.moocPartnerId);
                    if (!moduleDatasWithType[moduleBreakdownName]) {
                        moduleDatasWithType[moduleBreakdownName] = {
                            totalModuleAssignments: 0,
                            sumOfWeightedAverage: 0,
                            completedModuleWeightedAverage: 0
                        };
                    }
                    moduleDatasWithType[moduleBreakdownName]["totalModuleAssignments"] += moduleObj.moduleAssignments; //total module assignments for each module type
                    moduleDatasWithType[moduleBreakdownName]["sumOfWeightedAverage"] += moduleObj.moduleAssignments * moduleObj.weightedAverage; // calculation sum of products for each module type
                    if (category == 'category3') { // completed module sum of products
                        moduleDatasWithType[moduleBreakdownName]["completedModuleWeightedAverage"] += moduleObj.moduleAssignments * moduleObj.weightedAverage;
                    }
                }
            }

            for (var i = 0; i < config.modulesCountByType.length; i++) {
                var currentModule = moduleDatasWithType["{0}-{0}".format(config.modulesCountByType[i].moduleType , config.modulesCountByType[i].moocPartnerId)];
                var averageCompletionPercentage = 0, averageCompletionRatio = 0;
                var moduleCount = this.getModuleTypeCount(config, config.modulesCountByType[i].moduleType , config.modulesCountByType[i].moocPartnerId);
                if(currentModule.totalModuleAssignments > 0){
                     averageCompletionPercentage = Math.round( currentModule.sumOfWeightedAverage / currentModule.totalModuleAssignments);
                     averageCompletionRatio = Math.round(currentModule.completedModuleWeightedAverage / currentModule.totalModuleAssignments);
                }
                var moduleTypeName = config.modulesCountByType[i].moocCourseProviderName === null
                                        ? (moduleTypesAndNames.find(function(moduleType){ return moduleType.moduleType === config.modulesCountByType[i].moduleType })).typeName
                                        : config.modulesCountByType[i].moocCourseProviderName ;
                moduleData.push({
                    averageCompletionRatio: averageCompletionRatio,
                    averageCompletionPercentage: averageCompletionPercentage,
                    completedWeightedAverage: currentModule.completedModuleWeightedAverage,
                    sumOfWeightedAverages: currentModule.sumOfWeightedAverage,
                    totalModuleAssignments: currentModule.totalModuleAssignments,
                    moocPartnerId: config.modulesCountByType[i].moocPartnerId,
                    count: moduleCount,
                    moduleType: config.modulesCountByType[i].moduleType,
                    enrolledCount: config.modulesCountByType[i].enrolledCount,
                    moduleTypeName: moduleTypeName,
                    aggregatorId: config.modulesCountByType[i].aggregatorId,
                    aggregatorName: config.modulesCountByType[i].aggregatorName
                });
                sumOfOverallCompletionLevel += averageCompletionPercentage * currentModule.totalModuleAssignments;
                sumOfOverallCompletionRatio += averageCompletionRatio * currentModule.totalModuleAssignments;
                totalModuleCount += moduleCount;
                totalModuleAssignments += currentModule.totalModuleAssignments;
            }
            this.moduleInfo = moduleData;
            return ({
                "completionBreakdownsForFunnels": config.completionLevelSummary,
                "overallCompletionLevel": totalModuleAssignments > 0 ? Math.round(sumOfOverallCompletionLevel / totalModuleAssignments) : 0,
                "overallCompletionRatio": totalModuleAssignments > 0  ?  Math.round(sumOfOverallCompletionRatio / totalModuleAssignments) : 0,
                "moduleInfo": moduleData,
                "totalModuleCount": totalModuleCount
            })

        }
    });
    return ModuleCompletionMetricsModelClass;
})();

module.exports = Skilltron.activity.model.ModuleCompletionMetricsModel;
