Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ManagerReporteesTracker = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.RequestChangeMixin],

    propTypes: {
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        selectedType: React.PropTypes.number,
        ctrCls: React.PropTypes.string
    },


    getDefaultProps: function () {
        return {
            ctrCls: "",
            selectedType: 1
        };
    },

    getInitialState: function () {
        return {
            analyticsInfo: {},
            managerTypeDefinitions: [],
            selectedManagerTypeId: this.props.selectedType,
            breakdownType: "competencies",
            searchText: "",
            dataLimit: 200,
            isDownloading: false,
            competencyLevels: [],
            programCategories: [],
            userUdfFields: []
        };
    },

    componentDidMount: function () {
        var me = this;
        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/analytics/getReporteesCompetencyMap"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var response = JSON.parse(data);

                response.competencyLevels.forEach(function (levelData) {
                    levelData["label"] = levelData.levelName;
                    levelData["value"] = levelData.level;
                });

                response.competencyLevels.unshift({"level": 0, "value": 0, "label": "Not Assigned"});
                response.onSelectionMethod = me.onSelection;

                /*// For Mahindra include only Role-based skills
                if (me.props.user.dbPointer.toLowerCase() === "mnm" || me.props.user.dbPointer.toLowerCase() === "mnmqa") {
                    if (response.reporteesCompetencyList) {
                        response.reporteesCompetencyList = response.reporteesCompetencyList.filter(function (userSkillMapping) {
                            return !userSkillMapping.isSelfEnrolled && [1, 2].contains(userSkillMapping.programCategoryId);
                        })
                    }
                }*/

                var moduleAnalyticsData = new Skilltron.activity.model.ReporteesCompetencyMapModel({
                    reporteesCompetencyMap: response,
                    user: me.props.user,
                    dbPointer: me.props.user.dbPointer.toLowerCase()
                });

                var analyticsData = moduleAnalyticsData.getReporteesCompetencyMap(), potentialManagerTypes = [];
                response.managerTypeDefinitions.forEach(function (managerType) {
                    var managerTypeData = analyticsData.tableData.apiResponseForAnalytics.filter(function (learnerInfo) {
                        return learnerInfo.associatedManagerLevel === managerType.managerTypeId;
                    });
                    if (managerTypeData.length > 0) {
                        potentialManagerTypes.push(managerType);
                    }
                });
                me.setState({
                    analyticsInfo: analyticsData,
                    selectedManagerTypeId: (potentialManagerTypes.length > 0) ? potentialManagerTypes[0].managerTypeId : me.state.selectedManagerTypeId,
                    managerTypeDefinitions: potentialManagerTypes,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    competencyLevels: response.competencyLevels,
                    programCategories: response.programCategories
                }, function () {
                    me.getUserDefinedFieldsOfUsers();
                });
            }
        });
        getRowData.submitRequest();
    },

    onSelection: function (selectedValue, userId, skillId) {
        var analyticsInfo = this.state.analyticsInfo;
        var userLevelToUpdate = analyticsInfo.tableData.apiResponseForAnalytics.find(function (apiResult) {
            return apiResult.learnerId === userId && apiResult.skillId === skillId;
        });
        if (userLevelToUpdate) {
            userLevelToUpdate.level = selectedValue;
            this.setState({
                analyticsInfo: analyticsInfo
            });
        }

    },


    getUserDefinedFieldsOfUsers: function () {
        var userIds = this.state.analyticsInfo.tableData.apiResponseForAnalytics.map(function (analytics) {
            return analytics.learnerId;
        });
        var me = this;
        var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
            parameterString: JSON.stringify(userIds),
            callback: function (response) {
                me.setState({
                    userUdfFields: JSON.parse(response)
                });
            }
        });
        getUserDefinedFieldsOfUsersOperation.submitRequest();
    },

    showFetchingMessage: function () {
        return (
            <div className={this.props.ctrCls}>
                <SkilltronUI.util.EmptyDataView iconCls="icon-roles"
                                                displayMsg={"Retrieving details of your reportees..."}/>
            </div>);
    },

    showEmptyData: function () {
        return (
            <div className={this.props.ctrCls}>
                <div className={"reportees-competency-analytics full-height "}>
                    {this.renderFilterDropdowns()}
                    <SkilltronUI.util.EmptyDataView ctrCls={"skill-empty-view"}
                                                    iconCls="icon-roles"
                                                    displayMsg={"No reportees under this selection."}/>
                </div>
            </div>
        );
    },

    showData: function () {
        var learnerModuleView = this.getLearnerModuleView();
        return (
            <div className={this.props.ctrCls}>
                <div className={"reportees-competency-analytics full-height "}>
                    {this.renderFilterDropdowns()}
                    <div className="reportees-competency-listing" id="reportees-competency-listing">
                        {learnerModuleView.displayNodes}
                        <div className={"show-more-ctr " + (learnerModuleView.displayShowMoreBtn ? "" : "hide")}>
                            <AppButton buttonCls="show-more-button" buttonLabel="Show More"
                                       buttonIconCls="icon-dropdown"
                                       clickHandler={this.showMore}/>
                        </div>
                    </div>
                </div>
            </div>);
    },


    createBuzzToShareDocument: function (data) {
        var buzzContent = "{0}... I would like to share the attached document(s) with you.  \n\n - {1} ".format(data.learnerName, "{0} {1}".format(this.props.user.firstName, this.props.user.lastName));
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


    getLearnerModuleView: function () {
        var analyticsByBreakdownType = this.state.analyticsInfo.tableData[this.state.breakdownType],
            learnerModuleView = [],
            allowedRecordCount = this.state.dataLimit, toShowLoadMoreButton = false, me = this;

        var filteredAnalyticsByBreakdownType = analyticsByBreakdownType;


        breakdownTypeValues = Object.keys(filteredAnalyticsByBreakdownType);
        breakdownTypeValues.sort(); // sort by alphabetical order of name
        breakdownTypeValues.forEach(function (breakdownTypeValue) {
            if (allowedRecordCount <= 0) {
                return;
            }
            if ((!this.state.searchText || breakdownTypeValue.toLowerCase().indexOf(this.state.searchText.toLowerCase()) !== -1) && breakdownTypeValue !== "") {
                var recordInfo = filteredAnalyticsByBreakdownType[breakdownTypeValue];
                var recordsToDisplay = recordInfo.analyticsData, count = 0;
                var filteredRows = recordsToDisplay.filter(function (record) {
                    record["identifier"] = count++;
                    return (record.associatedManagerLevel === this.state.selectedManagerTypeId);
                }, this);
                if (filteredRows.length <= allowedRecordCount) {
                    // Get all records from recordsToDisplay and add to display
                    allowedRecordCount -= filteredRows.length;
                } else {
                    filteredRows = filteredRows.slice(0, allowedRecordCount);
                    allowedRecordCount = 0;
                    toShowLoadMoreButton = true;
                }

                var learnerModuleColumnHeaders = this.state.analyticsInfo.tableColumns[this.state.breakdownType],
                    imageElement, programCategory = null;
                if (this.state.breakdownType === "competencies") {
                    if (!!recordInfo.imageUrl) {
                        imageElement = (
                            <SkilltronUI.util.SlickImage ctrCls="image" imageUrl={recordInfo.imageUrl}/>);
                    } else {
                        var gradientBg = "themeNeutralBg" + (Math.floor(Math.random() * 7) + 1);
                        imageElement = (<div className={"empty-module-placeholder " + gradientBg}/>);
                    }

                    if (recordInfo.programCategoryId !== 0 && this.state.programCategories.length > 0) {
                        var programCategoryName = this.state.programCategories.find(function (category) {
                            return recordInfo.programCategoryId === category.categoryId;
                        }).categoryName;
                        programCategory = <div>({programCategoryName})</div>
                    }
                } else {
                    if (!!recordInfo.imageUrl) {
                        imageElement = (
                            <SkilltronUI.util.SlickImage ctrCls="name-thumbnail" imageUrl={recordInfo.imageUrl}/>);
                    } else {
                        var initials = Skilltron.model.User.getProfileAlias(breakdownTypeValue);
                        imageElement = (
                            <div className="round-thumbnail large-thumbnail name-thumbnail">
                                <div className="thumbnail-name">{initials}</div>
                            </div>);
                    }
                }

                var documentShareBtn = (this.state.breakdownType !== "competencies") ?
                    <AppButton buttonLabel={"Share document"}
                               buttonCls="classroom-main-btn"
                               buttonIconCls="icon-share2" clickHandler={function () {
                        me.createBuzzToShareDocument({
                            learnerName: breakdownTypeValue,
                            learnerId: recordInfo.learnerId
                        });
                    }}/> : "";

                var stickyHolderCls = (Heuristix.support.isMobilePhone()) ? "" : "holderCls";

                if (filteredRows.length > 0) {
                    var id = this.state.breakdownType === "competencies" ? recordInfo.skillId : recordInfo.learnerId;
                    learnerModuleView.push(
                        <div key={id} id={id} className="tables-ctr text-center">
                            <Sticky boundaryElement=".tables-ctr"
                                    scrollElement=".reportees-competency-listing" topOffset={2} bottomOffset={0}
                                    hideOnBoundaryHit={true}
                                    className={"image-ctr {0}".format(stickyHolderCls)}>
                                {imageElement}
                                <div> {breakdownTypeValue} </div>
                                {programCategory}
                                {documentShareBtn}
                            </Sticky>
                            <div className="table-ctr">
                                <SkilltronUI.util.SearchWidget key={new Date().valueOf()}
                                                               nonSelectable={true}
                                                               useDefaultScroll={true}
                                                               columns={learnerModuleColumnHeaders}
                                                               rowsData={filteredRows}
                                                               identifierColumn={"identifier"}
                                                               ctrCls="col-lg-12 col-xs-12 competency-mapping"
                                                               editable={false}
                                                               deletable={false}
                                                               searchable={false}
                                                               hideBottomButtons={true}/>
                            </div>
                        </div>);
                }
            }
        }, this);

        if (learnerModuleView.length === 0) {
            learnerModuleView = (
                <SkilltronUI.util.EmptyDataView ctrCls={"skill-empty-view"}
                                                iconCls="icon-roles"
                                                displayMsg={"No reportees under this selection."}/>
            )
        }

        return ({
            displayNodes: learnerModuleView,
            displayShowMoreBtn: toShowLoadMoreButton
        });
    },

    checkAndRenderManagerTypeDropdown: function () {
        var managerTypes = this.state.managerTypeDefinitions.map(function (managerType) {
            return {display: managerType.managerTypeName, value: managerType.managerTypeId};
        });

        var selectedIndex = 0,
            index = managerTypes.findIndex(function (managerType) {
                return managerType.value === this.state.selectedManagerTypeId;
            }, this);
        if (index >= 0) {
            selectedIndex = index;
        }
        return <SkilltronUI.util.Dropdown ctrCls="filter-type-dropdown" items={managerTypes}
                                          key={new Date().valueOf()}
                                          onSelect={this.updateManagerTypeSelection} defaultItemIndex={selectedIndex}/>;
    },

    updateManagerTypeSelection: function (selectedManagerType) {
        this.setState({
            selectedManagerTypeId: selectedManagerType.value
        });
    },

    changeViewtype: function (fieldData) {
        this.setState({
            breakdownType: fieldData.labelvalue,
            dataLimit: 200 // reset paging
        });
    },

    showMore: function () {
        var analyticsData = this.state.analyticsInfo.tableData[this.state.breakdownType], indexCount = 0,
            prevScrollOffset;
        var learnerModuleNames = Object.keys(analyticsData);
        learnerModuleNames.sort(); // sort by alphabetical order of name
        learnerModuleNames.forEach(function (record) {
            var recordInfo = analyticsData[record];
            indexCount = indexCount + recordInfo.analyticsData.length;
            if (indexCount < this.state.dataLimit) {
                prevScrollOffset = recordInfo[this.state.breakdownType === "competencies" ? "skillId" : "learnerId"];
            }
        }, this);
        this.setState({
            dataLimit: this.state.dataLimit + 200
        }, function () {
            document.getElementById(prevScrollOffset).scrollIntoView();
        })
    },

    renderFilterDropdowns: function () {
        var heading = null;
        if (this.state.managerTypeDefinitions.length === 1) {
            var managerTypeDefinition = this.state.managerTypeDefinitions[0];
            heading = (
                <span>
                    {S.getLocaleText("analyticsView.managerReporteeView.managerReporteeViewHeadingSingleManagerType")
                        .format(managerTypeDefinition.managerTypeName)}
                </span>);
        } else {
            heading = [
                <span key={1}>{S.getLocaleText("analyticsView.managerReporteeView.managerReporteeViewHeading")}</span>,
                this.checkAndRenderManagerTypeDropdown(),
                <span key={2}
                      className={"text-center"}>{S.getLocaleText("analyticsView.managerReporteeView.groupedByText")}</span>
            ];
        }

        var reportBy = [
            {"labelname": S.getLocaleText("common.skills"), "labelvalue": "competencies"},
            {
                "labelname": S.getLocaleText("analyticsView.managerReporteeView.reportByReporteesOption"),
                "labelvalue": "reportees"
            }
        ];

        return (
            <div className="heading-ctr">
                <div className="manager-type-dropdown">{heading}<SkilltronUI.util.Dropdown ctrCls="filter-type-dropdown"
                                                                                           items={reportBy}
                                                                                           onSelect={this.changeViewtype}
                                                                                           valueProperty="labelname"/>
                </div>
                <SkilltronUI.util.InputWithIcon iconCls="icon-filter-search" value={this.state.searchText}
                                                ref="searchTextRef" ctrCls="local-search-input"
                                                onChange={this.requestChange("searchText", "searchTextRef")}
                                                placeholder={S.getLocaleText("widgets.searchWidget.searchableText").format(this.state.breakdownType === "competencies" ? S.getLocaleText("common.skill") : S.getLocaleText("common.learner"))}/>
                {/*<AppButton buttonIconCls="icon-download"
                           buttonCls="hidden-xs"
                           buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                           disabled={this.state.isDownloading}
                           clickHandler={this.exportToExcel}/>*/}
                {this.displayMoreOptions()}
            </div>
        )
    },

    displayMoreOptions: function () {
        var optionsItems = [];
        optionsItems.push({value: "import", displayValue: S.getLocaleText("common.import"), iconCls: "icon-import"});
        optionsItems.push({
            value: "export",
            displayValue: S.getLocaleText("common.exportToExcel"),
            iconCls: "icon-download"
        });

        var displayTriggerRenderer = function () {
            return (
                <div className="user-context-item" data-value={-1}>
                    <AppIcon iconCls="icon-more"/>
                </div>
            );
        };

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text">{dropdownItem.displayValue}</div>
                </div>);
        };

        var catchClickEvent = function (e) {
            e.stopPropagation();
        };

        return (
            <div onClick={catchClickEvent} className={"module-options-container"}>
                <SkilltronUI.util.Dropdown key={new Date().valueOf()} ctrCls="module-options-dropdown"
                                           valueRenderFunction={optionRenderer}
                                           onSelect={this.triggerModuleManipulationOption}
                                           displayTriggerRenderer={displayTriggerRenderer}
                                           items={optionsItems}/>
            </div>);
    },

    triggerModuleManipulationOption: function (selectedOption) {
        if (selectedOption.value === "import") {
            this.promptForProgramImportExcelFileSelection();
        } else if (selectedOption.value === "export") {
            if (this.state.userUdfFields.length === 0) {
                return;
            }
            this.exportToExcel();
        }
    },

    promptForProgramImportExcelFileSelection: function () {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: this.onLocalFileSelected,
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                fileSelectionFailureMessage: null
            }, function () {
                this.state.localFileSelector.openFileBrowser();
            });
        }
    },

    onLocalFileSelected: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: "Processing your Excel..."});
        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/importUserCompetencyForSkills"),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                var result = (parseResponse.target) ? parseResponse.target.responseText : parseResponse;
                var parsedResult = JSON.parse(result);
                if (parsedResult.message !== "[]") {
                    me.checkMappingsOfUsers(JSON.parse(parsedResult));
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = Skilltron.app.ConnectivityHelper.getFileUploadErrorMessage(response);
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
            }
        });
    },

    checkMappingsOfUsers: function (mappings) {
        var isValidMapping = true, validMappings = [], invalidMappings = [];
        if (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa") {
            var groupedMappings = mappings.groupBy(function (mapping) {
                return mapping.userName;
            });
            for (var i = 0; i < groupedMappings.length; i++) {
                var numberOfAssigned = groupedMappings[i].values.filter(function (mapRecord) {
                    return mapRecord.competency.toLowerCase() === "priority";
                });
                if (numberOfAssigned.length < 3 || numberOfAssigned.length > 5) {
                    isValidMapping = false;
                    invalidMappings.push(groupedMappings[i]);
                    /*Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("analyticsView.managerReporteeView.priorityErrorMessage").format(groupedMappings[i].values[0].name)
                    });
                    return;*/
                } else {
                    groupedMappings[i].values.forEach(function (value) {
                        validMappings.push(value);
                    });
                }
            }
        } else {
            validMappings = mappings;
        }
        if (validMappings.length > 0) {
            var me = this;
            Skilltron.app.AppHelper.showLoadingMask({text: "Updating competency mappings..."});
            var updateCompetencyMappingOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/updateCompetencyMappings"),
                parameterString: JSON.stringify(validMappings),
                callback: function (parseResponse) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var responses = JSON.parse(parseResponse);
                    var analyticsInfo = me.state.analyticsInfo;
                    responses.forEach(function (response) {
                        var userLevelToUpdate = analyticsInfo.tableData.apiResponseForAnalytics.find(function (apiResult) {
                            return apiResult.learnerId === response.learnerId && apiResult.skillId === response.skillId;
                        });
                        if (userLevelToUpdate) {
                            userLevelToUpdate.level = response.level;
                        }
                    });
                    me.setState({
                        analyticsInfo: analyticsInfo
                    }, function () {
                        if (invalidMappings.length > 0) {
                            var groupedMappings = validMappings.groupBy(function (mapping) {
                                return mapping.userName;
                            });
                            me.showInvalidMappingsAlert(groupedMappings.length, invalidMappings);
                        } else {
                            var groupedMappings = mappings.groupBy(function (mapping) {
                                return mapping.userName;
                            });
                            var savedMessage = (groupedMappings.length === 1) ? S.getLocaleText("analyticsView.managerReporteeView.prioritysingleSaveMessage") : S.getLocaleText("analyticsView.managerReporteeView.prioritySaveMessage");
                            Skilltron.app.AppHelper.showUserAlert({
                                messageText: savedMessage.format(groupedMappings.length)
                            });
                        }
                    });
                }
            });
            updateCompetencyMappingOperation.submitRequest();
        } else if (invalidMappings.length > 0) {
            this.showInvalidMappingsAlert(0, invalidMappings);
        }
    },

    showInvalidMappingsAlert: function (validMappingCount, invalidMappings) {
        var invalidNames = invalidMappings.map(function (mapping, index) {
            return <span className={""} key={index}> - {mapping.values[0].name}</span>;
        });
        var validMappingMessage = "";
        if (validMappingCount > 0) {
            validMappingMessage = (validMappingCount.length === 1) ? S.getLocaleText("analyticsView.managerReporteeView.prioritysingleSaveMessage").format(validMappingCount) : S.getLocaleText("analyticsView.managerReporteeView.prioritySaveMessage").format(validMappingCount)
        } else {
            validMappingMessage = S.getLocaleText("analyticsView.managerReporteeView.prioritynotSaveMessage");
        }
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (<div className={"priority-error-message-container"}>
                <div className={"priority-error-message"}>
                    {validMappingMessage}
                    {(invalidMappings.length === 1) ? S.getLocaleText("analyticsview.managerReporteeView.prioritysingleErrorMessage") : S.getLocaleText("analyticsView.managerReporteeView.priorityErrorMessage")}
                    <div className={"invalid-mappings"}>
                        {invalidNames}
                    </div>
                    <div className={"alert-buttons"}>
                        <AppButton buttonCls="show-more-button" buttonLabel="Download Error Report"
                                   buttonIconCls="icon-download"
                                   clickHandler={this.downloadErrorReport.bind(this, invalidMappings)}/>
                        <AppButton buttonCls="show-more-button" buttonLabel="common.okayButton"
                                   buttonIconCls="icon-okay"
                                   clickHandler={function () {
                                       Skilltron.app.AppHelper.hideUserAlert()
                                   }}/>
                    </div>
                </div>
            </div>)
        });
    },

    getCompetencyLabel: function (levelValue) {
        var toReturn = "";
        var selectedCompetency = this.state.competencyLevels.find(function (item) {
            return (item.value === levelValue)
        });
        if (selectedCompetency) {
            toReturn = selectedCompetency.label;
        }
        return toReturn;
    },


    getExcelColumns: function () {
        var excelColumns = [{
            fieldName: 'learnerName',
            fieldDisplayName: "Reportee Name"
        },
            {
                fieldName: 'learnerUserName',
                fieldDisplayName: "Reportee UserName"
            }, {
                fieldName: 'skillName',
                fieldDisplayName: "{0} Name".format(S.getLocaleText("common.skill"))
            }, {
                fieldName: 'completionRatio',
                fieldDisplayName: 'Completion Ratio (%)'
            }, {
                fieldName: 'level',
                fieldDisplayName: 'Level'
            }, {
                fieldName: 'modulesCount',
                fieldDisplayName: "{0} Count".format(S.getLocaleText("common.modules"))
            }];
        this.getUdfColumns().forEach(function (udfColumn) {
            excelColumns.push({fieldName: udfColumn, fieldDisplayName: udfColumn.replace("_", " ").toUpperCase()});
        });
        return excelColumns;
    },

    exportToExcel: function () {
        var excelColumns = this.getExcelColumns();

        if (this.state.programCategories.length > 0) {
            excelColumns.splice(2, 0, {
                fieldName: 'programCategory',
                fieldDisplayName: "{0} Category".format(S.getLocaleText("common.program"))
            });

            excelColumns.splice(3, 0, {
                fieldName: 'programName',
                fieldDisplayName: "{0} Name".format(S.getLocaleText("common.program"))
            })
        }

        var data = [];
        this.state.analyticsInfo.tableData.apiResponseForAnalytics.forEach(function (item) {
            var programCategoryAllowed = true;
            if (this.props.user.dbPointer.toLowerCase() === "mnm" || this.props.user.dbPointer.toLowerCase() === "mnmqa") {
                programCategoryAllowed = [1, 2].contains(item.programCategoryId);
            }
            if (item.associatedManagerLevel === this.state.selectedManagerTypeId && item.skillName !== "" && programCategoryAllowed) {
                var dataRow = {
                    learnerName: item.learnerName,
                    learnerId: item.learnerId,
                    learnerUserName: item.learnerUserName,
                    skillName: item.skillName,
                    completionRatio: item.completionRatio,
                    modulesCount: item.modulesCount,
                    level: this.getCompetencyLabel(item.level),
                    programName: item.programName
                };
                if (this.state.programCategories.length > 0) {
                    var programCategory = this.state.programCategories.find(function (category) {
                        return category.categoryId === item.programCategoryId;
                    });
                    dataRow.programCategory = (programCategory) ? programCategory.categoryName : "-";
                }
                data.push(dataRow);
            }
        }, this);
        if (data.length <= 0) {
            console.log("zero rows available");
            return;
        } else {

            data.sort(function (rec1, rec2) {
                var b1 = rec1.learnerName, b2 = rec2.learnerName;
                var toReturn = (b1 < b2) ? -1 : (b1 > b2 ? 1 : 0);
                if (toReturn !== 0) {
                    return toReturn;
                } else {
                    var c1 = rec1.programCategoryId, c2 = rec2.programCategoryId;
                    toReturn = (c1 < c2) ? -1 : (c1 > c2 ? 1 : 0);
                    if (toReturn !== 0) {
                        return toReturn;
                    } else {
                        var d1 = rec1.programName, d2 = rec2.programName;
                        toReturn = d1 < d2 ? -1 : (d1 > d2 ? 1 : 0);
                        if (toReturn !== 0) {
                            return toReturn;
                        } else {
                            var e1 = rec1.skillName, e2 = rec2.skillName;
                            return e1 < e2 ? -1 : (e1 > e2 ? 1 : 0);
                        }
                    }
                }
            });

            data.forEach(function (record) {
                var userUdfFields = this.state.userUdfFields.find(function (udfField) {
                    return parseInt(udfField.userId) === record.learnerId;
                });
                if (userUdfFields) {
                    userUdfFields.userDefinedFields.forEach(function (validUdfField) {
                        record[validUdfField.fieldName] = validUdfField.fieldValue;
                    });
                }
            }, this);
        }
        var reporteeData = {
            excelFields: excelColumns,
            data: data,
            workSheetName: "Reportee"
        };
        this.downloadExcel(reporteeData, "{0}-{1}.xlsx".format("Reportees-Competency-Progress-Report", moment().format('YYYY-MM-DD')));
    },

    downloadExcel: function (reporteeData, fileName) {
        var me = this;
        this.setState({isDownloading: true});

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(reporteeData)),
            callback: function (data) {
                var fileData = [data];
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },

    downloadErrorReport: function (errorReport, e) {
        var excelColumns = this.getExcelColumns();
        if (this.state.programCategories.length > 0) {
            excelColumns.splice(2, 0, {
                fieldName: 'programCategory',
                fieldDisplayName: "{0} Category".format(S.getLocaleText("common.program"))
            });

            excelColumns.splice(3, 0, {
                fieldName: 'programName',
                fieldDisplayName: "{0} Name".format(S.getLocaleText("common.program"))
            })
        }
        var data = [];
        errorReport.forEach(function (report) {
            report.values.forEach(function (value) {
                if (value.skillName !== "") {
                    var userData = this.state.analyticsInfo.tableData.apiResponseForAnalytics.find(function (user) {
                        return user.learnerUserName === value.userName;
                    });
                    if (userData) {
                        data.push({
                            learnerName: value.name,
                            learnerId: userData.learnerId,
                            learnerUserName: value.userName,
                            programCategory: value.programCategory,
                            programName: value.programName,
                            skillName: value.skillName,
                            completionRatio: userData.completionRatio,
                            modulesCount: userData.modulesCount,
                            level: value.competency
                        });
                    }
                }
            }, this);
        }, this);
        if (data.length <= 0) {
            console.log("zero rows available");
            return;
        } else {
            data.forEach(function (record) {
                var userUdfFields = this.state.userUdfFields.find(function (udfField) {
                    return parseInt(udfField.userId) === record.learnerId;
                });
                if (userUdfFields) {
                    userUdfFields.userDefinedFields.forEach(function (validUdfField) {
                        record[validUdfField.fieldName] = validUdfField.fieldValue;
                    });
                }
            }, this);
        }
        var reporteeData = {
            excelFields: excelColumns,
            data: data,
            workSheetName: "Reportee"
        };
        this.downloadExcel(reporteeData, "{0}-{1}.xlsx".format("Reportees-Competency-Progress-Report-Errors", moment().format('YYYY-MM-DD')));
    },

    getUdfColumns: function () {
        var udfObject = this.state.userUdfFields[0];
        return udfObject.userDefinedFields.map(function (udfValue) {
            return udfValue.fieldName;
        });
    }
});
