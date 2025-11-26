import withUniqueId from "../../components/hoc/uniqueIdForComponents/withUniqueId";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

const ContinueLearningView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.WidgetScrollMixin, SkilltronUI.mixin.LogglyMixin],
    propTypes: {
        onRendered: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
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
            artifacts: [],
            selectedArtifact: null,
            artifactViewSource: Skilltron.model.Artifact.ViewSource.IN_PROGRESS,
            isLoading: false,
            skip: 0,
            limit: 10,
            totalCount: 0,
            isFetched: false
        };
    },

    componentDidMount: function () {
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView);
        if (this.props.isFullScreen) {
            this.getInprogressArtifacts();
        }
    },

    componentWillUnmount: function () {
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
    },

    onWidgetInView: function (widgetId) {
        if (widgetId === "continueLearningView") {
            if (!this.state.isFetched) {
                this.logInitialTime(this.props.user, this.props.logInfo);
                this.getInprogressArtifacts();
            }
        }
    },

    getInprogressArtifacts: function (isLoadMore) {
        var me = this;
        var limit = this.state.limit;
        var skip = this.state.skip + (isLoadMore ? limit : 0);
        this.setState({
            isLoading: true,
            isFetched: true
        });
        var getInprogressArtifactsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                "api/artifacts/inprogress?limit={0}&skip={1}&getTotalCount={2}".format(
                    limit,
                    skip,
                    !isLoadMore
                )
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            loggingEnabled: me.props.user.isLoggingEnabled(),
            logSender: "Inprogress Artifacts",
            userName: me.props.user.userName,
            dbPointer: me.props.user.dbPointer,
            callback: function (responseText) {
                me.logLoadedTime()
                var response = JSON.parse(responseText);
                var artifacts = me.state.artifacts.concat(response.results.map(Skilltron.model.ArtifactModule.getArtifactModuleData));

                var isEmptyWidget = artifacts.length === 0;
                if (!isEmptyWidget) {
                    me.setState({
                        artifacts: artifacts,
                        totalCount: isLoadMore ? me.state.totalCount : response.count,
                        skip: skip,
                        limit: limit,
                        isLoading: false,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                } else {
                    me.setState({
                        isLoading: false,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
                    });
                }
                var onRender = {
                    isEmptyWidget: isEmptyWidget,
                    showViewAll: !isEmptyWidget
                };
                me.props.onRendered(onRender);
            }
        });
        getInprogressArtifactsOperation.submitRequest();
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

    renderModules: function () {
        var toRender = [],
            mockModules = Skilltron.model.skill.SkillModule.getLoadingStateMockData().recommendedModules,
            moduleData = this.state.artifacts;
        var isLoading = this.state.isLoading;
        moduleData.forEach(function (moduleObject, i) {
            var moduleClassFn = moduleObject.isArtifact() ? Skilltron.model.ArtifactModule : Skilltron.model.skill.SkillModule;
            var module = new moduleClassFn(moduleObject);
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
                                                                                moduleData={module}
                                                                                showSkillInfo={true}
                                                                                userContext={this.props.userContext}
                                                                                onModuleItemClick={this.state.loadingState === 0 ? Utils.emptyFn : this.setSelectedArtifact}/>
                    );
                    break;
            }
        }, this);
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
        return (
            <div className={"my-explore-listing-scrollbar"}>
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
        if (this.state.artifacts.length < this.state.totalCount) {
            this.getInprogressArtifacts(true);
        }
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noContentAvailable")}
                    ctrCls={"empty-learner-widget-view"}
                    displayAddBtn={false}
                    iconCls="empty-learner-widget"
                    isNewIcon={true}/>
    },

    renderModulesInFullScreen: function () {
        var artifactsToRender = this.state.artifacts.length > 0 ? this.state.artifacts : Skilltron.model.skill.SkillModule.getLoadingStateMockData();
        var cardSize = {
            width: 277,
            height: 367,
            margin: 20
        };
        // Refer .module-item-container _CorporateLandingPageView.scss

        return (
            <div className="pending-artifacts-full-screen-ctr">
                <Scrollbars onScrollFrame={this.handleFullScreenPagination}>
                    <div className="flex-row-with-wrap pending-artifact-list-ctr">
                        {artifactsToRender.map(function (module) {
                            return (<SkilltronUI.view.exploration.ModuleExplorationItemView
                                key={module.partnerId}
                                user={this.props.user}
                                moduleData={module}
                                showSkillInfo={true}
                                userContext={this.props.userContext}
                                onModuleItemClick={this.state.loadingState === 0 ? Utils.emptyFn : this.setSelectedArtifact}
                            />);
                        }, this)}
                        {this.state.isLoading && this.state.artifacts.length > 0 ? <SkilltronUI.util.LoadingMore/> : ""}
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

    setSelectedArtifact: function (module, viewSource) {
        var modules = this.state.artifacts;
        var artifact = (modules || []).find(function (a) {
            return a.moduleId === module.moduleId;
        });
        var currentViewSource = viewSource || Skilltron.model.Artifact.ViewSource.IN_PROGRESS;
        if (!!artifact) {
            artifact.setEnrollmentState(true);
        }
        this.setState({
            selectedArtifact: module,
            artifactViewSource: currentViewSource,
            artifacts: modules
        }, function () {
            Skilltron.app.AppHelper.openArtifact(module, currentViewSource);
        });
    }

});

SkilltronUI.view.corporate.ContinueLearningView = withUniqueId(ContinueLearningView, "continue-learning-view-1743654235673")