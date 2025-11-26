Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CorpLearningTeamsList = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.LogglyMixin],
    propTypes: {
        user: React.PropTypes.object,
        ctrCls: React.PropTypes.string,
        onRendered: React.PropTypes.func,
        isLoadingView: React.PropTypes.bool,
        logInfo: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            onRendered: Utils.emptyFn,
            isLoadingView: false
        };
    },

    getInitialState: function () {
        return {
            myTeamsListing: [],
            recommendTeamListing: [],
            fetched: false,
            key: new Date().valueOf()
        }
    },

    componentDidMount: function () {
        if (!this.props.isLoadingView) {
            this.getMyTeams();
        }
    },

    getMyTeams: function () {
        const totalWidth = this.refs.allTeams.offsetWidth;
        const CARD_MARGIN= 15;
        const CARD_WIDTH= 222;
        const itemsPerRow = Math.floor((totalWidth - CARD_MARGIN)  / CARD_WIDTH) 
        this.setState({
            itemsPerRow: itemsPerRow,
            fetched: true
        });

        var me = this;
        var url = Skilltron.app.AppHelper.getServerUrl("api/team/getMyTeams");
        this.logInitialTime(this.props.user, this.props.logInfo, false,{serviceUrl: url, level: "My Teams"});
        var getTeamsDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: url,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                me.logLoadedTime()
                var teamData = JSON.parse(responseText);
                if (teamData.myTeams.length > 0) {
                    var myTeamsListing = [];
                    teamData.myTeams.forEach(function (teamItem) {
                        var memberStatus = teamItem.memberStatus;
                        if (!teamItem.isDisabled) {
                            var team = new Skilltron.model.LearningTeam(teamItem);
                            team.memberStatus = memberStatus;
                            myTeamsListing.push(team);
                        }
                    });
                    var recommendTeamListing = teamData.recommendedTeams.map(function (teamItem) {
                        return new Skilltron.model.LearningTeam(teamItem);
                    });
                                        me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        myTeamsListing: myTeamsListing,
                        key: new Date().valueOf(),
                        recommendTeamListing: recommendTeamListing
                    }, function () {
                        var otherItemsOnWidgetTopBar = [me.getAddTeamButton(), me.getViewAllButton()];
                        me.props.onRendered({
                            myTeamsCount: teamData.myTeams.length,
                            additionalItemsToRender: otherItemsOnWidgetTopBar
                        });
                                            });
                } else {
                    me.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                        fetched: true
                    }, function () {
                        var additionalItemsToRender = [];
                        additionalItemsToRender.push(me.getAddTeamButton(), me.getViewAllButton());
                        var onRender = {
                            myTeamsCount: 0,
                            showViewAll: false,
                            additionalItemsToRender: additionalItemsToRender
                        };
                        me.props.onRendered(onRender);
                    });
                }
            }
        });
        getTeamsDetailsOperation.submitRequest();
    },

    showData: function () {
        var allTeams = Object.assign([], this.state.myTeamsListing);
        var totalItemsToShow = this.state.itemsPerRow * 2 - 1;
                if (allTeams.length < totalItemsToShow) {
            this.state.recommendTeamListing.forEach(function (item, i) {
                if (i < (totalItemsToShow - this.state.myTeamsListing.length)) {
                    var team = Object.assign([], this.state.recommendTeamListing[i]);
                    team.isRecommended = true;
                    allTeams.push(team);
                }
            }, this);
        } else {
            allTeams = allTeams.splice(0, totalItemsToShow)
        }
                return this.renderTeamsListing(allTeams);
    },

    showFetchingMessage: function () {
        var mockTeams = this.getLoadingStateMockData();
        return this.renderTeamsListing(mockTeams);
    },

    renderTeamsListing: function (myTeams) {
        var teamsList = [];
        var isLoadingView = this.state.loadingState !== SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE;
        myTeams.forEach(function (item, i) {
            var limit = (item.memberCollection.length > 3) ? 3 : item.memberCollection.length;
            var profileImages = [];
            for (var iterator = 0; iterator < limit; iterator++) {
                var user = item.memberCollection[iterator];
                var imageUrl = user.profilePic ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(user.profilePic) : null;
                var member = <SkilltronUI.util.ThumbnailImage key={iterator}
                                                              imageUrl={imageUrl}
                                                              renderText={user.userFullName}
                                                              ctrCls={"user-thumbnail show-loading-placeholder"}/>
                profileImages.push(member);
            }
            var teamMemberDetails = "";
            if (item.isRecommended) {
                teamMemberDetails = <div className={"join-now"}><AppButton
                    buttonLabel={S.getLocaleText("learningTeams.listing.joinNowButton")} buttonCls="action-button"
                    buttonIconCls="icon-back"/></div>
            } else if (item.memberStatus === Skilltron.model.LearningTeam.TeamMemberStatus.REQUESTED || item.memberStatus === Skilltron.model.LearningTeam.TeamMemberStatus.INVITED) {
                teamMemberDetails = <div className={"join-now"}><AppButton
                    buttonLabel={S.getLocaleText("learningTeams.listing.invitePending")} buttonCls="action-button"
                    buttonIconCls="icon-back"/></div>
            } else {
                teamMemberDetails = <div className={"team-members"}>
                    {profileImages}
                    {item.memberCollection.length > 3 ? <span
                        className={"members-extra"}>{S.getLocaleText("learningTeams.listing.members.others").format(item.memberCollection.length - 3)}</span> : ""}
                </div>
            }
            var data = (
                <div key={i}
                     className={"team-item item-differentiator col-md-4 {0}".format(isLoadingView ? "loading-view" : "")}
                     onClick={isLoadingView ? Utils.emptyFn : this.displayTeam.bind(null, item.teamId)}>
                    <div className={"team-image-ctr"}>
                        <SkilltronUI.util.ThumbnailImage key={item.teamId}
                                                         imageUrl={item.teamImageUrl}
                                                         renderText={item.name}
                                                         ctrCls={"user-thumbnail show-loading-placeholder"}/>
                    </div>
                    <div className={"team-details"}>
                        <div className={"team-header show-loading-placeholder"}>
                            {item.name}
                        </div>
                        {teamMemberDetails}
                    </div>
                </div>);
            teamsList.push(data);
        }, this);
        if (!isLoadingView) {
            teamsList.push(
                <div className={"team-item item-differentiator col-md-4"} key={new Date().valueOf()}>
                    <div className={"add-team"}>
                        <div className={"add-button"} onClick={this.goToTeamsCreation}>
                            <div className={"add-icon"}>+</div>
                        </div>
                        <div className={"add-text"}>{S.getLocaleText("learningTeams.listing.addATeamButton")}</div>
                    </div>
                </div>);
        }
        return (
            <div className={"row team-row {0}".format(this.props.ctrCls)} ref={"allTeams"}>
                {teamsList}
            </div>);
    },

    showEmptyData: function () {
        return (
            <div className={"row team-row full-height"}>
                <div className="widget-empty-content-ctr">
                    <img className="widget-empty-content-image" src="Images/illustrations/coursesByColleague.svg"/>
                    <div className={"widget-empty-content-msg"}>{S.getLocaleText("learningTeams.listing.emptyMessage")}</div>
                </div>
            </div>);
    },

    goToTeamsCreation: function () {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        Skilltron.app.AppHelper.navigateToUrl("/teams/create/{0}".format(Skilltron.model.TeamCreationTypes.TRAINER_OR_LEARNER));
    },

    displayTeam: function (teamId) {
        Skilltron.app.AppHelper.navigateToUrl("/teams/{0}".format(teamId));
    },

    getLoadingStateMockData: function () {
        var teams = [];
        for (var i = 0; i < (this.state.itemsPerRow * 2); i++) {
            var item = new Skilltron.model.LearningTeam({
                "teamId": S.generateRandomNumber(5, true),
                "name": "Team Name here",
                "description": "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur."
            });
            teams.push(item);
        }
        return teams;
    },

    navigateToViewAll: function () {
        Skilltron.app.AppHelper.navigateToUrl("/myLearningTeams");
    },

    getViewAllButton: function () {
        return <AppButton clickHandler={this.navigateToViewAll} buttonLabel={"common.viewAllButton"}
                          buttonCls={"view-all-btn cta-button"} key={"view-all-teams-btn"} />;
    },

    getAddTeamButton: function () {
        return !this.props.user.canUserAddTeam() ? null :
            <AppButton clickHandler={this.goToTeamsCreation} buttonLabel={"learningTeams.listing.addTeamButton"}
                          buttonCls={"add-team-btn"} key={"add-team-btn"} />;
    }

});
