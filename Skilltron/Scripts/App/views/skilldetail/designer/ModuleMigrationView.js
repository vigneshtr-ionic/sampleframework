import {setRefreshSkill} from "../../../redux/actions/skill/SkillActions";
import {setRefreshModule} from "../../../redux/actions/module/ModuleActions";
import {connect} from "react-redux";
import getErrorMessage from "../../../errors/baseErrorCode";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skilldetail");

const ModuleMigrationView = React.createClass({
    propTypes: {
        skillId: React.PropTypes.number,
        user: React.PropTypes.object.isRequired,
        onCancel: React.PropTypes.func,
        moduleData: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        onSuccess: React.PropTypes.func,
        isCloningMode: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            onCancel: Utils.emptyFn,
            onSuccess: Utils.emptyFn,
            isCloningMode: false
        };
    },

    getInitialState: function () {
        return {
            destinationSkills: [],
            selectedSkillId: 0,
            learnersNotPartOfDestinationSkill: [],
            displayConfirmationPopup: false,
            viewState: 1, //1 - skill dropdown , 2 - difference learner screen, 3 - success message  screen, 4  - no permission message, 5 - Classroom audience clone confirmation
        };
    },

    componentDidMount: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: this.props.isCloningMode ? 
                                S.getLocaleText("common.clone.fetchingSkillsMessageForClone")
                                    .format(S.getLocaleText("skillDetailedView.moduletypes."+(this.props.moduleData.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM ?
                                            "classroom":"selfpaced"
                                    )))
                                :S.getLocaleText("common.clone.fetchingSkillsMessageForMove")});
        var getSkillsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getSkillHavingPermission/{0}/{1}".format(Skilltron.model.CorpUser.SkillLevelPermissions.ADD_SELFPACED_MODULES, this.props.userContext)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                if (!me.props.isCloningMode) {
                    result = result.filter(function (skillItem) {
                        return (skillItem.skillId !== me.props.skillId);
                    });
                }
                if (result.length === 0) {
                    me.setState({viewState: 4});
                } else {
                    me.setState({destinationSkills: result});
                }
            }
        });
        getSkillsOperation.submitRequest();
    },

    render: function () {
        var popupTitle = S.getLocaleText(this.props.isCloningMode ? "common.clone.cloneModule" : "common.clone.moveModule");
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="module-migration-view">
                <div className="view-container">
                    <div className="journey-planner-header">
                        <AppIcon iconCls={"icon-whiteboard"} ctrCls="journey-planner-icon"/>
                        <div className="title">{popupTitle}</div>
                    </div>

                    {this.renderViewState()}
                    <AppButton buttonCls="close-popup secondary-button"
                               clickHandler={this.props.onCancel}
                               buttonData={true}
                               buttonIconCls="icon-close-delete"/>
                </div>
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    renderViewState: function () {
        var toRender = "";
        switch (this.state.viewState) {
            case 1:
                var skillOptions = this.state.destinationSkills.map(function (skillItem) {
                    return {
                        value: skillItem.skillId,
                        label: "{0} ({1})".format(skillItem.name, skillItem.programName),
                        programType : skillItem.programType
                    };
                });
                // Sorting skill  options in alphabetical order
                skillOptions.sort(function (s1, s2) {
                    if (s1.label.toLowerCase() > s2.label.toLowerCase()) {
                        return 1;
                    } else if (s1.label.toLowerCase() < s2.label.toLowerCase()) {
                        return -1;
                    } else {
                        return 0;
                    }
                });
                var selectedSkill = skillOptions.find(function (item) {
                    return item.value === this.state.selectedSkillId;
                }, this);
                toRender = (
                    <div className="class-room-wrapper data-input-form">
                        <div className="top-container dropdown-container">
                            <div className="input-item">
                                <div
                                    className="input-label-item skill-label">{S.getLocaleText("common.conditionalSkill")}</div>
                                <div className="half-width">
                                    <div className="dropdown-input skill-dropdown">
                                        <SelectControl
                                            onChange={this.selectSkill}
                                            value={selectedSkill}
                                            placeholder={S.getLocaleText("common.clone.selectSkill")}
                                            options={skillOptions}/>
                                    </div>
                                </div>
                            </div>
                        </div>
                        { selectedSkill?.programType != null && (
                        <div className="migration-warning">
                            <AppIcon iconCls="icon-alert-bold" isNewIcon={true}/>
                            <div>
                            {selectedSkill.programType == 1 
                                ? S.getLocaleText("moduleMigrationViewMessage.moveToContentFolder").format(selectedSkill.label)
                                : S.getLocaleText("moduleMigrationViewMessage.moveToSkill").format(this.props.moduleData?.name)
                            }
                            </div>
                        </div>
                        )}
                        <div className="button-container text-center">
                            <AppButton buttonLabel="common.cancelButton"
                                       buttonCls="text-uppercase secondary-button"
                                       buttonData={false}
                                       buttonIconCls="icon-close-delete"
                                       clickHandler={this.props.onCancel}
                            />
                            <AppButton buttonLabel="common.apply"
                                       buttonCls="text-uppercase action"
                                       buttonIconCls="icon-okay"
                                       disabled={this.state.selectedSkillId === 0}
                                       clickHandler={this.getSkillLearnerInfo}
                            />
                        </div>
                    </div>
                );

                break;
            case 2 :
                var destinationSkillDetails = this.state.destinationSkills.find(function (item) {
                    return item.skillId === this.state.selectedSkillId;
                }, this);
                toRender = (
                    <div className="class-room-wrapper data-input-form">
                        <div className="top-container">
                            {S.getLocaleText("common.clone.skillLearnerMoveWarning")
                            .format(this.state.learnersNotPartOfDestinationSkill.length, (this.state.learnersNotPartOfDestinationSkill.length > 1) ? S.getLocaleText("common.learners") : S.getLocaleText("common.learner"), this.props.moduleData.name, destinationSkillDetails.name, S.getLocaleText("common.skill"),S.getLocaleText("common.skill"),S.getLocaleText("common.skill"))}
                        </div>
                        <div className="button-container text-center">
                            <AppButton buttonLabel="common.noButton"
                                       buttonCls="text-uppercase secondary-button"
                                       buttonIconCls="icon-close-delete"
                                       clickHandler={this.moveSelfpacedModuleToNewSkill}/>
                            <AppButton buttonLabel="common.yesButton"
                                       buttonCls="text-uppercase action"
                                       buttonIconCls="icon-okay"
                                       clickHandler={this.proceedToEnrollLearners}/>
                            <AppButton buttonLabel="common.cancelButton"
                                       buttonCls="text-uppercase secondary-button"
                                       buttonIconCls="icon-close-delete"
                                       clickHandler={this.removeConfirmation}/>
                        </div>
                    </div>

                );
                break;
            case 3:
                const operationText = (this.props.isCloningMode) ? S.getLocaleText("common.clone.clonedSuccessfully") : S.getLocaleText("common.clone.movedSuccessfully");
                toRender = (
                    <div className="class-room-wrapper data-input-form">
                        <div className="top-container">
                            {operationText}
                        </div>
                        <div className="button-container text-center">
                            <AppButton buttonLabel="common.okayButton"
                                       buttonCls="text-uppercase action"
                                       buttonIconCls="icon-okay"
                                       clickHandler={this.onSuccess}/>

                        </div>
                    </div>

                );
                break;
            case 4:
                toRender = (
                    <div className="class-room-wrapper data-input-form">
                        <div className="top-container">
                            {S.getLocaleText("common.clone.noAuthorizedSkills")}
                        </div>
                        <div className="button-container text-center">
                            <AppButton buttonLabel="common.okayButton"
                                       buttonCls="text-uppercase action"
                                       buttonIconCls="icon-okay"
                                       clickHandler={this.props.onCancel}/>

                        </div>
                    </div>
                );
                break;
            case 5:
                toRender = (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert displayIcon={false}
                                                                         messageText={S.getLocaleText("common.clone.iltConfirmation")}
                                                                         onSubmit={this.cloneClassRoomModule.bind(this, true)}
                                                                         onCancel={this.cloneClassRoomModule.bind(this, false)}/>
                    </SkilltronUI.util.LocalizedOverlay>);
                break;
            case 6:
                toRender = (
                    <SkilltronUI.util.LocalizedOverlay ctrCls={"full-app-overlay"}>
                        <SkilltronUI.util.CorporateUserConfirmationAlert displayIcon={false}
                                                                         messageText={S.getLocaleText("common.clone.iltUnavailableParticipantsConfirmation")}
                                                                         yesButtonText={S.getLocaleText("common.proceed")}
                                                                         noButtonText={S.getLocaleText("common.cancelButton")}
                                                                         onSubmit={this.cloneClassRoomModule.bind(this, false)}
                                                                         onCancel={this.hideAlert}/>
                    </SkilltronUI.util.LocalizedOverlay>);
                break;
            default:
        }
        return toRender;
    },

    hideAlert: function () {
        this.setState({
            viewState: 1
        });
    },

    cloneClassRoomModule: function (withAudience, e) {
        this.setState({
            viewState: 1
        }, function () {
            var me = this;
            Skilltron.app.AppHelper.showLoadingMask({text: ""});
            var cloneClassroomModuleOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/cloneClassroomModule"),
                callType: Heuristix.AjaxCaller.MethodTypes.POST,
                parameterString: JSON.stringify({
                    moduleId: this.props.moduleData.moduleId,
                    fromSkillId: this.props.skillId,
                    toSkillId: this.state.selectedSkillId,
                    audienceToBeCloned: withAudience
                }),
                callback: function (data) {
                    var result = JSON.parse(data);
                    if (me.props.moduleData.isDraft() && me.isSourceAndDestinationSkillIdsAreSame()) {
                        me.clearCacheOnModuleAndSkills();
                    }
                    me.getModuleSurveyDefinition(result);
                }
            });
            cloneClassroomModuleOperation.submitRequest({
                errorHandler: function (status, statusText, responseText) {
                    const response = JSON.parse(responseText);
                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: getErrorMessage(response?.errorCode) || response?.message,
                            okButtonClickHandler: me.props.onCancel
                        });
                }
            });
        });
    },

    onSuccess: function () {
        var selectedSkill = this.state.destinationSkills.find(function (skill) {
            return skill.skillId === this.state.selectedSkillId;
        }, this);
        this.props.onSuccess(0, selectedSkill);
    },

    selectSkill: function (toSelect) {
        if (toSelect) {
            this.setState({selectedSkillId: toSelect.value});
        } else {
            this.setState({selectedSkillId: 0});
        }
    },

    getSkillLearnerInfo: function () {
        if (!this.props.isCloningMode) { // Move mode
            var me = this;
            Skilltron.app.AppHelper.showLoadingMask({text: ""});
            var isModuleAssignmentEvaluatorsInDestinationSkill = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getAssignmentEvaluatorsNotInDestinationSkill?moduleId={0}&toSkillId={1}"
                    .format(this.props.moduleData.moduleId, this.state.selectedSkillId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var trainersNotInDestinationSkill = JSON.parse(data);
                    if (trainersNotInDestinationSkill && trainersNotInDestinationSkill.length > 0) {
                        var destSkill = me.state.destinationSkills.find(function (s) {
                            return s.skillId === me.state.selectedSkillId;
                        });
                        var users = trainersNotInDestinationSkill.map(function (u) {
                            return u.displayName;
                        });
                        ;

                        Skilltron.app.AppHelper.showUserAlert({
                            messageText: S.getLocaleText("moduleMigrationView.moduleEvaluatorsMsg").format(users.join(", "), destSkill.name)
                        });
                    } else {
                        me.proceedWithGetSkillLearnerInfo();
                    }
                }
            });
            isModuleAssignmentEvaluatorsInDestinationSkill.submitRequest();
        } else {
            this.proceedWithGetSkillLearnerInfo();
        }
    },

    proceedWithGetSkillLearnerInfo: function () {
        var serviceUrl = "api/module/moveSelfpacedModuleToNewSkill/{0}/{1}/{2}".format(this.props.skillId, this.state.selectedSkillId, this.props.moduleData.moduleId);
        if (!this.props.moduleData.isDraft()) {
            serviceUrl = "api/module/checkLearnerDifferenceAndTriggerModuleMove/{0}/{1}/{2}".format(this.props.skillId, this.state.selectedSkillId, this.props.moduleData.moduleId);
        }

        if (this.props.isCloningMode) {
            const queryString = "fromSkillId={0}&toSkillId={1}&moduleId={2}&versioning={3}"
                                    .format(this.props.skillId, this.state.selectedSkillId, this.props.moduleData.moduleId, false);
            serviceUrl = `api/module/cloneModuleToNewSkill?${queryString}`
        }

        if (this.props.isCloningMode) {
            if (this.props.moduleData.isClassRoomModule()) {
                this.setState({
                    viewState: (this.isSourceAndDestinationSkillIdsAreSame()) ? 5 : 6
                });
            } else {
                this.executeMigrationOperation(serviceUrl);
            }
        } else {
            this.executeMigrationOperation(serviceUrl);
        }

    },

    isSourceAndDestinationSkillIdsAreSame () {
        return this.props.skillId === this.state.selectedSkillId ;
    },

    executeMigrationOperation: function (serviceUrl) {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({text: ""});
        this.hideAlert();
        var getLearnerDifferenceOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl(serviceUrl),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                if (me.props.moduleData.isDraft() && me.isSourceAndDestinationSkillIdsAreSame()) {
                    me.clearCacheOnModuleAndSkills();
                }
                var result = JSON.parse(data);
                if (!me.props.isCloningMode) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    if (me.props.moduleData.isDraft()) {
                        me.setState({viewState: 3});
                    } else {
                        if (result.length === 0) {
                            me.setState({viewState: 3});
                        } else {
                            me.setState({learnersNotPartOfDestinationSkill: result, viewState: 2});
                        }
                    }
                } else {
                    me.getModuleSurveyDefinition(result);
                }
            }
        });
        getLearnerDifferenceOperation.submitRequest({
            errorHandler: function (status, statusText, responseText) {
                const response = JSON.parse(responseText);
                    Skilltron.app.AppHelper.showUserAlert({
                        messageText: getErrorMessage(response?.errorCode) || response?.message,
                        okButtonClickHandler: me.props.onCancel
                    });
            }
        });
    },

    clearCacheOnModuleAndSkills() {
        this.props.setRefreshSkill({
            refreshSkill: true
        })
        this.props.setRefreshModule({
            refreshModule: true
        })
    },

    removeConfirmation: function () {
        this.setState({learnersNotPartOfDestinationSkill: [], viewState: 1});
    },

    proceedToEnrollLearners: function () {
        var me = this;
        this.removeConfirmation();
        Skilltron.app.AppHelper.showLoadingMask({text: ""});
        var enrollLearnersToDesignation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/proceedToEnrollLearners/{0}/{1}/{2}".format(this.props.skillId, this.state.selectedSkillId, this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                me.setState({viewState: 3});
            }
        });
        enrollLearnersToDesignation.submitRequest();

    },

    moveSelfpacedModuleToNewSkill: function () {
        var me = this;
        this.removeConfirmation();
        Skilltron.app.AppHelper.showLoadingMask({text: ""});
        var enrollLearnersToDesignation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/proceedToDeleteLearnerData/{0}/{1}/{2}".format(this.props.skillId, this.state.selectedSkillId, this.props.moduleData.moduleId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var result = JSON.parse(data);
                me.setState({viewState: 3});
            }
        });
        enrollLearnersToDesignation.submitRequest();
    },

    getModuleSurveyDefinition: function (cloneResponse) {
        var me = this;
        if (this.props.moduleData.surveyId && this.props.moduleData.surveyId !== "") {
            var updateMetaInfoOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/getTypeForm/{0}").format(this.props.moduleData.surveyId),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    data = JSON.parse(JSON.parse(data));
                    if (typeof data.fields !== "undefined") {
                        data.isNew = false;
                        data.display = data._links.display;
                        var survey = new Skilltron.model.Survey(data);
                        survey.curateFieldTypes();
                        me.cloneSurvey(cloneResponse, survey);
                    }
                }
            });
            updateMetaInfoOperation.submitRequest();
        } else {
            this.completeCloneOperation(cloneResponse);
        }
    },

    cloneSurvey: function (cloneResponse, survey) {
        var surveyQuestions = survey.fields;
        var lastQuestion = surveyQuestions[surveyQuestions.length - 1];
        if (lastQuestion.isNew && !lastQuestion.isValidNewQuestion()) {
            var deleteQuestion = surveyQuestions.findAndRemove(function (question) {
                return question.id === lastQuestion.id;
            });
            if (deleteQuestion) {
                survey.fields = surveyQuestions;
            }
        } else {
            lastQuestion.isNew = false;
        }

        survey.checkAndRemoveInvalidGroupQuestions();

        var surveyObject = JSON.parse(JSON.stringify(survey));
        surveyObject = this.filterObject(surveyObject, "id");
        surveyObject = this.filterObject(surveyObject, "isNew");
        surveyObject = this.filterObject(surveyObject, "audienceCompleted");
        if (surveyObject.logic && surveyObject.logic.length === 0) {
            delete surveyObject.logic;
        }
        var me = this;
        var createNewSurveyOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/module/createSurvey/{0}?isModule=true".format(cloneResponse.newModuleId)),
            parameterString: JSON.stringify(surveyObject),
            callback: function (response) {
                me.completeCloneOperation(cloneResponse);
            }
        });
        createNewSurveyOperation.submitRequest();
    },

    completeCloneOperation: function (cloneResponse) {
        Skilltron.app.AppHelper.hideLoadingMask();

        var me = this;
        var onComplete = function () {
            var selectedSkill = me.state.destinationSkills.find(function (skill) {
                return skill.skillId === me.state.selectedSkillId;
            });
            if (me.props.skillId === me.state.selectedSkillId) {
                me.props.onSuccess(cloneResponse.newModuleId, selectedSkill);
            } else {
                me.setState({viewState: 3});
            }
        };

        if (cloneResponse.assignmentEvaluatorsPresentInModule === true) {
            Skilltron.app.AppHelper.showUserAlert({
                messageText: S.getLocaleText("moduleMigrationView.moduleEvaluatorsMsgOnClone"),
                okButtonClickHandler: () => onComplete
            });
        } else {
            onComplete();
        }
    },

    filterObject: function (obj, propToDelete) {
        for (var property in obj) {
            if (obj.hasOwnProperty(property)) {
                if (typeof obj[property] == "object") {
                    this.filterObject(obj[property], propToDelete);
                } else {
                    if (property === propToDelete) {
                        delete obj[property];
                    }
                }
            }
        }
        return obj;
    },

});

const mapDispatchToProps = (dispatch, componentProps) => ({
    setRefreshSkill: (data) => dispatch(setRefreshSkill(data)),
    setRefreshModule: (data) => dispatch(setRefreshModule(data))
})

SkilltronUI.view.skilldetail.ModuleMigrationView = connect(null, mapDispatchToProps)(ModuleMigrationView);
