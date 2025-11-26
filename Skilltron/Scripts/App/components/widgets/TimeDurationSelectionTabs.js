Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.TimeDurationSelectionTabs = React.createClass({
    propTypes: {
        selectedTabIndex: React.PropTypes.number,
        ctrCls: React.PropTypes.string,
        availableUntil: React.PropTypes.object,
        availableFrom: React.PropTypes.object,
        onTimeSelection: React.PropTypes.func,
        onDurationTabSelection: React.PropTypes.func,
        setAvailableUntil: React.PropTypes.func,
        setAvailableFrom: React.PropTypes.func,
        disableTimeControls: React.PropTypes.bool,
        timeSelectionDropdownAlwaysOpen: React.PropTypes.bool
    },

    getDefaultProps: function(){
        return {
            selectedTabIndex: 2,
            ctrCls: "",
            availableUntil: moment(),
            availableFrom: moment().subtract(7, "d"),
            onTimeSelection: Utils.emptyFn,
            setAvailableUntil: Utils.emptyFn,
            setAvailableFrom: Utils.emptyFn,
            onDurationTabSelection: Utils.emptyFn,
            disableTimeControls: false,
            timeSelectionDropdownAlwaysOpen: false
        }
    },

    getTabConfiguration: function(){
        var durationTabs = [
            {"tabIndex":1 , "tabName": "Last 24 hours" , "availableUntil":  moment() , "availableFrom":  moment().subtract(24 , 'hours')},
            {"tabIndex":2 , "tabName": "Last week" , "availableUntil":  moment() , "availableFrom":  moment().subtract(7 , 'days')},
            {"tabIndex":3 , "tabName": "Last fortnight" , "availableUntil":  moment() , "availableFrom":  moment().subtract(14 , 'days')},
            {"tabIndex":4 , "tabName": "Last month" , "availableUntil":  moment() , "availableFrom":  moment().subtract(30 , 'days')}, // assuming the month has 30 days
            {"tabIndex":5 , "tabName": "Last quarter" , "availableUntil":  moment() , "availableFrom":  moment().subtract(90 , 'days')}, // assuming the quarter has 90 days
            {"tabIndex":6 , "tabName": "Custom Period" , "availableUntil": this.props.availableUntil  , "availableFrom": this.props.availableFrom}
      ];
      return durationTabs;
    },

    getSelectedtab: function(){
      var tabs =  this.getTabConfiguration();
      var selectedTabdata = tabs.find(function(time){return time.tabIndex === this.props.selectedTabIndex},this);
      return selectedTabdata;
    },

    getDurationSelectiontabs: function(){
      var tabs = this.getTabConfiguration(), durationTabs = [];

      tabs.forEach(function(tabData){
        durationTabs.push(
          <div key={tabData.tabIndex} className={"duration-selection-tab " + (this.props.selectedTabIndex === tabData.tabIndex ? "active" : "")}
               onClick={this.props.onDurationTabSelection.bind(this , tabData)}>{tabData.tabName}</div>
        )
      },this);

      return durationTabs;
    },

    renderTimeControls: function() {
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
                initialValue={this.props.availableFrom}
                onDateChange={this.props.setAvailableFrom}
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
                initialValue={this.props.availableUntil}
                onDateChange={this.props.setAvailableUntil}
                disabled={this.disableTimeControls}
              />
            </div>
            <div className="filter-btn-container">
              <AppButton
                buttonLabel="Search"
                buttonCls="filter-btn app-button"
                buttonIconCls="icon-filter-search"
                clickHandler={this.props.onTimeSelection}
                disabled={this.disableTimeControls}
              />
            </div>
          </div>
        </div>
      );
    },

    render: function () {
        return (
            <div className={this.props.ctrCls}>
                <div className={"duration-selection-tabs-ctr vertically-centered-tabs " + ((this.props.selectedTabIndex === 6 || this.props.hideTimeSelector) ? "select-time" : "")}>
                  {this.getDurationSelectiontabs()}
                </div>
                <div className={"time-date-selector-ctr " + ((this.props.timeSelectionDropdownAlwaysOpen || (this.props.selectedTabIndex === 6 || this.props.hideTimeSelector)) ? "active" : "")}>{this.renderTimeControls()}</div>
            </div>
        );
    }
});
