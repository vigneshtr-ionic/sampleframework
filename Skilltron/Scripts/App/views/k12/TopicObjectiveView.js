Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.TopicObjectiveView = React.createClass({

    propTypes: {
        objectiveItem:React.PropTypes.object.isRequired,
        onDelete:React.PropTypes.func,
        isClickable:React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onDelete:Utils.emptyFn,
            isClickable:false
        };
    },

    getInitialState: function () {
        return {
            objectiveDescription: this.props.objectiveItem.objectiveDescription,
            isDeleteConfirmationShown:false,
            viewState:0 // 0 preview State, 1 options enabled, 2 edit mode enabled
        };
    },



    render: function () {
        var objectiveTitle = "",buttonContainer = "";
        if(this.state.viewState !== 2){
            objectiveTitle = (<div className="summary-text">{this.props.objectiveItem.objectiveDescription}</div>);
        }else{
            objectiveTitle = (
                <div className="add-objective-view topic-objective-edit-mode">
                    <SkilltronUI.util.ExpandingTextArea
                    value={this.props.objectiveItem.objectiveDescription}
                    onChange={this.textChange}
                    focused={true}/>
                    <AppButton buttonIconCls="icon-correct" clickHandler={this.triggerOkay}/>
                    <AppButton buttonIconCls="icon-wrong" clickHandler={this.triggerCancellation}/>
                </div>
            );
        }
        var isInOptionsMode = (this.state.viewState === 1);
        if(isInOptionsMode){
            buttonContainer = (
                <div className="button-container">
                    <AppButton buttonIconCls="icon-edit"  clickHandler={this.editObjectiveDescription}/>
                    <AppButton buttonIconCls="icon-trash" clickHandler={this.displayDeletePopup}/>
                </div>
            );
        }
        var ctrCls = "objective-item {0} {1}".format(this.props.isClickable?"clickable": "",(isInOptionsMode)?"options-enabled":"");
        return(
            <li>
                <div onClick={this.props.isClickable ? this.toggleOptions: Utils.emptyFn} className={ctrCls}>
                    {objectiveTitle}
                    {buttonContainer}
                    {this.displayDeleteConfirmation()}
                </div>
            </li>
        )
    },
    displayDeletePopup: function(e){
        e.stopPropagation();
        this.setState({isDeleteConfirmationShown:true});
    },
    toggleOptions:function(){
        var updatedViewState = (this.state.viewState === 1)?0:1
        this.setState({viewState:updatedViewState});
    },
    editObjectiveDescription:function(e){
        e.stopPropagation();
        this.setState({viewState:2});
    },

    textChange:function(userInput){
        this.setState({objectiveDescription:userInput});
    },
    triggerOkay:function(e){
        e.stopPropagation();
        if(this.state.objectiveDescription === "" || this.state.objectiveDescription === this.props.objectiveItem.objectiveDescription){
            this.triggerCancellation();
            return;
        }
        var objectiveObject = {
            objectiveId: this.props.objectiveItem.objectiveId,
            objectiveDescription: this.state.objectiveDescription
        };
        Skilltron.app.AppHelper.showLoadingMask({text: "Updating your Objective..."});
        var me = this;
        var updateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/editObjective"),
            parameterString: JSON.stringify(objectiveObject),
            callback: function (objectiveId) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.objectiveItem.updateObjectiveDescription(objectiveObject.objectiveDescription);
                me.triggerCancellation();
            }
        });
        updateOperation.submitRequest();

    },
    triggerCancellation:function(e){
        if(e){
            e.stopPropagation();
        }
        this.setState({viewState:0});
    },
    deleteCurrentObjective:function(){
        Skilltron.app.AppHelper.showLoadingMask({text: "Deleting your Objective..."});
        var me = this;
        var deleteOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/deleteObjective/{0}".format(this.props.objectiveItem.objectiveId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (objectiveId) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.setState({isDeleteConfirmationShown:false});
                me.props.onDelete(me.props.objectiveItem);
            }
        });
        deleteOperation.submitRequest();
    },


    displayDeleteConfirmation: function () {
        var toRender = "";
        if (this.state.isDeleteConfirmationShown) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay>
                    <div className="module-buttons-container">
                        <div className="heading-text">{S.getLocaleText("common.areYouSure")}</div>
                        <AppButton buttonLabel="common.yesButton"
                                   buttonCls="text-uppercase action"
                                   buttonIconCls="icon-okay"
                                   clickHandler={this.deleteCurrentObjective}/>
                        <AppButton buttonLabel="common.noButton"
                                   buttonCls="text-uppercase secondary-button"
                                   buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelDeletion}/>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
        }
        return toRender;
    },
    cancelDeletion:function(e){
        e.stopPropagation();
        this.setState({isDeleteConfirmationShown:false});
    }

});
