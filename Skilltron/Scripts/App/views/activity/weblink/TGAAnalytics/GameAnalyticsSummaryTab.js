Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.weblink");

SkilltronUI.view.weblink.GameAnalyticsSummaryTab = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        activity: React.PropTypes.object
    },

    getInitialState: function () {
        return {
          gameSummary: {}
        }
    },

    gameAnalyticsChart: null,

    componentDidMount: function(){
      this.getGameDetails();
    },

    componentWillUnmount: function () {
        if (this.gameAnalyticsChart) {
            this.gameAnalyticsChart.destroy();
            console.info('Destroyed Game Analytics chart');
        }
    },

    getGameDetails: function(){
      var me = this,
      getGameDetails = new Heuristix.AjaxCaller({
              serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/tgaanalytics/getOverAllMetrics/{1}"
              .format(me.props.activity.activityId)),
              callType: Heuristix.AjaxCaller.MethodTypes.GET,
              callback: function (data) {
                  var response = JSON.parse(data);
                  me.setState({
                    gameSummary: response,
                    loadingState: 2
                  }, function(){
                    me.initializeAttendanceChart()
                  });
              }
      });
      getGameDetails.submitRequest();
    },

    showData: function(){

      var statsWidgets = [
        {
          'widgetKey': 1,
          'text': '{0}',
          'iconCls': "icon-users",
          'key': 'noOfUsersTotal',
          'showAnimatedCounter': true,
          'headingText': 'Total Users'
        },
        {
          'widgetKey': 2,
          'text': '{0}',
          'iconCls': "icon-podium",
          'key': 'highScore',
          'showAnimatedCounter': true,
          'headingText': 'HighScore'
        },
        {
          'widgetKey': 3,
          'text': '{0}',
          'iconCls': "icon-game",
          'key': 'totalPlay',
          'showAnimatedCounter': true,
          'headingText': 'Total Plays'
        }
      ];

      var me = this;
      var gameInfoWidgets = statsWidgets.map(function(statData){
            return (
              <div className="widget-ctr" key={statData.widgetKey}>
                <div className="icon-ctr">
                  <AppIcon iconCls={statData.iconCls} />
                </div>
                <div className="details-ctr">
                  {statData.showAnimatedCounter ? <AnimatedCounter stringFormat={statData.stringFormat ? statData.stringFormat : "{0}" } formatNumbers={true} ctrCls="count-text" id={statData.key} duration={1500} number={me.state.gameSummary[statData.key]}/>
                                                : <div className="count-text">{statData.text.format(me.state.gameSummary[statData.key])}</div>}
                  <div className="heading-ctr">
                    {statData.headingText}
                  </div>
                </div>
              </div>
            );
          });

      var averageTimeDuration = moment.duration(me.state.gameSummary.averagePlayDuration);

      gameInfoWidgets.push(
        <div className="widget-ctr extended-widget" key={4}>
          <div className="icon-ctr">
            <AppIcon iconCls={'icon-clock-2'} />
          </div>
          <div className="details-ctr">
            <div>
              {averageTimeDuration.hours() !== 0
                ? <AnimatedCounter stringFormat={"{0} Hours "} formatNumbers={true} ctrCls="count-text" id={'a1'} duration={1500} number={averageTimeDuration.hours()}/>
                : null}
              {averageTimeDuration.minutes() !== 0
                ? <AnimatedCounter stringFormat={"{0} Minutes "} formatNumbers={true} ctrCls="count-text" id={'a2'} duration={1500} number={averageTimeDuration.minutes()}/>
                : null}
              {averageTimeDuration.seconds() !== 0
                ? <AnimatedCounter stringFormat={"{0} Seconds "} formatNumbers={true} ctrCls="count-text" id={'a3'} duration={1500} number={averageTimeDuration.seconds()}/>
                : null}
            </div>
            <div className="heading-ctr">
              {'Avg. Play Duration'}
            </div>
          </div>
        </div>
      );

      var renderUI = (
        <div className="game-analytics-summary-ctr full-width">
            <div className="game-details-ctr full-width">
              <div className="game-details">
                <div className="heading">Game Details</div>
                <div><span className="param">{'Name'}</span>: {this.state.gameSummary.gameName}</div>
                <div><span className="param">{'Levels'}</span>: <AnimatedCounter id={'Levels'} duration={1500} number={this.state.gameSummary.totalLevels}/></div>
                <div><span className="param">{'Questions per level'}</span>: <AnimatedCounter id={'Questions'} duration={1500} number={this.state.gameSummary.questionsPerLevel}/></div>
                <div><span className="param">{'Pass percentage'}</span>: {"{0}%".format(this.state.gameSummary.passPercentage)}</div>
                <div><span className="param">{'Total questions'}</span>: <AnimatedCounter id={'Total'} duration={1500} number={this.state.gameSummary.totalQuestions}/></div>
              </div>
              <div id="stat-graph-ctr" className="stat-graph-ctr">
                <div ref="attendanceAnalyticschartContainer" />
              </div>
            </div>

            <div className="game-stats-ctr">
              {gameInfoWidgets}
            </div>

        </div>
      );
      return renderUI;
    },

    showEmptyData: function(){
      var loadingView = (
        <div className="center-loading-message">
            <div className="loading-expanding-circles-dark"/>
            <div className="loading-message">{'No Analytics found for the Game'}</div>
        </div>
      );
      return loadingView;
    },

    showFetchingMessage: function(){
      var loadingView = (
        <div className="center-loading-message">
            <div className="loading-expanding-circles-dark"/>
            <div ref="attendanceAnalyticschartContainer" />
            <div className="loading-message">{'Loading Game Analytics dashboard...'}</div>
        </div>
      );
      return loadingView;
    },

    initializeAttendanceChart: function () {
        var chartEl = ReactDOM.findDOMNode(this.refs.attendanceAnalyticschartContainer),
            themelist = new Skilltron.model.ThemeList(),
            series = [{
              data: [{
                name: 'Failed',
                y: (this.state.gameSummary.noOfUsersFailed / this.state.gameSummary.noOfUsersTotal) * 100,
                color: '#555'
              }, {
                name: 'Passed',
                y: (this.state.gameSummary.noOfUsersPassed / this.state.gameSummary.noOfUsersTotal) * 100,
                color: themelist.getCurrentAccentColor() || '#555',
                sliced: true,
                selected: true
              }, {
                name: 'Not Attempted',
                y: ((this.state.gameSummary.noOfUsersTotal - this.state.gameSummary.noOfUsersAttempted) / this.state.gameSummary.noOfUsersTotal) * 100,
                color: '#dadada'
              }]
            }],
            me = this;

        var ctrHeight = document.getElementById("stat-graph-ctr").offsetHeight;

        this.gameAnalyticsChart = new Highcharts.Chart({
          chart: {
            plotBackgroundColor: null,
            plotBorderWidth: null,
            renderTo: chartEl,
            plotShadow: false,
            type: 'pie',
            height: ctrHeight
          },
          title: {
            text: 'Analytics for {0}'.format(me.state.gameSummary.gameName)
          },
          tooltip: {
            // pointFormat: '<b>{point.percentage:.1f}%</b>'
            formatter: function() {
              return false;
            }
          },
          plotOptions: {
            pie: {
              allowPointSelect: true,
              cursor: 'pointer',
              dataLabels: {
                enabled: true,
                format: '<b>{point.name}</b>: {point.percentage:.1f} %',
              }
            }
          },
          series: series
        });
    },

});
