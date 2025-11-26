Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.quiz");

SkilltronUI.view.quiz.QuizActivityBatchScoreGridView = React.createClass({
    propTypes:{
        quizScoreSummaryObject: React.PropTypes.any,
        onClose:React.PropTypes.func
    },
    getDefaultProps:function () {
        return {
            onClose: Utils.emptyFn
        };
    },
    getInitialState: function () {
        return {
            viewState: 1, // 1. graph view 2. detailed view.
            quizParticipantMetrics: null,
            totalQuestionCount: 0,
            maximumScore: 0,
            moduleAudiences: null,
            notAttemptedParticipants: 0,
            isDownloading:false,
            userUdfFields:[]
        };
    },
    componentDidMount:function () {
        this.displayParticipantScoreAsProgress();
        this.getUserDefinedFieldsOfUsers();
    },

    getUserDefinedFieldsOfUsers: function () {
        var userIds = this.props.quizScoreSummaryObject.moduleAudiences.map(function (analytics) {
            return analytics.userId;
        });
        var me = this;
        var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
            parameterString: JSON.stringify(userIds),
            callback: function (response) {
                me.setState({
                    userUdfFields: JSON.parse(response)
                });
            }
        });
        getUserDefinedFieldsOfUsersOperation.submitRequest();
    },


    render:function () {
        var scoreReportDetailedView = "", notAttemptedParticipantsDisplay = "";
        var me = this;
            var maximumScore = this.props.quizScoreSummaryObject.getMaximumScore();
            var columns = [
                {
                    key: "firstName",
                    name: "Participant Name",
                    cls: "col-sm-4 col-xs-12 break-long-text user-name",
                    sortable: true,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        return (<div>
                            {"{0} {1}".format(data.firstName, data.lastName)}
                        </div>)
                    }
                },
                {
                    key: "score",
                    name: "Score (Max: {0})".format(this.props.quizScoreSummaryObject.getMaximumScore()),
                    cls: "col-sm-4 col-xs-6 break-long-text text-center progressbar-container",
                    sortable: true,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        var scorePercentage = Math.floor((data.score / maximumScore) * 100);
                        var index = me.props.quizScoreSummaryObject.getQuizParticipantMetrics().indexOf(data);
                        var negativeMarkClass = "";
                        if(scorePercentage < 0){
                            negativeMarkClass = "negative-mark";
                        }
                        return (
                            <div className="progressbar-item">
                                <div id={"progressbar_{0}".format(index)} className="progress-bar"
                                     data-value={scorePercentage}></div>
                                <div className={"progressbar-text " + negativeMarkClass}>{"{0}%".format(scorePercentage)} </div>
                            </div>);
                    }
                },
                {
                    key: "timeSpent",
                    name: "Time",
                    cls: "col-sm-2 col-xs-6 break-long-text text-center ",
                    sortable: true,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        var humanizedText = Date.formatToHumanizedText(data.timeSpent / 1000);
                        return (<div>
                            {humanizedText}
                        </div>)
                    }
                },
                {
                    key: "correctQuestionCount",
                    name: "#Right (Total: {0})".format(this.props.quizScoreSummaryObject.getTotalQuestionCount()),
                    cls: "col-sm-2 col-xs-6 break-long-text text-center ",
                    sortable: true,
                    type: Skilltron.model.ColumnType.NUMBER,
                    renderer: function (data) {
                        return (<div>
                            <div className="hidden-sm hidden-md hidden-lg">
                                Count: {data.correctQuestionCount}
                            </div>
                            <div className="hidden-xs">
                                {data.correctQuestionCount}
                            </div>
                        </div>)
                    }
                },
                {
                    key: "completionDate",
                    name: "Completed On",
                    cls: "col-sm-2 col-xs-6 break-long-text text-center ",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        return moment(data.completionDate).format("MMM Do, YYYY");
                    }
                }
            ];

            var columnsForNotAttemptedParticipants = [
                {
                    key: "firstName",
                    name: "Learners who have not submitted",
                    cls: "col-sm-12 col-xs-12 break-long-text user-name",
                    sortable: false,
                    type: Skilltron.model.ColumnType.STRING,
                    renderer: function (data) {
                        return (<div>
                            {"{0} {1}".format(data.firstName, data.lastName)}
                        </div>)
                    }
                }
            ];
            var notAttemptedParticipants = this.props.quizScoreSummaryObject.getNotAttemptedParticipants();
            if(notAttemptedParticipants.length > 0){
                notAttemptedParticipantsDisplay =   <SkilltronUI.util.GridWidget ctrCls="analytics-details"
                                                                                 columns={columnsForNotAttemptedParticipants}
                                                                                 rowsData={notAttemptedParticipants}/>;
            }

            var attemptedParticpants = this.props.quizScoreSummaryObject.getQuizParticipantMetrics();
            var exportExcelButton = "";
            if(!Heuristix.support.isTablet() && (notAttemptedParticipants.length > 0 || attemptedParticpants.length > 0)){
                exportExcelButton = (
                    <div className="button-container hidden-xs">
                        <AppButton  buttonIconCls="icon-download"
                            buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                            disabled={this.state.isDownloading || this.state.userUdfFields.length === 0}
                            clickHandler={this.exportToExcel}/>
                    </div>
                );
            }

        return (
            <div className={"quiz-score-report {0}".format(this.props.ctrCls)}>
                    <div className="overlay-container text-left score-detailed-report">
                        <div className="analytics-details-header text-center">
                            <div className="analytics-details-title">Individual Participant Scores</div>
                            <AppButton clickHandler={this.props.onClose} buttonIconCls="icon-close-delete"
                                       buttonCls="secondary-button overlay-close"/>
                        </div>
                        <div className="analytics-table">
                            <SkilltronUI.util.GridWidget ctrCls="analytics-details" columns={columns}
                                                         rowsData={attemptedParticpants}/>
                            {notAttemptedParticipantsDisplay}
                        </div>
                        {exportExcelButton}
                    </div>
            </div>);
    },
    displayParticipantScoreAsProgress: function () {
        var elements = document.querySelectorAll('.progress-bar');
        for (var i = 0, len = elements.length; i < len; i++) {
            var element = elements[i];
            var value = parseInt(element.getAttribute("data-value"));
            var color = "#33a356";
            if(value < 0){
                color = "red";
            }
            var progressBar = new ProgressBar.Line("#" + element.id, {
                color: color,
                strokeWidth: 10,
                trailColor: "#e2e8e9",
                trailWidth: 10,
                duration: 1500
            });
            var fraction = value / 100;
            progressBar.animate(fraction, {
                duration: 250,
                step: function (state, line) {
                    line.setText("");
                }
            });
        }
    },

    exportToExcel:function(){
        this.setState({isDownloading: true});
        var excelColumns = [{
            fieldName:'nameofLearner',
            fieldDisplayName:'Participant Name'
        },
        {
            fieldName:'userName',
            fieldDisplayName:"User ID"
        },
        {
            fieldName:'status',
            fieldDisplayName:"Status"
        },
        {
            fieldName:'score',
            fieldDisplayName: "Score (Max: {0})".format(this.props.quizScoreSummaryObject.getMaximumScore())
        },
        {
            fieldName:'timeSpend',
            fieldDisplayName:"Time"
        },
        {
            fieldName:'correctQuestionCount',
            fieldDisplayName:"#Right (Total: {0})".format(this.props.quizScoreSummaryObject.getTotalQuestionCount())
        },
        {
            fieldName:'completionDate',
            fieldDisplayName:"Completed On"
        }];


        this.getUdfColumns().forEach(function (udfColumn) {
            excelColumns.push({fieldName: udfColumn, fieldDisplayName: udfColumn.replace("_", " ").toUpperCase()});
        });

        var attemptedParticpants = this.props.quizScoreSummaryObject.getQuizParticipantMetrics();
        var maximumScore = this.props.quizScoreSummaryObject.getMaximumScore();
        var data = [];
        attemptedParticpants.forEach(function(learner){
            var dataItem = {
                learnerId:learner.userId,
                userName:learner.userName,
                nameofLearner:"{0} {1}".format(learner.firstName, learner.lastName),
                status:"Completed",
                score:"{0}%".format(Math.floor((learner.score / maximumScore) * 100)),
                timeSpend:Date.formatToTimeString(learner.timeSpent),
                correctQuestionCount:learner.correctQuestionCount,
                completionDate: moment(learner.completionDate).format("MMM Do, YYYY")
            };
            data.push(dataItem);
        });
        var notAttemptedParticipants = this.props.quizScoreSummaryObject.getNotAttemptedParticipants();
        notAttemptedParticipants.forEach(function(learner){
            var dataItem = {
                nameofLearner:"{0} {1}".format(learner.firstName, learner.lastName),
                userName:learner.userName,
                status:"Not Started"
            };
            data.push(dataItem);
        });

        if (data.length <= 0) {
            console.log("zero rows available");
            return;
        }
        else {
            data.forEach(function (record) {
                var userUdfFields = this.state.userUdfFields.find(function (udfField) {
                    return parseInt(udfField.userId) === record.learnerId;
                });
                if (userUdfFields) {
                    userUdfFields.userDefinedFields.forEach(function (validUdfField) {
                        record[validUdfField.fieldName] = validUdfField.fieldValue;
                    });
                }
            }, this);
        }

        var activityAnalytics = {
            excelFields:excelColumns,
            data:data,
            workSheetName:"ActivityLevelAnalytics"
        };
        var me = this;
        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString:(JSON.stringify(activityAnalytics)),
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}.xlsx".format("ActivityLevelAnalytics", moment().format('MM-DD-YYYY HH:MM'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },

    getUdfColumns: function () {
        var udfObject = this.state.userUdfFields[0];
        return udfObject.userDefinedFields.map(function (udfValue) {
            return udfValue.fieldName;
        });
    }

});
