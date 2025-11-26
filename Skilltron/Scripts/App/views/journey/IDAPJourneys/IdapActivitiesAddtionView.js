Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.IdapActivitiesAddtionView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        user: React.PropTypes.object,
        userContext: React.PropTypes.number,
        idapDocument: React.PropTypes.object,
        onDataUpdate: React.PropTypes.func,
        onJourneyUpdate: React.PropTypes.func,
        onStateUpdate: React.PropTypes.func,
        allowedSkills: React.PropTypes.array,
        journeyData: React.PropTypes.object,
        moduleList: React.PropTypes.array,
        onJourneyViewSelection: React.PropTypes.func
    },

    getInitialState: function () {
        return {
            viewState: 1,
            allowedSubElements: this.props.allowedSkills,
            journeyData: this.props.journeyData,
            moduleList: this.props.moduleList,
            showCommentBox: false,
            currentConvoActivity: null,
            currentConvoActivityType: 0,
            showCompletionConfirmation: false,
            otherUserInfo: null,
            selectedSkillId: 0,
            onJourneyViewSelection: Utils.emptyFn
        }
    },

    showEmptyData: function () {

    },

    showFetchingMessage: function () {
        return this.getCenteredMessageDisplay("fetching-message ", "Fetching IDAP activity details...", true);
    },

    componentDidMount: function () {
        this.getUserInfo();
        Skilltron.app.AppHelper.bind("eduflow:addToJourneyHandler", this.updateJourneyElements);
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("eduflow:addToJourneyHandler", this.updateJourneyElements);
    },

    showData: function () {
        var toRender = "", journeyCls = "";
        var idapDocument = this.props.idapDocument;
        var idapData = idapDocument.idapData;
        var canAdd = ((typeof idapData.idapStatus === "undefined" || (idapData.idapStatus === Skilltron.model.Journey.Status.DRAFT ||
            idapData.idapStatus === Skilltron.model.Journey.Status.REJECTED && (idapDocument.userId === this.props.user.userId))
            || (idapDocument.userId !== this.props.user.userId && idapData.idapStatus === Skilltron.model.Journey.Status.SUBMITTED)));

        var backBtn = "";

        if (this.state.viewState === 1) {
            toRender = <div className={"idap-activities-view"}>
                <div className={"activity activity-experiences"}>
                    <div className={"add-section"}>
                        <div className={"section-heading"}>
                            <span className={"heading-bold"}>Experiences</span>
                            <div className={"heading-icon"}
                                 title={"Workplace Learning - Learning through day to day tasks, challenges, problem solving and practice"}>
                                <AppIcon iconCls="icon-info"/>
                            </div>
                        </div>
                        {canAdd && <AppButton
                            buttonLabel={"Add"}
                            buttonIconCls={"icon-add2"}
                            buttonData={1}
                            clickHandler={this.addActivityRow}/>}
                    </div>
                    {this.renderHeaderRow()}
                    {this.renderActivities(1)}
                </div>
                <div className={"activity activity-exposures"}>
                    <div className={"add-section"}>
                        <div className={"section-heading"}>
                            <span className={"heading-bold"}>Exposure Activities</span>
                            <div className={"heading-icon"}
                                 title={"Social Learning – Social and collaborative learning with peers, role models & coaches "}>
                                <AppIcon iconCls="icon-info"/>
                            </div>
                        </div>
                        {canAdd && <AppButton
                            buttonLabel={"Add"}
                            buttonIconCls={"icon-add2"}
                            buttonData={2}
                            clickHandler={this.addActivityRow}/>}
                    </div>
                    {this.renderHeaderRow()}
                    {this.renderActivities(2)}
                </div>
                <div className={"activity activity-education"}>
                    <div className={"add-section"}>
                        <div className={"section-heading"}>
                            <span className={"heading-bold"}>Education Activities</span>
                            <div className={"heading-icon"}
                                 title={"Learning through Formal Training-Overall self-development through blended learning such as courses and certification"}>
                                <AppIcon iconCls="icon-info"/>
                            </div>
                        </div>
                        {(canAdd && (idapDocument.userId === this.props.user.userId)) && <AppButton
                            buttonLabel={"Add"}
                            buttonIconCls={"icon-add2"}
                            buttonData={3}
                            clickHandler={this.addActivityRow}/>}
                    </div>
                    {this.renderEducationHeaderRow()}
                    {this.renderActivities(3)}
                </div>
                {this.renderConvoPopup()}
            </div>
        } else if (this.state.viewState === 2) {
            journeyCls = "journey-view journey-modules-view";
            var allowedSkillIds = idapDocument.idapData.developmentAreas.map(function (developmentArea) {
                return developmentArea.skillId;
            });
            toRender = <SkilltronUI.view.JourneyView journeyId={this.props.idapDocument.journeyId} journeyView={2}
                                                     rightPaneViewState={(idapData.idapStatus === Skilltron.model.Journey.Status.APPROVED) ? 1 : 2}
                                                     learnerUserId={this.props.idapDocument.userId}
                                                     allowedSkillIds={allowedSkillIds}
                                                     userContext={this.props.userContext} user={this.props.user}
                                                     onCancel={this.backToIdap}
                                                     onSequenceUpdate={this.backToActivityListing}/>
            backBtn = <AppButton
                buttonIconCls={"icon-close-delete"}
                buttonCls={"secondary-button back-to-idap"}
                clickHandler={this.backToActivityListing}/>;
        }
        return <div className={"idap-journey-view " + journeyCls}>
            {toRender}
            {backBtn}
        </div>
    },

    updateIDAPState: function (parameters) {
        var me = this;
        var getIdapDataOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/updateIdapData/false"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify({data: parameters}),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                if (data !== "") {
                    var response = JSON.parse(data);
                    me.props.onDataUpdate(parameters);
                }
            }
        });
        getIdapDataOperation.submitRequest();
    },


    hideConvoPopup: function () {
        this.setState({
            currentConvoActivityType: 0,
            currentConvoActivity: null
        })
    },


    renderConvoPopup: function () {
        var currentActivity = this.state.currentConvoActivity;
        if (currentActivity === null)
            return "";
        var currentSkill = this.state.allowedSubElements.find(function (element) {
            return element.skillId === currentActivity.goalElement;
        });
        return <SkilltronUI.view.IDAPActivityConversationView otherUserInfo={this.state.otherUserInfo}
                                                              idapDocument={this.props.idapDocument}
                                                              currentConvoActivity={currentActivity}
                                                              currentConvoActivityType={this.state.currentConvoActivityType}
                                                              user={this.props.user}
                                                              onClose={this.hideConvoPopup}
                                                              userContext={this.props.userContext}
                                                              currentSkillName={(currentSkill) ? currentSkill.name : ""}
                                                              onStateUpdate={this.updateIDAPState}/>;
    },

    updateJourneyElements: function (e, moduleData) {
        var moduleList = this.state.moduleList;
        moduleList.push(moduleData);
        this.setState({
            moduleList: moduleList
        });
    },

    backToIdap: function () {
        this.setState({
            viewState: 1
        });
    },

    backToActivityListing: function () {
        this.setState({
            viewState: 1
        }, function () {
            this.getJourneyDetail();
        });
    },

    renderHeaderRow: function () {
        return <div className={"heading-row"}>
            <div className={"col-xs-3 goal-element"}>
                Development Goal
            </div>
            <div className={"col-xs-3 goal-description"}>
                Description
            </div>
            <div className={"col-xs-3 goal-measure"}>
                Measure of Success
            </div>
            <div className={"col-xs-2 goal-timeline"}>
                Timeline (Start-End)
            </div>
            <div className={"col-xs-1 goal-status"}>
                Status
            </div>
        </div>
    },

    renderEducationHeaderRow: function () {
        return <div className={"heading-row"}>
            <div className={"col-xs-3 goal-element"}>
                Development Goal
            </div>
            <div className={"col-xs-3 goal-description"}>
                {"{0} Name".format(S.getLocaleText("common.module"))}
            </div>
            <div className={"col-xs-3 goal-measure"}>
                {"{0} Type".format(S.getLocaleText("common.module"))}
            </div>
            <div className={"col-xs-2 goal-timeline"}>
                Timeline (Start-End)
            </div>
            <div className={"col-xs-1 goal-status"}>
                Status
            </div>
        </div>
    },

    returnPriortizedSkills: function (moduleCollection) {
        var toReturn = moduleCollection;
        //returning only prioritized skills
        toReturn = moduleCollection.filter(function (moduleItem) {
            return (moduleItem.skillCompetencyLevel === 1);
        });
        //returning only non-completed ilt's and webinar
        toReturn = toReturn.filter(function (moduleData) {
            var isEnrolledOrConcludedLiveModule = moduleData.isEnrolledAlready || (moduleData.isLiveModule() && !moduleData.isDraft());
            return (!isEnrolledOrConcludedLiveModule);
        });
        return toReturn;
    },

    addActivityRow: function (e, activityType) {
        var idapDocument = this.props.idapDocument;
        var idapData = idapDocument.idapData;
        var selectedActivityCollection;
        if (activityType === 1) {
            selectedActivityCollection = idapData.experienceActivities;
        } else if (activityType === 2) {
            selectedActivityCollection = idapData.exposureActivities;
        }
        /*else if (activityType === 3) {
            var moduleList = this.state.moduleList;
            moduleList.push(new Skilltron.model.skill.LearnerSkillModule());
            this.setState({
                moduleList: moduleList
            });
            return;
        }*/
        else {
            this.setState({
                viewState: 2
            }, function () {
                this.props.onJourneyViewSelection(null, 1);
            });
            return;
        }
        selectedActivityCollection.push(new Skilltron.model.IDAPJourneyActivity({activityId: selectedActivityCollection.length + 1}));

        this.props.onDataUpdate(idapDocument);
    },

    renderActivities: function (activityType) {
        var idapDocument = this.props.idapDocument;
        var idapData = idapDocument.idapData;
        var canAdd = ((typeof idapData.idapStatus === "undefined" || idapData.idapStatus === Skilltron.model.Journey.Status.DRAFT || idapData.idapStatus === Skilltron.model.Journey.Status.REJECTED) && ((idapDocument.userId === this.props.user.userId)));
        var canManagerEdit = false;
        if ((idapDocument.userId !== this.props.user.userId && idapData.idapStatus !== Skilltron.model.Journey.Status.APPROVED)) {
            canManagerEdit = true;
        }
        var selectedActivityCollection;
        if (activityType === 1) {
            selectedActivityCollection = idapData.experienceActivities;
        } else if (activityType === 2) {
            selectedActivityCollection = idapData.exposureActivities;
        } else {
            if (this.state.moduleList.length > 0) {
                return this.state.moduleList.map(function (module, index) {
                    return <SkilltronUI.view.EducationActivityItemRow journeyModule={module}
                                                                      activityType={activityType}
                                                                      onDeleteActivity={this.deleteJourneyModule}
                                                                      canEdit={canAdd}
                                                                      journeyId={idapDocument.journeyId}
                                                                      idapStatus={idapData.idapStatus}
                                                                      key={activityType + "-" + index}
                                                                      onGoalSelection={this.setSelectedSkill}
                                                                      availableSubElements={this.state.allowedSubElements}
                                                                      allowedSubElements={idapData.developmentAreas}/>;
                }, this);
            } else {
                return <div className={"empty-section"}>
                    No Activities
                </div>;
            }
        }

        if (selectedActivityCollection.length > 0) {
            return selectedActivityCollection.map(function (activity, index) {
                return <SkilltronUI.view.IDAPActivityRow idapActivity={activity}
                                                         activityType={activityType}
                                                         canEdit={canAdd}
                                                         canManagerEdit={canManagerEdit}
                                                         onDeleteActivity={this.deleteActivity}
                                                         openConvoComments={this.openConvoComments}
                                                         idapStatus={idapData.idapStatus}
                                                         key={activityType + "-" + index}
                                                         onStateUpdate={this.props.onStateUpdate}
                                                         availableSubElements={this.state.allowedSubElements}
                                                         allowedSubElements={idapData.developmentAreas}/>;
            }, this);
        } else {
            return <div className={"empty-section"}>
                No Activities
            </div>;
        }
    },

    setSelectedSkill: function (skillId) {
        var idapDocument = this.props.idapDocument;
        var idapData = idapDocument.idapData;
        var selectedSkills = idapData.educationActivities;
        if (!selectedSkills.contains(skillId)) {
            selectedSkills.push(skillId);
        }
        this.setState({
            selectedSkillId: skillId,
            idapDocument: idapDocument,
            viewState: 2
        }, function () {
            this.props.onDataUpdate(idapDocument);
        });
    },

    deleteActivity: function (activityId, activityType) {
        var idapDocument = this.props.idapDocument;
        var idapData = idapDocument.idapData;
        var selectedActivityCollection;
        if (activityType === 1) {
            selectedActivityCollection = idapData.experienceActivities;
        } else if (activityType === 2) {
            selectedActivityCollection = idapData.exposureActivities;
        } else {
            selectedActivityCollection = idapData.educationActivities;
        }
        var deletedActivity = selectedActivityCollection.findAndRemove(function (activity) {
            return activity.activityId === activityId;
        });
        if (deletedActivity) {
            this.setState({
                idapDocument: idapDocument
            }, function () {
                this.props.onDataUpdate(idapDocument);
            });
        }
    },

    openConvoComments: function (activityId, activityType) {
        var idapDocument = this.props.idapDocument;
        var idapData = idapDocument.idapData;
        var selectedActivityCollection;
        if (activityType === 1) {
            selectedActivityCollection = idapData.experienceActivities;
        } else if (activityType === 2) {
            selectedActivityCollection = idapData.exposureActivities;
        }
        var selectedActivity = selectedActivityCollection.find(function (activity) {
            return activity.activityId === activityId;
        });
        this.setState({
            currentConvoActivityType: activityType,
            currentConvoActivity: selectedActivity
        });
    },

    deleteJourneyModule: function (moduleId) {
        var moduleList = this.state.moduleList;
        var deletedModule = moduleList.findAndRemove(function (module) {
            return module.moduleId === moduleId;
        });
        if (deletedModule) {
            this.setState({
                moduleList: moduleList
            }, function () {
                this.props.onJourneyUpdate(moduleList);
            });
        }
    },

    getJourneyDetail: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: "Fetching education activities detail..."});
        var apiMethod = "api/myJourney/getJourneyModules/{0}/{1}".format(this.props.idapDocument.journeyId, this.props.idapDocument.userId);
        var getJourneyDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiMethod),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var concludedLiveModules = [], liveModuleIndices = [], modules = [];
                var moduleList = JSON.parse(responseText);
                moduleList.forEach(function (module, i) {
                    if (!module.skillId) {
                        module.skillId = me.props.skillId; // To Ensure skillId is set on the objects below
                    }

                    module = new Skilltron.model.skill.LearnerSkillModule(module);
                    module.setAllLearnerModules(moduleList); // Populate the REFERENCE to allLearnerModules here itself
                    modules.push(module);
                    if (module.isLiveModule()) {
                        if (!module.isDraft()) {
                            concludedLiveModules.push(module);
                            liveModuleIndices.push(i);
                        }
                    }

                });
                me.setState({
                    moduleList: modules
                }, function () {
                    me.props.onJourneyUpdate(me.state.moduleList);
                    if (concludedLiveModules.length > 0 && me.props.user.isLiveFeatureEnabled()) {
                        var updateConcludedModulesOnState = function (updatedLiveModules) {
                            var mainList = me.state.moduleList;
                            updatedLiveModules.forEach(function (m, i) {
                                var indexInMainList = liveModuleIndices[i];
                                mainList[indexInMainList] = m;
                            });
                            me.setState({
                                moduleList: mainList
                            });
                        };

                        Skilltron.ui.skilldetail.LiveModuleOperationsHelper.getLiveSessionDetails((me.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER),
                            concludedLiveModules, updateConcludedModulesOnState);
                    }
                });
            }
        });
        getJourneyDetailsOperation.submitRequest();
    },

    getUserInfo: function () {
        var getInfoUrl = "", me = this;
        var idapDocument = this.props.idapDocument;
        if (idapDocument.userId !== this.props.user.userId) {
            getInfoUrl = "api/myJourney/getMyReporteeInfo/{0}".format(idapDocument.userId);

        } else {
            getInfoUrl = "api/myJourney/getMyManagerInfo/{0}".format(idapDocument.userId);
        }
        var getOtherUserDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(getInfoUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                me.setState({
                    loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                    otherUserInfo: JSON.parse(responseText)
                });
            }
        });
        getOtherUserDetailsOperation.submitRequest();
    }
});