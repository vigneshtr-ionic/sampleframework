Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.ModulesBreakupDetails = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    getInitialState: function () {
        return {
            modulesBreakupDetails: []
        };
    },

    componentDidMount: function () {
        var me = this;
        var getModuleBreakupDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getModulesBreakdownDetails/{0}"
                .format(me.props.skillId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var items = JSON.parse(data);
                me.setState({
                    modulesBreakupDetails: items,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getModuleBreakupDetails.submitRequest();
    },
    showData: function () {
        var renderModuleType = function (data) {
            var moduleTypes = Skilltron.model.skill.SkillModule.getModuleTypesAndNames();
            var moduleType = moduleTypes.find(function(moduleData){return moduleData.moduleType === data.moduleType});
            var displayValue = moduleType.typeName;
            return (
                <div>
                    <div className="hidden-sm hidden-md hidden-lg text-left">
                        {"{0} : {1}".format(this.name, displayValue)}
                    </div>
                    <div className="hidden-xs">
                        {"{0}".format(displayValue)}
                    </div>
                </div>
            );
        };

        var columns = [
            {
                key: "moduleName",
                name: S.getLocaleText("skillDetailedView.analytics.moduleBreakup.details.moduleNameColumnHeading"),
                cls: "col-sm-8 col-xs-6 break-long-text ",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "moduleType",
                name: S.getLocaleText("skillDetailedView.analytics.moduleBreakup.details.moduleTypeColumnHeading"),
                cls: "col-sm-4 col-xs-6 break-long-text ",
                sortable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: renderModuleType
            }
        ];

        return <SkilltronUI.util.GridWidget ctrCls="analytics-details"
                                            columns={columns}
                                            rowsData={this.state.modulesBreakupDetails} />;
    },

    showEmptyData: function () {
        return (<div>
            {S.getLocaleText("widgets.common.noDataFound")}
        </div>);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("skillDetailedView.analytics.moduleBreakup.details.fetchInProgress"),
            containerCls = "fetching-message analytics-widget-container" + this.props.ctrCls;
        return this.getCenteredMessageDisplay(containerCls, message, true);
    }

});
