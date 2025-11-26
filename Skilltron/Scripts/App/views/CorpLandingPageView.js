Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CorpLandingPageView = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        viewType: React.PropTypes.number,
        entityId: React.PropTypes.number,
        programId: React.PropTypes.number.isRequired,
        programCategoryId: React.PropTypes.number,
    },

    getDefaultProps: function () {
        return {
            viewType: V.WelcomeViewTypes.DEFAULT,
            entityId: 0,
            childCount: 2
        };
    },

    getInitialState: function () {
        var isCorpLearner = !this.props.user.isK12Segment() && Skilltron.model.User.isLearner(this.props.userContext);
        return {
            showUserListing: false,
            programName: "",
            programDeliveryModel: 0,
            rightPaneItemShown: isCorpLearner ? 3 : 1 // State variable for accordian view
        };
    },

    /*
     getInitialState: function () {
     var childClassInfo = this.getChildOccupancyCls(this.props.viewType);
     return {
     viewState: this.props.viewType,
     child1OccupancyCls: childClassInfo.child1OccupancyCls,
     child2OccupancyCls: childClassInfo.child2OccupancyCls
     };
     },
     */

    render: function () {
        var isCorpLearner = !this.props.user.isK12Segment() && Skilltron.model.User.isLearner(this.props.userContext)

        var toRender;
        switch (this.props.viewType) {
            case V.WelcomeViewTypes.DEFAULT:
                var userListing = "", programSidebarCls = this.state.showUserListing ? "" : "clickable";
                if (this.state.showUserListing) {
                    userListing = (
                        <SkilltronUI.view.programs.ProgramsUserListing programId={this.props.programId}
                                                                       ctrCls="program-user-listing"
                                                                       closeHandler={this.closeHandler}/>);
                }

                // for k12 or corp learner hide this
                if (this.props.user.isK12Segment() || Skilltron.model.User.isLearner(this.props.userContext)) {
                    programSidebarCls += " hide";
                }

                toRender = (
                    <div className="v-span-viewport-below-top-bar">
                        {this.props.programId === 0 ? "" :
                            <SkilltronUI.view.programs.ProgramsUserBarView ctrCls={programSidebarCls}
                                                                           user={this.props.user}
                                                                           programId={this.props.programId}
                                                                           onProgramFetch={this.setProgramInfo}
                                                                           clickHandler={this.showProgramUserListing}/>
                        }
                        <div className="gr-part">
                            <AppButton buttonCls={"hierarchy-back-button " + (isCorpLearner ? "hide" : "")}
                                       buttonIconCls="icon-back" clickHandler={this.backToPrograms}/>
                            <SkilltronUI.view.skills.SkillsView
                                uiStateId={this.props.programId + "-programpage-skillslistview"}
                                ctrCls={"gr-larger-part {0}".format(this.state.showUserListing ? "hide" : "")}
                                programId={this.props.programId}
                                programName={this.state.programName}
                                viewState={this.getRenderViewStateForSkills()}
                                user={this.props.user}
                                userContext={this.props.userContext}
                                includeProgramNameOnSkills={isCorpLearner}
                                key={"skill-{0}".format(this.props.userContext)}/>
                            {this.getRightPaneContent()}
                            {userListing}
                        </div>
                    </div>);
                break;
            case V.WelcomeViewTypes.SKILL_ADDITION:
                toRender =
                    <SkilltronUI.view.skills.SkillsView ctrCls="v-span-viewport-below-top-bar gr-full-width"
                                                        programId={this.props.programId}
                                                        programCategoryId={this.props.programCategoryId}
                                                        viewState={this.getRenderViewStateForSkills()}
                                                        user={this.props.user} userContext={this.props.userContext}
                                                        key={this.props.userContext}/>;
                break;
            case V.WelcomeViewTypes.SKILL_EDIT:
                toRender =
                    <SkilltronUI.view.skills.SkillsView ctrCls="v-span-viewport-below-top-bar gr-full-width"
                                                        programId={this.props.programId}
                                                        subjectId={this.props.entityId}
                                                        viewState={4}
                                                        user={this.props.user} userContext={this.props.userContext}
                                                        key={this.props.userContext}/>;
                break;
            case V.WelcomeViewTypes.BUZZPOST_CREATION:
            case V.WelcomeViewTypes.BUZZPOST_EDIT_VIEW:
                var landingPageCSS = isCorpLearner ? "from-landing-page" : "";
                toRender =
                    <SkilltronUI.view.buzz.BuzzView
                        ctrCls={"v-span-viewport-below-top-bar gr-full-width {0}".format(landingPageCSS)}
                        viewState={this.getRenderViewStateForBuzz()}
                        incomingBuzzPostId={this.props.entityId}
                        programId={this.props.programId}
                        buzzType={this.props.buzzType}
                        key={this.props.entityId}
                        user={this.props.user} userContext={this.props.userContext}/>;
                break;
        }

        return toRender;
    },

    setProgramInfo: function (programInfo) {
        this.setState({
            programName: programInfo.name,
            programDeliveryModel: programInfo.deliveryModel
        });
    },

    getRightPaneContent: function () {
        var isStudent = this.props.user.isK12Segment() && Skilltron.model.User.isLearner(this.props.userContext),
            isTeacherOrStudent = this.props.user.isK12Segment() && (isStudent || Skilltron.model.User.isTeacher(this.props.userContext)),
            isCorpLearner = !this.props.user.isK12Segment() && Skilltron.model.User.isLearner(this.props.userContext);
        var toRender;
        if (isTeacherOrStudent && this.state.programDeliveryModel === 0) {
            toRender = <div className="gr-smaller-part program-details-right-pane"/>;
        } else if (isTeacherOrStudent && this.state.programDeliveryModel === Skilltron.model.Program.DeliveryModels.ONLINE_EDU) {
            var leaderBoard = "";
            if(isStudent) {
                leaderBoard = (<div className={"right-pane-item-heading " + (this.state.rightPaneItemShown === 3 ? "active" : "")}
                     onClick={this.switchRightPaneItem} data-rightpaneitem={3}>
                    {S.getLocaleText("corpLandPageView.leaderBoard")}
                </div>);

            }
            toRender = (
                <div className="gr-smaller-part program-details-right-pane">
                    <div className={"right-pane-item-heading " + (this.state.rightPaneItemShown === 1 ? "active" : "")}
                         onClick={this.switchRightPaneItem} data-rightpaneitem={1}>
                        {S.getLocaleText("corpLandPageView.upcomingClassesTitle")}
                    </div>
                    {this.state.rightPaneItemShown === 1 ?
                        <SkilltronUI.view.courses.UpcomingClassesView
                            key={"rightpane-classes-{0}".format(this.props.userContext)}
                            ctrCls={isStudent? "stud-cls":""}
                            user={this.props.user}
                            programId={this.props.programId}/> : ""
                    }
                    <div className={"right-pane-item-heading " + (this.state.rightPaneItemShown === 2 ? "active" : "")}
                         onClick={this.switchRightPaneItem} data-rightpaneitem={2}>
                        {Skilltron.app.TerminologyHelper.curateTerms("{term_buzz_*}")}
                    </div>
                    {this.state.rightPaneItemShown === 2 ?
                        <SkilltronUI.view.buzz.BuzzView uiStateId={this.props.programId + "-programpage-buzzview"}
                                                        ctrCls={"buzz-home-container " + (this.state.showUserListing ? "hide" : "") + (isStudent? "stud-cls":"")}
                                                        viewState={this.getRenderViewStateForBuzz()}
                                                        programId={this.props.programId}
                                                        user={this.props.user}
                                                        userContext={this.props.userContext}
                                                        key={"rightpane-buzz-{0}".format(this.props.userContext)}/> : ""
                    }
                    {leaderBoard}
                    {this.state.rightPaneItemShown === 3 ?
                        <SkilltronUI.view.leaderboard.LeaderboardView user={this.props.user} programId={this.props.programId}
                                                                      userContext={this.props.userContext}/> : ""}
                </div>
            );
        } else if (isCorpLearner) {
            toRender = (
                <div className="gr-smaller-part program-details-right-pane">
                    <div className={"right-pane-item-heading " + (this.state.rightPaneItemShown === 3 ? "active" : "")}
                         onClick={this.switchRightPaneItem} data-rightpaneitem={3}>
                        {"Your To-Do"}
                    </div>
                    {this.state.rightPaneItemShown === 3 ?
                        <SkilltronUI.view.skills.MyToDoListing
                            key={"rightpane-todolisting-{0}".format(this.props.userContext)}
                            user={this.props.user}
                            programId={this.props.programId}/> : ""
                    }
                    <div className={"right-pane-item-heading " + (this.state.rightPaneItemShown === 2 ? "active" : "")}
                         onClick={this.switchRightPaneItem} data-rightpaneitem={2}>
                        {Skilltron.app.TerminologyHelper.curateTerms("{term_buzz_*}")}
                    </div>
                    {this.state.rightPaneItemShown === 2 ?
                        <SkilltronUI.view.buzz.BuzzView uiStateId={this.props.programId + "-programpage-buzzview"}
                                                        ctrCls={"buzz-home-container " + (this.state.showUserListing ? "hide" : "")}
                                                        viewState={this.getRenderViewStateForBuzz()}
                                                        programId={this.props.programId}
                                                        user={this.props.user}
                                                        userContext={this.props.userContext}
                                                        key={"rightpane-buzz-{0}".format(this.props.userContext)}/> : ""
                    }
                </div>
            );
        } else {
            toRender = (
                <div
                    className={"gr-smaller-part program-details-right-pane only-buzz-feed " + (this.state.showUserListing ? "hide" : "")}>
                    <SkilltronUI.view.buzz.BuzzView uiStateId={this.props.programId + "-programpage-buzzview"}
                                                    ctrCls={"gr-smaller-part " + (this.state.showUserListing ? "hide" : "")}
                                                    viewState={this.getRenderViewStateForBuzz()}
                                                    programId={this.props.programId}
                                                    user={this.props.user}
                                                    userContext={this.props.userContext}
                                                    key={"buzz-{0}".format(this.props.userContext)}/>
                </div>);
        }
        return toRender;
    },

    updateBuzzType: function (buzzType) {
        this.setState({
            currentBuzzType: buzzType
        });
    },

    switchRightPaneItem: function (e) {
        var selectedRightPaneItem = parseInt(e.currentTarget.getAttribute("data-rightpaneitem"));
        if (selectedRightPaneItem === this.state.rightPaneItemShown) {
            return; // Do nothing
        }
        console.log(this.state)
        this.setState({
            rightPaneItemShown: selectedRightPaneItem
        });
    },

    backToPrograms: function () {
        var url = this.props.user.getStartPageForUser(this.props.userContext);
        Skilltron.app.AppHelper.navigateToUrl(url, true);
    },

    getRenderViewStateForSkills: function () {
        return this.props.viewType === V.WelcomeViewTypes.SKILL_ADDITION ? 2 : 1;
    },

    getRenderViewStateForBuzz: function () {
        var toReturn = 1;
        if (this.props.viewType === V.WelcomeViewTypes.BUZZPOST_CREATION ||
            this.props.viewType === V.WelcomeViewTypes.BUZZPOST_EDIT_VIEW) {
            toReturn = 2;
        }
        return toReturn;
    },

    showProgramUserListing: function () {
        this.setState({
            showUserListing: true
        });
    },

    closeHandler: function () {
        this.setState({
            showUserListing: false
        });
    },

    enlargeMe: function (childNumber, callback) {
        var newState = {};
        newState["child{0}OccupancyCls".format(childNumber)] = "gr-full-width";

        var nextChildNumber = childNumber + 1;
        if (nextChildNumber > this.props.childCount) {
            nextChildNumber = nextChildNumber % this.props.childCount;
        }
        newState["child{0}OccupancyCls".format(nextChildNumber)] = "hide";

        this.setState(newState, callback || Utils.emptyFn);
    },

    restoreMe: function (callback) {
        var originalState = Utils.extend({}, this.getInitialState());
        this.setState(originalState, callback || Utils.emptyFn);
    }

});
