import { VersionFilterTypes } from "../../views/versioning/enum/VersionFilterTypes";
import DatePicker from "../disprz-components/DatePicker";
import InfoIconTooltip from "../InfoIconTooltip";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.UserSearchFilter = React.createClass({
    mixins: [SkilltronUI.mixin.RequestChangeMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        onSearch: React.PropTypes.func,
        user: React.PropTypes.object,
        additionalUserFilters: React.PropTypes.array,
        userFilteredValues: React.PropTypes.object,
        udfsToExclude: React.PropTypes.array,
        isSearchFilterAsButton: React.PropTypes.bool,
        searchFilterLabel: React.PropTypes.string,
        isFilterChanged: React.PropTypes.bool,
        isTimePeriodFilterAllowed: React.PropTypes.bool,
        datePeriodTypeOptions: React.PropTypes.array,
        toIncludeTimeSelection: React.PropTypes.bool,
        toIncludeUserStatusFilter: React.PropTypes.bool,
        timePeriodFilterLabels: React.PropTypes.object,
        toolTipText: React.PropTypes.object,
        onClearSearch: React.PropTypes.func,
        showSearchViaUpload: React.PropTypes.bool,
        onUploadedUsers: React.PropTypes.func,
        uploadedUsers: React.PropTypes.array,
        onClearSearchViaUpload: React.PropTypes.func,
        hideDefaultFilters: React.PropTypes.bool,
        hideSearchTextBox: React.PropTypes.bool,
        showClearFilterAlert: React.PropTypes.bool,
        isSearchFilterAsIcon: React.PropTypes.bool,
        toIncludeTeamFilter: React.PropTypes.bool,
        toIncludeVersionFilter: React.PropTypes.bool,
        isFilterBtnDisabled: React.PropTypes.bool,
        checkShowDownloadReportLabel: React.PropTypes.func,
        useV3dateTimeFilter: React.PropTypes.bool,
        onProgramSelected: React.PropTypes.func,
        moduleStatusOptions: React.PropTypes.array,
        showModuleStatusFilter: React.PropTypes.bool,
        toIncludeFYFilter: React.PropTypes.bool,
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            additionalUserFilters: [],
            userFilteredValues: {},
            udfsToExclude: [],
            searchFilterLabel: "",
            isSearchFilterAsButton: false,
            isFilterChanged: false,
            isTimePeriodFilterAllowed: false,
            toIncludeTimeSelection: true,
            timePeriodFilterLabels: {},
            toolTipText: {},
            onClearSearch: Utils.emptyFn,
            localFileSelector: null,
            showSearchViaUpload: false,
            onUploadedUsers: Utils.emptyFn,
            uploadedUsers: [],
            onClearSearchViaUpload: Utils.emptyFn,
            hideDefaultFilters: false,
            showClearFilterAlert: true,
            isSearchFilterAsIcon: false,
            hideSearchTextBox: false,
            toIncludeTeamFilter: false,
            toIncludeUserStatusFilter: false,
            toIncludeVersionFilter: false,
            isFilterBtnDisabled: false,
            moduleTypeOptions: [],
            downloadButtonOptions: [],
            showExportOptions: false,
            checkShowDownloadReportLabel: () => false,
            useV3dateTimeFilter:false,
            isTimePeriodFilterMandatory: false,
            moduleStatusOptions: [],
            toIncludeFYFilter: false,
            toIncludeProgramFilter: false,
            onProgramSelected: Utils.emptyFn
        };
    },

    getInitialState: function () {
        var fromTimePeriod = null, toTimePeriod = null, datePeriodType = 0, 
        fyPeriodType = this.prop?.toIncludeFYFilter === true? 0 : null, 
        moduleTypeValue = 0,additionalFilters={};
        if (this.props.userFilteredValues.timePeriodValues) {
            fromTimePeriod = this.props.userFilteredValues.timePeriodValues.fromTimePeriod ? this.props.userFilteredValues.timePeriodValues.fromTimePeriod : null;
            toTimePeriod = this.props.userFilteredValues.timePeriodValues.toTimePeriod ? this.props.userFilteredValues.timePeriodValues.toTimePeriod : null;
        }
        if(this.props.userFilteredValues.fyPeriodType) {
            fyPeriodType = this.props.userFilteredValues.fyPeriodType;
        }
        if(this.props.userFilteredValues.datePeriodType) {
            datePeriodType = this.props.userFilteredValues.datePeriodType;
        }

        if(this.props.userFilteredValues.moduleTypeValue) {
            moduleTypeValue = this.props.userFilteredValues.moduleTypeValue;
        }
        
        if(this.props.userFilteredValues.teamFilters){
            additionalFilters["teamFilters"] = this.props.userFilteredValues.teamFilters;
        }
        if(this.props.userFilteredValues.userStatus){
            additionalFilters["userStatus"] = this.props.userFilteredValues.userStatus; 
        }

        let filterKeysToDisable = [];
        this.props.additionalUserFilters?.forEach(filter => {
            filterKeysToDisable.push(...this.getFilterKeysToDisable(filter?.key, filter?.value))
        })

        return {
            showAdvancedSearch: false,
            isSearchInProgress: false,
            firstNameSearchText: "",
            lastNameSearchText: "",
            emailSearchText: "",
            userIdSearchText: "",
            udfSummaryGetInProgress: !this.props.hideDefaultFilters,
            searchText: "",
            udfSelectedValues: this.props.userFilteredValues.udfSelectedValues || [],
            userDefinedFields: [],
            additionalFilters: additionalFilters,
            userSelectedValuesCount: 0,
            fromTimePeriod: fromTimePeriod,
            toTimePeriod: toTimePeriod,
            datePeriodType: datePeriodType,
            fyPeriodType: fyPeriodType,
            moduleTypeValue: moduleTypeValue,
            updateKey: new Date().valueOf(),
            teamsList: [],
            isTeamFilterMapped: false,
            filterKeysToDisable,
            showSearchExportOptions: false,
            exportType: 0,
            programList: [],
            selectedProgramId: this.props.selectedProgramId
        };
    },

    componentWillReceiveProps: function (nextProps) {
        var isNotEqualProps = !(Skilltron.app.AppHelper.areObjectsEqual(nextProps.udfsToExclude, this.props.udfsToExclude));
        if (isNotEqualProps) {
            var isAlreadyExcluded = this.props.udfsToExclude.filter(function (fieldId) {
                return nextProps.udfsToExclude.includes(fieldId)
            }, this);
            if (isAlreadyExcluded.length === 0) {
                this.getUDFFieldsSummary();
            }
        }
        if (nextProps.isFilterChanged === true) {
            var fromTimePeriod = null, toTimePeriod = null, datePeriodType = 0, fyPeriodType = 0, moduleTypeValue = 0;
            if (this.props.userFilteredValues.timePeriodValues) {
                fromTimePeriod = this.props.userFilteredValues.timePeriodValues.fromTimePeriod ? this.props.userFilteredValues.timePeriodValues.fromTimePeriod : null;
                toTimePeriod = this.props.userFilteredValues.timePeriodValues.toTimePeriod ? this.props.userFilteredValues.timePeriodValues.toTimePeriod : null;
            }
            if(this.props.userFilteredValues.fyPeriodType) {
                fyPeriodType = this.props.userFilteredValues.fyPeriodType;
            }
            if(this.props.userFilteredValues.datePeriodType) {
                datePeriodType = this.props.userFilteredValues.datePeriodType;
            }
            if(this.props.userFilteredValues.moduleTypeValue) {
                moduleTypeValue = this.props.userFilteredValues.moduleTypeValue;
            }
            this.setState({
                fromTimePeriod: fromTimePeriod,
                toTimePeriod: toTimePeriod,
                datePeriodType: datePeriodType,
                moduleTypeValue: moduleTypeValue,
                fyPeriodType: fyPeriodType,
            })
        }
    },

    componentDidMount: function () {
        this.populateFilterValues();
        if(!this.props.hideDefaultFilters)
        {            
            this.getUDFFieldsSummary();
        }
        this.getContentAssignmentTeams();
    },

    componentDidUpdate: function () {
        const isTimeRangeExceeded = this.isDateDiffWithInRange(this.state.fromTimePeriod, this.state.toTimePeriod);
        if(this.props.toIncludeProgramFilter && !isTimeRangeExceeded && this.state.programList.length === 0) {
            this.getAllPrograms();
        }
    },

    getAllPrograms: function () {
        var me = this;
        Skilltron.app.StaticDataHelper.getAllPrograms().then(function (programs) {
            me.setState({
                programList: programs
            })
        })
    },

    getUDFFieldsSummary: function () {
        var me = this;
        if (this.state.showAdvancedSearch) {
            Skilltron.app.StaticDataHelper.getUDFFieldsMetaData().then(function (udfFieldsSummary) {
                var userDefinedFields = udfFieldsSummary.map(function (userDefinedField) {
                    return new Skilltron.model.UserDefinedField(userDefinedField);
                });

                if (me.props.user.dbPointer.toLowerCase() === "mnm" || me.props.user.dbPointer.toLowerCase() === "mnmqa") {
                    userDefinedFields = me.reOrderUdfFields(userDefinedFields);
                }

                if (me.props.udfsToExclude.length > 0) {
                    userDefinedFields = userDefinedFields.filter(function (field) {
                        return !me.props.udfsToExclude.includes(field.fieldId)
                    });
                }

                me.setState({
                    userDefinedFields: userDefinedFields,
                    udfSummaryGetInProgress: false
                });
            })
        }
    },

    getContentAssignmentTeams: function() {
        var me = this;
        const {user,toIncludeTeamFilter} = this.props;
        const {showAdvancedSearch} = this.state;
        if (showAdvancedSearch && user.isLearningTeamsEnabled() && toIncludeTeamFilter) {
            Skilltron.app.StaticDataHelper.getContentAssignmentTeams().then(function (teams) {
                me.setState({
                    teamsList: teams
                },() =>{
                    me.mapTeamFilter()
                })
            })
        }
    },

    mapTeamFilter: function(){
        if(this.props.userFilteredValues.teamFilters && !this.state.isTeamFilterMapped){
            var additionalFilters = this.state.additionalFilters;
            additionalFilters["teamFilters"] = this.props.userFilteredValues.teamFilters.map(function(teamId){
                return {
                    label: this.state.teamsList.find(team => team.teamId == teamId)?.teamName,
                    value: teamId 
                }
            },this);
            this.setState({
                isTeamFilterMapped: true,
                additionalFilters: additionalFilters
            })
        }
    },

    reOrderUdfFields: function (udfList) {
        var orderedUdfList = [];
        var mnmOrder = [7, 10, 9, 12, 2, 6, 3];
        mnmOrder.forEach(function (orderId) {
            udfList.forEach(function (udf) {
                if (udf.fieldId === orderId) {
                    orderedUdfList.push(udf);
                }
            });
        });
        return orderedUdfList;
    },

    isDateDiffWithInRange: function(fromTimePeriod, toTimePeriod) {
        const fromDate = moment(fromTimePeriod || moment("1990-01-01")).startOf("day");
        const toDate = moment(toTimePeriod || moment.now()).startOf("day");
        return toDate.diff(fromDate, "days") <= 90;
    },

    onFromTimePeriodChange: function (value) {
        let moduleTypeValue = this.state.moduleTypeValue;
        if(this.state.moduleTypeValue !== 0 && this.isDateDiffWithInRange(value, this.state.toTimePeriod)){
            moduleTypeValue = 0;
        }
        this.setState({
            fromTimePeriod: moment(value),
            moduleTypeValue: moduleTypeValue
        })
    },

    onToTimePeriodChange: function (value) {
        let moduleTypeValue = this.state.moduleTypeValue;
        if(this.state.moduleTypeValue !== 0 && this.isDateDiffWithInRange(this.state.fromTimePeriod, value)){
            moduleTypeValue = 0;
        }
        this.setState({
            toTimePeriod: this.props.toIncludeTimeSelection ? moment(value) : moment(value).endOf('day'),
            moduleTypeValue: moduleTypeValue
        })
    },

    onTimePeriodRangeChange: function (value) {
        this.setState({
            fromTimePeriod: value[0],
            toTimePeriod:  value[1]
        })
    },
    onDatePeriodTypeChange: function ({value}) {
        this.setState({
            datePeriodType: value
        })
    },

    onFYPeriodTypeChange: function ({value, fromDate, toDate}) {
        this.setState({
            fyPeriodType: value,
            fromTimePeriod: fromDate,
            toTimePeriod: toDate,
        });
    },

    onModuleTypeChange: function ({value}) {
        this.setState({
            moduleTypeValue: value
        })
    },

    getDefaultFilters: function () {
        var firstName = this.state.firstName,
            lastName = this.state.lastName,
            userId = this.state.userId,
            email = this.state.email;
        if (this.props.isFilterChanged) {
            firstName = this.state.firstName !== "" ? this.state.firstName : "";
            lastName = this.state.lastName !== "" ? this.state.lastName : "";
            userId = this.state.userId !== "" ? this.state.userId : "";
            email = this.state.email !== "" ? this.state.email : "";
        }
        var defaultFilters =[];
        if(!this.props.user.isPIIDataEncrypted()){
            defaultFilters = [...defaultFilters, {
                key: "firstName",
                label: S.getLocaleText("admin.userAdministration.userManipulationScreen.firstNameLabel"),
                placeHolder: S.getLocaleText("admin.userAdministration.userManipulationScreen.firstNamePlaceholder"),
                type: "text",
                value: firstName
            },
            {
                key: "lastName",
                label: S.getLocaleText("admin.userAdministration.userManipulationScreen.lastNameLabel"),
                placeHolder: S.getLocaleText("admin.userAdministration.userManipulationScreen.lastNamePlaceholder"),
                type: "text",
                value: lastName
            }];
        }
        defaultFilters = [...defaultFilters, {
            key: "userId",
            label: S.getLocaleText("admin.userAdministration.userManipulationScreen.userNameLabel"),
            placeHolder: S.getLocaleText("admin.userAdministration.userManipulationScreen.userNamePlaceholder"),
            type: "text",
            value: userId
        },
        {
            key: "email",
            label: S.getLocaleText("admin.userAdministration.userManipulationScreen.emailLabel"),
            placeHolder: S.getLocaleText("admin.userAdministration.userManipulationScreen.emailPlaceholder"),
            type: "email",
            value: email
        }];

        return defaultFilters.map(function (defaultFilterCfg) {
            var inputControl = (<input type={defaultFilterCfg.type} value={defaultFilterCfg.value}
                                       onChange={this.requestChange("{0}".format(defaultFilterCfg.key))}
                                       placeholder={defaultFilterCfg.placeHolder}/>);
            return (<div className={"col-xs-3 noleft-padding udf-option default-filters"} key={defaultFilterCfg.key}>
                <div className="input-label-item">
                    {defaultFilterCfg.label}
                </div>
                <div className={"input-label-item"}>
                    {inputControl}
                </div>
            </div>)
        }, this);
    },

    getTimeFilter: function () {
        if(this.props.useV3dateTimeFilter){
            return this.getV3DateTimeFilter();
        }
        var fromTimePeriod = this.state.fromTimePeriod,
            toTimePeriod = this.state.toTimePeriod,
            fromTimePeriodLabel = S.getLocaleText("widgets.userSelectionWidget.fromTimePeriod"),
            toTimePeriodLabel = S.getLocaleText("widgets.userSelectionWidget.toTimePeriod"),
            timePeriodFilterLabels = this.props.timePeriodFilterLabels;
        if (this.props.isFilterChanged) {
            fromTimePeriod = this.state.fromTimePeriod ? this.state.fromTimePeriod : null;
            toTimePeriod = this.state.toTimePeriod ? this.state.toTimePeriod : null;
        }
        if (Object.keys(timePeriodFilterLabels).length > 0) {
            fromTimePeriodLabel = timePeriodFilterLabels.fromPeriodLabel;
            toTimePeriodLabel = timePeriodFilterLabels.toPeriodLabel
        }

        var timeFilters = [{
            key: "timePeriodFrom",
            label: fromTimePeriodLabel,
            onDateChange: this.onFromTimePeriodChange,
            initialValue: fromTimePeriod
        }, {
            key: "timePeriodTo",
            label: toTimePeriodLabel,
            onDateChange: this.onToTimePeriodChange,
            initialValue: toTimePeriod
        }];

        return timeFilters.map(function (timeFilterCfg) {
            return (<div className={"col-xs-3 noleft-padding udf-option default-filters completion-time-period"}
                         key={timeFilterCfg.key}>
                <div className="input-label-item">
                    {timeFilterCfg.label}
                </div>
                <div className={"input-label-item"}>
                    <SkilltronUI.util.DateTimePicker
                        ctrCls="datepicker available-from feedback-widget"
                        placeholder={timeFilterCfg.label}
                        autoClose={false}
                        includeTimeSelection={this.props.toIncludeTimeSelection}
                        initialValue={timeFilterCfg.initialValue}
                        onDateChange={timeFilterCfg.onDateChange}
                        disabled={this.state.fyPeriodType}
                        maxDateValue={moment()}
                    />
                </div>
            </div>);
        }, this);
    },

    getV3DateTimeFilter: function () {
        var fromTimePeriod = this.state.fromTimePeriod,
            toTimePeriod = this.state.toTimePeriod,
            timePeriodLabel = S.getLocaleText("widgets.userSelectionWidget.timePeriodLbl");
        if (this.props.isFilterChanged) {
            fromTimePeriod = this.state.fromTimePeriod ? this.state.fromTimePeriod : null;
            toTimePeriod = this.state.toTimePeriod ? this.state.toTimePeriod : null;
        }
        const now = new Date();
        const endOfDay = new Date(now.setHours(23, 59, 59, 999));
        var timeFilterCfg = {
            key: "timePeriodRange",
            label: timePeriodLabel,
            onDateChange: this.onTimePeriodRangeChange,
            initialValue: [fromTimePeriod && new Date(fromTimePeriod), toTimePeriod && new Date(toTimePeriod)],
            maxDate: endOfDay,
        }

        return (<div className={"col-xs-3 noleft-padding udf-option default-filters completion-time-period"}
            key={timeFilterCfg.key}>
            <div className="input-label-item">
                {timeFilterCfg.label}
                {this.props.isTimePeriodFilterMandatory
                            ? <span className="required-icon"> *</span> 
                            : ""}
            </div>
            <div className={"input-label-item"}>
                {this.renderDateTimePicker(timeFilterCfg, timeFilterCfg.onDateChange)}
            </div>
        </div>);

    },

    handleQuickAction: function (defaultActions) {
        defaultActions.splice(0, defaultActions.length)
        const {THIS_MONTH,LAST_MONTH,THIS_QUARTER,LAST_QUARTER,QUARTER_TILLDATE} = Skilltron.app.AppHelper.DatepickerQuickActions
        defaultActions.push( ...Skilltron.app.AppHelper.getDatePickerQuickActions([THIS_MONTH,LAST_MONTH,THIS_QUARTER,LAST_QUARTER,QUARTER_TILLDATE]))
    },

    renderDateTimePicker : function (timeFilterCfg,onDateChange) {
        return (
            <DatePicker
                key={`${timeFilterCfg.key}_${this.state.updateKey}`}
                ctrCls={`border-none`}
                canShowTimeInput={false}
                onChange={(dates) => onDateChange(dates)}
                onQuickActions={this.handleQuickAction}
                isDisabled={false}
                maxDate={timeFilterCfg.maxDate}
                type={"range"}
                uniqueId={1737628526343}
                defaultDates={timeFilterCfg?.initialValue || []}
            />
        )
    },

    getDatePeriodType: function () {
        const isDisabled = !(!!this.state.fromTimePeriod || !!this.state.toTimePeriod)
        return (
            <div className={"col-xs-3 noleft-padding udf-option default-filters completion-time-period"}
                     key={"udf{0}".format('datePeriodType')}>
                <div className="input-label-item">
                        {S.getLocaleText("analyticsView.completionRatioAnalytics.userAction")}
                        <InfoIconTooltip
                        tooltipCls={"completion-ratio-tooltip"}
                        tooltipMessage={S.getLocaleText("analyticsView.completionRatioAnalytics.userActionTooltipMsg")}
                    />
                </div>
                <div className={"input-label-item"}>
                    <SkilltronUI.util.VirtualizedDropdown
                        key={"{0}_{1}".format('datePeriodType', new Date().valueOf())}
                        className={"date-type-selector"}
                        clearable={true}
                        searchable={false}
                        value={this.state.datePeriodType}
                        disabled={isDisabled}
                        multi={false}
                        closeMenuOnSelect={true}
                        backspaceToRemoveMessage={""}
                        placeholder={S.getLocaleText("common.selectLabel")}
                        onChange={this.onDatePeriodTypeChange}
                        options={this.props.datePeriodTypeOptions}
                    />
                </div>
            </div>
        )
    },

    getFYPeriodType: function () {
        const now = moment();
        const yesterdayEnd = now.clone().subtract(1, 'day').endOf('day');
        
        const last7DaysStart = now.clone().subtract(7, 'days').startOf('day');
        const last14DaysStart = now.clone().subtract(14, 'days').startOf('day');
        const last30DaysStart = now.clone().subtract(30, 'days').startOf('day');
        
        const currentMonthStart = now.clone().startOf('month');
        const previousMonthStart = now.clone().subtract(1, 'month').startOf('month');
        const previousMonthEnd = now.clone().subtract(1, 'month').endOf('month');
        
        const currentQuarterStart = now.clone().startOf('quarter');
        const previousQuarterStart = now.clone().subtract(1, 'quarter').startOf('quarter');
        const previousQuarterEnd = now.clone().subtract(1, 'quarter').endOf('quarter');
        
        const currentYearStart = now.clone().startOf('year');
        const previousYearStart = now.clone().subtract(1, 'year').startOf('year');
        const previousYearEnd = now.clone().subtract(1, 'year').endOf('year');
        
        // Financial year logic
        const isAfterApril = now.month() >= 3;
        const currentFYStart = isAfterApril 
            ? now.clone().month(3).startOf('month')
            : now.clone().subtract(1, 'year').month(3).startOf('month');
        const previousFYStart = isAfterApril 
            ? now.clone().subtract(1, 'year').month(3).startOf('month')
            : now.clone().subtract(2, 'year').month(3).startOf('month');
        const previousFYEnd = isAfterApril 
            ? now.clone().month(2).endOf('month')
            : now.clone().subtract(1, 'year').month(2).endOf('month');

        const options = [{
            value: 1,
            label: `${S.getLocaleText("common.last24Hours")}`,
            fromDate: now.clone().subtract(24, 'hours').toISOString(),
            toDate: now.clone().toISOString()
        }, {
            value: 2,
            label: `${S.getLocaleText("common.last7Days")} (${last7DaysStart.format('DD MMM YYYY')} – ${yesterdayEnd.format('DD MMM YYYY')})`,
            fromDate: last7DaysStart.toISOString(),
            toDate: yesterdayEnd.clone().toISOString()
        }, {
            value: 3,
            label: `${S.getLocaleText("common.last14Days")} (${last14DaysStart.format('DD MMM YYYY')} – ${yesterdayEnd.format('DD MMM YYYY')})`,
            fromDate: last14DaysStart.toISOString(),
            toDate: yesterdayEnd.clone().toISOString()
        }, {
            value: 4,
            label: `${S.getLocaleText("common.last30Days")} (${last30DaysStart.format('DD MMM YYYY')} – ${yesterdayEnd.format('DD MMM YYYY')})`,
            fromDate: last30DaysStart.toISOString(),
            toDate: yesterdayEnd.clone().toISOString()
        }, {
            value: 5,
            label: `${S.getLocaleText("common.currentMonth")} (${currentMonthStart.format('DD MMM YYYY')} – ${yesterdayEnd.format('DD MMM YYYY')})`,
            fromDate: currentMonthStart.toISOString(),
            toDate: yesterdayEnd.clone().toISOString()
        }, {
            value: 6,
            label: `${S.getLocaleText("common.previousMonth")} (${previousMonthStart.format('DD MMM YYYY')} – ${previousMonthEnd.format('DD MMM YYYY')})`,
            fromDate: previousMonthStart.toISOString(),
            toDate: previousMonthEnd.toISOString()
        }, {
            value: 7,
            label: `${S.getLocaleText("common.currentQuarter")} (${currentQuarterStart.format('DD MMM YYYY')} – ${yesterdayEnd.format('DD MMM YYYY')})`,
            fromDate: currentQuarterStart.toISOString(),
            toDate: yesterdayEnd.clone().toISOString()
        }, {
            value: 8,
            label: `${S.getLocaleText("common.previousQuarter")} (${previousQuarterStart.format('DD MMM YYYY')} – ${previousQuarterEnd.format('DD MMM YYYY')})`,
            fromDate: previousQuarterStart.toISOString(),
            toDate: previousQuarterEnd.toISOString()
        }, {
            value: 9,
            label: `${S.getLocaleText("common.currentCalendarYear")} (${currentYearStart.format('DD MMM YYYY')} – ${yesterdayEnd.format('DD MMM YYYY')})`,
            fromDate: currentYearStart.toISOString(),
            toDate: yesterdayEnd.clone().toISOString()
        }, {
            value: 10,
            label: `${S.getLocaleText("common.previousCalendarYear")} (${previousYearStart.format('DD MMM YYYY')} – ${previousYearEnd.format('DD MMM YYYY')})`,
            fromDate: previousYearStart.toISOString(),
            toDate: previousYearEnd.toISOString()
        }, {
            value: 11,
            label: `${S.getLocaleText("common.currentFinancialYear")} (${currentFYStart.format('DD MMM YYYY')} – ${yesterdayEnd.format('DD MMM YYYY')})`,
            fromDate: currentFYStart.toISOString(),
            toDate: yesterdayEnd.clone().toISOString()
        }, {
            value: 12,
            label: `${S.getLocaleText("common.previousFinancialYear")} (${previousFYStart.format('DD MMM YYYY')} – ${previousFYEnd.format('DD MMM YYYY')})`,
            fromDate: previousFYStart.toISOString(),
            toDate: previousFYEnd.toISOString()
        }, {
            value: 0,
            label: S.getLocaleText("common.customRange"),
            fromDate: null,
            toDate: null
        }];

        return (
            <div className={"col-xs-3 noleft-padding udf-option default-filters completion-time-period"}
                     key={"udf{0}".format('fyPeriodType')}>
                <div className="input-label-item">
                        {S.getLocaleText("widgets.userSelectionWidget.durationLabel")}
                </div>
                <div className={"input-label-item"}>
                    <SkilltronUI.util.VirtualizedDropdown
                        key={"{0}_{1}".format('fyPeriodType', new Date().valueOf())}
                        className={"date-type-selector"}
                        clearable={true}
                        searchable={false}
                        value={this.state.fyPeriodType}
                        disabled={false}
                        multi={false}
                        closeMenuOnSelect={true}
                        backspaceToRemoveMessage={""}
                        placeholder={S.getLocaleText("common.selectLabel")}
                        onChange={this.onFYPeriodTypeChange}
                        options={options}
                    />
                </div>
            </div>
        )
    },

    getModuleTypeFilter: function () {
        const isDisabled = this.isDateDiffWithInRange(this.state.fromTimePeriod, this.state.toTimePeriod);
        return (
            <div className={"col-xs-3 noleft-padding udf-option default-filters completion-time-period"}
                     key={"udf{0}".format('moduleType')}>
                <div className="input-label-item">
                        {S.getLocaleText("analyticsView.completionRatioAnalytics.moduleTypeLabel")}
                        <InfoIconTooltip
                        tooltipCls={"completion-ratio-tooltip"}
                        tooltipMessage={S.getLocaleText("analyticsView.completionRatioAnalytics.moduleTypeTooltipMsg")}
                    />
                </div>
                <div className={"input-label-item"}>
                    <SkilltronUI.util.VirtualizedDropdown
                        key={"{0}_{1}".format('moduleType', new Date().valueOf())}
                        className={"date-type-selector"}
                        clearable={true}
                        searchable={false}
                        value={this.state.moduleTypeValue}
                        disabled={isDisabled}
                        multi={false}
                        closeMenuOnSelect={true}
                        backspaceToRemoveMessage={""}
                        placeholder={S.getLocaleText("common.selectLabel")}
                        onChange={this.onModuleTypeChange}
                        options={this.props.moduleTypeOptions}
                    />
                </div>
            </div>
        )
    },

    getAdditionalFilters: function (filter = null, toDisplayHiddenFilter = false) {
        filter = filter || this.props.additionalUserFilters;
        return filter?.map(function (filterCfg) {
            var ctrCls = toDisplayHiddenFilter ? "show-hidden-filter":" "
            var inputControl = (null);
            const isDisabled = this.state.filterKeysToDisable?.includes(filterCfg.key);
            let isProgramFilter = filterCfg.key === "programFilters" ? true : false;
            switch (filterCfg.type) {
                case 'list':
                    const isClearable = filterCfg?.hasOwnProperty("clearable") ? filterCfg["clearable"] : true;
                    inputControl = (<SelectControl key={"{0}_{1}".format(filterCfg.key, new Date().valueOf())}
                                                   className={"type-selector"}
                                                   clearable={isClearable}
                                                   searchable={isProgramFilter ? filterCfg.canSearch : filterCfg.multiSelect}
                                                   value={this.state.additionalFilters[filterCfg.key]}
                                                   disabled={false}
                                                   multi={filterCfg.multiSelect}
                                                   closeMenuOnSelect={!filterCfg.multiSelect}
                                                   backspaceToRemoveMessage={""}
                                                   onChange={this.additionalFilterListChange(filterCfg.key, filterCfg.multiSelect)}
                                                   options={filterCfg.options}/>);
                    break;
                case 'numeric':
                    inputControl = (<SkilltronUI.util.NumericFilter
                        key={"{0}_{1}".format(filterCfg.key, filterCfg.type)}
                        ctrCls={"numeric-filter"}
                        value={(this.state.additionalFilters[filterCfg.key] || {}).value}
                        conditionalOperator={(this.state.additionalFilters[filterCfg.key] || {}).conditionalOperator}
                        onChange={this.additionalNumericFilterChange(filterCfg.key)}
                    />);
                    break;
                case 'datetime':
                    inputControl = (
                    <SkilltronUI.util.DateTimePicker
                        key={"{0}_{1}".format(filterCfg.key, filterCfg.type)}
                        ctrCls="datepicker available-from feedback-widget"
                        placeholder={filterCfg.label}
                        autoClose={false}
                        includeTimeSelection={true}
                        initialValue={(this.state.additionalFilters[filterCfg.key])}
                        onDateChange={this.additionalFilterDateChange(filterCfg.key)}
                        disabled={isDisabled}
                        maxDateValue={filterCfg?.maxDateValue}
                    />)
                    //For internal inputControl:
                    // inputControl =  this.renderDateTimePicker({...filterCfg,isDisabled},this.additionalFilterDateChange(filterCfg.key));
                    break;
                default:
                    inputControl = (<input type={filterCfg.type} value={this.state.additionalFilters[filterCfg.key]}
                                           key={"{0}_{1}".format(filterCfg.key, this.state.updateKey)}
                                           onChange={this.additionalFilterValueChange(filterCfg.key)}
                                           placeholder={filterCfg.placeholder || filterCfg.label}/>);
                    break;
            }
            ;
            return (
                <div className={"col-xs-3 noleft-padding udf-option default-filters {0}".format(ctrCls)}
                     key={"udf{0}".format(filterCfg.key)}>
                    <div className="input-label-item">
                        {filterCfg.label}
                        {(filterCfg?.isRequired && !isDisabled)
                            ? <span className="required-icon"> *</span> 
                            : ""}
                        {filterCfg?.canShowToolTip && 
                            <InfoIconTooltip
                            tooltipCls={"completion-ratio-tooltip"}
                            tooltipMessage={filterCfg?.toolTipMsg}/>
                        }
                    </div>
                    <div className={"input-label-item"}>
                        {inputControl}
                    </div>
                </div>
            )
        }, this)
    },

    getTeamsFilter: function () {
        if(this.props.user.isLearningTeamsEnabled() && this.props.toIncludeTeamFilter) {
            var teamFilterOption = this.state.teamsList.map(function (team) {
                return {
                    label: team?.teamName,
                    value: team?.teamId
                }
            })
            var teamFilter = [{
                type: "list",
                multiSelect: true,
                key: "teamFilters",
                label: S.getLocaleText("widgets.userSelectionWidget.userTeams"),
                options: teamFilterOption
            }]
            return this.getAdditionalFilters(teamFilter,true); 
        }
        return [];
    },

    getVersionFilter () {
        if(this.props.toIncludeVersionFilter){

            const versionFilterOptions = [
                {
                    label: S.getLocaleText("versioning.common.latestVersionLabel"),
                    value: VersionFilterTypes.LATEST_VERSIONS
                },
                ...Array.from({ length: this.props.user.getPlatformModuleConfiguration().getAllowedVersionCount() }, (_, version) => ({
                    label: `${S.getLocaleText("versioning.common.versionLabel")} ${version + 1}.0`,
                    value: version + 1
                }))
            ];

            let versionFilters = [
                {
                    type: "list",
                    multiSelect: true,
                    key: "versionFilterNumbers",
                    label: S.getLocaleText("versioning.common.versionLabel"),
                    options: versionFilterOptions
                }
            ]

            return this.getAdditionalFilters(versionFilters, true);
        }
        return [];
    },

    getUserSatusFilter: function() {
        if(this.props.toIncludeUserStatusFilter)
        {
            var userStatusFilter=[{
                type: "list",
                key: "userStatus",
                label: S.getLocaleText("common.userStatus"),
                multiSelect: false,
                options: Skilltron.model.User.getUserStatusOptions()
            }]
            return this.getAdditionalFilters(userStatusFilter,true)
        }
        return [];
    },

    getProgramFilter: function () {
        if(this.props.toIncludeProgramFilter) {
            let programFilterOption = this.state.programList.map(function (prog) {
                return {
                    label: prog?.name,
                    value: prog?.programId
                }
            })
            let programFilter = [{
                type: "list",
                multiSelect: false,
                canSearch: true,
                key: "programFilters",
                label: S.getLocaleText("common.clone.selectProgram"),
                options: programFilterOption,
                canShowToolTip: true,
                toolTipMsg: S.getLocaleText("analyticsView.completionRatioAnalytics.programFilterToolTipMsg")
            }]
            return this.getAdditionalFilters(programFilter, true); 
        }
    },

    render: function () {
        var loadingUDFState = "", defaultFilters = this.props.hideDefaultFilters ? [] : this.getDefaultFilters();
       
        var searchBtn = !this.state.isSearchInProgress ?
            <AppButton buttonCls="search-button" buttonIconCls="icon-search" clickHandler={this.triggerSearch}
                       buttonLabel={""}/> :
            <div className={"spinner-container"}>
                <div className="loading-spinner enabled-status"/>
            </div>;
        if (this.state.udfSummaryGetInProgress) {
            loadingUDFState = (<div className="full-height full-width text-center">
                <div className="animated-spinner-2"/>
                <div>{S.getLocaleText("widgets.userSelectionWidget.fetchingSearchList")}</div>
            </div>);
        }

        if (this.props.additionalUserFilters.length > 0) {
            defaultFilters = defaultFilters.concat(this.getAdditionalFilters());
        }

        if (this.props.isTimePeriodFilterAllowed) {
            if(this.props.toIncludeFYFilter) {
                defaultFilters = defaultFilters.concat(this.getFYPeriodType());
            }
            var timeFilter = this.getTimeFilter();
            if(this.props.toolTipText.header || this.props.toolTipText.msgText){
                var toolTipHeader = this.props.toolTipText.header;
                var toolTipMsg = this.props.toolTipText.msgText;
                var timeFilterInfo = (<div className="tooltip-ctr">
                    <AppIcon iconCls="icon-info"/>
                    <div className="tooltip-text">
                        <strong>{toolTipHeader}</strong>
                        {toolTipMsg}
                    </div>
                </div>);
                timeFilter.push(timeFilterInfo);
            }
            defaultFilters = defaultFilters.concat(timeFilter);
            if(this.props.datePeriodTypeOptions && this.props.datePeriodTypeOptions.length > 0){
                var datePeriodType = this.getDatePeriodType();
                defaultFilters = defaultFilters.concat(datePeriodType);
            }
        }
        if(this.props.moduleTypeOptions && this.props.moduleTypeOptions.length > 0) {
            defaultFilters = defaultFilters.concat(this.getModuleTypeFilter());
        }
        if(!this.props.hideDefaultFilters) {
            defaultFilters.push(this.getTeamsFilter());
            defaultFilters.push(this.getUserSatusFilter());
            defaultFilters.push(this.getVersionFilter());
        }
        if(this.props.toIncludeProgramFilter && this.state.programList.length > 0) {
            defaultFilters.push(this.getProgramFilter());
        }

        var udfFilterCtr = (
            <div className="udf-scroll-container">
                <SkilltronUI.util.CascadingUserDefinedFieldsSelector allFieldsVisible={true}
                                                                     userDefinedFields={this.state.userDefinedFields}
                                                                     allowValuesMultiSelect={true}
                                                                     selectedFieldsAndValues={this.state.udfSelectedValues}
                                                                     user={this.props.user}
                                                                     ctrCls={"col-xs-3 noleft-padding"}
                                                                     fieldCls={"col-xs-12 no-padding"}
                                                                     udfFieldCls={"col-xs-12 noleft-padding"}
                                                                     containerCls={"user-search-udf-filter"}
                                                                     onChange={this.updateSelectedUdfValues}
                                                                     isUsingNewApi={true}
                                                                     />
            </div>
        );

        var searchFilerLabel = this.props.searchFilterLabel !== "" ? this.props.searchFilterLabel : S.getLocaleText("widgets.userSelectionWidget.advancedSearchLabel");
        var searchFilterTrigger = (<a className={"advance-search-link"} onClick={this.toggleAdvancedSearch}>
            {this.state.showAdvancedSearch ? "Hide {0}".format(searchFilerLabel) : searchFilerLabel}
        </a>);
        if (this.props.isSearchFilterAsButton) {
            var userSelectedValuesCount = this.getUserSelectedValuesCount() > 0 ? (<span key={new Date().valueOf()}
                                                                                         className={"filter-count"}>{this.getUserSelectedValuesCount()}</span>) : null;
            searchFilterTrigger = (
                <AppButton buttonLabel={searchFilerLabel}
                           disabled={this.props.isFilterBtnDisabled}
                           clickHandler={this.onClickFilter}>
                    {userSelectedValuesCount}
                </AppButton>
            );
        } else if (this.props.isSearchFilterAsIcon) {
            var userSelectedValuesCount = this.getUserSelectedValuesCount() > 0 ? (<span key={new Date().valueOf()}
                                                                                         className={"filter-count"}>{this.getUserSelectedValuesCount()}</span>) : null;
            searchFilterTrigger = (
                <span className="user-search-icon-btn" onClick={this.onClickFilter}>
                    <AppIcon iconCls="icon-filter-thick" isNewIcon={true}/>
                    {userSelectedValuesCount}
                </span>
            );
        }
        return (<div className={"user-search-control col-lg-12 col-xs-12"}>
            <div className={"form-container"}>
                <div className="search-form" onSubmit={this.triggerSearch}>
                    <div className="search-link-wrapper">
                        {(!this.props.hideDefaultFilters && !this.props.hideSearchTextBox) && <div className={"search-form-wrapper"}>
                            <form className="search-container" onSubmit={this.triggerSearch}>
                                <input type="text"
                                       placeholder={S.getLocaleText("widgets.userSelectionWidget.searchUserLabel")}
                                       className="search-input"
                                       onChange={this.setSearchText}
                                       value={this.state.searchText}/>
                                {searchBtn}
                            </form>
                            {this.state.searchText &&
                                <AppButton buttonCls="user-search-clear" buttonIconCls="corp-close-icon"
                                           clickHandler={this.clearRegularSearch} isNewIcon/>}
                        </div>}
                        {searchFilterTrigger}
                    </div>
                </div>
            </div>
            <div
                className={"advance-search-container {0}".format(this.state.showAdvancedSearch ? 'show-advanced-search' : '')}>
                <div className="filter-container">
                    <Scrollbars>
                        <div className="filter-with-scrollbar">
                            {this.state.udfSummaryGetInProgress ? null : defaultFilters}
                            {this.state.udfSummaryGetInProgress ? null : udfFilterCtr}
                        </div>
                    </Scrollbars>
                </div>
                {this.state.udfSummaryGetInProgress ? null : this.renderActionButtons()}
                {loadingUDFState}
            </div>
        </div>)
    },

    toggleExportOptions: function () {
        this.setState({
            showExportOptions:!this.state.showExportOptions,
        });
    },

    toggleSearchExportOptions: function () {
        this.setState({
            showSearchExportOptions: !this.state.showSearchExportOptions
        });
    },

    closeSearchExportOptions: function () {
        this.setState({
            showSearchExportOptions: false
        });
    },

    closeExportOptions: function () {
        this.setState({
            showExportOptions:false
        });
    },

    getExportOptions: function () {
        let hasProgramFilter = this.state.additionalFilters.programFilters;

        return (
            <ul className={"options-list list-group template-options download-report"}>
                {
                    this.props.downloadButtonOptions.map((option, index) => {
                        if (this.props.toIncludeProgramFilter && !hasProgramFilter && index === 2) return null; // exclude export detailed report if filter is not applied

                        let showTooltip = option.length > 25; //As per current width we can accomodate max 25 characters with ellipsis implementation
                        
                        return (<li key={index+1} className="option-item list-group-item" onClick={this.triggerSearch.bind(null, null, index + 1)}>
                            <AppIcon ctrCls="option-icon" iconCls="corp-download-icon" /><span className="option-label" title={showTooltip ? option : ''}>{option} </span>
                        </li>);
                    })
                }
            </ul>
        )
    },

    getSearchExportOptions: function () {
        let searchButtonOptions = [
                                    { key: 1, value: S.getLocaleText("common.searchExportToExcel") },
                                    { key: 2, value: S.getLocaleText("common.searchExportDetailReport") }
                                ]
        return (
            <ul className={"options-list list-group template-options search-upload"}>
                {
                    searchButtonOptions.map((option) => {
                        return (<li key={option.key} className="option-item list-group-item" onClick={()=>{this.promptForUserImportExcelFileSelection(option.key)}}>
                            <AppIcon ctrCls="option-icon" iconCls="corp-download-icon" /><span className="option-label">{option.value} </span>
                        </li>);
                    })
                }
            </ul>
        )
    },

    renderActionButtons() {
        const isAdmin = this.props.user.allowedContexts?.includes(Skilltron.app.AppHelper.UserContexts.ADMINISTRATOR) || false;
        const canShowDownloadReportLabel = this.props.checkShowDownloadReportLabel(this.state.fromTimePeriod, this.state.toTimePeriod);
        const isDisabled = this.isSearchDisabled();
        let exportOptionContainerCls = this.state.showExportOptions ? 'is-open' : '';
        exportOptionContainerCls += isDisabled ? 'read-only' : '';
        return (
            <div className="btn-ctr completionRation-by-user">
                <AppButton buttonIconCls="icon-close-delete" buttonCls="secondary-button"
                           buttonLabel={S.getLocaleText("common.cancelButton")}
                           clickHandler={this.toggleAdvancedSearch}/>
                <AppButton buttonIconCls="icon-remove" buttonCls="secondary-button"
                           buttonLabel={S.getLocaleText("widgets.userSelectionWidget.clearLabel")}
                           clickHandler={() => this.clearSearch()}/>
                {
                    canShowDownloadReportLabel && this.props.downloadButtonOptions && this.props.downloadButtonOptions.length > 0
                        ? (<div className={"export-options-container options-button-container corp-template-options-container Select {0}".format(exportOptionContainerCls)} onClick={isDisabled ? Utils.emptyFn : this.toggleExportOptions} onBlur={this.closeExportOptions} tabIndex={0}>
                            <div className="export-group-item">
                                {S.getLocaleText("widgets.userSelectionWidget.downloadReportLabel")}
                                <div className={"Select-arrow-zone"}><span className={"Select-arrow"} /></div>
                            </div>
                            {this.state.showExportOptions ? this.getExportOptions() : ""}
                        </div>)
                        : <AppButton buttonIconCls="icon-filter-search" buttonCls="action"
                           buttonLabel={canShowDownloadReportLabel ? S.getLocaleText("widgets.userSelectionWidget.downloadReportLabel") : S.getLocaleText("widgets.userSelectionWidget.searchLabel")}
                           clickHandler={this.triggerSearch}
                           disabled={this.isSearchDisabled()}/>
                }
                {this.props.showSearchViaUpload && isAdmin && this.renderSearchViaUploadButton(canShowDownloadReportLabel, isDisabled)}
            </div>
        )
    },

    renderSearchViaUploadButton(canShowDownloadReportLabel, isDisabled) {
        let exportOptionContainerCls = this.state.showSearchExportOptions ? 'is-open' : '';
        exportOptionContainerCls += isDisabled ? 'read-only' : '';
        if(canShowDownloadReportLabel) {
            exportOptionContainerCls += isDisabled ? 'read-only' : '';
            return (<div className={"export-options-container options-button-container search-upload corp-template-options-container Select {0}".format(exportOptionContainerCls)} tabIndex={0} onBlur={this.toggleSearchExportOptions}>
                        <div className="export-group-item drop-down">
                            <SkilltronUI.util.UserImportButton ctrCls={"import-via-excel-btn drop-down"}
                                                    buttonLabel={S.getLocaleText("widgets.userSelectionWidget.searchViaUpload")}
                                                    clickHandler={isDisabled ? Utils.emptyFn : this.toggleSearchExportOptions}
                                                    toolTipLabel={S.getLocaleText("widgets.userSelectionWidget.downloadTheSearchViaUploadTemplate")}
                                                    canShowDropDown={true}/>
                        </div>
                        {this.state.showSearchExportOptions ? this.getSearchExportOptions() : ""}
                    </div>)
        }
        else {
            return <SkilltronUI.util.UserImportButton ctrCls={"import-via-excel-btn"}
                                                  buttonLabel={S.getLocaleText("widgets.userSelectionWidget.searchViaUpload")}
                                                  clickHandler={this.promptForUserImportExcelFileSelection}
                                                  toolTipLabel={S.getLocaleText("widgets.userSelectionWidget.downloadTheSearchViaUploadTemplate")}
                                                  />
        }
    },

    populateFilterValues: function () {
        let additionalFilters = { ...this.state.additionalFilters };
        this.props.additionalUserFilters.forEach(filter => {
            if (filter.value) {
                additionalFilters[filter.key] = filter.value
            }
        }, this);
        this.setState({
            additionalFilters
        });
    },

    clearRegularSearch: function () {
        this.setState({
            searchText: ""
        }, this.triggerSearch);
    },

    additionalFilterValueChange: function (filterKey) {
        var me = this;
        return function (e) {
            var additionalFilters = me.state.additionalFilters;
            additionalFilters[filterKey] = e.target.value;
            me.setState({
                additionalFilters: additionalFilters
            });
        }
    },

    additionalFilterDateChange: function(filterKey)
    {
        var me = this;
        return function (value) {
            var additionalFilters = me.state.additionalFilters;
            additionalFilters[filterKey] = value;
            me.setState({
                additionalFilters: additionalFilters
            });
        }
    },

    additionalNumericFilterChange: function (filterKey) {
        var me = this;
        return function (conditionalOperator, value) {
            var additionalFilters = me.state.additionalFilters;
            additionalFilters[filterKey] = {
                conditionalOperator: conditionalOperator,
                value: value
            };
            me.setState({
                additionalFilters: additionalFilters
            });
        }
    },

    additionalFilterListChange: function (filterKey, multiSelect) {
        var me = this;
        return function (currOption, selectedOptions) {
            var additionalFilters = me.state.additionalFilters;

            if (!currOption || (multiSelect && currOption.length === 0)) {
                const availableFilter = me.props.additionalUserFilters?.find(filter => filter?.key === filterKey);
                if (availableFilter?.hasOwnProperty("defaultValue") && !multiSelect) {
                    additionalFilters[filterKey] = availableFilter?.defaultValue;
                } else {
                    delete additionalFilters[filterKey];
                }
            } else {
                additionalFilters[filterKey] = multiSelect ? (selectedOptions || []).concat(currOption) : currOption.value;
            }

           const keysToDisable = me.getFilterKeysToDisable(filterKey, additionalFilters[filterKey] || currOption?.value);

           keysToDisable?.forEach(key => delete additionalFilters[key])

            me.setState({
                additionalFilters: additionalFilters,
                filterKeysToDisable: keysToDisable
            });

            if(me.props.toIncludeProgramFilter) {
                let programId = additionalFilters["programFilters"] ?? 0;
                let programName = me.state.programList.find(a => a.programId === programId)?.name;
                me.props.onProgramSelected(programId, programName)
            }
                
        }
    },

    setSearchText: function (e) {
        var value = e.currentTarget.value;
        this.setState({
            searchText: value
        });
    },

    clearSearch(callback = Utils.emptyFn) {
        const [ additionalFilter, filterKeysToDisable ] = this.getFilterValuesOnClear();
        var newState = {
            searchString: "",
            userFieldFilters: [],
            firstName: "",
            lastName: "",
            udfSelectedValues: [],
            userId: "",
            email: "",
            additionalFilters: additionalFilter,
            toTimePeriod: null,
            fromTimePeriod: null,
            datePeriodType: 0,
            updateKey: new Date().valueOf(),
            filterKeysToDisable: filterKeysToDisable || []
        };
        this.state.userDefinedFields.forEach(function (fieldData) {
            if (fieldData.isStringType()) {
                newState[fieldData.fieldId] = ''
            }
        });
        this.setState(newState, function () {
            this.props.onClearSearch();
            callback();
        });
    },

    onClickFilter() {
        if (this.props.uploadedUsers.length > 0) {
            !this.props.showClearFilterAlert && this.clearSearch();
            this.props.onClearSearchViaUpload();
        } else {
            this.toggleAdvancedSearch();
        }
    },

    toggleAdvancedSearch: function () {
        var me = this;
        this.setState({
            showAdvancedSearch: !this.state.showAdvancedSearch
        }, function () {
            if (this.state.showAdvancedSearch && !this.props.hideDefaultFilters) {
                me.getUDFFieldsSummary();
                me.getContentAssignmentTeams();
            }
        });
    },

    updateSelectedUdfValues: function (updatedSelections) {
        this.setState({
            udfSelectedValues: updatedSelections
        });
    },

    getUserSelectedValuesCount: function () {
        var userSelectedValuesCount = 0;
        var payload = this.getPayLoad(this.state.udfSelectedValues, true);
        Object.keys(payload).forEach(function (data) {
            if (payload[data] && data !== "userFieldFilters" && data !== "searchString" && data !== "batchId" || (data === "fyPeriodType" && payload[data] !== null)
            ) {
                userSelectedValuesCount += 1;
            }
        });
        if (payload.userFieldFilters.length > 0) {
            userSelectedValuesCount += payload.userFieldFilters.length
        }
        if(payload.batchId && payload.batchId.length > 0)
        {
            userSelectedValuesCount += 1;
        }
        return userSelectedValuesCount;
    },

    getPayLoad: function (selections, isUdfSelections) {
        var userSelections = selections.filter(function (userFieldItem) {
            var userFieldValue = isUdfSelections ? userFieldItem.fieldValues[0] : userFieldItem.fieldValueSearchString;
            return userFieldItem.fieldType === "String" ? userFieldValue.trim() !== "" : true
        });
        var payload = {
                searchString: this.state.searchText,
                userFieldFilters: userSelections,
                firstName: this.state.firstName,
                lastName: this.state.lastName,
                userId: this.state.userId,
                email: this.state.email,
                fromTimePeriod: this.state.fromTimePeriod ? moment(this.state.fromTimePeriod).toISOString() : null,
                toTimePeriod: this.state.toTimePeriod ? moment(this.state.toTimePeriod).toISOString() : null,
                datePeriodType: this.state.datePeriodType || 0,
                moduleTypeValue: this.state.moduleTypeValue || 0,
                fyPeriodType: this.state.fyPeriodType,
            },
            additionalFilters = this.state.additionalFilters;
        if (Object.keys(this.state.additionalFilters).length > 0) {
            Object.keys(this.state.additionalFilters)
                .forEach(function (filterKey) {
                    var value;
                    if (Array.isArray(additionalFilters[filterKey]) && additionalFilters[filterKey].length > 0) {
                        value = additionalFilters[filterKey]
                            .map(function (filter) {
                                return filter.value
                            });
                    } else if (typeof additionalFilters[filterKey] == "string" || typeof additionalFilters[filterKey] == "number" || typeof additionalFilters[filterKey] == "object") {
                        value = additionalFilters[filterKey];
                    }
                    payload[filterKey] = value;
                })
        }
        return payload;
    },

    triggerSearch: function (e, selectedValue) {
        if (e) {
            e.preventDefault();
            e.stopPropagation();
        }
        const selections = this.getSelections();
        let programId = selectedValue === 3 ? this.state.additionalFilters["programFilters"] : this.props.selectedProgramId;
        this.setState({
            showAdvancedSearch: false,
            selectedProgramId: programId
        }, function () {
            this.props.onSearch(this.getPayLoad(selections), this.state.udfSelectedValues, selectedValue);
        })
    },

    getSelections () {
        var selections = this.state.udfSelectedValues.map(function (selection) {
            var fieldObject = {fieldId: selection.fieldId, fieldName: selection.fieldName, fieldType: selection.fieldType};
            if (selection.fieldType.toLowerCase() === "list") {
                fieldObject.listItemIds = selection.fieldValues;
                fieldObject.listItems = selection.fieldValuesWithNames;
            } else {
                fieldObject.fieldValueSearchString = selection.fieldValues[0];
                fieldObject.listItems = selection.fieldValuesWithNames;
            }
            return fieldObject;
        });
        return selections;
    },

    promptForUserImportExcelFileSelection(exportKey = 0) {
        if (!this.state.localFileSelector) {
            var allowedFileTypes = ["xls", "xlsx"];
            var localFileSelector = new Skilltron.ui.file.LocalFileSelector({
                allowedFileTypes: allowedFileTypes,
                onFileSelectChange: () => {
                    if (this.props.showClearFilterAlert) {
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("widgets.userSelectionWidget.clearFilterAlert"),
                            displayNoButton: true,
                            okButtonClickHandler: () => this.clearSearch(()=>{this.onLocalFileSelected(this.state.exportType)})
                        });
                    } else {
                        this.onLocalFileSelected(this.state.exportType);
                    }
                },
                onFileSelectionFailed: this.props.onFileSelectionFailed
            });
            this.setState({
                localFileSelector: localFileSelector,
                exportType: exportKey
            }, function () {
                localFileSelector.openFileBrowser();
            });
        } else {
            this.setState({
                exportType: exportKey
            }, function () {
                this.state.localFileSelector.openFileBrowser();
            });
        }
    },

    onLocalFileSelected(exportKey = 0) {
        let me = this;
        let userIdslimit = 500;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("common.processingExcel")});
        var parseUserListOperation = new Heuristix.AjaxFileUploader({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(`api/user/parseUserId?userIdslimit=${userIdslimit}`),
            fileObj: this.state.localFileSelector.getFile(),
            callback: function (parseResponse) {
                Skilltron.app.AppHelper.hideLoadingMask();
                let parsedResult = JSON.parse(parseResponse);
                let users = JSON.parse(parsedResult);
                if (typeof users === 'object' && !!users?.message) {
                    Skilltron.app.AppHelper.showUserAlert({messageText: me.parseUserErrorMessage(users.errorCode, userIdslimit)});
                } else {
                    if (users.length > 0) {
                        if (!me.props.showClearFilterAlert) {
                            const selections = me.getSelections();
                            me.props.onUploadedUsers(users, me.getPayLoad(selections), me.state.udfSelectedValues, exportKey)
                        } else {
                            me.props.onUploadedUsers(users)
                        }
                    } else {
                        Skilltron.app.AppHelper.showUserAlert({messageText: S.getLocaleText("widgets.userSelectionWidget.notExistingUsersMsg")});
                    }
                    me.toggleAdvancedSearch();
                }
            }
        });
        parseUserListOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                var response = JSON.parse(responseText);
                var errorMessage = response?.message || S.getLocaleText("common.genericErrorMessage");
                Skilltron.app.AppHelper.hideLoadingMask();
                Skilltron.app.AppHelper.showUserAlert({messageText: errorMessage});
                me.toggleAdvancedSearch();
            }
        });
    },

    parseUserErrorMessage(errorCode, limit) {
        const errorMessage = {
            USER_LIMIT_EXCEEDS: S.getLocaleText("widgets.userSelectionWidget.limitExceedMessage").format(limit)
        };
        return errorMessage[errorCode];
    },
    
    getFilterKeysToDisable (filterKey, value) {
        const { EQUAL_TO, NOT_EQUAL_TO } =  SkilltronUI.util.UserSearchFilter.condition;
        const selectedFilter = this.props.additionalUserFilters?.find(filter => filter.key === filterKey);
        let disableKeys = [ ...(this.state?.filterKeysToDisable || []) ];
        
        if (selectedFilter && selectedFilter?.hasOwnProperty("conditionToDisable")) {
            const { 
                conditionToDisable = {}, 
                keysToDisable = [] 
            } = selectedFilter;
            const { condition = null,  valueToCheck} = conditionToDisable;
            let isConditionPassed = true;

            switch (condition) {
                case EQUAL_TO:
                    if (value === valueToCheck) {
                        disableKeys.push(...keysToDisable)
                    } else {
                        isConditionPassed = false;
                    }
                    break;
                case NOT_EQUAL_TO:
                    if (value !== valueToCheck) {
                        disableKeys.push(...keysToDisable)
                    } else {
                        isConditionPassed = false;
                    }
                    break;
            }
            if (!isConditionPassed) {
                disableKeys = disableKeys.filter(key => !keysToDisable?.includes(key));
            }
        }
        return [ ...new Set(disableKeys) ];
    },

    isSearchDisabled () {
        const { additionalFilters = {}, filterKeysToDisable = [], fromTimePeriod, toTimePeriod } = this.state;
        const additionalFilterKeys = Object.keys(additionalFilters);
        const requiredFields = this.props.additionalUserFilters?.reduce((acc, filter) => {
            if (filter?.isRequired) acc.push(filter?.key);
            return acc
        }, []);
        const isRequiredFiltersApplied = requiredFields?.every(key => additionalFilterKeys.includes(key) || filterKeysToDisable.includes(key));
        if(this.props.isTimePeriodFilterMandatory){
            return !isRequiredFiltersApplied || !fromTimePeriod || !toTimePeriod;
        }
        return !isRequiredFiltersApplied;
    },

    getFilterValuesOnClear () {
        let filterKeysToDisable = [];

        const additionalFilter = Object.keys(this.state.additionalFilters || {}).reduce((acc, key) => {
            const availableFilter = this.props.additionalUserFilters?.find(filter => filter.key === key);
            if (availableFilter?.hasOwnProperty("defaultValue")) {
                acc[key] = availableFilter?.defaultValue
            }
            return acc
        }, {});

        Object.keys(additionalFilter || {})?.forEach(key => filterKeysToDisable.push(...this.getFilterKeysToDisable(key, additionalFilter[key])));
        
        return [ additionalFilter, filterKeysToDisable ];
    }
});

SkilltronUI.util.UserSearchFilter.condition = {
    EQUAL_TO: "EQUAL_TO",
    NOT_EQUAL_TO: "NOT_EQUAL_TO",
}