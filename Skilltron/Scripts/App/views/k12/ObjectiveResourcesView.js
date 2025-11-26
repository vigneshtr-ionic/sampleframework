Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.ObjectiveResourcesView = React.createClass({
    propTypes: {
        topic:React.PropTypes.object,
        onDeleteResource:React.PropTypes.func,
        onDeleteObjective:React.PropTypes.func,
        onSaveResource:React.PropTypes.func,
        onSaveObjective:React.PropTypes.func,
        canManageObjectiveResource:React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onDeleteResource:Utils.emptyFn,
            onDeleteObjective:Utils.emptyFn,
            onSaveResource:Utils.emptyFn,
            onSaveObjective:Utils.emptyFn,
            canManageObjectiveResource:false
        };
    },

    getInitialState: function () {
        return {
            displayResourceAddition:false,
            displayObjectiveAddition:false,
            textInput:"",
            resourceTextInput:""
        }
    },

    render: function () {
        var objectiveList = [],teacherResourceList = [];
        this.props.topic.objectives.forEach(function (objectiveItem, i) {
            objectiveList.push(
                <SkilltronUI.view.TopicObjectiveView objectiveItem={objectiveItem} key={objectiveItem.objectiveId}
                                                     onDelete={this.onDeleteObjective}
                                                     isClickable={this.props.canManageObjectiveResource}/>
            );
        }, this);
        this.props.topic.teacherResources.forEach(function (teacherResourceItem, i) {
            teacherResourceList.push(
                <SkilltronUI.view.TopicResourceView resourceItem={teacherResourceItem} key={teacherResourceItem.resourceId}
                                                     onDelete={this.onDeleteResource}
                                                     isEditable={this.props.canManageObjectiveResource}/>
            );
        }, this);

        var objectiveCollection = "",teacherResourceCollection = "",objectiveTitle="",resourceTitle = "";
        if (this.props.topic.objectives.length > 0) {
            objectiveCollection = (
                <ul className="objective-list">
                    {objectiveList}
                </ul>
            );

        }
        if(this.props.topic.objectives.length > 0 || this.props.canManageObjectiveResource){
            objectiveTitle = (
                <div className="objective-header text-uppercase">
                    {S.getLocaleText("lessonPlanningView.lessonDetails.objectivesListing.heading")}
                </div>
            );
        }
        if(this.props.topic.teacherResources.length > 0 || this.props.canManageObjectiveResource){
            resourceTitle = (
                <div className="objective-header text-uppercase">
                    Teacher Resources
                </div>
            )
        }
        if (this.props.topic.teacherResources.length > 0) {
            teacherResourceCollection = (
                <ul className="objective-list">
                    {teacherResourceList}
                </ul>
            );
        }


        var newObjectiveInput = "",newTeacherResourceInput = "";
        if (this.state.displayObjectiveAddition) {
            newObjectiveInput = (
                <div className="add-objective-view">
                    <SkilltronUI.util.ExpandingTextArea placeholder="Type your Objective here"
                                                        onChange={this.textChange}
                                                        maxCharacter={250}
                                                        focused={true}/>
                    <AppButton buttonIconCls="icon-correct" clickHandler={this.saveObjective}/>
                    <AppButton buttonIconCls="icon-wrong" clickHandler={this.removeEditModeForObjective}/>
                </div>);
        }

        if (this.state.displayResourceAddition) {
            newTeacherResourceInput = (
                <div className="add-objective-view">
                    <SkilltronUI.util.ExpandingTextArea placeholder={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.resourceNamePlaceholder")}
                                                        onChange={this.textChange}
                                                        maxCharacter={250}
                                                        focused={true}/>
                    <SkilltronUI.util.ExpandingTextArea placeholder={S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.urlForResourcePlaceholder")}
                                                        onChange={this.resourceTextChange}
                                                        maxCharacter={250}/>
                    <AppButton buttonIconCls="icon-correct" clickHandler={this.saveTeacherResource}/>
                    <AppButton buttonIconCls="icon-wrong" clickHandler={this.removeEditModeForTeacherResource}/>
                </div>
            );
        }

        var addObjectiveButton = "",addTeacherResourceButton = "";
        if (this.props.canManageObjectiveResource) {
            addObjectiveButton = <AppButton buttonCls="launch-button text-uppercase add-objective-button"
                                            buttonIconCls="icon-add"
                                            buttonLabel={"lessonPlanningView.lessonDetails.topicDetails.addObjectiveButtonLabel"}
                                            clickHandler={this.addObjectiveMode}/>;
            addTeacherResourceButton = <AppButton buttonCls = "launch-button text-uppercase"
                                            buttonIconCls="icon-add"
                                            buttonLabel = {S.getLocaleText("lessonPlanningView.lessonDetails.topicDetails.addTeacherResourcesButtonLabel")}
                                            clickHandler = {this.addResourceMode} />;
        }
        return (
            <div className={"objective-content-container"}>
                {objectiveTitle}
                {objectiveCollection}
                {newObjectiveInput}
                {addObjectiveButton}
                {resourceTitle}
                {teacherResourceCollection}
                {newTeacherResourceInput}
                {addTeacherResourceButton}
            </div>);
    },

    onDeleteObjective: function (objectiveObject) {
        this.props.topic.removeObjective(objectiveObject);
        this.props.onDeleteObjective(this.props.topic);
    },

    onDeleteResource:function(resourceObject){
        this.props.topic.removeResource(resourceObject);
        this.props.onDeleteResource(this.props.topic);
    },

    saveTeacherResource:function(){

        if (this.state.textInput.length === 0 || this.state.resourceTextInput.length === 0) {
            return;
        }
        var resourceObject = {
            topicId: this.props.topic.topicId,
            resourceDescription:JSON.stringify({resourceName:this.state.textInput,resourceValue:this.state.resourceTextInput})
        };

        Skilltron.app.AppHelper.showLoadingMask({text: "Adding your Resources..."});
        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/addTopicResource"),
            parameterString: JSON.stringify(resourceObject),
            callback: function (resourceId) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.removeEditModeForTeacherResource();
                me.props.topic.addResource(
                    {
                        resourceId: parseInt(resourceId),
                        resourceDescription: resourceObject.resourceDescription
                    }
                );
                me.props.onSaveResource(me.props.topic);
            }
        });
        saveOperation.submitRequest();


    },
    saveObjective: function () {
        if (this.state.textInput.length === 0) {
            return;
        }
        var objectiveObject = {
            topicId: this.props.topic.topicId,
            objectiveDescription: this.state.textInput
        };
        Skilltron.app.AppHelper.showLoadingMask({text: "Adding your Objective..."});
        var me = this;
        var saveOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/lessonplanning/addObjective"),
            parameterString: JSON.stringify(objectiveObject),
            callback: function (objectiveId) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.removeEditModeForObjective();
                me.props.topic.addObjective(
                    {
                        objectiveId: parseInt(objectiveId),
                        objectiveDescription: objectiveObject.objectiveDescription
                    }
                );
                me.props.onSaveObjective(me.props.topic);
            }
        });
        saveOperation.submitRequest();
    },
    removeEditModeForTeacherResource: function () {
        this.setState({displayResourceAddition: false, textInput: "",resourceTextInput:""});
    },

    removeEditModeForObjective: function () {
        this.setState({displayObjectiveAddition: false, textInput: ""});
    },

    addObjectiveMode: function () {
        this.setState({displayObjectiveAddition: true,textInput: ""});
    },
    addResourceMode:function(){
        this.setState({displayResourceAddition: true,textInput: ""});
    },
    textChange: function (textInput) {
        this.setState({textInput: textInput});
    },
    resourceTextChange:function(textInput){
        this.setState({resourceTextInput:textInput})
    }
});
