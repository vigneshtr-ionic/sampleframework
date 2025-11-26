/**
 * Created by ragu on 11-07-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.admin");
SkilltronUI.view.admin.LiveUserSearch = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        onSearch: React.PropTypes.func.isRequired,
        onCancel: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            onSearch: Utils.emptyFn
        }
    },

    getInitialState: function () {
        return {
            studentList: [],
            searchedStudent: ""
        };
    },

    showEmptyData: function () {
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("widgets.searchWidget.fetchInProgress");
        return <SkilltronUI.util.EmptyDataView ctrCls="light-background "
                                               iconCls={"icon-whiteboard"}
                                               displayMsg={message}/>;
    },

    componentDidMount: function () {
        this.getAllStudentList();
    },

    showData: function () {
        return <div className="searchbox-container">
            <SelectControl className="buzz-permission-dropdown"
                           value={this.state.searchedStudent}
                           options={this.state.studentList} onChange={this.showSelectedUser}/>
            <div className="text-center buttons-ctr">
                <AppButton buttonLabel="common.cancelButton" buttonCls="secondary-button"
                           buttonIconCls="icon-close-delete"
                           clickHandler={this.props.onCancel}/>
                <AppButton buttonLabel={S.getLocaleText("admin.liveClassDashboard.dashboardView.viewDetailButtonLabel")}
                           disabled={this.state.searchedStudent === ""}
                           clickHandler={this.viewStudentClassDetail}
                           buttonIconCls="icon-search-modules"
                           buttonCls="action"/>
            </div>
        </div>
    },

    getAllStudentList: function () {
        var me = this;
        var getAllStudentsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getAllUsers"),
            parameterString: JSON.stringify([]),
            callback: function (responseData) {
                responseData = JSON.parse(responseData);
                var userData = [];
                responseData.forEach(function (user) {
                    var userContext = JSON.parse(user.contexts);
                    if (userContext.contains(Skilltron.app.AppHelper.UserContexts.STUDENT) || userContext.contains(Skilltron.app.AppHelper.UserContexts.LEARNER)) {
                        userData.push({
                            label: user.userFullName,
                            value: user.userName
                        });
                    }
                });
                me.setState({
                    studentList: userData,
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                });
            }
        });
        getAllStudentsOperation.submitRequest();
    },

    showSelectedUser: function (student) {
        this.setState({
            searchedStudent: (student !== null) ? student.value : ""
        });
    },

    viewStudentClassDetail: function () {
        this.props.onSearch(this.state.searchedStudent);
    }
});