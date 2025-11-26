Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.ActivityLaunchView = React.createClass({
    propTypes: {
        launchIdentifierObject: React.PropTypes.object.isRequired,
        onCancel: React.PropTypes.func,
        dueDateForActivityLaunch: React.PropTypes.object,
        availableFromDate: React.PropTypes.object,
        onActivityLaunched: React.PropTypes.func,
        batchCollection: React.PropTypes.array,
        isResetOperation: React.PropTypes.bool,
        courseData:React.PropTypes.any,
        lessonId:React.PropTypes.number,
        isLessonLevelLaunch: React.PropTypes.bool,
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            batchCollection: [],
            courseData:{},
            dueDateForActivityLaunch: null,
            availableFromDate: null,
            isResetOperation: false,
            lessonId:0,
            isLessonLevelLaunch: false,
            user:{}
        };
    },

    getInitialState: function () {
        return {
            dueDateForActivityLaunch: this.props.dueDateForActivityLaunch,
            availableFromDate: this.props.availableFromDate,
            batchCollection: [].concat(this.props.batchCollection)
        };
    },

    componentDidMount: function () {
        var me = this;
        if (this.props.isLessonLevelLaunch && this.state.batchCollection.length <= 0) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: "Sorry! You are not assigned to any batch, for launch home activities under this lesson.",
                okButtonClickHandler: this.props.onCancel
            });
        } else {
            setTimeout(function () {
                var pickerInstance = me.refs.datepicker.getPickerInstance();
                if (pickerInstance) {
                    pickerInstance.show();
                }
                var pickerInstance1 = me.refs.datepicker1.getPickerInstance();
                if (pickerInstance1) {
                    pickerInstance1.show();
                }
            }, 100);
        }

    },

    render: function () {
        if (this.props.isLessonLevelLaunch && this.state.batchCollection.length <= 0) {
            console.log("user does not have rights to deliver lesson (designer)");
            return (
                <div/>
            );
        }

        var saveOperation = (!this.props.isLessonLevelLaunch) ? this.proceedToLaunchActivity : this.proceedToLaunchActivitiesUnderLesson;
        var headerLabel = "Launch Activity";
        if (this.props.isLessonLevelLaunch) {
            headerLabel = "Launch Home Activities under {0}".format(this.props.launchIdentifierObject.lessonName);
        }
        var me = this;


        return (
            <div className={"{0} datepicker-view data-input-form".format(this.props.ctrCls)}>
                <div className="datepicker-wrapper">
                    <div className="datepicker-header-container">
                        <AppIcon iconCls="icon-activities"/>
                        <div
                            className="heading-text summary-text text-uppercase">{headerLabel}</div>
                    </div>
                    {this.displayBatches()}
                    <div className="container input-item">
                        <div>
                            <div className="input-label-item">Available From</div>
                            <SkilltronUI.util.DateTimePicker onDateChange={this.setAvailableFromDate}
                                                             initialValue={this.state.availableFromDate}
                                                             placeholder="Always available"
                                                             maxDateValue={this.state.dueDateForActivityLaunch}
                                                             isClearable={true}
                                                             timeInterval={300} // Interval can be passed as seconds only                                                             
                                                             onClear={function () {
                                                                 me.setAvailableFromDate(null)
                                                             }}
                                                             ctrCls="due-date-picker"
                                                             ref="datepicker1"/>
                        </div>
                        <div>
                            <div className="input-label-item">Due by</div>
                            <SkilltronUI.util.DateTimePicker onDateChange={this.setDueDateForActivityLaunch}
                                                             initialValue={this.state.dueDateForActivityLaunch}
                                                             isClearable={true}
                                                             timeInterval={300} // Interval can be passed as seconds only
                                                             minDateValue={this.state.availableFromDate}
                                                             placeholder="No due date applicable"
                                                             onClear={function () {
                                                                 me.setDueDateForActivityLaunch(null)
                                                             }}
                                                             ctrCls="due-date-picker"
                                                             ref="datepicker"/>
                        </div>
                    </div>

                    <div>
                        <AppButton buttonIconCls="icon-wrong" buttonLabel="common.cancelButton"
                                   buttonCls="secondary-button text-uppercase"
                                   clickHandler={this.props.onCancel}/>
                        <AppButton buttonIconCls="icon-correct" buttonLabel="common.okayButton"
                                   disabled={!this.isUserSelectedBatch()}
                                   buttonCls="action text-uppercase"
                                   clickHandler={saveOperation}/>
                    </div>
                </div>
            </div>
        );
    },

    setAvailableFromDate: function (inputDate) {
        this.setState({
            availableFromDate: inputDate
        });
    },

    proceedToLaunchActivitiesUnderLesson: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.launchActivityInProgress")});

        var me = this, selectedBatchIds = [];
        this.state.batchCollection.forEach(function (batch) {
            if (batch.isSelected) {
                selectedBatchIds.push(batch.batchId);
            }
        });
        var dataToSend = {
            selectedBatchIds: selectedBatchIds,
            lessonId: this.props.launchIdentifierObject.lessonId,
            dueDateForActivityLaunch: moment(this.state.dueDateForActivityLaunch),
            availableFromDate: moment(this.state.availableFromDate)
        };
        var launchActivity = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/launchAllActivitiesUnderLesson"),
            parameterString: JSON.stringify(dataToSend),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var launchedActivityInfo = JSON.parse(responseText);
                me.props.onActivityLaunched(dataToSend.dueDateForActivityLaunch, dataToSend.availableFromDate, launchedActivityInfo);

            }
        });
        launchActivity.submitRequest();
    },

    proceedToLaunchActivity: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.launchActivityInProgress")});

        var me = this,
            batchId = this.props.launchIdentifierObject.batchId,
            planItemId = this.props.launchIdentifierObject.topicItem.planItemId;

        var dataToSend = {
            batchId: batchId,
            planItemId: planItemId,
            activityId: this.props.launchIdentifierObject.topicItem.topicItemId,
            dueDateForActivityLaunch: moment(this.state.dueDateForActivityLaunch),
            availableFromDate: moment(this.state.availableFromDate)
        };
        var serviceMethod = "api/lessonplanning/launchActivity";
        if (this.props.isResetOperation) {
            serviceMethod = "api/lessonplanning/resetLaunchedActivityDates";
        }
        var launchActivity = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(serviceMethod),
            parameterString: JSON.stringify(dataToSend),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.checkAndSendLaunchMessageToBatch(batchId);
                me.props.onActivityLaunched(me.state.dueDateForActivityLaunch, me.state.availableFromDate);

            }
        });
        launchActivity.submitRequest();
    },
    checkAndSendLaunchMessageToBatch:function (batchId) {
        if(!this.props.isResetOperation && this.props.user.toOpenLiveClassInIframe()){
            Skilltron.app.LiveSessionsHelper.sendMessagetoBatch(batchId, {launchActivity:true,lessonId:this.props.lessonId,courseData:this.props.courseData,launchIdentifier: this.props.launchIdentifierObject, metaData:this.props.launchIdentifierObject.topicItem.topicItemObject.getActivityTypeDisplayMeta()});
        }
    },
    setDueDateForActivityLaunch: function (inputDate) {
        this.setState({
            dueDateForActivityLaunch: inputDate
        });
    },

    displayBatches: function () {
        if (this.state.batchCollection.length <= 0) {
            return "";
        }
        var batchOption = [], selectedBatches = [];
        this.state.batchCollection.forEach(function (batch) {
            batch.label = batch.batchName;
            batch.value = batch.batchId;
            batchOption.push(batch);
            if (batch.isSelected) {
                selectedBatches.push(batch);
            }
        });
        return (
            <div className="batch-selection-container input-item">
                <div className="batch-label">
                    <div className="input-label-item">Batches</div>
                    <SkilltronUI.util.RequiredField/>
                </div>
                <SelectControl className="batch-selector"
                               placeholder="Select Batches"
                               multi={true}
                               backspaceToRemoveMessage=""
                               value={selectedBatches}
                               options={batchOption}
                               onChange={this.handleBatchSelection}/>
            </div>
        );
    },

    handleBatchSelection: function (value) {
        if (value) {
            var selectedBatchIds = value.map(function (item) {
                return item.batchId;
            });
            this.state.batchCollection.forEach(function (batch) {
                batch.isSelected = selectedBatchIds.contains(batch.batchId);
            });
        } else {
            this.state.batchCollection.forEach(function (batch) {
                batch.isSelected = false;
            });
        }
        this.setState({batchCollection: this.state.batchCollection});
    },

    isUserSelectedBatch: function () {
        if (!this.props.isLessonLevelLaunch) {
            return true;
        }
        var selectedBatchCollection = this.state.batchCollection.filter(function (batch) {
            return batch.isSelected;
        });
        return (selectedBatchCollection.length > 0);
    }


});
