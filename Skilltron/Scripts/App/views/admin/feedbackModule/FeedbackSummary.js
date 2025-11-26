Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.FeedbackSummary = React.createClass({
  mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin , SkilltronUI.mixin.TimeDurationTabsMixin],

  propTypes: {
    userContext: React.PropTypes.number,
    user: React.PropTypes.object
  },

  getInitialState: function() {
    return {
      showAveragePlotsForFeedback : true,
      hideTimeSelector: true,
      selectedTabName : "Last week", // needed to display as the legend for the graph
      programList: [],
      selectedProgramIds: [],
      showSelectProgramToast: false
    };
  },

  feedbackChart: null,

  attendanceChart: null,

  showFetchingMessage: function() {
    var message = S.getLocaleText("analyticsView.summary.fetchingViewMessage"),
      containerCls = "white-bg text-center";
    return (
      <div className="admin-feedback feedback-summary-with-duration-tabs">
      {this.getProgramSelector()}
      {this.renderTimeTabs("time-tabs-ctr" , false)}
        {this.getCenteredMessageDisplay(containerCls, message, true)}
      </div>
    );
  },

  componentWillUnmount: function () {
      if (this.feedbackChart || this.attendanceChart) {
          this.feedbackChart.destroy();
          this.attendanceChart.destroy();
      }
  },

  showData: function() {
    var summaryView = (
      <div className="admin-feedback feedback-summary-with-duration-tabs">
      {this.getProgramSelector()}
      {this.renderTimeTabs("time-tabs-ctr" , false)}
        <div className={"feedback-ctr student-analytics-ctr white-bg text-center feedback-summary " +  ((this.state.selectedTabIndex === 6) ? "" : "no-time-duration-dropdowns")}>
            <div ref="activityAnalyticschartContainer" />
            <div ref="attendanceAnalyticschartContainer" />
        </div>
        <div className={"select-program-toast " + (this.state.showSelectProgramToast ? "active" : "")}>
            {S.getLocaleText("analyticsView.summary.toastMsg")}
        </div>
      </div>
    );

    return <div className="full-height">{summaryView}</div>;
  },

  showEmptyData: function() {
    var containerCls = "student-analytics-ctr white-bg text-center";
    return (
      <div className="admin-feedback feedback-summary-with-duration-tabs">
      {this.getProgramSelector()}
      {this.renderTimeTabs("time-tabs-ctr" , false)}
        <SkilltronUI.util.EmptyDataView
          displayMsg={S.getLocaleText("analyticsView.summary.emptyViewMessage")}
          iconCls="icon-feedback"
          ctrCls={containerCls}
        />
        <div className={"select-program-toast " + (this.state.showSelectProgramToast ? "active" : "")}>
            {S.getLocaleText("analyticsView.summary.toastMsg")}
        </div>
      </div>
    );
  },

  componentDidMount: function() {
    this.setState({
      loadingState:
        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates
          .FETCHING
    });
    var me = this;
    var getProgramsOperation = new Heuristix.AjaxCaller({
      serviceUrl: Skilltron.app.AppHelper.getServerUrl(
        "api/program/getAllPrograms"
      ),
      callType: Heuristix.AjaxCaller.MethodTypes.GET,
      callback: function(responseText) {
        var programsData = JSON.parse(responseText),
          programList = [];
        programsData.forEach(function(programData) {
          programList.push(new Skilltron.model.Program(programData));
        });
        me.setState({
          programList: programList,
          selectedProgramIds: [{value: 0,label: S.getLocaleText("analyticsView.courseAnalytics.allProgramsDropdownOptionLabel"),imageUrl: 'icon-modules'}]
        });
      }
    });
    getProgramsOperation.submitRequest();
    this.getSummaryDetails();
//    this.getAttendanceDetails();
  },

  /*getGraphTabs: function(){
      var tabs = [{"tabIndex":1 , "tabName": "Day-wise Attendance Summary"},{"tabIndex":2 , "tabName": "Day-wise Feedback Summary"}],graphTabs = [];

      tabs.forEach(function(tabData){
        graphTabs.push(
          <div key={tabData.tabIndex} className={"graph-type-selection-tab " + (this.state.selectedGraphTabIndex === tabData.tabIndex ? "active" : "")}
               onClick={this.selectGraphTab.bind(this , tabData)}>{tabData.tabName}</div>
        )
      },this);

      return graphTabs;
  },*/



  getProgramSelector: function() {
    var programOptions = [{value: 0,label: S.getLocaleText("analyticsView.courseAnalytics.allProgramsDropdownOptionLabel"),imageUrl: 'icon-modules'}];
    this.state.programList.forEach(function(program) {
      programOptions.push({
        imageUrl: program.imageUrl,
        label: program.name,
        value: program.programId
      });
    });

    return (
      <div className="program-selector-ctr ">
      <div className="program-filter-heading">{S.getLocaleText("analyticsView.summary.dropDownPrefix")}</div>
          <SelectControl
            className="program-selector feedback-widget text-left"
            placeholder={S.getLocaleText(
              "analyticsView.courseAnalytics.selectProgramPlaceholder"
            )}
            multi={true}
            backspaceToRemoveMessage=""
            value={this.state.selectedProgramIds}
            options={programOptions}
            onChange={this.handleProgramSelection}
            disabled={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
          />
      </div>
    );
  },

  handleProgramSelection: function(currentSelections) {
    if(currentSelections !== null){
      var currentSelectedIds = currentSelections.map(function(currentSelection) {
        return currentSelection.value;
      });

      var selectedPrograms = [];
      if (currentSelectedIds.contains(0)) {
        if(this.state.selectedProgramIds.length === 0){
          selectedPrograms = [
            currentSelections.find(function(currentSelection) {
              return currentSelection.value === 0;
            })
          ];
        }else{
          if(this.state.selectedProgramIds[0].value === 0){
            selectedPrograms = [
              currentSelections.find(function(currentSelection) {
                return currentSelection.value !== 0;
              })
            ];
          }else{
            selectedPrograms = [
              currentSelections.find(function(currentSelection) {
                return currentSelection.value === 0;
              })
            ];
          }
        }

      } else {
          selectedPrograms = currentSelections;
      }
      this.setState({
          selectedProgramIds: selectedPrograms
      }, function(){
          if(selectedPrograms.length !== 0){
              this.getSummaryDetails();
          }
      });
    }
  },

  /*selectGraphTab: function(tabData){
    this.setState({
        "selectedGraphTabIndex" : tabData.tabIndex
    })
},

  selectDurationTab: function(tabData){
    if(tabData.tabIndex === 1){
        this.setState({
            hideTimeSelector : !(this.state.selectedTabIndex === 1 && this.state.hideTimeSelector)
        })
    };
    if(this.state.selectedTabIndex !== tabData.tabIndex){
        var timeVariables = {
            availableUntil : tabData.availableUntil,
            availableFrom : tabData.availableFrom,
            selectedTabIndex : tabData.tabIndex,
            selectedTabName : tabData.tabName
        };
        if(tabData.tabIndex === 1){
            timeVariables["hideTimeSelector"] = true;
        }
        if(this.state.selectedProgramIds.length !== 0){
            this.setState(timeVariables , function(){
                    this.getSummaryDetails();
            });
        }else{
            var me = this;
            this.setState({
                showSelectProgramToast : true
            }, function(){
                setTimeout(function(){
                    me.setState({
                        showSelectProgramToast : false
                    })
                }, 2000)
            });
        }
    }
  },*/

  onTimeSelection: function(){
          if(this.state.selectedProgramIds.length !== 0){
              this.getSummaryDetails();
          }else{
              var me = this;
              this.setState({
                  showSelectProgramToast : true
              }, function(){
                  setTimeout(function(){
                      me.setState({
                          showSelectProgramToast : false
                      })
                  }, 2000)
              });
          }
  },

  initializeAttendanceChart: function () {
      var chartEl = ReactDOM.findDOMNode(this.refs.attendanceAnalyticschartContainer),
          themelist = new Skilltron.model.ThemeList(),
          currentTheme = themelist.getCurrentTheme(),
          series = [{
            name: ( S.getLocaleText("analyticsView.summary.legend").format("Attendance Percentage" , Math.round(this.state.attendanceChartData.averageOfAttendances))),
            data: this.state.attendanceChartData.attendanceChartPoints,
            type: 'spline',
            color: currentTheme["themeNeutral6"],
          }],
          plotLines = [{
            color: currentTheme["themeNeutral6"],
            value: this.state.attendanceChartData.averageOfAttendances,
            width: '1',
            zIndex: 2,
            dashStyle: 'longDash',
            label: {
                text: 'Avg',
                align: 'right',
                style: {
                    color: currentTheme["themeNeutral6"],
                    fontSize: '10'
                }
            }
        }],
        me = this;

      var plotLinesData = me.state.showAveragePlotsForFeedback ? plotLines : [];
      this.attendanceChart = new Highcharts.Chart({
          chart: {
              type: 'line',
              height: 50 + "%",
              renderTo: chartEl,
              backgroundColor: null,
              style: {
                  fontFamily: 'inherit',
                  fontSize: '18'
              }
          },
          tooltip: {
              formatter: function () {
                  return "Average Attendance <br/> for {0} was : {1}".format(moment(me.state.availableFrom).add(this.x, "d").format('MMM DD'),this.y);
              }
          },
          credits: {enabled: false},
          title: {
              text: S.getLocaleText("analyticsView.summary.chartTitle").format(this.state.selectedTabName)
          },
          xAxis: {
              allowDecimals: false,
              labels: {
                  formatter: function () {
                      return me.formatDateValue(this.value);
                  },
                  useHTML: true
              },
              lineColor: "#ccd6eb",
              tickColor: "#ccd6eb",
              opposite: Skilltron.app.AppHelper.isRtl()
          },
          yAxis: {
              min: 0,
              ceiling: 100,
              title: {
                  text: S.getLocaleText("analyticsView.summary.attendanceYaxisTitle")
              },
              allowDecimals: false,
              reversed: Skilltron.app.AppHelper.isRtl(),
              plotLines: plotLinesData
          },
          legend: {
              itemDistance: 50,
              itemStyle: {
                  fontWeight: "bold",
                  fontSize: "12px"
              },
              itemHiddenStyle: {
                  "text-decoration": "none",
                  "color": "rgba(0,0,0,.3)"
              }
          },
          plotOptions: {
              line: {
                  lineWidth: 2,
                  states: {
                      hover: {
                          lineWidth: 3
                      }
                  },
                  marker: {
                      enabled: false
                  }
              },
              series: {
                  states: {
                      inactive: { opacity: 1 }
                  }
              }
          },
          series: series
      });
  },

  initializeFeedbackChart: function () {
      var chartEl = ReactDOM.findDOMNode(this.refs.activityAnalyticschartContainer);
      // var liveClassAnalyticsChartPoints = this.state.liveClassAnalyticsChartPoints;
      var themelist = new Skilltron.model.ThemeList();
      var currentTheme = themelist.getCurrentTheme();

      var series = [];
      var plotLines = [];

      this.state.liveClassAnalyticsChartPoints.forEach(function(question, index){
        var questionAxisColor = {
            'color1': 'accent1',
            'color2': 'accent2',
            'color3': 'accent1Light',
            'color4': 'accent1Dark',
            'color5': 'accent2Light',
            'color6': 'accent2Dark'
          };
        series.push({
          name: ( S.getLocaleText("analyticsView.summary.legend").format(question.questionText , Math.round(question.averageOfResponses))),
          data: question.liveClassAnalyticsChartPoints,
          type: 'spline',
          color: currentTheme[questionAxisColor['color' + (index+1)]] || '#555',
        })
        dashStyle: 'solid'
        plotLines.push({
          color: currentTheme[questionAxisColor['color' + (index+1)]] || '#555',
          value: question.averageOfResponses,
          width: '1',
          zIndex: 2,
          dashStyle: 'longDash',
          label: {
              text: 'Avg',
              align: 'right',
              style: {
                  color: currentTheme[questionAxisColor['color' + (index+1)]] || '#555',
                  fontSize: '10'
              }
          }
        })
      });
      var me = this;

      var plotLinesData = me.state.showAveragePlotsForFeedback ? plotLines : [];
      this.feedbackChart = new Highcharts.Chart({
          chart: {
              type: 'line',
              height: 50 + "%",
              renderTo: chartEl,
              backgroundColor: null,
              style: {
                  fontFamily: 'inherit',
                  fontSize: '18'
              }
          },
          tooltip: {
              formatter: function () {
                  return S.getLocaleText("analyticsView.summary.tooltip").format(moment(me.state.availableFrom).add(this.x, "d").format('MMM DD'),this.y);
              }
          },
          credits: {enabled: false},
          title: {
              text: S.getLocaleText("analyticsView.summary.chartHead").format(this.state.selectedTabName)
          },
          xAxis: {
              allowDecimals: false,
              labels: {
                  formatter: function () {
                      return me.formatDateValue(this.value);
                  },
                  useHTML: true
              },
              lineColor: "#ccd6eb",
              tickColor: "#ccd6eb",
              opposite: Skilltron.app.AppHelper.isRtl()
          },
          yAxis: {
              min: 0,
              ceiling: 10,
              title: {
                  text: S.getLocaleText("analyticsView.summary.feedbackYaxisTitle")
              },
              allowDecimals: false,
              reversed: Skilltron.app.AppHelper.isRtl(),
              plotLines: plotLinesData
          },
          legend: {
              itemDistance: 50,
              itemStyle: {
                  fontWeight: "bold",
                  fontSize: "12px"
              },
              itemHiddenStyle: {
                  "text-decoration": "none",
                  "color": "rgba(0,0,0,.3)"
              }
          },
          plotOptions: {
              line: {
                  lineWidth: 2,
                  states: {
                      hover: {
                          lineWidth: 3
                      }
                  },
                  marker: {
                      enabled: false
                  }
              },
              series: {
                  states: {
                      inactive: { opacity: 1 }
                  }
              }
          },
          series: series
      });
  },

  getSummaryDetails: function() {
    var me = this;

    me.setState({
      loadingState:
        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
    });

    var parameters = {
        startDate: this.state.selectedTabIndex === 1 ? this.state.availableFrom : moment(this.state.availableFrom).startOf("day"),
        endDate: this.state.selectedTabIndex === 1 ? this.state.availableUntil : moment(this.state.availableUntil).endOf('day'),
        objectIds: []
    };

    if (this.state.selectedProgramIds.length === 1 && this.state.selectedProgramIds[0].value === 0) {
      parameters.objectIds = [];
    } else {
        parameters.objectIds = this.state.selectedProgramIds.map(function(selectedProgram) {
            return selectedProgram.value;
      });
    }

    var liveClassAnalyticsChartPoints = [];

    var getRowData = new Heuristix.AjaxCaller({
      serviceUrl: Skilltron.app.AppHelper.getServerUrl(
        "api/course/getFeedbackAnalyticsTrend"
      ),
      callType: Heuristix.AjaxCaller.MethodTypes.POST,
      parameterString: JSON.stringify(parameters),
      suppressEvents: true,
      callback: function(data) {
        var response = JSON.parse(data);
        if(response.questions.length !== 0){
          response.questions.forEach(function (question) {
            var averageOfResponses, counter = 0 ,sumOfResponses = 0, questionResponses = [],
            attendanceEntries = [], sumOfAttendances = 0, attendanceCounter = 0, averageOfAttendances;
            response.trendInfo.forEach(function (trend , index){
              if(trend.averageResponse[question.questionId] === 0){
                questionResponses.push(null);
              }else{
                counter++;
                questionResponses.push(Number(trend.averageResponse[question.questionId].toFixed(1)));
              }
              sumOfResponses = sumOfResponses + trend.averageResponse[question.questionId];

            })

            response.attendanceTrendInfo.forEach(function (trend , index){
              if(trend.attendancePercentage === 0){
                attendanceEntries.push(null);
              }else{
                attendanceCounter++;
                attendanceEntries.push(Number(trend.attendancePercentage.toFixed(1)));
              }
              sumOfAttendances = sumOfAttendances + trend.attendancePercentage;
            })

                averageOfResponses = Number((sumOfResponses / counter).toFixed(1));
                averageOfAttendances = Number((sumOfAttendances / attendanceCounter).toFixed(1));


            var attendanceChartData = {"attendanceChartPoints" : attendanceEntries, "averageOfAttendances" : averageOfAttendances};

            liveClassAnalyticsChartPoints.push({
              "questionId": question.questionId,
              "questionText": question.questionText,
              "liveClassAnalyticsChartPoints" : questionResponses,
              "averageOfResponses" : averageOfResponses
            });
            me.setState({
              loadingState:
                SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                liveClassAnalyticsChartPoints: liveClassAnalyticsChartPoints,
                attendanceChartData : attendanceChartData,
                hideTimeSelector : false
            }, function(){
                me.feedbackChart = me.initializeFeedbackChart();
                me.attendanceChart = me.initializeAttendanceChart();
            });
          });
        }else{
          me.setState({
            loadingState:
              SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
              hideTimeSelector : true
          });
        }
      }
    });
    getRowData.submitRequest();
  },

  formatDateValue: function (count) {
      return moment(this.state.availableFrom).add(count, "d").format('MMM DD');
  }
});
