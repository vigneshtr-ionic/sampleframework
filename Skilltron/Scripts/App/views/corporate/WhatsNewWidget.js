Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate");

SkilltronUI.view.corporate.WhatsNewWidget = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        onRendered: React.PropTypes.func,
        onEnrollment: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
        whatsNewData: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            onRendered: Utils.emptyFn,
            onEnrollment: Utils.emptyFn,
            isFullScreen: false,
            whatsNewData: null
        };
    },

    getInitialState: function () {
        return {
            isLoading: true
        };
    },
    componentDidMount: function () {
        this.props.onRendered();
    },
    componentWillReceiveProps: function (nextProps) {
        if (nextProps.whatsNewData !== null) {
            this.setState({
                isLoading: false
            });
        }
    },

    render: function () {
        var whatsNewHighlights = this.renderHighlights();
        var justifyCenterCls = "";
        if (whatsNewHighlights.length <= 4) {
            justifyCenterCls = "justify-center";
        }
        return (
            <SkilltronUI.util.HorizontalScroller isLoading={this.state.isLoading}>
                <div className={"whats-new-ctr {0}".format(justifyCenterCls)}>
                    {whatsNewHighlights}
                </div>
            </SkilltronUI.util.HorizontalScroller>

        )
    },
    getMockHighlights: function () {
        var mockHighlights = [];
        for (var i = 0; i < 5; i++) {
            mockHighlights.push({
                highlightImage: "",
                count: 0,
                message: "message {0}".format(i),
                backgroundColor: "#fff",
                src: "whatsNew"
            });
        }
        return mockHighlights;
    },
    renderHighlights: function () {
        var isLoading = this.state.isLoading;
        var highlights = isLoading ? this.getMockHighlights() : this.getWhatsNewAndHighlights();
        var toRender = highlights.map(function (highlight) {
            var onClick = Utils.emptyFn;
            if (highlight.src) {
                onClick = this.navigateToWidgetId.bind(null, highlight);
            } else if (highlight.onClickMethod) {
                onClick = highlight.onClickMethod;
            } else {
                onClick = this.navigateToAppUrl.bind(null, highlight.onClickUrl);
            }
            return (
                <div className={"highlight-card " + highlight.ctrCls} key={highlight.message} onClick={onClick}>
                    <div className={"highlight-img-ctr {0}".format(isLoading ? "show-loading-animation" : "")}
                         style={{backgroundColor: highlight.backgroundColor}}>
                        {!isLoading ? <SkilltronUI.util.SlickImage ctrCls="highlight-image"
                                                                   imageUrl={highlight.highlightImage}/> : ""}
                    </div>
                    {this.renderHighlightBasedOnCount(highlight.count, highlight.message)}
                </div>
            );
        }, this);
        return toRender;
    },

    renderHighlightBasedOnCount: function (count, message) {
        var loadingAnimationClass = this.state.isLoading ? "show-loading-animation" : "";
        if (count > 0) {
            return (
                <div className={"highlight-details {0}".format(loadingAnimationClass)}>
                    <div className="highlight-count">{count}</div>
                    <div className="highlight-message" title={message}>{message}</div>
                </div>
            );
        } else {
            return (
                <div className={"highlight-details message-only"}>
                    <div title={message}
                         className={"highlight-message {0}".format(loadingAnimationClass)}>{message}</div>
                </div>
            );
        }

    },

    getPointsForLiveModuleRecording: function () {
        var leaderboardSettings = this.props.user.getLeaderboardConfiguration();
        return leaderboardSettings.pointsTable.watchRecordingReplay;
    },

    navigateToWidgetId: function (highlight) {
        var widget = document.getElementById(highlight.src);
        if (widget) {
            widget.scrollIntoView({
                behavior: "smooth",
                block: "center"
            });
        }

    },
    navigateToAppUrl: function (url) {
        sessionStorage.setItem(Skilltron.app.AppHelper.BrowserStorageItems.USER_REQUESTED_PATH, Skilltron.app.AppHelper.getCurrentHashPath());
        Skilltron.app.AppHelper.navigateToUrl(url, true);
    },
    getActivityHighlight: function () {
        var message = "", count = 0;
        var mainToDo = this.props.whatsNewData.modules.mainTodoModule, src = null, onClickUrl = "";
        var onClickMethod = null;
        if (mainToDo) {
            switch (mainToDo.moduleType) {
                case Skilltron.model.skill.SkillModule.ModuleTypes.SELFPACED:
                    count = 0;
                    message = S.getLocaleText("corpLandPageView.whatsNewWidget.completeModuleLabel").format(mainToDo.name);
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM:
                    message = S.getLocaleText("corpLandPageView.whatsNewWidget.classroomModuleIntimation")
                        .format(moment(mainToDo.completionDueDate).fromNow());
                    if (mainToDo.isNominationModule()) {
                        message = S.getLocaleText("corpLandPageView.whatsNewWidget.classroomModuleNominationIntimation");
                    }
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.LIVE:
                    message = S.getLocaleText("corpLandPageView.whatsNewWidget.liveModuleIntimation")
                        .format(moment(mainToDo.completionDueDate).fromNow());
                    break;
                case Skilltron.model.skill.SkillModule.ModuleTypes.MOOC:
                    message = S.getLocaleText("corpLandPageView.whatsNewWidget.moocModuleIntimation")
                        .format(mainToDo.moocCourseProviderName);
                    break;
            }
            src = "pendingCourses";
            if (moment(mainToDo.completionDueDate).isBefore(moment())) {
                if (mainToDo.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.LIVE) {
                    message = S.getLocaleText("corpLandPageView.whatsNewWidget.liveModuleRecordingIntimation")
                        .format(this.getPointsForLiveModuleRecording());
                    count = 0;
                }
                else if (mainToDo.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM) {
                    if (this.props.user.toDisplayExploreTab()) {
                        message = S.getLocaleText("corpLandPageView.whatsNewWidget.exploreToLearnIntimation");
                        count = 0;
                        src = null;
                        onClickMethod = Skilltron.model.User.goToExplore;
                        onClickUrl = "";
                    }
                    else {
                        return null;
                    }
                }
            }

            return {
                ctrCls: "activity-todo-highlight",
                highlightImage: "Images/illustrations/activitiesToDo.svg",
                count: count,
                message: message,
                backgroundColor: "#fca70c",
                src: src,
                onClickMethod: onClickMethod,
                onClickUrl: onClickUrl
            };
        } else if (this.props.user.toDisplayExploreTab()) {
            src = null;
            onClickUrl = "";
            onClickMethod = Skilltron.model.User.goToExplore;
            return {
                ctrCls: "activity-todo-highlight",
                highlightImage: "Images/illustrations/activitiesToDo.svg",
                count: 0,
                message: S.getLocaleText("corpLandPageView.whatsNewWidget.exploreToLearnIntimation"),
                backgroundColor: "#fca70c",
                src: src,
                onClickMethod: onClickMethod,
                onClickUrl: onClickUrl
            };
        } else {
            return null;
        }
    },

    getBuzzActivityHighlight: function () {
        var message = "", count = 0, buzzData = this.props.whatsNewData.buzz, latestBuzzPost = buzzData.latestBuzzPost;
        var highlightImage = "Images/illustrations/buzzPostReplies.svg", backgroundColor = "#fc6f6f", src = null,
            onClickUrl = "";
        var isUserAuthor = latestBuzzPost && latestBuzzPost.createdBy === this.props.user.userId;
        var skillBuzzCount = this.getCountOfShareType(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_CONTEXT);
        var teamBuzzCount = this.getCountOfShareType(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_TEAM);
        var everyoneBuzzCount = this.getCountOfShareType(Skilltron.model.BuzzPostItem.ShareTypes.EVERYONE);
        var specificAudienceCount = this.getCountOfShareType(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE);
        var specificToMeCount = this.getCountOfShareType(Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC);
        var allPostsCount = this.getCountOfShareType(Skilltron.model.BuzzPostItem.ShareTypes.ALL)
        if (latestBuzzPost) {
            if (latestBuzzPost.isUnRead && isUserAuthor) {
                message = S.getLocaleText("corpLandPageView.whatsNewWidget.newResponsesToBuzz");
                count = latestBuzzPost.getTotalResponsesCount();
                src = "buzzView";
            } else {
                if (latestBuzzPost.isUnRead && !isUserAuthor && (latestBuzzPost.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC || latestBuzzPost.buzzPostShareType === Skilltron.model.BuzzPostItem.ShareTypes.SPECIFIC_AUDIENCE)) {
                    message = S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostToYou");
                    src = "buzzView";
                }
                else if (this.props.user.isLearningTeamsEnabled() && teamBuzzCount > 0) {
                    count = teamBuzzCount;
                    message = count === 1 ? S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostInYourTeam") :
                        S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostsInYourTeam");
                    src = "buzzView";
                }
                else if (skillBuzzCount > 0) {
                    count = skillBuzzCount;
                    message = count === 1 ? S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostInYourSkill") :
                        S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostsInYourSkill");
                    //message=message.format(S.getLocaleText("common.skill").toLowerCase());
                    src = "buzzView";
                }
                else if (everyoneBuzzCount > 0) {
                    count = everyoneBuzzCount;
                    message = count === 1 ? S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostToEveryone") :
                        S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostsToEveryone");
                    src = "buzzView";
                }
                else if (specificAudienceCount > 0) {
                    count = specificAudienceCount;
                    message = count === 1 ? S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostPostedToYou") :
                        S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostsPostedToYou");
                    src = "buzzView";
                }
                else if (specificToMeCount) {
                    count = specificToMeCount;
                    message = count === 1 ? S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostSpecificToYou") :
                        S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostsSpecificToYou");
                    src = "buzzView";
                }
                else if (allPostsCount) {
                    count = allPostsCount;
                    message = count === 1 ? S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostGenericToYou") :
                        S.getLocaleText("corpLandPageView.whatsNewWidget.newBuzzPostsGenericToYou");
                    src = "buzzView";
                }
                else {
                    message = S.getLocaleText("corpLandPageView.whatsNewWidget.makeABuzzPost");
                    onClickUrl = "/programs/0/buzz/creation/1";
                }
            }

        } else {
            message = S.getLocaleText("corpLandPageView.whatsNewWidget.makeABuzzPostToColleagues");
            onClickUrl = "/programs/0/buzz/creation/1";
            src = null;
        }

        return {
            ctrCls: "buzz-highlight",
            highlightImage: highlightImage,
            count: count,
            message: message,
            backgroundColor: backgroundColor,
            src: src,
            onClickUrl: onClickUrl
        }

    },
    getCountOfShareType: function (shareType) {
        var shareTypeCounts = this.props.whatsNewData.buzz.shareTypeCounts;
        if (shareTypeCounts.length === 0) {
            return 0;
        }
        var shareTypeCountToSend = shareTypeCounts.find(function (counts) {
            return counts.buzzPostShareType === shareType
        });
        if (shareTypeCountToSend) {
            return shareTypeCountToSend.count;
        } else {
            return 0;
        }
    },

    getRecommendationHighlights: function () {
        var recommendedCount = this.props.whatsNewData.modules.recommendedModules.length;
        var src = "learningRecommendations", onClickUrl = "", onClickMethod = null;
        var message = S.getLocaleText("corpLandPageView.whatsNewWidget.newModuleRecommendations");

        return {
            ctrCls: "recommendation-highlight",
            highlightImage: "Images/illustrations/coursesToLearn.svg",
            count: recommendedCount,
            message: message,
            backgroundColor: "#1fa8f6",
            src: src,
            onClickMethod: onClickMethod,
            onClickUrl: onClickUrl
        };
    },

    getTeamsHighlights: function () {
        var teamsData = this.props.whatsNewData.teams;
        var highlightImage = "Images/illustrations/coursesByColleague.svg";
        var count = 0;
        var message = "";
        var src = null, onClickUrl = "";
        var invitedTeamsCount = this.getTeamCountsOfType(1);
        var confirmedTeamsCount = this.getTeamCountsOfType(2);
        var totalTeamCount = this.getTotalTeamsCount();
        var otherTeamsCount = this.props.whatsNewData.teams.otherTeamsCount;
        if (totalTeamCount > 0) {
            if (confirmedTeamsCount > 0 && teamsData.teamMembersEnrollmentCount > 0) {
                message = teamsData.teamMembersEnrollmentCount === 1 ?
                    S.getLocaleText("corpLandPageView.whatsNewWidget.moduleLearntByColleagues") :
                    S.getLocaleText("corpLandPageView.whatsNewWidget.modulesLearntByColleagues");
                count = teamsData.teamMembersEnrollmentCount;
                src = "learningTeamsView";
            } else if (invitedTeamsCount > 0) {
                count = invitedTeamsCount;
                message = count === 1 ? S.getLocaleText("corpLandPageView.whatsNewWidget.teamPendingConfirmation") :
                    S.getLocaleText("corpLandPageView.whatsNewWidget.teamsPendingConfirmation");
                onClickUrl = "/myLearningTeams";
            } else {
                message = S.getLocaleText("corpLandPageView.whatsNewWidget.checkRecentTeamActivity");
                count = 0;
                src = "learningTeamsView";
            }

        } else {
            if (otherTeamsCount > 0) {
                message = S.getLocaleText("corpLandPageView.whatsNewWidget.joinATeamMessage");
                onClickUrl = "/myLearningTeams";
            } else {
                message = S.getLocaleText("corpLandPageView.whatsNewWidget.createATeamMessage");
                onClickUrl = "/teams/create";
            }
        }
        return {
            ctrCls: "teams-highlight",
            highlightImage: highlightImage,
            count: count,
            message: message,
            backgroundColor: "#7d9cff",
            src: src,
            onClickUrl: onClickUrl
        }
    },
    getTotalTeamsCount: function () {
        var totalTeams = 0;
        var teamCounts = this.props.whatsNewData.teams.teamCounts;
        teamCounts.forEach(function (teamByStatus) {
            totalTeams += teamByStatus.count;
        });
        return totalTeams;
    },
    getTeamCountsOfType: function (memberStatus) {
        var teamCounts = this.props.whatsNewData.teams.teamCounts;
        var countToReturn = teamCounts.find(function (count) {
            return count.memberStatus === memberStatus
        });
        if (countToReturn) {
            return countToReturn.count
        }
        return 0;
    },

    getWhatsNewAndHighlights: function () {
        var whatsNewData = this.props.whatsNewData;
        var buzzActivityHighlight;

        if (this.props.user.isBuzzEnabled()) {
            buzzActivityHighlight = this.getBuzzActivityHighlight();
        }

        var highlights = [
            this.getActivityHighlight(),
        ];
        if (this.props.user.toDisplayExploreTab()) {
            highlights.push(this.getRecommendationHighlights());
        }
        if (this.props.user.isLearningTeamsEnabled()) {
            highlights.push(this.getTeamsHighlights());
        }

        if (buzzActivityHighlight) {
            highlights.push(buzzActivityHighlight);
        }

        if (this.props.user.isWidgetIncludedOnLearnerLandingPage("leaderboard")) {
            highlights.push({
                ctrCls: "leaderboard-highlight",
                highlightImage: "Images/illustrations/pointsEarned.svg",
                count: whatsNewData.leaderboardPointsEarned,
                message: whatsNewData.leaderboardPointsEarned === 1 ?
                    S.getLocaleText("corpLandPageView.whatsNewWidget.leaderboardPointMessage") :
                    S.getLocaleText("corpLandPageView.whatsNewWidget.leaderboardPointsMessage"),
                backgroundColor: "#3f3db8",
                src: "leaderboard"
            });
        }

        if (whatsNewData.journey.assignedJourneysCount > 0 && this.props.user.toDisplayJourneyTab()) {
            highlights.push({
                ctrCls: "journey-highlight",
                highlightImage: "Images/illustrations/whatsNewJourney.svg",
                count: whatsNewData.journey.assignedJourneysCount,
                message: whatsNewData.journey.assignedJourneysCount === 1 ?
                    S.getLocaleText("corpLandPageView.whatsNewWidget.journeyAssignedToYou") :
                    S.getLocaleText("corpLandPageView.whatsNewWidget.journeysAssignedToYou"),
                backgroundColor: "#bac8f9",
                src: "developmentPlan"
            });
        }

        var widgetOrdering = this.props.user.getLearnerLandingPageConfiguration().widgetsOrdering;
        var toShowTrending = widgetOrdering.contains("trendingView");
        if (this.props.user.toDisplayExploreTab() && whatsNewData.modules.trendingModulesCount > 0 && toShowTrending) {
            var count = whatsNewData.modules.trendingModulesCount > 50 ? 50 : whatsNewData.modules.trendingModulesCount;
            highlights.push({
                ctrCls: "trending-module-highlight",
                highlightImage: "Images/illustrations/trendingModules.svg",
                count: count,
                message: count === 1 ?
                    S.getLocaleText("corpLandPageView.whatsNewWidget.moduleTrending") :
                    S.getLocaleText("corpLandPageView.whatsNewWidget.modulesTrending"),
                backgroundColor: "#645698",
                src: "trendingView"
            });
        }
        return highlights.filter(function (data) {
            return data;
        });
    }
});
