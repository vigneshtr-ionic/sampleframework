Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.gradebook");

SkilltronUI.view.gradebook.GradebookScoreView = React.createClass({

    propTypes: {
        gradebook: React.PropTypes.object,
        viewState: React.PropTypes.number,
        courseData: React.PropTypes.object,
        user: React.PropTypes.object,
        isPublishMode: React.PropTypes.bool,
        onPublish: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            viewState: 1, // 1 = fill score, 2 = view grade, 3 = display graph
            isDownloading: false,
            isPublishMode: false,
            onPublish: Utils.emptyFn
        };
    },

    getInitialState: function () {
        // check if custom component selected

        var toPreSelectBatches = [], toSelectComponent = this.props.gradebook.gradebookComponents[0];
        if ((this.props.viewState === 1 || this.props.viewState === 2) && !this.props.isPublishMode) {
            // selecting first batch
            toPreSelectBatches = [this.props.gradebook.applicableBatches[0]];
        } else {
            toPreSelectBatches = this.props.gradebook.applicableBatches;
        }

        if (toSelectComponent.isSubComponent()) {
            // get parentComponent
            toSelectComponent = this.props.gradebook.getParentComponent(this.props.gradebook.gradebookComponents[0].parentComponentId);
        } else {

            if (toSelectComponent.isCustomComponent()) {
                var subComponent = this.props.gradebook.getSubComponent(toSelectComponent.componentId, toPreSelectBatches[0].batchId);
                // add subcomponents
                if (!subComponent) {
                    this.addNewSubcomponent(toSelectComponent, toPreSelectBatches[0].batchId);
                }
            }
        }
        return {
            appliedBatches: toPreSelectBatches,
            studentScoreData: [],
            gradeSettings: [],
            selectedComponentId: toSelectComponent.componentId,
            displayAddNewSubComponentScreen: false,
            subComponentTitle: "",
            allComponentSelected: (this.props.viewState === 3),
            udfFields: [],
            toDisplayFieldId: 0,
            editSubcomponentOperation: false,
            toDisplayStudentDrilldown: false,
            selectedStudent: null,
            toDisplayScoreComponentId: 0
        };
    },

    componentDidMount: function () {
        this.getStudentComponentScoresForGradebook();
        var gradeSettings = JSON.parse(this.props.user.getSettingValue(Skilltron.model.ApplicationSettingTypes.GRADEBOOK_CONFIGURATION));
        this.setState({
            gradeSettings: gradeSettings.gradeConfiguration,
            toDisplayFieldId: (gradeSettings.udfFieldIdsForDisplay) ? gradeSettings.udfFieldIdsForDisplay[0] : 0
        });
    },

    componentWillReceiveProps: function (nextProps) {
        if (nextProps.viewState === 3) {
            if (this.state.appliedBatches.length === 1) {
                this.setState({
                    appliedBatches: this.props.gradebook.applicableBatches,
                    allComponentSelected: true
                }, this.getStudentComponentScoresForGradebook);
            } else {
                this.setState({allComponentSelected: true});
            }
        } else if (this.props.viewState === 3) {
            if (this.state.appliedBatches.length > 1) {
                this.setState({appliedBatches: [this.props.gradebook.applicableBatches[0]]}, this.getStudentComponentScoresForGradebook);
            }
        }
    },

    render: function () {
        var headerComponents = [], selectedComponent = "", componentDropdown = "", exportToExcelButton = "",
            maxPointForCustomComponentComponent = "";
        var studentScoreCollection = [], me = this;
        var saveScoreButton = "", batchSelectionLabel = S.getLocaleText("gradebookView.batchToDisplay");
        var selectedBatchId = this.state.appliedBatches[0].batchId;

        switch (this.props.viewState) {
            case 1:
                if (this.state.displayAddNewSubComponentScreen) {
                    return this.displayComponentDefinitionView();
                }

                selectedComponent = this.props.gradebook.gradebookComponents.find(function (componentItem, i) {
                    return (componentItem.componentId === this.state.selectedComponentId);
                }, this);

                var maxPointHeader = 0;

                if (selectedComponent.isCustomComponentWithSubComponents()) {
                    var subComponent = this.props.gradebook.getSubComponentsForType4(this.state.selectedComponentId, selectedBatchId);
                    subComponent.forEach(function (item) {
                        headerComponents.push(
                            <div className="score-cell subcomponent-header col-xs-3" key={item.componentId}>
                                <div className="subcomponent-container">
                                    <div className="title">{item.name}</div>
                                    <div
                                        className="sub-title">{S.getLocaleText("gradebookView.maxScoreLabel").format(item.maxPoints)}</div>
                                </div>
                                <AppButton buttonIconCls="icon-edit" clickHandler={this.onEditSubcomponent}
                                           buttonData={item}/>
                            </div>
                        )
                    }, this);
                } else {
                    if (selectedComponent.isCustomComponent()) {
                        var subComponent = this.props.gradebook.getSubComponent(this.state.selectedComponentId, selectedBatchId);
                        if (subComponent) {
                            maxPointHeader = subComponent.maxPoints;
                        }
                    } else {
                        maxPointHeader = selectedComponent.maxPoints;
                    }
                    if (selectedComponent) {
                        headerComponents = (
                            <div className="score-cell col-xs-8" key={selectedComponent.componentId}>
                                <div className="title">{selectedComponent.name}</div>
                                {(!selectedComponent.isCustomComponent()) &&
                                <div
                                    className="sub-title">{S.getLocaleText("gradebookView.maxScoreLabel").format(maxPointHeader)}</div>}
                            </div>
                        );
                    }
                }
                studentScoreCollection = this.state.studentScoreData.map(function (studentItem, i) {

                    var componentScore = "";
                    if (selectedComponent.isCustomComponent()) {
                        //get corresponding subComponent based on batchId
                        var subComponent = this.props.gradebook.getSubComponent(this.state.selectedComponentId, selectedBatchId);
                        // get score for subComponent
                        var selectedComponentScore = null;
                        if (subComponent) {
                            selectedComponentScore = studentItem.studentScores.find(function (componentScore) {
                                return (componentScore.componentId === subComponent.componentId);
                            }, this);
                        } else {
                            selectedComponentScore = studentItem.studentScores.find(function (componentScore) {
                                return (componentScore.componentId === selectedComponent.componentId);
                            }, this);
                        }
                        // if not found (subComponent is not saved),so get score from parent and while saving set componentId from subComponent
                        if (!selectedComponentScore) {
                            selectedComponentScore = studentItem.studentScores.find(function (componentScore) {
                                return (componentScore.componentId === selectedComponent.componentId);
                            }, this);
                        }

                        componentScore = (
                            <div className="score-cell col-xs-8" key={selectedComponentScore.componentId}>
                                <SkilltronUI.util.ActionInput
                                    value={selectedComponentScore.getScore()}
                                    placeholder={S.getLocaleText("gradebookView.enterScorePlaceHolder")}
                                    allowDecimal={true}
                                    onChange={function (value) {
                                        value = parseFloat(value);
                                        if (!isNaN(value)) {
                                            selectedComponentScore.setScore(value);
                                        } else {
                                            // to display blank input
                                            selectedComponentScore.setScore("");
                                        }
                                    }}/>
                            </div>
                        );
                    } else {
                        if (selectedComponent.isCustomComponentWithSubComponents()) {
                            //get subComponents
                            var subComponents = this.props.gradebook.getSubComponentsForType4(this.state.selectedComponentId, selectedBatchId);
                            componentScore = [];
                            if (subComponents.length > 0) {
                                subComponents.forEach(function (item, i) {

                                    var scoreObject = studentItem.studentScores.find(function (componentScore) {
                                        return (componentScore.componentId === item.componentId);
                                    });
                                    if (scoreObject) {
                                        if (scoreObject.isHomeOrInClassActivity()) {
                                            componentScore.push(
                                                <div className="score-cell col-xs-3"
                                                     key={"{0}-{1}".format(scoreObject.componentId, i)}>
                                                    {(scoreObject.scoreMetaData !== "[]" && item.scoreMetaData !== "[\"\"]") ? scoreObject.getScore() : ""}
                                                </div>
                                            );
                                        } else {
                                            componentScore.push(
                                                <div className="score-cell col-xs-3" key={scoreObject.componentId}>
                                                    <SkilltronUI.util.ActionInput
                                                        value={scoreObject.getScore()}
                                                        allowDecimal={true}
                                                        placeholder={S.getLocaleText("gradebookView.enterScorePlaceHolder")}
                                                        onChange={function (value) {
                                                            value = parseFloat(value);
                                                            if (!isNaN(value)) {
                                                                scoreObject.setScore(value);
                                                            } else {
                                                                // to display blank input
                                                                scoreObject.setScore("");
                                                            }
                                                        }}/>
                                                </div>
                                            );
                                        }
                                    }
                                });

                            }

                        } else {
                            var selectedComponentScore = studentItem.studentScores.find(function (componentScore) {
                                return (componentScore.componentId === this.state.selectedComponentId);
                            }, this);
                            componentScore = (
                                <div className="score-cell col-xs-8" key={selectedComponentScore.componentId}>
                                    {selectedComponentScore.getScore()}
                                </div>
                            );
                        }

                    }
                    return (
                        <div className="score-row" key={studentItem.getStudentId()}>
                            <div className="score-cell col-xs-4">
                                {studentItem.getStudentName()}
                            </div>
                            {componentScore}
                        </div>
                    );
                }, this);


                var addNewSubcomponentButton = "";
                if (selectedComponent.isCustomComponentWithSubComponents()) {
                    selectedBatchId = this.state.appliedBatches[0].batchId;
                    var subComponent = this.props.gradebook.getSubComponent(this.state.selectedComponentId, selectedBatchId);
                    var subComponentButtonLabel = subComponent ? S.getLocaleText("gradebookView.addAnotherSubComponent") : S.getLocaleText("gradebookView.addSubComponent");
                    saveScoreButton = (
                        <div className="button-ctr">

                            <AppButton buttonLabel={"gradebookView.saveScoreLabel"}
                                       clickHandler={this.saveSubComponent}
                                       buttonCls="action"
                                       buttonIconCls="icon-save" disabled={!subComponent}/>
                            <AppButton buttonLabel={subComponentButtonLabel}
                                       clickHandler={this.displaySubComponentScreen}
                                       buttonCls="action"
                                       buttonIconCls="icon-save"/>
                        </div>
                    )
                }

                if (selectedComponent.isCustomComponent()) {
                    saveScoreButton = (
                        <div className="button-ctr">
                            <AppButton buttonLabel={"gradebookView.saveScoreLabel"}
                                       clickHandler={this.saveSubComponent}
                                       buttonCls="action"
                                       buttonIconCls="icon-save"/>
                        </div>
                    );
                    selectedBatchId = this.state.appliedBatches[0].batchId;

                    var subComponent = this.props.gradebook.getSubComponent(this.state.selectedComponentId, selectedBatchId);
                    if (subComponent) {
                        maxPointForCustomComponentComponent = (
                            <div className="input-item side-by-side">
                                <div
                                    className="col-xs-4 input-label-item">{S.getLocaleText("gradebookView.maxPointsLabel")}</div>
                                <div className="col-xs-8">
                                    <SkilltronUI.util.ActionInput
                                        key={"{0}-{1}".format(selectedComponent.componentId, selectedBatchId)}
                                        value={subComponent.getComponentMaxPoint()}
                                        allowDecimal={true}
                                        placeholder={S.getLocaleText("gradebookView.enterScorePlaceHolder")}
                                        allowOnlyNumbers={true}
                                        onChange={function (value) {
                                            value = parseFloat(value);
                                            subComponent.setComponentMaxPoints(value);
                                            me.setState({});
                                        }}/>
                                </div>
                            </div>
                        );
                    }

                }
                componentDropdown = (
                    <div className="input-item side-by-side">
                        <div
                            className="col-xs-4 input-label-item">{S.getLocaleText("gradebookView.componentToViewScore")}</div>
                        {this.renderComponentDropdown()}
                    </div>
                );


                break;
            case 2:
                var headerComponents = [];
                var isAllBatchSelected = (this.state.appliedBatches.length > 1);
                if (isAllBatchSelected) {
                    headerComponents.push(
                        <div className="score-cell col-xs-3" key={1}>
                            <div className="title">{S.getLocaleText("gradebookView.batchNameLabel")}</div>
                        </div>
                    );
                }

                if (this.shouldDisplayUDFColumn() && this.state.udfFields.length > 0) {
                    var udfLabel = this.state.udfFields[0].userDefinedFields.find(function (udfItem) {
                        return udfItem.fieldId === this.state.toDisplayFieldId;
                    }, this).fieldName;
                    headerComponents.push(
                        <div className="score-cell col-xs-4" key={4}>
                            <div className="title">{udfLabel}</div>
                        </div>
                    );
                }

                headerComponents.push(
                    <div className="score-cell col-xs-3" key={2}>
                        <div
                            className="title">{S.getLocaleText("gradebookView.totalScoreinPercentageLabel").format(this.props.gradebook.getTotalWeightage())}</div>
                    </div>
                );
                headerComponents.push(
                    <div className="score-cell col-xs-1" key={3}>
                        <div className="title">{S.getLocaleText("gradebookView.gradeLabel")}</div>
                    </div>
                );


                this.props.gradebook.gradebookComponents.forEach(function (componentItem, i) {
                    if (componentItem.isSubComponent()) {
                        return;
                    }
                    var gradedCount = this.getNumberOfGradedRecords(componentItem);

                    var componentMaxPoint = 0, subComponentCount = 0;
                    if (componentItem.isCustomComponent() || componentItem.isCustomComponentWithSubComponents()) {
                        if (componentItem.isCustomComponent()) {
                            var subComponent = this.props.gradebook.getSubComponent(componentItem.componentId, selectedBatchId);
                            if (subComponent) {
                                componentMaxPoint = subComponent.maxPoints;
                            }
                        } else {
                            var subComponentCollection = this.props.gradebook.getSubComponentsForType4(componentItem.componentId, selectedBatchId);
                            subComponentCollection.forEach(function (subComponentItem) {
                                componentMaxPoint += subComponentItem.maxPoints;
                                subComponentCount++;
                            }, this);
                        }

                    } else {
                        componentMaxPoint = componentItem.maxPoints;
                    }
                    /*if (gradedCount > 0) {*/
                    headerComponents.push(
                        <div className="score-cell col-xs-3" key={i + 5}>
                            <div className="title">{componentItem.name}</div>
                            <div
                                className="sub-title">{S.getLocaleText("gradebookView.weightagePercentageLabel").format(componentItem.weightage)}</div>
                        </div>
                    );
                    // }
                }, this);

                studentScoreCollection = this.state.studentScoreData.map(function (studentItem, i) {
                    var totalScore = 0, totalWeightedScore = 0, totalMaxPoints = 0, individualScore = [],
                        totalRawScore = 0, consumedWeightage = 0;
                    this.props.gradebook.gradebookComponents.forEach(function (componentItem, j) {

                        //var gradedCount = this.getNumberOfGradedRecords(componentItem);

                        var studentScore = studentItem.studentScores.find(function (studentScoreItem) {
                            return studentScoreItem.componentId === componentItem.componentId;
                        });

                        if (componentItem.isSubComponent()) {
                            // do nothing
                            return;
                        }
                        //

                        if (componentItem.isCustomComponent() || componentItem.isCustomComponentWithSubComponents()) {
                            var customComponentScore = 0, componentScoreWeightedPercent = 0, scoreValue = 0,
                                noOfSubcomponents = 0, customComponentMaxPoints = 0, attempted = false;
                            // custom component will always have subComponents, so get all subComponents and get accumulative score
                            var subComponentCollection = this.props.gradebook.getAllSubcomponents(componentItem.componentId);
                            subComponentCollection.forEach(function (subComponentItem) {
                                /* if (this.getNumberOfGradedRecords(subComponentItem) === 0) { // No students graded for this component
                                     return;
                                 }*/
                                var studentScoreForSubcomponent = studentItem.studentScores.find(function (studentScoreItem) {
                                    return (studentScoreItem.componentId === subComponentItem.componentId && studentScoreItem.batchId === studentItem.batchId);
                                });
                                if (studentScoreForSubcomponent && typeof studentScoreForSubcomponent.score !== "string") {
                                    attempted = studentScoreForSubcomponent.score !== "" && studentScoreForSubcomponent.score !== null;
                                    if (attempted) {
                                        scoreValue += studentScoreForSubcomponent.score;
                                        totalRawScore += studentScoreForSubcomponent.score;
                                        customComponentMaxPoints += subComponentItem.maxPoints;
                                    }
                                    customComponentScore += this.computePercentage(studentScoreForSubcomponent.score, subComponentItem.maxPoints);

                                    componentScoreWeightedPercent += this.computeWeightedPercentage(studentScoreForSubcomponent.score, subComponentItem.maxPoints, componentItem.weightage);
                                    noOfSubcomponents++;
                                }
                            }, this);
                            if (noOfSubcomponents === 0) {
                                customComponentScore = 0;
                            } else {
                                // Taking average
                                componentScoreWeightedPercent = componentScoreWeightedPercent / noOfSubcomponents;
                                customComponentScore = customComponentScore / noOfSubcomponents;
                                scoreValue = scoreValue / noOfSubcomponents;
                            }

                            /*if (gradedCount > 0) {*/
                            individualScore.push(
                                <div className="score-cell col-xs-2  student-score-cell"
                                     key={"{0}-{1}".format(studentItem.studentId, componentItem.componentId)}
                                     onClick={function () {
                                         me.onComponentClick(studentItem, componentItem.componentId)
                                     }}>
                                    <div
                                        className={"score-with-color {0}".format(this.getColorByScore(customComponentScore))}>
                                        {(attempted) ? (customComponentScore * componentItem.weightage / 100).toFixed(2) : "-"}
                                    </div>
                                    <SkilltronUI.view.gradebook.ComponentScoreDrilldown
                                        gradebook={this.props.gradebook}
                                        ctrCls="position-relative gr-full-width"
                                        scoreData={studentItem}
                                        onCancel={Utils.emptyFn}
                                        selectedComponentId={componentItem.componentId}
                                        isToolTipView={true}
                                        gradeConfiguration={this.state.gradeSettings}
                                    />
                                </div>
                            );
                            //}


                            if (attempted) {
                                totalScore += customComponentScore;
                                totalMaxPoints += customComponentMaxPoints;
                                consumedWeightage += componentItem.weightage;
                                totalWeightedScore += (customComponentScore * componentItem.weightage / 100);
                            }
                        } else {
                            var isGraded = (studentScore && studentScore.score !== "" && studentScore.score !== null);
                            totalRawScore += isGraded ? studentScore.score : 0;
                            var homeActivityScore = isGraded ? this.computePercentage(studentScore.score, componentItem.maxPoints) : 0;

                            if (isGraded) {
                                totalScore += homeActivityScore;
                                totalMaxPoints += componentItem.maxPoints;
                                consumedWeightage += componentItem.weightage;
                                totalWeightedScore += (homeActivityScore * componentItem.weightage / 100);
                            }
                            /*if (gradedCount > 0) {*/
                            individualScore.push(
                                <div className="score-cell col-xs-2  student-score-cell"
                                     key={"{0}-{1}".format(studentItem.studentId, componentItem.componentId)}
                                     onClick={function () {
                                         me.onComponentClick(studentItem, componentItem.componentId)
                                     }}>
                                    <div
                                        className={"score-with-color {0}".format(this.getColorByScore(homeActivityScore))}>
                                        {(studentScore && studentScore.score !== "" && studentScore.score !== null) ? (homeActivityScore * componentItem.weightage / 100).toFixed(2) : "-"}
                                    </div>
                                    <SkilltronUI.view.gradebook.ComponentScoreDrilldown
                                        gradebook={this.props.gradebook}
                                        ctrCls="position-relative gr-full-width"
                                        scoreData={studentItem}
                                        onCancel={Utils.emptyFn}
                                        selectedComponentId={componentItem.componentId}
                                        isToolTipView={true}
                                        gradeConfiguration={this.state.gradeSettings}
                                    />
                                </div>
                            );
                        }
                        //}
                        /*if (gradedCount > 0) {*/
                        individualScore.push(
                            <div className="score-cell col-xs-1" key={"{0}-{1}".format(i, j)}>
                                <div className="score-add-container">+</div>
                            </div>
                        );
                        //}
                    }, this);
                    var batchColumn = "";
                    if (isAllBatchSelected) {
                        batchColumn = (
                            <div className="score-cell col-xs-3">
                                {studentItem.batchName}
                            </div>
                        );
                    }
                    var me = this;
                    totalWeightedScore = totalWeightedScore > 0 ? ((parseFloat(totalWeightedScore) / consumedWeightage) * 100).toFixed(1) : 0;
                    //var totalWeightage = this.getTotalWeightageForStudent(studentItem);
                    //var totalScorePercentage = (totalWeightage > 0) ? (totalScore / this.getTotalWeightageForStudent(studentItem)) * 100 : 0;
                    return (
                        <div className="score-row" key={studentItem.getStudentId()}>
                            <div className="score-cell col-xs-4">
                                {studentItem.getStudentName()}
                            </div>
                            {this.getUdfForStudent(studentItem.studentId)}
                            {batchColumn}
                            <div className="score-cell col-xs-3">
                                <SkilltronUI.util.ProgressDisplayElement
                                    textValue={totalWeightedScore + "%"}
                                    value={totalWeightedScore}
                                    progressElementType="Line"
                                    ctrCls="score-percent"
                                    setCompletionAccents={true}
                                    identifier={"{0}".format(studentItem.studentId)}
                                />
                            </div>
                            <div className="score-cell col-xs-1">
                                {this.getGradeValue(totalWeightedScore)}
                            </div>
                            {individualScore}
                        </div>
                    );
                }, this);

                if (!Heuristix.support.isTablet() && this.state.studentScoreData.length > 0) {
                    exportToExcelButton = (
                        <div className="button-ctr">
                            <AppButton buttonIconCls="icon-download"
                                       buttonCls="hidden-xs"
                                       buttonLabel={this.state.isDownloading ? "common.exporting" : "common.exportToExcel"}
                                       disabled={this.state.isDownloading}
                                       clickHandler={this.exportToExcel}/>
                        </div>
                    );
                }

                break;
            case 3:
                return this.displayGradeGraph();
                break;
            default:

        }
        var studentScoreTable = "";
        if (this.state.studentScoreData.length > 0 && this.state.appliedBatches.length > 0 && this.state.selectedComponentId) {
            studentScoreTable = (
                <div className="score-table-container" key={this.state.appliedBatches.length}>
                    <ul className="score-table">
                        <div className="score-header-row">
                            <div className="score-cell col-xs-4">
                                <div className="title">{S.getLocaleText("gradebookView.studentNameLabel")}</div>
                            </div>
                            {headerComponents}
                        </div>
                        {studentScoreCollection}
                    </ul>
                </div>
            );
        }

        var cls = (this.props.viewState === 2) ? "view-gradebook" : "";
        return (
            <div className={"search-widget fill-score-view {0}".format(cls)} key={this.props.viewState}>
                <div className="step-content-view data-input-form">
                    {componentDropdown}
                    <div className="input-item side-by-side">
                        <div className="col-xs-4 input-label-item">{batchSelectionLabel}</div>
                        {this.renderBatchDropdown()}
                    </div>
                    {maxPointForCustomComponentComponent}
                    {studentScoreTable}
                </div>
                {this.displayStudentDrilldown()}
                {saveScoreButton}
                {exportToExcelButton}
            </div>
        );
    },

    getTotalWeightageForStudent: function (studentItem) {
        var gradedComponents = [], totalWeightage = 0;
        studentItem.studentScores.forEach(function (studentScoreItem) {
            if (studentScoreItem.score !== null && studentScoreItem.score !== "") {
                var exists = gradedComponents.find(function (component) {
                    return (component.componentId === studentScoreItem.componentId || (studentScoreItem.parentComponentId !== 0 && component.parentComponentId === studentScoreItem.parentComponentId));
                });
                if (!exists) {
                    gradedComponents.push(studentScoreItem);
                }
            }
        }, this);
        gradedComponents.forEach(function (score) {
            totalWeightage += score.weightage;
        });
        return totalWeightage;
    },


    getTotalWeightage: function () {
        var totalWeightage = 0;
        this.props.gradebook.gradebookComponents.forEach(function (componentItem) {
            var gradedStudents = this.getNumberOfGradedRecords(componentItem);
            /*if (componentItem.isCustomComponent() || componentItem.isCustomComponentWithSubComponents()) {
                var subComponentCollection = this.props.gradebook.getAllSubcomponents(componentItem.componentId);
                subComponentCollection.forEach(function (subComponentItem) {
                    gradedStudents += this.getNumberOfGradedRecords(subComponentItem);
                }, this);
            }*/
            if (gradedStudents > 0) {
                if (!componentItem.isSubComponent()) {
                    totalWeightage += componentItem.weightage;
                }
            }
        }, this);
        return totalWeightage;
    },

    getNumberOfGradedRecords: function (componentItem) {
        var gradedRecords = [], subComponentCollection = [];
        if (componentItem) {
            if ((componentItem.isCustomComponent() || componentItem.isCustomComponentWithSubComponents())) {
                // custom component will always have subComponents, so get all subComponents and get accumulative score
                subComponentCollection = this.props.gradebook.getAllSubcomponents(componentItem.componentId);
            }
            this.state.studentScoreData.forEach(function (studentData) {
                studentData.studentScores.forEach(function (scoreRecord) {
                    if (scoreRecord.componentId === componentItem.componentId && (scoreRecord.score)) {
                        gradedRecords.push(studentData);
                    }
                });
            });
            if (subComponentCollection.length > 0) {
                subComponentCollection.forEach(function (subComponentItem) {
                    this.state.studentScoreData.forEach(function (studentData) {
                        studentData.studentScores.forEach(function (scoreRecord) {
                            if (scoreRecord.componentId === subComponentItem.componentId && (scoreRecord.score)) {
                                gradedRecords.push(studentData);
                            }
                        });
                    });
                }, this);
            }
        }
        return gradedRecords.length;
    },

    displayStudentDrilldown: function () {
        var toRender = "";
        if (this.state.toDisplayStudentDrilldown) {
            toRender = (
                <SkilltronUI.util.LocalizedOverlay ctrCls="student-score-drilldown">
                    <SkilltronUI.view.gradebook.ComponentScoreDrilldown
                        gradebook={this.props.gradebook}
                        ctrCls="position-relative gr-full-width"
                        scoreData={this.state.selectedStudent}
                        onCancel={this.removeComponentDrilldown}
                        selectedComponentId={this.state.toDisplayScoreComponentId}
                        gradeConfiguration={this.state.gradeSettings}
                    />
                </SkilltronUI.util.LocalizedOverlay>
            )
        }
        return toRender;
    },

    getColorByScore: function (value) {
        var colorAccent = "";
        if (value >= 0 && value <= 30) {
            colorAccent = "themeNeutral3";
        } else if (value > 30 && value <= 70) {
            colorAccent = "themeNeutral2";
        } else {
            colorAccent = "themeNeutral4";
        }
        return colorAccent;
    },

    onComponentClick: function (studentItem, toDisplayComponentId) {
        this.setState({
            toDisplayStudentDrilldown: true,
            selectedStudent: studentItem,
            toDisplayScoreComponentId: toDisplayComponentId
        });
    },

    removeComponentDrilldown: function () {
        this.setState({toDisplayStudentDrilldown: false, selectedStudent: null, toDisplayScoreComponentId: 0});
    },

    onEditSubcomponent: function (e, subComponentData) {
        this.setState({
            displayAddNewSubComponentScreen: true,
            selectedComponentId: subComponentData.componentId,
            editSubcomponentOperation: true
        });
    },

    shouldDisplayUDFColumn: function () {
        return (this.state.toDisplayFieldId !== 0);
    },

    getUdfForStudent: function (userId) {
        if (this.shouldDisplayUDFColumn()) {
            var currentUser = this.state.udfFields.find(function (userItem) {
                return userItem.userId;
            });
            if (currentUser) {
                var fieldItem = currentUser.userDefinedFields.find(function (fieldItem) {
                    return (fieldItem.fieldId === this.state.toDisplayFieldId);
                }, this);
                return (
                    <div className="score-cell col-xs-4" key={userId}>
                        {fieldItem.fieldValue}
                    </div>
                );
            }
        }
        return "";
    },

    computeWeightedPercentage: function (score, maxPoints, weightage) {
        return maxPoints !== 0 ? ((score / maxPoints) * weightage) : 0;
    },

    computePercentage: function (score, maxPoints) {
        return maxPoints !== 0 ? ((score / maxPoints) * 100) : 0;
    },

    getStudentComponentScoresForGradebook: function (callback) {
        var me = this;
        var gradebookData = {
            batches: this.state.appliedBatches, // [2842, 5301, 5306]
            gradebookId: this.props.gradebook.gradebookId,
            courseId: this.props.gradebook.courseId
        };
        var maskText = "";
        if (this.props.viewState === 2) {
            var batchLabel = (gradebookData.batches.length > 1) ? S.getLocaleText("gradebookView.allBatchesLabel") : gradebookData.batches[0].batchName;
            maskText = S.getLocaleText("gradebookView.computingGradesMsg").format(batchLabel);
        } else {
            var batchName = this.state.appliedBatches[0].batchName;
            maskText = S.getLocaleText("gradebookView.retrievingScoresMsg").format(batchName);
        }
        Skilltron.app.AppHelper.showLoadingMask({
            text: maskText
        });


        var getScoreDetails = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/getStudentScoreForGradebook"),
            parameterString: JSON.stringify(gradebookData),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var studentScoreData = JSON.parse(data);
                var studentRow = studentScoreData.map(function (studentGradeRow) {
                    return new Skilltron.model.StudentGradebookRecord(studentGradeRow);
                });
                studentRow.sort(function (first, second) {
                    var nameFirst = first.name.toLowerCase();
                    var nameSecond = second.name.toLowerCase();
                    if (nameFirst < nameSecond) {
                        return -1;
                    }
                    if (nameFirst > nameSecond) {
                        return 1;
                    }
                    return 0;
                });
                me.setState({studentScoreData: studentRow}, function () {
                    if (me.props.isPublishMode) {
                        me.publishCertificate();
                    } else {
                        if (me.shouldDisplayUDFColumn()) {
                            var studentIds = studentRow.map(function (item) {
                                return item.studentId;
                            });
                            var getUDFOpertion = new Heuristix.AjaxCaller({
                                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/getUDFOfUsers"),
                                parameterString: JSON.stringify(studentIds),
                                callback: function (data) {
                                    Skilltron.app.AppHelper.hideLoadingMask();
                                    me.setState({
                                        udfFields: JSON.parse(data)
                                    }, function () {
                                        if (callback) {
                                            callback();
                                        }
                                    });
                                }
                            });
                            getUDFOpertion.submitRequest();
                        } else {
                            if (callback) {
                                callback();
                            }
                        }
                    }
                });
            }
        });
        getScoreDetails.submitRequest();
    },

    publishCertificate: function () {
        var me = this;
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("gradebookView.publishingCertificatesMsg").format(this.props.gradebook.name)
        });
        var certificatePublishObject = {
            gradeBookId: this.props.gradebook.gradebookId,
            studentGradeList: this.getStudentsGrades()
        };
        var gradebookItem = this.props.gradebook;
        var publishCertificateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/publishCertificateForGradebook"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: JSON.stringify(certificatePublishObject),
            callback: function (responseText) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.props.onPublish(gradebookItem.gradebookId);
            }
        });
        publishCertificateOperation.submitRequest();
    },

    displayComponentDefinitionView: function () {

        var selectedBatchId = this.state.appliedBatches[0].batchId, me = this;

        var selectedComponent = this.props.gradebook.gradebookComponents.find(function (componentItem, i) {
            return (componentItem.componentId === this.state.selectedComponentId);
        }, this);

        var newlyToBeAddedSubcomponent = selectedComponent;

        if (!this.state.editSubcomponentOperation) {
            newlyToBeAddedSubcomponent = new Skilltron.model.GradebookComponent({
                gradeBookId: this.props.gradebook.gradebookId,
                weightage: selectedComponent.weightage,
                parentComponentId: selectedComponent.componentId,
                maxPoint: selectedComponent.maxPoints,
                batchId: selectedBatchId
            });
        }

        return (
            <SkilltronUI.view.gradebook.GradebookComponentDefinition
                gradebook={this.props.gradebook}
                selectedGradebookComponent={newlyToBeAddedSubcomponent}
                selectedBatchIds={[selectedBatchId]}
                onCancel={function () {
                    if (me.state.editSubcomponentOperation) {
                        me.setState({selectedComponentId: newlyToBeAddedSubcomponent.parentComponentId}, me.removeSubComponentScreen)
                    } else {
                        me.removeSubComponentScreen();
                    }
                }}
                onComponentChange={function (toUpdate) {
                }}
                onSave={function () {
                    if (me.state.editSubcomponentOperation) {
                        me.setState({selectedComponentId: newlyToBeAddedSubcomponent.parentComponentId}, me.removeSubComponentScreen)
                    } else {
                        me.props.gradebook.addNewComponent(newlyToBeAddedSubcomponent);
                        var scoreObject = {
                            scoreMetaData: "",
                            activityMetaData: "",
                            score: null
                        }
                        Utils.extend(scoreObject, newlyToBeAddedSubcomponent);
                        // if custom component added else ajax call to get score
                        // add scores object in state variables
                        if (newlyToBeAddedSubcomponent.isCustomComponent()) {
                            me.state.studentScoreData.forEach(function (studentRow) {
                                studentRow.addScoreForNewlyAddedComponents(scoreObject)
                            });
                            me.removeSubComponentScreen();
                        } else {
                            me.getStudentComponentScoresForGradebook(me.removeSubComponentScreen);
                        }
                    }
                }}
                isSubComponent={true}
            />
        );
    },

    displayGradeGraph: function () {
        var scoreByBatch = this.state.studentScoreData.groupBy(function (studentItem) {
            return studentItem.batchId;
        });
        var scoreCollection = [];
        scoreByBatch.forEach(function (batchScore) {
            //calculate max and min scores
            var batchData = {
                batchName: batchScore.values[0].batchName,
                scores: []
            };
            batchScore.values.forEach(function (studentItem) {
                var totalScore = 0;
                this.props.gradebook.gradebookComponents.forEach(function (componentItem, i) {
                    if (!this.state.allComponentSelected && this.state.selectedComponentId !== componentItem.componentId) {
                        return;
                    }
                    var componentScore = 0;
                    var studentScore = studentItem.studentScores.find(function (studentScoreItem) {
                        return studentScoreItem.componentId === componentItem.componentId;
                    });

                    if (componentItem.isSubComponent()) {
                        // do nothing
                        return;
                    }
                    var componentScoreWeightedPercent = 0;
                    if (componentItem.isCustomComponent() || componentItem.isCustomComponentWithSubComponents()) {
                        var customComponentScore = 0, noOfSubcomponents = 0;
                        // custom component will always have subComponents, so get all subComponents and get accumulative score
                        var subComponentCollection = this.props.gradebook.getAllSubcomponents(componentItem.componentId);
                        subComponentCollection.forEach(function (subComponentItem) {
                            var studentScoreForSubcomponent = studentItem.studentScores.find(function (studentScoreItem) {
                                return (studentScoreItem.componentId === subComponentItem.componentId && studentScoreItem.batchId === studentItem.batchId);
                            });
                            if (studentScoreForSubcomponent && typeof studentScoreForSubcomponent.score !== "string") {
                                customComponentScore += this.computePercentage(studentScoreForSubcomponent.score, subComponentItem.maxPoints);
                                componentScoreWeightedPercent += this.computeWeightedPercentage(studentScoreForSubcomponent.score, subComponentItem.maxPoints, componentItem.weightage);
                                noOfSubcomponents++;
                            }
                        }, this);
                        if (noOfSubcomponents === 0) {
                            componentScore = 0;
                        } else {
                            componentScoreWeightedPercent = componentScoreWeightedPercent / noOfSubcomponents;
                            componentScore = customComponentScore / noOfSubcomponents;
                        }
                    } else {
                        if (studentScore && typeof studentScore.score !== "string") { // studentScore record can be null
                            componentScoreWeightedPercent = this.computeWeightedPercentage(studentScore.score, componentItem.maxPoints, componentItem.weightage);
                            componentScore = this.computePercentage(studentScore.score, componentItem.maxPoints);
                        }
                    }
                    totalScore += (componentScoreWeightedPercent);
                }, this);

                batchData.scores.push(totalScore);

            }, this);
            scoreCollection.push(batchData);

        }, this);
        if (this.state.studentScoreData.length > 0) {
            return (
                <div className="search-widget data-input-form">
                    <div className="col-md-offset-3 col-md-6">
                        <div className="input-item side-by-side">
                            <div className="publish-title">
                                <div className="title">{S.getLocaleText("gradebookView.averageForLabel")}</div>
                                {this.renderComponentDropdown()}
                                <div className="title">{S.getLocaleText("gradebookView.perClassLabel")}</div>
                            </div>
                        </div>
                    </div>
                    <SkilltronUI.view.gradebook.GradebookPublishView
                        gradebook={this.props.gradebook}
                        key={new Date().valueOf()}
                        studentScoreCollection={scoreCollection}/>
                </div>
            );
        } else {
            return (
                <SkilltronUI.util.EmptyDataView
                    ctrCls="empty-gradebook-components"
                    displayMsg={S.getLocaleText("common.loading")}
                    iconCls="icon-manage-activities"
                    displayAddBtn={false}
                />
            );
        }
    },


    triggerBatchesManipulationOption: function (selectedBatch) {

        if (this.props.viewState === 1) {
            var parentComponent = this.props.gradebook.gradebookComponents.find(function (componentItem) {
                return (componentItem.componentId === this.state.selectedComponentId);
            }, this);
            if (parentComponent.isCustomComponent()) {
                var subComponent = this.props.gradebook.getSubComponent(parentComponent.componentId, selectedBatch.value);
                if (!subComponent) {
                    this.addNewSubcomponent(parentComponent, selectedBatch.value);
                }
            }
        }

        var appliedBatches = [];
        if (selectedBatch.value === 0) {
            appliedBatches = this.props.gradebook.applicableBatches;
        } else {
            appliedBatches = [].concat({
                batchId: selectedBatch.value,
                batchName: selectedBatch.displayValue
            });
        }

        this.setState({appliedBatches: appliedBatches}, this.getStudentComponentScoresForGradebook);
    },

    renderBatchDropdown: function () {
        var optionsItems = [];
        // if(this.props.viewState === 2){
        //     optionsItems.push({
        //         displayValue:"All Batches",
        //         value: 0
        //     });
        // }

        this.props.gradebook.applicableBatches.map(function (batchItem) {
            optionsItems.push(
                {
                    displayValue: batchItem.batchName,
                    value: batchItem.batchId
                });
        });

        var selectedComponentIndex = optionsItems.findIndex(function (componentItem) {
            return (componentItem.value === this.state.appliedBatches[0].batchId);
        }, this);

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <div className="item-text text-uppercase">{dropdownItem.displayValue}</div>
                </div>);
        };


        return (
            <SkilltronUI.util.Dropdown
                placeholder={S.getLocaleText("gradebookView.selectClassLabel")}
                ctrCls="col-xs-8"
                key={new Date().valueOf()}
                valueRenderFunction={optionRenderer}
                onSelect={this.triggerBatchesManipulationOption}
                items={optionsItems}
                defaultItemIndex={selectedComponentIndex}
            />
        );
    },

    renderComponentDropdown: function () {
        var optionsItems = [];
        if (this.props.viewState === 3) {
            optionsItems.push({
                displayValue: S.getLocaleText("gradebookView.totalScoreLabel"),
                value: 0
            });
        }
        this.props.gradebook.gradebookComponents.forEach(function (componentItem) {
            if (componentItem.isSubComponent()) {
                return;
            }
            optionsItems.push({
                displayValue: componentItem.name,
                value: componentItem.componentId
            });
        });
        var selectedComponentIndex = optionsItems.findIndex(function (componentItem) {
            return (componentItem.value === this.state.selectedComponentId);
        }, this);
        if (this.state.allComponentSelected) {
            selectedComponentIndex = 0;
        }


        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <div className="item-text text-uppercase">{dropdownItem.displayValue}</div>
                </div>);
        };

        return (
            <SkilltronUI.util.Dropdown
                placeholder={S.getLocaleText("gradebookView.selectComponentLabel")}
                ctrCls="col-xs-8"
                key={new Date().valueOf()}
                valueRenderFunction={optionRenderer}
                defaultItemIndex={selectedComponentIndex}
                onSelect={this.triggerComponentManipulationOption}
                items={optionsItems}/>
        );
    },
    triggerComponentManipulationOption: function (selectedOption) {
        if (this.props.viewState === 1) {
            var parentComponent = this.props.gradebook.gradebookComponents.find(function (componentItem) {
                return (componentItem.componentId === selectedOption.value);
            });
            if (parentComponent.isCustomComponent()) {
                var subComponent = this.props.gradebook.getSubComponent(selectedOption.value, this.state.appliedBatches[0].batchId);
                if (!subComponent) {
                    this.addNewSubcomponent(parentComponent, this.state.appliedBatches[0].batchId);
                }
            }
        }
        if (selectedOption.value === 0) {
            this.setState({allComponentSelected: true});
        } else {
            this.setState({selectedComponentId: selectedOption.value, allComponentSelected: false});
        }
    },

    addNewSubcomponent: function (fromComponent, selectedBatchId) {
        // insert new component with batchId and parentComponentId
        var toAddSubComponent = new Skilltron.model.GradebookComponent({
            parentComponentId: fromComponent.componentId,
            batchId: selectedBatchId,
            weightage: fromComponent.weightage,
            name: fromComponent.name,
            componentType: fromComponent.componentType
        });
        this.props.gradebook.addNewComponent(toAddSubComponent);
    },

    saveCustomComponentScore: function () {
        var me = this;
        var selectedBatchId = this.state.appliedBatches[0].batchId;
        var parentComponent = this.props.gradebook.gradebookComponents.find(function (componentItem) {
            return (componentItem.componentId === this.state.selectedComponentId);
        }, this);
        var studentRowCollection = this.state.studentScoreData.map(function (studentRecord) {
            var studentScores = [];
            var subComponentCollection = [];
            if (parentComponent.isCustomComponent()) {
                subComponentCollection.push(me.props.gradebook.getSubComponent(this.state.selectedComponentId, selectedBatchId))
            } else {
                subComponentCollection = me.props.gradebook.getSubComponentsForType4(this.state.selectedComponentId, selectedBatchId);
            }
            var toSaveComponentId = 0;
            subComponentCollection.forEach(function (subComponent) {
                //to-do correct this
                var selectedComponentBatchScore = studentRecord.studentScores.find(function (scoreItem) {
                    return (scoreItem.componentId === subComponent.componentId);
                });


                if (!selectedComponentBatchScore) {
                    toSaveComponentId = subComponent.componentId;
                    selectedComponentBatchScore = studentRecord.studentScores.find(function (scoreItem) {
                        return (scoreItem.componentId === this.state.selectedComponentId);
                    }, this);
                } else {
                    toSaveComponentId = selectedComponentBatchScore.componentId;
                }
                var scoreValue = selectedComponentBatchScore.getScore();
                if (scoreValue !== "") {
                    studentScores.push({
                        componentId: toSaveComponentId,
                        scoreMetaData: "",
                        score: scoreValue
                    });
                }

            }, this);

            return {
                componentId: toSaveComponentId,
                studentId: studentRecord.studentId,
                studentScores: studentScores
            };
        }, this);

        var saveScoreOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/saveCustomComponentScoreForGradebook/{0}".format(this.props.gradebook.gradebookId)),
            parameterString: JSON.stringify(studentRowCollection),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                // me.saveSubComponent();
            }
        });
        saveScoreOperation.submitRequest();
    },

    saveSubComponent: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("gradebookView.savingScoresMsg")
        });
        var parentComponent = this.props.gradebook.gradebookComponents.find(function (componentItem) {
            return (componentItem.componentId === this.state.selectedComponentId);
        }, this);

        if (parentComponent.isCustomComponent()) {
            var subComponent = this.props.gradebook.getSubComponent(parentComponent.componentId, this.state.appliedBatches[0].batchId);
            var me = this;
            var componentDetails = {
                gradeBookId: this.props.gradebook.gradebookId,
                name: subComponent.name,
                componentId: subComponent.componentId,
                componentKey: subComponent.componentKey,
                componentType: subComponent.componentType,
                maxPoint: subComponent.maxPoints,
                weightage: subComponent.weightage,
                parentComponentId: subComponent.parentComponentId,
                batchId: subComponent.batchId,
                metaData: ""
            }
            var saveGradebookComponentOpertion = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/addGradebookComponent"),
                parameterString: JSON.stringify(componentDetails),
                callback: function (data) {
                    // Skilltron.app.AppHelper.hideLoadingMask();
                    var componentData = JSON.parse(data)
                    subComponent.setComponentId(componentData.componentId);
                    subComponent.setComponentKey(componentData.componentKey);
                    me.saveCustomComponentScore();
                }
            });
            saveGradebookComponentOpertion.submitRequest();
        } else {
            this.saveCustomComponentScore();
        }
    },

    displaySubComponentScreen: function () {
        this.setState({
            displayAddNewSubComponentScreen: true
        });
    },

    removeSubComponentScreen: function () {
        this.setState({
            displayAddNewSubComponentScreen: false,
            subComponentTitle: "",
            editSubcomponentOperation: false
        });
    },

    getGradeValue: function (totalScore) {
        totalScore = (totalScore);
        var toSelectGrade = this.state.gradeSettings.find(function (gradeConfig) {
            return (totalScore >= gradeConfig.min && totalScore <= gradeConfig.max);
        });
        if (toSelectGrade) {
            return toSelectGrade.grade;
        }
        return ("-");
    },

    exportToExcel: function () {
        this.setState({isDownloading: true});
        var studentNameColumn = S.getLocaleText("videoActivityView.learnerAnalytics.byStudentTab.columns.studentName");
        var me = this;
        var excelColumns = [
            {
                fieldName: 'firstName',
                fieldDisplayName: S.getLocaleText("gradebookView.firstNameColumnHead")
            }, {
                fieldName: 'lastName',
                fieldDisplayName: S.getLocaleText("gradebookView.lastNameColumnHead")
            }, {
                fieldName: 'batchName',
                fieldDisplayName: S.getLocaleText("gradebookView.batchName")
            }, {
                fieldName: 'totalScore',
                fieldDisplayName: S.getLocaleText("gradebookView.totalScoreColumnHead")
            }, {
                fieldName: 'grade',
                fieldDisplayName: S.getLocaleText("gradebookView.gradeLabel")
            }];

        this.props.gradebook.gradebookComponents.forEach(function (componentItem) {
            var isAlreadyPresent = false;

            if (this.getNumberOfGradedRecords(componentItem) === 0) {
                return;
            }

            var isSubComponent = (componentItem.isSubComponent());
            if (componentItem.isCustomComponent() || componentItem.isCustomComponentWithSubComponents()) {
                var subComponentCollection = this.props.gradebook.getAllSubcomponents(componentItem.componentId);
                isAlreadyPresent = excelColumns.findIndex(function (item) {
                    return (item.fieldName === componentItem.componentId);
                });
                var fieldName = '{0} ({1})'.format(componentItem.name, S.getLocaleText("gradebookView.weightageWithPercentageText").format(componentItem.weightage));
                if (this.props.user.dbPointer.toLowerCase() === "bfits") {
                    fieldName = '{0} ({1} {2} {3})'.format(componentItem.name, (isSubComponent) ? componentItem.maxPoints : 100, (isSubComponent) ? "" : "%");
                }
                if (isAlreadyPresent === -1 && componentItem.batchId === 0) {
                    excelColumns.push({
                        fieldName: componentItem.componentId,
                        fieldDisplayName: fieldName
                    });
                }
                if (subComponentCollection.length > 0) {
                    subComponentCollection.forEach(function (subComponent) {
                        isSubComponent = (subComponent.isSubComponent());

                        if (isSubComponent && subComponent.isCustomComponent()) {
                            var isAlreadyExist = excelColumns.find(function (item) {
                                return (item.fieldDisplayName === '{0} ({1})'.format(subComponent.name, subComponent.maxPoints));
                            });
                            if (isAlreadyExist) {
                                return;
                            } else if (subComponent.batchId !== me.state.appliedBatches[0].batchId) {
                                return;
                            }
                        }

                        var isAlreadyPresent = excelColumns.findIndex(function (item) {
                            return (item.fieldName === subComponent.componentId);
                        });
                        if (isAlreadyPresent === -1) {
                            fieldName = '{0} {1} - ({2})'.format(subComponent.name, subComponent.maxPoints, S.getLocaleText("gradebookView.weightageWithPercentageText").format(subComponent.weightage));
                            if (this.props.user.dbPointer.toLowerCase() === "bfits") {
                                fieldName = '{0} ({1} {2})'.format(subComponent.name, (isSubComponent) ? subComponent.maxPoints : 100, (isSubComponent) ? "" : "%");
                            }
                            excelColumns.push({
                                fieldName: subComponent.componentId,
                                fieldDisplayName: fieldName
                            });
                        }

                        /*// For raw score
                        if (subComponent.maxPoints > 0) {
                            var isAlreadyExist = excelColumns.find(function (item) {
                                return (item.fieldDisplayName === '{0} ({1})'.format(subComponent.name, subComponent.maxPoints));
                            });
                            if (isAlreadyExist) {
                                return;
                            }
                            isAlreadyPresent = excelColumns.findIndex(function (item) {
                                return (item.fieldName === "rs-" + subComponent.componentId);
                            });
                            if (isAlreadyPresent === -1) {
                                excelColumns.push({
                                    fieldName: "rs-" + subComponent.componentId,
                                    fieldDisplayName: '{0} ({1})'.format(subComponent.name, subComponent.maxPoints)
                                });
                            }
                        }*/
                    }, this);
                }
            } else if (componentItem.parentComponentId === 0) {
                var fieldName = '{0} ({1})'.format(componentItem.name, S.getLocaleText("gradebookView.weightageWithPercentageText").format(componentItem.weightage));
                if (this.props.user.dbPointer.toLowerCase() === "bfits") {
                    fieldName = '{0} ({1} {2} {3})'.format(componentItem.name, (isSubComponent) ? componentItem.maxPoints : 100, (isSubComponent) ? "" : "%");
                }
                if (!isSubComponent) {
                    var isAlreadyExist = excelColumns.find(function (item) {
                        return (item.fieldDisplayName === fieldName);
                    });
                    if (isAlreadyExist) {
                        return;
                    }
                    isAlreadyPresent = excelColumns.findIndex(function (item) {
                        return (item.fieldName === componentItem.componentId);
                    });
                    if (isAlreadyPresent === -1) {
                        excelColumns.push({
                            fieldName: componentItem.componentId,
                            fieldDisplayName: fieldName
                        });
                    }


                    // For raw score
                    var isAlreadyExist = excelColumns.find(function (item) {
                        return (item.fieldDisplayName === '{0} ({1})'.format(componentItem.name, componentItem.maxPoints));
                    });
                    if (isAlreadyExist) {
                        return;
                    }
                    isAlreadyPresent = excelColumns.findIndex(function (item) {
                        return (item.fieldName === "rs-" + componentItem.componentId);
                    });
                    fieldName = S.getLocaleText("gradebookView.weightageWithPointsPercentageText").format(componentItem.name, componentItem.maxPoints, componentItem.weightage);
                    if (this.props.user.dbPointer.toLowerCase() === "bfits") {
                        fieldName = '{0} ({1})'.format(componentItem.name, componentItem.maxPoints)
                    }
                    if (isAlreadyPresent === -1) {
                        excelColumns.push({
                            fieldName: "rs-" + componentItem.componentId,
                            fieldDisplayName: fieldName
                        });
                    }
                }
            }
        }, this);


        var data = [];
        this.state.studentScoreData.map(function (studentScore, i) {
            var individualScore = [];
            var dataItem = {
                firstName: studentScore.firstName,
                lastName: studentScore.lastName,
                batchName: studentScore.batchName
            };

            this.props.gradebook.gradebookComponents.forEach(function (componentItem, i) {
                var studentData = studentScore.studentScores.find(function (studentScoreItem) {
                    return studentScoreItem.componentId === componentItem.componentId;
                });
                var componentScore = 0;

                if (componentItem.isSubComponent() && componentItem.isCustomComponent() && componentItem.batchId === 0) {
                    // do nothing
                    return;
                }
                if (componentItem.isCustomComponent() || componentItem.isCustomComponentWithSubComponents()) {
                    var customComponentScore = 0, componentScoreWeightedPercent = 0, noOfSubcomponents = 0,
                        totalMaxScore = 0, totalStudentScoreValue = 0, componentScoreWithBreakdown = "0";
                    // custom component will always have subComponents, so get all subComponents and get accumulative score
                    var subComponentCollection = this.props.gradebook.getAllSubcomponents(componentItem.componentId);
                    subComponentCollection.forEach(function (subComponentItem) {
                        if (subComponentItem.batchId === me.state.appliedBatches[0].batchId) {
                            var studentScoreForSubcomponent = studentScore.studentScores.find(function (studentScoreItem) {
                                return (studentScoreItem.componentId === subComponentItem.componentId && studentScoreItem.batchId === studentScore.batchId)
                            });

                            if (studentScoreForSubcomponent && typeof studentScoreForSubcomponent.score !== "string" && studentScoreForSubcomponent.scoreMetaData !== "[]" && studentScoreForSubcomponent.scoreMetaData !== "[\"\"]") {
                                customComponentScore += this.computePercentage(studentScoreForSubcomponent.score, subComponentItem.maxPoints);
                                componentScoreWeightedPercent += this.computeWeightedPercentage(studentScoreForSubcomponent.score, subComponentItem.maxPoints, componentItem.weightage);
                                totalStudentScoreValue += studentScoreForSubcomponent.score;
                            }
                            if (studentScoreForSubcomponent && studentScoreForSubcomponent.score !== "" && studentScoreForSubcomponent.score !== null && studentScoreForSubcomponent.scoreMetaData !== "[]" && studentScoreForSubcomponent.scoreMetaData !== "[\"\"]") {
                                totalMaxScore += subComponentItem.maxPoints;
                                noOfSubcomponents++;
                            }
                        }
                    }, this);

                    if (noOfSubcomponents === 0) {
                        //if (this.props.user.dbPointer.toLowerCase() === "bfits") {
                        componentScore = (studentData && !(isNaN(parseInt(studentData.score)))) ? studentData.score : "-";
                        componentScoreWithBreakdown = componentScore;
                        /*} else {
                            if (studentData) {
                                componentScoreWithBreakdown = this.computeWeightedPercentage(studentData.score, componentItem.maxPoints, componentItem.weightage).toFixed(1);
                            }
                        }*/
                    } else {

                        //if (this.props.user.dbPointer.toLowerCase() === "bfits") {
                        componentScore = totalStudentScoreValue;
                        componentScore = (componentScore * 100).toFixed(1) / totalMaxScore;
                        componentScoreWithBreakdown = componentScore.toFixed(1);
                        /*} else {
                            componentScoreWeightedPercent = componentScoreWeightedPercent / noOfSubcomponents;
                            customComponentScore = customComponentScore / noOfSubcomponents;
                            componentScoreWithBreakdown = (componentScoreWeightedPercent).toFixed(1);
                        }*/
                    }
                } else {
                    /*if (this.props.user.dbPointer.toLowerCase() !== "bfits") {
                        if (studentData && typeof studentData.score !== "string") {
                            componentScoreWithBreakdown = (this.computeWeightedPercentage(studentData.score, componentItem.maxPoints, componentItem.weightage)).toFixed(1);
                        }
                        dataItem["rs-" + componentItem.componentId] = (studentData) ? (this.computeWeightedPercentage(studentData.score, componentItem.maxPoints, componentItem.weightage)).toFixed(1) : "-";
                    } else {*/
                    if (componentItem.isHomeOrInClassActivity() && componentItem.isSubComponent()) {
                        componentScoreWithBreakdown = (studentData && (studentData.scoreMetaData !== "[]" && studentData.scoreMetaData !== "[\"\"]") && !(isNaN(parseInt(studentData.score)))) ? studentData.score : "-";
                    } else {
                        componentScoreWithBreakdown = (studentData && !(isNaN(parseInt(studentData.score)))) ? ((studentData.score / componentItem.maxPoints) * 100).toFixed(1) : 0;
                    }
                    dataItem["rs-" + componentItem.componentId] = (studentData && !(isNaN(parseInt(studentData.score)))) ? studentData.score.toFixed(1) : "-";
                    //}

                }
                var score = "-";
                if (componentScoreWithBreakdown) {
                    score = (componentItem.parentComponentId === 0) ? parseFloat((componentScoreWithBreakdown * componentItem.weightage) / 100).toFixed(2) : parseFloat(componentScoreWithBreakdown).toFixed(2);
                }
                dataItem[componentItem.componentId] = score;
            }, this);


            var totalComponentScore = 0, totalComponentMaxScore = 0, totalRawScore = 0, totalConsumedWeightage = 0;
            this.props.gradebook.gradebookComponents.forEach(function (componentItem, j) {

                //var gradedCount = this.getNumberOfGradedRecords(componentItem);

                var studentScoreRecord = studentScore.studentScores.find(function (studentScoreItem) {
                    return studentScoreItem.componentId === componentItem.componentId;
                });

                if (componentItem.isSubComponent()) {
                    // do nothing
                    return;
                }
                //

                if (componentItem.isCustomComponent() || componentItem.isCustomComponentWithSubComponents()) {
                    var customComponentScore = 0, componentScoreWeightedPercent = 0, scoreValue = 0,
                        noOfSubcomponents = 0, isAttempted = false, customComponentMaxPoints = 0;
                    // custom component will always have subComponents, so get all subComponents and get accumulative score
                    var subComponentCollection = this.props.gradebook.getAllSubcomponents(componentItem.componentId);
                    subComponentCollection.forEach(function (subComponentItem) {
                        var studentScoreForSubcomponent = studentScore.studentScores.find(function (studentScoreItem) {
                            return (studentScoreItem.componentId === subComponentItem.componentId && studentScoreItem.batchId === studentScore.batchId);
                        });
                        if (studentScoreForSubcomponent && typeof studentScoreForSubcomponent.score !== "string") {
                            isAttempted = studentScoreForSubcomponent.score !== "" && studentScoreForSubcomponent.score !== null;
                            if (isAttempted) {
                                totalRawScore += studentScoreForSubcomponent.score;
                                customComponentMaxPoints += subComponentItem.maxPoints;
                                totalConsumedWeightage += componentItem.weightage;
                            }
                            scoreValue += studentScoreForSubcomponent.score;
                            customComponentScore += this.computePercentage(studentScoreForSubcomponent.score, subComponentItem.maxPoints);
                            componentScoreWeightedPercent += this.computeWeightedPercentage(studentScoreForSubcomponent.score, subComponentItem.maxPoints, componentItem.weightage);
                            noOfSubcomponents++;
                        }
                    }, this);
                    if (noOfSubcomponents === 0) {
                        customComponentScore = 0;
                    } else {
                        // Taking average
                        componentScoreWeightedPercent = componentScoreWeightedPercent / noOfSubcomponents;
                        customComponentScore = customComponentScore / noOfSubcomponents;
                        scoreValue = scoreValue / noOfSubcomponents;
                    }

                    if (isAttempted) {
                        totalComponentScore += componentScoreWeightedPercent;
                        totalComponentMaxScore += customComponentMaxPoints;
                    }
                }
                else {
                    if (studentScoreRecord) { // Student record can be null
                        totalComponentScore += this.computeWeightedPercentage(studentScoreRecord.score, componentItem.maxPoints, componentItem.weightage);
                        var isGraded = (studentScoreRecord && studentScoreRecord.score !== "" && studentScoreRecord.score !== null);
                        totalRawScore += isGraded ? studentScoreRecord.score : 0;
                        var homeActivityScore = isGraded ? this.computePercentage(studentScoreRecord.score, componentItem.maxPoints) : 0;
                        if (isGraded) {
                            totalComponentMaxScore += componentItem.maxPoints;
                            totalConsumedWeightage += componentItem.weightage;
                        }
                    }
                }

            }, this);
            var percentage = 0;
            if (totalRawScore > 0 && totalComponentMaxScore > 0) {
                percentage = ((totalRawScore / totalComponentMaxScore) * 100);
            }

            dataItem['totalScore'] = ((totalComponentScore / totalConsumedWeightage) * 100).toFixed(2);
            dataItem['grade'] = this.getGradeValue((totalComponentScore / totalConsumedWeightage) * 100);
            data.push(dataItem);
        }, this);

        if (data.length <= 0) {
            console.log("zero rows available");
            this.setState({isDownloading: false});
            return;
        }
        var gradebookScoreData = {
            excelFields: excelColumns,
            data: data,
            workSheetName: S.getLocaleText("gradebookView.workSheetName")
        };
        var me = this;
        var getExcelReport = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/user/exportDataToExcel"),
            callType: Heuristix.AjaxCaller.MethodTypes.POST,
            parameterString: (JSON.stringify(gradebookScoreData)),
            callback: function (data) {
                var fileData = [data];
                var fileName = "{0}-{1}-{2}.xlsx".format(me.props.gradebook.name, me.state.appliedBatches[0].batchName, moment().format('MM-DD-YYYY HH:MM'));
                Skilltron.app.SimpleFileHelper.downloadBlobAsFile(fileData, fileName, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                me.setState({isDownloading: false});
            }
        });
        getExcelReport.submitRequest({responseType: "arraybuffer"});
    },


    getStudentsGrades: function () {
        var studentGrades = [];
        this.state.studentScoreData.map(function (studentScore, i) {
            var totalComponentScore = 0, maxScore = 0;
            this.props.gradebook.gradebookComponents.forEach(function (componentItem, j) {

                //var gradedCount = this.getNumberOfGradedRecords(componentItem);

                var studentScoreRecord = studentScore.studentScores.find(function (studentScoreItem) {
                    return studentScoreItem.componentId === componentItem.componentId;
                });

                if (componentItem.isSubComponent()) {
                    // do nothing
                    return;
                }
                //

                if (componentItem.isCustomComponent() || componentItem.isCustomComponentWithSubComponents()) {
                    var customComponentScore = 0, componentScoreWeightedPercent = 0, scoreValue = 0,
                        noOfSubcomponents = 0;
                    // custom component will always have subComponents, so get all subComponents and get accumulative score
                    var subComponentCollection = this.props.gradebook.getAllSubcomponents(componentItem.componentId);
                    subComponentCollection.forEach(function (subComponentItem) {
                        var studentScoreForSubcomponent = studentScore.studentScores.find(function (studentScoreItem) {
                            return (studentScoreItem.componentId === subComponentItem.componentId && studentScoreItem.batchId === studentScore.batchId);
                        });
                        if (studentScoreForSubcomponent && typeof studentScoreForSubcomponent.score !== "string") {
                            scoreValue += studentScoreForSubcomponent.score;
                            customComponentScore += this.computePercentage(studentScoreForSubcomponent.score, subComponentItem.maxPoints);
                            componentScoreWeightedPercent += this.computeWeightedPercentage(studentScoreForSubcomponent.score, subComponentItem.maxPoints, componentItem.weightage);
                            noOfSubcomponents++;
                        }
                    }, this);
                    if (noOfSubcomponents === 0) {
                        customComponentScore = 0;
                    } else {
                        // Taking average
                        componentScoreWeightedPercent = componentScoreWeightedPercent / noOfSubcomponents;
                        customComponentScore = customComponentScore / noOfSubcomponents;
                        scoreValue = scoreValue / noOfSubcomponents;
                    }
                    totalComponentScore += componentScoreWeightedPercent;
                }
                else {
                    if (studentScoreRecord) { // Student record can be null
                        totalComponentScore += this.computeWeightedPercentage(studentScoreRecord.score, componentItem.maxPoints, componentItem.weightage);
                    }
                }
            }, this);

            studentGrades.push({
                studentId: studentScore.studentId,
                gradeValue: this.getGradeValue(totalComponentScore)
            })
        }, this);
        return studentGrades;
    }

});
