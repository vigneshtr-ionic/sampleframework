/*
//Vasanth. Hope this will be moved to Live Dashboard

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.LiveMonitorView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired
    },

    getInitialState: function () {
        return {
            liveModules: null,
            viewState: 1 // 1 - Live Modules Listing
        }
    },

    componentDidMount: function () {
        var me = this;
        var getLiveClassConfigOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getLiveClassConfig"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var liveClassConfig = JSON.parse(data);
                Skilltron.app.ConnectivityHelper.checkActiveSessions({
                    url: liveClassConfig.communicationServerUrl,
                    dbPointer: me.props.user.dbPointer
                });

                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    liveModules: [],
                    liveClassConfig: liveClassConfig
                });
            }
        });
        getLiveClassConfigOperation.submitRequest();

        Skilltron.app.ConnectivityHelper.bind("liveclass:started", this.fetchAndShowLiveModules);
        Skilltron.app.ConnectivityHelper.bind("liveclass:ended", this.removeLiveModules);
    },

    componentWillUnmount: function () {
        Skilltron.app.ConnectivityHelper.unbind("liveclass:started", this.fetchAndShowLiveModules);
        Skilltron.app.ConnectivityHelper.unbind("liveclass:ended", this.removeLiveModules);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("admin.liveMonitorView.fetchingMessage");
        return this.getCenteredMessageDisplay("col-xs-12 v-span-viewport-below-top-bar", message, true);
    },

    showEmptyData: function () {
        var message = S.getLocaleText("admin.liveMonitorView.emptyMessage");
        return this.getCenteredMessageDisplay("col-xs-12 live-monitor-section",
            <div>
                <AppIcon ctrCls="live-classes-icon" iconCls="icon-live-interaction" />
                { message }
            </div>);
    },

    showData: function () {
        var toRender;
        if (this.state.viewState === 1) {
            var modulesListing = [];
            var liveModulesToDisplay = this.state.liveModules.filter(function (liveModule) {
                return liveModule.isLiveNow;
            });

            liveModulesToDisplay.forEach(function (module) {
                var key = "module-{0}".format(module.moduleId);
                modulesListing.push(
                    <SkilltronUI.view.skilldetail.ModuleRenderHelper key={key}
                                                                     liveClassConfig={this.state.liveClassConfig}
                                                                     user={this.props.user}
                                                                     userContext={this.props.userContext}
                                                                     moduleData={module}/>);
            }, this);

            toRender = (
                <div className="row v-span-viewport-below-top-bar modules-container live-monitor-section">
                    <div className="col-xs-12 panel-header">{S.getLocaleText("admin.liveMonitorView.heading")}</div>
                    <ul className="col-xs-12 col-md-8 col-md-offset-2 modules-list-container">
                        {modulesListing}
                    </ul>
                </div>);
        }
        return toRender;
    },

    fetchAndShowLiveModules: function (lessonIdsOfLiveSessions) {
        lessonIdsOfLiveSessions = lessonIdsOfLiveSessions || [];

        // Check if the this.state.liveModules contains any of the lessonIdsOfLiveSessions
        this.state.liveModules.forEach(function (currentLiveModule) {
            if (lessonIdsOfLiveSessions.contains(currentLiveModule.lessonId)) {
                lessonIdsOfLiveSessions.remove(currentLiveModule.lessonId);
            }
        });
        if (lessonIdsOfLiveSessions.length === 0) {
            return;
        }

        var me = this;
        var getLiveClassConfigOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getModulesByLessonIds"),
            parameterString: JSON.stringify(lessonIdsOfLiveSessions),
            callback: function (data) {
                var newLiveModulesData = JSON.parse(data);
                if (newLiveModulesData.length === 0) {
                    return;
                }

                var newLiveModules = [], newLiveModule;
                newLiveModulesData.forEach(function (moduleData) {
                    newLiveModule = new Skilltron.model.skill.AdministratorSkillModule(moduleData);
                    newLiveModule.setLiveNow(true);
                    newLiveModules.push(newLiveModule);
                });
                var liveModules = me.state.liveModules.concat(newLiveModules);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    liveModules: liveModules
                });
            }
        });
        getLiveClassConfigOperation.submitRequest();
    },

    removeLiveModules: function (lessonIdsOfOffliveSessions) {
        lessonIdsOfOffliveSessions = lessonIdsOfOffliveSessions || [];
        if (lessonIdsOfOffliveSessions.length === 0) {
            return;
        }

        // Remove all modules from this.state.liveModules, whose lessonId is among lessonIdsOfOffliveSessions
        var liveModules = this.state.liveModules.filter(function (liveModule) {
            return lessonIdsOfOffliveSessions.contains(liveModule.lessonId);
        });
        this.setState({
            loadingState: liveModules.length === 0 ?
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
            liveModules: liveModules
        });
     }

});
*/
