Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.buzz");

SkilltronUI.view.corporate.buzz.BuzzTypeTabs = React.createClass({

    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number.isRequired,
        onTabSelection: React.PropTypes.func.isRequired,
        buzzTypes: React.PropTypes.array,
        buzzType: React.PropTypes.number,
        ctrCls:React.PropTypes.string,
        onTabDataSuccess: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onTabSelection: Utils.emptyFn,
            onTabDataSuccess: Utils.emptyFn,
            buzzType: 1,
            ctrCls:"",
            buzzTypes: []
        }
    },

    getInitialState: function () {
        return {
            tabView: this.props.buzzType
        }
    },

    selectTab: function (selectedTab) {
        var availableBuzzTypes = this.props.buzzTypes;
        this.setState({
            tabView: selectedTab
        }, function () {
            this.props.onTabSelection(availableBuzzTypes[this.state.tabView - 1].buzzPostTypeId);
        });
    },

    render: function () {
        if (this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING) {
            return <SkilltronUI.util.EmptyDataView ctrCls={"programs-empty-view " + this.props.ctrCls}
                                                   iconCls={"icon-buzz-bubbles"}
                                                   displayMsg={"Loading..."}/>;
        }
        var tabs = [], availableBuzzTypes = this.props.buzzTypes;
        if (availableBuzzTypes.length > 1) {
            tabs = availableBuzzTypes.map(function (buzzType, index) {
                return {
                    name: buzzType.typeName,
                    ctrCls: "learner-journey-tab",
                    active: this.state.tabView === index + 1,
                    iconCls: "",
                    data: index + 1
                };
            }, this);
        }

        return (tabs.length > 0) ?
            <TabbedComponent ctrCls={"landing-page-tab-switcher center-tab-switch new-tabs-container {0}".format(this.props.ctrCls)}
                             key={new Date().valueOf()} tabs={tabs}
                             uniqueId={"buzz-type-tabs-1743665922795"}
                             onTabSelection={this.selectTab}/> : null;
    }
});