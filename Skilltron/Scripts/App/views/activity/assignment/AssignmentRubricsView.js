import { isNilOrEmpty } from "../../../helpers/CommonHelper";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.assignment");

SkilltronUI.view.assignment.AssignmentRubricsView = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        questionIndex: React.PropTypes.number,
        buttonCls: React.PropTypes.string,
        isLearnerView: React.PropTypes.bool,
        isButtonDisabled: React.PropTypes.bool,
        assignmentData: React.PropTypes.object,
        onRubricsUpdate: React.PropTypes.func,
        isTrainerGrading: React.PropTypes.bool,
        usersRubricGrades: React.PropTypes.array,
        isUserGraded: React.PropTypes.bool,
        headerLbl: React.PropTypes.string,
        user: React.PropTypes.object.isRequired
    },
    getDefaultProps: function () {
        return {
            ctrCls: "",
            questionIndex: 0,
            buttonCls: "",
            isLearnerView: false,
            isButtonDisabled: false,
            assignmentData: {},
            onRubricsUpdate: Utils.emptyFn,
            isTrainerGrading: false,
            usersRubricGrades: [],
            isUserGraded: false,
            headerLbl: "",
            btnLbl: ""
        };
    },
    getInitialState: function () {
        return {
            questionRubrics: [],
            assignmentData: this.props.assignmentData,
            showQuestionRubrics: false,
            rubricsMirror: [],
            customRubricsMirror: [],
            usersRubricGrades: this.props.usersRubricGrades || [],
            predefinedRubricTemplates: this.getRubricTemplates(),
            currentRubricTemplate: this.getCurrentRubricTemplate()
        }
    },

    render: function () {
        return <div className={"rubrics-flow-ctr"}>
            <AppButton buttonLabel={this.props.btnLbl || S.getLocaleText("assignmentView.defineRubrics")}
                       buttonCls={this.props.buttonCls}
                       clickHandler={this.defineQuestionRubrics}
                       disabled={this.props.isButtonDisabled} uniqueId={1756103574732}/>
            {this.renderQuestionRubrics()}
        </div>
    },

    defineQuestionRubrics: function () {
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("assignmentView.retrievingRubrics")});
        var me = this;
        var getAssignmentQuestionRubrics = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/getAssignmentQuestionRubrics?questionId={0}".format(me.state.assignmentData.assignmentQuestions[me.props.questionIndex].questionId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var resp = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                if (!me.props.isTrainerGrading && !me.props.isLearnerView) {
                    var assignmentData = me.state.assignmentData;
                    assignmentData.assignmentQuestions[me.props.questionIndex].setRubrics(resp);
                    me.calculateAndSetMaxPointsForRubrics(assignmentData.assignmentQuestions[me.props.questionIndex].questionRubrics);
                    me.setState({
                        showQuestionRubrics: true,
                        assignmentData: assignmentData,
                        rubricsMirror: JSON.parse(JSON.stringify(assignmentData.assignmentQuestions[me.props.questionIndex].questionRubrics))
                    })
                } else {
                    var usersRubricGrades = me.state.usersRubricGrades;
                    if (usersRubricGrades.length === 0) {
                        usersRubricGrades = resp.map(function (item) {
                            return {rubricId: item.rubricId, score: null, weightage: item.weightage}
                        });
                    }

                    me.setState({
                        showQuestionRubrics: true,
                        questionRubrics: resp,
                        usersRubricGrades: me.props.isUserGraded ? me.props.usersRubricGrades : usersRubricGrades
                    })
                }
            }
        });
        getAssignmentQuestionRubrics.submitRequest();
    },

    renderQuestionRubrics: function () {
        if (this.state.showQuestionRubrics) {
            if (this.props.isTrainerGrading || (this.props.isLearnerView && this.props.isUserGraded)) {
                return this.getRubricElementWithScoreView();
            } else {
                var currentQuestion = this.state.assignmentData.assignmentQuestions[this.props.questionIndex];
                var currentRubrics = currentQuestion.questionRubrics;
                var showTemplateSelector = false;

                if (this.props.isLearnerView) {
                    currentRubrics = this.state.questionRubrics;
                } else if (this.state.predefinedRubricTemplates.length > 0) {
                    showTemplateSelector = true;
                }

                var remainingWeightage = 100;
                var rubricElements = [];
                currentRubrics.forEach(function (rubric, i) {
                    if (rubric.weightage) {
                        remainingWeightage = (remainingWeightage - rubric.weightage) < 0 ? 0 : (remainingWeightage - rubric.weightage);
                    }
                    var isRowDisabled = true;
                    if (!this.props.isLearnerView) {
                        if (this.state.currentRubricTemplate && this.state.currentRubricTemplate.id !== 0) {
                            isRowDisabled = true;
                        } else {
                            if (i === 0) {
                                isRowDisabled = false;
                            } else if (rubric.rubricDefinition && rubric.targetScore && rubric.weightage) {
                                isRowDisabled = false;
                            } else if ((rubric.targetScore === 0 || rubric.targetScore === "") && rubric.weightage) {
                                isRowDisabled = false;
                            } else if ((currentRubrics[i - 1].rubricDefinition && currentRubrics[i - 1].targetScore && currentRubrics[i - 1].weightage && remainingWeightage !== 0)) {
                                isRowDisabled = false;
                            }
                        }
                    }

                    rubricElements.push(<div key={i} className={"rubric-item-ctr"}>
                        <div className={"rubrics-def"}>
                            <input type="text"
                                   disabled={isRowDisabled}
                                   placeholder={!isRowDisabled ? S.getLocaleText("assignmentView.rubricDefinitionPlaceHolder") : ""}
                                   onChange={this.setRubricsText.bind(this, i)}
                                   value={rubric.rubricDefinition}/>
                        </div>
                        <div className={"rubrics-target"}>
                            <input type="text"
                                   disabled={!rubric.rubricDefinition || isRowDisabled}
                                   onChange={this.setTargetScore.bind(this, i)}
                                   value={rubric.targetScore}/>
                        </div>
                        <div className={"rubrics-weightage"}>
                            <input type="text"
                                   placeholder={S.getLocaleText("assignmentView.eg2")}
                                   disabled={!rubric.rubricDefinition || isRowDisabled}
                                   onChange={this.setWeightage.bind(this, i)}
                                   value={rubric.weightage}/>
                        </div>
                    </div>)
                }, this);

                var totalWeightage = 100 - remainingWeightage;

                var optionRenderer = function (dropdownItem) {
                    return (
                        <div className={"rubric-template-item"}>
                            <div className="item-text">{dropdownItem.name}</div>
                        </div>);
                };

                var displayRenderer = function (dropdownItem) {
                    return (
                        <div className={"rubric-template-item"}>
                            <div className="item-text display-text">{dropdownItem.name}</div>
                        </div>);
                };

                var proceedBtnDisabled = this.getAllowedWeightageForRubric(-1) !== 0 || !this.isTargetAndWeightageAdded()
                return (<SkilltronUI.util.LocalizedOverlay key={1} ctrCls={"full-app-overlay"}>
                    <div className={"rubrics-view"}>
                        <Scrollbars className="rubrics-ctr">
                            <div className={"rubrics-header"}>
                                {this.props.headerLbl || S.getLocaleText("assignmentView.defineRubricElements")}
                                {showTemplateSelector ? <div className={"template-selector"}>
                                    {S.getLocaleText("assignmentView.rubricTemplate")}
                                    <SelectControl name="form-field-name" className={""}
                                                   ref={"dropdownbox"} value={this.state.currentRubricTemplate}
                                                   optionRenderer={optionRenderer}
                                                   valueRenderer={displayRenderer} searchable={false}
                                                   clearable={false} options={this.state.predefinedRubricTemplates}
                                                   onChange={this.selectRubricTemplate}/>
                                </div> : ""}
                            </div>
                            <div className={"rubrics-elements-ctr"}>
                                <div className={"rubrics-def-header"}>
                                    <div className={"rubrics-def"}>
                                        {S.getLocaleText("assignmentView.elements")}
                                    </div>
                                    <div className={"rubrics-target"}>
                                        {S.getLocaleText("assignmentView.targetScore")}
                                    </div>
                                    {!this.props.isLearnerView ?
                                        <div className={"rubrics-weightage"}>
                                            {S.getLocaleText("assignmentView.weightageRemaining")}
                                            <div
                                                className={"total-weightage {0}".format(totalWeightage === 100 ? "green-color" : "red-color")}>{totalWeightage}%
                                            </div>
                                        </div> :
                                        <div className={"rubrics-weightage"}>
                                            {S.getLocaleText("assignmentView.weightage")}
                                        </div>}
                                </div>
                                <div className={"rubrics-elements-data"}>
                                    {rubricElements}
                                </div>
                            </div>
                            {!this.props.isLearnerView ?
                                <div className={"total-score-ctr"}>
                                    <div className={"total-score"}> Total Score
                                        : {this.calculateMaxPointsForRubrics(this.state.assignmentData.assignmentQuestions[this.props.questionIndex].questionRubrics)} </div>
                                </div> : ""}

                            <div className={"buttons-ctr"}>
                                <AppButton buttonCls="secondary-button"
                                           buttonLabel={this.props.isLearnerView ? S.getLocaleText("common.okayButton") : S.getLocaleText("common.cancelButton")}
                                           clickHandler={this.hideQuestionRubrics}/>
                                {!this.props.isLearnerView ? <AppButton buttonCls="action"
                                                                        disabled={proceedBtnDisabled}
                                                                        buttonLabel={S.getLocaleText("common.proceed")}
                                                                        clickHandler={this.saveRubrics}/> : ""}
                            </div>
                        </Scrollbars>
                    </div>
                </SkilltronUI.util.LocalizedOverlay>);
            }
        }

        return "";
    },

    selectRubricTemplate: function (template) {
        var assignmentData = this.state.assignmentData;
        var customRubricsMirror = this.state.customRubricsMirror;
        if (template.id !== this.state.currentRubricTemplate.id) {
            if (this.state.currentRubricTemplate.id === 0) {
                customRubricsMirror = JSON.parse(JSON.stringify(assignmentData.assignmentQuestions[this.props.questionIndex].questionRubrics));
            }
            if (template.id === 0) {
                assignmentData.assignmentQuestions[this.props.questionIndex].setRubrics(this.state.customRubricsMirror);
            } else {
                assignmentData.assignmentQuestions[this.props.questionIndex].setRubrics(template.rubricParameters);
            }
            this.calculateAndSetMaxPointsForRubrics(assignmentData.assignmentQuestions[this.props.questionIndex].questionRubrics);

            this.setState({
                currentRubricTemplate: template,
                assignmentData: assignmentData,
                customRubricsMirror: customRubricsMirror
            })
        }
    },

    getRubricTemplates: function () {
        var systemConfigStr = this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.SYSTEM_CONFIGURATION);
        var systemConfig = JSON.parse(systemConfigStr || "{}");
        var clientDefaults = systemConfig && systemConfig.clientDefaults ? systemConfig.clientDefaults : {};
        var rubricTemplates = clientDefaults && clientDefaults.assignmentRubricTemplates ? clientDefaults.assignmentRubricTemplates : [];
        if (rubricTemplates.length > 0) {
            rubricTemplates.unshift({name: "Custom", id: 0, rubricParameters: []})
        }
        return rubricTemplates;
    },

    getCurrentRubricTemplate: function () {
        var predefinedTemplates = this.getRubricTemplates();
        if (predefinedTemplates.length > 0) {
            var templateId = this.props.assignmentData.getRubricTemplateId(this.props.questionIndex);
            return predefinedTemplates.find(function (item) {
                return item.id === templateId
            });
        } else {
            return null;
        }
    },

    calculateMaxPointsForRubrics: function (gradeRubrics) {
        var maxPoints = 0;
        gradeRubrics.forEach(function (item) {
            if (item.targetScore && item.weightage) {
                maxPoints = maxPoints + (item.targetScore * (item.weightage / 100));
            }
        });
        maxPoints = Number(Math.round(maxPoints + 'e' + 2) + 'e-' + 2);
        return maxPoints;
    },

    calculateAndSetMaxPointsForRubrics: function (gradeRubrics) {
        var maxPoints = this.calculateMaxPointsForRubrics(gradeRubrics);
        this.state.assignmentData.setMaxPoints(this.props.questionIndex, maxPoints);
    },


    getRubricElementWithScoreView: function () {
        var rubricElements = [];
        var isUserGraded = this.props.isUserGraded;
        var me = this;
        this.state.questionRubrics.forEach(function (rubric, i) {
            var userGradeRubric = this.state.usersRubricGrades.find(function (item) {
                return item.rubricId === rubric.rubricId;
            });
            rubricElements.push(<div className={"rubric-item-ctr"}>
                <div className={"rubrics-def"}>
                    <input type="text"
                           readOnly={true}
                           value={rubric.rubricDefinition}/>
                </div>
                <div className={"rubrics-target"}>
                    <SkilltronUI.util.ActionInput
                        key={rubric.rubricId}
                        ctrCls=""
                        allowDecimal={true}
                        readonly={isUserGraded || this.props.isLearnerView}
                        value={userGradeRubric.score}
                        max={rubric.targetScore}
                        validationFunction={function (value) {
                            return (value <= rubric.targetScore);
                        }}
                        onChange={function (value) {
                            me.setUserRubricScore(value, rubric.rubricId)
                        }}
                    />
                </div>
                <div className={"rubrics-target"}>
                    <input type="text"
                           readOnly={true}
                           value={rubric.targetScore}/>
                </div>
                <div className={"rubrics-weightage"}>
                    <input type="text"
                           readOnly={true}
                           value={rubric.weightage}/>
                </div>
            </div>)
        }, this);
        var toRender = rubricElements.length > 7 ?
            (<div className={"rubrics-view  rubrics-scrollbar"}>
                <Scrollbars className="rubrics-ctr">
                    <div className={"rubrics-header"}>
                        {this.props.headerLbl || S.getLocaleText("assignmentView.defineRubricElements")}
                    </div>
                    <div className={"rubrics-elements-ctr"}>
                        <div className={"rubrics-def-header"}>
                            <div className={"rubrics-def"}>
                                {S.getLocaleText("assignmentView.elements")}
                            </div>
                            <div className={"rubrics-target"}>
                                {S.getLocaleText("assignmentView.yourScore")}
                            </div>
                            <div className={"rubrics-target"}>
                                {S.getLocaleText("assignmentView.targetScore")}
                            </div>
                            <div className={"rubrics-weightage"}>
                                {S.getLocaleText("assignmentView.weightage")}
                            </div>
                        </div>
                        <div className={"rubrics-elements-data"}>
                            {rubricElements}
                        </div>
                    </div>

                    <div className={"buttons-ctr"}>
                        <AppButton buttonCls="secondary-button"
                                   buttonLabel={isUserGraded || this.props.isLearnerView ? S.getLocaleText("common.okayButton") : S.getLocaleText("common.cancelButton")}
                                   clickHandler={this.hideGradeByRubrics}/>
                        {!isUserGraded && !this.props.isLearnerView ? <AppButton buttonCls="action"
                                                                                 disabled={!this.checkIfProceedEnabled()}
                                                                                 buttonLabel={S.getLocaleText("common.proceed")}
                                                                                 clickHandler={this.saveUserRubrics}/> : ""}
                    </div>
                </Scrollbars>
            </div>)
            :
            (<div className={"rubrics-view"}>
                <div className={"rubrics-header"}>
                    {this.props.headerLbl || S.getLocaleText("assignmentView.defineRubricElements")}
                </div>
                <div className={"rubrics-elements-ctr"}>
                    <div className={"rubrics-def-header"}>
                        <div className={"rubrics-def"}>
                            {S.getLocaleText("assignmentView.elements")}
                        </div>
                        <div className={"rubrics-target"}>
                            {S.getLocaleText("assignmentView.yourScore")}
                        </div>
                        <div className={"rubrics-target"}>
                            {S.getLocaleText("assignmentView.targetScore")}
                        </div>
                        <div className={"rubrics-weightage"}>
                            {S.getLocaleText("assignmentView.weightage")}
                        </div>
                    </div>
                    <div className={"rubrics-elements-data"}>
                        {rubricElements}
                    </div>
                </div>

                <div className={"buttons-ctr"}>
                    <AppButton buttonCls="secondary-button"
                               buttonLabel={isUserGraded || this.props.isLearnerView ? S.getLocaleText("common.okayButton") : S.getLocaleText("common.cancelButton")}
                               clickHandler={this.hideGradeByRubrics}/>
                    {!isUserGraded && !this.props.isLearnerView ? <AppButton buttonCls="action"
                                                                             disabled={!this.checkIfProceedEnabled()}
                                                                             buttonLabel={S.getLocaleText("common.proceed")}
                                                                             clickHandler={this.saveUserRubrics}/> : ""}
                </div>
            </div>);
        return <SkilltronUI.util.LocalizedOverlay key={1} ctrCls={"full-app-overlay"}>
            <div className={"rubrics-ctr trainer-grading"}>
                {toRender}
            </div>
        </SkilltronUI.util.LocalizedOverlay>
    },

    setUserRubricScore: function (value, rubricId) {
        var usersRubricGrades = this.state.usersRubricGrades;
        var index = usersRubricGrades.findIndex(function (item) {
            return item.rubricId === rubricId
        });
        usersRubricGrades[index].score = value;
        this.setState({
            usersRubricGrades: usersRubricGrades
        })
    },

    setRubricsText: function (index, e) {
        var value = e.currentTarget.value;
        var assignmentData = this.state.assignmentData;
        assignmentData.assignmentQuestions[this.props.questionIndex].questionRubrics[index].setElementText(value);
        if (!value) {
            assignmentData.assignmentQuestions[this.props.questionIndex].questionRubrics[index].setWeightage(0);
            assignmentData.assignmentQuestions[this.props.questionIndex].questionRubrics[index].setTargetScore(0);
        }
        this.setState({
            assignmentData: assignmentData
        })
    },

    setTargetScore: function (index, e) {
        var value = 0;
        if (e.currentTarget.value) {
            if (e.currentTarget.value === "0-") {
                value = 0;
            } else {
                var decimalRegex = /^[0-9]+[,.]+([0-9]+)?$/g;
                var isDecimalNumber = decimalRegex.test(e.currentTarget.value);
                if (!isDecimalNumber && isNaN(e.currentTarget.value)) {
                    value = 0;
                } else if (parseFloat(e.currentTarget.value) > 0) {
                    if (e.currentTarget.value.startsWith('0')) {
                        value = parseFloat(e.currentTarget.value);
                    } else {
                        value = e.currentTarget.value;
                    }
                }
            }
        } else {
            value = 0
        }

        var assignmentData = this.state.assignmentData;
        assignmentData.assignmentQuestions[this.props.questionIndex].questionRubrics[index].setTargetScore(value);
        this.setState({
            assignmentData: assignmentData
        })
    },

    setWeightage: function (index, e) {
        var value;
        var remainingWieghtageAllowed = this.getAllowedWeightageForRubric(index);
        if (e.currentTarget.value) {
            if (e.currentTarget.value === "0-") {
                value = 0;
            } else {
                if (parseInt(e.currentTarget.value) <= remainingWieghtageAllowed) {
                    value = parseInt(e.currentTarget.value)
                } else if (parseInt(e.currentTarget.value) >= remainingWieghtageAllowed) {
                    value = remainingWieghtageAllowed
                } else {
                    value = 0
                }
            }
        } else {
            value = 0
        }
        var assignmentData = this.state.assignmentData;
        assignmentData.assignmentQuestions[this.props.questionIndex].questionRubrics[index].setWeightage(value);
        this.setState({
            assignmentData: assignmentData
        })
    },

    getAllowedWeightageForRubric: function (index) {
        var currentQuestion = this.state.assignmentData.assignmentQuestions[this.props.questionIndex];
        var currentRubrics = currentQuestion.questionRubrics;
        var remainingWeightage = 100;
        currentRubrics.forEach(function (rubric, i) {
            if (rubric.weightage && index !== i) {
                remainingWeightage = (remainingWeightage - rubric.weightage) < 0 ? 0 : (remainingWeightage - rubric.weightage);
            }
        });
        return remainingWeightage;
    },

    isTargetAndWeightageAdded: function () {
        let isTargetAndWeightageAdded = true;
        const currentQuestion = this.state.assignmentData.assignmentQuestions[this.props.questionIndex];
        const currentRubrics = currentQuestion.questionRubrics;
        currentRubrics.every(function (rubric, i) {
            if (rubric.weightage > 0 && (rubric.targetScore === 0 || rubric.targetScore === "")) {
                isTargetAndWeightageAdded = false;
            }
            return isTargetAndWeightageAdded;
        });
        return isTargetAndWeightageAdded;
    },

    saveRubrics: function () {
        var currentRubrics = this.state.assignmentData.assignmentQuestions[this.props.questionIndex].questionRubrics;
        Skilltron.app.AppHelper.showLoadingMask({text: S.getLocaleText("assignmentView.savingQuestionRubrics")});
        var validRubrics = [];
        currentRubrics.forEach(function (item) {
            if (item.rubricDefinition && item.targetScore && item.weightage) {
                validRubrics.push(item);
            }
        });

        var param = {
            questionRubrics: validRubrics,
            questionId: this.state.assignmentData.assignmentQuestions[this.props.questionIndex].questionId
        }
        var me = this;
        var saveRubricsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/assignment/saveAssignmentQuestionRubrics"),
            parameterString: JSON.stringify(param),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var response = JSON.parse(data);
                var assignmentData = me.state.assignmentData;
                assignmentData.assignmentQuestions[me.props.questionIndex].setRubrics(response);
                me.calculateAndSetMaxPointsForRubrics(assignmentData.assignmentQuestions[me.props.questionIndex].questionRubrics);
                assignmentData.setRubricTemplateId(me.props.questionIndex, me.state.currentRubricTemplate ? me.state.currentRubricTemplate.id : 0);
                me.setState({
                    showQuestionRubrics: false,
                    assignmentData: assignmentData,
                    rubricsMirror: null
                }, me.props.onRubricsUpdate.bind(null, me.state.assignmentData))
            }
        });
        saveRubricsOperation.submitRequest();
    },

    hideQuestionRubrics: function () {
        var assignmentData = this.state.assignmentData;
        assignmentData.assignmentQuestions[this.props.questionIndex].setRubrics(this.state.rubricsMirror);
        this.setState({
            showQuestionRubrics: false,
            assignmentData: assignmentData,
            rubricsMirror: null
        }, this.props.onRubricsUpdate.bind(null, this.state.assignmentData))
    },


    hideGradeByRubrics: function () {
        this.setState({
            showQuestionRubrics: false,
            questionRubrics: []
        })
    },

    saveUserRubrics: function () {
        this.props.onRubricsUpdate(this.state.questionRubrics, this.state.usersRubricGrades);
        this.setState({
            showQuestionRubrics: false,
            questionRubrics: [],
            usersRubricGrades: []
        })
    },
    
    checkIfProceedEnabled: function () {
        return !this.state.usersRubricGrades.some(({ score }) => isNilOrEmpty(score));
    }

});
