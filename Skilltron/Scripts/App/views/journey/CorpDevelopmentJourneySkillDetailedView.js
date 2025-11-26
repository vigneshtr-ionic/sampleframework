import LearnerNavigationHelper from "../../helpers/Learner/LearnerNavigationHelper";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.developmentjourney");

SkilltronUI.view.corporate.developmentjourney.CorpDevelopmentJourneySkillDetailedView = React.createClass({

    propTypes: {
        skillDetails:React.PropTypes.object.isRequired,
        journeyData: React.PropTypes.object,
        user: React.PropTypes.object,
        onElementUpdate: React.PropTypes.func,
        onTriggerUpdate: React.PropTypes.func,
        trackingKey: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            user: {},
            onElementUpdate: Utils.emptyFn,
            onTriggerUpdate: Utils.emptyFn,
            trackingKey: Skilltron.app.AppHelper.getGuid()
        }
    },

    getInitialState: function () {
        return {
            skillDetails: this.props.skillDetails
        }
    },

    render: function () {
        // Below logic is for stripping out the seconds from "5 hrs 30 mins 30 secs"
        var learnerHoursCompletedSecs = this.state.skillDetails.completedLearningHours*60*60 - (this.state.skillDetails.completedLearningHours*60*60 % 60),
            targetLearningHoursSecs = this.state.skillDetails.targetLearningHours*60*60 - (this.state.skillDetails.targetLearningHours*60*60 % 60);
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}> <div className={"skill-details-view"}>
                <AppButton buttonCls="close-alert-button"
                           buttonIconCls="icon-close-delete"
                           clickHandler={this.props.onHideSkillDetailedView}/>
                <div className={"skill-header"}>
                    {this.state.skillDetails.skillName || this.state.skillDetails.name}
                </div>
                <div className={"skill-details--ctr"}>
                    <Scrollbars  ref={"skill-detail-scroll"} >
                        <div className={"skill-details-ctr"}>
                            <div className={"skill-user-stat"}>
                                <div className={"skill-user-progress"}>
                                    <div className={"progress-header"}>{S.getLocaleText("skillDetailedView.journey.yourProgress")}</div>
                                    <div className={"progress-msg"}>{S.getLocaleText("skillDetailedView.journey.whereYouStand")}</div>
                                </div>
                                <div className={"user-skill-details"}>
                                    <div className={"user-skill-score skill-detail-box"}>
                                        <div className={"header"}>
                                            {S.getLocaleText("skillDetailedView.journey.skillScore")}
                                        </div>
                                        <div className={"content"}>
                                            <div className={"content-values"}> {Math.round(this.state.skillDetails.currentSkillScore)} <div className={"content-present"}>/ 100</div> <br/></div>
                                            <div className={"content-beginning"}>{S.getLocaleText("skillDetailedView.journey.scoreBeginning").format(this.state.skillDetails.initialSkillScore)}</div>
                                        </div>
                                    </div>
                                    <div className={"user-skill-completion skill-detail-box"}>
                                        <div className={"header"}>
                                            {S.getLocaleText("skillDetailedView.journey.completion")}
                                        </div>
                                        <div className={"completion-content content"}>
                                            {this.state.skillDetails.completionPercentage > 0 ? "{0}%".format(this.state.skillDetails.completionPercentage > 100 ? "100+" : this.state.skillDetails.completionPercentage) : "-"}
                                        </div>
                                    </div>
                                    {targetLearningHoursSecs === 0 ? "" :
                                        <div className={"user-skill-learning skill-detail-box"}>
                                            <div className={"header"}>
                                                {S.getLocaleText("skillDetailedView.journey.learningHours")}
                                            </div>
                                            <div className={"learning-content content"}>
                                                {learnerHoursCompletedSecs > 0 ? Skilltron.app.DateHelper.getFormatedToHrsMinsString(learnerHoursCompletedSecs) : "0"}
                                                <div className={"content-present"}>/ {Skilltron.app.DateHelper.getFormatedToHrsMinsString(targetLearningHoursSecs)}</div>
                                            </div>
                                        </div>
                                    }
                                </div>
                            </div>
                            {this.state.skillDetails.mandatoryLearning.length > 0 || this.state.skillDetails.recommendedLearning.length > 0 ?  <div className={"detail-view"}>
                                <div className={"detail-content"}>
                                    {this.state.skillDetails.mandatoryLearning.length > 0 ? <div className={"mandatory-modules-ctr"}>
                                        <div className={"mandatory-header"}>
                                            {S.getLocaleText("skillDetailedView.journey.mandatorySKill")}
                                        </div>
                                        <div className={"mandatory-modules"}>
                                            <SkilltronUI.util.HorizontalScroller ctrCls="mandatory-scroll">
                                                <div  className={"mandatory-mod new-journey-module"}>
                                                    {this.getMandatoryItems()}
                                                </div>
                                            </SkilltronUI.util.HorizontalScroller>
                                        </div>
                                    </div> : ""}
                                    {this.state.skillDetails.recommendedLearning.length > 0 ? <div className={"recommended-modules-ctr "}>
                                        <div className={"recommended-header detail-header"}>
                                            <div className={"detail-msg"}>
                                                <div className={"detail-header-msg"}>{this.state.skillDetails.recommendedLearning.length === 1 ? S.getLocaleText("skillDetailedView.journey.recommendation_1").format(this.state.skillDetails.recommendedLearning.length) :S.getLocaleText("skillDetailedView.journey.recommendations").format(this.state.skillDetails.recommendedLearning.length)}</div>
                                                <div className={"detail-header-content"}>
                                                    {S.getLocaleText("skillDetailedView.journey.closerToTarget")}
                                                </div>
                                            </div>
                                            <div className={"info-ctr"}>
                                                <AppIcon isNewIcon={true} iconCls={"corp-info-icon"} ctrCls={"info-icon"}/>
                                                <div className={"permission-ctr"}>
                                                    {S.getLocaleText("skillDetailedView.journey.recommendedInfo")}
                                                </div>
                                            </div>
                                        </div>
                                        <div className={"recommended-modules"}>
                                            <SkilltronUI.util.HorizontalScroller ctrCls="recommended-module-scroller">
                                                <div  className={"recommended-module new-journey-module"}>
                                                    {this.getRecommendedItems()}
                                                </div>
                                            </SkilltronUI.util.HorizontalScroller>
                                        </div>
                                    </div> : ""}
                                </div>
                            </div> : ""}
                        </div></Scrollbars>
                </div>
            </div></SkilltronUI.util.LocalizedOverlay>
       );
    },


    getMandatoryItems: function () {
        var itemsToRender = [];
        if(this.state.skillDetails.mandatoryLearning.length > 0 ) {
            this.state.skillDetails.mandatoryLearning.forEach(function (item,i) {
                itemsToRender.push(<SkilltronUI.view.exploration.ModuleExplorationItemView key={"{0}-{1}-1".format(item.moduleId, i)}
                                                                                           user={this.props.user}
                                                                                           moduleData={item}
                                                                                           onModuleItemClick={this.assignModule}/>)
            },this);

        }
        return itemsToRender;
    },

    getRecommendedItems: function () {
        var itemsToRender = [];
        if(this.state.skillDetails.recommendedLearning.length > 0 ) {
            this.state.skillDetails.recommendedLearning.forEach(function (item,i) {
                itemsToRender.push(<div className={"recommended-item"}>
                    <SkilltronUI.view.exploration.ModuleExplorationItemView
                        key={"{0}-{1}-1".format(item.moduleId, i)}
                        user={this.props.user}
                        moduleData={item}
                        onModuleItemClick={this.assignModule}/></div>)
            },this);
        }
        return itemsToRender;
    },


    assignModule: function (journeyElement) {
        this.setState({
            assignmentConfirmation: false,
            currentJourneyElement: null
        });
        if(journeyElement.isArtifact()) {
            if(!journeyElement.isEnrolledAlready) {
                Skilltron.app.AppHelper.showUserAlert({
                    messageText: (
                        <SkilltronUI.util.LocalizedOverlay ctrCls={"module-detail-overlay full-app-overlay"}>
                            <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={journeyElement}
                                                                                        onModuleOpen={this.showArtifact}
                                                                                        user={this.props.user}
                                                                                        viewSource={Skilltron.model.Artifact.ViewSource.JOURNEY}/>
                        </SkilltronUI.util.LocalizedOverlay>
                    )
                });
            } else {
                this.showArtifact(journeyElement,Skilltron.model.Artifact.ViewSource.JOURNEY);
            }
        } else {
            this.getModuleDetails(journeyElement.moduleId)
        }
    },


    showArtifact: function(module, viewSource) {
        var url =module.getShareUrl(viewSource, false)
        Skilltron.app.AppHelper.navigateToUrl(url);
    },

    getModuleDetails :  function (moduleId) {
        var me = this;
        this.props.onTriggerUpdate(false);
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("skillDetailedView.journey.fetchingDetailLabel")});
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
                            <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay module-detail-overlay"}>
                                <SkilltronUI.view.exploration.ModuleExplorationDetailedView moduleData={moduleData}
                                                                                            enrolledBatchId={(moduleData.batchInfo) ? moduleData.batchInfo.batchId : 0}
                                                                                            onModuleOpen={me.openModule.bind(null,moduleData)}
                                                                                            onEnrolled={me.setUpdate}
                                                                                            isJourneyMode={true}
                                                                                            user={me.props.user}/>
                            </SkilltronUI.util.LocalizedOverlay>
                        )
                    });
                }

            }
        });
        getSharedModule.submitRequest();
    },

    openModule: function (journeyElement) {
        if (journeyElement.isMOOCMOdule()) {
            LearnerNavigationHelper.getMoocModuleUrlForJourney(journeyElement).then(({partnerRedirectUrl, isHostedModule})=>{
                journeyElement.partnerRedirectUrl = partnerRedirectUrl;
                this.checkAndSetProgressForMOOCModule(journeyElement);
                if(isHostedModule){
                    Skilltron.app.AppHelper.navigateToUrl(partnerRedirectUrl);
                } else {
                    window.open(partnerRedirectUrl);
                }
            }).catch(error=> console.error(error));
        } else if (journeyElement.isLiveModule()) {
            this.viewClass(journeyElement, this.props.liveConfig);
        } else if(journeyElement.isArtifact()) {
            Skilltron.app.AppHelper.navigateToUrl(journeyElement.getShareUrl(Skilltron.model.Artifact.ViewSource.JOURNEY, false));
        }
        else{
            Skilltron.app.AppHelper.navigateToUrl("/module/{0}".format(journeyElement.moduleId));
        }
    },

    checkAndSetProgressForMOOCModule: function (journeyElement) {
        if(journeyElement.completionPercentage === 0) {
            var me = this;
            var moduleId = journeyElement.moduleId;
            var updateCompletionPercentage = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/updateCompletionProgress?moduleId={0}".format(moduleId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (resp) {
                    var response = JSON.parse(resp);
                    if (response) {
                        journeyElement.completionPercentage = 1;
                    }
                }
            });
            updateCompletionPercentage.submitRequest();
        }
    },


    setUpdate: function (moduleData) {
        this.props.onTriggerUpdate(true);
        var me = this;
        var apiUrl = Skilltron.app.AppHelper.getSkillLearningServiceAPIUrl("api/journeys/{0}/moduleEnrollmentTracking?skillId={1}&moduleId={2}&moduleType={3}&trackingKey={4}".format(me.props.journeyId,moduleData.skillId,moduleData.moduleId,moduleData.moduleType,me.props.trackingKey))
        var moduleEnrollmentTracking = new Heuristix.AjaxCaller({
            serviceUrl: apiUrl,
            headers: [{ name: "Access-Token", value: Skilltron.app.StaticDataHelper.getDataFromCache("accessToken") }],
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            excludeCredentials: true,
            callback: function (responseText) {
                var resp = JSON.parse(responseText);
            }
        })
        moduleEnrollmentTracking.submitRequest();
    }

});
