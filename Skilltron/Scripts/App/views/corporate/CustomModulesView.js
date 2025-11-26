Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.CustomModulesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.WidgetScrollMixin, SkilltronUI.mixin.LogglyMixin],
    propTypes: {
        onRendered: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            onRendered: Utils.emptyFn,
            isFullScreen: false
        };
    },

    getInitialState: function () {
        return {
            customModules: [],
            isLoading: false,
            skip: 0,
            totalCount: 0,
            isFetched: false,
            updateKey: new Date().valueOf(),
            searchToken: null,
        };
    },

    componentDidMount: function () {
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView);
        if (this.props.isFullScreen) {
            this.getCustomModules();
        }
    },

    componentWillUnmount: function () {
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
    },

    onWidgetInView: function (widgetId) {
        if (widgetId === "customModulesView") {
            if (!this.state.isFetched) {
                this.logInitialTime(this.props.user, this.props.logInfo);
                this.getCustomModules();
            }
        }
    },

    getModuleType: function(contentType) {
        switch(contentType) {
            case "self-paced":
                return Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
            case "live":
                return Skilltron.model.skill.SkillModule.ModuleTypes.LIVE;
            case "mooc":
                return Skilltron.model.skill.SkillModule.ModuleTypes.MOOC;
            case "classroom":
                return Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
            case "article":
            case "video":
            case "podcast":
                return Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT;
            default:
                return Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED;
        }
    },

    getCustomModules: function (isLoadMore, toRefreshData) {
        var limit = this.props.isFullScreen ? 20 : 10, me = this;
        var skip = this.state.skip + (isLoadMore ? limit : 0);
        var updateKey = this.state.updateKey;
        var searchToken = this.state.searchToken;
        if (toRefreshData === true) {
            skip = 0;
            updateKey = new Date().valueOf();
            searchToken = null;
        }
        var customModulesConfig = this.props.user.getCustomModulesConfig();
        var apiParams = customModulesConfig && customModulesConfig.apiParams ? customModulesConfig.apiParams : {};
        var apiBody = customModulesConfig && customModulesConfig.apiBody ? customModulesConfig.apiBody : {};
        
        this.setState({
            isLoading: true,
            isFetched: true
        });
        var searchParams = Utils.extend(apiParams);
        searchParams.size = limit;
        searchParams.skip = skip;
        searchParams.sortBy = searchParams.sortType;

        apiBody.size = limit;
        apiBody.skip = skip;
        apiBody.searchToken = searchToken;
        var reqUrl = customModulesConfig && customModulesConfig.apiToInvoke ? customModulesConfig.apiToInvoke : Skilltron.app.AppHelper.getSearchServiceUrl("v1/search/learning-items");
        var isCustomReqUrl = reqUrl.startsWith("http");
        var reqCallType = customModulesConfig && customModulesConfig.apiCallType ? customModulesConfig.apiCallType : Heuristix.AjaxCaller.MethodTypes.POST;
        var payload = JSON.stringify(apiBody);
        var queryString = "?{0}".format(Skilltron.app.AppHelper.getJoinQueryString(searchParams));
        var searchOpertaion = new Heuristix.AjaxCaller({
            serviceUrl: "{0}{1}".format(isCustomReqUrl ? reqUrl : Skilltron.app.AppHelper.getServerUrl(reqUrl), queryString),
            headers: isCustomReqUrl ? [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }] : [],
            excludeCredentials: isCustomReqUrl,
            callType: reqCallType,
            parameterString: payload,
            callback: function(responseText){
                me.logLoadedTime()
                var customModuleResults = JSON.parse(responseText);
                var modules = (customModuleResults.results || customModuleResults.hits || []).map(function (module) {
                    if(customModuleResults.results) {
                        return new Skilltron.model.skill.LearnerSkillModule(module);
                    }
                    var moduleObj = {
                        activities: [],
                        isEnrolledAlready: [0,1,2].includes(module.userStatus),
                        isComplete: module.userStatus === 2,
                        rating: -1,
                        highlights: {},
                        matchedActivityName: null,
                        enrolledUsers: module.enrollments,
                        moduleId: module.id,
                        name: module.name,
                        description: module.description ?? "",
                        skillId: (module.skills ?? [])[0]?.id,
                        skillName: (module.skills ?? [])[0]?.name,
                        programId: 0,
                        programName: null,
                        topicId: 0,
                        topicName: null,
                        moduleType: me.getModuleType(module.contentType),
                        lessonId: 0,
                        author: 0,
                        authorUserId: module.authorId,
                        authorName: null,
                        authorProfileImage: null,
                        metaInformation: '{}',
                        publishDate: module.publishedOn,
                        isRetired: !!module.removedOn,
                        removedOn: module.removedOn,
                        moduleImageUrl: module.imageUrl,
                        targetCompetencyLevel: module.contentCompetencyLevel,
                        moduleTypeImageUrl: module.providerImageUrl,
                        moocCourseProviderName: module.providerName,
                        providerMeta:
                        `{"imageUrl": "${module.providerImageUrl}", "isGoOneModule": ${module?.aggregator?.aggregatorId === 20000}}`,
                        isAccessible: module.isAccessible,
                        modulePrice: 0,
                        versionNumber: module.versionNumber,
                        moduleLeaderboardPoints: null,
                    };
                    return new Skilltron.model.skill.LearnerSkillModule(moduleObj);
                });
                var customModules = toRefreshData === true ? modules : me.state.customModules.concat(modules);
                var totalCount = customModuleResults.totalRecordsCount || customModuleResults.total;
                var isEmptyWidget = customModules.length === 0;
                me.setState({
                    customModules: customModules,
                    isLoading: false,
                    skip: skip,
                    totalCount: totalCount,
                    updateKey: updateKey,
                    searchToken: customModuleResults.searchToken,
                    loadingState: isEmptyWidget
                        ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY 
                        : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
                var onRender = {
                    isEmptyWidget: isEmptyWidget,
                    showViewAll: !isEmptyWidget
                };
                me.props.onRendered(onRender);
            }
        });
        searchOpertaion.submitRequest();
    },

    showData: function () {
        if (this.props.isFullScreen) {
            return this.renderModulesInFullScreen();
        }
        return this.renderModules();
    },

    showFetchingMessage: function () {
        return this.renderModules();
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noContentAvailable")}
                    ctrCls={"empty-learner-widget-view"}
                    displayAddBtn={false}
                    iconCls="empty-learner-widget"
                    isNewIcon={true}/>
    },

    renderMockModules: function () {
        var mockModules = Skilltron.model.skill.SkillModule.getLoadingStateMockData().recommendedModules;
        var isLoading = this.state.isLoading;
        if (isLoading) {
            mockModules = mockModules.map(function (module, i) {
                return (
                    <div className="loading-view" key={i}>
                        <SkilltronUI.view.exploration.ModuleExplorationItemView key={module.moduleId}
                                                                                user={this.props.user}
                                                                                moduleData={module}
                                                                                userContext={this.props.userContext}
                                                                                showSkillInfo={true}/>
                    </div>);
            }, this);
        } else {
            mockModules = [];
        }
        return mockModules;
    },

    renderModules: function () {
        var toRender = [],
            moduleData = this.state.customModules;
        var isLoading = this.state.isLoading;
        var mockModules = this.renderMockModules();
        moduleData.forEach(function (moduleObject) {
            var module = new Skilltron.model.skill.SkillModule(moduleObject);
            module.isEnrolledInSkill = moduleObject.isEnrolledInSkill;
            toRender.push(
                <SkilltronUI.view.exploration.ModuleExplorationItemView key={module.moduleId}
                                                                        user={this.props.user}
                                                                        moduleData={module}
                                                                        showSkillInfo={true}
                                                                        userContext={this.props.userContext}
                                                                        onModuleItemClick={this.state.loadingState === 0 ? Utils.emptyFn : this.renderModuleDetails}/>
            );
        }, this);
        return (
            <div className={"my-explore-listing-scrollbar"} key={this.state.updateKey}>
                <div className={"full-height my-explore-listing"}>
                    <div
                        className={"full-height recommended-module-container position-relative my-recommendations-landing-page"}>
                        <SkilltronUI.util.HorizontalScroller ctrCls="module-listing-scrolling-element"
                                                             isLoading={isLoading} callBackOnMore={this.loadMore}>
                            <div className={"modules-container recommendations"}>
                                <div className={"full-height recommended-modules"}>
                                    <div className={"full-height module-category recommended-modules-row"}>
                                        <div className={"module-listing loaded"}>
                                            {toRender}
                                            {mockModules}
                                        </div>
                                    </div>
                                </div>
                            </div>
                        </SkilltronUI.util.HorizontalScroller>
                    </div>
                </div>
            </div>);
    },

    loadMore: function () {
        if (this.state.customModules.length < this.state.totalCount) {
            this.getCustomModules(true);
        }
    },

    renderModulesInFullScreen: function () {
        var customModulesToRender = this.state.customModules.length > 0 ? this.state.customModules : Skilltron.model.skill.SkillModule.getLoadingStateMockData();
        return (
            <div className="pending-artifacts-full-screen-ctr" key={this.state.updateKey}>
                <Scrollbars onScrollFrame={this.handleFullScreenPagination}>
                    <div className="flex-row-with-wrap pending-artifact-list-ctr">
                        {customModulesToRender.map(function (module) {
                            return (<SkilltronUI.view.exploration.ModuleExplorationItemView
                                key={module.partnerId}
                                user={this.props.user}
                                moduleData={module}
                                showSkillInfo={true}
                                userContext={this.props.userContext}
                                onModuleItemClick={this.state.loadingState === 0 ? Utils.emptyFn : this.renderModuleDetails}
                            />);
                        }, this)}
                        {this.state.isLoading && this.state.customModules.length > 0 ? <SkilltronUI.util.LoadingMore/> : ""}
                    </div>
                </Scrollbars>
            </div>
        );

    },

    handleFullScreenPagination: function (frame) {
        if (frame.top >= 0.9 && !this.state.isLoading) {
            this.loadMore();
        }
    },

    updateCustomModules: function () {
        var customModulesConfig = this.props.user.getCustomModulesConfig();
        var toExcludeEnrolledModules = customModulesConfig && customModulesConfig.apiParams && customModulesConfig.apiParams.toExcludeEnrolledModules === true;
        if (toExcludeEnrolledModules) {
            this.getCustomModules(false, true);
        }
    },

    renderModuleDetails: function (module) {
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                onEnrolled={this.updateCustomModules}
                                                                                user={this.props.user}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    }

});
