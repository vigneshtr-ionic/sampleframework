Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");

SkilltronUI.view.admin.ReportPeriodSelector = React.createClass({
    propTypes: {
        onSearchClick: React.PropTypes.func
    },

    getInitialState: function () {
        return {
            availableUntil: moment().endOf('day'),
            availableFrom: moment().subtract(7, "d").startOf('day'),
            selectedTabIndex: 5
        };
    },

    render: function () {
        return <div className={"report-period-selector"}>
            <div className={"duration-selection-tabs-ctr expanded"}>
                {this.renderPeriodCategoryTabs()}
            </div>
            <div className={"time-date-selector-ctr active"}>
                {this.getSearchControls()}
            </div>
        </div>
    },

    renderPeriodCategoryTabs: function () {
        var durationTabItems = [
            {
                "tabIndex": 1,
                "tabName": S.getLocaleText("admin.reportPeriodSelectorView.customPeriodLabel"),
                "availableUntil": this.state.availableUntil,
                "availableFrom": this.state.availableFrom
            },
            {
                "tabIndex": 2,
                "tabName": S.getLocaleText("admin.reportPeriodSelectorView.lastQuarterLabel"),
                "availableUntil": moment().endOf('day'),
                "availableFrom": moment().subtract(90, 'days').startOf('day')
            }, // assuming the quarter has 120 days
            {
                "tabIndex": 3,
                "tabName": S.getLocaleText("admin.reportPeriodSelectorView.lastMonthLabel"),
                "availableUntil": moment().endOf('day'),
                "availableFrom": moment().subtract(30, 'days').startOf('day')
            }, // assuming the month has 30 days
            {
                "tabIndex": 4,
                "tabName": S.getLocaleText("admin.reportPeriodSelectorView.lastFortnightLabel"),
                "availableUntil": moment().endOf('day'),
                "availableFrom": moment().subtract(14, 'days').startOf('day')
            },
            {
                "tabIndex": 5,
                "tabName": S.getLocaleText("admin.reportPeriodSelectorView.lastWeekLabel"),
                "availableUntil": moment().endOf('day'),
                "availableFrom": moment().subtract(7, 'days').startOf('day')
            },
            {
                "tabIndex": 6,
                "tabName": S.getLocaleText("admin.reportPeriodSelectorView.last24HoursLabel"),
                "availableUntil": moment().endOf('day'),
                "availableFrom": moment().subtract(24, 'hours').startOf('day')
            }
        ];
        var durationTabs = [];
        durationTabItems.forEach(function (tabData) {
            durationTabs.push(
                <div key={tabData.tabIndex}
                     className={"duration-selection-tab " + (this.state.selectedTabIndex === tabData.tabIndex ? "active" : "")}
                     onClick={this.selectDurationTab.bind(this, tabData)}>{tabData.tabName}</div>
            )
        }, this);

        return durationTabs;
    },

    getSearchControls: function () {
        return (
            <div className="admin-feedback">
                <div className="admin-analytics">
                    <div className="input-item datepicker-flex datepicker-container">
                        <div className="input-label-item text-left datepicker-container">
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
                            autoClose={true}
                            includeTimeSelection={false}
                            initialValue={this.state.availableFrom}
                            onDateChange={this.onFromDateChange}
                            disabled={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                        />
                    </div>
                    <div className="input-item datepicker-flex datepicker-container">
                        <div className="input-label-item text-left datepicker-container">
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
                            autoClose={true}
                            includeTimeSelection={false}
                            initialValue={this.state.availableUntil}
                            onDateChange={this.onToDateChange}
                            disabled={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                        />
                    </div>
                    <div className="filter-btn-container">
                        <AppButton
                            buttonLabel={S.getLocaleText("common.search")}
                            buttonCls="filter-btn app-button"
                            buttonIconCls="icon-filter-search"
                            clickHandler={this.onSearchClick}
                            disabled={this.state.loadingState === SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING}
                        />
                    </div>
                </div>
            </div>
        );
    },

    onFromDateChange: function (value) {
        this.setState({
            selectedTabIndex: 1,
            availableFrom: moment(value)
        });
    },

    onToDateChange: function (value) {
        this.setState({
            selectedTabIndex: 1,
            availableUntil: moment(value)
        });
    },

    onSearchClick: function () {
        var selectedPeriod = {
            startTime: moment(this.state.availableFrom),
            endTime: moment(this.state.availableUntil).endOf('day')
        };
        this.props.onSearchClick(selectedPeriod);
    },

    selectDurationTab: function (tabIndex) {
        this.setState({
            availableFrom: tabIndex.availableFrom,
            availableUntil: tabIndex.availableUntil,
            selectedTabIndex: tabIndex.tabIndex
        });
    }
});