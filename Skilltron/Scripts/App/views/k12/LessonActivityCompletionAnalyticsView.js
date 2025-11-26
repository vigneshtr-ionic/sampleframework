Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.LessonActivityCompletionAnalyticsView = React.createClass({
    propTypes: {
        completedUsers:React.PropTypes.array,
        inProgressUsers:React.PropTypes.array,
        activityId:React.PropTypes.number,
        activityType:React.PropTypes.number,
        remainingUsers:React.PropTypes.array,
        activityVolume:React.PropTypes.number,
        activityInfo:React.PropTypes.object,
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            completedUsers:[],
            inProgressUsers:[],
            remainingUsers:[],
            activityVolume:0,
            activityInfo:{}
        };
    },

    getInitialState: function () {
        return {
            isDownloading:false,
            userUdfFields:[],
            mergedActivityData: this.props.completedUsers.concat(this.props.inProgressUsers, this.props.remainingUsers),
            completedActivityData: []
        };
    },

    componentDidMount:function () {
        this.getUserDefinedFieldsOfUsers();
    },

    componentWillMount: function () {
        var me = this;
        var analyticsData = this.state.mergedActivityData;
        this.setState({
            completedActivityData: analyticsData.map(function(data){
                var isAssignmentActivity = me.isAssignmentActivity();
                var durationInMin = me.getDuration(data);
                var isGradedAssignmentActivity = me.isGradedAssignmentActivity();
                var gradeValue = "", lastViewedDate;

                if(!isAssignmentActivity){
                    lastViewedDate = data.lastViewedDate === null ? "-" : moment(data.lastViewedDate).format("MMM Do, YYYY [at] H:mm");
                }

                if(isGradedAssignmentActivity){
                    var userMetaData = data.detailedAnalytics[0],totalGrade = 0;
                    data.detailedAnalytics.forEach(function(userQuestionGrade){
                        if(userQuestionGrade.length >  0){
                            var gradeObj = JSON.parse(userQuestionGrade);
                            if(gradeObj.grade){
                                totalGrade += parseFloat(gradeObj.grade);
                            }
                        }
                    })
                    var userGrade = (userMetaData.length > 0)?totalGrade:"Not Graded";
                    gradeValue = (<div className={splitClassName}>{userGrade}</div>);
                }

                var isInProgress = me.props.inProgressUsers.filter(function(inprogressdata){
                    return inprogressdata.participantId === data.participantId
                });

                data["participantId"] = data.participantId;
                data["nameofthestudent"] = data.participantDisplayName;
                data["completedon"] = data.completionDate === null ? 0 : data.completionDate;
                data["watchedduration"] = durationInMin;
                data["lastviewedon"] = data.lastViewedDate;
                data["gradeDisplay"] = gradeValue;
                data["isInProgress"] = isInProgress;

            })
        });
    },

    getUserDefinedFieldsOfUsers: function () {
        var userIds = [];
        this.state.mergedActivityData.forEach(function (analytics) {
            userIds.push(analytics.participantId)
        });

        var me = this;
        var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
            parameterString: JSON.stringify(userIds),
            callback: function (response) {
                me.setState({
                    userUdfFields: JSON.parse(response)
                }   );
            }
        });
        getUserDefinedFieldsOfUsersOperation.submitRequest();
    },


    render: function () {
        var exportExcelButton = "";
        if(!Heuristix.support.isTablet() && this.state.mergedActivityData.length > 0){
            exportExcelButton = (
                <div className="hidden-xs">
                    <AppButton  buttonIconCls="icon-download"
                                buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                                disabled={this.state.isDownloading || this.state.userUdfFields.length === 0}
                                clickHandler={this.exportToExcel}/>
                </div>
            );
        }
        return (<SkilltronUI.util.SearchWidget
            key={"Video_Completed_Analytics"}
            nonSelectable={true}
            columns={this.getcolumnData()}
            rowsData={this.state.mergedActivityData}
            identifierColumn="participantId"
            ctrCls={"col-xs-12"}
            editable={false}
            deletable={false}
            searchable={false}
            needHorizontalScroll={true}
            hideBottomButtons={true}
            pageSize={50}
            isPagingNeeded={true}
            includeUseButttonInMyChildren={false}>
                {exportExcelButton}
            </SkilltronUI.util.SearchWidget>
            );
    },

    getcolumnData: function () {
        var me = this;
        var isYoutubeActivity = me.isYoutubeActivity();
        var isVideoActivity = me.isVideoActivity();
        var isGradedAssignmentActivity = me.isGradedAssignmentActivity();
        var timeSpentDisplay = "",viewLabel = "";

        var mainTableColumns = [
            {
                key: "nameofthestudent",
                name: me.props.user.isK12Segment() ?
                    S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.studentNameHeading") :
                    S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.learnerNameHeading"),
                cls: "col-sm-4 col-xs-4 row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            },
            {
                key: "completedon",
                name: S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.completedOnHeading"),
                cls: "col-sm-4 col-xs-4 row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.COMPLETION_INDICATOR,
                assessCompletionStatus: function (data) {
                    if (data.hasCompleted && data.completionDate) {
                        return 1;
                    }
                    else if (data.isInProgress.length > 0) {
                        return -1;
                    }
                    else {
                        return 0;
                    }
                }
            },
            {
                key: "watchedduration",
                name: "Watched Duration",
                cls: "col-sm-4 col-xs-4 row-padding number-expanded-column",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.NUMBER,
                renderer: function(data) {
                    if(data.detailedAnalytics.length === 1){
                        viewLabel = S.getLocaleText("common.view");
                    }else{
                        viewLabel = S.getLocaleText("common.views");
                    }
                    if(isVideoActivity){
                        timeSpentDisplay = data.detailedAnalytics.length === 0 ? "" : " (over {1} {2})".format(data.detailedAnalytics.length, viewLabel);
                    }else if(isYoutubeActivity){
                        timeSpentDisplay = data.detailedAnalytics.length === 0 ? "" : "{0} {1}".format(data.detailedAnalytics.length,viewLabel);
                    }
                    var label = Date.formatToHumanizedText(data.watchedduration*me.props.activityVolume/100);
                    return (data.watchedduration === 0 && data.detailedAnalytics.length === 0) ? "-" : (<div>{label} {timeSpentDisplay}</div>);
                }
            },
            {
                key: "lastviewedon",
                name: "Last Viewed On",
                cls: "col-sm-4 col-xs-4 row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.DATE_TIME,
                renderer: function (data) {
                    var lastViewedDate = data.lastViewedDate === null ? "-" : moment(data.lastViewedDate).format("MMM Do, YYYY [at] H:mm");
                    return lastViewedDate;
                }
            }
        ];

        var gradeColumn = [
            {
                key: "gradeDisplay",
                name: "Graded (on scale of {0})".format(me.getAssignmentGrade()),
                cls: "col-sm-4 col-xs-4 row-padding",
                sortable: false,
                searchable: false,
                filterable: false,
                type: Skilltron.model.ColumnType.STRING
            }
        ];

        return isGradedAssignmentActivity ? mainTableColumns.concat(gradeColumn) : mainTableColumns;
    },

    isYoutubeActivity:function(){
        return (this.props.activityType === Skilltron.model.Activity.ActivityTypes.YOUTUBE_VIDEO);
    },

    isVideoActivity:function() {
        return (this.props.activityType === Skilltron.model.Activity.ActivityTypes.VIDEO);
    },

    isGradedAssignmentActivity:function(){
        return (this.props.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT && this.props.activityInfo.allowGrading);
    },

    isAssignmentActivity:function(){
        return (this.props.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT);
    },

    getAssignmentGrade:function(){
        var maxPoint = 0;
        if(this.props.activityInfo.grades){
            // assignment activity containing maxpoint info in grades array (updated data structure to support multiple questions)
            this.props.activityInfo.grades.forEach(function(item){
                maxPoint += parseFloat(item.maxPoint);
            });
        }else if(this.props.activityInfo.maxPoints){
            // assignment activity containing maxpoint info in maxPoints variable (outdated/previous data structure containing single questions)
            return parseFloat(this.props.activityInfo.maxPoints);
        }
        return maxPoint;
    },

    getDuration:function(user){
        var usageAnalytics = [];
        user.detailedAnalytics.forEach(function(data){
            if (data && data.length > 0) {
                usageAnalytics.push(JSON.parse(data));
            }
        });
        var videoInfo = new Skilltron.activity.model.ActivityPlaybackUsageAnalyticsModel({playbackDuration:this.props.activityVolume*1000,previousUsageAnalytics:usageAnalytics});
        var durationInPercent = videoInfo.getUsageCompletionPercentage(true);
        return durationInPercent;
    },

    getDurationInText:function(user){
        var usageAnalytics = [];
        user.detailedAnalytics.forEach(function(data){
            if (data && data.length > 0) {
                usageAnalytics.push(JSON.parse(data));
            }
        });
        var videoInfo = new Skilltron.activity.model.ActivityPlaybackUsageAnalyticsModel({playbackDuration:this.props.activityVolume*1000,previousUsageAnalytics:usageAnalytics});
        var durationInPercent = videoInfo.getUsageCompletionPercentage(true);
        var label = Date.formatToTimeString(durationInPercent*this.props.activityVolume/100*1000);
        return label;
    },

    exportToExcel:function(){
        this.setState({isDownloading: true});
        var excelColumns = [{
            fieldName:'nameofLearner',
            fieldDisplayName:this.props.user.isK12Segment() ?
                S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.studentNameHeading") :
                S.getLocaleText("lessonPlanningView.activityCompletionAnalytics.learnerNameHeading")
        },
        {
            fieldName:'userName',
            fieldDisplayName:"User Id"
        },
        {
            fieldName:'status',
            fieldDisplayName:"Status"
        }];

        var isYoutubeActivity = this.isYoutubeActivity();
        var isVideoActivity = this.isVideoActivity();
        var isGradedAssignmentActivity = this.isGradedAssignmentActivity();
        var isAssignmentActivity = this.isAssignmentActivity();

        excelColumns.push({
            fieldName:'submittedOn',
            fieldDisplayName:(isAssignmentActivity)?'Submitted On':'Completed On'
        });

        if(isVideoActivity){
            excelColumns.push({
                fieldName:'watchedDuration',
                fieldDisplayName:'Watched Duration'
            });

        }else if(isYoutubeActivity){
            excelColumns.push({
                fieldName:'viewCount',
                fieldDisplayName:'View count'
            });
        }

        if(!isAssignmentActivity){
            excelColumns.push({
                fieldName:'lastViewedOn',
                fieldDisplayName:'Last Viewed on'
            });
        }
        if(isGradedAssignmentActivity){
            excelColumns.push({
                fieldName:'grade',
                fieldDisplayName:"Graded (on scale of {0})".format(this.getAssignmentGrade())
            });
        }

        this.getUdfColumns().forEach(function (udfColumn) {
            excelColumns.push({fieldName: udfColumn, fieldDisplayName: udfColumn.replace("_", " ").toUpperCase()});
        });

        var data = [];
        this.props.completedUsers.forEach(function (completedUser) {
            var durationInMin = "",viewLabel="";
            if(completedUser.detailedAnalytics.length === 1){
                viewLabel = S.getLocaleText("common.view");
            }else{
                viewLabel = S.getLocaleText("common.views");
            }
            if(isVideoActivity){
                durationInMin = this.getDurationInText(completedUser);
            }

            var dataItem = {
                userId : completedUser.participantId,
                userName: completedUser.participantUniqueName,
                nameofLearner:completedUser.participantDisplayName,
                status:"Completed",
                submittedOn:moment(completedUser.completionDate).format("MMM Do, YYYY"),
                watchedDuration: durationInMin + " (over {0} {1})".format(completedUser.detailedAnalytics.length,viewLabel),
                viewCount:"{0} {1}".format(completedUser.detailedAnalytics.length,viewLabel),
                lastViewedOn:(!isAssignmentActivity)?moment(completedUser.lastViewedDate).format("MMM Do, YYYY"):"",
                grade:(completedUser.detailedAnalytics[0].length > 0)?JSON.parse(completedUser.detailedAnalytics[0]).grade:"Not Graded"
            };
            data.push(dataItem);
        }, this);

        this.props.inProgressUsers.forEach(function (user) {
            var durationInMin = "",viewLabel = "";
            if(isVideoActivity){
                durationInMin = this.getDurationInText(user);
            }
            if(user.detailedAnalytics.length === 1){
                viewLabel = S.getLocaleText("common.view");
            }else{
                viewLabel = S.getLocaleText("common.views");
            }
            var dataItem = {
                nameofLearner:user.participantDisplayName,
                userId : user.participantId,
                userName: user.participantUniqueName,
                status:"In Progress",
                watchedDuration: durationInMin + " (over {0} {1})".format(user.detailedAnalytics.length,viewLabel),
                viewCount:"{0} {1}".format(user.detailedAnalytics.length,viewLabel),
                lastViewedOn:(!isAssignmentActivity)?moment(user.lastViewedDate).format("MMM Do, YYYY"):"",
            };
            data.push(dataItem);
        },this);

        this.props.remainingUsers.forEach(function (user) {
            var dataItem = {
                nameofLearner:user.participantDisplayName,
                userId : user.participantId,
                userName: user.participantUniqueName,
                status:"Not Started"
            };
            data.push(dataItem);
        });
        // safe check
        if(data.length <= 0){
            console.log("zero rows available");
            this.setState({isDownloading: false});
            return;
        }else{
            data.forEach(function (record) {
                var userUdfFields = this.state.userUdfFields.find(function (udfField) {
                    return parseInt(udfField.userId) === record.userId;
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
