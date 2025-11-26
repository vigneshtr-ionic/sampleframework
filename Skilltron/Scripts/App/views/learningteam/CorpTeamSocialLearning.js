Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.CorpTeamSocialLearning = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.LogglyMixin],
    propTypes: {
        ctrCls:React.PropTypes.string,
        isLoadingView: React.PropTypes.bool,
        userLimit: React.PropTypes.number,
        logInfo: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            isLoadingView: false
        };
    },

    getInitialState: function () {
        return {
            memberCollection:[],
            memberIndex: 0,
            animationEnd: false
        }
        this.timeoutValue = null;
        this.remainingInterval = null;
        this.startedTimeInterval = null;
        this.pauseAnimation = false;
        this.bubbleAnimationEnd = false;
    },

    componentDidMount: function () {
        if(!this.props.isLoadingView) {
            this.getMyTeamSocialLearningEvents();
        }
    },

    getMyTeamSocialLearningEvents: function () {
        var me = this;
        var url = Skilltron.app.AppHelper.getServerUrl("api/team/getMyTeamSocialLearningEvents");
        this.logInitialTime(this.props.user, this.props.logInfo, false,{serviceUrl: url, level: "Social Learning Event"});
        var getMyTeamMembers = new Heuristix.AjaxCaller({
            serviceUrl: url,
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                me.logLoadedTime()
                var members = JSON.parse(responseText);
                var membersWithEvents =[];
                members.forEach(function (member) {
                    member.userFullName = member.firstName + " " + member.lastName;
                    member.eventDatas = JSON.parse(member.userEventData);
                    if(member.userEventData) {
                        member.eventDatas.forEach(function (event,i) {
                           var subMember = Object.assign({},member);
                            subMember.eventData = event;
                            subMember.id = subMember.userId + "" + event.eventId;
                            membersWithEvents.push(subMember);
                        });
                    }
                });
                if(membersWithEvents.length > 0) {
                    membersWithEvents.sort(function(a,b){
                        return new Date(b.eventData.eventDate) - new Date(a.eventData.eventDate);
                    });
                    me.setState({
                        memberCollection: membersWithEvents,
                        allMembers: members,
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    }, function () {

                        if(me.state.memberCollection.length > me.props.userLimit) {
                            setTimeout(function () {
                                me.removeAnimation();
                            }, 6000);
                        }
                    })
                } else {
                    me.setState({
                        memberCollection: [],
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    }, function () {
                    })
                }
            }
        });
        getMyTeamMembers.submitRequest();
    },

    showFetchingMessage: function () {
        var users = this.getLoadingStateMockUsers();
        return (
            <div ref={"teamMembers"} className={"team-member loading-view"}>
                <Scrollbars ref="member-scrollbars">
                    {users}
                </Scrollbars>
            </div>
        )
    },

    fadeOut: function() {
        this.bubbleAnimationEnd = true;
        if(!this.pauseAnimation) {
            this.setState({
                animationEnd: true
            })
        }
    },

    startAnimation: function (e) {
        var me = this;
        var memberIndex = this.state.memberIndex;
        if (e.propertyName == 'transform') {
            this.bubbleAnimationEnd = false;
            var newMemberIndex = (((memberIndex + me.props.userLimit) >= me.state.memberCollection.length) ? 0 : memberIndex + me.props.userLimit);
            me.setState({
                memberIndex: newMemberIndex,
                animationEnd: false
            });
            setTimeout(function () {
                me.removeAnimation();
            }, 6000);
        }
    },

    stopAnimation:function () {
       this.pauseAnimation = true;
    },

    startAnimationOnMouseLeave:function () {

        this.pauseAnimation = false;
        if(this.bubbleAnimationEnd) {
            this.setState({
                animationEnd: true
            })
        }
    },

    showData: function () {
        var users = this.getTeamMembers();
        var isAnimationRepeating = this.state.memberCollection.length > this.props.userLimit;
        return (
            <div ref={"teamMembers"} className={"team-member {0}".format(this.state.animationEnd ? "fade-to-right": "fade-in")} onMouseOver={isAnimationRepeating? this.stopAnimation : Utils.emptyFn} onMouseLeave={isAnimationRepeating ? this.startAnimationOnMouseLeave : Utils.emptyFn} onTransitionEnd={this.startAnimation}>
                {users}
            </div>
        )
    },

    showEmptyData: function () {
        return (
            <div className={"row team-row full-height"}>
                <div className="widget-empty-content-ctr">
                    <img className="widget-empty-content-image" src="Images/illustrations/coursesByColleague.svg"/>
                    <div className={"widget-empty-content-msg"}>{S.getLocaleText("teamsView.NoMemberEventsMessage")}</div>
                </div>
            </div>);
    },

    getLoadingStateMockUsers: function () {
        var myTeam = [];
        var previousTop = 0;
        var memberPositions = Skilltron.model.LearningTeam.MemberPositions;
        for(var i =0; i <this.props.userLimit;i++) {
            myTeam.push(
                <div className={"my-team-member show-loading-placeholder"} key={i} style={{left:memberPositions[i].left,top:previousTop+"%"}}>
                    <div className="round-thumbnail thumbnail-team-member member "
                    /> </div> );

            previousTop = previousTop + this.getRandomInteger(8,12);
        }
        return myTeam;
    },

    getTeamMembers: function () {
        var myTeam = [];
        var j = 0;
        var isAnimationRepeating = this.state.memberCollection.length > this.props.userLimit
        var memberPositions = Skilltron.model.LearningTeam.MemberPositions;
        this.state.memberCollection.forEach(function (user,i) {
            var imageUrl = user.profilePic ? Skilltron.app.SimpleFileHelper.getThumbnailUrl(user.profilePic) : null;
            var member  = <SkilltronUI.util.ThumbnailImage key={user.id}
                                                           imageUrl={imageUrl}
                                                           renderText={user.userFullName}
                                                           ctrCls={"thumbnail-team-member member"} />;
            if ((this.state.memberIndex <= i) && (i < (this.state.memberIndex  + this.props.userLimit))) {
                var randomHeight = this.getRandomInteger(80,100);
                var animationStyle = {
                    left: memberPositions[j].left,
                    top: memberPositions[j].top
                };
                myTeam.push (
                    <div key={user.id} className={"my-team-member run-animation bubble {0}".format("my-team-member"+(j+1))} style={animationStyle} onAnimationEnd={isAnimationRepeating ? this.fadeOut: this.removeAnimation} >
                        {member}
                        {user.eventData ?
                            <div className={"member-notification {0}".format(memberPositions[j].class)}>
                                {this.getMemberEventDetails(user)}
                            </div> : ""
                        }
                    </div>);
                j++;
            }
        },this);

        var myTeamContainer = (<div className={"my-team-container"}>
            {myTeam}
        </div>);

        return myTeamContainer;
    },

    removeAnimation: function () {
        var list = $(".my-team-member").toArray();
        for(var i = 0;i < list.length;i++) {
            $(list[i]).removeClass("run-animation");
        }
    },

    getRandomInteger: function (max,min) {
        return Math.floor(Math.random()*(max-min+1)+min);
    },


    getMemberEventDetails: function (member) {
        var toRender = "";
        switch (member.eventData.eventType) {
            case Skilltron.model.MyTeamMemberEventTypes.MODULE_COMPLETION :
                toRender = <div className={"member-event"}>
                    <div className={"event-text-container"}>
                        <div className={"event-text"}>
                           <span>{member.userFullName}</span> completed  <span className={"event-name module-name"} title={member.eventData.eventName} onClick={this.getModuleDetails.bind(null,member.eventData)}>{" ({0})".format(member.eventData.eventName)} </span>
                        </div>
                    </div>
                </div>
                break;
            case Skilltron.model.MyTeamMemberEventTypes.MODULE_ENROLLMENT :
                toRender =  <div className={"member-event"}>
                    <div className={"event-text-container"}>
                        <div className={"event-text"}>
                            <span>{member.userFullName}</span> enrolled for <span className={" event-name module-name"} title={member.eventData.eventName} onClick={this.getModuleDetails.bind(null,member.eventData)}>{" ({0})".format(member.eventData.eventName)} </span>
                        </div>
                    </div>
                </div>
                break;
            case Skilltron.model.MyTeamMemberEventTypes.QUIZ_COMPLETION:
                toRender =  <div className={"member-event"}>
                    <div className={"event-text-container"}>
                        <div className={"event-text"}>
                            <span>{member.userFullName}</span> scored 100% on a quiz in<span className={"event-name"} title={member.eventData.eventName}>{" ({0})".format(member.eventData.eventName)} </span>
                        </div>
                    </div>
                </div>
                break;
            case Skilltron.model.MyTeamMemberEventTypes.BUZZ_POSTED :
                if (this.props.user.isBuzzEnabled()) {
                    toRender = <div className={"member-event"}>
                        <div className={"event-text-container"}>
                            <div className={"event-text"}>
                                <span>{member.userFullName}</span> posted <span className={"event-name"}
                                                                                title={member.eventData.eventName}>{" ({0})".format(member.eventData.eventName)} </span>
                            </div>
                        </div>
                    </div>
                }
                break;
            case Skilltron.model.MyTeamMemberEventTypes.BUZZ_COMMENTED :
                toRender =  <div className={"member-event"}>
                    <div className={"event-text-container"}>
                        <div className={"event-text"}>
                            <span>{member.userFullName}</span> replied for <span className={"event-name"} title={member.eventData.eventName}>{" ({0})".format(member.eventData.eventName)} </span>
                        </div>
                    </div>
                </div>
                break;
        }
        return toRender;
    },


    getModuleDetails :  function (event) {
        var moduleId= event.eventId;
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: "Fetching detail..."});
        var getSharedModule = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSharedModuleForExploration/{0}".format(moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (response) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var moduleResponse = JSON.parse(response);
                if (moduleResponse.errorCode && moduleResponse.errorCode === Skilltron.model.skill.LearnerSkillModule.accessabilityErrorCodes.NOT_ACCESSIBLE) {
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: S.getLocaleText("teamsView.accessabilityNoPermission"),
                        okButtonClickHandler: Utils.emptyFn
                    });
                } else {
                    var moduleData = new Skilltron.model.skill.SkillModule(moduleResponse.moduleData);
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: (
                            <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay"}>
                                <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                                                                                            enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                                                                                            onPopupclose={Utils.emptyFn}
                                                                                            onModuleOpen={Utils.emptyFn}
                                                                                            user={me.props.user}/>
                            </SkilltronUI.util.LocalizedOverlay>
                        )
                    });
                }

            }
        });
        getSharedModule.submitRequest();
    }
});
