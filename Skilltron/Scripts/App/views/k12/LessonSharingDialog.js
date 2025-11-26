Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");


// Batch.PermissionType = {
//     OWNER:0,
//     EDIT: 1,
//     VIEW: 2
// };

SkilltronUI.view.LessonSharingDialog = React.createClass({
    propTypes: {
        batches: React.PropTypes.array,
        onSave: React.PropTypes.func,
        onClose: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            batches: [],
            onSave: Utils.emptyFn,
            onClose: Utils.emptyFn
        };
    },

    getInitialState: function () {
        var tempBatches = [];
        this.props.batches.forEach(function(batchItem){
            tempBatches.push(Utils.extend({},batchItem));
        });
        return {
            batches:tempBatches
        };
    },

    render: function () {
        /*
        var optionsItems = [];
        optionsItems.push({value: "editPermission", displayValue: "Edit", iconCls: "icon-edit"});
        optionsItems.push({value: "viewPermission", displayValue: "View", iconCls: "icon-view2"});

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text text-uppercase">{dropdownItem.displayValue}</div>
                </div>);
        };
        */

        var toRenderBatches = [];
        this.state.batches.forEach(function (batch, i) {
            var key = "share-batch-{0}-{1}".format(batch.batchId, batch.isShared ? "1" : "0");
            var teacherDetails = [];
            batch.deliveredBy.forEach(function (user) {
                teacherDetails.push(user);
            });

            toRenderBatches.push(
                <div key={key} className="lesson-sharing-element">
                    <div className="batch-left-pane">
                        <SkilltronUI.util.Checkbox checked={batch.isShared} data={batch.batchId}
                                                   onCheckboxChange={this.announceBatchChange}/>
                        <div className="batch-details-container">
                            <div className="batch-header">
                                {batch.batchName}
                            </div>
                            <div className="batch-teacher-details">
                                Delivered by: {teacherDetails.join(", ")}
                            </div>
                        </div>
                    </div>
                    {
                    /*
                    <SkilltronUI.util.Dropdown defaultItemIndex={batch.batchPermission}
                                               key={new Date().valueOf()}
                                               valueRenderFunction={optionRenderer}
                                               onSelect={this.triggerPermissionManipulationOption}
                                               data={batch.batchId}
                                               items={optionsItems}/>
                    */
                    }
                </div>
            );
    }, this);

        return (
            <div className="lesson-sharing-container">
                <div className="lesson-sharing-header text-uppercase">
                    <AppIcon iconCls="icon-share"/>
                    {S.getLocaleText("lessonPlanningView.lessonDetails.lessonSharing.heading")}
                </div>
                <div className="lesson-sharing-rows">
                    {toRenderBatches}
                </div>
                <div className="button-container">
                    <AppButton buttonIconCls="icon-wrong" buttonLabel="common.cancelButton"
                               buttonCls="secondary-button text-uppercase"
                               clickHandler={this.props.onClose}/>
                    <AppButton buttonIconCls="icon-correct" buttonLabel="common.okayButton"
                                disabled={!this.isAnyBatchSelectionChanged()}
                                buttonData={this.state.batches}
                               buttonCls="action text-uppercase"
                               clickHandler={this.props.onSave}/>
                </div>
            </div>);
    },

    isAnyBatchSelectionChanged: function(){
        var shareBatches = this.state.batches;
        var isChanged = false;

        for (var i = 0; i < this.props.batches.length; i++) {
            var originalBatch = this.props.batches[i];
            var localBatchItem = shareBatches.find(function(batchItem){
                return batchItem.batchId === originalBatch.batchId;
            });
            if(localBatchItem.isShared !== originalBatch.isShared){
                isChanged = true;
                break;
            }
        }
        return isChanged;
    },

    announceBatchChange: function (checked, e, batchId) {

        var shareBatches = this.state.batches;
        var batchShareToUpdate = shareBatches.find(function (batchItem) {
            return batchItem.batchId === batchId;
        });
        batchShareToUpdate.isShared = !checked;
        this.setState({
            batches: shareBatches
        });
    }
    /*
    triggerPermissionManipulationOption: function (selectedOption, batchId) {
        var shareBatches = this.state.batches;
        var batchShareToUpdate = shareBatches.find(function (batchItem) {
            return batchItem.batchId === batchId;
        });

        switch (selectedOption.value) {
            // case "ownerPermission":
            //     batchShareToUpdate.batchPermission = 0;
            //     break;
            case "editPermission":
                batchShareToUpdate.batchPermission = 0;
                break;
            case "viewPermission":
                batchShareToUpdate.batchPermission = 1;
                break;
            default:

        }
        this.setState({
            batches: shareBatches
        });
    }
*/
});
