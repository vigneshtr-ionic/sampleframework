Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizByUserAttributesView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        onBack: React.PropTypes.func,
        user: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return {
            onBack: Utils.emptyFn
        };
    },
    getInitialState: function () {
        return {
            metaDataFieldList: [],
            currentUDFselected: null,
            participantDetails: [],
            viewState: 1 //1-showing userattributes 2- drilldown
        }
    },
    componentDidMount: function () {
        this.fetchQuizAnalyticsByUDF(0);
    },
    showEmptyData: function () {
        return (<div className={"quiz-score-report {0}".format(this.props.ctrCls)}>
            <div className="text-center">
                {S.getLocaleText("quizView.scoreDistribution.emptyMessage")}
            </div>
        </div>);
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("quizView.scoreDistribution.fetchingMessage"),
            containerCls = " fetching-message quiz-score-report {0}".format(this.props.ctrCls);
        return this.getCenteredMessageDisplay(containerCls, message, true);
    },
    showData: function () {
        var toRender = "";
        if (this.state.viewState == 1) {
            toRender = this.getAnalyticsByUserAttributes();
        }
        else if (this.state.viewState == 2) {
            toRender = (<SkilltronUI.view.quiz.CorpQuizAnalyticsByUserView user={this.props.user}
                                                                           quizSettings={this.props.quizSettings}
                                                                           quizQuestions={this.props.quizQuestions}
                                                                           ctrCls="col-xs-12"
                                                                           quizId={this.props.quizId}
                                                                           isUDFFilterToBeApplied={true}
                                                                           metadataId={this.state.currentUDFselected.fieldId}
                                                                           onBack={this.hideDrillDown}
                                                                           fieldName={this.state.udfValue}
                                                                           fieldId={this.state.udfId}/>)
        }

        return (toRender);
    },
    getAnalyticsByUserAttributes: function () {
        var ctrCls = this.props.ctrCls || "v-span-viewport-below-top-bar";
        var me = this;
        var columns = [
            {
                key: "udfName",
                name: this.state.currentUDFselected.fieldName,
                cls: "col-sm-3 col-xs-12 break-long-text user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                isClickable: function () {
                    return true;
                },
                onClick: function (data) {
                    me.viewDrillDownForUDF(data);
                }
            },
            {
                key: "totalUsers",
                name: S.getLocaleText("quizView.quizAnalytics.totalUsers"),
                cls: "col-sm-2 col-xs-12 break-long-text user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "averageScore",
                name: S.getLocaleText("quizView.quizAnalytics.averageScore"),
                cls: "col-sm-2 col-xs-12 break-long-text  user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function (data) {
                    return (
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                 ctrCls="live-session-progress"
                                                                 trailAccent="accent1"
                                                                 progressElementType="Line"
                                                                 strokeWidth={15}
                                                                 textValue={data.averageScoreText.toFixed(1)}
                                                                 value={data.averageScore}
                                                                 identifier={"section_wise_difficult_summary_{0}".format(data.index)}
                        />
                    );
                }
            },
            {
                key: "usersPassed",
                name: S.getLocaleText("quizView.quizAnalytics.usersPassed"),
                cls: "col-sm-2 col-xs-12 break-long-text text-center user-name",
                sortable: true,
                type: Skilltron.model.ColumnType.NUMBER
            },
            {
                key: "timeTaken",
                name: S.getLocaleText("quizView.quizAnalytics.timeTaken"),
                cls: "col-sm-2 col-xs-12 break-long-text text-center user-name half-string-column",
                sortable: true,
                type: Skilltron.model.ColumnType.STRING,
                renderer: function (data) {
                    var humanizedText = Date.formatToHumanizedText((data.timeTaken / 1000));
                    return (<div>
                        {humanizedText}
                    </div>)
                }
            }
        ]
        var expportButton = (!this.props.user.isK12Segment() && this.state.participantDetails.length > 0) ? (
            <AppButton buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                       disabled={this.state.isDownloading}
                       clickHandler={this.exportToExcel}
                       buttonIconCls="icon-download"/>) : null
        return (<div className={"row quiz-analytics quiz-analytics-view-attribute include-embed-buttons " + ctrCls}>
            <div className={"dropdown-wrapper"}>
                <div className={"title"}>{S.getLocaleText("quizView.quizAnalytics.showByLabel")} </div>
                <SkilltronUI.util.Dropdown ctrCls={"col-sm-2"} defaultItemIndex={this.state.selectedItemIndex}
                                           items={this.state.metaDataFieldList} onSelect={this.changeUDFSelection}
                                           valueProperty="fieldName"/>
            </div>
            <SkilltronUI.util.SearchWidget key={1}
                                           nonSelectable={true}
                                           identifierColumn="index"
                                           title={""}
                                           rowsData={this.state.participantDetails}
                                           columns={columns}
                                           hideBottomButtons={true}
                                           isPagingNeeded={true}
                                           ctrCls="col-xs-12"
                                           editable={false}
                                           searchable={false}
                                           sortColumn={"udfName"}>
                {expportButton}
            </SkilltronUI.util.SearchWidget>
        </div>);
    },
    exportToExcel: function () {
        var columns = [
            {
                fieldName: 'udfFieldName',
                fieldDisplayName: this.state.currentUDFselected.fieldName ? this.state.currentUDFselected.fieldName : ""
            }, {
                fieldName: 'users',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.noOfUsers")
            },
            {
                fieldName: 'averageScore',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.averageScore")
            },
            {
                fieldName: 'usersPassed',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.usersPassed")
            },
            {
                fieldName: 'averageTimeTaken',
                fieldDisplayName: S.getLocaleText("quizView.quizAnalytics.timeTaken")
            }
        ];
        var rowData = [];
        this.state.participantDetails.forEach(function (item) {
            var humanizedText = "";
            var duration = moment.duration(item.timeTaken / 1000, 's');
            var hours = duration.hours();
            var minutes = duration.minutes();
            var seconds = duration.seconds();
            if (hours > 0) {
                humanizedText = hours + S.getLocaleText("quizView.quizAnalytics.hourLabel");
            }
            if (minutes > 0) {
                humanizedText += minutes + S.getLocaleText("quizView.quizAnalytics.minLabel");
            }
            if (seconds > 0) {
                humanizedText += seconds + S.getLocaleText("quizView.quizAnalytics.secLabel");
            }

            rowData.push({
                udfFieldName: item.udfName ? item.udfName : "",
                users: item.totalUsers,
                averageScore: item.averageScoreText,
                usersPassed: item.usersPassed,
                averageTimeTaken: humanizedText
            })
        }, this);
        var me = this;
        this.setState({isDownloading: true});
        var reporteeData = {
            excelFields: columns,
            data: rowData,
            workSheetName: S.getLocaleText("quizView.quizAnalytics.quizReport")
        };

        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(reporteeData)),
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format(S.getLocaleText("quizView.quizAnalytics.quizReportByUserAttributes"), moment().format('YYYY-MM-DD'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },
    changeUDFSelection: function (fieldData) {
        this.setState({
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING
        }, function () {
            this.fetchQuizAnalyticsByUDF(fieldData.fieldId)
        });

    },
    hideDrillDown: function () {
        this.setState({
            viewState: 1
        });
    },
    viewDrillDownForUDF: function (data) {
        var me = this;
        me.setState({
            viewState: 2,
            udfValue: data.udfName,
            udfId: data.udfId
        });
    },
    fetchQuizAnalyticsByUDF: function (metaDataId) {
        var me = this;
        var getRowData = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(
                metaDataId === 0 ? "api/quiz/getUdfListAndFirstQuizAnlayticsData/{0}".format(this.props.quizId) : "api/quiz/getQuizAnalyticsByUdf/{0}/{1}".format(metaDataId, this.props.quizId)
            ),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            suppressEvents: true,
            callback: function (data) {
                var analyticsData = JSON.parse(data);
                if (metaDataId === 0) {
                    var analyticsDataSummary = new Skilltron.model.quiz.QuizAnalyticsSummaryByUDF(analyticsData.quizAnalyticsByUDF);
                    me.setState({
                        participantDetails: analyticsDataSummary.getParticipantDetail(),
                        metaDataFieldList: analyticsData.organizationMetaFields,
                        selectedItemIndex: 0,
                        currentUDFselected: analyticsData.organizationMetaFields[0],
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                }
                else {
                    var currentUdfField = me.state.metaDataFieldList.find(function (fieldData) {
                        return fieldData.fieldId === metaDataId
                    });
                    var selectedItemIndex = 0;
                    me.state.metaDataFieldList.forEach(function (item, index) {
                        if (item.fieldId == metaDataId) {
                            selectedItemIndex = index;
                        }
                    })
                    var analyticsDataSummary = new Skilltron.model.quiz.QuizAnalyticsSummaryByUDF(analyticsData);
                    me.setState({
                        participantDetails: analyticsDataSummary.getParticipantDetail(),
                        currentUDFselected: currentUdfField,
                        selectedItemIndex: selectedItemIndex,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                    });
                }
            }
        });
        getRowData.submitRequest();
    }

});
