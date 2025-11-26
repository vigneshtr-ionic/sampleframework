Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.programs");

SkilltronUI.view.programs.ProgramsUserBarView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object,
        programId: React.PropTypes.number,
        onProgramFetch: React.PropTypes.func,
        clickHandler: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onProgramFetch: Utils.emptyFn,
            clickHandler: Utils.emptyFn
        };
    },

    componentDidMount: function () {
        var me = this;
        var getProgramData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/getProgramData/{0}".format(this.props.programId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (responseText) {
                var programData = JSON.parse(responseText);
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    programName: programData.name
                }, function () {
                    me.props.onProgramFetch(programData);
                });
            }
        });
        getProgramData.submitRequest();
    },

    showData: function () {
        return (
            <div className={"program-side-bar " + this.props.ctrCls} onClick={this.props.clickHandler}>
                <div className="program-name" title={this.state.programName}>{this.state.programName}</div>
                <AppIcon iconCls="icon-manage-group" ctrCls="group-icon"/>
            </div>);
    },

    showFetchingMessage: function () {
        return (
            <div className={"program-side-bar " + this.props.ctrCls}>
                <div className="program-name">
                    <div className="loading-spinner"></div>
                </div>
                <AppIcon iconCls="icon-manage-group" ctrCls="group-icon"/>
            </div>);
    },

    showEmptyData: function () {
        return Utils.emptyFn();
    }
});