import DisprzSort from "../../../components/disprz-components/Sort/DisprzSort";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";
import SortMenu from "../../../components/SortMenu";
import SearchBarForWidget from "../SearchBarForWidget";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.pendingCourses");

const PendingCoursesView = React.createClass({
    mixins: [SkilltronUI.mixin.SessionPersisterMixin, SkilltronUI.mixin.LogglyMixin],
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        updateWidgetTitle: React.PropTypes.func,
        updateWidgetCount: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
        updateWidget: React.PropTypes.func,
        isDashboardView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            updateWidgetTitle: Utils.emptyFn,
            updateWidgetCount: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            isFullScreen: false,
            updateWidget: Utils.emptyFn,
            isDashboardView: false
        };
    },

    getInitialState: function () {
        var sessionInitialState = this.getSessionInitialState();
        return {
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            pendingCourseItems: [],
            fetched: false,
            offset: 0,
            limit: 10,
            fetchingMore: false,
            totalCount: 0,
            selectedSortType: sessionInitialState.selectedSortType,
            showFilterOptions: false,
            applicableFilters: [],
            selectedFilters: sessionInitialState.selectedFilters,
            filteredCount: 0,
            textToSearch: "",
            viewMode: Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED,
            moduleTypesCount: {},
            selectedSortBy: this.props.user.getDefaultMyToDoSortBy(),
            selectedSortOrder: this.props.user.getDefaultMyToDoSortOrder()?.toLowerCase()
        };
    },

    //Mandatory method for SessionPersisterMixin
    getSessionStateVariableMap: function () {
        var map = {};
        map[Skilltron.app.StaticDataHelper.LearnerViewCachedItems.todoWidget] = {
            "selectedSortType": {
                initialValue: Skilltron.model.skill.SkillModule.getDefaultSortForToDoList(this.props.user)
            },
            "selectedFilters": {
                initialValue: {}
            }
        };
        return map;
    },

    getMockPendingCourses: function () {
        var mockPendingCourses = [];
        for (var i = 0; i < this.state.limit; i++) {
            mockPendingCourses.push(new Skilltron.model.skill.SkillModule({moduleId: "loading" + i}));
        }
        return mockPendingCourses;
    },

    componentWillUnmount: function () {
        Skilltron.app.LiveSessionsHelper.unbind("liveclass:started", this.checkAndUpdateCurrentLiveClassId);
        Skilltron.app.LiveSessionsHelper.unbind("liveclass:ended", this.checkAndRemoveLivemodule);
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.onNewModuleEnrollment);
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
    },

    componentDidMount: function () {
        Skilltron.app.LiveSessionsHelper.bind("liveclass:started", this.checkAndUpdateCurrentLiveClassId);
        Skilltron.app.LiveSessionsHelper.bind("liveclass:ended", this.checkAndRemoveLivemodule);
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.onNewModuleEnrollment);
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView, this);

        if(this.props.isDashboardView && !this.props.isFullScreen) {
            this.onWidgetInView("pendingCourses");
        }
        
        if (this.props.isFullScreen) {
            let selectedFilters = this.state.selectedFilters;
            delete selectedFilters.moduleType;
            this.setState({
                selectedFilters
            }, function () {
                var filterQueryString = this.getQueryStringFromSelectedFilters();
                this.getToDoList(true, false, filterQueryString);
            })
        }

    },

    onNewModuleEnrollment: function () {
        this.clearStateAndCall(this.getToDoList.bind(null, true));
    },

    removeUnEnrolledModule: function (unEnrolledModuleId) {
        var currentModulesInTodo = this.state.pendingCourseItems;
        var newModulesInTodo = currentModulesInTodo.filter(function (todoModule) {
            return todoModule.moduleId !== unEnrolledModuleId
        });
        this.setState(function (state) {
            return {
                pendingCourseItems: newModulesInTodo,
                totalCount: state.totalCount - 1,
                loadingState: newModulesInTodo.length === 0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            }
        });
        this.props.updateWidgetCount(this.state.totalCount);
    },

    componentWillReceiveProps: function (nextProps) {
        if (nextProps.isFullScreen !== this.props.isFullScreen) {
            if (nextProps.isFullScreen) {
                this.clearStateAndCall(this.getToDoList.bind(null, true));
            }
        }

    },

    clearStateAndCall: function (callback) {
        var initialState = {
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            pendingCourseItems: [],
            fetched: false,
            offset: 0,
            limit: 10,
            fetchingMore: false,
            filteredCount: 0
        };
        this.setState(initialState, callback);
    },

    onWidgetInView: function (widgetId) {
        if (widgetId === "pendingCourses") {
            if (!this.state.fetched) {
                this.logInitialTime(this.props.user, this.props.logInfo);
                var filterQueryString = this.getQueryStringFromSelectedFilters();
                this.getToDoList(true, false, filterQueryString);
            }
        }
    },

    renderSearchBar: function () {
        return <SearchBarForWidget triggerSearch={this.triggerSearch} ctrCls={"widget-search"}/>
    },

    getToDoList(isInitialLoad, toResetScrollPosition, filterQueryString, isTabChange = false) {
        var me = this;
        toResetScrollPosition = Boolean(toResetScrollPosition);
        filterQueryString = filterQueryString || "";
        if (isInitialLoad) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
                fetched: true
            });
        } else {
            this.setState({
                fetchingMore: true
            });
        }
        var limit = this.props.isFullScreen ? 15 : this.state.limit;
        var offset = this.state.offset;
        var sortBy = this.state.selectedSortType?.value ? this.state.selectedSortType.value : "";
        var searchText = this.state.textToSearch;
        var timeZoneOffset = moment().utcOffset();
        var getToDoListOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getPagedToDoList?limit={0}&offset={1}&sortBy={2}&timeZoneOffset={3}&searchText={4}{5}".format(limit, offset, sortBy, timeZoneOffset, searchText, filterQueryString)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            loggingEnabled: this.props.user.isLoggingEnabled(),
            logSender: "MyPendingCourses",
            dbPointer: this.props.user.dbPointer,
            callback: function (response) {
                me.logLoadedTime()
                var data = JSON.parse(response);
                var todoResponse = data.pendingModules,
                    pendingCourseItems = [].concat(me.state.pendingCourseItems);
                var totalCount = me.state.totalCount === 0 ? data.totalCount : me.state.totalCount;
                var filteredModuleCount = data.selfPacedModuleCount + data.moocModuleCount + data.iltModuleCount + data.liveModuleCount;
                var viewMode = 1;
                var moduleTypesCount = {
                    selfPacedModuleCount: data.selfPacedModuleCount,
                    moocModuleCount: data.moocModuleCount,
                    classroomModuleCount: data.iltModuleCount,
                    liveModuleCount: data.liveModuleCount
                }
                if (todoResponse) {
                    todoResponse.forEach(function (module) {
                        module = new Skilltron.model.skill.LearnerSkillModule(module);
                        if (Skilltron.model.User.isLearner(me.props.userContext)) {
                            module.setAllLearnerModules(pendingCourseItems); // Populate the REFERENCE to allLearnerModules here itself
                        }
                        pendingCourseItems.push(module);
                    });
                    if (!isTabChange) {
                        if (moduleTypesCount.selfPacedModuleCount > 0) {
                            viewMode = 1;
                        } else if (moduleTypesCount.liveModuleCount > 0) {
                            viewMode = 2;
                        } else if (moduleTypesCount.moocModuleCount > 0) {
                            viewMode = 3;
                        } else if (moduleTypesCount.classroomModuleCount > 0) {
                            viewMode = 4;
                        }
                        if (me.state.viewMode !== viewMode) {
                            var filterStringValue = me.getQueryStringFromSelectedFilters(viewMode);
                            me.clearStateAndCall(me.getToDoList.bind(null, true, true, filterStringValue, true));
                            me.setState({
                                viewMode
                            });
                            return;
                        }
                    }
                    if (isInitialLoad) {
                        me.setState({
                            pendingCourseItems: pendingCourseItems,
                            loadingState: (filteredModuleCount > 0) ?
                                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                            offset: pendingCourseItems.length,
                            totalCount: totalCount,
                            applicableFilters: me.state.applicableFilters.length > 0 ? me.state.applicableFilters : me.getModelledFilters(data.filtersApplicable),
                            filteredCount: data.filteredCount,
                            isFilterApplied: filterQueryString.length > 0,
                            moduleTypesCount: moduleTypesCount,
                        });
                    } else {
                        me.setState({
                            pendingCourseItems: pendingCourseItems,
                            fetchingMore: false,
                            offset: pendingCourseItems.length,
                            totalCount: totalCount,
                            isFilterApplied: filterQueryString.length > 0
                        });
                    }

                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
                var additionalItemsToRender = [me.renderFilter(), me.renderSort()];
                var otherItemsOnWidgetTopBar = [me.renderFilter(), me.renderSort()];
                if(me.props.user.isLearnerDashboardEnabled()) {
                    otherItemsOnWidgetTopBar.unshift(me.renderSearchBar());
                    additionalItemsToRender.unshift(me.renderSearchBar());
                }
                var isEmptyWidget =  me.state.filteredCount === 0 && !me.state.isFilterApplied;
                var onRender = {
                    isEmptyWidget: isEmptyWidget,
                    showViewAll: me.state.pendingCourseItems.length > 0,
                    additionalItemsToRender: isEmptyWidget ? [] : additionalItemsToRender,
                    fullscreenAdditionalItems: isEmptyWidget ? [] : otherItemsOnWidgetTopBar,
                    includeSearchFilter: !isEmptyWidget 
                };
                me.props.onRendered(onRender);
                me.props.updateWidgetCount(totalCount);
                if (toResetScrollPosition) {
                    me.refs.horizontalScroller && me.refs.horizontalScroller.resetScrollPosition();
                }
            }
        });
        getToDoListOperation.submitRequest();
    },

    getModelledFilters: function (filters) {
        return filters.map(function (filter) {
            if (filter.filterSection === "dueDate" || filter.filterSection === "enrolledDate") {
                filter.filterName = this.getFilterNameBasedOnDateType(filter);
            }
            if (filter.filterSection === "moduleType") {
                filter.filterName = this.getFilterNameBasedOnModuleType(filter);
            }
            if (filter.filterSection === "status") {
                filter.filterName = this.getFilterNameBasedOnStatus(filter);
            }
            return filter;
        }, this);
    },
    getFilterNameBasedOnStatus: function (filter) {
        switch (filter.filterValueId) {
            case 0:
                return S.getLocaleText("todoList.filterSections.moduleNotStarted");
            case 1:
                return S.getLocaleText("todoList.filterSections.moduleInProgress");
        }
    },
    getFilterNameBasedOnModuleType: function (filter) {
        var skillModuleClass = Skilltron.model.skill.SkillModule;
        var moduleTypesAndNames = skillModuleClass.getModuleTypesAndNames();
        switch (filter.filterValueId) {
            case skillModuleClass.ModuleTypes.SELFPACED:
                return moduleTypesAndNames.find(function (moduleDetail) {
                    return moduleDetail.moduleType === skillModuleClass.ModuleTypes.SELFPACED
                }).typeName;
            case skillModuleClass.ModuleTypes.LIVE:
                return moduleTypesAndNames.find(function (moduleDetail) {
                    return moduleDetail.moduleType === skillModuleClass.ModuleTypes.LIVE
                }).typeName;
            case skillModuleClass.ModuleTypes.MOOC:
                return moduleTypesAndNames.find(function (moduleDetail) {
                    return moduleDetail.moduleType === skillModuleClass.ModuleTypes.MOOC
                }).typeName;
            case skillModuleClass.ModuleTypes.CLASSROOM:
                return moduleTypesAndNames.find(function (moduleDetail) {
                    return moduleDetail.moduleType === skillModuleClass.ModuleTypes.CLASSROOM
                }).typeName;
        }
    },
    getFilterNameBasedOnDateType: function (filter) {
        return Skilltron.model.DateFilterOptionTypesNew.getLabel(filter.filterValueId);
    },
    renderFilter: function () {
        return (<SkilltronUI.util.ModalGroupedFilter
            ctrCls={"todo-filter-ctr"}
            maxCountToDisplay={this.props.user.isLearnerDashboardEnabled() ? 9 : 0}
            key="todo-filter"
            user={this.props.user}
            userContext={this.props.userContext}
            filterOptions={this.state.applicableFilters}
            onFilterUpdate={this.onFilterUpdate}
            onFilterApply={this.onFilterApply}
            isFilterApplied={this.state.isFilterApplied}
            selectedFilters={this.state.selectedFilters}
            filterSections={this.getFilterSectionsAsObjects()}
            filterTitle={S.getLocaleText("todoList.filterSections.filterTitle")}
            sortByFieldForSection={{enrolledDate: "value", dueDate: "value"}}
        />);
    },
    getFilterSectionsAsObjects: function () {
        var filterSections = [
            {
                sectionId: "moduleProvider",
                title: S.getLocaleText("todoList.filterSections.moduleProviderTitle")
            },
            {
                sectionId: "programs",
                title: S.getLocaleText("common.conditionalPrograms")
            },
            {
                sectionId: "skills",
                title: S.getLocaleText("common.conditionalSkill")
            },
            {
                sectionId: "status",
                title: S.getLocaleText("todoList.filterSections.statusTitle")
            },
            {
                sectionId: "enrolledDate",
                title: S.getLocaleText("todoList.filterSections.enrolledDateTitle")
            },
            {
                sectionId: "dueDate",
                title: S.getLocaleText("todoList.filterSections.dueDateTitle")
            }
        ];
        if (!this.props.isFullScreen) {
            filterSections.unshift({
                sectionId: "moduleType",
                title: S.getLocaleText("todoList.filterSections.moduleTypeTitle")
            })
        }
        return filterSections;

    },

    onFilterUpdate: function (updatedFilterSelections) {
        this.setState({
            selectedFilters: updatedFilterSelections
        });
    },

    onFilterApply: function () {
        var queryStringWithFilters = this.getQueryStringFromSelectedFilters();
        var filterQueries = Object.keys(this.state.selectedFilters).length == 0;
        var isFilterApplied = Boolean(queryStringWithFilters);
        this.setState({
            isFilterApplied: isFilterApplied
        });
        this.clearStateAndCall(this.getToDoList.bind(null, true, true, queryStringWithFilters, filterQueries));
    },

    getQueryStringFromSelectedFilters: function (viewMode = this.state.viewMode) {
        var filterQueryString = this.props.isFullScreen ? ("&moduleType=" + viewMode) : "";
        var filterQueries = Object.keys(this.state.selectedFilters);
        filterQueries.forEach(function (query) {
            filterQueryString += "&";
            filterQueryString += query + "=" + this.state.selectedFilters[query].map(function (val) {
                return val.value
            }).join(",");
        }, this);
        return filterQueryString;
    },

    checkAndUpdateCurrentLiveClassId: function (liveSessions) {
        if (!liveSessions || liveSessions.length === 0) {
            return;
        }

        var liveSessionObject = liveSessions[0]; // Showing only 1 session for now
        var toUpdate = false;
        if (liveSessionObject && liveSessionObject.liveSessionId) {
            var availableModules = this.state.pendingCourseItems;
            availableModules.forEach(function (module) {
                if (module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE && liveSessionObject.liveSessionId == module.moduleId) {
                    var index = availableModules.findIndex(function (item) {
                        return item.moduleId == module.moduleId;
                    });
                    if (index != 0) {
                        availableModules.splice(index, 1);
                        module.setLiveNow(true);
                        availableModules.unshift(module);
                        toUpdate = true;
                    }
                }
            });
        }
        if (toUpdate) {
            this.setState({
                pendingCourseItems: availableModules
            })
        }
    },

    checkAndRemoveLivemodule: function (liveSessions) {
        var toUpdate = false;
        if (!liveSessions || liveSessions.length === 0) {
            return;
        }
        var liveSessionIds = liveSessions.map(function (elem) {
            return elem.liveSessionId;
        });
        var availableModules = this.state.pendingCourseItems;

        var liveModulesInToDo = availableModules.filter(function (module) {
            return module.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE;
        });
        liveModulesInToDo.forEach(function (liveModule) {
            if (liveSessionIds.contains(liveModule.moduleId)) {
                var removedModule = availableModules.findAndRemove(function (module) {
                    return module.moduleId === liveModule.moduleId;
                });
                if (removedModule) {
                    toUpdate = true;
                }
            }
        });
        if (toUpdate) {
            this.setState({
                pendingCourseItems: availableModules
            });
        }
    },

    callBackOnShowMore: function () {
        var isFiltersApplied = Object.keys(this.state.selectedFilters).length > 0;
        var countToCheck = isFiltersApplied ? this.state.filteredCount : this.state.totalCount;
        var filterQueryString = this.getQueryStringFromSelectedFilters();
        var moduleTypes = Skilltron.model.skill.SkillModule.ModuleTypes;
        if (!isFiltersApplied) {
            switch (this.state.viewMode) {
                case moduleTypes.SELFPACED:
                    countToCheck = this.state.moduleTypesCount.selfPacedModuleCount;
                    break;
                case moduleTypes.LIVE:
                    countToCheck = this.state.moduleTypesCount.liveModuleCount;
                    break;
                case moduleTypes.MOOC:
                    countToCheck = this.state.moduleTypesCount.moocModuleCount;
                    break;
                case moduleTypes.CLASSROOM:
                    countToCheck = this.state.moduleTypesCount.classroomModuleCount;
                    break;
            }
        }
        if (this.state.pendingCourseItems.length < countToCheck && !this.state.fetchingMore) {
            this.getToDoList(false, false, filterQueryString, true);
        }
    },

    triggerSearch: function (searchText) {
        if (searchText && searchText.target) {
            searchText = searchText.target.value || '';
        } else if (typeof searchText !== 'string') {
            searchText = '';
        }
        
        this.setState({
            textToSearch: searchText || ""
        }, function () {
            var filterQueryString = this.getQueryStringFromSelectedFilters();
            this.clearStateAndCall(this.getToDoList.bind(null, true, true, filterQueryString));
        })
    },

    render: function () {
        if (this.props.isFullScreen) {
            if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY) {
                return this.renderEmptyPendingCoursesInFullScreen();
            }
            return this.renderPendingCoursesInFullScreen();
        }
        var isLoading = this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE;
        var toRender = (
            <div
                className={"full-height module-category pending-courses-row {0}".format(this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING ? "loading-view" : "")}>
                {/* {this.renderModuleActivityToComplete()} */}
                <SkilltronUI.util.HorizontalScroller ref="horizontalScroller" ctrCls="module-listing-scrolling-element"
                                                     isLoading={isLoading}>
                    <div
                        className={"module-listing {0}".format(this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING ? "loaded" : "")}
                        ref="listingEl">
                        {this.renderPendingCourseList("full-screen-pending-course-item pending-courses", isLoading)}
                        {this.state.fetchingMore ? this.renderPendingCourseList("full-screen-pending-course-item pending-courses", true) : ""}
                    </div>
                </SkilltronUI.util.HorizontalScroller>
            </div>
        )
        return (
            <div ref="todoCtr" className="landing-page-todo-ctr">
                <div className={"pending-courses-container"}>
                    {
                        this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                            ? toRender
                            : (<SkilltronUI.util.EmptyDataView
                                displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noContentAvailable")}
                                ctrCls={"empty-learner-widget-view"}
                                displayAddBtn={false}
                                iconCls="empty-learner-widget"
                                isNewIcon={true}/>)
                    }
                </div>
            </div>

        );
    },

    getSortOptions: function () {
        const enrollmentDateOrderOptions = [{
            value: "Desc",
            label: S.getLocaleText("todoList.sortOptions.descending"),
        }, {
            value: "Asc",
            label: S.getLocaleText("todoList.sortOptions.ascending"),
        }]

        const dueDateOrderOptions = [{
            value: "Asc",
            label: S.getLocaleText("todoList.sortOptions.descending"),
        }, {
            value: "Desc",
            label: S.getLocaleText("todoList.sortOptions.ascending"),
        }]

        return [
            {
                value: "recentlyAccessed",
                label: S.getLocaleText("todoList.sortOptions.recentlyAccessed"),
                orderOptions: []
            },
            {
                value: "dueDate",
                label: S.getLocaleText("todoList.sortOptions.dueDateSort"),
                orderOptions: dueDateOrderOptions
            },
            {
                value: "enrollmentDate",
                label: S.getLocaleText("todoList.sortOptions.enrollmentDateSort"),
                orderOptions: enrollmentDateOrderOptions
            }
        ]
    },

    renderSort: function () {
        if(this.props.user.isLearnerDashboardEnabled())
            return this.renderSortForDashboard();
        const {selectedSortType} = this.state;
        return <SortMenu
            options={this.getSortOptions()}
            selectedOption={selectedSortType}
            onSelectOption={this.selectSortType}/>
    },

    selectSortType: function (selectedSortOption) {        
        var filterQueryString = this.getQueryStringFromSelectedFilters();
        var callbackFunction = this.getToDoList.bind(this, true, true, filterQueryString);
        this.setState({
            selectedSortType: selectedSortOption
        }, this.clearStateAndCall.bind(this, callbackFunction));
    },

    getSortOptionsForDashBoard: function() {
        let sortOptions = [
            {
                label: S.getLocaleText("todoList.sortOptions.recentlyAccessed"),
                id: "recentlyAccessed"
            },
            {
                label: S.getLocaleText("todoList.sortOptions.dueDateSort"),
                id: "dueDate",
                asc: {
                    label: S.getLocaleText("todoList.sortOptions.descending"),
                    id: "dueDateAsc"
                },
                desc: {
                    label: S.getLocaleText("todoList.sortOptions.ascending"),
                    id: "dueDateDesc"
                }
            },
            {
                label: S.getLocaleText("todoList.sortOptions.enrollmentDateSort"),
                id: "enrollmentDate",
                asc: {
                    label: S.getLocaleText("todoList.sortOptions.ascending"),
                    id: "enrollmentDateAsc"
                },
                desc: {
                    label: S.getLocaleText("todoList.sortOptions.descending"),
                    id: "enrollmentDateDesc"
                }
            }
        ]
        return sortOptions;
    },

    selectSortTypeForDashboard: function(sortItem, sortOrder) {
        var filterQueryString = this.getQueryStringFromSelectedFilters();
        var callbackFunction = this.getToDoList.bind(this, true, true, filterQueryString);
        var selectedSortOption = {value: `${sortItem}${sortOrder && sortOrder == "desc"? String(sortOrder).charAt(0).toUpperCase() + String(sortOrder).slice(1) : ""}`};
        this.setState({
            selectedSortType: selectedSortOption,
            selectedSortBy: sortItem,
            selectedSortOrder: sortOrder,
        }, this.clearStateAndCall.bind(this, callbackFunction));
    },

    renderSortForDashboard: function () {
        
        return <DisprzSort 
            uniqueId={1739775557115}  
            by={this.state.selectedSortBy}
            order={this.state.selectedSortOrder}
            ctrCls={"my-to-do-sort"}
            items={this.getSortOptionsForDashBoard()}
            onSort={this.selectSortTypeForDashboard}/>
    },

    renderModuleDetails: function (module) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay skill-explore-module-detail"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                isExploreView={false}
                                                                                onEnrolled={this.updateModuleState}
                                                                                user={this.props.user}/>
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },
    renderPendingCourseList: function (ctrCls, isLoading) {
        var pendingCourseItems = isLoading ? this.getMockPendingCourses() : this.state.pendingCourseItems;
        if (pendingCourseItems.length > 7 && !this.props.isFullScreen) {
            pendingCourseItems = pendingCourseItems.slice(0, 7)
        }
        return (pendingCourseItems.map(function (course, index) {
            //var module = new Skilltron.model.skill.LearnerSkillModule(course);
            var moduleItemClick = Utils.emptyFn;
            if (course.isInWaitlist) {
                moduleItemClick = this.renderModuleDetails;
            }
            var showUnEnrolledButton = course.isUserSelfEnrolledToModule();
            if (course.isClassRoomModule() && course.batchInfo.status === Skilltron.model.skill.SkillModule.States.COMPLETED) {
                showUnEnrolledButton = false;
            }
            if (course.isLiveModule()) {
                course.isEnrolledInSkill = true; // Since enrolled in skill only can be listed in Pending courses view, marking it as true
            }
            return <SkilltronUI.view.corporate.ModuleListItem
                user={this.props.user}
                ctrCls={ctrCls}
                renderLoadingItem={this.state.loadingState ===
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                userContext={this.props.userContext}
                showUnEnrolledButton={showUnEnrolledButton}
                onModuleItemClick={moduleItemClick}
                moduleData={course} isDueDateNeeded={true}
                canAccessModule={!course.isInWaitlist}
                onUnEnrolling={this.removeUnEnrolledModule}
                isProgressBarNeeded={true}
                isStatusInfoNeeded={false}
                isTypeDurationNeeded={false}
                key={course.moduleId}
                isFullScreen={true}
                showAsToCompleteItem={false}
                haveTabs={this.props.isFullScreen}
            />
        }, this));
    },

    renderEmptyPendingCoursesInFullScreen: function () {
        return <div className="empty-pending-course text-center center-message">
            <AppIcon iconCls="icon-empty-search" ctrCls="search-icon" isNewIcon={true}/>
            <div className="empty-msg-head">{S.getLocaleText("todoList.emptytodoView.noSearchResult")}</div>
            <div className="empty-msg">{S.getLocaleText("todoList.emptytodoView.noMatchingMsg")}</div>
        </div>
    },

    renderTabs() {
        let moduleTypesCount = this.state.moduleTypesCount;
        let tabs = [{
            iconCls: "-",
            name: "{0} ({1})".format(S.getLocaleText("skillDetailedView.moduletypes.selfpaced"), moduleTypesCount.selfPacedModuleCount ? moduleTypesCount.selfPacedModuleCount : 0,),
            ctrCls: "self-paced-tab",
            active: this.state.viewMode === 1,
            disabled: moduleTypesCount.selfPacedModuleCount === 0,
            data: 1,
            tabUniqueId: `pending-course-1743698318167-selfpaced`
        }, {
            iconCls: "-",
            ctrCls: "self-paced-tab",
            name: "{0} ({1})".format(S.getLocaleText("skillDetailedView.moduletypes.live"), moduleTypesCount.liveModuleCount ? moduleTypesCount.liveModuleCount : 0,),
            active: this.state.viewMode === 2,
            disabled: moduleTypesCount.liveModuleCount === 0,
            data: 2,
            tabUniqueId: `pending-course-1743698318168-live`
        }, {
            iconCls: "-",
            ctrCls: "self-paced-tab",
            name: "{0} ({1})".format(S.getLocaleText("skillDetailedView.moduletypes.moocModule"), moduleTypesCount.moocModuleCount ? moduleTypesCount.moocModuleCount : 0,),
            active: this.state.viewMode === 3,
            disabled: moduleTypesCount.moocModuleCount === 0,
            data: 3,
            tabUniqueId: `pending-course-1743698318169-mooc`
        }, {
            iconCls: "-",
            name: "{0} ({1})".format(S.getLocaleText("skillDetailedView.moduletypes.classroom"), moduleTypesCount.classroomModuleCount ? moduleTypesCount.classroomModuleCount : 0,),
            ctrCls: "self-paced-tab",
            active: this.state.viewMode === 4,
            disabled: moduleTypesCount.classroomModuleCount === 0,
            data: 4,
            tabUniqueId: `pending-course-1743698318160-classroom`
        }];
        return (
            <TabbedComponent
                ctrCls="col-xs-12 new-tabs-container"
                uniqueId="pending-course-1743610673497"
                tabs={tabs} onTabSelection={this.changeTab}/>);
    },

    changeTab(tabIndex, viewMode) {
        this.setState({
            viewMode: viewMode,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        }, function () {
            let filterQueryString = this.getQueryStringFromSelectedFilters();
            this.clearStateAndCall(this.getToDoList.bind(null, true, true, filterQueryString, true));
        });
    },

    renderPendingCoursesInFullScreen: function () {
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var moduleFullScreenCardSize = {
            height: 340,
            width: 230,
            margin: 15
        }; //Refer .full-screen-module-list-item in _CorporateLandingPageView.scss
        return (
            <div className="pending-courses-full-screen-ctr">
                {this.renderTabs()}
                <Scrollbars onScrollFrame={this.handleFullScreenPagination} className={"fullscreen-pending-course"}>
                    <div className="flex-row-with-wrap pending-course-list-ctr">
                        {this.renderPendingCourseList("fullscreen-pending-course-item", isLoading)}
                        {this.state.fetchingMore && this.state.pendingCourseItems.length > 0 ?
                            <SkilltronUI.util.LoadingMore/> : ""}
                    </div>
                </Scrollbars>
            </div>
        )
    },

    handleFullScreenPagination: function (frame) {
        if (frame.top >= 0.9 && !this.state.fetchingMore) {
            this.callBackOnShowMore();
        }
    },

    constructTodoData: function (toDoItem) {
        var remainingDays = moment(toDoItem.moduleDueDate).diff(moment(), "days");
        if (remainingDays < 0) {
            remainingDays = 0;
        }
        var todoObject = toDoItem;
        switch (toDoItem.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                todoObject.moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.classroom");
                todoObject.iconCls = "icon-whiteboard";
                var messageText = "";
                if (!toDoItem.isSurveyTaken) {
                    messageText = S.getLocaleText("todoList.surveyYetToTaken")
                } else {
                    /*if (toDoItem.premoduleCount > 0 && toDoItem.postmoduleCount > 0) {
                        messageText = S.getLocaleText("todoList.classroomModule.preReadAndPostReadMessage")
                            .format(toDoItem.premoduleCount, toDoItem.postmoduleCount);
                    } else*/
                    if (toDoItem.premoduleCount > 0) {
                        messageText = S.getLocaleText("todoList.classroomModule.preReadMessage")
                            .format(toDoItem.premoduleCount, this.getActivityString(toDoItem.premoduleCount));
                    } else if (toDoItem.postmoduleCount > 0) {
                        messageText = S.getLocaleText("todoList.classroomModule.postReadMessage")
                            .format(toDoItem.postmoduleCount, this.getActivityString(toDoItem.postmoduleCount));
                    }
                }
                todoObject.actionText = messageText;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                todoObject.moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.selfpaced");
                todoObject.iconCls = "icon-self-paced";
                todoObject.actionText = S.getLocaleText("todoList.selfPacedModule.remainingActivitiesMessage")
                    .format(toDoItem.uncompletedCount, this.getActivityString(toDoItem.uncompletedCount));
                todoObject.remainingDays = remainingDays;
                todoObject.activityCount = toDoItem.activityCount;
                todoObject.completedActivitiesCount = toDoItem.completedActivitiesCount;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                todoObject.moduleTypeName = "{0} {1}".format(toDoItem.moocCourseProviderName,
                    S.getLocaleText("skillDetailedView.moduletypes.moocModule"));
                todoObject.iconCls = "icon-mooc2";
                todoObject.actionText = S.getLocaleText("todoList.moocModule.remainingActivitiesMessage")
                    .format(toDoItem.moocCourseProviderName);
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                todoObject.moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.live");
                todoObject.iconCls = "icon-live-interaction";
                todoObject.id = toDoItem.lessonId;
                todoObject.actionText = S.getLocaleText("todoList.liveModule.missedMessage");
                break;
        }
        return todoObject;
    },

    getActivityString: function (count) {
        return count === 1 ? S.getLocaleText("common.activity") : S.getLocaleText("common.activities");
    }

});

SkilltronUI.view.corporate.pendingCourses.PendingCoursesView = withUniqueId(PendingCoursesView, "pending-course-view-1743610069583")