Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");
SkilltronUI.view.assignment.AssignmentParticipantListing = React.createClass({
    propTypes: {
        assignmentData: React.PropTypes.object,
        user: React.PropTypes.object.isRequired,
        isLearner: React.PropTypes.bool,
        displayAssignmentForUser: React.PropTypes.func,
        assignmentId: React.PropTypes.number.isRequired,
        onLearnerAssignmentAssess: React.PropTypes.func,
        userCategoryView:React.PropTypes.number,
        selectedCategoryCount:React.PropTypes.number,
        updateUserListingOnParent:React.PropTypes.func,
        enableClick:React.PropTypes.func,
        setSelectedUserIds:React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            displayAssignmentForUser: Utils.emptyFn,
            userCategoryView:null,
            selectedCategoryCount:0,
            updateUserListingOnParent:Utils.emptyFn,
            enableClick:Utils.emptyFn,
            setSelectedUserIds:Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            isAnyAssignmentStatusCategorySelected: false,
            currentBatchId: this.props.assignmentData.getDefaultBatch(),
            selectedCategoryCount:this.props.selectedCategoryCount,
            userListing:[],
            limit:60,
            offset:0,
            fetchingNewUsers:false
        };
    },

    componentDidMount: function () {
        this.getUsersListingBasedOnCategory(this.props.userCategoryView);    

    },
    componentWillReceiveProps:function(nextProps){
        if(nextProps.userCategoryView!==this.props.userCategoryView){
            var functionToCall=this.getUsersListingBasedOnCategory.bind(this,nextProps.userCategoryView);
            this.clearStateAndCall(functionToCall);
        }
        if(nextProps.selectedCategoryCount!==this.props.selectedCategoryCount){
            this.setState({
                selectedCategoryCount:nextProps.selectedCategoryCount
            });
        }
    },

    clearStateAndCall:function(callback){
        this.setState({
            userListing:[],
            offset:0
        },callback);
    },

    getUsersListingBasedOnCategory:function(userCategoryView){
        var me=this;
        this.props.enableClick(false);
        this.setState({
            fetchingNewUsers:true
        });
        var queryString=this.getQueryStringForUsersListing(userCategoryView);
        var getUsers=new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getAssignmentParticipants{0}"
                .format(queryString)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var users = JSON.parse(responseText);
                var userListing=[].concat(me.state.userListing);
                users.forEach(function (item) {
                    item.isGradingAllowed = me.props.assignmentData.isGradingAllowed();
                    userListing.push(new Skilltron.model.assignment.AssignmentUserGrading(item, me.props.assignmentData, me.props.user.userId, userCategoryView));
                });
                var userIds=userListing.map(function(user){return user.userId});
                me.setState({
                    loadingState: userListing.length> 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    userListing: userListing,
                    fetchingNewUsers:false,
                    offset:userListing.length
                }, me.setGradingStatusForUsers);
                me.props.setSelectedUserIds(userIds);
                me.props.enableClick(true);
                me.props.updateUserListingOnParent(userListing);
            }
        });
        getUsers.submitRequest();
    },

    getQueryStringForUsersListing:function(userCategoryView){
        var queryString="?assignmentId={0}&batchId={1}&limit={2}&offset={3}&participantStatus={4}"
        .format(this.props.assignmentId,this.state.currentBatchId,this.state.limit,this.state.offset,this.getCategoryQueryParam(userCategoryView));
        return queryString;
    },

    getCategoryQueryParam:function(category){
        switch(category){
            case Skilltron.model.assignment.AssignmentUserGrading.Status.NOT_STARTED:
                return "not_started";
            case Skilltron.model.assignment.AssignmentUserGrading.Status.IN_PROGRESS:
                return "in_progress";
            case Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_GRADED:
                return "submitted_and_graded";
            case Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_GRADED:
                return "submitted_and_not_graded";
            case Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_NOT_VIEWED:
                return "submitted_and_not_viewed";
            case Skilltron.model.assignment.AssignmentUserGrading.Status.SUBMITTED_AND_VIEWED:
                return "submitted_and_viewed";
        }   
    },

    setGradingStatusForUsers:function(){
        this.state.userListing.forEach(function (userItem) {
            userItem.setStatusForUser(this.props.selectedUserCategory);
        }, this);
    },

    render:function(){
        var categoryDetailsContainer = null;
        if (this.props.userCategoryView!=null) {
            var categoryDetails = this.state.userListing.map(function (user) {
                if (user.isGradingAllowedForAssignment() && user.isUserGraded()) {
                    var gradeValue = user.getTotalUserGrade();
                    return (
                        <div key={"useritem-{0}".format(user.userId)} className="user-item user-graded graded-container">
                            <SkilltronUI.util.UserListItem
                                userItem={user}
                                canSelectUser={(this.props.userCategoryView !== Skilltron.model.assignment.AssignmentUserGrading.Status.NOT_STARTED && this.props.userCategoryView !== Skilltron.model.assignment.AssignmentUserGrading.Status.IN_PROGRESS)}
                                userSelectHandler={this.props.displayAssignmentForUser}/>
                            <div className={"graded-section"}>
                                <span>{"{0}/{1}".format(parseFloat(gradeValue), parseFloat(this.props.assignmentData.getTotalMaxPoints()))}</span>
                            </div>
                        </div>
                    );
                }
                return (
                    <SkilltronUI.util.UserListItem
                        userItem={user}
                        key={"useritem-{0}".format(user.userId)}
                        canSelectUser={(this.props.userCategoryView !== Skilltron.model.assignment.AssignmentUserGrading.Status.NOT_STARTED && this.props.userCategoryView !== Skilltron.model.assignment.AssignmentUserGrading.Status.IN_PROGRESS) && Number(user.userStatus) !== Skilltron.model.User.UserStatus.INACTIVE}
                        userSelectHandler={this.props.displayAssignmentForUser}/>
                );
            }, this);

            categoryDetailsContainer = (
                <div className="assignment-participant-listing-container">
                    <div className="participant-listing-header">
                        <div className="participant-loaded-info">{"Showing {0} of {1} {2}".format(this.state.userListing.length,this.state.selectedCategoryCount,S.getLocaleText("common.multipleUsers"))}</div>
                        <AppButton buttonIconCls="icon-close-delete" buttonCls="secondary-button close-category-btn"
                                        clickHandler={this.props.removeAssignmentStatusCategoryView}/>
                    </div>
                    <Scrollbars onScroll={this.handleScroll}>
                        <div className="category-details-container">
                            
                            <div className="category-details">
                                {categoryDetails}
                            </div>
                            {this.renderLoadingMore()}
                        </div>
                    </Scrollbars>
                </div>
            );
        }

        return categoryDetailsContainer;
    },
    renderLoadingMore:function(){
        if(this.state.fetchingNewUsers){
            return (
                <SkilltronUI.util.LoadingMore loadingText={this.state.userListing.length===0 ? S.getLocaleText("common.loadingUsers") : S.getLocaleText("common.loadingMore")}/>
            );
        }
        return "";
    },
    handleScroll:function(){
        if(!this.state.fetchingNewUsers && this.state.userListing.length<this.state.selectedCategoryCount){
            this.getUsersListingBasedOnCategory(this.props.userCategoryView);
        }
    }
});
