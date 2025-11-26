Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");
import {calendarActions, filterClassroomModuleDuplicates, getCurrentMonthDate,
        getDateInIsoFormat,
        getNextMonthDate,
        getPreviousMonthDate,
        isWithInRange} from '../../../../App/helpers/CalendarHelper';

SkilltronUI.view.admin.TrainingModuleCalendar = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        ctrCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            selectedBreakdownFieldId: -1,
            selectedBreakdownFieldValue: "all",
            selectedModule: "",
            isSummaryView: false,
            fetchingSelectedReporteesData: false,
            selectedReportee: {value: [this.props.user.userId], label: S.getLocaleText("trainerView.calendarView.meLabel")},
            managerTypeDefinitions: [],
            managerTypeDropdownData: [],
            items: [],
            selectedManagerType: {
                value: [this.props.user.userId],
                label: S.getLocaleText("trainerView.calendarView.myEnrolledModules")
            },
            timePeriod: this.getInitialTimePeriodToFetch()
        };
    },

    componentDidMount: function () {
        if (this.props.user.hasReportees()) {
            this.fetchReporteesData(function () {
                this.fetchDataForTrainingCalendar(this.state.selectedReportee);
            });
        } else {
            this.fetchDataForTrainingCalendar(this.state.selectedReportee);
        }
    },

    
    getInitialTimePeriodToFetch: function () {
        const currentDate = moment().format("YYYY-MM-DD");
        return {
            fromRange: getPreviousMonthDate(currentDate, true),
            toRange: getNextMonthDate(currentDate, false),
            monthToFetch: null
        }
    },

    showData: function () {
        /*var defaultSelection = 0;
        var defaultValueSelection = 0;

        var viewOptions;
        if (this.props.userContext == Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) {
            this.state.breakdownFields.forEach(function (item, index) {
                if (this.state.selectedBreakdownFieldId == item.fieldId) {
                    defaultSelection = index;
                }
            }, this);

            this.state.breakdownFieldValues.forEach(function (item, index) {
                if (this.state.selectedBreakdownFieldValue == item.fieldId) {
                    defaultValueSelection = index;
                }
            }, this);
            var itemRenderer = function (dropdownItem) {
                return (
                    <div className="user-context-item" data-fieldId={dropdownItem.fieldId}>
                        <div className="item-text">  {dropdownItem.label} </div>
                    </div>);
            };

            var organizationMetaValueDropdown = "";
            if (this.state.selectedBreakdownFieldId != -1) {
                organizationMetaValueDropdown = (
                    <SkilltronUI.util.Dropdown items={this.state.breakdownFieldValues}
                                               valueProperty="fieldValue"
                                               onSelect={this.changeBreakdownFieldValue}
                                               defaultItemIndex={defaultValueSelection}
                                               valueRenderFunction={itemRenderer.bind(this)}/>);
            }

            viewOptions =
                <div className="item-filter">
                    <AppIcon ctrCls="filter-item-icon" iconCls="icon-filter"/>
                    <SkilltronUI.util.Dropdown items={this.state.breakdownFields} valueProperty="fieldValue"
                                               onSelect={this.changeBreakdownField}
                                               defaultItemIndex={defaultSelection}
                                               valueRenderFunction={itemRenderer.bind(this)}/>
                    {organizationMetaValueDropdown}
                </div>;
        } else {
            viewOptions =
                <AppButton buttonCls="view-toggle-btn pull-right" clickHandler={this.toggleViewType}
                           buttonLabel={this.state.isSummaryView ? S.getLocaleText("admin.trainingCalendar.calendarView.switchToCalendar") : S.getLocaleText("admin.trainingCalendar.calendarView.switchToList")}
                           buttonIconCls={this.state.isSummaryView ? "icon-schedule" : "icon-user-defined-fields"}/>
        }*/

        /*var trainingCalendarDisplay = "";
        if (this.state.isSummaryView) {
            //trainingCalendarItem =
            //    <SkilltronUI.view.admin.TrainingCalendarListView trainingModuleItems={this.state.items}
            //                                                     ctrCls="col-lg-6 col-lg-offset-3"
            //                                                     userContext={this.props.userContext}
            //                                                     trainingModuleItemClickHandler={this.trainingModuleItemClickHandler}/>
            trainingCalendarDisplay = (
                <SkilltronUI.view.skilldetail.ModulesView uiStateId={this.props.ctrCls+"-"+"skillpage-modulesview"} ctrCls="all-skill-modules-list-view" skillId={0}
                                                          userContext={this.props.userContext}
                                                          user={this.props.user}/>);
        } else {*/
        var userData = Array.isArray(this.state.selectedReportee.value) ? this.state.items.filter((item) => {
            if(this.state.selectedReportee.value.contains(item.userId)){
                return true
            }
            // checking clubed module
            let usersParticipatingIds = item.drillDownData.usersParticipatingIds;
            let thisModuleForUser = false;
            if(Array.isArray(usersParticipatingIds) && usersParticipatingIds.length > 1){
                usersParticipatingIds.forEach((uId) => {
                    if(this.state.selectedReportee.value.contains(uId)){
                        thisModuleForUser = true;
                    }
                })
            }
            return thisModuleForUser;

        }) : this.state.items;
        var trainingCalendarDisplay = (
            <SkilltronUI.util.TrainingCalendar  trainingModuleItems={userData}
                                                onPrevOrNextClick = {this.handleMonthChange}
                                                selectedReporteeId={this.state.selectedReportee.value}
                                                trainingModuleItemClickHandler={this.checkAndRenderModule}
                                                userLanguage={this.props.user.userPreferredLanguage}/>);
        /*}

        var moduleOverlayContainer = "";
        if (this.state.selectedModule != "") {
            moduleOverlayContainer = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="training-module-item-overlay">
                        {this.renderModuleDetailView()}
                        <div className="training-module-item-footer text-center">
                                    <AppButton buttonIconCls="icon-close-delete" buttonLabel={S.getLocaleText("common.closeButton")}
                                       buttonCls="secondary-button" clickHandler={this.hideModuleOverlay}/>
                        </div>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }

        var extraCls = this.props.ctrCls;
        if (this.props.userContext == Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) {
            extraCls += " hasbreakdown";
        }
        /*return (
            <div className={"training-calendar " + extraCls}>
                <div className="widget-row">
                    {this.displayUserFilter()}
                    {viewOptions}
                </div>
                {trainingCalendarDisplay}
                {moduleOverlayContainer}
            </div>);*/
        return (
            <div className={"training-calendar "}>
                <div className="widget-row">
                    {this.displayUserFilter()}
                </div>
                <div className="calendar-view">
                    {trainingCalendarDisplay}
                </div>
            </div>);
    },

    displayUserFilter: function () {
        var filterDropDownData = [],
            dropdownLabel = S.getLocaleText("trainerView.calendarView.calendarForLabel").format(!this.state.fetchingSelectedReporteesData ? S.getLocaleText("trainerView.calendarView.displayingLabel") : S.getLocaleText("trainerView.calendarView.fetchingLabel")),
            userFilterOptions = [
                {
                    value: [this.props.user.userId],
                    label: S.getLocaleText("trainerView.calendarView.myEnrolledModules")
                }
            ];

        if (this.props.user.hasReportees()) {
            var allReporteeIds = [];

            var reporteesByManagerType = this.state.reporteesDropdownData.groupBy(function (item) {
                return item.managerTypeId;
            });
            reporteesByManagerType.forEach(function (groupedByManagerType) {
                this.state.managerTypeDefinitions.forEach(function (managerTypeData) {
                    if (Number(groupedByManagerType.key) === managerTypeData.managerTypeId) {
                        userFilterOptions.push({
                            label: S.getLocaleText("trainerView.calendarView.whoIamLabel").format(managerTypeData.managerTypeName),
                            value: managerTypeData.managerTypeId
                        })
                    }
                })
            }, this);

            this.state.reporteesDropdownData.forEach(function (reporteeData) {
                if (reporteeData.managerTypeId === this.state.selectedManagerType.value) {
                    filterDropDownData.push({
                        value: [reporteeData.userId],
                        label: "{0} {1}".format(reporteeData.firstName, reporteeData.lastName)
                    });
                    allReporteeIds.push(reporteeData.userId);
                }
            }, this);

            filterDropDownData.unshift({
                value: allReporteeIds,
                label: S.getLocaleText("trainerView.calendarView.allReporteesLabel")
            });
        }

        if (this.props.user.toDisplayExploreTab()) {
            userFilterOptions.push({
                label: S.getLocaleText("trainerView.calendarView.otherUpcomingModules"),
                value: -1
            });
        }

        var canShowReporteeDropdown = this.state.selectedManagerType.value !== this.props.user.userId && filterDropDownData.length > 1,
            managerTypeDropdown = !canShowReporteeDropdown ? null :
                <SelectControl placeholder=""
                               multi={false}
                               value={this.state.selectedReportee}
                               backspaceToRemoveMessage=""
                               options={filterDropDownData}
                               onChange={this.handleUserSelection}
                               disabled={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}/>;

        if (userFilterOptions.length === 1) {
            dropdownLabel = userFilterOptions[0].label;
        }

        return (
            <div className="input-item">
                <div className="input-label-item">
                    <div className={"loading-spinner " + (this.state.fetchingSelectedReporteesData ? " " : " hide")}/>
                    {dropdownLabel}
                </div>
                {userFilterOptions.length === 1 ? null :
                    <SelectControl
                        placeholder=""
                        multi={false}
                        value={this.state.selectedManagerType}
                        backspaceToRemoveMessage=""
                        options={userFilterOptions}
                        onChange={this.handleManagerTypeSelection}
                        disabled={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                    />
                }
                {canShowReporteeDropdown ? <div className="input-label-item">{S.getLocaleText("trainerView.calendarView.forText")}</div> : null}
                {managerTypeDropdown}
            </div>
        );
    },

    handleUserSelection: function (currentSelections) {
        let isAllReporteeSelected =  currentSelections.value.length > 1;
        let selectedUserIds = currentSelections.value;
        let reporteeIdsForManager = [];
        if(isAllReporteeSelected){
            this.state.reporteesDropdownData.forEach(function (reporteeData) {
                if(reporteeData.managerTypeId === this.state.selectedManagerType.value && selectedUserIds.contains(reporteeData.userId)){
                    reporteeIdsForManager.push(reporteeData.userId);
                }
            }, this);
            var allReporteeData = {
                value: reporteeIdsForManager,
                label: S.getLocaleText("trainerView.calendarView.allReporteesLabel")
            };
        }
        
        this.setState({
            selectedReportee: isAllReporteeSelected ? allReporteeData : currentSelections,
        }, function () {
            // No need to call this function for each time reportee selection
            // this.fetchDataForTrainingCalendar(currentSelections);
        })
    },

    handleManagerTypeSelection: function (currentSelections) {
        localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.CALENDAR_ACTIVE_DATE,moment().format("YYYY-MM-DD"));
        if ((currentSelections.value[0] === this.props.user.userId) && currentSelections.value.length === 1) {
            this.setState({
                selectedManagerType: currentSelections,
                selectedReportee: currentSelections,
                items:[],
                timePeriod: this.getInitialTimePeriodToFetch()
            }, function () {
                this.fetchDataForTrainingCalendar(currentSelections)
            })
        } else if (currentSelections.value === -1) {
            this.setState({
                selectedManagerType: currentSelections,
                selectedReportee: currentSelections,
                items:[]
            }, function () {
                this.getUpcomingModules();
            });
        } else {
            var allReporteeIds = [];
            this.state.reporteesDropdownData.forEach(function (reporteeData) {
                if(reporteeData.managerTypeId === currentSelections.value){
                    allReporteeIds.push(reporteeData.userId)
                }
            }, this);
            var allReporteeData = {
                value: allReporteeIds,
                label: S.getLocaleText("trainerView.calendarView.allReporteesLabel")
            };
            this.setState({
                selectedManagerType: currentSelections,
                selectedReportee: allReporteeData,
                items:[],
                timePeriod: this.getInitialTimePeriodToFetch()
            }, function () {
                this.fetchDataForTrainingCalendar(allReporteeData);
            })
        }
    },

    showEmptyData: function () {
        return null;
    },

    /*renderModuleDetailView: function () {
        if (this.state.moduleLoadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return (
                <div className="training-module-item-details">
                    <div className="loading-spinner center-align"></div>
                </div>);
        } else {
            return (
                <div className="training-module-item-details">
                    <div className="skill-poster">
                        <div className="skill-image"
                             style={{ backgroundImage: "url('{0}')".format(this.state.selectedModule.imageUrl) }}>
                        </div>
                        <div className="skill-detail">
                            <div className="skill-name">
                                {this.state.selectedModule.skillName}
                            </div>
                        </div>
                        <div className="gradient-overlay"></div>
                    </div>
                    <div className="module-info-ctr modules-list-container">
                        <SkilltronUI.view.skilldetail.ModuleRenderHelper editable={false}
                                                                         selectable={false}
                                                                         user={this.props.user}
                                                                         userContext={this.props.userContext}
                                                                         moduleData={this.state.moduleData}/>
                    </div>
                </div>
            );
        }
    },*/

    /*toggleViewType: function () {
        if (this.state.isSummaryView) {
            this.setState({
                isSummaryView: false,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            }, function () {
                this.fetchDataForTrainingCalendar()
            })
        } else {
            this.setState({
                isSummaryView: true,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            })
        }
    },*/

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.trainingCalendar.calendarView.fetchingMessage"),
            containerCls = "fetching-message " + this.props.ctrCls;
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },

    /*changeBreakdownField: function (newvalue) {
        var fieldId = newvalue.fieldId;
        if (this.state.selectedBreakdownFieldId !== fieldId) {
            this.setState({
                selectedBreakdownFieldId: fieldId,
                selectedBreakdownFieldValue: 'all'
            }, function () {
                this.fetchDataForTrainingCalendar();
                this.fetchReporteesData();
            });
        }
    },

    changeBreakdownFieldValue: function (newvalue) {
        var fieldValue = newvalue.fieldId;
        if (this.state.selectedBreakdownFieldValue !== fieldValue) {
            this.setState({
                selectedBreakdownFieldValue: fieldValue
            }, function () {
                this.fetchDataForTrainingCalendar();
                this.fetchReporteesData();
            });
        }
    },*/



    getUpcomingModules: function () {
        var me = this;
        var calendarItems = [... me.state.items];
        var getUserTrainingEvents = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getUpcomingModules"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if (data != null) {
                    var apiResponse = JSON.parse(data);
                    var calendarEntries = me.curateData(data, false, false);

                    var groupBymoduleIdAndDate = calendarEntries.groupBy(function (item) {
                        return me.getGroupByArray(item);
                    });

                    var trainingCalendarItems = groupBymoduleIdAndDate.map(function (item) {
                        var calendarEventForFirstUser = item.values[0];
                        calendarEventForFirstUser.drillDownData["usersParticipating"] = [];
                        calendarEventForFirstUser.drillDownData["usersParticipatingIds"] = [];
                        item.values.forEach(function (userModuleInfo) {
                            calendarEventForFirstUser.drillDownData.usersParticipating.push(userModuleInfo.userFullName)
                            calendarEventForFirstUser.drillDownData.usersParticipatingIds.push(userModuleInfo.userId)
                        });
                        return new Skilltron.model.TrainingModuleItem(calendarEventForFirstUser);
                    });
                    calendarItems = calendarItems.concat(trainingCalendarItems)
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        items: calendarItems,
                        fetchingSelectedReporteesData: false,
                        managerTypeDefinitions: apiResponse.managerTypeDefinitions
                    });
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            }
        });

        this.setState({
            fetchingSelectedReporteesData: true
        }, function () {
            getUserTrainingEvents.submitRequest();
        });
    },

    fetchDataForTrainingCalendar: function (selectedReportee) {
        var me = this;
        const {items} = me.state;
        var queryParams = {
            userIds: selectedReportee.value,
            startDate: this.getMonthBoundaryDate(true) ,
            endDate: this.getMonthBoundaryDate(false)
        };
        var getUserTrainingEvents = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/learners/calendar-modules"),
            parameterString: JSON.stringify(queryParams),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            callback: function (data) {
                if (data != null) {
                    var apiResponse = JSON.parse(data);
                    var calendarItems = [...items];
                    if (me.props.userContext === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) {
                        me.parseDataForAdminContext(data);
                    } else {
                        var calendarEntries = me.curateData(data, false, true);

                        var groupBymoduleIdAndDate = calendarEntries.groupBy(function (item) {
                            return me.getGroupByArray(item);
                        });

                        var trainingCalendarItems = groupBymoduleIdAndDate.map(function (item) {
                            var calendarEventForFirstUser = item.values[0];
                            calendarEventForFirstUser.drillDownData["usersParticipating"] = [];
                            calendarEventForFirstUser.drillDownData["usersParticipatingIds"] = [];
                            item.values.forEach(function (userModuleInfo) {
                                calendarEventForFirstUser.drillDownData.usersParticipating.push(userModuleInfo.userFullName)
                                calendarEventForFirstUser.drillDownData.usersParticipatingIds.push(userModuleInfo.userId)
                            });
                            return new Skilltron.model.TrainingModuleItem(calendarEventForFirstUser);
                        });
                        calendarItems = calendarItems.concat(trainingCalendarItems);
                        calendarItems = filterClassroomModuleDuplicates(calendarItems);

                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            items: calendarItems,
                            fetchingSelectedReporteesData: false,
                            managerTypeDefinitions: apiResponse.managerTypeDefinitions
                        }, function () {
                            me.getClassroomModulesImInstructing(selectedReportee.value);
                            if(selectedReportee.value[0] === me.props.user.userId){
                                me.getDripJourneyElementsForLearners();
                            }
                            if(this.props.userContext ===  Skilltron.app.AppHelper.UserContexts.SKILLMASTER){
                                me.getLiveModulesForSkillMaster();
                            }
                        });

                    }
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            }
        });

        this.setState({
            fetchingSelectedReporteesData: true
        }, function () {
            getUserTrainingEvents.submitRequest();
        });

    },
    getLiveModulesForSkillMaster:function (){
        var me = this;
        var getLiveModulesForSkillMasterRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getAllMyModulesForTrainerCalendar?startDate={0}&endDate={1}".format(me.getMonthBoundaryDate(true),me.getMonthBoundaryDate(false))),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if (data != null) {
                    var calendarEntries = me.curateData(data, false, false, true);

                    var groupBymoduleIdAndDate = calendarEntries.groupBy(function (item) {
                        return [item.moduleId, item.startDate];
                    });

                    var trainingCalendarItems = groupBymoduleIdAndDate.map(function (item) {
                        var calendarEventForFirstUser = item.values[0];
                        calendarEventForFirstUser.drillDownData["usersParticipating"] = [];
                        calendarEventForFirstUser.drillDownData["usersParticipatingIds"] = [];
                        item.values.forEach(function (userModuleInfo) {
                            calendarEventForFirstUser.drillDownData.usersParticipating.push(userModuleInfo.userFullName)
                            calendarEventForFirstUser.drillDownData.usersParticipatingIds.push(userModuleInfo.userId)
                        });
                        return new Skilltron.model.TrainingModuleItem(calendarEventForFirstUser);
                    });
                    var items = me.state.items;
                    items = items.concat(trainingCalendarItems);
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        items: items
                    });
                }
            }
        });

        getLiveModulesForSkillMasterRequest.submitRequest();
    },

    getDripJourneyElementsForLearners: function () {
        var me = this;
        var getDripJourneyDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/standard/getDripJourneyDetails?startDate={0}&endDate={1}".format(me.getMonthBoundaryDate(true),me.getMonthBoundaryDate(false))),
            headers: [{name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken")}],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function(data){
                var responseData = JSON.parse(data);
                var items = me.state.items;
                responseData.forEach(function(journeyData){
                    var elementList = JSON.parse(journeyData?.elementList);
                    var journeyElements = [];
                    elementList.forEach(function(elementData){
                        elementData.userId = me.props.user.userId;
                        elementData.journeyId = journeyData.journeyId;
                        elementData.journeyName = journeyData.journeyName;
                        elementData.name = elementData.elementName;
                        elementData.description = elementData.elementDescription;
                        if(elementData.elementType === Skilltron.model.Journey.LearningItemType.MODULE && (elementData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM || elementData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE)){
                            var isElementPresent = items.some(x => x.moduleId == elementData.elementId);
                            if(isElementPresent){
                                return;
                            }
                        }
                        if(elementData.elementType === Skilltron.model.Journey.LearningItemType.MODULE || elementData.elementType === Skilltron.model.Journey.LearningItemType.ARTIFACTS){
                            elementData.moduleId = elementData.elementId;
                            elementData["drillDownData"] = new Skilltron.model.skill.LearnerSkillModule(elementData);
                        }
                        else{
                            elementData["drillDownData"] = {};
                        }
                        elementData.drillDownData.journeyId = journeyData.journeyId;
                        elementData.drillDownData.elementType = elementData.elementType;
                        elementData.drillDownData.usersParticipating = [];
                        elementData.drillDownData.instructorHead = "";
                        elementData.startDate = elementData.launchDate;
                        elementData.endDate = elementData.launchDate;
                        journeyElements.push(new Skilltron.model.TrainingModuleItem(elementData));
                    })

                        items = items.concat(journeyElements);
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            items: items
                        });
                })
            }
        })
        getDripJourneyDetails.submitRequest();

    },

    getModuleData: function (moduleId, popup) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.loading")
        });
        var getModuleDetailOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModuleDetailsSummaryForSkillMaster/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var responseData = JSON.parse(data);
                responseData.isEnrolledAlready = true;
                responseData.batchInfo = null;
                var moduleData = new Skilltron.model.skill.LearnerSkillModule(responseData);
                moduleData.activities = [];
                moduleData.discoverabilityData.moduleTags = moduleData.discoverabilityData.moduleTags.map(function (moduleTag) {
                    moduleTag.value = moduleTag.tagId, moduleTag.label = moduleTag.tagName;
                    return moduleTag;
                });
                me.renderModuleDetails(moduleData, popup);
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        getModuleDetailOperation.submitRequest();
    },

    getArtifactData: function(moduleId, popup){
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("common.loading")
        });
        var getArtifactDataOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var responseData = JSON.parse(data);
                responseData.shareLink = "";
                var moduleData = new Skilltron.model.ArtifactModule.getArtifactModuleData(responseData);
                me.renderModuleDetails(moduleData, popup);
                Skilltron.app.AppHelper.hideLoadingMask();
            }
        });
        getArtifactDataOperation.submitRequest();
    },

    checkAndRenderModule: function(element, popup){
        if(element?.journeyId > 0){
            if(element.elementType === Skilltron.model.Journey.LearningItemType.MODULE){
                this.getModuleData(parseInt(element.moduleId), popup);
            }
            else if(element.elementType === Skilltron.model.Journey.LearningItemType.ARTIFACTS){
                this.getArtifactData(element.moduleId);
            }
            else{
                Skilltron.app.AppHelper.navigateToUrl("/l/landingpage/fullscreen/developmentPlan/1/{0}".format(element.journeyId));
            }
        }
        else{
            this.renderModuleDetails(element, popup);
        }
    },

    getClassroomModulesImInstructing: function (selectedReportee) {
        var me = this;
        var queryParams = {
            userIds : selectedReportee,
            startDate: this.getMonthBoundaryDate(true),
            endDate: this.getMonthBoundaryDate(false)
        };
        var getUserTrainingEvents = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/instructors/ilt-modules"),
            parameterString: JSON.stringify(queryParams),
            callback: function (data) {
                if (data != null) {
                    var apiResponse = JSON.parse(data);
                    if (me.props.userContext === Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) {
                        me.parseDataForAdminContext(data);
                    } else {
                        var calendarEntries = me.curateData(data, true, true);

                        var groupBymoduleIdAndDate = calendarEntries.groupBy(function (item) {
                            return me.getGroupByArray(item);
                        });

                        var trainingCalendarItems = groupBymoduleIdAndDate.map(function (item) {
                            var calendarEventForFirstUser = item.values[0];
                            calendarEventForFirstUser.drillDownData["usersParticipating"] = [];
                            calendarEventForFirstUser.drillDownData["usersParticipatingIds"] = [];
                            item.values.forEach(function (userModuleInfo) {
                                calendarEventForFirstUser.drillDownData.usersParticipating.push(userModuleInfo.userFullName)
                                calendarEventForFirstUser.drillDownData.usersParticipatingIds.push(userModuleInfo.userId)
                            });
                            return new Skilltron.model.TrainingModuleItem(calendarEventForFirstUser);
                        });
                        var items = me.state.items;
                        items = items.concat(trainingCalendarItems);
                        me.setState({
                            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                            items: items,
                            fetchingSelectedReporteesData: false,
                            managerTypeDefinitions: apiResponse.managerTypeDefinitions
                        });

                    }
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
            }
        });

        this.setState({
            fetchingSelectedReporteesData: true
        }, function () {
            getUserTrainingEvents.submitRequest();
        });
    },

    curateData: function (data, isInstructor, isEnrolledModules,includeFiltersInResponse) {
        var moduleData = JSON.parse(data).moduleItems;
        var calendarEntries = [];
        moduleData.forEach(function (calendarEntry, index) {
            calendarEntry["description"] = calendarEntry.moduleDescription;
            calendarEntry["name"] = calendarEntry.moduleName;
            calendarEntry["drillDownData"] = new Skilltron.model.skill.LearnerSkillModule(calendarEntry);
            calendarEntry["name"] = (calendarEntry.batchInfo) ? calendarEntry.batchInfo.batchName: calendarEntry.moduleName;
            calendarEntry.drillDownData["includeFiltersInResponse"] = includeFiltersInResponse;
            calendarEntry.drillDownData["isEnrolledAlready"] = (this.state.selectedReportee.value !== -1 && isEnrolledModules);
            calendarEntry.drillDownData["instructorHead"] = (isInstructor) ? S.getLocaleText("trainerView.calendarView.instructorLabel") : "";
            calendarEntry.drillDownData["isEnrolledInSkill"] = (this.state.selectedReportee.value !== -1 && (isEnrolledModules || calendarEntry.isEnrolledInSkill));
            switch (calendarEntry.moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                    calendarEntry["startDate"] = calendarEntry.moduleDate;
                    calendarEntry["endDate"] = calendarEntry.moduleDate;
                    calendarEntries.push(calendarEntry);
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                    var metaInformation = JSON.parse(calendarEntry.metaInformation);
                    calendarEntry["startDate"] = metaInformation.scheduledDate;
                    calendarEntry.drillDownData["liveClassConfig"] = calendarEntry.liveClassConfig;
                    calendarEntry["endDate"] = moment(metaInformation.scheduledDate).add(metaInformation.sessionDuration, 'minutes').toDate();
                    calendarEntries.push(calendarEntry);
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                    /*calendarEntry.classRoomSessions.forEach(function (entry) {
                        var dateObject = {
                            startDate: moment(entry.sessionStartDate).format("MM/DD/YYYY HH:mm"),
                            endDate: moment(entry.sessionEndDate).format("MM/DD/YYYY HH:mm")
                        };
                        var calendarItemClone = Object.assign({}, calendarEntry);
                        var calendarEvent = Object.assign(calendarItemClone, dateObject);
                        calendarEntries.push(calendarEvent);
                    });*/
                    calendarEntry["startDate"] = (calendarEntry.batchInfo) ? calendarEntry.batchInfo.batchStartDate : calendarEntry.moduleDate;
                    calendarEntry["endDate"] = (calendarEntry.batchInfo) ? calendarEntry.batchInfo.batchEndDate : calendarEntry.moduleDate;
                    calendarEntry["batchId"] = calendarEntry?.batchInfo?.batchId;
                    calendarEntry["sessionId"] = calendarEntry?.batchInfo?.sessionId;
                    calendarEntries.push(calendarEntry);
                    break;
            }
        }, this);

        return calendarEntries
    },

    onEnrolled: function(updatedModuleData){
        var removedElement = this.state.items.findAndRemove(x => x.moduleId == updatedModuleData.moduleId && x.journeyId !=0
                                        && (x.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM
                                            || x.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE));
        if(removedElement){
            var items = this.state.items;
            updatedModuleData.moduleName = updatedModuleData.name;
            updatedModuleData.moduleDescription = updatedModuleData.description;
            var updatedModule = this.curateData(JSON.stringify({moduleItems: [updatedModuleData]}), false, true);
            var me = this;
            var groupBymoduleIdAndDate = updatedModule.groupBy(function (item) {
                return me.getGroupByArray(item);
            });

            var trainingCalendarItem = groupBymoduleIdAndDate.map(function (item) {
                var calendarEventForFirstUser = item.values[0];
                calendarEventForFirstUser.drillDownData["usersParticipating"] = [];
                calendarEventForFirstUser.drillDownData["usersParticipatingIds"] = [];
                item.values.forEach(function (userModuleInfo) {
                    calendarEventForFirstUser.drillDownData.usersParticipating.push(userModuleInfo.userFullName)
                    calendarEventForFirstUser.drillDownData.usersParticipatingIds.push(userModuleInfo.userId)
                });
                return new Skilltron.model.TrainingModuleItem(calendarEventForFirstUser);
            });
            var updatedItems = items.concat(trainingCalendarItem)
            this.setState({
                items: updatedItems
            })
        }
    },


    getGroupByArray (item) {
        let groupByArr = [item.moduleId, item.startDate];
        if(item?.sessionId)
            groupByArr.push(item?.sessionId)
        else if (item?.batchId)
            groupByArr.push(item?.batchId)
        return groupByArr;
    },

    fetchReporteesData: function (onComplete) {
        onComplete = onComplete || Utils.emptyFn;

        var me = this;
        var getUserTrainingEvents = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getMyReportees"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var reportees = JSON.parse(data);
                /*var managerTypesWithReportees = [];
                reportees.forEach(function(reporteeData){
                    me.state.managerTypeDefinitions.forEach(function(managerTypeData){
                        if (reporteeData.managerTypeId === managerTypeData.managerTypeId){
                            managerTypesWithReportees.push(managerTypeData);
                        }
                    })
                });*/
                me.setState({
                    reporteesDropdownData: reportees,
                    //managerTypeDefinitions: managerTypesWithReportees
                }, function () {
                    onComplete.call(me);
                });
            }
        });

        getUserTrainingEvents.submitRequest();
    },

    parseDataForAdminContext: function (data) {
        var adminData = JSON.parse(data);
        var trainingCalendarItems = adminData.modules.map(function (item) {
            return new Skilltron.model.TrainingModuleItem(item);
        });

        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            items: trainingCalendarItems,
            breakdownFields: adminData.organizationMetaField,
            selectedBreakdownFieldId: adminData.selectedBreakdownFieldId,
            breakdownFieldValues: adminData.organizationMetaValues,
            selectedBreakdownFieldValue: adminData.selectedBreakdownFieldValue
        });
    },

    /*getServiceUrl: function () {
        switch (this.props.userContext) {
            case Skilltron.app.AppHelper.UserContexts.LEARNER:
                return "api/module/getTrainingCalendarDetailsForLearner";
            case Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR:
                return "api/module/getTrainingCalendarDetailsForAdministrator/{0}/{1}".format(this.state.selectedBreakdownFieldId, this.state.selectedBreakdownFieldValue);
            case Skilltron.app.AppHelper.UserContexts.SKILLMASTER:
                return "api/module/getTrainingCalendarDetailsForSkillMaster";
        }
    },

    getServiceListUrl: function () {
     switch (this.props.userContext) {
     case Skilltron.app.AppHelper.UserContexts.LEARNER:
     return "api/module/getAllTrainingCalendarDetailsForLearner";
     case Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR:
     return "api/module/getAllTrainingCalendarDetailsForAdministrator/{0}/{1}".format(this.state.selectedBreakdownFieldId, this.state.selectedBreakdownFieldValue);
     case Skilltron.app.AppHelper.UserContexts.SKILLMASTER:
     return "api/module/getAllTrainingCalendarDetailsForSkillMaster";
     }
     },

    trainingModuleItemClickHandler: function (trainingModuleItem) {
         if (this.props.userContext != Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR && trainingModuleItem.isLiveModule == 0) {
         Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(trainingModuleItem.moduleId));
         }
        if (this.props.userContext != Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) {
            this.setState({
                selectedModule: trainingModuleItem,
                moduleLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
            });

            var me = this,
                methodName = this.isSkillMaster() ? "getModuleDetailsSummaryForSkillMaster" : "getModuleDetailsSummaryForLearner",
                modelClass = this.isSkillMaster() ? Skilltron.model.skill.SkillModule : Skilltron.model.skill.LearnerSkillModule;

            var getModulesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/{0}/{1}".format(methodName, trainingModuleItem.moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var moduleDetails = JSON.parse(data);
                    var module = new modelClass(moduleDetails);
                    me.setState({
                        moduleLoadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        moduleData: module,
                        selectedModule: trainingModuleItem
                    })
                }
            });
            getModulesOperation.submitRequest();
        }
    },

    isSkillMaster: function () {
        return this.props.userContext === Skill.app.AppHelper.UserContexts.SKILLMASTER;
    },

    hideModuleOverlay: function () {
        this.setState({
            selectedModule: "",
            moduleData: null
        });
    },*/

    renderModuleDetails: function (module,popup) {
        if (module.instructorHead && module.instructorHead !== "") {
            var param = {
                skillId: module.skillId,
                skillName: module.skillName,
                programId: module.programId,
                programName: module.programName,
                skillPermissions: this.props.user.skillPermissions
            };
            var meta = Skilltron.model.skill.SkillModule.getEncodedMetaForModuleUrl(param);
            localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.SELECTED_BATCH_ID, module.batchInfo.batchId);
            localStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.SELECTED_TAB, 2);
            var actionUrl = "/classroom/create/{0}/{1}/2/{2}".format(module.skillId, module.moduleId, meta);
            // Pretending this as Notification, to reuse the method to update the UserContext in AppContainer
            Skilltron.app.AppHelper.fire("corporateflow:learnerNotificationClicked", new Skilltron.model.notification.NotificationEntity({
                expectedUsercontext: Skilltron.app.AppHelper.UserContexts.SKILLMASTER,
                actionUrl: actionUrl
            }));
            return;
        }
        var overlayCls = "";
        if (this.isSkillMaster() && !module.isEnrolledAlready && !module.includeFiltersInResponse &&
            !this.props.user.hasContext([Skilltron.app.AppHelper.UserContexts.LEARNER])) {
            overlayCls = "skill-master-view";
        }

        if (!module.isEnrolledAlready) {
            module.batchInfo = null;
        }

        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay " + overlayCls}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                includeFiltersInResponse={module.includeFiltersInResponse}
                                                                                userContext={this.props.userContext}
                                                                                user={this.props.user}
                                                                                onEnrolled={this.onEnrolled}
                                                                                onModuleOpen={this.openModule.bind(null,module)}
                                                                                onPopupclose={()=>{popup.click=true;}}
                                                                                isCalendarView={true}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    openModule: function (element) {
        if(element.isArtifact()) {
            Skilltron.app.AppHelper.navigateToUrl(element.getShareUrl(Skilltron.model.Artifact.ViewSource.JOURNEY, false), false);
        }
    },

    isSkillMaster: function () {
        return this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER;
    },

    getMonthRange: function (isPreviuosMonth, {fromRange, toRange}) { 
        return  isPreviuosMonth 
            ? 
            getPreviousMonthDate(fromRange, true) 
            : 
            getNextMonthDate(toRange, false)
    },
    
    handleMonthChange: function(calendarAction) {
        const isPreviousMonth = calendarAction === calendarActions.GET_PREVIOUS_MONTH;
        const { timePeriod = null, selectedReportee } = this.state;
        const currentDate = localStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.CALENDAR_ACTIVE_DATE);

        if(timePeriod && !isWithInRange(currentDate,timePeriod?.fromRange,timePeriod?.toRange) && selectedReportee.value !== -1){
            
            const range = this.getMonthRange(isPreviousMonth, timePeriod);
            const rangeValue = isPreviousMonth ? this.rangeLabels.FROM : this.rangeLabels.TO;
            const updatedTimePeriod = { ...timePeriod, [rangeValue]:range , monthToFetch: range};
            
            this.setState({
                timePeriod: updatedTimePeriod
            },()=>this.fetchDataForTrainingCalendar(selectedReportee));
        }
    },

    getMonthBoundaryDate: function (isStartDate = false){
        const { timePeriod } = this.state;
        if(timePeriod?.monthToFetch){
            return isStartDate ? getDateInIsoFormat(getCurrentMonthDate(timePeriod?.monthToFetch, true)) : getDateInIsoFormat(getCurrentMonthDate(timePeriod?.monthToFetch,false))
        }
        return isStartDate ? getDateInIsoFormat(timePeriod?.fromRange) : getDateInIsoFormat(timePeriod?.toRange) 
    },

    rangeLabels:{
        FROM: 'fromRange',
        TO: 'toRange'
    }
});
