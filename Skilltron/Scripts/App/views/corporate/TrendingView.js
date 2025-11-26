Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.TrendingView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin,SkilltronUI.mixin.WidgetScrollMixin, SkilltronUI.mixin.LogglyMixin],
    propTypes: {
        onRendered: React.PropTypes.func,
        onEnrollment: React.PropTypes.func,
        isFullScreen:React.PropTypes.bool,
        userContext: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            onRendered: Utils.emptyFn,
            onEnrollment: Utils.emptyFn,
            isFullScreen:false
        };
    },

    getInitialState: function () {
        return {
            trendingModules: [],
            selectedArtifact: null,
            artifactViewSource: Skilltron.model.Artifact.ViewSource.TRENDING,
            isFetched: false
        };
    },

    componentDidMount: function () {
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView",this.onWidgetInView);
        if(this.props.isFullScreen){
            this.getTrendingModules();
        }
    },

    componentWillUnmount:function(){
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView",this.onWidgetInView);
    },

    onWidgetInView:function(widgetId){
        if(widgetId==="trendingView"){
            if(!this.state.isFetched){
                this.logInitialTime(this.props.user, this.props.logInfo);
                this.getTrendingModules();
            }
        }
    },

    getTrendingModules: function(){
        var me = this;
        me.setState({
            isFetched: true
        });
        var deferred = [new Promise(function(res, rej){
            var getTrendingModulesOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTrendingModules"),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                loggingEnabled: me.props.user.isLoggingEnabled(),
                logSender: "Trending Modules",
                userName: me.props.user.userName,
                dbPointer: me.props.user.dbPointer,
                callback: function (responseText) {
                    res(JSON.parse(responseText));
                }
            });
            getTrendingModulesOperation.submitRequest();
        })];

        if(this.props.user.isArtifactSearchEnabled()){
            deferred.push(new Promise(function(res, rej){
                var getTrendingArtifactsOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/artifacts/trending"),
                    callType: Heuristix.AjaxCaller.MethodTypes.GET,
                    loggingEnabled: me.props.user.isLoggingEnabled(),
                    logSender: "Trending Artifacts",
                    userName: me.props.user.userName,
                    dbPointer: me.props.user.dbPointer,
                    callback: function (responseText) {
                        res(JSON.parse(responseText));
                    }
                });
                getTrendingArtifactsOperation.submitRequest();
            }));
        }
        Promise.all(deferred).then(this.updateTrendingSet.bind(this));
    },

    updateTrendingSet: function(results){
        this.logLoadedTime()
        var modulesToExplore = (results[0] || []).map(function(module){
            return new Skilltron.model.skill.SkillModule(module);
        });
        var artifacts = (results[1] || []).map(Skilltron.model.ArtifactModule.getArtifactModuleData);
        var mergedList = [];
        //arrange in a way that two artifacts stack next to a modules
        var j = 0;
        for (var i = 0; i < artifacts.length; i+=2, j++) {
            if(modulesToExplore[j]){
                mergedList = mergedList.concat(modulesToExplore[j]);
            }
            mergedList = mergedList.concat(artifacts.slice(i, i + 2));
        }
        if(modulesToExplore[j]){
            mergedList = mergedList.concat(modulesToExplore.slice(j));
        }
        if (mergedList.length > 0) {
            this.setState({
                trendingModules: mergedList,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
        } else {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            });
        }        
        var onRender={
            isEmptyWidget: mergedList.length === 0,
            showViewAll: mergedList.length > 0
        };
        this.props.onRendered(onRender);
    },

    showData: function () {
        if(this.props.isFullScreen){
            return this.renderModulesInFullScreen();
        }
        return this.renderModules();
    },

    showFetchingMessage: function() {
        return this.renderModules();
    },

    renderModules: function () {
        var toRender = [],
        modulesMockData = Skilltron.model.skill.SkillModule.getLoadingStateMockData(),
        moduleData = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE ? this.state.trendingModules : modulesMockData.recommendedModules;
        moduleData.forEach(function (moduleObject, i) {
            var moduleClassFn = (!isLoading && moduleObject.isArtifact()) ? Skilltron.model.ArtifactModule : Skilltron.model.skill.SkillModule;
            var module = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE ? new moduleClassFn(moduleObject) : moduleObject;
            module.isEnrolledInSkill = moduleObject.isEnrolledInSkill;
            switch (module.moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                case Skilltron.model.skill.SkillModule.ModuleTypes.ARTIFACT:
                    toRender.push(
                        <SkilltronUI.view.exploration.ModuleExplorationItemView key={module.moduleId}
                                                                                user={this.props.user}
                                                                                userContext={this.props.userContext}
                                                                                moduleData={module}
                                                                                showSkillInfo={true}
                                                                                onModuleItemClick={this.state.loadingState === 0 ? Utils.emptyFn : this.renderModuleDetails}/>
                    );
                    break;
            }
        }, this);
        var isLoading = this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING;
        return (
            <div className={"my-explore-listing-scrollbar"}>
                    <div className={"full-height my-explore-listing"}>
                        <div
                            className={"full-height recommended-module-container position-relative my-recommendations-landing-page"}>
                            <SkilltronUI.util.HorizontalScroller ctrCls="module-listing-scrolling-element" isLoading={isLoading} callBackOnMore={Utils.emptyFn}>
                                <div className={"modules-container recommendations"}>
                                   <div className={"full-height recommended-modules"}>
                                        <div
                                            className={"full-height module-category recommended-modules-row {0}".format(this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING ? "loading-view" : "")}>
                                                <div className={"module-listing {0}".format(this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING ? "loaded" : "")}>
                                                    {toRender}
                                                </div>
                                        </div>
                                    </div>
                                </div>
                            </SkilltronUI.util.HorizontalScroller>
                        </div>
                    </div>
            </div>);
    },

    showEmptyData: function(){
        return (
            <SkilltronUI.util.EmptyDataView 
                                            displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noContentAvailable")}
                                            displayAddBtn={false}
                                            ctrCls={"empty-learner-widget-view"}
                                            iconCls="empty-learner-widget"
                                            isNewIcon={true}/>
        )
    },

    renderModulesInFullScreen:function(){
        var modulesToRender=this.state.trendingModules.length>0 ? this.state.trendingModules: Skilltron.model.skill.SkillModule.getLoadingStateMockData();
        var cardSize={
            width:277,
            height:367,
            margin:20
        };
        // Refer .module-item-container _CorporateLandingPageView.scss

        return (
            <div className="full-screen-learning-partners-ctr recommendations-ctr">
                <SkilltronUI.util.ShowMoreWidget tag="div" className="learning-partner-fullscreen-container flex-row-with-wrap" itemSize={cardSize} rowsToShow={10}>
                            {modulesToRender.map(function(module){
                                return ( <SkilltronUI.view.exploration.ModuleExplorationItemView
                                            key={module.partnerId}
                                            user={this.props.user}
                                            userContext={this.props.userContext}
                                            moduleData={module}
                                            showSkillInfo={true}
                                            onModuleItemClick={this.state.loadingState === 0 ? Utils.emptyFn : this.renderModuleDetails}
                                            />);
                            },this)}
                </SkilltronUI.util.ShowMoreWidget>
            </div>

            );

    },

    renderModuleDetails: function (module) {
        var extraCls = (this.props.isJourneyMode) ? "journey-mode" : "";
        var isArtifact = module.isArtifact();
        Skilltron.app.AppHelper.showUserAlert({
            messageText: (
                <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay {0}".format(extraCls)}>
                    <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={module}
                                                                                onEnrolled={this.updateModuleState}
                                                                                onModuleOpen={isArtifact ? this.setSelectedArtifact : Utils.emptyFn}
                                                                                user={this.props.user}
                                                                                viewSource={Skilltron.model.Artifact.ViewSource.TRENDING}
                                                                                />
                </SkilltronUI.util.LocalizedOverlay>
            )
        });
    },

    setSelectedArtifact: function(module, viewSource){
        var modules = this.state.trendingModules;
        var artifact = (modules || []).find(function(a){ return a.moduleId === module.moduleId; });
        if(!!artifact){
            artifact.setEnrollmentState(true);
        }
        this.setState({
            selectedArtifact: module,
            artifactViewSource: viewSource,
            trendingModules: modules
        }, function () {
            Skilltron.app.AppHelper.openArtifact(module, viewSource);
        });
    },

    updateModuleState: function () {
        this.props.onEnrollment();
    }

});
