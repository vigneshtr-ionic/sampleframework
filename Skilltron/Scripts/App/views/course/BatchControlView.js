Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.courses");

SkilltronUI.view.courses.BatchControlView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        batchId: React.PropTypes.number.isRequired,
        batchName: React.PropTypes.string,
        closeHandler: React.PropTypes.func,
        courseId: React.PropTypes.number,
        allBatchRoles: React.PropTypes.array,
        user: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            closeHandler: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            userListing: null,
            viewState: 1 //1. batch details 2. adding user to role.
        };
    },

    componentDidMount: function () {
        var me = this;
        var getBatchesUserListing = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/course/getAllUsersUnderBatch/{0}"
                .format(this.props.batchId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var userDetails = JSON.parse(responseText);
                var userListing = userDetails.usersList;
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    userListing: userListing
                });
            }
        });
        getBatchesUserListing.submitRequest();
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("courseManagementView.batchDetails.fetchInProgress");
        return this.getCenteredMessageDisplay("fetching-message " + this.props.ctrCls, message, true);
    },

    showEmptyData: function () {
        return (
            <div className={this.props.ctrCls}>
                <div className="user-group-listing">
                    <AppButton clickHandler={this.props.closeHandler} buttonIconCls="icon-close-delete"
                               buttonCls="overlay-close"/>
                    <div className="center-message text-center">
                        {S.getLocaleText("courseManagementView.batchDetails.emptyMessage")}
                    </div>
                </div>
            </div>);
    },

    showData: function () {
        var students = [];
        var userListingByRoleName = this.state.userListing.groupBy(function (item) {
            return item.roleName;
        });

        this.props.allBatchRoles.forEach(function (roleItem, index) {
            if (roleItem.contextId === Skilltron.app.AppHelper.UserContexts.STUDENT) { // Only STUDENT users
                var userGroupWithThisRole = userListingByRoleName.find(function (groupItem) {
                    return groupItem.values[0].roleName === roleItem.roleName;
                });
                if (userGroupWithThisRole && userGroupWithThisRole.values) {
                    students = students.concat(userGroupWithThisRole.values);
                }
            }
        }, this);

        var toRender;
        if (students.length > 0) {
            toRender = (
                <div className={this.props.ctrCls + " batch-control-view"}>
                    <div className="heading text-center text-uppercase">
                        {S.getLocaleText("courseManagementView.batchDetails.studentsListHeading").format(students.length, this.props.batchName)}
                    </div>
                    <SkilltronUI.util.UserListingWidget ctrCls="student-listing"
                                                        userList={students}
                                                        user={this.props.user}/>
                    <div className="button-container">
                        <SkilltronUI.view.courses.BlankAllStatusController batchId={this.props.batchId}/>
                    </div>
                </div>);
        } else {
            toRender = (
                <SkilltronUI.util.EmptyDataView ctrCls={this.props.ctrCls + " light-background"}
                                                iconCls="icon-manage-group"
                                                displayMsg={S.getLocaleText("courseManagementView.batchDetails.noStudents")}/>);
        }

        return toRender;
    }

});
