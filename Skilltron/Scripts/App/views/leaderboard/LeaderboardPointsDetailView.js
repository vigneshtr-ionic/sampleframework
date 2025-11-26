Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.leaderboard");

SkilltronUI.view.leaderboard.LeaderboardPointsDetailView = React.createClass({

    propTypes: {
        user: React.PropTypes.object,
        currentUserData: React.PropTypes.object,
        allUserData: React.PropTypes.object,
        userContext: React.PropTypes.number.isRequired,
        onClose: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        programId: React.PropTypes.number,
        onRendered: React.PropTypes.func,
        onPopupclose: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            updateWidgetTitle: Utils.emptyFn, //Widget Props
            onRendered: Utils.emptyFn,//Widget Props
            onPopupclose: Utils.emptyFn
        };
    },

    getInitialState: function () {
        var mockUser = {
            userFullName: "",
            userId: "",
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
            userScore: 0,
        };
        var leaderboardMockData = {
            allUsers: [mockUser, mockUser, mockUser, mockUser, mockUser, mockUser, mockUser],
            currentUserData: mockUser

        };
        return {
            leaderboardData: leaderboardMockData.allUsers,
            topThreeUsers: [mockUser, mockUser, mockUser],
            userDefinedFieldCollection: [],
            loadingMore: false, // Used for CORP flow
            userDefinedFieldsLoading: 0,
            shouldDisplayLoadMore: true,
            currentUserData: mockUser,
            viewState: 1
        };
    },

    componentDidMount: function () {
        this.plotChart();
    },

    render: function () {
        var me = this;
        var tabs = [
            {
                name: "My Points",
                data: 1,
                iconCls : "",
                ctrCls : "laederboard-tabs",
                active: this.state.viewState === 1
            },
            {
                name: "Rule Book",
                data: 2,
                iconCls : "",
                ctrCls : "laederboard-tabs",
                active: this.state.viewState === 2
            }
        ];
        var toRender;
        switch(this.state.viewState) {
            case 1:
                toRender = this.renderMyPoints();
                break;
            case 2:
                toRender = this.renderRuleBook();
                break;
        }
        var pointsScored = "{0} Points".format(me.props.currentUserData.userScore);
        return (
            <div className={"leaderboard-points-details"}>
                <div className={"module-header"}>
                    <div className={"leaderboard-container"}>
                        <ul className={"leaderboard-list"}>
                            <li className={"leaderboard-item"}>
                                {me.renderUserThumbnail(me.props.currentUserData)}
                                <div className={"user-info text-left"}>
                                    <span className={"user-full-name show-loading-placeholder"}>{me.props.currentUserData.userFullName} </span>
                                    <div className={"user-udf show-loading-placeholder"}>{pointsScored}</div>
                                </div>
                            </li>
                        </ul>
                    </div>
                    <AppButton buttonCls="close-alert-button"
                               buttonIconCls="icon-wrong"
                               clickHandler={this.onPopupclose}/>
                </div>
                <div className={"module-body"}>
                    <TabbedComponent ctrCls="center-tab-switch" tabs={tabs}
                                     onTabSelection={this.changeViewState}/>
                    <div className={"tab-content"}>
                        {toRender}
                    </div>
                </div>
            </div>
        )
    },

    renderUserThumbnail: function (userItem) {
        var userThumbnail = "";
        if (userItem.userImage == null || userItem.userImage === "") {
            userThumbnail = (<div className={"user-thumbnail"}>
                <div className="thumbnail-name show-loading-placeholder">
                    {Skilltron.model.User.getProfileAlias(userItem.userFullName)}
                </div>
            </div>);
        } else {
            userThumbnail = (
                <SkilltronUI.util.SlickImage ctrCls={"user-thumbnail"}
                                             imageUrl={userItem.userImage}/>
            );
        }
        return userThumbnail;
    },

    renderMyPoints: function () {
      return (
          <div className={"row full-height"}>
              <div className={"col-sm-6 full-height"}>
                  <div className={"full-height"} ref={"leaderBoardReportChart"} />
              </div>
              <div className={"col-sm-6 full-height"}>
                  <Scrollbars>
                      <div className={"leaderboard-container"}>
                          <ul className={"leaderboard-list"}>
                              <li className={"leaderboard-item"}>
                                  <div className={"user-thumbnail"}>
                                      <div className={"thumbnail-name show-loading-placeholder"}>t</div>
                                  </div>
                                  <div className={"user-info text-left"}>
                                      <span className={"user-full-name show-loading-placeholder"}>test </span>
                                      <div className={"user-udf show-loading-placeholder"}>Bangalore | Product</div>
                                  </div>
                              </li>
                              <li className={"leaderboard-item"}>
                                  <div className={"user-thumbnail"}>
                                      <div className={"thumbnail-name show-loading-placeholder"}>t</div>
                                  </div>
                                  <div className={"user-info text-left"}>
                                      <span className={"user-full-name show-loading-placeholder"}>test </span>
                                      <div className={"user-udf show-loading-placeholder"}>Bangalore | Product</div>
                                  </div>
                              </li>
                              <li className={"leaderboard-item"}>
                                  <div className={"user-thumbnail"}>
                                      <div className={"thumbnail-name show-loading-placeholder"}>t</div>
                                  </div>
                                  <div className={"user-info text-left"}>
                                      <span className={"user-full-name show-loading-placeholder"}>test </span>
                                      <div className={"user-udf show-loading-placeholder"}>Bangalore | Product</div>
                                  </div>
                              </li>
                              <li className={"leaderboard-item"}>
                                  <div className={"user-thumbnail"}>
                                      <div className={"thumbnail-name show-loading-placeholder"}>t</div>
                                  </div>
                                  <div className={"user-info text-left"}>
                                      <span className={"user-full-name show-loading-placeholder"}>test </span>
                                      <div className={"user-udf show-loading-placeholder"}>Bangalore | Product</div>
                                  </div>
                              </li>
                          </ul>
                      </div>
                  </Scrollbars>
              </div>
          </div>
      );
    },

    plotChart: function () {
        if (this.state.viewState !== 1) {
            return false;
        }
        var me = this,
            chartEl = ReactDOM.findDOMNode(this.refs.leaderBoardReportChart);
        var contentChart = new Highcharts.Chart({
            chart: {
                type: '',
                renderTo: chartEl,
                backgroundColor: '#FFF',
                style: {
                    fontFamily: 'inherit'
                }
            },
            exporting: {enabled: false},
            credits: {enabled: false},
            tooltip: {enabled: false},
            title: {
                text: ''
            },
            yAxis: {
                labels: {
                    enabled: false
                },
                visible: false,
                reversed: Skilltron.app.AppHelper.isRtl()
            },
            xAxis: {
                type: 'category',
                categories: this.props.categories,
                labels: {
                    useHTML: true
                },
                opposite: Skilltron.app.AppHelper.isRtl()
            },
            legend: {
                rtl: Skilltron.app.AppHelper.isRtl(),
                enabled: false,
                useHTML: true
            },
            plotOptions: {
                series: {
                    label: {
                        connectorAllowed: false
                    },
                    pointStart: 2010
                }
            },
            series: [{
                name: 'user1',
                data: [43934, 52503, 57177, 69658, 97031, 119931, 137133, 154175]
            }, {
                name: 'user2',
                data: [24916, 24064, 29742, 29851, 32490, 30282, 38121, 40434]
            }]
        });
        return contentChart;
    },

    renderRuleBook: function () {
      return (
          <Scrollbars>
              <SkilltronUI.view.admin.LeaderBoardSettings user={this.props.user} />
          </Scrollbars>
      )
    },

    changeViewState: function (tabNumber) {
        this.setState({
            viewState: tabNumber
        },function(){
            this.plotChart();
        });
    },

    onPopupclose: function () {
        Skilltron.app.AppHelper.hideUserAlert();
        this.props.onPopupclose();
    },


});
