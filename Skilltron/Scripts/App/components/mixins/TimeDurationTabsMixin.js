Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.TimeDurationTabsMixin = {

    getInitialState: function() {
        return {
            availableUntil: moment(),
            availableFrom: moment().subtract(7, "d"),
            selectedTabIndex: 2
        };
    },

    getTabConfiguration: function(){
        var durationTabs = [
            {"tabIndex":1 , "tabName": S.getLocaleText("admin.reportPeriodSelectorView.last24HoursLabel") , "availableUntil":  moment() , "availableFrom":  moment().subtract(24 , 'hours')},
            {"tabIndex":2 , "tabName": S.getLocaleText("admin.reportPeriodSelectorView.lastWeekLabel") , "availableUntil":  moment() , "availableFrom":  moment().subtract(7 , 'days')},
            {"tabIndex":3 , "tabName": S.getLocaleText("admin.reportPeriodSelectorView.lastFortnightLabel") , "availableUntil":  moment() , "availableFrom":  moment().subtract(14 , 'days')},
            {"tabIndex":4 , "tabName": S.getLocaleText("admin.reportPeriodSelectorView.lastMonthLabel") , "availableUntil":  moment() , "availableFrom":  moment().subtract(30 , 'days')}, // assuming the month has 30 days
            {"tabIndex":5 , "tabName": S.getLocaleText("admin.reportPeriodSelectorView.lastQuarterLabel") , "availableUntil":  moment() , "availableFrom":  moment().subtract(90 , 'days')}, // assuming the quarter has 90 days
            {"tabIndex":6 , "tabName": S.getLocaleText("admin.reportPeriodSelectorView.customPeriodLabel") , "availableUntil": this.state.availableUntil  , "availableFrom": this.state.availableFrom}
      ];
      return durationTabs;
    },

    getSelectedtab: function(){
      var tabs =  this.getTabConfiguration();
      var selectedTabdata = tabs.find(function(time){return time.tabIndex === this.state.selectedTabIndex},this);
      return selectedTabdata;
    },

    checkForAvailableFunction: function() {
        if (!Utils.isFunction(this.onTimeSelection)) {
            throw "Consumer should implement onTimeSelection()";
        }
        return true;
    },

    setAvailableFrom: function(value) {
      this.setState({
        availableFrom: value
    });
    },

    setAvailableUntil: function(value) {
      this.setState({
        availableUntil: value
      });
    },


    getDurationSelectiontabs: function(){
      var tabs = this.getTabConfiguration(), durationTabs = [];

      tabs.forEach(function(tabData){
        durationTabs.push(
          <div key={tabData.tabIndex} className={"duration-selection-tab " + (this.state.selectedTabIndex === tabData.tabIndex ? "active" : "")}
               onClick={this.selectDurationTab.bind(this , tabData)}>{tabData.tabName}</div>
        )
      },this);

      return durationTabs;
    },

    renderTimeControls: function() {
      this.checkForAvailableFunction();
      return (
        <div className="admin-feedback">
          <div className="admin-analytics">
            <div className="input-item datepicker-flex datepicker-container">
              <div className="input-label-item datepicker-container">
                {S.getLocaleText(
                  "skillDetailedView.liveModuleSettingsConfigurator.replayAvailableBetweenText"
                )}
              </div>
              <SkilltronUI.util.DateTimePicker
                ref="fromDate"
                ctrCls="datepicker available-from feedback-widget"
                placeholder={S.getLocaleText(
                  "skillDetailedView.liveModuleSettingsConfigurator.replayAvailableFromDatePlaceHolder"
                )}
                includeTimeSelection={false}
                initialValue={this.state.availableFrom}
                onDateChange={this.setAvailableFrom}
                disabled={this.disableTimeControls}
              />
            </div>
            <div className="input-item datepicker-flex datepicker-container">
              <div className="input-label-item datepicker-container">
                {S.getLocaleText(
                  "skillDetailedView.liveModuleSettingsConfigurator.replayAvailableAndText"
                )}
              </div>
              <SkilltronUI.util.DateTimePicker
                ref="toDate"
                ctrCls="datepicker available-until feedback-widget"
                placeholder={S.getLocaleText(
                  "skillDetailedView.liveModuleSettingsConfigurator.replayAvailableUntilPlaceholder"
                )}
                includeTimeSelection={false}
                initialValue={this.state.availableUntil}
                onDateChange={this.setAvailableUntil}
                disabled={this.disableTimeControls}
              />
            </div>
            <div className="filter-btn-container">
              <AppButton
                buttonLabel="common.search"
                buttonCls="filter-btn app-button"
                buttonIconCls="icon-filter-search"
                disabled={this.state.availableFrom.length === 0 && this.state.availableUntil.length === 0 }
                clickHandler={this.onTimeSelection}
              />
            </div>
          </div>
        </div>
      );
    },

    selectDurationTab: function(tabData){
        if(tabData.tabIndex === 6){
            this.setState({
                availableUntil : "",
                availableFrom : "",
                selectedTabIndex : tabData.tabIndex
            });
        }else{
            if(this.state.selectedTabIndex !== tabData.tabIndex){
                var timeVariables = {
                    availableUntil : tabData.availableUntil,
                    availableFrom : tabData.availableFrom,
                    selectedTabIndex : tabData.tabIndex
                };
                this.setState(timeVariables , function(){
                        this.onTimeSelection();
                });
            }
        }
    },

    renderTimeTabs: function (ctrCls , timeSelectorAlwaysOpen) {
        ctrCls = typeof ctrCls !== 'undefined' ? ctrCls : "";
        timeSelectorAlwaysOpen = typeof timeSelectorAlwaysOpen !== 'undefined' ? timeSelectorAlwaysOpen : false;
        return (
            <div className={ctrCls}>
                <div className={"duration-selection-tabs-ctr vertically-centered-tabs " + (this.state.selectedTabIndex === 6 ? "select-time" : "")}>
                  {this.getDurationSelectiontabs()}
                </div>
                <div className={"time-date-selector-ctr " + ((this.state.selectedTabIndex === 6 || timeSelectorAlwaysOpen) ? "active" : "")}>{this.renderTimeControls()}</div>
            </div>
        );
    }
};
