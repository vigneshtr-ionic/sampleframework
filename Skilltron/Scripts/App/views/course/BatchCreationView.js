Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.courses");

SkilltronUI.view.courses.BatchCreationView = React.createClass({
    propTypes: {
        courseId: React.PropTypes.number.isRequired,
        onCreate: React.PropTypes.func,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onCreate: Utils.emptyFn,
            onCancel: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            batchName: "",
            batchEndDate:null,
            viewMode: 1 //1. create batch 2. add teachers 3. add student.
        };
    },

    render: function () {
        var me = this;
        return (
            <div className="col-xs-12 col-lg-offset-2 col-lg-8 data-input-form batch-details-input-form">
                <div className="text-center form-heading">
                    {S.getLocaleText("courseManagementView.batchCreation.heading")}
                </div>
                <div className="input-item">
                    <div className="half-width">
                        <SkilltronUI.util.ExpandingTextArea rows="1"
                                                            labelItem={S.getLocaleText("courseManagementView.batchCreation.batchNameField")}
                                                            placeholder={S.getLocaleText("courseManagementView.batchCreation.batchNamePlaceHolder")}
                                                            ctrCls="input-item" onChange={this.onNameChange}
                                                            isRequired={true} value={this.state.batchName}/>
                        </div>
                    <div className="half-width batch-end-date-with-clear">
                        <div className="input-label-item">{S.getLocaleText("courseManagementView.batchCreation.batchEndDateField")}</div>
                        <SkilltronUI.util.DateTimePicker ctrCls="input-item batch-end-date" isRequired={false}
                                                         disallowPastDateSelection={true} autoClose={true}
                                                         placeholder={S.getLocaleText("courseManagementView.batchCreation.batchEndDatePlaceHolder")}
                                                         initialValue={this.state.batchEndDate}
                                                         includeTimeSelection={false}
                                                         isClearable={true}
                                                         onClear={function () {
                                                             me.setScheduledDate(null)
                                                         }}
                                                         onDateChange={this.setScheduledDate}/>
                 	</div>
                </div>
                <div className="button-container text-center">
                    <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button"
                               buttonIconCls="icon-close-delete"
                               clickHandler={this.props.onCancel}/>
                    <AppButton buttonLabel="common.createButton" buttonCls="action"
                                buttonIconCls="icon-add"
                                clickHandler={this.createBatch} disabled={!this.canCreateBatch()}/>
                </div>
            </div>);
    },

    setScheduledDate: function (value) {
        this.setState({
            batchEndDate: value
        });
    },

    onNameChange: function (newText) {
        this.setState({
            batchName: newText
        });
    },

    canCreateBatch: function () {
        return this.state.batchName.length > 0;
    },

    createBatch: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("courseManagementView.batches.creationInProgress").format(this.state.batchName)
        });

        var batchCreationRequest = {
            courseId: this.props.courseId,
            batchName: this.state.batchName,
            batchEndDate:(this.state.batchEndDate === null)?null: moment(this.state.batchEndDate)
        };

        var me = this;
        var batchCreation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/saveBatch"),
            parameterString: JSON.stringify(batchCreationRequest),
            callback: function (data) {
                var newBatchId = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                batchCreationRequest.batchId = newBatchId;
                me.props.onCreate(batchCreationRequest);
            }
        });
        batchCreation.submitRequest();
    }

});
