Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");
import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";
import { SearchVersions } from "../../model/enum/SearchVersions";
import LxpSkillsWebExternalPageView from "./skills/LxpSkillsWebExternalPageView";

const MyReporteesWidget = React.createClass({
    mixins: [SkilltronUI.mixin.WidgetScrollMixin, SkilltronUI.mixin.LogglyMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        onRendered: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onRendered: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            myReporteeUsers: [],
            metaFields: [],
            managerTypes: [],
            selectedManager: null,
            viewAllPeople: false,
            isFetching: true,
            isExternalComponentLoaded:false,
            unloadMicroApp:Utils.emptyFn,
            openRoleScoreAnalytics: false,
            learnerIdToShowRoleScoreAnalytics: null,
            isEmptyWidget: false,
            totalCount: 0,
            skipCount: 0,
            isReporteesFetched: false,
            isPaginatedLoading: false
        };
    },

    componentDidMount: function(){
        this._fetched=false;
        this.logInitialTime(this.props.user, this.props.logInfo);
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView);
        Skilltron.app.AppHelper.bind("notification:navigateToReportees", this.showAllPeople);

        if(this.props.isDashboardView){
            this.onWidgetInView("myReportees");
        }
    },

    componentWillUnmount () {
        Skilltron.app.AppHelper.unbind("notification:navigateToReportees", this.showAllPeople);
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
    },

    onWidgetInView: function(widgetId) {
        if (widgetId === "myReportees" && !this._fetched) {
            this.getOrganizationMetaFields();
            this.isManagerAssessmentEnabled() && this.checkManagerAssessmentAvailableForGrowthManager();
        }
    },

    getOrganizationMetaFields: function(){
        var me = this;
        this._fetched = true;
        var getOrganizationMetaFields = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUserDefinedFields"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function(data){
                var metaFields = JSON.parse(data);
                me.setState({
                    metaFields : metaFields
                },function(){
                    me.getManagerTypes();
                })
            }
        })
        getOrganizationMetaFields.submitRequest();
    },

    getManagerTypes: function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getManagerTypeDefinitionsForMyReportingTrees().then(function(managerTypes){
            if(managerTypes.length === 0){
                var onRender = {
                    isEmptyWidget: true
                };
                me.setState({
                    isEmptyWidget: true,
                    isFetching: false
                })
                me.props.onRendered(onRender);
            }
            else{
                me.setState({
                    managerTypes: managerTypes,
                    selectedManager: managerTypes[0]
                }, function () {
                    if(this.props.isDashboardView){
                        me.getReporteesPaginated();
                    }
                    else {
                        me.getUserReportees();
                    }
                })
            }
        })
    },

    getReporteesOnScroll: function (frame) {
        var isToFetchMore = frame.top >= 0.9
        if(!this.state.isPaginatedLoading && isToFetchMore && (!this.state.isReporteesFetched || this.state.totalCount > this.state.skipCount)) {
            this.getReporteesPaginated();
        }
    },

    getReporteesPaginated: function() {
       
        this.setState({
            isPaginatedLoading: true
        })
        var me = this;
        var callBack = function(data) {
            var myUsers = JSON.parse(data);
            var nextSkip = me.state.skipCount + 10;
            var isReporteesFetched = me.state.isReporteesFetched || myUsers.totalCount <= nextSkip
            var updatedSkipCount = !isReporteesFetched
                                    ? nextSkip
                                    : myUsers.totalCount <= nextSkip && !me.state.isReporteesFetched
                                        ? 0
                                        : nextSkip;
            var updatedTotalCount = (!me.state.isReporteesFetched && myUsers.totalCount > updatedSkipCount) 
                                    || me.state.isReporteesFetched  ? myUsers.totalCount : -1
            if(me.state.isReporteesFetched) {
                myUsers['items'] = myUsers?.items?.map((peer) => ({
                    ...peer,
                    isUserPeer : true
                }))
            }
           var isReporteesFetchedOld = me.state.isReporteesFetched;
            me.setState({
                isFetching: !isReporteesFetchedOld && myUsers.totalCount < 6,
                myReporteeUsers: me.state.myReporteeUsers.concat(myUsers.items),
                totalCount: updatedTotalCount,
                skipCount: updatedSkipCount,
                isPaginatedLoading: false,
                isReporteesFetched: isReporteesFetched
            }, function () {
                if (!isReporteesFetchedOld && myUsers.totalCount < 6) {
                    me.getReporteesPaginated();
                }
                else {
                    var onRender = {
                        showViewAll: true,
                        additionalItemsToRender: me.getAdditionalItems()
                    };
                    me.props.onRendered(onRender);
                }
            })
        }

        this.getReporteesOrPeersAPIData(callBack)
    },

    getQueryParams: function () {
        return {
            userId: this.props.user.userId,
            managerTypeId: this.state.selectedManager.managerTypeId,
            takeCount: 10,
            skipCount: this.state.skipCount,
            fetchKpiValue: this.props.user.isKPIMetricsEnabled(),
            fetchPeerMetrics: this.props.user.isPeerCoachingEnabled(),
            fetchPeersOnly: this.state.isReporteesFetched
        }
    },

    getUserReportees: function(){
        var queryParams={
            userId: this.props.user.userId,
            managerTypeId: this.state.selectedManager.managerTypeId,
            takeCount: 6,
            skipCount: 0,
            fetchKpiValue: this.props.user.isKPIMetricsEnabled(),
            fetchPeerMetrics: this.props.user.isPeerCoachingEnabled(),
            fetchPeersOnly: false
        };
        var getQueryString = "?{0}".format(Skilltron.app.AppHelper.getJoinQueryString(queryParams));
        var me = this;
        var getUserReportees = new Heuristix.AjaxCaller({
            serviceUrl : Skilltron.app.AppHelper.getMetricsMicroServiceAPIUrl("v1/api/userReportee{0}".format(getQueryString)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callback: function (data) {
                me.logLoadedTime()
                var myReportees = JSON.parse(data);

                me.setState({
                    isFetching: myReportees.totalCount < 6 ? true : false,
                    myReporteeUsers: myReportees.items
                }, function () {
                    if (myReportees.totalCount < 6) {
                        queryParams.takeCount = queryParams.takeCount - myReportees.totalCount;
                        queryParams.fetchPeersOnly = true;
                        me.getUserPeers(queryParams);
                    }
                    else {
                        var onRender = {
                            showViewAll: true,
                            additionalItemsToRender: me.getAdditionalItems()
                        };
                        me.props.onRendered(onRender);
                    }
                });

            }
        });
        getUserReportees.submitRequest();
    },

    getUserPeers: function(queryParams){
        var getQueryString = "?{0}".format(Skilltron.app.AppHelper.getJoinQueryString(queryParams));
        var me = this;
        var getUserPeers = new Heuristix.AjaxCaller({
            serviceUrl : Skilltron.app.AppHelper.getMetricsMicroServiceAPIUrl("v1/api/userReportee{0}".format(getQueryString)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callback: function (data) {
                var myPeers = JSON.parse(data);
                var myReporteeUsers = me.state.myReporteeUsers
                myPeers['items'] = myPeers?.items?.map((peer) => ({
                    ...peer,
                    isUserPeer : true
                }))
                myReporteeUsers = myReporteeUsers.concat(myPeers.items);
                me.setState({
                    isFetching: false,
                    myReporteeUsers: myReporteeUsers,
                    isEmptyWidget: myReporteeUsers.length === 0
                }, function () {
                    var isPeopleAvailable = me.state.myReporteeUsers.length > 0;
                    var isEmptyWidget = me.state.myReporteeUsers.length === 0
                    var onRender = {
                        isEmptyWidget: isEmptyWidget,
                        showViewAll: isPeopleAvailable,
                        additionalItemsToRender: isPeopleAvailable ? me.getAdditionalItems() : [],
                    };
                    me.props.onRendered(onRender);
                });
            }
        });
        getUserPeers.submitRequest();
    },




    getReporteesOrPeersAPIData: function (callback) {
        var queryParams = this.getQueryParams();
        var getQueryString = "?{0}".format(Skilltron.app.AppHelper.getJoinQueryString(queryParams));
        var getUserReporteesOrPeers = new Heuristix.AjaxCaller ({
            serviceUrl : Skilltron.app.AppHelper.getMetricsMicroServiceAPIUrl("v1/api/userReportee{0}".format(getQueryString)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callback: callback
        })

        getUserReporteesOrPeers.submitRequest();

    },

    renderRoleScoreAnalyticsView: function () {
        if (this.state.openRoleScoreAnalytics) {
            return (
                <LxpSkillsWebExternalPageView
                    user={this.props.user}
                    routeToLoad={LxpSkillsWebExternalPageView.MFERouteTypes.ROLE_SCORE_ANALYTICS}
                    learnerId={this.state.learnerIdToShowRoleScoreAnalytics}
                    isReporteeAnalytics={true}
                    postMessage={{lxpSkillCategories: this.props.user.getConfiguredProgramCategoriesForLXP()}}
                    onCloseIframe={this.closeRoleScoreAnalytics}
                />
            )
        }
    },
    renderRoleReadinessDashboardView: function() {
        const {user, userContext} = this.props;
        if(this.state.openRoleReadinessDashboard){
            return (
                <LxpSkillsWebExternalPageView 
                    user={user}
                    userContext={userContext}
                    isReporteeAnalytics={true}
                    learnerId={this.state.learnerIdToShowRoleScoreAnalytics}
                    routeToLoad={LxpSkillsWebExternalPageView.MFERouteTypes.ROLE_READINESS_DASHBOARD}
                    postMessage={{lxpSkillCategories: this.props.user.getConfiguredProgramCategoriesForLXP()}}
                    onCloseIframe={this.closeRoleReadinessDashboard}
                />
            )
        }
    },
    navigateToRoleReadinessDashboard: function (reporteeLearnerId) {
        this.setState({
            openRoleReadinessDashboard: true,
            learnerIdToShowRoleScoreAnalytics: reporteeLearnerId
        })
    },
    navigateToRoleScoreAnalytics: function (reporteeLearnerId) {
        this.setState({
            openRoleScoreAnalytics: true,
            learnerIdToShowRoleScoreAnalytics: reporteeLearnerId
        })
    },

    closeRoleScoreAnalytics: function () {
        this.setState({
            openRoleScoreAnalytics: false
        })
    },
    closeRoleReadinessDashboard: function () {
        this.setState({
            openRoleReadinessDashboard: false
        })
    },

    isManagerAssessmentEnabled: function (e) {
        return this.props.user.isLxpGrowthClient() && this.props.user.isLxpGrowthManagerAssessmentEnabled();
    },

    navigateToManagerAssessmentsPage: function (e) {
        e.preventDefault();
        e.stopPropagation();
        Skilltron.app.AppHelper.navigateToUrl("/l/skill/{0}/listing".format(LxpSkillsWebExternalPageView.MFERouteTypes.MANAGER_ASSESSMENT), false);
    },

    checkManagerAssessmentAvailableForGrowthManager: function (reFetch) {
        var me = this;
        Skilltron.app.StaticDataHelper.checkManagerAssessmentPendingForGrowthUser(reFetch)
            .then(() => {
                me.setState({
                    showManagerAssessmentButton: true,
                })
            }).catch(() => {
                me.setState({
                    showManagerAssessmentButton: false,
                })
            });
    },

    getAdditionalItems: function(){

        var managerAssessment = this.props.user.isLxpGrowthClient() && this.props.user.isLxpGrowthManagerAssessmentEnabled() && this.state.showManagerAssessmentButton ? <AppButton key = "manager-assessment" clickHandler = {this.navigateToManagerAssessmentsPage} buttonLabel ={S.getLocaleText("corpLandPageView.reporteeSkillAssessment")} buttonCls= "cta-button"/> : "";
        var myPeopleAnalytics = <AppButton key = "my-people-analytics" clickHandler = {this.showPeopleAnalytics} buttonLabel ={S.getLocaleText("corpLandPageView.myPeopleAnalyticsTabText")} buttonCls= "secondary-button"/>
        var reporteeTreeBtn = <AppButton key = "reportee-tree" clickHandler = {this.showAllPeople} buttonLabel ={S.getLocaleText("coachingPeopleView.ReporteeTreeLbl")} buttonCls= ""/>;
        var selectManagerType = this.renderSelectManagerType();

        return [selectManagerType, managerAssessment, myPeopleAnalytics, reporteeTreeBtn]
    },

    renderSelectManagerType: function(){
        if(this.state.managerTypes.length === 1){
            return "";
        }

        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        var managerOption = this.state.managerTypes.map(function(manager){
            return {
                managerTypeId: manager.managerTypeId,
                managerTypeName: manager.managerTypeName
            }
        })
        var selectedManager = this.state.selectedManager;

        var optionRenderer = function (dropdownItem) {
            return (
                <div className={"manager-type-item {0}".format(selectedManager.managerTypeId === dropdownItem.managerTypeId ? "selected":"")} key={dropdownItem.managerTypeId}>
                    <SkilltronUI.util.Checkbox checked={(selectedManager.managerTypeId === dropdownItem.managerTypeId)} cls={"selected-manager-type"}/>
                    <div className="item-text">{dropdownItem.managerTypeName}</div>
                </div>);
        };


        return (
            <div className="select-manager-type-ctr" key="select-manager-type">
                <div className="viewing-text">{S.getLocaleText("coachingPeopleView.viewingManagerLbl")}</div>
                <div className="select-manager-view" data-dz-unique-id={"select-manager-type-1743665094276"}>
                    <SelectControl className={"select-manager-type-dropdown"}
                                    options={managerOption}
                                    value={""}
                                    optionRenderer={optionRenderer}
                                    onChange={this.changeManagerType}
                                    clearable={false}
                                    searchable={false}
                                    aria-expanded={false}
                                    disabled={isLoading}
                                    placeholder={selectedManager.managerTypeName}
                                    />
                    <AppIcon iconCls={"icon-dropdown"} ctrCls={"select-dropdown-icon"}/>
                </div>
            </div>

        );
    },

    changeManagerType: function(selectedType){
        this.setState({
            selectedManager: selectedType,
            totalCount: 0,
            skipCount: 0,
            isReporteesFetched: false,
            isFetching: true
        },function(){
            if(this.props.isDashboardView){
                this.getReporteesPaginated();
            }
            else {
                this.getUserReportees();
            }
        })
    },

    showPeopleAnalytics: function(){
        sessionStorage.setItem(
            Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        Skilltron.app.AppHelper.navigateToUrl("/organizationalanalytics", false);
    },

    showAllPeople: function(){
        var me =this;
        this.setState({
            viewAllPeople: true
        }, function () {
            Skilltron.app.AppImportHelper
                .importApp("coaching-web-app")
                .then(function (lib) {
                    var kpiConfig = me.props.user.getKPIConfig();
                    var propsToSend =  Skilltron.app.MicroAppHelper.getRequestConfig(me.props);
                    propsToSend.skillBasedAssessmentsEnabled = propsToSend.skillBasedAssessmentsEnabled && me.props.user.getMyReporteesWidgetConfig()?.showRoleScore;
                    propsToSend.pageToLoad = SkilltronUI.view.corporate.MyReporteesWidget.PAGES.COACHING_TREE;
                    propsToSend.reportConfiguration = {
                        canShowCoachingOnlyWhenKpiExists: me.props.user.canShowCoachingOnlyWhenKpiExists(),
                        kpiScoreLbl: S.getLocaleText("coachingPeopleView.kpiScoreLbl"),
                        managerTypeId: me.state.selectedManager.managerTypeId,
                        isRoleScoreAnalyticsEnabled: me.props.user.getPersonalisedSkillsWidgetConfig()?.isRoleScoreAnalyticsEnabled,
                        isLxpProClient: me.props.user.isLxpProClient()
                    }
                    propsToSend.kpiConfiguration = {
                        ...kpiConfig
                    }
                    propsToSend.triggerFeatureFeedbackEvent =  Skilltron.app.AppHelper.triggerFeatureFeedbackEvent; 
                    propsToSend.previewModuleToCoach = function(moduleToView) {
                        var moduleData = new Skilltron.model.skill.SkillModule(moduleToView);
                        me.renderModuleDetails(moduleData);
                    }
                    propsToSend.onClose = function () {
                        me.setState({
                            viewAllPeople: false,
                            isExternalComponentLoaded: false
                        }, function () {
                            this.state.unloadMicroApp();
                        })

                    }
                    propsToSend.openRoleScoreAnalytics = function (reporteeLearnerId) {
                        me.navigateToRoleScoreAnalytics(reporteeLearnerId);
                    }
                    propsToSend.openRoleReadinessDashboard = function(reporteeLearnerId){
                        me.navigateToRoleReadinessDashboard(reporteeLearnerId);
                    }
                    propsToSend.learnerSearchPreference = me.props.user.isCerebroSearchEnabled() ? SearchVersions.CEREBRO : SearchVersions.OLD;
                    propsToSend.searchServiceUrl = Skilltron.app.AppHelper.getSearchServiceUrl("");
                    propsToSend.searchWebUrl = LogoLoader.getSearchWebUrl();
                    propsToSend.isArtifactSearchV2Enabled = me.props?.user?.isArtifactSearchV2Enabled();
                    propsToSend.isArtifactSearchEnabled = me.props?.user?.isArtifactSearchEnabled();
                    propsToSend.modularMonolithApiUrl = Skilltron.app.AppHelper.getModularMonolithApiUrl("");
                    me.setState({
                        isExternalComponentLoaded: true
                    }, () => {
                        //micro app default method is CreateApp which accepts
                        //node and props as parameters
                        const unloadMicroApp = lib.default(me.refs.myReporteesEle, propsToSend);
                        me.setState({
                            unloadMicroApp: unloadMicroApp
                        })
                    })
                })
                .catch(function (err) {
                    console.error(err);
                    throw 'Error while rendering micro app';
                });
        })
    },

    renderModuleDetails: function (module) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                isReadOnly={true}
                                                                                user={this.props.user}
                                                                                userContext={this.props.userContext}
                                                                                includeFiltersInResponse={true}
                                                                                />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    showEmptyData: function () {

        if(!this.props.isDashboardView) {
            return (
                <SkilltronUI.util.EmptyDataView
                        displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noReporteesAvailableFirst")}
                        ctrCls={"empty-learner-widget-view-old-llp"}
                        displayAddBtn={false}
                        iconCls="llp-reportees-empty-view" //"empty-reportee-widget"
                        isNewIcon={true}/>
            );
        }
        return (
            <div className="reportees-empty-data-view">
                 <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noReporteesAvailableFirst")}
                    ctrCls={"empty-learner-widget-view"}
                    displayAddBtn={false}
                    iconCls="llp-reportees-empty-view"
                    isNewIcon={true}/>
                <div className="empty-child-text"> {S.getLocaleText("learnerLanding.emptyWidget.noReporteesAvailableLast")} </div> 
            </div>
        );
    },

    render: function(){
        if(this.state.isEmptyWidget) {
            return this.showEmptyData();
        }
        var isKpiOrCoachingEnabled = this.props.user.isKPIMetricsEnabled() || this.props.user.canShowCoachingModule();
        return <div className={"my-people-container-ctr {0}".format(!isKpiOrCoachingEnabled ? "kpi-coaching-disabled":"")}>
                    {
                        this.state.isFetching
                            ? this.showFetchingMessage()
                            : this.renderMyReportees(isKpiOrCoachingEnabled)
                    }
                </div>
    },

    showFetchingMessage: function(){
        var myPeopleCards =[]
        for(var i=0;i<6;i++){
            myPeopleCards.push(this.renderFetchingMypeopleList(i))
        }
        return <SkilltronUI.util.HorizontalScroller>
                    <ul className="my-people">{myPeopleCards}</ul>
                </SkilltronUI.util.HorizontalScroller>

    },

    renderMyReportees: function(isKpiOrCoachingEnabled){
        var viewAllPeople=""
        if(this.state.viewAllPeople){

            viewAllPeople= (<div ref={"myReporteesEle"} className={"full-screen micro-app-view"}>
                {
                    !this.state.isExternalComponentLoaded
                        ? (
                            <div className={"loading-container"}>
                                <div className={"spinner"}/>
                                <span>{S.getLocaleText("common.loading")}</span>
                            </div>
                        )
                        : (null)
                }
                            </div>)

        }

        var myPeopleCard = [], me = this;

        var myPeopleList = this.state.myReporteeUsers.map(function(reporteeInfo){
            reporteeInfo["peopleStatus"] = me.getMyPeopleStatus(reporteeInfo)
            return reporteeInfo;
        })
        
        myPeopleList.sort(function(a,b){
            return a.kpiScore - b.kpiScore || a.userFullName - b.userFullName
        })
        var isRoleScoreAnalyticsEnabled = this.props.user.getPersonalisedSkillsWidgetConfig()?.isRoleScoreAnalyticsEnabled;
        var isRoleReadinessEnabled = this.props.user.isLxpEssentialsClient() && this.props?.user?.getLxpConfigurations()?.defaults?.roleReadinessConfig?.isEnabled;
        myPeopleList.forEach(function(reporteeInfo){
            myPeopleCard.push(
                    <SkilltronUI.view.corporate.MyReporteeItemView key={reporteeInfo.userId}
                                                                        user = {this.props.user}
                                                                        navigateToRoleScoreAnalytics={ isRoleReadinessEnabled? this.navigateToRoleReadinessDashboard: this.navigateToRoleScoreAnalytics}
                                                                        reporteeInfo = {reporteeInfo}
                                                                        renderModuleDetails={this.renderModuleDetails}
                                                                        metaFields = {this.state.metaFields}
                                                                        canShowActionBtn={isKpiOrCoachingEnabled}/>
                )
        },this)

        const Scroller = this.props.isDashboardView ? Scrollbars : SkilltronUI.util.HorizontalScroller;

        return (
            <Scroller ref={this.props.isDashboardView ? "mypeople-listing-scrolling-element" : undefined}
                    onScrollFrame={this.props.isDashboardView ? this.getReporteesOnScroll : undefined}>
                {viewAllPeople}
                <ul className="my-people">{myPeopleCard}</ul>
                {isRoleScoreAnalyticsEnabled && this.renderRoleScoreAnalyticsView()}
                {isRoleReadinessEnabled && this.renderRoleReadinessDashboardView()}
                {this.state.isPaginatedLoading && <SkilltronUI.util.LoadingMore/>}
            </Scroller> 
        );
    },

    renderFetchingMypeopleList: function(key){
        return (<li className={"myPeopleCard corp-thumbnail-image loading-view"} key={"myPeopleCard+"+key}>
                    <div className={"my-people-info show-loading-placeholder"}>
                        <div className={"profile-pic show-loading-placeholder"}></div>
                    </div>
                </li>)
    },

    getMyPeopleStatus: function(summaryItems){

        var peopleStatus;
        var conditionMetaData = typeof summaryItems.conditionMetaData === "object" ? 
                                    summaryItems.conditionMetaData : 
                                    typeof summaryItems.conditionMetaData === "string" ?
                                        JSON.parse(summaryItems.conditionMetaData) : null;
        if(this.props.user.isKPIMetricsEnabled() === true){
            if(this.props.user.canShowCoachingModule() === true && conditionMetaData?.canShowCoachingOnlyWhenTargetNotSatisfied){
                if(summaryItems.kpiScore === null && summaryItems.kpiQualitativeScore === null){
                    if(this.props.user.canShowCoachingOnlyWhenKpiExists() === true){
                        peopleStatus = Skilltron.model.CoachingPeopleTypes.COACH_UNAVAILABLE;
                    }
                    else{
                        peopleStatus = Skilltron.model.CoachingPeopleTypes.COACH_NOW;
                    }
                }
                else{
                    if(summaryItems.conditionalCoachingEnabled === true){
                        if(summaryItems.kpiScore !== null){
                            var percentage = conditionMetaData?.percentage;
                            const { kpiScore, kpiTarget, isActionTaken, isCoachingAccepted } = summaryItems;
                            switch(conditionMetaData?.coachingCondition){
                                case SkilltronUI.view.corporate.MyReporteesWidget.coachingCondition.LESS_THAN:
                                    peopleStatus = this.getPeopleStatusUnderCondition(kpiScore < (kpiTarget * (percentage / 100)), isActionTaken, isCoachingAccepted);
                                    break;
                                case SkilltronUI.view.corporate.MyReporteesWidget.coachingCondition.LESS_OR_EQUAL: 
                                    peopleStatus = this.getPeopleStatusUnderCondition(kpiScore <= (kpiTarget * (percentage / 100)), isActionTaken, isCoachingAccepted);
                                    break;
                                case SkilltronUI.view.corporate.MyReporteesWidget.coachingCondition.EQUAL_TO:
                                    peopleStatus = this.getPeopleStatusUnderCondition(kpiScore == (kpiTarget * (percentage / 100)), isActionTaken, isCoachingAccepted);
                                    break;
                                case SkilltronUI.view.corporate.MyReporteesWidget.coachingCondition.GREATER_THAN:
                                    peopleStatus = this.getPeopleStatusUnderCondition(kpiScore > (kpiTarget * (percentage / 100)), isActionTaken, isCoachingAccepted);
                                    break;
                                case SkilltronUI.view.corporate.MyReporteesWidget.coachingCondition.GREATER_OR_EQUAL:
                                    peopleStatus = this.getPeopleStatusUnderCondition(kpiScore >= (kpiTarget * (percentage / 100)), isActionTaken, isCoachingAccepted);
                                    break;
                            }
                        }
                        else if(summaryItems.kpiQualitativeScore !== null){
                            switch(conditionMetaData?.coachingCondition){
                                case SkilltronUI.view.corporate.MyReporteesWidget.coachingCondition.EQUAL_TO:
                                    peopleStatus = this.getPeopleStatusUnderCondition(summaryItems.kpiQualitativeScore == summaryItems.kpiQualitativeTarget, summaryItems.isActionTaken, summaryItems.isCoachingAccepted);
                                    break;
                                case SkilltronUI.view.corporate.MyReporteesWidget.coachingCondition.NOT_EQUAL_TO:
                                    peopleStatus = this.getPeopleStatusUnderCondition(summaryItems.kpiQualitativeScore != summaryItems.kpiQualitativeTarget, summaryItems.isActionTaken, summaryItems.isCoachingAccepted);
                                    break;
                            }
                        }
                    }
                    else{
                        peopleStatus = this.getPeopleStatusUnderCondition(true, summaryItems.isActionTaken, summaryItems.isCoachingAccepted);
                    }
                }
            }
            else{
                peopleStatus = Skilltron.model.CoachingPeopleTypes.VIEW_METRICS;
            }
        }
        else{
            if(this.props.user.canShowCoachingModule() === true){
                if(conditionMetaData?.canShowCoachingOnlyWhenTargetNotSatisfied){
                    peopleStatus = Skilltron.model.CoachingPeopleTypes.VIEW_METRICS;
                }
                else{
                    peopleStatus = Skilltron.model.CoachingPeopleTypes.COACH_NOW;
                }
            }
            else{
                peopleStatus = Skilltron.model.CoachingPeopleTypes.KPI_METRIC_FEATURE_DISABLE;
            }
        }

        return peopleStatus;
    },

    getPeopleStatusUnderCondition: function(isNotPassedTarget, isActionTaken, isCoachingAccepted){
        if(isNotPassedTarget){
            if(isActionTaken === true){
                if(isCoachingAccepted === true){
                    return Skilltron.model.CoachingPeopleTypes.ACCEPT_COACH;
                }
                else{
                    return Skilltron.model.CoachingPeopleTypes.AWAIT_COACH;
                }
            }
            else{
                return Skilltron.model.CoachingPeopleTypes.COACH_NOW;
            }
        }
        else{
            return Skilltron.model.CoachingPeopleTypes.COACH_UNAVAILABLE;
        }
    }
})

SkilltronUI.view.corporate.MyReporteesWidget = withUniqueId(MyReporteesWidget, "my-reportee-widget-1743664648548");

SkilltronUI.view.corporate.MyReporteesWidget.coachingCondition = {
    LESS_THAN: "LESS_THAN",
    LESS_OR_EQUAL: "LESS_OR_EQUAL",
    EQUAL_TO: "EQUAL_TO",
    NOT_EQUAL_TO: "NOT_EQUAL_TO",
    GREATER_THAN: "GREATER_THAN",
    GREATER_OR_EQUAL: "GREATER_OR_EQUAL"
}

SkilltronUI.view.corporate.MyReporteesWidget.PAGES={
    HOME_COACHING:"home_coaching",
    COACHING_HISTORY:"coaching_history",
    BEHAVIORAL_COACHING:"behavioral_coaching",
    KPI_ADMIN:"kpi_admin",
    COACHING_TREE:"coaching_tree",
    COACHING_DETAILS:"coaching_details"
}

