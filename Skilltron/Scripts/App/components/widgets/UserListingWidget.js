Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

SkilltronUI.util.UserListingWidget = React.createClass({
    mixins: [SortableMixin],
    propTypes: {
        user: React.PropTypes.object,
        userList: React.PropTypes.array,
        ctrCls: React.PropTypes.string,
        userDeleteHandler: React.PropTypes.func,
        userSelectHandler: React.PropTypes.func,
        participantMoveHandler: React.PropTypes.func,
        canDeleteUser: React.PropTypes.bool,
        canSelectUser: React.PropTypes.bool,
        currentDeletingItem: React.PropTypes.object,
        canMoveUser: React.PropTypes.bool,
        refString: React.PropTypes.string,
        groupName: React.PropTypes.string,
        items: React.PropTypes.array,
        showMoveBtn: React.PropTypes.bool,
        userMoveConfirmationMsg: React.PropTypes.string,
        userMoveHandler: React.PropTypes.func,
        showChangeBtn: React.PropTypes.bool,
        changeHandler: React.PropTypes.func,
        limitUsersCount: React.PropTypes.number,
        isLoadMoreNeeded: React.PropTypes.bool,
        isSearchNeeded: React.PropTypes.bool,
        isSortNeeded: React.PropTypes.bool,
        showUserWiseButtons: React.PropTypes.bool,
        canDeleteSelf: React.PropTypes.bool,
        enableHover: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            canSelectUser: false,
            canDeleteUser: false,
            userDeleteHandler: Utils.emptyFn,
            userSelectHandler: Utils.emptyFn,
            participantMoveHandler: Utils.emptyFn,
            canMoveUser: false,
            refString: "",
            groupName: "",
            items: [],
            showMoveBtn: false,
            showChangeBtn: false,
            changeHandler: Utils.emptyFn,
            userMoveHandler: Utils.emptyFn,
            userMoveConfirmationMsg: "",
            limitUsersCount: 50,
            isLoadMoreNeeded: false,
            isSearchNeeded: false,
            isSortNeeded: false,
            showUserWiseButtons: false,
            canDeleteSelf: false,
            enableHover: false
        }
    },

    getInitialState: function () {
        return {
            allUsers: this.props.isSortNeeded ? this.getSortedusers(this.props.userList) : this.props.userList,
            loadedUsersCount: this.props.limitUsersCount,
            searchTerm: ''
        }
    },

    sortableOptions: {
        handle: ".user-draggable",
        disabled: false,
        ghostClass: 'reorder-ghost', // TODO: Not correctly done as of now
        fallbackTolerance: 0,
        forceFallback: Heuristix.BrowserDetect.isFirefox()
    },

    componentDidMount: function () {
        this.sortableOptions.ref = this.props.refString;
        this.sortableOptions.group = {name: this.props.groupName};
    },

    handleEnd: function (e) {
        var itemEl = e.item;  // dragged HTMLElement
        //console.log(e.from);
        //console.log(e.to);
        var initialPosition = e.oldIndex + 1,
            newPosition = e.newIndex + 1;

        console.log("Scroll ended: " + initialPosition + " to " + newPosition);
        /*if (initialPosition === newPosition) {
            return;
        } else if (initialPosition < newPosition) {
            this.props.onQuestionMoveDown(initialPosition, newPosition);
        } else {
            this.props.onQuestionMoveUp(initialPosition, newPosition);
        }*/
    },

    handleAdd: function (e) {
        var mode = e.item.getAttribute("data-mode");
        var userId = e.item.getAttribute("data-userId");
        this.props.participantMoveHandler(mode, userId);
    },

    setSearchTerm: function (e) {
        this.setState({
            searchTerm: e.currentTarget.value
        });
    },

    clearSearchTerm: function () {
        this.setState({
            searchTerm: ""
        });
    },

    render: function () {
        var userListingItems = [];
        var newlyDisplayedUsers = this.state.allUsers;
        var totalUsersCount = 0;
        var loadMoreButton = '';
        var clearSearchButton = '';

        if (this.state.searchTerm) {
            var searchTerm = this.state.searchTerm;
            newlyDisplayedUsers = newlyDisplayedUsers.filter(function (user) {
                var termToSearch = '';
                if (user.firstName && user.lastName) {
                    termToSearch = user.firstName + " " + user.lastName;
                } else if (user.userFullName) {
                    termToSearch = user.userFullName;
                }
                return termToSearch.toLowerCase().search(
                    searchTerm.toLowerCase()
                ) !== -1;
            });

            clearSearchButton = (
                <div className={"clear-search"} onClick={this.clearSearchTerm}>
                    <AppIcon iconCls="icon-close-delete"/>
                </div>
            );
        }

        totalUsersCount = newlyDisplayedUsers.length;

        newlyDisplayedUsers.forEach(function (user, index) {
            if (this.props.isLoadMoreNeeded) {
                if (index < this.state.loadedUsersCount) {
                    userListingItems.push(this.getSingleUser(user));
                }
            } else {
                userListingItems.push(this.getSingleUser(user));
            }
        }, this);

        if (this.props.isLoadMoreNeeded) {
            var usersCountToShow = 0;
            if (totalUsersCount < this.state.loadedUsersCount) {
                usersCountToShow = totalUsersCount;
            } else {
                usersCountToShow = this.state.loadedUsersCount;
            }
            if (totalUsersCount > this.state.loadedUsersCount) {
                title = "Showing {0} of {1} users".format(usersCountToShow, totalUsersCount);
                loadMoreButton = (
                    <div key={1} className="load-more-button" onClick={this.loadMore}>Load More</div>
                );
            } else {
                title = "Showing {0} users".format(usersCountToShow);
            }
        }

        if (this.props.isSearchNeeded || this.props.isLoadMoreNeeded) {
            return (
                <div className="user-listing-container">
                    {
                        (this.props.isSearchNeeded) ?
                            <div className="search-container">
                                <input type="text"
                                       placeholder="Search for users..."
                                       className="user-listing-search-input"
                                       onChange={this.setSearchTerm}
                                       value={this.state.searchTerm}/>
                                {clearSearchButton}
                            </div>
                            : ''
                    }
                    {
                        (this.props.isLoadMoreNeeded) ?
                            <div className="load-more-button-container">
                                <span className="users-count">{title}</span>
                                {loadMoreButton}
                            </div>
                            : ''
                    }
                    <div className={"user-listing-data"}>
                        <div key={"user-listing {0}".format(this.props.ctrCls)}
                             className={"user-listing {0}".format(this.props.ctrCls)} ref={this.props.refString}>
                            {userListingItems}
                        </div>
                    </div>
                </div>
            );
        } else {
            return <div key={"user-listing {0}".format(this.props.ctrCls)}
                        className={"user-listing {0}".format(this.props.ctrCls)} ref={this.props.refString}>
                {userListingItems}
            </div>;
        }
    },

    getSingleUser: function (userInfo) {

        var showMoveBtn = this.props.showMoveBtn;
        var canMoveUser = this.props.canMoveUser;
        var showChangeBtn = this.props.showChangeBtn;
        if (this.props.showUserWiseButtons) {
            var isPresent = false;
            if (userInfo.participationLog) {
                var participationLog = JSON.parse(userInfo.participationLog);
                if (participationLog.sessionParticipationLog && participationLog.sessionParticipationLog.length > 0) {
                    var presentSessions = participationLog.sessionParticipationLog.filter(function (log) {
                        return log.attendance === 0;
                    });
                    isPresent = (presentSessions.length > 0);
                } else {
                    isPresent = (participationLog.attendance === 0);
                }
                showMoveBtn = (showMoveBtn && isPresent) ? false : showMoveBtn;
                canMoveUser = (canMoveUser && isPresent) ? false : canMoveUser;
                showChangeBtn = (showChangeBtn && isPresent) ? false : showChangeBtn;
            }
        }
        return <SkilltronUI.util.UserListItem user={this.props.user} userItem={userInfo}
                                              key={"useritem-{0}".format(userInfo.userId)}
                                              userDeleteHandler={this.props.userDeleteHandler}
                                              userSelectHandler={this.props.userSelectHandler}
                                              canDeleteUser={this.isUserDeletable(userInfo)}
                                              showMoveBtn={showMoveBtn}
                                              userMoveConfirmationMsg={this.props.userMoveConfirmationMsg}
                                              userMoveHandler={this.props.userMoveHandler}
                                              canSelectUser={this.isUserSelectable(userInfo)}
                                              canMoveUser={canMoveUser}
                                              showChangeBtn={showChangeBtn}
                                              changeHandler={this.props.changeHandler}
                                              currentDeletingItem={this.props.currentDeletingItem}
                                              enableHover={this.props.enableHover}/>;
    },

    loadMore: function () {
        this.setState({
            loadedUsersCount: (this.state.loadedUsersCount + this.props.limitUsersCount)
        });
    },

    isUserDeletable: function (user) {
        var canDeleteUser = this.props.canDeleteUser && (this.props.canDeleteSelf || user.userId !== this.props.user.userId);
        if (this.props.showUserWiseButtons) {
            if (user.participationLog) {
                var isPresent = false;
                var participationLog = JSON.parse(user.participationLog);
                if (participationLog.sessionParticipationLog && participationLog.sessionParticipationLog.length > 0) {
                    var presentSessions = participationLog.sessionParticipationLog.filter(function (log) {
                        return log.attendance === 0;
                    });
                    isPresent = (presentSessions.length > 0);
                } else {
                    isPresent = (participationLog.attendance === 0);
                }
                canDeleteUser = (canDeleteUser && isPresent) ? false : canDeleteUser;
            }
        }
        return canDeleteUser;
    },

    isUserSelectable: function (user) {
        return this.props.canSelectUser && (user.profileDocumentLink !== "");
    },

    getSortedusers: function (userList) {
        var sortedUsers = Object.assign([], userList);
        sortedUsers = sortedUsers.sort(function (a, b) {
            var nameA = a.userFullName.toLowerCase();
            var nameb = b.userFullName.toLowerCase();
            return nameA.localeCompare(nameb);
        });
        return sortedUsers;
    }
});