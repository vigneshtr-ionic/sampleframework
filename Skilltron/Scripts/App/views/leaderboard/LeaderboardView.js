import DisprzToggleSwitch from "../../components/disprz-components/ToggleSwitch/DisprzToggleSwitch";
import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";
import { WidgetsInLeaderboard } from "../../model/enum/LeaderboardTypes";
import SearchBarForWidget from "../corporate/SearchBarForWidget";
import LeaderboardViewForDashboard from "./LeaderboardViewForDashboard";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.leaderboard");

const LeaderboardView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.SessionPersisterMixin, SkilltronUI.mixin.LogglyMixin],

    additionalItemsToRenderList:{},
    contestHeight: "",

    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number.isRequired,
        onClose: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        programId: React.PropTypes.number,
        updateWidgetTitle: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
        isDashboardView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            programId: 0,
            onClose: Utils.emptyFn,
            liveModuleLessonIds: [],
            updateWidgetTitle: Utils.emptyFn, //Widget Props
            onRendered: Utils.emptyFn,//Widget Props,
            isFullScreen: false,
            isDashboardView: false
        };
    },

    getInitialState: function () {
        var sessionInitialState = this.getSessionInitialState();
        var LeaderboardConfig = this.props.user.getLeaderboardConfiguration();
        const isFilterApplied = Object.keys(sessionInitialState.selectedFilters).length > 0 
        return {
            leaderboardData: [],
            userDefinedFieldCollection: sessionInitialState.userDefinedFieldCollection,
            loadingMore: false, // Used for CORP flow
            userDefinedFieldsLoading: 0,
            currentUserData: null,
            showLeaderBoardSettingsPopup: false,
            activeLeaderboardLogTab:0,
            fromIndex: 0,
            searchText: "",
            fromTimePeriod: sessionInitialState.fromTimePeriod,
            leaderBoardFilters: sessionInitialState.leaderBoardFilters,
            leaderBoardFilterSections: sessionInitialState.leaderBoardFilterSections,
            selectedFilters: sessionInitialState.selectedFilters,
            skillIds: sessionInitialState.skillIds,
            filterkey: new Date().valueOf(),
            isFilterApplied: isFilterApplied,
            isFilterTriggered: sessionInitialState.isFilterTriggered,
            isFilterCleared: sessionInitialState.isFilterCleared,
            showContestParticipantsDetails: false,
            urlToLoad: "",
            canShowBadges: this.props.user.getContestsConfig().enabled === true && LeaderboardConfig.defaultViewState === "badges",
            canShowUserDetailPopup:false,
            selecteduserDetails:[],
            selectedUserLeaderboardDetail:[],
            isDataLoading:false,
            redeemptionUrl:"",
            initialContestLoading:true,
            updateKey: new Date().valueOf(),
            customTimePeriod: sessionInitialState.customTimePeriod,
            topThreeLeaderboardData: []
        };
    },
    timePeriodOptionTypes: {
        OVERALL: 1,
        CURRENT_MONTH: 2,
        PREVIOUS_MONTH: 3,
        LAST_3_MONTHS: 4,
        LAST_1_YEAR: 5
    },
    leaderboardLogTabs:{
        MY_POINTS:1,
        RULEBOOK:2
    },

    //Mandatory method for SessionPersisterMixin
    getSessionStateVariableMap: function (){
        var map={};
        map[Skilltron.app.StaticDataHelper.LearnerViewCachedItems.leaderboardWidget]={
            "userDefinedFieldCollection":{
                initialValue:[],
                isDeeplyNested:true
            },
            "fromTimePeriod":{
                initialValue:{value:this.getInitialTimePeriod()}
            },
            "customTimePeriod":{
                initialValue:{}
            },
            "leaderBoardFilters":{
                initialValue:[]
            },
            "leaderBoardFilterSections":{
                initialValue:[]
            },
            "selectedFilters":{
                initialValue:this.getInitialSelectedFilters()
            },
            "skillIds":{
                initialValue:[]
            },
            "isFilterTriggered":{
                initialValue:false
            },
            "isFilterCleared":{
                initialValue:false
            }
        }
        return map;
    },

    getInitialTimePeriod: function () {
        var currentDate = moment();
        var initialTimePeriod = {
            fromYear: currentDate.year(),
            fromMonth: currentDate.startOf('quarter').month() + 1,
            toYear: currentDate.year(),
            toMonth: currentDate.endOf('quarter').month() + 1
        } 
       return initialTimePeriod;
    },

    getInitialSelectedFilters: function () {
        var selectedFilters = {};
        var initialTimePeriod = this.getInitialTimePeriod();
        selectedFilters[Skilltron.model.LeaderboardFilterTypes.TIME_PERIOD] = [{
            isSelectable: true,
            label: S.getLocaleText("corpLandPageView.leaderboardView.thisQuarterLabel").format(moment().startOf('quarter').format('DD MMM')),
            value: "timeperiod{0}{1}-{2}".format(this.selectedFilterOption.THIS_QUARTER,Skilltron.model.LeaderboardFilterTypes.TIME_PERIOD, JSON.stringify(initialTimePeriod))
        }];

        return selectedFilters;
    },

    componentDidMount: function () {
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView, this);
        this.searchText = "";
        if (this.props.isFullScreen) {
            this.getUDFFields();
        }
    },

    componentWillUnmount: function () {
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
        this.additionalItemsToRenderList = null;
    },

    onWidgetInView: function (widgetId) {
        var leaderboardConfig = this.props.user.getLeaderboardConfiguration();
        var isLeaderboardDisabled = leaderboardConfig.toDisableLeaderboardView || false;
        if(isLeaderboardDisabled){
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            },function(){
                this.props.onRendered(this.additionalItemsToRenderList)
            })
        }
        else if (widgetId === "leaderboard") {
            if (!this.state.fetched) {
                this.logInitialTime(this.props.user, this.props.logInfo);
                this.getUDFFields();
            }
        }
    },

    getMockLeaderboardUsers: function () {
        var mockUsers = [];
        var mockUser = function (userId) {
            return {
                userFullName: "",
                userId: userId,
                userImage: "",
                userMetaFields: [
                    {
                        allowedValues: [],
                        fieldCondition: null,
                        fieldId: "",
                        fieldName: "",
                        fieldType: "String",
                        fieldValue: "",
                        isMandatory: false
                    }
                ],
                userRank: 0,
                userScore: 0
            }
        };
        for (var i = 0; i <= 10; i++) {
            mockUsers.push(mockUser(i + "mock"))
        }
        return mockUsers;
    },

    getUDFFields: function () {
        var me = this;
        var hasUDFInCache=me.state.userDefinedFieldCollection.length>0;
        this.setState({
            fetched: true
        });
        var leaderboardConfig = this.props.user.getLeaderboardConfiguration();
        var defaultFields = leaderboardConfig.leaderboardFields.filter(function (field) {
            return field.defaultToUserValue === true || field.displayed === true;
        });
        var defaultFieldIds = defaultFields.map(function (field) {
            return field.fieldId;
        });
        if (defaultFieldIds.length > 0 && !hasUDFInCache) {
            var userMetaInfo = me.props.user.metaInformation;
            var getUserDefinedFields = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/admin/getUserDefinedFieldsbyIds"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(defaultFieldIds),
                callback: function (data) {
                    var userDefinedFieldData = JSON.parse(data);
                    var userDefinedFieldCollection = Skilltron.model.UserDefinedField.getCuratedUserDefinedFieldCollection(userDefinedFieldData, leaderboardConfig, userMetaInfo);
                    me.setState({
                        userDefinedFieldsLoading: 1,
                        userDefinedFieldCollection: userDefinedFieldCollection
                    }, function () {
                        me.getLeaderboardData(false);
                    });

                }
            });
            getUserDefinedFields.submitRequest();
        } else {
            me.setState({
                userDefinedFieldsLoading: 1
            }, function () {
                me.getLeaderboardData(false);
            });
        }
    },

    renderSearchBar: function () {
        return <SearchBarForWidget triggerSearch={this.onSearchSubmit} ctrCls={"widget-search"}/>
    },

    getLeaderboardData: function (fromSearch) {
        var me = this;
        this.setState({
            loadingMore: true,
            loadingState: this.state.leaderboardData.length === 0 || (!this.props.isDashboardView && this.state.isFilterTriggered) ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
        });

        var fromYear = 0,
            fromMonth = 0,
            toYear = 0,
            toMonth = 0,
            skillIds = [],
            filterDataCriteria=[];
        if (!this.state.isFilterCleared) {
            if (this.state.fromTimePeriod) {
                fromYear = this.state.fromTimePeriod?.value?.fromYear || 0;
                fromMonth = this.state.fromTimePeriod?.value?.fromMonth || 0;
                toYear = this.state.fromTimePeriod?.value?.toYear || 0;
                toMonth = this.state.fromTimePeriod?.value?.toMonth || 0;
            }
            if (this.state.skillIds.length > 0) {
                skillIds = this.state.skillIds;
                skillIds.forEach(function(skillId){
                    filterDataCriteria.push({skillIds : skillId});
                });
            }

            this.state.userDefinedFieldCollection.forEach(function (field) {
                field.fieldValues = field.fieldValues.filter(x => x !== 0);
                if (field.fieldValues && field.fieldValues.length > 0) {
                        filterDataCriteria.push({fieldId: field.fieldId, fieldValue: field.fieldValues.toString()});
                }
            });
        }

        var apiUrl = this.props.user.isPostgreSQLLeaderboardEnabled() ? "api/leaderboard/ranks" : "api/analytics/getLeaderboardDetails";
        var params = {
            offset : this.state.fromIndex,
            fetchCount: 20,
            fromYear: fromYear,
            fromMonth: fromMonth,
            toYear: toYear,
            toMonth: toMonth,
            searchText: this.state.searchText
        };
        var paramsUrl = Skilltron.activity.model.CompletionFunnelsDrilldownModel.getModuleAnalyticsQueryString(params, filterDataCriteria);

        var urlWithParams = "{0}?{1}".format(apiUrl, paramsUrl);
        var finalServiceUrl = this.props.user.isPostgreSQLLeaderboardEnabled()
        ?Skilltron.app.AppHelper.getModularMonolithApiUrl(urlWithParams)
        :Skilltron.app.AppHelper.getAnalyticsMicroServiceAPIUrl(urlWithParams);

        var getLeaderboardData = new Heuristix.AjaxCaller({
            serviceUrl: finalServiceUrl,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                me.logLoadedTime()
                var leaderboardData = JSON.parse(data);
                leaderboardData.currentUserData.userMetaFields = [];
                leaderboardData.allUsers.forEach(function(user){
                    user.userMetaFields = [];
                    return user;
                });
                var allUsers = [];
                if (me.state.fromIndex > 0) {
                    var newUsers = leaderboardData.allUsers;
                    allUsers = me.state.leaderboardData.concat(newUsers);
                    me.setState({
                        currentUserData: leaderboardData.currentUserData,
                        leaderboardData: allUsers,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        loadingMore: false,
                        fromIndex: allUsers.length,
                        searchText: fromSearch ? me.searchText : ""
                    });

                } else {
                    allUsers = leaderboardData.allUsers;
                    var topThreeLeaderboardData = allUsers.filter(user => [1,2,3].contains(user.userRank))
                    
                    var newCurrentUserData = leaderboardData.currentUserData;
                    if (newCurrentUserData !== null && newCurrentUserData.userRank === null) {
                        newCurrentUserData.userRank = "-";
                    }
                    me.setState({
                        currentUserData: newCurrentUserData,
                        leaderboardData: allUsers,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        loadingMore: false,
                        fromIndex: allUsers.length,
                        totalUsersCount: leaderboardData.totalUsersCount,
                        searchText: fromSearch ? me.searchText : "",
                        minYear: leaderboardData.minYear,
                        topThreeLeaderboardData: fromSearch? me.state.topThreeLeaderboardData  : topThreeLeaderboardData
                    }, function () {
                        me.getFiltersForLearner();
                        me.additionalItemsToRenderList = {
                            showViewAll: me.state.fromIndex > 0,
                            additionalItemsToRender: [
                                ...(me.props.isDashboardView ? [me.renderSearchBar()] : []),
                                me.renderFilter(), me.renderLeaderboardSettingsButton()],
                            additionalItemsForHeaderToRender: [...(me.props.isDashboardView ? [me.renderToggleOptionForDashboard(WidgetsInLeaderboard.LEADERBOARD)] : [])]
                        };
                        
                        if(me.state.canShowBadges){
                            me.props.onRendered({
                                additionalItemsForHeaderToRender: [...(me.props.isDashboardView ? [me.renderToggleOptionForDashboard(WidgetsInLeaderboard.BADGES)] : [])]
                            });
                        }
                        else{
                            me.props.onRendered(me.additionalItemsToRenderList);
                        }
                    });
                }
            }
        });
        getLeaderboardData.submitRequest();
    },

    renderFilter: function () {
        if (this.state.leaderBoardFilters.length > 0) {
            var selectedFilters = this.state.selectedFilters;
            var allowedSelectedFilters = Object.keys(selectedFilters).reduce(function(obj, key) { // Filtering selectedFilters for not including Default filter count..
                if (selectedFilters[key][0]?.notAllowedToDisplay !== true){
                    obj[key] = selectedFilters[key];
                }
                return obj;
            }, {});
            return (<SkilltronUI.util.ModalGroupedFilter
                ctrCls={"leadeboard-filter-ctr"}
                key={"leaderboard-filter-{0}".format(this.state.filterkey)}
                user={this.props.user}
                userContext={this.props.userContext}
                filterOptions={this.state.leaderBoardFilters}
                onFilterUpdate={this.onFilterUpdate}
                onFilterApply={this.onFilterApply}
                isFilterApplied={this.state.isFilterApplied}
                selectedFilters={allowedSelectedFilters}
                filterSections={this.state.leaderBoardFilterSections}
                filterTitle={S.getLocaleText("corpLandPageView.leaderboardView.filterHeaderLabel")}
            />);
        } else {
            return null;
        }
    },

    renderToggleOptionForDashboard: function (selectedWidget) {
        var { user } = this.props;
        var { canShowBadges, loadingState } = this.state;
        // var selectedWidget = canShowBadges ? WidgetsInLeaderboard.BADGES : WidgetsInLeaderboard.LEADERBOARD
        var isLoading = loadingState == SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        var leaderboardConfig = user.getLeaderboardConfiguration();
        var isLeaderboardDisabled = leaderboardConfig.toDisableLeaderboardView || false;
        // var currentUserData=isLoading ? leaderboardData[0] : this.props.currentUserData;
        var isContestAndBadgedEnabled = user.getContestsConfig().enabled === true;
        var me = this;
        
        if(!isLeaderboardDisabled && isContestAndBadgedEnabled && !isLoading){
            var toggleOptions = [
                {
                    id: WidgetsInLeaderboard.LEADERBOARD,
                    label: S.getLocaleText("corpLandPageView.leaderBoard")
                },
                {
                    id: WidgetsInLeaderboard.BADGES,
                    label: S.getLocaleText("corpLandPageView.badges")
                }
            ]
            
            return <DisprzToggleSwitch 
                    uniqueId={1736279290261}
                    items={toggleOptions}
                    ctrCls={"toggle-menu"}
                    size={"small"}
                    onChange={(e,item) => {
                        me.toggleLeaderBoardToBatches()
                     }}
                     selectedId={selectedWidget}
                    />
        }
            
    },

    onFilterUpdate: function (updatedFilterSelections) {
        var leaderBoardFilters = this.state.leaderBoardFilters;
        var userDefinedFieldcollection = this.state.userDefinedFieldCollection;
        var leaderBoardFilterTabs = this.leaderBoardFilterTabs();
        var cloneOfSelectedFilter = this.state.selectedFilters;
        var me = this;
        var filteredByFromTime = updatedFilterSelections[Skilltron.model.LeaderboardFilterTypes.TIME_PERIOD];
        if (filteredByFromTime) {
             filteredByFromTime.splice(0,filteredByFromTime.length - 1);
        }
        userDefinedFieldcollection.forEach(function (field, index) {
            var udfId = index+Skilltron.model.LeaderboardFilterTypes.USER_DEFINED_FIELD
            var filteredByUDF = updatedFilterSelections[udfId]; 
            if (filteredByUDF) {
                var allSelectedFilter = filteredByUDF.find(function (updatedFilter) {
                    return this.getFilteredValue(updatedFilter.value, true) === 0
                }, this);

                var udfKey = "udf{0}{1}-0".format(index, leaderBoardFilterTabs[index+2].filterType)
                var isSelectAllExists = cloneOfSelectedFilter[udfId]?.find(x => x.value === udfKey);

                if(allSelectedFilter){
                    if(isSelectAllExists){
                        if(filteredByUDF.length !== field.allowedValues.length){
                            filteredByUDF.findAndRemove(function (filter) {
                                return me.getFilteredValue(filter.value, true) === 0
                            });
                        }
                    }
                    else{
                        var selectedFilterKey = allSelectedFilter.value.split('-')[0];
                        filteredByUDF = [];
                        updatedFilterSelections[udfId] = [];
                        leaderBoardFilters.forEach(function(filter){
                            var filterValueId = filter.filterValueId.split('-'); 
                            if(selectedFilterKey === filterValueId[0]){
                                filteredByUDF.push({
                                    isSelectable: true,
                                    label: filter.filterName,
                                    value: filter.filterValueId
                                })
                            }
                        })
                        updatedFilterSelections[udfId] = filteredByUDF;
                    }
                }
                else{
                    if(isSelectAllExists){ 
                        updatedFilterSelections[udfId] = [];
                    }
                    else{
                        if(filteredByUDF.length === field.allowedValues.length - 1){
                            filteredByUDF.splice(0, 0, {
                                isSelectable: true,
                                label: "All",
                                value: udfKey
                            })
                        }
                    }
                }
             }
        }, this);
        this.setState({
            selectedFilters: updatedFilterSelections,
            leaderBoardFilters: leaderBoardFilters,
            customTimePeriod: null
        },this.updateCustomFilter);
    },

    getFilteredValue: function (value, toReturnAsNumber) {
        return toReturnAsNumber === true ? Number(value.split('-')[1]) : value.split('-')[1];
    },

    onFilterApply: function () {
        var selectedFilters = this.state.selectedFilters;
        var currentFilterIds = Object.assign([], selectedFilters);
        var isFilterCleared = currentFilterIds.length === 0;
        var filters = [], fromTimePeriod = {};
        var filteredBySkill = currentFilterIds[Skilltron.model.LeaderboardFilterTypes.SKILL];
        var filteredByFromTimePeriod = currentFilterIds[Skilltron.model.LeaderboardFilterTypes.TIME_PERIOD];
        if (filteredBySkill) {
            filteredBySkill.forEach(function (item) {
                filters.push(this.getFilteredValue(item.value, true))
            }, this);
        }
        if (filteredByFromTimePeriod) {
            if(this.state.customTimePeriod && Object.keys(this.state.customTimePeriod).length > 0){
                fromTimePeriod= {value:{
                    fromMonth : this.state.customTimePeriod?.fromMonth?.value || 0 ,
                    fromYear : this.state.customTimePeriod?.fromYear?.value || 0 ,
                    toMonth : this.state.customTimePeriod?.toMonth?.value || 0 ,
                    toYear : this.state.customTimePeriod?.toYear?.value || 0 
                }};
            }
            else{    
                var fromTimePeriodValueToBeParsed = this.getFilteredValue(filteredByFromTimePeriod[0].value);
                var fromTimePeriodValue = JSON.parse(fromTimePeriodValueToBeParsed);
                fromTimePeriod = {value: fromTimePeriodValue}
            }
        }
        var userDefinedFieldCollection = this.state.userDefinedFieldCollection;
        if (currentFilterIds.length > 0 || userDefinedFieldCollection.length > 0) {
            userDefinedFieldCollection.forEach(function (field, index) {
                var notAllowedToUpdate = this.getCurrentFieldFromConfig(field);
                var filteredByUDF = currentFilterIds[index+Skilltron.model.LeaderboardFilterTypes.USER_DEFINED_FIELD];
                if (!(notAllowedToUpdate && notAllowedToUpdate.defaultToUserValue && !notAllowedToUpdate.displayed)) { // Checking if Filter is default but Not available to change filter
                    field.fieldValues = [];
                    if (filteredByUDF) {
                        filteredByUDF.forEach(function (item) {
                            field.fieldValues.push(this.getFilteredValue(item.value, true))
                        }, this);
                    }
                }
            }, this);
        }
        this.setState({
            skillIds: filters,
            fromTimePeriod: isFilterCleared ? {} : fromTimePeriod,
            userDefinedFieldCollection: userDefinedFieldCollection,
            isFilterApplied: !isFilterCleared,
            isFilterCleared: isFilterCleared && userDefinedFieldCollection.length === 0,
            isFilterTriggered: true,
            fromIndex: 0,
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            filterkey: new Date().valueOf()
        }, function () {
            this.getLeaderboardData(false);
        })
    },

    getCurrentFieldFromConfig: function (currentField) {
        var leaderboardFieldsConfig = this.props.user.getLeaderboardConfiguration().leaderboardFields;
        return leaderboardFieldsConfig.find(function (fieldConfig) {
            return fieldConfig.fieldId === currentField.fieldId;
        });
    },

    getFiltersForLearner:function(reFetch){
        var me = this;
        Skilltron.app.StaticDataHelper.getSkillsForLearner({
            userName: me.props.user.userName,
            loggingEnabled: me.props.user.isLoggingEnabled(),
            logSender: "MySkillsListing",
            dbPointer: me.props.user.dbPointer
        }, reFetch).then(function (skills) {
            var leaderBoardFilterSections = [];
            var leaderBoardFilters = [];
            var leaderBoardFilterTabs = me.leaderBoardFilterTabs();
            var userDefinedFieldCollection = me.state.userDefinedFieldCollection;
            var selectedFilters = me.state.selectedFilters;
            leaderBoardFilterTabs.forEach(function (filter) {
                leaderBoardFilterSections.push({
                    sectionId: filter.filterType,
                    title: filter.name,
                    ctrCls: filter.cls,
                    toNotAllowSort: true
                });
            });
            if (skills.length > 0) {
                var sortedSkills = Object.assign([], skills);
                sortedSkills.sort(function (s1, s2) {
                    return s1.name.toLowerCase() < s2.name.toLowerCase() ? -1 : (s1.name.toLowerCase() > s2.name.toLowerCase() ? 1 : 0);
                });
                sortedSkills.forEach(function (item) {
                    leaderBoardFilters.push({
                        filterValueId: "skill{0}-{1}".format(leaderBoardFilterTabs[0].filterType, item.skillId),
                        filterName: item.name,
                        filterCount: 0,
                        filterSection: leaderBoardFilterTabs[0].filterType
                    })
                });
            }
            var customTimePeriod = me.getCustomTimePeriodOptions();
            customTimePeriod.forEach((period,index)=>{
                var filterOption = {
                    filterValueId: "timeperiod{0}{1}-{2}".format(index, leaderBoardFilterTabs[1].filterType, JSON.stringify(period.value)),
                    filterName: period.label,
                    filterCount: 0,
                    filterSection: leaderBoardFilterTabs[1].filterType
                };
                if(period?.children) 
                    filterOption.children = period.children;
                leaderBoardFilters.push(filterOption);
            });
            if (userDefinedFieldCollection.length > 0) {
                userDefinedFieldCollection.forEach(function (field, index) {
                    var shouldDisplay = me.getCurrentFieldFromConfig(field);
                    if (field.values.length > 0 && shouldDisplay && shouldDisplay.displayed) {
                        var sortedAllowedValues = Object.assign([], field.allowedValues);
                        var filterKey = leaderBoardFilterTabs[index+2].filterType
                        sortedAllowedValues.sort(function (v1, v2) {
                            // listItemId will be 0 for "All" option, so if that option is encountered moving that first
                            if  (v1.listItemId === 0 && v2.listItemId > 0)  {              
                                return -1;
                            } else if (v1.listItemId > 0 && v2.listItemId === 0) {
                                return 1;
                            } else {
                                // do nothing
                            }

                            return v1.listItemValue.toLowerCase() < v2.listItemValue.toLowerCase() ? -1 :
                                (v1.listItemValue.toLowerCase() > v2.listItemValue.toLowerCase() ? 1 : 0);
                        });
                        sortedAllowedValues.forEach(function (fieldValue, fieldIndex) {
                            leaderBoardFilters.push({
                                filterValueId: "udf{0}{1}-{2}".format(index, filterKey, fieldValue.listItemId),
                                filterName: fieldValue.listItemValue,
                                filterCount: 0,
                                filterSection: filterKey
                            })
                        });
                    }
                    if (field.fieldValues.length > 0 && (!selectedFilters[filterKey] || selectedFilters[filterKey].length === 0)) {
                        var currentSelectedUDFFilter = [{
                            isSelectable: true,
                            notAllowedToDisplay: !(shouldDisplay && shouldDisplay.displayed),
                            value: "udf{0}{1}-{2}".format(index, filterKey, field.fieldValues[0]),
                            label: field.allowedValues.find(function (value) {
                                return value.listItemId === field.fieldValues[0]
                            }).listItemValue
                        }];
                        selectedFilters[filterKey] = currentSelectedUDFFilter;
                    }
                });
            }
            me.setState({
                leaderBoardFilters: leaderBoardFilters,
                leaderBoardFilterSections: leaderBoardFilterSections,
                selectedFilters: selectedFilters
            }, function () {
                me.additionalItemsToRenderList = {
                    showViewAll: me.state.fromIndex > 0,
                    additionalItemsToRender: [
                        ...(me.props.isDashboardView ? [me.renderSearchBar()] : []),
                        me.renderFilter(), me.renderLeaderboardSettingsButton()],
                    additionalItemsForHeaderToRender: [...(me.props.isDashboardView ? [me.renderToggleOptionForDashboard(WidgetsInLeaderboard.LEADERBOARD)] : [])]
                };
                if(me.state.canShowBadges){
                    me.props.onRendered({
                        additionalItemsForHeaderToRender: [...(me.props.isDashboardView ? [me.renderToggleOptionForDashboard(WidgetsInLeaderboard.BADGES)] : [])]
                    });
                }
                else{
                    me.props.onRendered(me.additionalItemsToRenderList);
                }
            })
        });
    },

    leaderBoardFilterTabs: function(){
        var userDefinedFieldCollection = this.state.userDefinedFieldCollection;
        var leaderBoardFilterTabs = [{
            id:1,
            cls:"skill-list",
            filterType:Skilltron.model.LeaderboardFilterTypes.SKILL,
            name: S.getLocaleText("common.conditionalSkills")
        },
        {
            id:2,
            cls:"from-time-period-list",
            filterType:Skilltron.model.LeaderboardFilterTypes.TIME_PERIOD,
            name: S.getLocaleText("corpLandPageView.leaderboardView.timePeriodLabel")
        }];
        if (userDefinedFieldCollection.length > 0) {
            userDefinedFieldCollection.forEach(function (field, index) {
                leaderBoardFilterTabs.push({
                    id:"udf_{0}".format(field.fieldId),
                    cls:"udf-list",
                    filterType:index+Skilltron.model.LeaderboardFilterTypes.USER_DEFINED_FIELD,
                    name: field.fieldName
                })
            });
        }
        return leaderBoardFilterTabs;
    },

    refreshWidgetTopBarRender: function () {
        this.additionalItemsToRenderList = {
            showViewAll: this.state.leaderboardData.length > 0,
            additionalItemsToRender: [
            ...(this.props.isDashboardView ? [this.renderSearchBar()] : []),
                this.renderFilter(), this.renderLeaderboardSettingsButton()],
            additionalItemsForHeaderToRender: [...(this.props.isDashboardView ? [this.renderToggleOptionForDashboard(WidgetsInLeaderboard.LEADERBOARD)] : [])]
        };
        this.props.onRendered(this.additionalItemsToRenderList);
    },
    showFetchingMessage: function () {
        var mockLeaderboardData = this.getMockLeaderboardUsers();
        if(this.props.isDashboardView && this.props.isFullScreen) return <div className=""></div>
        if (this.props.isFullScreen) {
            return this.renderLeaderboardUsersInFullScreen(true, mockLeaderboardData);
        }
        return this.renderNewLeaderboard(true, mockLeaderboardData);
    },

    showEmptyData: function () {
        return (
            <div className="notification-container leaderboard-container">
                <div className="text-center center-message">
                    {S.getLocaleText("notificationView.emptyMessage")}
                </div>
            </div>);
    },

    showData: function () {
        if(this.props.isDashboardView && this.props.isFullScreen) 
            return (<div className="leaderboard-contest-element-block">
                <LeaderboardViewForDashboard 
                    user={this.props.user} 
                    selectedWidget={this.state.canShowBadges ? WidgetsInLeaderboard.BADGES : WidgetsInLeaderboard.LEADERBOARD}
                    renderOnlyXoxoIntegration={this.renderOnlyXoxoIntegration}
                    currentUserData={this.state.currentUserData}
                    isLoading={false}
                    leaderboardData={this.state.leaderboardData}
                    renderTopUsersWithPoints={this.renderTopUsersWithPoints}
                    renderUserListInLeaderboard={this.renderUserListInLeaderboard}
                    onRendered={this.props.onRendered}
                    toggleLeaderBoardToBatches={this.toggleLeaderBoardToBatches}
                    initialContestLoading={this.state.initialContestLoading}
                    additionalItemsForHeaderToRender= {[...(this.props.isDashboardView ? [this.renderToggleOptionForDashboard(WidgetsInLeaderboard.BADGES)] : [])]}
                    renderUserDetialWithPointsInDashboardView={this.renderUserDetialWithPointsInDashboardView}

                    />
                    {this.checkAndRenderLeaderboardLogs(this.state.currentUserData)}
                {(this.state.canShowUserDetailPopup && this.props.user.toShowUserDetails()) && this.renderUserDetailPopup()}
            </div>)
            

        if (this.props.isFullScreen) {
            return this.renderLeaderboardUsersInFullScreen(false, this.state.leaderboardData);
        }
        return this.renderNewLeaderboard(false, this.state.leaderboardData);
    },

    renderContestAndBadges: function(isLoading){
        var contestsConfiguration = this.props.user.getContestsConfig();
        return (
            <div className={"contest-and-badges {0}".format(isLoading ? "loading-view" : "")} style={{height: this.contestHeight}}>
                {
                    isLoading?
                    <div className="show-loading-placeholder"></div>
                    :<SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"contestAdmin"}
                                                                pageUrl={"{0}#/contest-details".format(contestsConfiguration.contestsWebUrl)}
                                                                onMessageReceive={this.reactToContestsMsg} />
                }
            </div>
        )
    },

    loadExternalPage: function(){
        var contestsConfiguration = this.props.user.getContestsConfig();
        if(this.state.showContestParticipantsDetails){
            return <SkilltronUI.util.LocalizedOverlay ctrCls={"learner-participant-list-overlay"}>
                        <div className="contest-listing">
                            <SkilltronUI.view.admin.ExternalPageView user={this.props.user} ref={"contestAdmin"}
                                pageUrl={"{0}#/{1}".format(contestsConfiguration.contestsWebUrl,this.state.urlToLoad)}
                                onMessageReceive={this.reactToContestsMsg} />
                            <AppButton buttonCls="close-button" buttonIconCls="corp-close-icon" isNewIcon={true}
                                   clickHandler={this.unLoadExternalPage}/>
                        </div>
                    </SkilltronUI.util.LocalizedOverlay>
        }
        return "";

    },

    unLoadExternalPage: function(){
        this.setState({
            showContestParticipantsDetails: false,
            urlToLoad: ""
        })
    },

    reactToContestsMsg: function(data){
        data = data || {};
        const themeColor = LogoLoader.getLogoConfig()?.themeColor;
        switch(data.type){
            case "Contest-Listing-Request":
                this.refs.contestAdmin.sendMessage({
                    type: "Contest-admin-access-token",
                    contestAdminData: {
                        accessToken: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken"),
                        languageKey: Skilltron.app.AppHelper.retrieveUserLanguage(),
                        skilltronApi: Skilltron.app.AppHelper.getServerUrl(""),
                        contestApi: Skilltron.app.AppHelper.getContestMicroServiceAPIUrl(""),
                        terminologyInfoString: JSON.stringify(Skilltron.app.TerminologyHelper.getAllTerminology()),
                        themeColor,
                        user: {
                            userId: this.props.user.userId, 
                            userName: this.props.user.userName, 
                            dbPointer: this.props.user.dbPointer,
                            isLearnerDashboardEnabled: this.props.user.isLearnerDashboardEnabled()
                        }
                    }
                });
            break;

            case "contest-iframe-height":
                this.contestHeight = data.height;
                break;

            case "show-data-in-external-iframe":
            case "Contest-Custom-Page-Url-Request":
                this.setState({
                    urlToLoad: data.urlToLoad,
                    showContestParticipantsDetails: true
                })
                break;
            
            case "contest-empty":                
                var leaderboardConfig = this.props.user.getLeaderboardConfiguration();
                var isLeaderboardDisabled = leaderboardConfig.toDisableLeaderboardView || false;
                if(this.state.initialContestLoading && !isLeaderboardDisabled){
                    this.toggleLeaderBoardToBatches();
                }
                break;
        }
    },

    renderNewLeaderboard:function(isLoading,leaderboardData){
        var leaderboardConfig = this.props.user.getLeaderboardConfiguration();
        var isLeaderboardDisabled = leaderboardConfig.toDisableLeaderboardView || false;
        var currentUserData=isLoading ? leaderboardData[0] : this.state.currentUserData;
        var isContestAndBadgedEnabled = this.props.user.getContestsConfig().enabled === true

        return (
            <div className={"leaderboard-wrapper"}>
                {this.loadExternalPage()}
                {!isLeaderboardDisabled && isContestAndBadgedEnabled && !isLoading && this.renderToggleOption()}
                {this.state.canShowBadges
                    ? this.renderContestAndBadges(isLoading)
                    : this.renderLeaderboard(isLoading,leaderboardData)
                }
                {this.checkAndRenderLeaderboardLogs(currentUserData)}
                {(this.state.canShowUserDetailPopup && this.props.user.toShowUserDetails()) && this.renderUserDetailPopup()}
            </div>
        )
    },

    renderTopUsersWithPoints: function (leaderboardData) {
        return (                  
            <div className={"leaderboard-top-users-section item-differentiator"}>
                {this.renderTopUsersSection(leaderboardData)}
                {this.renderLeaderboardBench(leaderboardData)}
            </div>
        )
    },

    renderUserDetialWithPointsInDashboardView: function(user) {
        var uniqueId = `${this.getUniqueId()}-${this.props.user.userId}-1744019867746`
        return <div className="user-detail-for-dashbaord">
            <div className="user-profile-pic" onClick={() => this.showUserDetailPopup(user)}>
                <SkilltronUI.util.ThumbnailImage ctrCls={"user-thumbnail "}
                                        renderText={user.userFullName}
                                        uniqueId={`${uniqueId}-image`}
                                        imageUrl={user.userImage ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(user.userImage) : null}/>
            </div>
            <div className="user-detail">
                <div className="user-name" data-dz-unique-id={`${uniqueId}-user-name`}>
                    {user.userFullName}
                </div>
                <div className="user-rank-point">
                    <div className="user-rank-points-item">
                        <AppIcon isNewIcon={true} iconCls={"leaderboard-ranking-icon"}/>
                        <div className="rank-point-header" data-dz-unique-id={`${uniqueId}-rank-text`}>{S.getLocaleText("common.rank")}</div>
                        <div className="item-value" data-dz-unique-id={`${uniqueId}-rank-value`}>{user.userRank}</div>
                    </div>
                    <div className="user-rank-points-item">
                        <AppIcon isNewIcon={true} iconCls={"leaderboard-points-icon"}/>
                        <div className="rank-point-header" data-dz-unique-id={`${uniqueId}-point-text`}>{S.getLocaleText("moduleDetailedView.listing.pointsText")}</div>
                        <div className="item-value points-higlight" data-dz-unique-id={`${uniqueId}-point-value`} onClick = {(user.userScore > 0) ? this.showUserLeaderboardLog : null}>
                            {user.userScore}
                        </div>
                    </div>
                </div>
            </div>
        </div>
    },

    renderUserCardWithPoints: function (currentUserData, isLoading) {
        return <div className={`current-user-card-ctr ${ this.props.user.canEnableLeaderboardRedeemWorkflow()? '' :   'only-user-detail'}`}>
            {this.props.user.canEnableLeaderboardRedeemWorkflow()
                ? this.renderUserAsCardWithXoxoIntegration(currentUserData,isLoading)
                : this.renderUserAsCard(currentUserData,isLoading,true)}
            </div>
    },

    renderOnlyXoxoIntegration: function (currentUserData,isLoading) {
        if(this.props.user.canEnableLeaderboardRedeemWorkflow()) {
            return this.renderUserAsCardWithXoxoIntegration(currentUserData, isLoading, true);
        }
        return ""
    },

    renderUserListInLeaderboard: function (isLoading, leaderboardData) {
        return (<Scrollbars className={"leaderboard-list-scrollbar"} onScrollFrame={this.handlePaginationOnScroll}>
            <div className="leaderboard-user-listing"> 
                {this.renderNextFewUsersSection(isLoading, leaderboardData)}
            </div>
        </Scrollbars>)
    },

    renderLeaderboard: function(isLoading,leaderboardData) {
        var currentUserData=isLoading ? leaderboardData[0] : this.state.currentUserData;
        var nextFewUsers=this.getNextFewUsers(leaderboardData);

        return (<div className={"leaderboard-container {0}".format(nextFewUsers.length===0 ? "no-next-users" : "")}>
                    <SkilltronUI.util.HorizontalScroller>
                        <div className="scrolling-wrapper">
                            {this.renderTopUsersWithPoints(leaderboardData)}
                            <div className={"next-few-users-section"}>
                                {this.renderNextFewUsersSection(isLoading,nextFewUsers)}
                            </div>
                            {this.renderUserCardWithPoints(currentUserData, isLoading)}
                        </div>
                    </SkilltronUI.util.HorizontalScroller>
                </div>)
    },

    renderToggleOption: function(){
        return  (
            <div className="select-toggle-option">
                <div className={"toggle-option {0}".format(this.state.canShowBadges?"non-selected":"")}>
                    {S.getLocaleText("corpLandPageView.leaderBoard")}
                </div>
                <div className="toggle-btn">
                    <label className="leader-board-toggle">
                        <input className={"{0}".format(this.state.canShowBadges ? "selected" : "")} type="checkbox" onChange={this.toggleLeaderBoardToBatches}/>
                        <span className="slider round"></span>
                    </label>
                </div>
                <div className={"toggle-option {0}".format(this.state.canShowBadges?"":"non-selected")}>
                    {S.getLocaleText("corpLandPageView.badges")}
                </div>
            </div>
        )
    },

    toggleLeaderBoardToBatches: function(){
        this.setState({
            canShowBadges: !this.state.canShowBadges,
            initialContestLoading:false
        },function(){
            if(this.state.canShowBadges){
                this.props.onRendered({
                    additionalItemsForHeaderToRender: [...(this.props.isDashboardView ? [this.renderToggleOptionForDashboard(WidgetsInLeaderboard.BADGES)] : [])]
                });
            }
            else{
                this.props.onRendered(this.additionalItemsToRenderList);
            }
        })
    },

    checkAndRenderLeaderboardLogs: function(currentUserData){
        if(!this.state.activeLeaderboardLogTab || !currentUserData) return "";
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="full-app-overlay leaderboard-logs-overlay">
                <SkilltronUI.view.leaderboard.LeaderboardLogsView
                user={this.props.user}
                userContext={this.props.userContext}
                onClose={this.closeLeaderboardLogs}
                currentUserData={currentUserData}
                leaderboardLogTabs={this.leaderboardLogTabs}
                defaultTab={this.state.activeLeaderboardLogTab}
                />
            </SkilltronUI.util.LocalizedOverlay>

        )
    },
    closeLeaderboardLogs:function(){
        this.setState({
            activeLeaderboardLogTab:0
        });
    },
    renderLeaderboardUsersInFullScreen: function (isLoading, leaderboardData) {
        var currentUserData=isLoading ? leaderboardData[0] : this.state.currentUserData;
        var leaderBoardUsersAsCard = "";
        if (leaderboardData.length === 0) {
            leaderBoardUsersAsCard =<div className="text-center center-message">
                    {S.getLocaleText("corpLandPageView.leaderboardView.noSearchResult")}
                </div>;
        }
        else {
            leaderBoardUsersAsCard = leaderboardData.map(function (user) {
                return this.renderUserAsCard(user, isLoading);
            }, this);
        }
        return (
            <div className="leaderboard-fullscreen-ctr">
                <div className="leaderboard-controls">
                    {!isLoading ? this.renderSearchBox() : ""}
                    {!isLoading ? this.renderFilter() : ""}
                    {!isLoading ? this.renderLeaderboardSettingsButton() : ""}
                </div>
                {this.checkAndRenderSearchInfo()}
                <Scrollbars className={"leaderboard-list-scrollbar"} onScrollFrame={this.handlePaginationOnScroll}>
                    <div className="leaderboard-listing">
                        {leaderBoardUsersAsCard}
                        {this.state.loadingMore && this.state.leaderboardData.length > 0 ?
                            <SkilltronUI.util.LoadingMore/> : ""}
                    </div>
                </Scrollbars>
                {this.checkAndRenderLeaderboardLogs(currentUserData)}
                {(this.state.canShowUserDetailPopup && this.props.user.toShowUserDetails()) &&  this.renderUserDetailPopup()}
            </div>


        );
    },
    renderSearchInfoMsg: function (msg) {
        return (<span>{msg} <b>{" '{0}'".format(this.searchText)}</b></span>)
    },
    checkAndRenderSearchInfo: function () {
        if (this.searchText && !this.state.loadingMore) {
            var message = S.getLocaleText("corpLandPageView.leaderboardView.noSearchResult");
            if (this.state.totalUsersCount !== 0) {
                message = this.renderSearchInfoMsg(S.getLocaleText("corpLandPageView.leaderboardView.searchResult").format(this.state.leaderboardData.length, this.state.totalUsersCount));
            }
            return (
                <div className="search-info">
                    {message}
                    <span className={"clear-search"} onClick={this.clearSearch}>{S.getLocaleText("common.clear")}</span>
                </div>
            );
        }
        return "";
    },
    clearSearch: function () {
        this.searchText = "";
        this.setState({
            fromIndex: 0,
            leaderboardData: [],
            searchText: ""
        }, this.getLeaderboardData.bind(null, false));
    },
    renderSearchBox: function () {
        return (
            <SkilltronUI.util.ExpandingSearchBox
                ctrCls="leaderboard-search"
                value={this.state.searchText}
                onChange={this.onSearchTextChange}
                onKeyDown={this.onSearchKeyDown}
                onSearchSubmit={this.onSearchSubmit}
                isExpanded={true}
                noCollapse={true}
                placeholder={S.getLocaleText("corpLandPageView.leaderboardView.searchByUserPlaceHolderLbl")}
            />
        );
    },
    onSearchTextChange: function (e) {
        this.setState({
            searchText: e.target.value
        });
    },
    onSearchKeyDown: function (e) {
        if (e.keyCode === 13) {
            this.onSearchSubmit();
        }
    },
    onSearchSubmit: function (textToSearch = "") {
        var me = this;
        var previousSearch = this.state.searchText;
        function callback () {
            if (me.state.searchText.trim().length === 0 && previousSearch == "") {
                return;
            } else {
                me.searchText = me.state.searchText;
                me.setState({
                    fromIndex: 0,
                    leaderboardData: []
                }, function () {
                    me.getLeaderboardData(true);
                });
            }
        }

        if(this.props.isDashboardView) {
            textToSearch = textToSearch?.target?.value || '';
            this.setState({
                searchText: textToSearch
            }, ()=> callback())
        }
        else {
            callback();
        }
        
    },
    handlePaginationOnScroll: function (frame) {
        if (frame.top >= 0.9 && !this.state.loadingMore) {
            this.checkCountAndFetchMoreUsers();
        }
    },

    checkCountAndFetchMoreUsers: function () {
        var fromSearch = false;
        if (this.searchText.length !== 0) {
            fromSearch = true;
        }
        if (this.state.leaderboardData.length < this.state.totalUsersCount && !this.state.loadingMore) {
            this.getLeaderboardData(fromSearch);
        }

    },

    navigateToRedeemptionUrl:function(){
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("corpLandPageView.leaderboardView.navigateToRedeemption")});
        var redeemPointsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/leaderboard/getRedemptionUrl"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var data= JSON.parse(response);                
                Skilltron.app.AppHelper.navigateToUrl(data?.url?.redirectUrl);
            }
        });
        redeemPointsOperation.submitRequest();
    },

    renderUserAsCardWithXoxoIntegration: function (user, isLoading, renderOnlyXoxo = false) {
        if(!user) return "";
        var loadingCls = isLoading ? "show-loading-animation" : "";
        var largeUserRankCls = user.userRank > 999 ? "large-rank" : "";
        var thumbnailCtrCls=!this.props.user.toShowUserDetails()?"hide-pointer ":"";
        var thumbnailCls=this.props.user.toShowUserDetails()?" user-details":"";
        var viewLogCtrCls=(!isLoading && user.userScore>0)?" show-logs":"";
        var tooltipText=S.getLocaleText("corpLandPageView.leaderboardView.viewLogsButtonLabel");
        var redeemptionConfig=this.props.user.getLeaderboardConfiguration().redemptionConfig;
        var availablePts=Math.floor(user.pointsAvailable*redeemptionConfig.conversionFactor) ===1 ?S.getLocaleText("corpLandPageView.leaderboardView.leaderboardPtsWithText.singular").format(Math.floor(user.pointsAvailable*redeemptionConfig.conversionFactor)):S.getLocaleText("corpLandPageView.leaderboardView.leaderboardPtsWithText.plural").format(Math.floor(user.pointsAvailable*redeemptionConfig.conversionFactor));
        var redeemedPts=Math.floor(user.pointsRedeemed*redeemptionConfig.conversionFactor) ===1 ? S.getLocaleText("corpLandPageView.leaderboardView.leaderboardPtsWithText.singular").format(Math.floor(user.pointsAvailable*redeemptionConfig.conversionFactor)):S.getLocaleText("corpLandPageView.leaderboardView.leaderboardPtsWithText.plural").format(Math.floor(user.pointsRedeemed*redeemptionConfig.conversionFactor));

        var uniqueId = `${this.getUniqueId()}-1744020644203-xoxo`

        var imageContent=Math.floor(user.pointsAvailable*redeemptionConfig.conversionFactor) > 0 ? (<div className={"img-content congratulation-content {0}".format(loadingCls)} data-dz-unique-id={`${uniqueId}-image`}>
            <img src="Images/leaderboard/redeemPoints.png" alt="" />
            <div className="content-header header-text">{S.getLocaleText("corpLandPageView.leaderboardView.congratulationsLabel")}</div>
            <div className="content-header content-header-background-1">{S.getLocaleText("corpLandPageView.leaderboardView.congratulationsLabel")}</div>
            <div className="content-header content-header-background-2">{S.getLocaleText("corpLandPageView.leaderboardView.congratulationsLabel")}</div>
            <div className="available-text">{S.getLocaleText("corpLandPageView.leaderboardView.availableLabel")}</div>
            <button className="redeem-button" onClick={this.navigateToRedeemptionUrl}>{S.getLocaleText("corpLandPageView.leaderboardView.redeemLabel")}<span>{S.getLocaleText("corpLandPageView.leaderboardView.nowLabel")}</span></button>
            <div className={"available-points {0}".format(loadingCls)} data-dz-unique-id={`${uniqueId}-available-points`}>{availablePts}</div>
            <div className="redeemed-text">{S.getLocaleText("corpLandPageView.leaderboardView.redeemedLabel")}</div>
            <div className={"redeemed-points {0}".format(loadingCls)} data-dz-unique-id={`${uniqueId}-redeemed-points`}>{redeemedPts}</div>
            <div className="xoxo-points" data-dz-unique-id={`${uniqueId}-points-with-text`}>{S.getLocaleText("corpLandPageView.leaderboardView.xoxoPtsWithText").format(Math.floor(50*redeemptionConfig.conversionFactor))}</div> 
        </div>):(
            <div className={"img-content collect-content {0}".format(loadingCls)} data-dz-unique-id={`${uniqueId}-image`}>
                <img src="Images/leaderboard/collectPoints.png" alt="" />
                <div className="content-header header-text">{S.getLocaleText("corpLandPageView.leaderboardView.collectPointsAndRedeem")}</div>
                <div className="content-header content-header-background-1">{S.getLocaleText("corpLandPageView.leaderboardView.collectPointsAndRedeem")}</div>
                <div className="content-header content-header-background-2">{S.getLocaleText("corpLandPageView.leaderboardView.collectPointsAndRedeem")}</div>
                <div className={"available-points {0}".format(loadingCls)} data-dz-unique-id={`${uniqueId}-available-points`}><span>{S.getLocaleText("corpLandPageView.leaderboardView.availableLabel")}</span>{availablePts}</div>
                <div className="redeem-alert-text">{S.getLocaleText("corpLandPageView.leaderboardView.notEnoughPointLabel")}</div>
                <div className="redeemed-text">{S.getLocaleText("corpLandPageView.leaderboardView.redeemedLabel")}</div>
                <div className={"redeemed-points {0}".format(loadingCls)} data-dz-unique-id={`${uniqueId}-redeemed-points`}>{redeemedPts}</div>
        </div>
        );

        var viewLogLinkWithPoints = (user.userScore > 0) ? (
            <SkilltronUI.util.Tooltip message={tooltipText} position={"left"} ctrCls={"achiever-tooltip default-cursor"}>
                {S.getLocaleText("corpLandPageView.leaderboardView.scorePoints").format(user.userScore)}
            </SkilltronUI.util.Tooltip>) : S.getLocaleText("corpLandPageView.leaderboardView.scorePoints").format(user.userScore);
    

        var userContent = (<div className={"user-content {0}".format(loadingCls)}>
                            <div className={"user-thumbnail-ctr {0}".format(thumbnailCtrCls)} onClick={this.showUserDetailPopup.bind(null,user)}>
                                <SkilltronUI.util.ThumbnailImage ctrCls={"user-thumbnail {0} {1}".format(loadingCls,thumbnailCls)}
                                    renderText={user.userFullName}
                                    imageUrl={user.userImage ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(user.userImage) : null}/>
                                <div className={"user-rank {0} {1}".format(largeUserRankCls, loadingCls)}>
                                    {user.userRank}
                                </div>
                            </div>
                            <div className={"user-info {0}".format(loadingCls)}>
                                <div className="user-fullname" title={user.userFullName}>
                                    {user.userFullName}
                                </div>
                                <div className={"user-score {0} {1}".format(loadingCls,viewLogCtrCls)} onClick={(user.userScore > 0) ? this.showUserLeaderboardLog : null}>
                                    {viewLogLinkWithPoints}                            
                                </div>
                            </div>
                        </div>);

 
        return (
            <div className={"leaderboard-user-card-with-xoxo-integration item-differentiator {0}".format(loadingCls)} key={user.userId}>
                {this.props.isDashboardView ? <div className="points-block">{imageContent}</div> : imageContent}
                {!renderOnlyXoxo && userContent}
            </div>
        )

    },

    renderUserAsCard: function (user, isLoading, isHomeView) {
        if(!user) return "";

        var loadingCls = isLoading ? "show-loading-animation" : "";
        var largeUserRankCls = user.userRank > 999 ? "large-rank" : "";
        var thumbnailCtrCls=!this.props.user.toShowUserDetails()?"hide-pointer ":"";
        var thumbnailCls=this.props.user.toShowUserDetails()?" user-details":"";
        isHomeView = Boolean(isHomeView);
        return (
            <div className="leaderboard-user-card item-differentiator" key={user.userId}>
                <div className={"user-content {0}".format(loadingCls)}>
                    <div className={"user-thumbnail-ctr {0}".format(thumbnailCtrCls)} onClick={this.showUserDetailPopup.bind(null,user)}>
                        <SkilltronUI.util.ThumbnailImage ctrCls={"user-thumbnail {0} {1}".format(loadingCls,thumbnailCls)}
                            renderText={user.userFullName}
                            imageUrl={user.userImage ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(user.userImage) : null}/>
                        <div className={"user-rank {0} {1}".format(largeUserRankCls, loadingCls)}>
                            {user.userRank}
                        </div>
                    </div>
                    <div className={"user-info {0}".format(loadingCls)}>
                        <div className="user-fullname" title={user.userFullName}>
                            {user.userFullName}
                        </div>
                        <div className={"user-score {0}".format(loadingCls)}>
                            {S.getLocaleText("corpLandPageView.leaderboardView.scorePoints").format(user.userScore)}
                        </div>
                    </div>
                    {isHomeView && !isLoading && user.userScore>0
                    && <AppButton buttonLabel={S.getLocaleText("corpLandPageView.leaderboardView.viewLogsButtonLabel")} buttonCls="leaderboard-details-btn" clickHandler={this.showUserLeaderboardLog} /> }
                </div>
            </div>
        )

    },

    showUserDetailPopup:function(user){
		if (!this.props.user.toShowUserDetails()) return;
        this.setState({
            selecteduserId:user.userId,
            selectedUserLeaderboardDetail:user,
            canShowUserDetailPopup:true,
            isDataLoading:true
        },function(){
            this.getUserInfo();
        });
    },

    closeUserDetailPopup:function(){
        this.setState({
            canShowUserDetailPopup:false
        });
    },

    getUserInfo: function(){
        var me=this;
        var getUserDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/usermanagement/getUserDetails?inputUserId={0}&checkForAdminAccess={1}"
                .format(this.state.selecteduserId, false)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var user = JSON.parse(data);
                me.setState({
                    selecteduserDetails: user,
                    isDataLoading:false
                });
            }
        });
        getUserDetails.submitRequest();
    },

    renderUserDetailPopup:function(){
        var user=this.state.selectedUserLeaderboardDetail;
        if(!this.state.isDataLoading){
            var toRender=this.state.selecteduserDetails.organizationalMetaDataFields.map(function(userItem){
                return(
                    <div className="user-list" key={userItem.fieldId}>
                        <div className="user-field-name">{userItem.fieldName}</div>
                        <span>:</span>
                        <div className="user-field-value">{userItem.fieldValue}</div>
                    </div>
                );
            });
        }
        return(
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                <AppButton buttonCls={"user-details-close-btn"} buttonIconCls="corp-close-icon" buttonIconCtrCls="close-btn-icon" isNewIcon={true} clickHandler={this.closeUserDetailPopup} />
                {
                    this.state.isDataLoading?
                    <div className="leaderboard-detail-overlay">
                        <div className="loading-detail">
                            <div className="loading-spinner"></div>
                            <div className="loading-text">{S.getLocaleText("common.loading")}</div>
                        </div>
                    </div>
                    :
                    <div className={`leaderboard-detail-overlay ${this.props.isDashboardView ? "dashboard-leaderboard-overlay" : ""}`}>
                        <div className="user-detail-container">
                            <div className="thumbnail-ctr">
                                <SkilltronUI.util.ThumbnailImage ctrCls={"user-thumbnail-overlay"}
                                        renderText={user.userFullName} 
                                        imageUrl={user.userImage ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(user.userImage) : null}/>
                                <div className="user-detail">
                                    <div className="user-name">{user.userFullName}</div>
                                    <div className="user-score">{S.getLocaleText("corpLandPageView.leaderboardView.scorePoints").format(user.userScore)}</div>
                                </div>
                            </div>
                            <div className="ribbon">
                                <div className="ribbon-ctr">
                                    <AppIcon iconCls="icon-ribbon" isNewIcon={true}/>
                                </div>
                                <div className="rank-text">{S.getLocaleText("common.rank")}</div>
                                <div className="user-rank">{user.userRank}</div>
                            </div>
                        </div>
                        <Scrollbars>
                        <div className="user-detail-list">
                            {toRender}
                        </div>
                        </Scrollbars>
                    </div>
                }
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    showUserLeaderboardLog:function(e){
       e.preventDefault();
       this.setState({
        activeLeaderboardLogTab:this.leaderboardLogTabs.MY_POINTS
       });
    },

    getNextFewUsers: function (leaderboardData) {
        var nextFewUsers = leaderboardData.slice(3, 7);
        return nextFewUsers;
    },

    renderNextFewUsersSection: function (isLoading, nextFewUsers) {
        var toRender = "";
        if (nextFewUsers.length === 0) {
            toRender = S.getLocaleText("corpLandPageView.leaderboardView.noSearchResult");
        }
        else {
            toRender = nextFewUsers.map(function (user) {
                return this.renderUserAsListing(user, isLoading);
            }, this);
        }
        return toRender;
    },

    renderLeaderboardBench: function (leaderboardData) {
        var result = [];
        var userList = [];
        var topThreeUsers = this.props.isDashboardView ? this.state.topThreeLeaderboardData :leaderboardData.slice(0, 3);
        result[0] = topThreeUsers[2] || null;
        result[1] = topThreeUsers[0] || null;
        result[2] = topThreeUsers[1] || null;
        result.forEach(function (userItem, index) {
            var uniqueId = `${this.getUniqueId()}-1744020121708-${index}`;
            userList.push(
                <div className="bench-part" key={index} data-dz-unique-id={uniqueId}>
                    <div className="bench-name" data-dz-unique-id={`${uniqueId}-name`}>{userItem && userItem.userFullName }</div>
                    <div className="bench-score" data-dz-unique-id={`${uniqueId}-score`}>
                        {(userItem) ? S.getLocaleText("corpLandPageView.leaderboardView.scorePoints").format(userItem.userScore) : ""}
                    </div>
                </div>
            );
        }, this);
        return (
            <div className="bench-container" >
                {userList}
            </div>
            );

    },

    getCustomTimePeriodOptions:function(){
        var currentDate = moment();
        var currentYear = currentDate.year();
        var previousHalfYear = moment().subtract(2,'Q');
        var previousYear = moment().subtract(1,'year');
        var options =[              // Months are zero indexed in moment.js (0 - Jan) - https://momentjs.com/docs/
            {
                value:{},
                label:S.getLocaleText("corpLandPageView.leaderboardView.lifeTimeLabel")
            },
            {
                value:{
                    fromYear: currentYear,
                    fromMonth: currentDate.month() + 1,
                    toYear: currentYear,
                    toMonth: currentDate.month() + 1
                },
                label:S.getLocaleText("corpLandPageView.leaderboardView.thisMonthLabel").format(currentDate.startOf('month').format('DD MMM'))
            },
            {
                value:{
                    fromYear: currentYear,
                    fromMonth: currentDate.startOf('quarter').month() + 1,
                    toYear: currentYear,
                    toMonth: currentDate.endOf('quarter').month() + 1
                },
                label:S.getLocaleText("corpLandPageView.leaderboardView.thisQuarterLabel").format(currentDate.startOf('quarter').format('DD MMM'))
            },
            {
                value:{
                    fromYear: currentYear,
                    fromMonth: currentDate.quarter() <= 2 ? 1 : 7,
                    toYear: currentYear,
                    toMonth: currentDate.quarter() <= 2 ? 6: 12
                },
                label:S.getLocaleText("corpLandPageView.leaderboardView.thisHalfYearLabel").format(currentDate.quarter() <= 2 ? currentDate.startOf('year').format('DD MMM') : currentDate.quarter() === 4 ?  currentDate.subtract(1,'Q').startOf('quarter').format('DD MMM') : currentDate.startOf('quarter').format('DD MMM'))
            },
            {
                value:{
                    fromYear: currentYear,
                    fromMonth: 1,
                    toYear: currentYear,
                    toMonth: 12
                },
                label:S.getLocaleText("corpLandPageView.leaderboardView.thisYearLabel").format(currentDate.startOf('year').format('DD MMM'))
            },
            {
                value:{
                    fromYear: moment().subtract(1,'M').year(),
                    fromMonth: moment().subtract(1,'M').month() + 1,
                    toYear: moment().subtract(1,'M').year(),
                    toMonth: moment().subtract(1,'M').month() + 1
                },
                label:S.getLocaleText("corpLandPageView.leaderboardView.previousMonthLabel").format(moment().subtract(1,'M').format('MMM YY'))
            },
            {
                value:{
                    fromYear: moment().subtract(1,'Q').year(),
                    fromMonth: moment().subtract(1,'Q').startOf('quarter').month() + 1,
                    toYear: moment().subtract(1,'Q').year(),
                    toMonth: moment().subtract(1,'Q').endOf('quarter').month() + 1
                },
                label:S.getLocaleText("corpLandPageView.leaderboardView.previousQuarterLabel").format(moment().subtract(1,'Q').startOf('quarter').format('MMM YY'),moment().endOf('quarter').subtract(1,'Q').format('MMM YY'))
            },
            {
                value:{
                    fromYear: previousHalfYear.year(),
                    fromMonth: previousHalfYear.quarter() <= 2 ? 1 : 7,
                    toYear: previousHalfYear.year(),
                    toMonth: previousHalfYear.quarter() <= 2 ? 6 : 12
                },
                label:S.getLocaleText("corpLandPageView.leaderboardView.previousHalfYearLabel").format(previousHalfYear.quarter() <= 2 ? previousHalfYear.startOf('year').format('MMM YY') : previousHalfYear.quarter() === 4 ?  previousHalfYear.subtract(1,'Q').startOf('quarter').format('MMM YY') : previousHalfYear.startOf('quarter').format('MMM YY'),
                                                              this.getEndOfPreviousHalfYear(previousHalfYear))
            },
            {
                value:{
                    fromYear: previousYear.year(),
                    fromMonth: 1,
                    toYear: previousYear.year(),
                    toMonth: 12
                    
                },
                label:S.getLocaleText("corpLandPageView.leaderboardView.previousYearLabel").format(previousYear.startOf('year').format('MMM YY'),previousYear.endOf('year').format('MMM YY'))
            },
            {
                value: S.getLocaleText("corpLandPageView.leaderboardView.customLabel"),
                label: S.getLocaleText("corpLandPageView.leaderboardView.customLabel"),
                children: this.renderCustomFilter()
            }
        ];

        return options;

    },

    getEndOfPreviousHalfYear : function (previousHalfYear) {

        switch(previousHalfYear.quarter()){
            case 1:
            case 3:
                return previousHalfYear.add(1,'Q').endOf('quarter').format('MMM YY');
            case 2:
            case 4:
                return previousHalfYear.endOf('quarter').format('MMM YY');
        }
    },

    renderTopUsersSection: function (leaderboardData) {
        var userList = [];
        var result = [];
        var topThreeUsers = this.props.isDashboardView ? this.state.topThreeLeaderboardData : leaderboardData.slice(0, 3);
        result[0] = topThreeUsers[2] || null;
        result[1] = topThreeUsers[0] || null;
        result[2] = topThreeUsers[1] || null;
        result.forEach(function (userItem, index) {
            var uniqueId = `${this.getUniqueId()}-1744020121705-${index}`;
            if (!userItem) {
                userList.push(
                    <div className="leaderboard-item" data-dz-unique-id={`${uniqueId}-empty`} key={index} />
                );
            }
            else {
                var thumbnailCls = "";
                var thumbnailCtrCls=!this.props.user.toShowUserDetails()?"hide-pointer ":"";
                if (index === 1) {
                    thumbnailCls = "central-large";
                }
                if(this.props.user.toShowUserDetails()){
                    thumbnailCls+=" user-details";
                }
                var userThumbnail = (<SkilltronUI.util.ThumbnailImage ctrCls={"user-thumbnail {0}".format(thumbnailCls)}
                    renderText={userItem.userFullName}
                    uniqueId={`${uniqueId}-image`}
                    imageUrl={userItem.userImage ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(userItem.userImage) : null} />);
                var userTag = (index === 1? (<img src="Images/leaderboard/first.png" alt="" />) : (<img src="Images/leaderboard/second.png" alt="" />));
                var metaFieldString = this.calculateUserDefinedFieldValues(userItem.userMetaFields);
                userList.push(
                    <div className="leaderboard-item" key={index} data-dz-unique-id={`${uniqueId}-leaderboard-item`}>
                        <div className={"user-thumbnail-ctr {0}".format(thumbnailCtrCls)} onClick={
                            this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                                ? this.showUserDetailPopup.bind(null,userItem)
                                : Utils.emptyFn
                            }>
                            {userThumbnail}
                            <div className="user-tag" data-dz-unique-id={`${uniqueId}-user-tag`}>
                                {userTag}
                            </div>
                            <div className="user-rank" data-dz-unique-id={`${uniqueId}-user-rank`}>
                                {userItem.userRank}
                            </div>
                        </div>
                        <div className="user-info">
                            <div className={"user-udf show-loading-placeholder"} data-dz-unique-id={`${uniqueId}-meta-field`} title={metaFieldString}>
                                {metaFieldString}
                            </div>
                        </div>
                    </div>
                );
            }
        }, this);
        return (
            <div className="top-user-container">
                {userList}
            </div>
        );
    },

    renderUser: function (userItem, index) {
        if (!userItem) {
            return;
        }
        var metaDataFieldString = this.calculateUserDefinedFieldValues(userItem.userMetaFields);
        var userThumbnail = <SkilltronUI.util.ThumbnailImage ctrCls={"user-thumbnail "}
                                                             renderText={userItem.userFullName}
            imageUrl={userItem.userImage ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(userItem.userImage) : null}/>;
        var item = (
            <li className="leaderboard-item" key={userItem.userId ? userItem.userId : index}>
                <div className="user-rank show-loading-placeholder">
                    {(userItem.userRank === 0) ? "-" : userItem.userRank}
                </div>
                {userThumbnail}
                <div className="user-info">
                    <span className={"user-full-name show-loading-placeholder"}>
                        {userItem.userFullName}
                    </span>
                    <div className={"user-udf show-loading-placeholder"}>
                        {metaDataFieldString}
                    </div>
                </div>
                <div className="user-score show-loading-placeholder">
                    {userItem.userScore}
                </div>
            </li>
        );
        return item;
    },

    renderUserAsListing: function (user, isLoading) {
        var metaDataFieldString = this.calculateUserDefinedFieldValues(user.userMetaFields)
        var loadingCls = isLoading ? "show-loading-animation " : "";
        var thumbnailCtrCls=!this.props.user.toShowUserDetails()?"hide-pointer ":"";
        var thumbnailCls=this.props.user.toShowUserDetails()?"user-details ":"";
        var uniqueId = `${this.getUniqueId()}-1744020951590-${user.userId}`
        return (
            <div className="leaderboard-user-item item-differentiator" key={user.userId} data-dz-unique-id={uniqueId}>
                <div className={"user-rank {0}".format(loadingCls)} data-dz-unique-id={`${uniqueId}-user-rank`}>
                    {(user.userRank === 0) ? "-" : user.userRank}
                </div>
                <div className={"user-thumbnail-ctr {0} {1}".format(loadingCls,thumbnailCtrCls)} onClick={this.showUserDetailPopup.bind(null,user)}>
                    <SkilltronUI.util.ThumbnailImage ctrCls={"user-thumbnail {0}".format(thumbnailCls)} renderText={user.userFullName}
                        uniqueId={`${uniqueId}-user-thumbnail`}
                        imageUrl={user.userImage ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(user.userImage) : null}/>
                </div>
                <div className="user-info">
                    <div className={"user-full-name {0}".format(loadingCls)} title={user.userFullName} data-dz-unique-id={`${uniqueId}-user-full-name`}>
                        {user.userFullName}
                    </div>
                    <div className={"user-udf {0}".format(loadingCls)} title={metaDataFieldString} data-dz-unique-id={`${uniqueId}-filed-string`}>
                        {metaDataFieldString}
                    </div>
                </div>
                <div className={"user-points {0}".format(loadingCls)} data-dz-unique-id={`${uniqueId}-score`}>
                    {S.getLocaleText("corpLandPageView.leaderboardView.scorePoints").format(user.userScore)}
                </div>
            </div>
        )
    },

    renderLeaderboardSettingsButton: function () {
        var toRender;
        if (this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            toRender = (
                <AppButton clickHandler={this.setLeaderboardLogTabToRulebook}
                           disabled={!this.state.currentUserData}
                           buttonLabel={S.getLocaleText("corpLandPageView.leaderBoardRulebook")}
                           buttonCls={`view-leaderboard-settings-btn ${this.props.isDashboardView ? "secondary-button" : ""}`}
                           buttonIconCls="icon-right-arrow"
                           key="rulebook-btn"/>);
        }
        return toRender;
    },
    setLeaderboardLogTabToRulebook:function(){
        this.setState({ activeLeaderboardLogTab : this.leaderboardLogTabs.RULEBOOK});
    },

    calculateUserDefinedFieldValues: function (userDefinedFieldCollection) {
        var valueString = [];
        var LeaderboardFieldsConfig = this.props.user.getLeaderboardConfiguration().leaderboardFields;
        if (LeaderboardFieldsConfig.length === 0) {
            userDefinedFieldCollection = userDefinedFieldCollection.slice(0, 3);
        }
        userDefinedFieldCollection.forEach(function (item) {
            var shouldDisplay = LeaderboardFieldsConfig.find(function (fieldConfig) {
                return fieldConfig.fieldId === item.fieldId;
            });

            if (LeaderboardFieldsConfig.length === 0 || (shouldDisplay && shouldDisplay.displayed)) {
                var userDefinedFieldItem = this.state.userDefinedFieldCollection.find(function (fieldConfig) {
                    return fieldConfig.fieldId === item.fieldId;
                });
                if (userDefinedFieldItem) {
                    if (userDefinedFieldItem.fieldType.toLowerCase() === "list") {
                        var value = userDefinedFieldItem.allowedValues.find(function (selectedValueItem) {
                            return (selectedValueItem.listItemId === parseInt(item.fieldValue))
                        });
                        if (value) {
                            valueString.push(value.listItemValue);
                        }
                    }
                }
            }
        }, this);
        return valueString.join(" | ");
    },

    preventDefault:function(e){
        e.preventDefault();
        e.stopPropagation();
    },

    renderCustomFilter:function(){

        var dropDownMonthOptions = [],dropDownYearOptions = [],dropDownToMonthOptions = [],dropDownToYearOptions = [],minYear = this.state.minYear;
        for(let i=0 ; i < 12 ; i++)
        {
            dropDownMonthOptions.push({
                label: moment().month(i).format("MMMM"),
                value: i+1
            });
        }

        for(let i = minYear ; i <= moment().year() ; i++){
            dropDownYearOptions.push({
                label: i,
                value: i
            });
        }

        dropDownToMonthOptions = dropDownMonthOptions.slice();
        dropDownToYearOptions = dropDownYearOptions.slice();

        if(this.state.customTimePeriod?.fromMonth || this.state.customTimePeriod?.fromYear){
            if(this.state.customTimePeriod.fromMonth?.value > moment().month() + 1){
                dropDownYearOptions = dropDownYearOptions.slice(0,-1);
            }
            if(this.state.customTimePeriod.fromYear?.value === moment().year()){
                dropDownMonthOptions = dropDownMonthOptions.filter((month)=> month.value <= moment().month() + 1);
                dropDownToMonthOptions = dropDownMonthOptions;
            }
            if(this.state.customTimePeriod.fromYear && this.state.customTimePeriod.fromMonth){
                dropDownToYearOptions = dropDownToYearOptions.filter((year) => year.value >= this.state.customTimePeriod.fromYear?.value);

                if(this.state.customTimePeriod.toYear)
                    dropDownYearOptions = dropDownYearOptions.filter((year)=> year.value <= this.state.customTimePeriod.toYear.value);

                if(this.state.customTimePeriod.toMonth?.value < this.state.customTimePeriod.fromMonth?.value){
                    if(this.state.customTimePeriod.toYear)
                        dropDownYearOptions = dropDownYearOptions.filter((year) => year.value < this.state.customTimePeriod.toYear?.value);
                    dropDownToYearOptions = dropDownToYearOptions.filter((year) => year.value > this.state.customTimePeriod.fromYear?.value);

                }
                
                if(this.state.customTimePeriod.fromYear?.value === this.state.customTimePeriod.toYear?.value){
                    dropDownToMonthOptions = dropDownMonthOptions.filter((month) => month.value >= this.state.customTimePeriod?.fromMonth.value);

                    if(this.state.customTimePeriod.toMonth)
                        dropDownMonthOptions = dropDownMonthOptions.filter((month)=>month.value <= this.state.customTimePeriod.toMonth?.value);
                }
            }
        }

        const optionRenderer = (dropdownItem)=> {
            return (<div className="user-context-item hidden-xs ">
                <div className="item-text">{dropdownItem.label}</div>
            </div>);
        }

        return(
            <div className={"custom-filter"} onClick={this.preventDefault} key={this.state.updateKey}>
                <div className="from-time-period filter-col">
                    <div className="from-text">
                        <div className="from-month">{S.getLocaleText("common.fromMonthLabel")}</div>
                        <div className="from-year">{S.getLocaleText("common.fromYearLabel")}</div>
                    </div>
                    <div className="from-selector">    
                        <SelectControl 
                            onChange={(data)=>this.setTimePeriod(data,"fromMonth")}
                            optionRenderer={optionRenderer}
                            value={this.state.customTimePeriod?.fromMonth}
                            clearable={false}
                            searchable={false}
                            options={dropDownMonthOptions} />
                        <SelectControl 
                            onChange={(data)=>this.setTimePeriod(data,"fromYear")}
                            optionRenderer={optionRenderer}
                            value={this.state.customTimePeriod?.fromYear}
                            clearable={false}
                            searchable={false}
                            options={dropDownYearOptions} />
                    </div>
                </div>
                <div className="to-time-period filter-col">
                    <div className="to-text">
                        <div className="to-month">{S.getLocaleText("common.toMonthLabel")}</div>
                        <div className="to-year">{S.getLocaleText("common.toYearLabel")}</div>
                    </div>
                    <div className="to-selector">    
                        <SelectControl 
                            onChange={(data)=>this.setTimePeriod(data,"toMonth")}
                            optionRenderer={optionRenderer}
                            value={this.state.customTimePeriod?.toMonth}
                            clearable={false}
                            searchable={false}
                            disabled={this.state.customTimePeriod ===null || !this.state.customTimePeriod?.fromMonth || !this.state.customTimePeriod?.fromYear}
                            options={dropDownToMonthOptions} />
                        <SelectControl 
                            onChange={(data)=>this.setTimePeriod(data,"toYear")}
                            optionRenderer={optionRenderer}
                            value={this.state.customTimePeriod?.toYear}
                            clearable={false}
                            searchable={false}
                            disabled={this.state.customTimePeriod ===null || !this.state.customTimePeriod?.fromMonth || !this.state.customTimePeriod?.fromYear}
                            options={dropDownToYearOptions} />
                    </div>
                </div>
            </div> 
        );
    },

    setTimePeriod: function(data,state){
        var customTimePeriod = Object.assign({},this.state.customTimePeriod);
        customTimePeriod[state] = data;
        this.setState({
            customTimePeriod: customTimePeriod,
            updateKey: new Date().valueOf()
        },this.updateCustomFilter);
    },

    updateCustomFilter: function(){
        var selectedFilters = this.state.selectedFilters;
        var timePeriodFilters = selectedFilters[Skilltron.model.LeaderboardFilterTypes.TIME_PERIOD];
        if(timePeriodFilters){
            var customFilter = timePeriodFilters.find((filter) => filter.children !== undefined);
            var leaderBoardFilters = this.state.leaderBoardFilters;
            if(customFilter){
                customFilter.children = this.renderCustomFilter();
                var customLeaderBoardFilter = leaderBoardFilters.find((filter) => filter.children !== undefined);
                customLeaderBoardFilter.children = this.renderCustomFilter();
            }
            
            this.setState({
                selectedFilters: selectedFilters,
                leaderBoardFilters: leaderBoardFilters
            },this.refreshWidgetTopBarRender);
        }
    },

    getUniqueId: function() {
        return `leaderboard-view-1743665620890`;
    },

    selectedFilterOption:{
        LIFE_TIME:0,
        THIS_MONTH:1,
        THIS_QUARTER:2,
        THIS_HALF_YEAR:3,
        THIS_YEAR:4,
        PREVIOUS_MONTH:5,
        PREVIOUS_QUARTER:6,
        PREVIOUS_HALF_YEAR:7,
        PREVIOUS_YEAR:8,
        CUSTOM:9
    }

});

SkilltronUI.view.leaderboard.LeaderboardView = withUniqueId(LeaderboardView);