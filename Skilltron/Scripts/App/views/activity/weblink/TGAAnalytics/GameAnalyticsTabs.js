Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.weblink");

SkilltronUI.view.weblink.GameAnalyticsTabs = React.createClass({

    propTypes: {
        activity: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            forceActivityTracking: true
        };
    },

    getInitialState: function () {
        return {
            tabView: 1
        }
    },

    render: function(){

      var tabs = [
          {
              name: "Overall Metrics",
              active: (this.state.tabView === 1),
              data: 1
          },
          {
              name: "By User Defined Fields",
              active: (this.state.tabView === 2),
              data: 2
          },
          {
              name: "By Users",
              active: (this.state.tabView === 3),
              data: 3
          },
          {
              name: "By Questions",
              active: (this.state.tabView === 4),
              data: 4
          }
      ];
      return (<div className="game-analytics-tabs-ctr">
              <TabbedComponent tabs={tabs} onTabSelection={this.onTabSelection} ctrCls="tabs-container center-tab-switch new-tabs-container"/>
              <div className="tab-content">
                {this.getTabContent()}
              </div>
            </div>);
    },

    onTabSelection: function (tabIndex, viewState) {
        this.setState({tabView: tabIndex});
    },

    getTabContent: function () {
        var toRender = "";
        switch (this.state.tabView) {
            case 1:
                toRender = <SkilltronUI.view.weblink.GameAnalyticsSummaryTab activity={this.props.activity}/>;
                break;
            case 2:
                toRender = <SkilltronUI.view.weblink.GameAnalyticsByUDFTab activity={this.props.activity}/>;
                break;
            case 3:
                toRender = <SkilltronUI.view.weblink.GameAnalyticsByUsers activity={this.props.activity}/>;
                break;
            case 4:
                toRender = <SkilltronUI.view.weblink.GameAnalyticsByQuestions activity={this.props.activity}/>;
                break;
        }
        return toRender;
    },



});
