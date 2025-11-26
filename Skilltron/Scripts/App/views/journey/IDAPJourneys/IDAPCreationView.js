Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.IDAPCreationView = React.createClass({
    propTypes: {
        userName: React.PropTypes.string,
        user: React.PropTypes.object,
        userContext: React.PropTypes.number
    },

    getInitialState: function () {
        return {
            viewState: 1, // 1 - Tab 1, 2 - Tab 2, 3 - User Selection
            userName: this.props.userName,
            idapDocument: new Skilltron.model.IDAPJourney({
                documentType: 10,
                clientIdentifier: this.props.user.dbPointer.toLowerCase(),
                userId: this.props.userId,
                userName: this.props.userName,
                fullName: "{0} {1}".format(this.props.user.firstName, this.props.user.lastName),
                timestamp: new Date().valueOf()
            }),
            idapDocumentMirror: null,
            updateKey: new Date().valueOf(),
            journeyData: null,
            moduleList: [],
            showSubmissionAlert: false,
            showDevelopmentAreasPopup: false,
            allowedSkills: [],
            selectedPrograms: [],
            selectedProgramsMirror: [],
            selectedProgramsWithData: [],
            selectedProgramsWithDataMirror: [],
            showManagerCommentsInput: false,
            selectedStatus: 0,
            usersToInvite: [],
            loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHING,
            action: null,
            removedSkillIds: [],
            selectedSkillsForFeedback: [],
            showSkillSelectionPopUp: false,
            unAnsweredUsers: [],
            isRatingOpen: false
        };
    },

    componentDidMount: function () {
        this.getIdapData();

    },

    getAllowedSkills: function (developmentAreas) {
        var me = this;
        var getAllowedSkills = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/getAllowedSkills/{0}".format(this.props.userId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                var response = result.filter(function (skillData) {
                    return (skillData.programCategoryId === 1 || skillData.programCategoryId === 2) && !skillData.isSelfEnrolled
                });
                var newState = {
                    allowedSkills: response,
                    updateKey: new Date().valueOf()
                };
                if (developmentAreas !== null) {
                    var selectedDevelopmentAreasProgramIDs = developmentAreas.map(function (data) {
                        return data.programId;
                    });
                    var skillsGroupedByPrograms = response.groupBy(function (skillData) {
                        return skillData.programId;
                    });
                    var selectedProgramsWithData = skillsGroupedByPrograms.filter(function (programData) {
                        return selectedDevelopmentAreasProgramIDs.indexOf(Number(programData.key)) > -1
                    });
                    selectedProgramsWithData.forEach(function (programData) {
                        programData.values.forEach(function (skillData) {
                            developmentAreas.forEach(function (developmentData) {
                                if (developmentData.skillId === skillData.skillId) {
                                    skillData["strength"] = developmentData.strength;
                                    skillData["opportunity"] = developmentData.opportunity;
                                }
                            });
                        });
                    });
                    var selectedPrograms = selectedProgramsWithData.map(function (data) {
                        return data.key
                    });
                    newState['selectedProgramsWithData'] = selectedProgramsWithData;
                    newState['selectedProgramsWithDataMirror'] = JSON.parse(JSON.stringify(selectedProgramsWithData));
                    newState['selectedPrograms'] = selectedPrograms;
                    newState['selectedProgramsMirror'] = JSON.parse(JSON.stringify(selectedPrograms));
                    newState['allowedSkills'] = response;
                    newState['updateKey'] = new Date().valueOf();
                }
                me.setState(newState);
            }
        });
        getAllowedSkills.submitRequest();
    },

    render: function () {
        if (this.state.viewState === 3) {
            return this.showUserSelection();
        }
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        var creationTabText = (Skilltron.model.User.isTeacher(this.props.userContext) || (this.props.userId !== this.props.user.userId) || !this.state.idapDocument.idapData.isNew) ? "IDAP" : "Create your IDAP";
        var focusAreaTabText = (Skilltron.model.User.isTeacher(this.props.userContext) || (this.props.userId !== this.props.user.userId)) ? "Aspirations" : "Identify your Focus Areas";
        if (idapData.idapStatus === Skilltron.model.Journey.Status.SUBMITTED) {
            creationTabText += " (Submitted)";
        } else if (idapData.idapStatus === Skilltron.model.Journey.Status.APPROVED) {
            creationTabText += " (Approved)";
        } else if (idapData.idapStatus === Skilltron.model.Journey.Status.REJECTED) {
            creationTabText += " (In-Review)";
        }

        var removedSkillIds = this.getRemovedSkillIds();

        var tabOptions = [
            {
                ctrCls: "",
                iconCls: "",
                name: focusAreaTabText,
                active: (this.state.viewState === 1),
                data: 1
            },
            {
                ctrCls: "",
                iconCls: "",
                name: creationTabText,
                disabled: (this.state.idapDocument.idapData.isNew || idapData.developmentAreas.length === 0 || !this.canSaveOrSubmit() || removedSkillIds.length > 0),
                active: (this.state.viewState === 2),
                data: 2
            }];

        var tabSteps = <TabbedComponent tabs={tabOptions} onTabSelection={this.onTabSelection}
                                        ctrCls="landing-page-tab-switcher center-tab-switch new-tabs-container org-report-tabs"/>;

        var submitBtn = "", saveBtn = "";
        var nextBtn = "", prevBtn = "";
        var me = this;
        if (this.state.viewState === 1) {
            nextBtn = <AppButton
                buttonIconCls={"icon-next"}
                disabled={!this.canSaveOrSubmit()}
                buttonLabel={"common.nextButton"}
                clickHandler={function () {
                    me.onTabSelection(2);
                }}/>;
        }
        if (this.state.viewState === 2) {
            prevBtn = <AppButton
                buttonIconCls={"icon-previous"}
                disabled={!this.canSaveOrSubmit()}
                buttonLabel={"common.previousButton"}
                clickHandler={function () {
                    me.onTabSelection(1);
                }}/>;
        }

        if (this.isAllActivitiesAreValid(idapData) &&
            this.props.userId === this.props.user.userId &&
            (idapData.idapStatus !== Skilltron.model.Journey.Status.SUBMITTED && idapData.idapStatus !== Skilltron.model.Journey.Status.APPROVED)) {
            submitBtn = <AppButton
                buttonIconCls={"icon-save"}
                buttonData={2}
                disabled={!this.canSaveOrSubmit() || !this.isAllFocusAreasIncluded()}
                buttonLabel={(idapData.idapStatus === Skilltron.model.Journey.Status.REJECTED) ? "Re-submit" : "common.submit"}
                clickHandler={this.validateDevelopmentArea}/>;
        }

        if (idapData.idapStatus === Skilltron.model.Journey.Status.DRAFT ||
            (idapData.idapStatus === Skilltron.model.Journey.Status.REJECTED &&
                (!this.isAllActivitiesAreValid(idapData) ||
                    this.state.moduleList.length === 0))) {
            saveBtn = <AppButton
                buttonIconCls={"icon-save"}
                buttonData={1}
                disabled={!this.canSaveOrSubmit()}
                buttonLabel={(this.state.idapDocument.idapData.isNew) ? "common.createButton" : "common.saveButton"}
                clickHandler={(this.state.idapDocument.idapData.isNew) ? this.saveIdap : this.validateDevelopmentArea}/>;
        }

        var buttons = "", mangerComment = "";
        if (submitBtn !== "" || saveBtn !== "" || nextBtn !== "" || prevBtn !== "") {
            buttons = <div className={"btns-container"}>
                {prevBtn}
                {saveBtn}
                {submitBtn}
                {nextBtn}
            </div>;
        }
        var isManager = typeof idapData.idapStatus !== "undefined" && (idapData.idapStatus !== Skilltron.model.Journey.Status.REJECTED || idapData.idapStatus !== Skilltron.model.Journey.Status.REJECTED) && ((this.props.userId !== this.props.user.userId));
        if (typeof idapData.idapStatus !== "undefined" && (idapData.idapStatus === Skilltron.model.Journey.Status.REJECTED || idapData.idapStatus === Skilltron.model.Journey.Status.APPROVED) && ((this.props.userId === this.props.user.userId))) {
            var commentTypecls = (idapData.idapStatus === Skilltron.model.Journey.Status.REJECTED) ? "state-rejected" : "state-approved";
            mangerComment =
                <div className={"manager-comment"} title={idapDocument.managerComment} onClick={this.showCommentPopup}>
                    <AppIcon iconCls="icon-info" ctrCls={commentTypecls}/>
                </div>;
        }

        if (isManager && (idapData.idapStatus !== Skilltron.model.Journey.Status.REJECTED && idapData.idapStatus !== Skilltron.model.Journey.Status.APPROVED) && this.state.viewState === 2) {
            buttons = <div className={"btns-container"}>
                {prevBtn}
                <AppButton
                    buttonIconCls={"icon-close-delete"}
                    buttonLabel={"Review"}
                    buttonData={Skilltron.model.Journey.Status.REJECTED}
                    clickHandler={this.showManagerCommentsInput}/>
                <AppButton
                    buttonIconCls={"icon-okay"}
                    buttonLabel={"Approve"}
                    disabled={!this.isAllFocusAreasIncluded()}
                    buttonData={Skilltron.model.Journey.Status.APPROVED}
                    clickHandler={this.showManagerCommentsInput}/>
                {nextBtn}
                {/*<AppButton
                    buttonIconCls={"icon-edit"}
                    disabled={false}
                    buttonLabel={"common.edit"}
                    clickHandler={Utils.emptyFn}/>*/}
            </div>
        }

        return <div className={"v-span-viewport-below-top-bar col-xs-10 col-xs-offset-1 idap-journey"}>
            {tabSteps}
            {mangerComment}
            {this.renderTabContent()}
            {buttons}
            {this.renderSubmissionAlert()}
            {this.renderManagerCommentPopup()}
            {this.renderEditAlert()}
            {this.renderCommentPopup()}
            {this.renderUnAnsweredUsers()}

        </div>;
    },

    renderCommentPopup: function () {
        var idapDocument = this.state.idapDocument;
        return <div
            className={"development-areas-popup-ctr comment-pop {0}".format(this.state.showCommentPopup ? 'show' : '')}>
            <div className={"manager-comment-heading"}>{"Manager Comments"}</div>
            <AppButton
                buttonIconCls={"icon-close-delete"}
                buttonCls={'btn-close'}
                clickHandler={this.hideCommentPopup}/>
            <div className="skill-list-ctr">
                {idapDocument.managerComment}
            </div>
        </div>;
    },

    showCommentPopup: function () {
        this.setState({
            showCommentPopup: true
        });
    },

    hideCommentPopup: function () {
        this.setState({
            showCommentPopup: false
        });
    },

    canSaveOrSubmit: function () {
        var idapData = this.state.idapDocument.idapData;
        var developmentAreas = idapData.developmentAreas;
        //var functionalSkills = developmentAreas.filter(function (data) {
        //    return data.programCategoryName === 'Functional'
        //});

        //var leadershipSkills = developmentAreas.filter(function (data) {
        //    return data.programCategoryName === 'Leadership'
        //});
        var shortTermMessage = idapData.aspiration.shortTerm.message;
        var longTermMessage = idapData.aspiration.longTerm.message;
        var canSaveOrSubmit = (developmentAreas.length > 0 && shortTermMessage.length > 0 && longTermMessage.length > 0);
        if (this.props.userId !== this.props.user.userId) {
            var managerComments = idapData.aspiration.managerComments.message;
            canSaveOrSubmit = (canSaveOrSubmit && managerComments.length > 0);
        }
        return canSaveOrSubmit;
    },

    isAllFocusAreasIncluded: function () {
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;

        var experienceActivites = idapData.experienceActivities;
        var exposureActivities = idapData.exposureActivities;
        var educationActivities = this.state.moduleList;
        /*var includedFocusAreas = experienceActivites.map(function (activity) {
            return activity.goalElement;
        });
        includedFocusAreas = includedFocusAreas.concat(exposureActivities.map(function (activity) {
            return activity.goalElement;
        }));
        includedFocusAreas = includedFocusAreas.concat(educationActivities.map(function (activity) {
            return activity.skillId;
        }));
        var notPresentCount = 0;
        idapData.developmentAreas.forEach(function (developmentArea) {
            if (!includedFocusAreas.contains(developmentArea.skillId)) {
                notPresentCount++;
            }
        });*/
        return (experienceActivites.length > 0 || exposureActivities.length > 0 || educationActivities.length > 0);
    },

    renderEditAlert: function () {
        var toRender = "";
        //(this.state.action === 2) ? this.submitIdap : this.saveIdap
        if (this.state.showEditAlert) {
            toRender = <SkilltronUI.util.UserConfirmationAlert onCancel={this.hideEditAlert}
                                                               onSubmit={this.deleteRemovedSkillAssociations}
                                                               displayIcon={false}
                                                               messageText={"You have deselected some development area, which has activities linked to it in your IDAP, these will be deleted"}/>;
        }
        return toRender;
    },

    deleteRemovedSkillAssociations: function () {
        this.hideEditAlert();
        Skilltron.app.AppHelper.showLoadingMask({text: "Updating your IDAP..."});
        var removedSkillIds = this.state.removedSkillIds;
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        var journeyData = this.state.journeyData;
        var moduleList = this.state.moduleList;
        var modulesToRemove = [];
        removedSkillIds.forEach(function (skillId) {
            idapData.experienceActivities.findAndRemove(function (activity) {
                return activity.goalElement === skillId;
            });

            idapData.exposureActivities.findAndRemove(function (activity) {
                return activity.goalElement === skillId;
            });
            modulesToRemove = this.state.moduleList.filter(function (element) {
                return element.skillId === skillId;
            });
        }, this);
        if (modulesToRemove.length > 0) {
            var moduleIds = modulesToRemove.map(function (module) {
                return module.moduleId;
            });
            var me = this;
            var getIdapDataOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/deleteJoureyModule"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify({
                    journeyId: idapDocument.journeyId,
                    moduleIds: moduleIds
                }),
                callback: function (data) {
                    moduleIds.forEach(function (moduleId) {
                        moduleList.findAndRemove(function (element) {
                            return moduleId === element.moduleId;
                        });
                    });
                    me.setState({
                        moduleList: moduleList
                    }, function () {
                        me.updateIDAPState(idapDocument, true);
                    });
                }
            });
            getIdapDataOperation.submitRequest();
        } else {
            this.updateIDAPState(idapDocument, true);
        }
    },

    renderManagerCommentPopup: function () {
        var toRender = "";
        if (this.state.showManagerCommentsInput) {
            toRender = <SkilltronUI.util.LocalizedOverlay ctrCls={""}>
                <div className={"col-xs-6 col-xs-offset-3 no-padding comments-popup"}>
                    <div className="manager-label">Your Comments</div>
                    <SkilltronUI.util.ExpandingTextArea
                        ctrCls="manager-comment-text"
                        isRequired={true}
                        value={this.state.idapDocument.managerComment}
                        onChange={this.setManagerComments}
                    />
                    <div className={"button-container"}>
                        <AppButton
                            buttonIconCls={"icon-close-delete"}
                            buttonCls={"secondary-button"}
                            buttonLabel={"common.cancelButton"}
                            clickHandler={this.hideManagerCommentsInput}/>
                        <AppButton
                            buttonIconCls={"icon-save"}
                            buttonCls={"action"}
                            disabled={this.state.idapDocument.managerComment.trim() === ""}
                            buttonLabel={"common.saveButton"}
                            clickHandler={this.approveIdap}/>
                    </div>
                </div>
            </SkilltronUI.util.LocalizedOverlay>;
        }
        return toRender;
    },

    isAllActivitiesAreValid: function (idapData) {
        var experienceAndExposureActivities = idapData.experienceActivities.concat(idapData.exposureActivities);
        var educationActivities = this.state.moduleList;
        if (experienceAndExposureActivities.length === 0 && educationActivities.length === 0) {
            return false;
        }
        var invalidActivities = [];
        if (experienceAndExposureActivities.length > 0) {
            invalidActivities = experienceAndExposureActivities.filter(function (activity) {
                return (activity.goalElement === 0 || activity.description === "" || activity.measureOfSuccess === "" || activity.startDate === "" || activity.endDate === "")
            });
        } else if (educationActivities.length > 0) {
            return true;
        }
        return (invalidActivities.length === 0);
    },

    onTabSelection: function (tabIndex) {
        this.setState({
            viewState: tabIndex
        }, function () {
            if (tabIndex === 2) {
                if (this.state.idapDocument.idapData.isNew) {
                    this.saveIdap();
                } else {
                    this.validateDevelopmentArea(null, 1);
                }
            }
        });
    },

    renderTabContent: function () {
        if (this.state.viewState === 1) {
            return <div className="full-width full-height">
                <div
                    className={"idap-journey-view {0}".format((this.state.showDevelopmentAreasPopup || this.state.showSkillSelectionPopUp || this.state.showCommentPopup) ? 'blur-bg' : '')}
                    key={this.state.updateKey}>
                    {this.render360DegreeRating()}
                    {this.renderAspirationsSection()}
                    {this.renderDevelopmentAreas()}
                </div>
                {this.state.allowedSkills.length === 0 ? null : this.getDevelopmentPopupUI()}
                {this.renderSkillSelectionForFeedback()}
            </div>
        } else {
            return <SkilltronUI.view.IdapActivitiesAddtionView idapDocument={this.state.idapDocument}
                                                               key={this.state.updateKey}
                                                               user={this.props.user}
                                                               allowedSkills={this.state.allowedSkills}
                                                               userContext={this.props.userContext}
                                                               onDataUpdate={this.updateIdapStateLocal}
                                                               onJourneyUpdate={this.updateJourneyModuleList}
                                                               moduleList={this.state.moduleList}
                                                               journeyData={this.state.journeyData}
                                                               onJourneyViewSelection={this.validateDevelopmentArea}
                                                               onStateUpdate={this.updateState}/>
        }
    },

    render360DegreeRating: function () {
        var surveyCls = (this.state.idapDocument.idapData.developmentAreasFeedback.surveyId !== "") ? " class-room-view" : " with-button";
        var openCls = (this.state.isRatingOpen) ? " rating-open" : " rating-close";
        var seekSurveyBtn = (this.state.idapDocument.idapData.developmentAreasFeedback.surveyId !== "") ?
            <div className={"rating-open-close"} onClick={this.openCloseRating}>
                <AppIcon iconCls="icon-right-arrow" ctrCls={openCls}/>
            </div> :
            <AppButton
                buttonIconCls={"icon-analytics"}
                disabled={(this.props.user.userId !== this.state.idapDocument.userId)}
                buttonLabel={"Seek Feedback"}
                clickHandler={this.showSkillSelection}/>;
        var unAnsweredUsers = "";
        if (this.state.unAnsweredUsers.length > 0) {
            var unansweredString = "({0} people have not given the feedback.)".format(this.state.unAnsweredUsers.length);
            unAnsweredUsers = <div
                className="instructions" onClick={this.openUnAnsweredUserList}>{unansweredString}</div>;
        }


        return <div className={"idap-rating-section " + surveyCls + openCls}>
            <div className="section-heading">
                <div className={"heading-text"}>
                    {"Feedback"}
                    {unAnsweredUsers}
                </div>
                {seekSurveyBtn}
            </div>
            {this.state.isRatingOpen &&
            <SkilltronUI.view.IDAPSurvey user={this.props.user} idapDocument={this.state.idapDocument}
                                         ctrCls={openCls}
                                         key={this.state.isRatingOpen}
                                         allowedSkills={this.state.allowedSkills}
                                         selectedUsers={this.state.usersToInvite}
                                         onSurveyButtonClick={this.showSkillSelection}
                                         onResponseRetrieved={this.onResponseRetrieved}
                                         userContext={this.props.userContext}/>}
        </div>;
    },

    openCloseRating: function () {
        this.setState({
            isRatingOpen: !this.state.isRatingOpen
        })
    },

    openUnAnsweredUserList: function () {
        this.setState({
            showUnansweredUserList: true
        });
    },

    hideUnansweredUserList: function () {
        this.setState({
            showUnansweredUserList: false
        });
    },

    onResponseRetrieved: function (response) {
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        var answereduserIds = response.map(function (record) {
            return record.webhookParams.userId;
        });
        var unAnsweredUserIds = idapData.developmentAreasFeedback.invitedUsers.filter(function (userId) {
            return !answereduserIds.contains(userId);
        });
        if (unAnsweredUserIds.length > 0) {
            var me = this;
            var mergeUsersWithUDF = function (userList) {
                var getUserDefinedFieldsOfUsersOperation = new Heuristix.AjaxCaller({
                    serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
                    parameterString: JSON.stringify(userList.map(function (user) {
                        return user.userId
                    })),
                    callback: function (response) {
                        var usersMetaData = JSON.parse(response);
                        userList.forEach(function (userData) {
                            var userMetaInfo = usersMetaData.find(function (userInfo) {
                                return userInfo.userId === parseInt(userData.userId);
                            });
                            userMetaInfo.userDefinedFields.forEach(
                                function (udfData) {
                                    userData[Skilltron.model.UserDefinedField.getFormattedFieldKey(udfData.fieldName)] = udfData.fieldValue;
                                }
                            )
                        });

                        me.setState({
                            unAnsweredUsers: userList
                        });
                    }
                });
                getUserDefinedFieldsOfUsersOperation.submitRequest();
            };
            var getUsersDetailOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getListOfUsers"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify(unAnsweredUserIds),
                callback: function (data) {
                    var response = JSON.parse(data);
                    mergeUsersWithUDF(response);
                }
            });
            getUsersDetailOperation.submitRequest();
        }
    },


    renderUnAnsweredUsers: function () {
        var toReturn = "";
        if (this.state.showUnansweredUserList) {
            toReturn = <SkilltronUI.util.LocalizedOverlay ctrCls={"unanswered-popup"}>
                <div className={"col-xs-12 no-padding comments-popup unanswered-users"}>
                    <div className="manager-label">People have not given the feedback</div>
                    <AppButton
                        buttonIconCls={"icon-close-delete"}
                        buttonCls={'btn-close'}
                        clickHandler={this.hideUnansweredUserList}/>
                    <SkilltronUI.util.SearchWidget
                        ctrCls="completion-report-details" columns={Skilltron.model.User.getUserSearchWidgetConfig()}
                        title={""}
                        needHorizontalScroll={true}
                        nonSelectable={true}
                        searchable={false}
                        hideBottomButtons={true}
                        identifierColumn={"userId"}
                        rowsData={this.state.unAnsweredUsers}/>;
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        }
        return toReturn;
    },

    renderAspirationsSection: function () {
        var idapData = this.state.idapDocument.idapData;
        var canEdit = ((typeof idapData.idapStatus === "undefined" || idapData.idapStatus === Skilltron.model.Journey.Status.DRAFT || idapData.idapStatus === Skilltron.model.Journey.Status.REJECTED) && (this.props.userId === this.props.user.userId));
        return <div className={"idap-section data-input-form aspirations-section"}>
            <div className={"col-xs-4 aspiration-description"}>
                <div className={"heading-section"}>
                    <div className={"heading-label"}>
                        <span className={"heading-bold"}>{"Aspirations"}</span>
                        {/*<span className={"heading-medium"}>{"- Short Term"}</span>*/}
                        <span className={"heading-italic"}>{"(0 - 2 Years)"}</span>
                    </div>
                    <div className={"heading-icon"}
                         title={"Please enter the details of your short term aspirations. For example, the next role that you are interested in."}>
                        <AppIcon iconCls="icon-info"/>
                    </div>
                </div>
                <SkilltronUI.util.ExpandingTextArea
                    ctrCls={(!canEdit) ? "read-only" : ""}
                    key={"short" + this.state.updateKey}
                    onChange={this.updateShortTermAspirations}
                    readonly={!canEdit}
                    isRequired={true}
                    maxCharacter={1000}
                    value={idapData.aspiration.shortTerm.message}
                    placeholder="Your Short term aspirations"
                />
            </div>
            <div className={"col-xs-4 aspiration-description"}>
                <div className={"heading-section"}>
                    <div className={"heading-label"}>
                        <span className={"heading-bold"}>{"Aspirations"}</span>
                        {/*<span className={"heading-medium"}>{"- Long Term"}</span>*/}
                        <span className={"heading-italic"}>{"(2 - 5 Years)"}</span>
                    </div>
                    <div className={"heading-icon"}
                         title={"Please enter the details of your long term aspirations. For example, a role you wish to take up in a span of 2-5 years and would like to be groomed for."}>
                        <AppIcon iconCls="icon-info"/>
                    </div>
                </div>
                <SkilltronUI.util.ExpandingTextArea
                    ctrCls={(!canEdit) ? "read-only" : ""}
                    key={"long" + this.state.updateKey}
                    onChange={this.updateLongTermAspiratios}
                    maxCharacter={1000}
                    readonly={!canEdit}
                    isRequired={true}
                    value={idapData.aspiration.longTerm.message}
                    placeholder="Your Long term aspirations"
                />
            </div>
            <div className={"col-xs-4 aspiration-description manager-comments"}>
                <div className={"heading-section"}>
                    <div className={"heading-label"}>
                        <span className={"heading-bold"}>{"Aspirations"}</span>
                        <span className={"heading-medium"}>{"- Manager Comments"}</span>
                    </div>
                    <div className={"heading-icon"}
                         title={"As a manager please enter your comments regarding the aspirations of your team member."}>
                        <AppIcon iconCls="icon-info"/>
                    </div>
                </div>
                <SkilltronUI.util.ExpandingTextArea
                    ctrCls={((this.props.userId === this.props.user.userId)) ? "read-only" : ""}
                    key={"managercomment" + this.state.updateKey}
                    onChange={this.updateManagerComments}
                    maxCharacter={1000}
                    isRequired={(this.props.userId !== this.props.user.userId)}
                    readonly={(this.props.userId === this.props.user.userId)}
                    value={idapData.aspiration.managerComments.message}
                    placeholder="Manager comments"
                />
            </div>
        </div>;
    },

    renderSubmissionAlert: function () {
        var toRender = "";
        if (this.state.showSubmissionAlert) {
            toRender = <SkilltronUI.util.UserConfirmationAlert onCancel={this.hideSubmissionAlert}
                                                               onSubmit={this.submitIdap}
                                                               displayIcon={false}
                                                               messageText={S.getLocaleText("skillDetailedView.idapSubmissionMessage")}/>;
        }
        return toRender;
    },

    renderDevelopmentAreas: function () {
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        var selectedPrograms = this.state.selectedProgramsWithData;
        var selectionInstruction = "Please click on '+' to add focus areas.\n"; //'Add minimum 2 areas of focus (max. 5 areas). ';
        if (selectedPrograms.length > 0) {
            // selectionInstruction += "(S - Strength, O - Opportunity).\n Please select the strength and area of opportunity in the selected focus areas.";
            selectionInstruction += "After selecting the focus areas, please select minimum 1 {0} as Strength (S) or Areas of Opportunity (O)."
                .format(S.getLocaleText("common.skill"));
        }

        var isDisableState = (idapData.idapStatus === Skilltron.model.Journey.Status.SUBMITTED || idapData.idapStatus === Skilltron.model.Journey.Status.APPROVED);
        var addDevelopmentAreasUI = [
            (<AppButton
                buttonIconCls={"icon-add2"}
                disabled={this.state.allowedSkills.length === 0 || (isDisableState)}
                clickHandler={this.toggleDevelopmentAreasPopup}/>),
            (<div
                className="instructions">{selectionInstruction}</div>)
        ];
        var ismanager = this.props.user.userId !== this.state.idapDocument.userId;
        return (<div className={"idap-section development-areas-section"}>
            <div className="development-areas-add-ctr">
                <div>{ismanager ? "Selected Focus Areas" : 'Add Focus Areas'}</div>
                {ismanager ? null : addDevelopmentAreasUI}
            </div>
            {this.getProgramCategorizationUI()}
        </div>);
    },

    getProgramCategorizationUI: function () {
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        var isDisableState = (idapData.idapStatus === Skilltron.model.Journey.Status.SUBMITTED || idapData.idapStatus === Skilltron.model.Journey.Status.APPROVED);
        /*if (this.props.user.userId !== this.state.idapDocument.userId && this.state.idapDocument.idapData.developmentAreas) {
            var selectedDevelopmentAreasGroupedByID = this.state.idapDocument.idapData.developmentAreas.groupBy(
                function (data) {
                    return data.programId;
                }
            );
            return (
                <div className="development-areas-for-manager">
                    {
                        selectedDevelopmentAreasGroupedByID.map(
                            function (programData) {
                                return (<div className="program-section">
                                    <div className="program-name">
                                        <div>{programData.values[0].programName}</div>
                                        <div>{"({0})".format(programData.values[0].programCategoryName)}</div>
                                    </div>
                                    <div className="skill-listing-ctr">
                                        {
                                            programData.values.map(function (skillData) {
                                                return (<div className="skill-info">
                                                    <span>{skillData.name}</span>
                                                    {" is designated as "}
                                                    <span>{skillData.strength ? 'Strength' : "Opportunity"}</span>
                                                </div>);
                                            })
                                        }
                                    </div>
                                </div>)
                            }
                        )
                    }
                </div>
            )
        } else {*/
        var selectedSkillsWithData = [], selectedSkillIds = [];

        this.state.selectedProgramsWithData.forEach(function (programData) {
            programData.values.forEach(function (skillData) {
                if (skillData.strength || skillData.opportunity) {
                    selectedSkillsWithData.push(skillData);
                    selectedSkillIds.push(skillData.skillId);
                }
            });
        });

        var functionalSkills = [], leadershipSkills = [];

        functionalSkills = selectedSkillsWithData.filter(function (data) {
            return data.programCategoryName === 'Functional'
        });

        leadershipSkills = selectedSkillsWithData.filter(function (data) {
            return data.programCategoryName === 'Leadership'
        });

        var managerCls = (this.props.user.userId !== this.state.idapDocument.userId && this.state.idapDocument.idapData.developmentAreas) ? "manager-view" : "";

        var renderUI = (
            <div className={"program-categorization-ui-ctr " + managerCls}>
                {
                    this.state.selectedProgramsWithData.map(function (programData) {
                        var disabledCondition = false;
                        /*if (programData.values[0].programCategoryName === 'Leadership') {
                            disabledCondition = leadershipSkills.length > 3 || selectedSkillsWithData.length === 5;
                        } else {
                            disabledCondition = functionalSkills.length > 2 || selectedSkillsWithData.length === 5;
                        }*/


                        var selectedSkillIdsInGroup = programData.values.filter(function (value) {
                            return selectedSkillIds.contains(value.skillId);
                        });

                        var hideGroupCls = (disabledCondition && selectedSkillIdsInGroup.length === 0) ? " hide" : "";


                        return (
                            <div className={"program-section "}>
                                <div className="program-name">
                                    <div>{programData.values[0].programName}</div>
                                    <div>{"({0})".format(programData.values[0].programCategoryName)}</div>
                                </div>
                                <div className="skills-under-program-ctr">
                                    {
                                        programData.values.map(function (skillData) {
                                            var isDisabled = (isDisableState || (selectedSkillIds.indexOf(skillData.skillId) > -1 ? false : disabledCondition));
                                            var hideCls = (isDisabled) ? " " : "";
                                            return (
                                                <div className={"skill-selection-ui "}>
                                                    <div className="checkboxes-ctr">
                                                        <div className="checkbox-ctr">
                                                            <span>{'S'}</span>
                                                            <SkilltronUI.util.Checkbox checked={skillData.strength}
                                                                                       disabled={isDisabled}
                                                                                       onCheckboxChange={this.categorizeSkillInProgram.bind(this, programData.key, skillData.skillId, 1)}/>
                                                        </div>
                                                        <div className="checkbox-ctr">
                                                            <span>{'O'}</span>
                                                            <SkilltronUI.util.Checkbox
                                                                checked={skillData.opportunity}
                                                                disabled={isDisabled}
                                                                onCheckboxChange={this.categorizeSkillInProgram.bind(this, programData.key, skillData.skillId, 2)}/>
                                                        </div>
                                                    </div>
                                                    <div className="skill-detail-ctr">
                                                        <span className={"skill-name"}>{skillData.name}</span>
                                                        {"{0}".format(skillData.description ? " - {0}".format(skillData.description) : "")}
                                                    </div>
                                                </div>
                                            );
                                        }, this)
                                    }
                                </div>
                            </div>
                        );
                    }, this)
                }
            </div>
        );

        return this.state.selectedProgramsWithData.length === 0 ? null : renderUI;
        //}

    },

    categorizeSkillInProgram: function (programId, skillId, category) {
        var selectedProgramsWithData = this.state.selectedProgramsWithData;

        var selectedSkillsWithData = [], selectedSkillIds = [];
        selectedProgramsWithData.forEach(function (programData) {
            programData.values.forEach(function (skillData) {
                if (skillData.strength || skillData.opportunity) {
                    selectedSkillsWithData.push(skillData);
                    selectedSkillIds.push(skillData.skillId);
                }
            });
        });

        //Commented as per Mahindra's request to remove the limit
        /*if (selectedSkillsWithData.length >= 5 && !selectedSkillIds.contains(skillId)) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: "You have reached the maximum limit for {0} which is 5. Kindly unselect an existing {1} to choose this one.".format(S.getLocaleText("common.skills"), S.getLocaleText("common.skill"))
            });
            return;
        }*/

        var idapDocument = this.state.idapDocument;
        var idapDevAreas = idapDocument['developmentAreas'] ? idapDocument['developmentAreas'] : [];
        selectedProgramsWithData.forEach(function (programData) {
            if (programData.key === programId) {
                programData.values.forEach(function (skillData) {
                    if (skillData.skillId === skillId) {
                        if (category === 1) {
                            if (skillData['strength']) {
                                skillData['strength'] = false;
                            } else {
                                skillData['strength'] = true;
                            }
                            skillData['opportunity'] = false;
                        } else {
                            if (skillData['opportunity']) {
                                skillData['opportunity'] = false;
                            } else {
                                skillData['opportunity'] = true;
                            }
                            skillData['strength'] = false;
                        }
                    }
                });
            }
            programData.values.forEach(function (data) {
                if (data['strength'] || data['opportunity']) {
                    idapDevAreas.push(data);
                }
            });
        });

        idapDocument.idapData['developmentAreas'] = idapDevAreas;

        this.setState({
            selectedProgramsWithData: selectedProgramsWithData,
            idapDocument: idapDocument
        });
    },

    toggleDevelopmentAreasPopup: function () {
        this.setState({
            showDevelopmentAreasPopup: !this.state.showDevelopmentAreasPopup
        })
    },

    getDevelopmentPopupUI: function () {
        if (this.props.user.userId === this.state.idapDocument.userId) {
            var groupedPrograms = this.state.allowedSkills.groupBy(function (item) {
                return item.programCategoryName;
            });
            groupedPrograms.forEach(function (program) {
                program.key = program.key.split('"')[1];
            });

            var groupedProgramID = this.state.allowedSkills.groupBy(function (item) {
                return item.programId;
            });
            var me = this;

            var selectedPrograms = this.state.selectedPrograms;
            var selectedProgramsWithData = [];
            this.state.selectedPrograms.forEach(function (selectedProgramId) {
                var selectedProgram = groupedProgramID.find(function (data) {
                    return data.key === selectedProgramId;
                });
                selectedProgramsWithData.push(selectedProgram);
            }, this);

            var selectedProgramsGroupedByProgram = selectedProgramsWithData.groupBy(function (data) {
                return data.values[0].programCategoryName;
            });

            selectedProgramsGroupedByProgram.forEach(function (programGroup) {
                programGroup.key = programGroup.key.split('"')[1];
            });

            groupedPrograms = groupedPrograms.sort(function (el1, el2) {
                return el1.key > el2.key ? -1 : (el1.key < el2.key ? 1 : 0)
            });

            var functionalCompetencies = selectedProgramsGroupedByProgram.find(function (data) {
                return data.key === "Functional"
            });

            var leadershipCompetencies = selectedProgramsGroupedByProgram.find(function (data) {
                return data.key === "Leadership"
            });

            var buttonDisablingCondtn = (functionalCompetencies && leadershipCompetencies) ? (leadershipCompetencies.values.length < 2 || functionalCompetencies.values.length < 1) : true;

            return (
                <div
                    className={"development-areas-popup-ctr {0}".format(this.state.showDevelopmentAreasPopup ? 'show' : '')}>
                    <div className="skill-list-ctr">
                        {
                            groupedPrograms.map(function (programTypeData) {
                                var disabledCondition = false;
                                if (programTypeData.key === "Leadership") {
                                    if (leadershipCompetencies) {
                                        disabledCondition = selectedPrograms.length === 5;
                                    }
                                } else {
                                    if (functionalCompetencies) {
                                        disabledCondition = selectedPrograms.length === 5;
                                    }
                                }
                                var groupedByPrograms = programTypeData.values.groupBy(function (programData) {
                                    return programData.programName;
                                });

                                groupedByPrograms.sort(function (el1, el2) {
                                    return el1.key > el2.key ? -1 : (el1.key < el2.key ? 1 : 0)
                                });

                                return (<div className="program-category-section-ctr">
                                    <div className="program-type-name">{programTypeData.key}</div>
                                    <div className="skills-ctr">
                                        {
                                            groupedByPrograms.map(function (programData) {
                                                var programId = "{0}".format(programData.values[0].programId);
                                                return (<div className="skill-checkbox-ctr">
                                                    <SkilltronUI.util.Checkbox
                                                        checked={me.state.selectedPrograms.indexOf(programId) > -1}
                                                        disabled={me.state.selectedPrograms.indexOf(programId) > -1 ? false : (selectedPrograms.length === 5)}
                                                        onCheckboxChange={me.toggleSelectedSkill.bind(me, programId)}/>
                                                    <span>{programData.key.split('"')[1]}</span>
                                                </div>);
                                            })
                                        }
                                    </div>
                                </div>);
                            })
                        }
                    </div>
                    <div className="instructions-and-submit-ctr">
                        <AppButton
                            buttonIconCls={"icon-close-delete"}
                            buttonCls={'btn-close'}
                            clickHandler={this.toggleDevelopmentAreasPopup}/>
                        <div
                            className="instructions">{'Add 2 or more areas of focus (Max 5.)'}</div>
                        <AppButton
                            buttonIconCls={"icon-save"}
                            buttonCls={'btn-save'}
                            disabled={(selectedPrograms.length < 2 || selectedPrograms.length > 5)}
                            buttonLabel={"common.submit"}
                            clickHandler={this.selectedPrograms.bind(null, selectedProgramsWithData)}/>
                    </div>
                </div>
            )
        } else {
            return null;
        }
    },

    selectedPrograms: function (selectedProgramsWithData) {
        this.setState({
            selectedProgramsWithData: selectedProgramsWithData,
            showDevelopmentAreasPopup: false
        });
    },

    toggleSelectedSkill: function (skillId) {
        var selectedPrograms = this.state.selectedPrograms;

        if (selectedPrograms.indexOf(skillId) > -1) {
            selectedPrograms.splice(selectedPrograms.indexOf(skillId), 1);
        } else {
            selectedPrograms.push(skillId);
        }
        this.setState({
            selectedPrograms: selectedPrograms
        });
    },

    updateShortTermAspirations: function (aspirationValue) {
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        idapData.aspiration.shortTerm.message = aspirationValue.trim();
        this.updateIdapStateLocal(idapDocument);
    },

    updateLongTermAspiratios: function (aspirationValue) {
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        idapData.aspiration.longTerm.message = aspirationValue.trim();
        this.updateIdapStateLocal(idapDocument);
    },

    setManagerComments: function (commentValue) {
        var idapDocument = this.state.idapDocument;
        idapDocument.managerComment = commentValue.trim();
        this.updateIdapStateLocal(idapDocument);
    },

    updateManagerComments: function (managerComments) {
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        idapData.aspiration.managerComments.message = managerComments.trim();
        this.updateIdapStateLocal(idapDocument);
    },

    updateIdapStateLocal: function (updatedIdap) {
        this.setState({
            idapDocument: updatedIdap
        });
    },

    showManagerCommentsInput: function (e, status) {
        this.setState({
            selectedStatus: status,
            showManagerCommentsInput: true
        })
    },

    hideManagerCommentsInput: function () {
        this.setState({
            selectedStatus: 1,
            showManagerCommentsInput: false
        })
    },

    updateState: function () {
        this.setState({});
    },

    getIdapData: function () {
        var me = this;
        var parameters = {
            "parameters": [
                {
                    "name": "partitionKey",
                    "value": 1002,
                    "logicalCondition": "AND"
                },
                {
                    "name": "documentType",
                    "value": 10,
                    "logicalCondition": "AND"
                },
                {
                    "name": "clientIdentifier",
                    "value": this.props.user.dbPointer.toLowerCase(),
                    "logicalCondition": "AND"
                },
                {
                    "name": "userName",
                    "value": this.props.userName,
                    "logicalCondition": ""
                }],
            "data": {
                "timestamp": this.state.timeStamp
            }
        };

        Skilltron.app.AppHelper.showLoadingMask({text: "Fetching IDAP Detail"});
        var getIdapDataOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/getIdapData"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(parameters),
            callback: function (data) {
                var response = JSON.parse(JSON.parse(data));
                var idapDocument = me.state.idapDocument;
                if (response.Documents.length > 0) {
                    idapDocument = new Skilltron.model.IDAPJourney(response.Documents[0]);
                    var idapDocumentMirror = JSON.parse(JSON.stringify(idapDocument));
                    me.setState({
                        idapDocument: idapDocument,
                        idapDocumentMirror: idapDocumentMirror,
                        updateKey: new Date().valueOf()
                    }, function () {
                        me.getJourneyDetail();
                    });
                }
                me.getAllowedSkills(!idapDocument.idapData.isNew && response.Documents.length > 0 ? response.Documents[0].idapData.developmentAreas : null);
            }
        });
        getIdapDataOperation.submitRequest();
    },

    getJourneyDetail: function () {
        var me = this;
        var apiMethod = "api/myJourney/getJourneyModules/{0}/{1}".format(this.state.idapDocument.journeyId, this.state.idapDocument.userId);
        var getJourneyDetailsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiMethod),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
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

    saveIdap: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: "Saving your IDAP..."});
        var idapDocument = this.state.idapDocument;
        var cosmosApiUrl = "api/myJourney/updateIdapData/false";
        var parameters = idapDocument;
        parameters.logoIdentifier = LogoLoader.getLogoIdentifier();

        if (idapDocument.idapData.isNew) {
            idapDocument.idapData.isNew = false;
            cosmosApiUrl = "api/myJourney/saveIdapData";
        }
        var me = this;

        var getIdapDataOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(cosmosApiUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify({data: parameters}),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var response = JSON.parse(data);
                if (response !== "") {
                    idapDocument.journeyId = response;
                    me.setState({
                        idapDocument: idapDocument,
                        updateKey: new Date().valueOf()
                    }, function () {
                        this.getIdapData();
                    });
                }
            }
        });
        getIdapDataOperation.submitRequest();
    },

    displaySubmissionAlert: function () {
        this.setState({
            showSubmissionAlert: true
        });
    },

    hideSubmissionAlert: function () {
        this.setState({
            showSubmissionAlert: false
        });
    },

    showEditAlert: function (action, removedSkillIds) {
        this.setState({
            removedSkillIds: removedSkillIds,
            showEditAlert: true,
            action: action
        });
    },

    hideEditAlert: function () {
        this.setState({
            showEditAlert: false,
            action: null
        }, function () {
            this.setState({
                idapDocument: this.state.idapDocumentMirror,
                selectedPrograms: JSON.parse(JSON.stringify(this.state.selectedProgramsMirror)),
                selectedProgramsWithData: JSON.parse(JSON.stringify(this.state.selectedProgramsWithDataMirror)),
                updateKey: new Date().valueOf()
            });
        });
    },

    validateDevelopmentArea: function (e, action) {
        var removedSkillIds = this.getRemovedSkillIds();
        if (removedSkillIds.length <= 0) {
            if (action === 1) {
                this.saveIdap();
            } else {
                this.displaySubmissionAlert();
            }
        } else {
            this.showEditAlert(action, removedSkillIds);
        }
    },

    getRemovedSkillIds: function () {
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        var idapDevelopmentAreaSkills = this.state.idapDocument.idapData.developmentAreas.map(function (developmentArea) {
            return developmentArea.skillId;
        });
        var activitySkillIds = [];
        idapData.exposureActivities.forEach(function (activity) {
            activitySkillIds.push(activity.goalElement);
        });
        idapData.experienceActivities.forEach(function (activity) {
            activitySkillIds.push(activity.goalElement);
        });
        var moduleList = this.state.moduleList;
        moduleList.forEach(function (element) {
            activitySkillIds.push(element.skillId);
        });
        var removedSkillIds = [];
        activitySkillIds.forEach(function (skillId) {
            if (!idapDevelopmentAreaSkills.contains(skillId)) {
                removedSkillIds.push(skillId);
            }
        });
        return removedSkillIds;
    },

    submitIdap: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: "Submitting your IDAP..."});
        var parameters = this.state.idapDocument;
        parameters.idapData.idapStatus = Skilltron.model.Journey.Status.SUBMITTED; // Submitted
        parameters.managerComment = "";
        var commentCollection = [].concat(parameters.managerComments).reverse();
        var previousComments = commentCollection.map(function (item) {
            return {
                managerUserId: item.managerUserId,
                comments: item.comments,
                approvalStatus: item.approvalStatus,
                date: item.date
            }
        });
        parameters.managerComments = JSON.stringify(previousComments);
        var me = this;
        me.hideSubmissionAlert();
        this.updateIDAPState(parameters);
    },

    updateIDAPState: function (parameters, isRefreshNeeded) {
        var me = this;
        parameters.logoIdentifier = LogoLoader.getLogoIdentifier();
        var getIdapDataOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/myJourney/updateIdapData/true"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify({data: parameters}),
            callback: function (data) {
                if (data !== "") {
                    var response = JSON.parse(data);
                    Skilltron.app.AppHelper.hideLoadingMask();
                    me.setState({
                        idapDocument: parameters,
                        updateKey: new Date().valueOf()
                    }, function () {
                        if (isRefreshNeeded) {
                            me.getIdapData();
                        }
                    });
                }
            }
        });
        getIdapDataOperation.submitRequest();
    },

    updateJourneyModuleList: function (moduleList) {
        this.setState({
            moduleList: moduleList
        });
    },

    approveIdap: function () {
        this.setState({
            showManagerCommentsInput: false
        }, function () {
            Skilltron.app.AppHelper.showLoadingMask({text: "{0} IDAP...".format(this.state.selectedStatus === 2 ? "Approving" : "Back to Review")});
            var parameters = this.state.idapDocument;
            var commentCollection = [].concat(parameters.managerComments).reverse();
            var previousComments = commentCollection.map(function (item) {
                return {
                    managerUserId: item.managerUserId,
                    comments: item.comments,
                    approvalStatus: item.approvalStatus,
                    date: item.date
                }
            });
            previousComments.push({
                managerUserId: this.props.user.userId,
                comments: parameters.managerComment,
                approvalStatus: this.state.selectedStatus,
                date: moment()
            });
            parameters.managerComments = JSON.stringify(previousComments);
            parameters.idapData.idapStatus = this.state.selectedStatus;
            this.updateIDAPState(parameters, false);
        });

    },


    openUserSelection: function () {
        this.setState({
            viewState: 3
        }, function () {
            this.hideSkillSelection();
        });
    },

    backToView: function () {
        this.setState({
            viewState: 1
        });
    },

    hideSkillSelection: function () {
        this.setState({
            showSkillSelectionPopUp: false
        });
    },

    showSkillSelection: function () {
        this.setState({
            showSkillSelectionPopUp: true
        });
    },

    renderSkillSelectionForFeedback: function () {
        var groupedSkills = this.state.allowedSkills.groupBy(function (skill) {
            return skill.programId;
        });
        var selectedSkillsForFeedback = this.state.selectedSkillsForFeedback;
        var skillGroup = groupedSkills.map(function (group) {
            var programName = group.values[0].programName;
            var skillsToSelect = group.values.map(function (skill) {
                return (<div className="skill-checkbox-ctr">
                    <SkilltronUI.util.Checkbox
                        checked={selectedSkillsForFeedback.contains(skill.skillId)}
                        onCheckboxChange={this.selectSkillForFeedback.bind(this, skill.skillId)}/>
                    <span>{skill.name}</span>
                </div>);
            }, this);
            return <div className={"selection-group"}>
                <div className={"group-title"}>
                    {programName}
                </div>
                <div className={"available-skills"}>
                    {skillsToSelect}
                </div>
            </div>;
        }, this);
        return <div
            className={"feedback-skill-selection development-areas-popup-ctr {0}".format(this.state.showSkillSelectionPopUp ? 'show' : '')}>
            <div className={"skill-selection-heading"}>
                <div className="skill-checkbox-ctr">
                    <SkilltronUI.util.Checkbox
                        checked={selectedSkillsForFeedback.length === this.state.allowedSkills.length}
                        onCheckboxChange={this.selectAllSkillsForFeedback}/>
                    <span>{"Select All"}</span>
                </div>
                <AppButton
                    buttonIconCls={"icon-close-delete"}
                    buttonCls={'btn-close'}
                    clickHandler={this.hideSkillSelection}/>
            </div>
            <div className={"skill-groups"}>
                {skillGroup}
            </div>
            <div className={"button-container"}>
                <AppButton
                    disabled={(this.state.selectedSkillsForFeedback.length === 0)}
                    buttonLabel={"Proceed"}
                    clickHandler={this.openUserSelection}/>
            </div>
        </div>
    },


    selectSkillForFeedback: function (skillId, isChecked) {
        var selectedSkills = this.state.selectedSkillsForFeedback;
        if (!isChecked) {
            selectedSkills.push(skillId);
        } else {
            selectedSkills.splice(selectedSkills.indexOf(skillId), 1);
        }
        this.setState({
            selectedSkillsForFeedback: selectedSkills
        });
    },

    selectAllSkillsForFeedback: function (isChecked) {
        var selectedSkills = this.state.selectedSkillsForFeedback;
        if (!isChecked) {
            selectedSkills = this.state.allowedSkills.map(function (skill) {
                return skill.skillId;
            });
        } else {
            selectedSkills = [];
        }
        this.setState({
            selectedSkillsForFeedback: selectedSkills
        })
    },

    showUserSelection: function () {
        var userIdsToExclude = [this.props.user.userId];
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        var clickMethod = this.generateSurvey;
        /*if (idapData.developmentAreasFeedback.surveyId !== "") {
            clickMethod = this.inviteUsersToSurvey;
            userIdsToExclude = userIdsToExclude.concat(idapData.developmentAreasFeedback.invitedUsers);
        }*/
        return (<div className={"v-span-viewport-below-top-bar col-xs-10 col-xs-offset-1 idap-journey"}>
            <SkilltronUI.util.UserSelectionWidget key={new Date().valueOf()}
                                                  ref="userListing"
                                                  user={this.props.user}
                                                  userIdsToExclude={userIdsToExclude}
                                                  windowHeading={"Select Users to take survey"}
                                                  proceedButtonLabel={this.proceedButtonLabel}
                                                  onProcessSelection={clickMethod}
                                                  onCancel={this.backToView}/>
        </div>);
    },

    inviteUsersToSurvey: function (selectedUsers) {
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        var userIdArray = selectedUsers.map(function (userInfo) {
            return userInfo.userId;
        });
        this.backToView();
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: "Sending survey Invitation"});
        var sendSurveyInviteOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/inviteUsersToSurvey"),
            parameterString: JSON.stringify({
                userIdsToInvite: userIdArray,
                surveyId: idapData.developmentAreasFeedback.surveyId
            }),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                idapData.developmentAreasFeedback.invitedUsers = idapData.developmentAreasFeedback.invitedUsers.concat(userIdArray);
                me.setState({
                    idapDocument: idapDocument
                }, function () {
                    me.updateIDAPState(idapDocument, false);
                });
            }
        });
        sendSurveyInviteOperation.submitRequest();
    },

    generateSurvey: function (selectedUsers) {
        var idapDocument = this.state.idapDocument;
        var idapData = idapDocument.idapData;
        var userIdArray = selectedUsers.map(function (userInfo) {
            return userInfo.userId;
        });
        if (this.state.allowedSkills) {
            var selectedSkills = this.state.allowedSkills.filter(function (skill) {
                return this.state.selectedSkillsForFeedback.contains(skill.skillId);
            }, this);

            var groupedPrograms = selectedSkills.groupBy(function (item) {
                return item.programCategoryName;
            });

            groupedPrograms.sort(function (el1, el2) {
                return el1.key < el2.key;
            });


            this.backToView();
            Skilltron.app.AppHelper.showLoadingMask({text: "Sending survey Invitation"});
            var survey = new Skilltron.model.Survey({title: "Survey for IDAP - {0} {1}".format(this.props.user.firstName, this.props.user.lastName)});
            groupedPrograms.forEach(function (programGroup) {

                var groupedQuestions = programGroup.values.groupBy(function (subElement) {
                    return subElement.programId;
                });
                groupedQuestions.forEach(function (group) {
                    var title = "Provide your valuable Feedback on {0} - ({1})".format(group.values[0].programName, group.values[0].programCategoryName.toUpperCase());
                    var surveyGroupQuestion = new Skilltron.model.SurveyQuestion({
                        isNew: true,
                        type: Skilltron.model.SurveyQuestion.QuestionTypes.GROUP,
                        title: title
                    });
                    surveyGroupQuestion.properties["fields"] = [];
                    group.values.forEach(function (value) {
                        title = "{0}".format(value.name);
                        var surveyQuestion = new Skilltron.model.SurveyQuestion({
                            isNew: true,
                            type: Skilltron.model.SurveyQuestion.QuestionTypes.RATING,
                            properties: {steps: 5},
                            title: title
                        });
                        surveyGroupQuestion.properties.fields.push(surveyQuestion);
                    });
                    survey.fields.push(surveyGroupQuestion);
                });
            });
            survey["userIdsToInvite"] = userIdArray;
            survey["journeyId"] = idapDocument.journeyId;
            idapDocument.idapData.developmentAreasFeedback.invitedUsers = userIdArray;
            survey["idapDocument"] = {data: idapDocument};
            var me = this;
            var getUserInfo = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/generateSurveyAndInvitePeople"),
                parameterString: JSON.stringify(survey),
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var idapDocumentUpdated = JSON.parse(data);
                    idapDocumentUpdated.idapData.isNew = false;
                    idapDocumentUpdated.idapData.developmentAreasFeedback.invitedUsers = userIdArray;
                    me.setState({
                        idapDocument: idapDocumentUpdated
                    }, function () {
                        me.getIdapData();
                    });
                }
            });
            getUserInfo.submitRequest();
        } else {
            Skilltron.app.AppHelper.showUserAlert({messageText: "You are not enrolled to any {0}. Please enroll to any {0} to get feedback.".format(S.getLocaleText("common.skill"))});
        }
    },

    proceedButtonLabel: function (markedUserCount) {
        return S.getLocaleText("admin.userDeviceManagement.proceedButtonLabel").format(markedUserCount, (markedUserCount === 1) ? S.getLocaleText("common.singleUser") : S.getLocaleText("common.multipleUsers"));
    },

});
