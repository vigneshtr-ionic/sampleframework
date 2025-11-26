Utils.namespace("Skilltron.activity.model");

Skilltron.activity.model.ReporteesCompetencyMapModel = (function () {
    var ReporteesCompetencyMapModelClass = function (config) {
        config = config || {};

        // this.onSelectionMethod = config.onSelectionMethod;
        this.tableData = this.parsedResponse(config);
        this.tableHeader = this.getTableHeaders(config);
    };

    Utils.extend(ReporteesCompetencyMapModelClass.prototype, {
        getReporteesCompetencyMap: function () {
            return {
                tableData: this.tableData,
                tableColumns: {
                    competencies: this.tableHeader.competencyTableColumns,
                    reportees: this.tableHeader.reporteesTableColumns
                }
            };
        },

        parsedResponse: function (config) {
            var analyticsData = config.reporteesCompetencyMap.reporteesCompetencyList;

            //below two methods are better when approached using groupBy method in our helper class.
            //the below method is only applied as we need extra params like imageURL and Ids

            var reportees = analyticsData.reduce(function (r, a, index) {
                if (config.dbPointer.toLowerCase() === "mnm" || config.dbPointer.toLowerCase() === "mnmqa") {
                    if ((!a.isSelfEnrolled && ([1, 2].contains(a.programCategoryId) || a.skillName === ""))) {
                        r[a.learnerName] = r[a.learnerName] || {
                            analyticsData: [],
                            id: a.skillId,
                            skillId: a.skillId,
                            learnerId: a.learnerId,
                            imageUrl: a.learnerImageUrl
                        };
                        r[a.learnerName].analyticsData.push(a);
                    }
                }
                else {
                    r[a.learnerName] = r[a.learnerName] || {
                        analyticsData: [],
                        id: a.skillId,
                        skillId: a.skillId,
                        learnerId: a.learnerId,
                        imageUrl: a.learnerImageUrl
                    };
                    r[a.learnerName].analyticsData.push(a);
                }
                return r;
            }, {}); // {} is passed as an initial value (empty Object)
            Object.keys(reportees).forEach(function (learnerName) { // sorting
                var analyticsData = reportees[learnerName].analyticsData;

                // For Mahindra include only Role-based skills
                if (config.dbPointer.toLowerCase() === "mnm" || config.dbPointer.toLowerCase() === "mnmqa") {
                    analyticsData = analyticsData.filter(function (response) {
                        return (!response.isSelfEnrolled && ([1, 2].contains(response.programCategoryId) || response.skillName === ""));
                    });
                    if (analyticsData.length === 0) {
                        var emptySkillData = reportees[learnerName].analyticsData[0];
                        emptySkillData.skillName = "";
                        analyticsData = [emptySkillData];
                    }
                }

                reportees[learnerName].analyticsData = analyticsData.sort(function (rec1, rec2) {
                    var c1 = rec1.programCategoryId, c2 = rec2.programCategoryId;
                    var toReturn = (c1 < c2) ? -1 : (c1 > c2 ? 1 : 0);
                    if (toReturn !== 0) {
                        return toReturn;
                    }
                    else {
                        var d1 = rec1.programName, d2 = rec2.programName;
                        toReturn = d1 < d2 ? -1 : (d1 > d2 ? 1 : 0);
                        if (toReturn !== 0) {
                            return toReturn;
                        } else {
                            var e1 = rec1.skillName, e2 = rec2.skillName;
                            return e1 < e2 ? -1 : (e1 > e2 ? 1 : 0);
                        }
                    }
                });

            }, this);

            var competencies = analyticsData.reduce(function (r, a, index) {
                r[a.skillName] = r[a.skillName] || {
                    analyticsData: [],
                    skillName: a.skillName,
                    id: a.skillId,
                    learnerId: a.learnerId,
                    skillId: a.skillId,
                    imageUrl: a.skillImageUrl,
                    programCategoryId: a.programCategoryId,
                    programName: a.programName
                };
                r[a.skillName].analyticsData.push(a);
                return r;
            }, {}); // {} is passed as an initial value (empty Object)
            Object.keys(competencies).forEach(function (skillName) { // sorting
                var analyticsData = competencies[skillName].analyticsData;
                analyticsData.sort(function (rec1, rec2) {
                    return rec1.learnerName < rec2.learnerName ? -1 : (rec1.learnerName > rec2.learnerName ? 1 : 0);
                });
            });

            return {
                competencies: competencies,
                reportees: reportees,
                apiResponseForAnalytics: analyticsData
            };
        },

        getCountOfPriorityLevels:function(reporteesCompetencyMap,learnerId){
            var itemsForLearnerWithPriority=reporteesCompetencyMap.reporteesCompetencyList.filter(function(competency){ return competency.level===1 && competency.learnerId===learnerId })
            
            return itemsForLearnerWithPriority.length;
        },

        getTableHeaders: function (config) {
            var me = this;
            var programCategoriesAvailable = config.reporteesCompetencyMap.programCategories.length !== 0;
            var reporteesTableColumns = [
                {
                    key: "skillName",
                    name: S.getLocaleText("common.skill"),
                    cls: "col-sm-2 col-xs-3 half-string-column ",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "completionRatio",
                    name: "Completion Ratio",
                    cls: "{0} text-center".format(programCategoriesAvailable ? 'col-sm-2 col-xs-2 half-string-column' : 'col-sm-3 col-xs-3'),
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        var displayElement = data.completionRatio === 0 ? "-" :
                            <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400} trailAccent="accent1"
                                                                     progressElementType="Circle"
                                                                     value={data.completionRatio}
                                                                     identifier={"{0}-for-skill-{1}".format(data.learnerId, data.skillId)}
                                                                     height={50} width={50} strokeWidth={10}/>;
                        return (displayElement);
                    }
                },
                {
                    key: "level",
                    name: "Level",
                    cls: "col-sm-3 col-xs-3 level half-string-column",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        if (data.skillName === "") {
                            return "-";
                        }
                        var associatedCompetencyLevels = config.reporteesCompetencyMap.competencyLevels.filter(function (l) {
                            return l.associatedSkillId === data.skillId;
                        }); // Check and get only those competency levels for this skill                        
                        if (!associatedCompetencyLevels || associatedCompetencyLevels.length === 0) {
                            associatedCompetencyLevels = config.reporteesCompetencyMap.competencyLevels.filter(function (l) {
                                return l.associatedSkillId === 0;
                            });
                        }

                        var currentCompetency = config.reporteesCompetencyMap.competencyLevels.find(function (levelData) {
                            return levelData.level === data.level;
                        });
                        var selectionMethod = config.reporteesCompetencyMap.onSelectionMethod;               
                        return <SkilltronUI.util.CompetencyLevelMapperForLearner skillId={data.skillId}
                                                                                 userId={data.learnerId}
                                                                                 onSelection={selectionMethod}
                                                                                 competencyLevel={currentCompetency}
                                                                                 competencyLevels={associatedCompetencyLevels}
                                                                                 dbPointer={config.dbPointer}
                                                                                 priorityCount={me.getCountOfPriorityLevels(config.reporteesCompetencyMap,data.learnerId)}
                                                                                 />;
                    }
                },
                {
                    key: "modulesCount",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleCount"),
                    cls: "{0} text-center".format(programCategoriesAvailable ? 'col-sm-1 col-xs-2' : 'col-sm-3 col-xs-3'),
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        var displayElement = data.modulesCount === 0 ? "-" : data.modulesCount;
                        return displayElement;
                    }
                }
            ];
            if (programCategoriesAvailable) {
                reporteesTableColumns.splice(0, 0, {
                    key: "",
                    name: "{0} Category".format(S.getLocaleText("common.program")),
                    cls: "col-sm-2 col-xs-2 half-string-column",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        var programCategory = config.reporteesCompetencyMap.programCategories.find(function (category) {
                            return category.categoryId === data.programCategoryId;
                        });
                        return (programCategory) ? programCategory.categoryName : "-";
                    }
                });

                reporteesTableColumns.splice(1, 0, {
                    key: "",
                    name: "{0} Name".format(S.getLocaleText("common.program")),
                    cls: "col-sm-2 col-xs-2 half-string-column",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        return data.programName;
                    }
                });
            }

            var competencyTableColumns = [
                {
                    key: "learnerName",
                    name: S.getLocaleText("common.learner"),
                    cls: "col-sm-3 col-xs-3 half-string-column",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING
                },
                {
                    key: "completionRatio",
                    name: "Completion Ratio",
                    cls: "col-sm-2 col-xs-3 text-center half-string-column",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        var displayElement = data.completionRatio === 0 ? "-" :
                            <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                     animationDuration={1400} trailAccent="accent1"
                                                                     progressElementType="Circle"
                                                                     value={data.completionRatio}
                                                                     identifier={"{0}-for-skill-{1}".format(data.learnerId, data.skillId)}
                                                                     height={50} width={50} strokeWidth={10}/>;
                        return (displayElement);
                    }
                },
                {
                    key: "level",
                    name: "Level",
                    cls: "col-sm-3 col-xs-3 half-string-column",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        if (data.skillName === "") {
                            return "-";
                        }
                        var associatedCompetencyLevels = config.reporteesCompetencyMap.competencyLevels.filter(function (l) {
                            return l.associatedSkillId === data.skillId;
                        }); // Check and get only those competency levels for this skill
                        if (!associatedCompetencyLevels || associatedCompetencyLevels.length === 0) {
                            associatedCompetencyLevels = config.reporteesCompetencyMap.competencyLevels.filter(function (l) {
                                return l.associatedSkillId === 0;
                            });
                        }

                        var currentCompetency = config.reporteesCompetencyMap.competencyLevels.find(function (levelData) {
                            return levelData.level === data.level;
                        });
                        var selectionMethod = config.reporteesCompetencyMap.onSelectionMethod;                        
                        return <SkilltronUI.util.CompetencyLevelMapperForLearner skillId={data.skillId}
                                                                                 userId={data.learnerId}
                                                                                 onSelection={selectionMethod}
							                                                     competencyLevel={currentCompetency}
							                                                     competencyLevels={associatedCompetencyLevels}
																			     dbPointer={config.dbPointer}
                                                                                 priorityCount={me.getCountOfPriorityLevels(config.reporteesCompetencyMap,data.learnerId)}
                                                                                 />;
                    }
                },
                {
                    key: "modulesCount",
                    name: S.getLocaleText("analyticsView.completionRatioAnalytics.moduleCount"),
                    cls: "col-sm-1 col-xs-3",
                    sortable: false,
                    searchable: false,
                    filterable: false,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        var displayElement = data.modulesCount === 0 ? "-" : data.modulesCount;
                        return displayElement;
                    }
                },
                {
                    key: "",
                    name: "",
                    cls: "col-sm-3 document-share col-xs-12 heading button-column",
                    renderer: function (data) {
                        return <AppButton buttonLabel={"Share document"}
                                          buttonCls="classroom-main-btn"
                                          buttonIconCls="icon-share2" clickHandler={function () {
                            me.createBuzzToShareDocument(config, data);
                        }}/>
                    }
                }
            ];

            return {
                "reporteesTableColumns": reporteesTableColumns,
                "competencyTableColumns": competencyTableColumns
            };
        },

        createBuzzToShareDocument: function (config, data) {
            var buzzContent = "{0}... I would like to you share the attached document(s) with you.  \n\n - {1} ".format(data.learnerName, "{0} {1}".format(config.user.firstName, config.user.lastName));
            var buzzPostParams = {
                buzzPostShareType: Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC,
                status: Skilltron.model.BuzzPostItem.BuzzPostStatus.DRAFT,
                buzzPostContent: buzzContent,
                buzzPostType: 1,
                buzzPostMetaData: JSON.stringify({allowPrivateArchiving: true})
            };
            Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("buzzView.postCreationForm.creationmessage").format(data.learnerName)});
            var generateBuzzPost = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/buzz/createBuzzPost"),
                parameterString: JSON.stringify(buzzPostParams),
                callback: function (responseData) {
                    responseData = JSON.parse(responseData);
                    Skilltron.app.AppHelper.hideLoadingMask();
                    sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
                    Skilltron.app.AppHelper.navigateToUrl("/documentshare/{0}/buzz/{1}"
                        .format(data.learnerId, responseData.buzzPostId));
                }
            });
            generateBuzzPost.submitRequest();
        },
    });


    return ReporteesCompetencyMapModelClass;
})();

module.exports = Skilltron.activity.model.ReporteesCompetencyMapModel;
