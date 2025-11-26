Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.MyToDoListing = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        ctrCls: React.PropTypes.string,
        programId: React.PropTypes.number,
        user: React.PropTypes.object.isRequired
    },

    getDefaultProps: function () {
        return {
            ctrCls: ""
        };
    },

    getInitialState: function () {
        return {
            todoItems: []
        };
    },

    componentDidMount: function () {
        this.getTodoModules();
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"my-todo-items-listing "}
                iconCls="icon-modules"
                displayMsg={S.getLocaleText("todoList.fetchInProgressMessage")} />);
    },

    showEmptyData: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"my-todo-items-listing "}
                iconCls="icon-modules"
                displayMsg={S.getLocaleText("todoList.noToDoItemsMessage")} />);
    },

    showData: function () {
        var modulesToRender = this.state.todoItems.map(function (todoItem, i) {
            return (
                <li className="todo-item list-item" key={i} data-moduleId={todoItem.id}
                    onClick={this.openModule}>
                    <div className="module-type-info">
                        <AppIcon iconCls={todoItem.iconCls} ctrCls="module-type-icon"/>
                        <div className="module-type-name text-uppercase">{todoItem.moduleTypeName}</div>
                    </div>
                    <div className="todo-item-basic-info">
                        <div className="todo-item-name">{todoItem.name}</div>
                        <SkilltronUI.util.AppTag title={todoItem.skillName} ctrCls={"todo-tag"}/>
                        <div className="todo-item-action-text">{todoItem.actionText}</div>
                    </div>
                </li>
            );
        }, this);

        return (
            <ul className="my-todo-items-listing">
                {modulesToRender}
            </ul>);
    },

    openModule: function (e) {
        var moduleId = e.currentTarget.getAttribute("data-moduleId");
        var clickedItem = this.state.todoItems.find(function (todoItem) {
            return todoItem.id === parseInt(moduleId);
        });
        switch (clickedItem.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                this.viewClass(parseInt(moduleId), clickedItem.liveClassConfig);
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(moduleId));
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                if (clickedItem.moocCourseUrl) {
                    Skilltron.app.AppHelper.openClassUrl(clickedItem.moocCourseUrl);
                }
                break;
        }
    },

    viewClass: function (lessonId, liveClassConfig) {
        var learntronWindow = Skilltron.ui.skilldetail.LiveModuleOperationsHelper.joinLiveClass(
            lessonId, this.props.user, liveClassConfig);
        return learntronWindow;
    },

    getTodoModules: function () {
        var me = this;
        var getToDoListOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getToDoList"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var todoResponse = JSON.parse(data), toDoItems = [];
                todoResponse.forEach(function (response) {
                    toDoItems.push(me.constructTodoData(response));
                });
                me.setState({
                    todoItems: toDoItems,
                    loadingState: (toDoItems.length > 0) ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                });
            }
        });
        getToDoListOperation.submitRequest();
    },

    constructTodoData: function (toDoItem) {
        var todoObject = {
            name: toDoItem.moduleName,
            id: toDoItem.moduleId,
            skillName: toDoItem.skillName,
            moduleType: toDoItem.moduleType,
            liveClassConfig: toDoItem.liveClassConfig,
            moocCourseUrl: toDoItem.moocCourseUrl
        };
        switch (toDoItem.moduleType) {
            case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                todoObject.moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.classroom");
                todoObject.iconCls = "icon-whiteboard";
                var messageText = "";
                if(!toDoItem.isSurveyTaken)
                {
                    messageText = "Survey is yet to be taken."
                }
                else {
                    /*if (toDoItem.premoduleCount > 0 && toDoItem.postmoduleCount > 0) {
                        messageText = S.getLocaleText("todoList.classroomModule.preReadAndPostReadMessage")
                            .format(toDoItem.premoduleCount, toDoItem.postmoduleCount);
                    } else*/ if (toDoItem.premoduleCount > 0) {
                        messageText = S.getLocaleText("todoList.classroomModule.preReadMessage")
                            .format(toDoItem.premoduleCount, this.getActivityString(toDoItem.premoduleCount));
                    } else if (toDoItem.postmoduleCount > 0) {
                        messageText = S.getLocaleText("todoList.classroomModule.postReadMessage")
                            .format(toDoItem.postmoduleCount, this.getActivityString(toDoItem.postmoduleCount));
                    }
                }
                todoObject.actionText = messageText;
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                todoObject.moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.selfpaced");
                todoObject.iconCls = "icon-self-paced";
                todoObject.actionText = S.getLocaleText("todoList.selfPacedModule.remainingActivitiesMessage")
                    .format(toDoItem.uncompletedCount, this.getActivityString(toDoItem.uncompletedCount));
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                todoObject.moduleTypeName = "{0} {1}".format(toDoItem.moocCourseProviderName,
                    S.getLocaleText("skillDetailedView.moduletypes.moocModule"));
                todoObject.iconCls = "icon-mooc2";
                todoObject.actionText = S.getLocaleText("todoList.moocModule.remainingActivitiesMessage")
                    .format(toDoItem.moocCourseProviderName);
                break;
            case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                todoObject.moduleTypeName = S.getLocaleText("skillDetailedView.moduletypes.live");
                todoObject.iconCls = "icon-live-interaction";
                todoObject.id = toDoItem.lessonId;
                todoObject.actionText = S.getLocaleText("todoList.liveModule.missedMessage");
                break;
        }
        return todoObject;
    },

    getActivityString: function (count) {
        return count === 1 ? S.getLocaleText("common.activity") : S.getLocaleText("common.activities");
    }
});
