Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.FlashcardAnalyticsView = React.createClass({
    propTypes: {
        onBack: React.PropTypes.func,
        activity: React.PropTypes.object,
        activityId: React.PropTypes.number,
        user: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return {
            onBack: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            cardsCount: this.props.activity.flashcardPages.length,
            selectedReport: SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_USER,
            pageLimit: 50,
            isDownloading: false,
            staleReportThreshold: 10, //10 ms as we need realtime report on switch for live usecase
            viewState: {
                /**
                 * key => report type
                 * value => {
                 *  isSearchInProgress => entire search is in progress
                 *  isLoadMore => bool if load more is in progress
                 *  offset => skip count
                 *  allDataFetched => whether all data is fetched
                 *  searchString => user search string
                 *  lastRequestTime => stores when the last report was fetched
                 *  result => report result
                 *  totalCount => total number of records
                 * }
                 * */
            }
        };
    },

    componentDidMount: function () {
        this.getReport(this.state.selectedReport);
    },

    getInitialViewState: function (reportType, searchString) {
        searchString = searchString || '';
        var viewState = this.state.viewState;
        viewState[reportType] = {
            isSearchInProgress: true,
            isLoadMore: false,
            offset: 0,
            allDataFetched: false,
            searchString: searchString,
            lastRequestTime: new Date().valueOf(),
            results: [],
            totalCount: 0
        };
        return viewState;
    },

    getReport: function (reportType, isLoadMore, cb) {
        cb = cb || Utils.emptyFn;
        var viewState = this.state.viewState;
        if (!!isLoadMore && !!viewState.allDataFetched) {
            return;
        }
        if (!viewState[reportType] || !isLoadMore) {
            viewState = this.getInitialViewState(reportType, this.state.searchText);
        }
        if (!!isLoadMore) {
            viewState[reportType].isLoadMore = true;
            viewState[reportType].offset += this.state.pageLimit;
        } else {
            viewState[reportType].isSearchInProgress = true;
        }
        this.setState({viewState: viewState});
        var me = this;
        var reqReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/flashcards/analytics?activityId={0}&searchString={1}&analyticsType={2}&limit={3}&offset={4}"
                .format(this.props.activityId, viewState[reportType].searchString, reportType, this.state.pageLimit, viewState[reportType].offset)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                data = JSON.parse(data);
                var currState = me.state.viewState;
                currState[reportType].results = currState[reportType].results.concat(data.results);
                currState[reportType].isLoadMore = false;
                currState[reportType].isSearchInProgress = false;
                currState[reportType].totalCount = data.totalCount;
                currState[reportType].allDataFetched = data.results.length == 0 || (currState[reportType].results.length >= data.totalCount);
                me.setState({
                    viewState: Utils.extend(me.state.viewState, currState)
                });
                cb(data.results);
            }
        });
        reqReport.submitRequest();
    },

    renderTabs: function () {
        var tabs = [
            {
                iconCls: "-",
                ctrCls: "self-paced-tab",
                name: S.getLocaleText("flashCardView.analytics.byUsersLabel"),
                active: (this.state.selectedReport === SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_USER),
                data: SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_USER
            },
            {
                iconCls: "-",
                ctrCls: "self-paced-tab",
                name: S.getLocaleText("flashCardView.analytics.byCardsLabel"),
                active: (this.state.selectedReport === SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_CARD),
                data: SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_CARD
            },
            {
                iconCls: "-",
                ctrCls: "self-paced-tab",
                name: S.getLocaleText("flashCardView.analytics.byUsersCardsLabel"),
                active: (this.state.selectedReport === SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_USER_CARD),
                data: SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_USER_CARD
            }
        ];
        return <TabbedComponent
            ctrCls="col-xs-12 new-tabs-container "
            tabs={tabs}
            onTabSelection={this.changeReport}
        />
    },

    render: function () {
        var currViewState = this.state.viewState[this.state.selectedReport];
        return (
            <div className="flashcard-analytics-container">
                <div className="flashcard-analytics-main-content">
                    {this.renderTabs()}
                    <div className="right-pane">
                        {
                            this.state.selectedReport !== SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_CARD
                                ? (
                                    <div className="search-bar">
                                        <form onSubmit={this.triggerSearch}>
                                            <input type="text"
                                                   placeholder={S.getLocaleText("flashCardView.analytics.searchUserLabel")}
                                                   className="search-input"
                                                   onChange={this.setSearchText}
                                                   value={this.state.searchText}
                                            />
                                            {
                                                (currViewState && !currViewState.isSearchInProgress)
                                                    ? <AppButton buttonIconCls="icon-search"
                                                                 clickHandler={this.triggerSearch}/>
                                                    : <div className={"spinner-container"}>
                                                        <div className="loading-spinner enabled-status"/>
                                                    </div>
                                            }
                                            {
                                                (currViewState
                                                    && !currViewState.isSearchInProgress
                                                    && currViewState.searchString != '') ?
                                                    (<div className={"clear-search"} onClick={this.clearSearch}>
                                                        <AppIcon iconCls="icon-close-delete"/>
                                                    </div>)
                                                    : (null)
                                            }
                                        </form>
                                    </div>
                                ) : (null)
                        }
                        {this.getAnalyticsGrid()}
                        <div className={"buttons-ctr"}>
                            <AppButton buttonCls="flashcard-analytics-cancel-btn action export-analytics-btn"
                                       disabled={this.state.isDownloading || (currViewState && (currViewState.results || []).length === 0)}
                                       buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                                       clickHandler={this.exportToExcel}/>
                        </div>
                    </div>
                </div>
            </div>
        )
    },

    clearSearch: function () {
        this.setState({
            searchText: ''
        }, function () {
            this.getReport(this.state.selectedReport);
        });
    },

    changeReport: function (tabIndex, reportType) {
        if (reportType === this.state.selectedReport) {
            return;
        }
        //change the searchText as per report page
        //check if search is required. 
        // If previous search is within threshold then don't perform search
        var currViewState = this.state.viewState[reportType];
        var now = new Date().valueOf();
        this.setState({
            selectedReport: reportType,
            searchText: (currViewState || {}).searchString || ''
        }, function () {
            if (!currViewState || (now - currViewState.lastRequestTime) > this.state.staleReportThreshold) {
                this.getReport(reportType);
            }
        });
    },

    getAnalyticsGrid: function () {
        /**
         * render data based on
         * on selected report
         */
        var currState = this.state.viewState[this.state.selectedReport];
        var byCardUserCls = "";
        if (this.state.selectedReport === SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_CARD) {
            byCardUserCls = "by-user-card"
        }
        if (!currState || currState.isSearchInProgress) {
            return (
                <div className={"search-result-container {0}".format(byCardUserCls)}>
                    <div className="loader-container">
                        <div className="animated-spinner-2"/>
                        <div>{S.getLocaleText("flashCardView.analytics.fetchingReportText")}</div>
                    </div>
                </div>
            )
        }
        var renderFn;
        switch (this.state.selectedReport) {
            case SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_USER_CARD:
                renderFn = this.getByUserCardUI;
                break;
            case SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_CARD:
                renderFn = this.getByCardUI
                break;
            case SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_USER:
            default:
                renderFn = this.getByUserUI;
                break;
        }
        return (
            <div className={"search-result-container {0}".format(byCardUserCls)}>
                {
                    currState.results.length == 0 ?
                        <div
                            className="empty-data-message">{S.getLocaleText("flashCardView.analytics.emptyRecordsMsg")}</div>
                        : (
                            <Scrollbars onScroll={this.checkAndLoadMore}>
                                {renderFn(currState)}
                                {currState.isLoadMore ?
                                    <div className="load-more-container">
                                        <div className="animated-spinner-2"/>
                                        <div>{S.getLocaleText("loadingMask.defaultLoadingMessage")}</div>
                                    </div>
                                    : (null)
                                }
                            </Scrollbars>
                        )
                }
            </div>
        )
    },

    getByUserUI: function (currState) {
        var udfHeaders = this.props.user.organizationalMetaDataFields.map(function (metaField) {
            return <div className="th">{metaField.fieldName}</div>;
        });
        var header = (
            <div className="thead">
                <div className="th">{S.getLocaleText("common.userFullName")}</div>
                <div className="th">{S.getLocaleText("common.userName")}</div>
                <div className="th">{S.getLocaleText("common.userEmail")}</div>
                <div className="th">{S.getLocaleText("common.userStatus")}</div>
                <div className="th">{S.getLocaleText("common.language")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.startedOnLabel")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.completedOnLabel")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.totalTimeSpentLabel")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.scoreLabel")}</div>
                {udfHeaders}
            </div>
        );
        var records = (
            currState.results.map(function (record) {
                var udfRecords = [];
                this.props.user.organizationalMetaDataFields.forEach(function (metaField) {
                    var metaFieldPropName = Object.keys(record).find(function (key) {
                        return key.toLowerCase() === metaField.fieldName.toLowerCase();
                    });
                    udfRecords.push(<div
                        className="td">{record[metaFieldPropName] ? record[metaFieldPropName] : '-'}</div>)
                });

                var languageText = "";
                var language = this.getActivityLanguage(record["language"]);
                if (language) {
                    languageText = <div className="td">{language}</div>
                }

                return (
                    <div className="tr" key={"{0}-{1}".format(record['userName'], record["language"])}>
                        <div className="td">{record['userFullName']}</div>
                        <div className="td">{record['userName']}</div>
                        <div className="td">{record['userEmail']}</div>
                        <div className="td">{record['userStatus']}</div>
                        {languageText}
                        <div className="td">{this.getReadableDate(record['startedOn'])}</div>
                        <div className="td">{this.getReadableDate(record['completedOn']) || '-'}</div>
                        <div className="td">{this.millisecondsToHoursAndMinutes(record['timeSpent'])}</div>
                        <div
                            className="td">{record['score'] == null ? S.getLocaleText("flashCardView.analytics.notApplicableLabel") : record['score']}</div>
                        {udfRecords}
                    </div>
                );
            }, this)
        );
        return (
            <div className="table">
                {header}
                {records}
            </div>
        );
    },

    checkAndLoadMore: function (event) {
        var wrapperEl = event.target;
        var reportType = this.state.selectedReport;
        var currViewState = this.state.viewState[reportType];
        if ((wrapperEl.scrollTop + wrapperEl.offsetHeight + 50) >= wrapperEl.scrollHeight
            && !currViewState.isSearchInProgress && !currViewState.isLoadMore && !currViewState.allDataFetched) {
            this.getReport(reportType, true);
        }
    },

    getActivityLanguage: function (lang) {
        var languageText = "";
        var contentLanguages = Skilltron.app.AppHelper.getLanguageOptions();
        var activityLanguage = contentLanguages.find(function (language) {
            return language.lang === lang;
        });
        if (activityLanguage) {
            languageText = activityLanguage.display;
        }
        return languageText;
    },

    getByCardUI: function (currState) {
        var isMultiLingualEnabled = this.props.user.isMultiContentLanguageEnabled();
        var languageHeader = "";
        if (isMultiLingualEnabled) {
            languageHeader = <div className="th">{S.getLocaleText("common.language")}</div>;
        }
        var header = (
            <div className="thead">
                <div className="th">{S.getLocaleText("flashCardView.analytics.cardNumberLabel")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.cardTypeLabel")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.viewedByLabel")}</div>
                {languageHeader}
                <div className="th">{S.getLocaleText("flashCardView.analytics.avgTimeSpentLabel")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.correctAnswerCountLabel")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.allowedAttemptsLabel")}</div>
            </div>
        );
        var records = (
            currState.results.map(function (record) {
                var languageText = "";
                if (isMultiLingualEnabled) {
                    var language = this.getActivityLanguage(record.language);
                    if (language) {
                        languageText = <div className="td">{language}</div>
                    }
                }
                return (
                    <div className="tr" key={"{0}-{1}".format(record['cardNumber'], record["language"])}>
                        <div className="td">{record['cardNumber']}</div>
                        <div className="td">{record['cardType']}</div>
                        <div
                            className="td">{"{0} {1}".format(record['viewedByCount'], record['viewedByCount'] != 1 ? S.getLocaleText("common.multipleUsers") : S.getLocaleText("common.singleUser"))}</div>
                        {languageText}
                        <div className="td">{this.millisecondsToHoursAndMinutes(record['avgTimeSpent'])}</div>
                        <div
                            className="td">{record['correctAnsCount'] == null ? S.getLocaleText("flashCardView.analytics.notApplicableLabel") : record['correctAnsCount']}</div>
                        <div
                            className="td">{record['attempts'] == null ? S.getLocaleText("flashCardView.analytics.notApplicableLabel") : record['attempts']}</div>
                    </div>
                );
            }, this)
        );
        return (
            <div className="table">
                {header}
                {records}
            </div>
        );
    },

    getByUserCardUI: function (currState) {
        var udfHeaders = this.props.user.organizationalMetaDataFields.map(function (metaField) {
            return <div className="th">{metaField.fieldName}</div>;
        });
        var header = (
            <div className="thead">
                <div className="th">{S.getLocaleText("common.userFullName")}</div>
                <div className="th">{S.getLocaleText("common.userName")}</div>
                <div className="th">{S.getLocaleText("common.userEmail")}</div>
                <div className="th">{S.getLocaleText("common.userStatus")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.cardNumberLabel")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.cardTypeLabel")}</div>
                <div className="th">{S.getLocaleText("common.language")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.totalTimeSpentLabel")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.scoreCardLabel")}</div>
                <div className="th">{S.getLocaleText("flashCardView.analytics.totalAttemptsLabel")}</div>
                {udfHeaders}
            </div>
        );
        var records = (
            currState.results.map(function (record, index) {
                var udfRecords = [];
                this.props.user.organizationalMetaDataFields.forEach(function (metaField) {
                    var metaFieldPropName = Object.keys(record).find(function (key) {
                        return key.toLowerCase() === metaField.fieldName.toLowerCase();
                    });
                    udfRecords.push(<div
                        className="td">{record[metaFieldPropName] ? record[metaFieldPropName] : '-'}</div>)
                });
                var languageText = <div className="td">
                    {
                        record.analytics.map(function (a) {
                            var language = this.getActivityLanguage(a["language"]);
                            return <div>{language}</div>
                        }, this)
                    }
                </div>;
                return (
                    <div className="tr" key={"{0}-{1}".format(record['userId'], index)}>
                        <div className="td">{record['userFullName']}</div>
                        <div className="td">{record['userName']}</div>
                        <div className="td">{record['userEmail']}</div>
                        <div className="td">{record['userStatus']}</div>
                        {
                            // card number
                            <div className="td">
                                {
                                    record.analytics.map(function (a) {
                                        return <div>{a['cardNumber']}</div>
                                    }, this)
                                }
                            </div>
                        }
                        {
                            // time spent
                            <div className="td">
                                {
                                    record.analytics.map(function (a) {
                                        return <div>{a['cardType']}</div>
                                    }, this)
                                }
                            </div>
                        }
                        {languageText}
                        {
                            // time spent
                            <div className="td">
                                {
                                    record.analytics.map(function (a) {
                                        return <div>{this.millisecondsToHoursAndMinutes(a['timeSpent'])}</div>
                                    }, this)
                                }
                            </div>
                        }
                        {
                            // score
                            <div className="td">
                                {
                                    record.analytics.map(function (a) {
                                        return <div>{a['score'] == null ? S.getLocaleText("flashCardView.analytics.notApplicableLabel") : a['score']}</div>
                                    }, this)
                                }
                            </div>
                        }
                        {
                            // score
                            <div className="td">
                                {
                                    record.analytics.map(function (a) {
                                        return <div>{a['attempts'] == null ? S.getLocaleText("flashCardView.analytics.notApplicableLabel") : a['attempts']}</div>
                                    }, this)
                                }
                            </div>
                        }
                        {udfRecords}
                    </div>
                );
            }, this)
        );
        return (
            <div className="table grouped-records">
                {header}
                {records}
            </div>
        );
    },

    getReadableDate: function (date) {
        if (!date) {
            return ""
        }
        return "{0}".format(moment.utc(date).local().format(Skilltron.app.StaticDataHelper.getReportDateFormat()));
    },

    millisecondsToHoursAndMinutes: function (d) {
        if (d == null || d == '') {
            return '-';
        }
        if (d == 0) {
            return 0;
        }
        if (d < 1000 && d > 0) {
            return "1 {0}".format(S.getLocaleText("flashCardView.analytics.secLabel.singular"));
        }
        d = d / 1000;
        var h = Math.floor(d / 3600);
        var m = Math.floor(d % 3600 / 60);
        var s = Math.floor(d % 3600 % 60);

        var hDisplay = h > 0 ? h + (h === 1 ? S.getLocaleText("flashCardView.analytics.hourLabel.singular") : S.getLocaleText("flashCardView.analytics.hourLabel.plural")) : "";
        var mDisplay = m > 0 ? m + (m === 1 ? S.getLocaleText("flashCardView.analytics.minLabel.singular") : S.getLocaleText("flashCardView.analytics.minLabel.plural")) : "";
        var sDisplay = s > 0 ? s + (s === 1 ? S.getLocaleText("flashCardView.analytics.secLabel.singular") : S.getLocaleText("flashCardView.analytics.secLabel.plural")) : "";
        return hDisplay + mDisplay + sDisplay;
    },

    setSearchText: function (event) {
        this.setState({
            searchText: event.target.value
        });
    },

    triggerSearch: function (e) {
        if (e) {
            e.preventDefault();
            e.stopPropagation();
        }
        this.getReport(this.state.selectedReport);
    },

    exportToExcel: function () {
        var me = this;
        var viewState = this.state.viewState;
        var reportType = this.state.selectedReport;
        me.setState({
            isDownloading: true
        });
        var url = "api/flashcards/analytics/export?activityId={0}&searchString={1}&analyticsType={2}&limit={3}&offset={4}&activityName={5}&timezoneOffsetInMins={6}"
            .format(
                this.props.activityId,
                viewState[reportType].searchString,
                reportType,
                -1,
                0,
                this.props.activityName,
                new Date().getTimezoneOffset()
            );

        var exportRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(url),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify({
                excelColumns: this.getExcelColumns(reportType),
                contentLanguages: Skilltron.app.AppHelper.getLanguageOptions()
            }),
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}-{2}.xlsx".format(me.props.activityName, moment().format('YYYY-MM-DD'), me.state.selectedReport);
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        exportRequest.submitRequest({responseType: "arraybuffer"});
    },

    getExcelColumns: function (reportType) {
        switch (reportType) {
            case SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_USER_CARD:
                var columns = [
                    {
                        fieldName: "userFullName",
                        fieldDisplayName: S.getLocaleText("common.userFullName")
                    },
                    {
                        fieldName: "userName",
                        fieldDisplayName: S.getLocaleText("common.userName")
                    },
                    {
                        fieldName: "userEmail",
                        fieldDisplayName: S.getLocaleText("common.userEmail")
                    },
                    {
                        fieldName: "userStatus",
                        fieldDisplayName: S.getLocaleText("common.userStatus")
                    },
                    {
                        fieldName: "cardNumber",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.cardNumberLabel")
                    },
                    {
                        fieldName: "cardType",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.cardTypeLabel")
                    },
                    {
                        fieldName: "language",
                        fieldDisplayName: S.getLocaleText("common.language")
                    },
                    {
                        fieldName: "timeSpent",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.totalTimeSpentLabel")
                    },
                    {
                        fieldName: "score",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.scoreCardLabel")
                    },
                    {
                        fieldName: "attempts",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.totalAttemptsLabel")
                    }
                ];
                this.props.user.organizationalMetaDataFields.forEach(function (metaField) {
                    columns.push({
                        fieldName: metaField.fieldName,
                        fieldDisplayName: metaField.fieldName
                    });
                });
                return columns;
                break;
            case SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_CARD:
                return [
                    {
                        fieldName: "cardNumber",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.cardNumberLabel")
                    },
                    {
                        fieldName: "cardType",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.cardTypeLabel")
                    },
                    {
                        fieldName: "viewedByCount",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.viewedByLabel")
                    },
                    {
                        fieldName: "language",
                        fieldDisplayName: S.getLocaleText("common.language")
                    },
                    {
                        fieldName: "avgTimeSpent",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.avgTimeSpentLabel")
                    },
                    {
                        fieldName: "correctAnsCount",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.correctAnswerCountLabel")
                    },
                    {
                        fieldName: "attempts",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.allowedAttemptsLabel")
                    }
                ];
                break;
            case SkilltronUI.view.FlashcardAnalyticsView.reportTypes.BY_USER:
            default:
                var columns = [
                    {
                        fieldName: "userFullName",
                        fieldDisplayName: S.getLocaleText("common.userFullName")
                    },
                    {
                        fieldName: "userName",
                        fieldDisplayName: S.getLocaleText("common.userName")
                    },
                    {
                        fieldName: "userEmail",
                        fieldDisplayName: S.getLocaleText("common.userEmail")
                    },
                    {
                        fieldName: "userStatus",
                        fieldDisplayName: S.getLocaleText("common.userStatus")
                    },
                    {
                        fieldName: "language",
                        fieldDisplayName: S.getLocaleText("common.language")
                    },
                    {
                        fieldName: "startedOn",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.startedOnLabel")
                    },
                    {
                        fieldName: "completedOn",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.completedOnLabel")
                    },
                    {
                        fieldName: "timeSpent",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.totalTimeSpentLabel")
                    },
                    {
                        fieldName: "score",
                        fieldDisplayName: S.getLocaleText("flashCardView.analytics.scoreLabel")
                    }
                ];
                this.props.user.organizationalMetaDataFields.forEach(function (metaField) {
                    columns.push({
                        fieldName: metaField.fieldName,
                        fieldDisplayName: metaField.fieldName
                    });
                });
                return columns;
                break;
        }
    }
});

SkilltronUI.view.FlashcardAnalyticsView.reportTypes = {
    BY_USER: 1,
    BY_CARD: 2,
    BY_USER_CARD: 3
}