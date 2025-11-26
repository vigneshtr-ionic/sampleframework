Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.gradebook");

SkilltronUI.view.gradebook.StudentSelectionView = React.createClass({

    propTypes: {
        gradebook: React.PropTypes.object,
        batchCollection: React.PropTypes.array,
        courseId: React.PropTypes.number,
        onGradebookParameterChange: React.PropTypes.func,
        onSaveGradebook: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            batchCollection: [],
            onSaveGradebook: Utils.emptyFn
        };
    },

    render: function () {
        return (
            <div className="search-widget fill-score-view batch-selection ">
                <div className="batch-selection-container data-input-form col-md-offset-3 col-md-6 ">
                    <div className="text-center form-heading">
                        {S.getLocaleText("gradebookView.defineYourGradeBookLabel")}
                    </div>
                    <div className="input-item">
                        <div className="input-label-item">{S.getLocaleText("gradebookView.gradeBookNameLabel")}</div>
                        <SkilltronUI.util.ExpandingTextArea
                            onChange={this.textChange}
                            ctrCls=""
                            value={this.props.gradebook.name}
                            maxCharacter={200}
                            focused={true}/>
                    </div>
                    <div className="input-item">
                        <div className="input-label-item">{S.getLocaleText("gradebookView.batchesCovered")}</div>
                        {this.renderBatchDropdown()}
                    </div>
                </div>
                <div className="button-ctr col-md-offset-3 col-md-6">
                    <AppButton buttonLabel="common.saveButton"
                               clickHandler={this.saveGradebook}
                               buttonCls="save-gradebook action"
                               buttonIconCls="icon-save"/>
                </div>
            </div>
        );
    },

    renderBatchDropdown: function () {
        var optionsItems = this.props.batchCollection.map(function (batchItem) {
            return {
                label: batchItem.batchName,
                value: batchItem.batchId
            };
        });
        var selectedBatches = this.props.gradebook.applicableBatches.map(function (batchItem) {
            return {
                label: batchItem.batchName,
                value: batchItem.batchId
            };
        });

        return (
            <SelectControl
                value={selectedBatches}
                multi={true}
                backspaceToRemoveMessage=""
                onChange={this.triggerBatchesManipulationOption}
                options={optionsItems}/>
        );
    },

    triggerBatchesManipulationOption: function (selectedBatchCollection) {
        var updatedBatchCollection = []
        if (selectedBatchCollection) {
            updatedBatchCollection = selectedBatchCollection.map(function (batchItem) {
                return {
                    batchId: batchItem.value,
                    batchName: batchItem.label
                };
            });
        }
        this.props.gradebook.updateBatches(updatedBatchCollection);
        this.props.onGradebookParameterChange();
    },

    textChange: function (text) {
        this.props.gradebook.setTitle(text);
        this.props.onGradebookParameterChange();
    },

    saveGradebook: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("gradebookView.creatingNewGradeBookMsg")
        });

        var toSave = {
            courseId: this.props.courseId,
            name: this.props.gradebook.name,
            gradeBookId: this.props.gradebook.gradebookId,
            batches: this.props.gradebook.applicableBatches.map(function (batchItem) {
                return {batchId: batchItem.batchId};
            })
        };
        var me = this;
        var saveGradebookOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/createGradebook"),
            parameterString: JSON.stringify(toSave),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var gradebookId = JSON.parse(responseText);
                me.props.onSaveGradebook();
                me.props.gradebook.setGradebookId(gradebookId);
            }
        });

        saveGradebookOperation.submitRequest();

    }

});
