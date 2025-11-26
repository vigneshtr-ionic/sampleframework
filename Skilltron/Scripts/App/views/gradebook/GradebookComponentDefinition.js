Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.gradebook");
SkilltronUI.view.gradebook.GradebookComponentDefinition = React.createClass({

    propTypes: {
        gradebook: React.PropTypes.object,
        // onGradebookParameterChange: React.PropTypes.func,
        selectedGradebookComponent: React.PropTypes.object,
        activityCollection: React.PropTypes.array,
        liveQuizCollection: React.PropTypes.array,
        onCancel: React.PropTypes.func,
        selectedBatchIds: React.PropTypes.array,
        onComponentChange: React.PropTypes.func,
        onSave: React.PropTypes.func,
        isSubComponent: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            activityCollection: [],
            liveQuizCollection: [],
            selectedBatchIds: [],
            onCancel: Utils.emptyFn,
            onComponentChange: Utils.emptyFn,
            onSave: Utils.emptyFn
        };
    },

    getInitialState: function () {
        return {
            selectedLessonId: 0, //
            selectedActivity: null,
            activityCollection: [].concat(this.props.activityCollection),
            liveQuizCollection: [].concat(this.props.liveQuizCollection)
        };
    },

    componentDidMount: function () {
        if (this.props.selectedBatchIds.length > 0) {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("gradebookView.gettingActivitiesLabel")
            });

            var me = this;
            var skillId = this.props.gradebook.courseId;
            var getLaunchedActivityOperation = new Heuristix.AjaxCaller({
                serviceUrl: "{0}?skillId={1}".format(Skilltron.app.AppHelper.getServerUrl("api/gradebook/getLaunchedActivitiesUnderSkill"), skillId),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var activityCollection = JSON.parse(data);
                    me.setState({activityCollection: activityCollection});
                }
            });
            getLaunchedActivityOperation.submitRequest();


           /* var getLaunchedActivityInsideLiveClassOperation = new Heuristix.AjaxCaller({
                serviceUrl: "{0}?skillId={1}".format(Skilltron.app.AppHelper.getServerUrl("api/gradebook/getLaunchedLiveClassesUnderSkill"), skillId),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    Skilltron.app.AppHelper.hideLoadingMask();
                    var activityCollection = JSON.parse(data);
                    me.setState({liveQuizCollection: activityCollection});
                }
            });
            getLaunchedActivityInsideLiveClassOperation.submitRequest();*/
        }
    },

    render: function () {
        var componentName = "", activitySelector = "", lessonDropdown = "", maxPointSelector = "", me = this,
            weightageCls = "";
        if (this.props.selectedGradebookComponent.isHomeOrInClassActivity()) {
            activitySelector = (
                <div className="input-item">
                    <div className="half-width">
                        <div className="input-label-item">{S.getLocaleText("common.module")}</div>
                        <div className="input-item ">{this.getLessonDropdown()}</div>
                    </div>
                    <div className="half-width">
                        <div className="input-label-item">{S.getLocaleText("common.activity")}</div>
                        <div className="input-item ">{this.getActivityDropdown()}</div>
                    </div>
                </div>
            );

            maxPointSelector = (
                <div className="half-width">
                    <div className="input-label-item">{S.getLocaleText("gradebookView.maxPointsLabel")}</div>
                    <div className="input-item ">
                        {this.props.selectedGradebookComponent.getComponentMaxPoint()}
                    </div>
                </div>
            );
        }
        if (this.props.isSubComponent) {
            weightageCls = "hide";
        }
        if (this.props.isSubComponent && this.props.selectedGradebookComponent.isCustomComponent()) {
            maxPointSelector = (
                <div className="half-width">
                    <div className="input-label-item">{S.getLocaleText("gradebookView.maxPointsLabel")}</div>
                    <div className="input-item ">
                        <SkilltronUI.util.ActionInput
                            key={"{0}".format(this.props.selectedGradebookComponent.componentId)}
                            value={this.props.selectedGradebookComponent.getComponentMaxPoint()}
                            allowDecimal={true}
                            validationFunction={function (input) {
                                var value = parseFloat(input);
                                return (value <= 100 || input === "");
                            }}
                            allowOnlyNumbers={true}
                            onChange={function (value) {
                                value = parseFloat(value);
                                me.props.selectedGradebookComponent.setComponentMaxPoints(value);
                                me.setState({});
                            }}/>
                    </div>
                </div>
            );
        }

        return (
            <div className="step-content-view component-definition">
                <div className="data-input-form col-md-offset-3 col-md-6">
                    <div className="text-center form-heading">
                        {S.getLocaleText("gradebookView.defineTheComponentHeading")}
                    </div>
                    <div className="input-item">
                        <div className="half-width">
                            <div className="input-label-item">{S.getLocaleText("gradebookView.componentTitle")}</div>
                            <div className="input-item ">
                                <SkilltronUI.util.ExpandingTextArea
                                    onChange={this.setComponentTitle}
                                    placeholder={S.getLocaleText("gradebookView.componentNamePlaceholder")}
                                    value={this.props.selectedGradebookComponent.name}
                                    focused={true}/>

                            </div>
                        </div>
                        <div className="half-width">
                            <div
                                className="input-label-item">{S.getLocaleText("gradebookView.componentTypeLabel")}</div>
                            <div className="input-item ">{this.getComponentTypeSelector()}</div>
                        </div>
                    </div>
                    {activitySelector}
                    <div className="input-item">
                        <div className={"half-width {0}".format(weightageCls)}>
                            <div className="input-label-item">{S.getLocaleText("gradebookView.weightageLabel")}</div>
                            <div className="input-item ">
                                <SkilltronUI.util.ActionInput
                                    value={this.props.selectedGradebookComponent.weightage}
                                    allowDecimal={true}
                                    validationFunction={function (input) {
                                        var value = parseFloat(input);
                                        return (value <= 100 || input === "");
                                    }}
                                    onChange={function (value) {
                                        value = parseFloat(value);
                                        if (value <= 100) {
                                        } else {
                                            value = 0;
                                        }
                                        me.props.selectedGradebookComponent.setWeightage(value);
                                        me.setState({});
                                    }}
                                />
                            </div>
                        </div>
                        {maxPointSelector}
                    </div>
                </div>
                <div className="button-ctr col-md-offset-3 col-md-6">
                    <AppButton
                        buttonLabel="common.cancelButton"
                        buttonIconCls="icon-close-delete"
                        buttonCls="secondary-button"
                        clickHandler={this.removeThisGradebookComponent}/>
                    <AppButton
                        buttonLabel="common.delete"
                        buttonIconCls="icon-remove"
                        disabled={this.props.selectedGradebookComponent.componentId === 0}
                        clickHandler={this.deleteThisGradebookComponent}/>
                    <AppButton
                        buttonLabel="common.saveButton"
                        buttonIconCls="icon-save"
                        buttonCls="action"
                        clickHandler={this.saveThisGradebookComponent}/>
                </div>
            </div>
        );
    },

    setComponentTitle: function (text) {
        this.props.selectedGradebookComponent.setComponentTitle(text);
    },


    getComponentTypeSelector: function () {
        var optionsItems = [
            {
                display: S.getLocaleText("gradebookView.homeActivityTitle"),
                value: Skilltron.model.GradebookComponent.ComponentTypes.HOMEACTIVITY
            },
            {
                display: S.getLocaleText("gradebookView.customActivityTitle"),
                value: Skilltron.model.GradebookComponent.ComponentTypes.CUSTOMACTIVITY
            }/*,
            {
                display: "Live Quiz Activity",
                value: Skilltron.model.GradebookComponent.ComponentTypes.LIVEQUIZACTIVITY
            }*/
        ];

        /*if (!this.props.isSubComponent) {
            optionsItems.push({
                display: S.getLocaleText("gradebookView.customActivityWithSubcomponents"),
                value: Skilltron.model.GradebookComponent.ComponentTypes.CUSTOMWITHSUBCOMPONENT
            });
        }*/

        var defaultItemIndex = optionsItems.findIndex(function (componentItem) {
            return componentItem.value === this.props.selectedGradebookComponent.componentType;
        }, this);
        return (
            <SkilltronUI.util.Dropdown
                key={new Date().valueOf()}
                onSelect={this.triggerComponentTypeSelection}
                defaultItemIndex={defaultItemIndex}
                items={optionsItems}/>
        );
    },

    triggerComponentTypeSelection: function (type) {
        this.props.selectedGradebookComponent.setComponentType(type.value);
        this.setState({});
    },

    getLessonDropdown: function () {
        var toList = [];
        if (this.props.selectedGradebookComponent.isLiveQuizActivity()) {
            toList = this.state.liveQuizCollection;
        } else {
            toList = this.state.activityCollection;
        }

        var lessonCollection = toList.groupBy(function (activityItem) {
            return activityItem.lessonId;
        });

        var lessonOptions = lessonCollection.map(function (lessonItem) {
            return {
                value: parseInt(lessonItem.key),
                label: lessonItem.values[0].lessonName
            };
        });
        var activitiesUnderSelectedLesson = this.state.activityCollection;
        var toSelectActivityId = 0, selectedActivity, selectedLesson;
        if (this.state.selectedActivity) {
            toSelectActivityId = this.state.selectedActivity.activityId;
        } else if (this.props.selectedGradebookComponent.componentInfo) {
            toSelectActivityId = this.props.selectedGradebookComponent.componentInfo.activityId;
        }
        selectedActivity = activitiesUnderSelectedLesson.find(function (activityItem) {
            return (activityItem.activityId === toSelectActivityId);
        }, this);
        if (this.state.selectedLessonId) {
            selectedLesson = this.state.selectedLessonId;
        }
        else if (selectedActivity) {
            selectedLesson = selectedActivity.lessonId;
        }
        else if (this.props.selectedGradebookComponent.componentInfo) {
            selectedLesson = this.props.selectedGradebookComponent.componentInfo.lessonId;
        }
        return (
            <div className="dropdown-input lesson-dropdown">
                <SelectControl
                    onChange={this.selectLesson}
                    placeholder={S.getLocaleText("lessonPlanningView.lessonDetails.activityPicker.Module")}
                    value={selectedLesson}
                    options={lessonOptions}/>
            </div>
        );
    },

    selectLesson: function (toSelect) {
        if (toSelect && toSelect.value === this.state.selectedLessonId) {
            return;
        }
        var newLessonId = 0;
        if (toSelect) {
            newLessonId = toSelect.value;
        }
        this.setState({selectedLessonId: newLessonId});
    },


    getActivityDropdown: function () {

        var activitiesUnderSelectedLesson = [],
            isLiveQuizComponent = this.props.selectedGradebookComponent.isLiveQuizActivity();
        if (isLiveQuizComponent) {
            activitiesUnderSelectedLesson = this.state.liveQuizCollection;
        } else {
            activitiesUnderSelectedLesson = this.state.activityCollection;
        }

        if (this.state.selectedLessonId !== 0) {
            activitiesUnderSelectedLesson = activitiesUnderSelectedLesson.filter(function (activityItem) {
                return (activityItem.lessonId === this.state.selectedLessonId);
            }, this);
        }

        var activityOptions = [];
        activitiesUnderSelectedLesson.forEach(function (activityItem) {
            if (this.isComponentPresentForSameBatch(activityItem.activityId) && activityItem.activityId !== this.props.selectedGradebookComponent.componentId) {
                return;
            }
            if (activityItem.activityType === Skilltron.model.Activity.ActivityTypes.ASSIGNMENT) {
                // displaying only graded assignments
                if (activityItem.metaData && (JSON.parse(activityItem.metaData).allowGrading)) {
                    activityOptions.push({
                        value: activityItem.activityId,
                        label: activityItem.activityName,
                        data: activityItem,
                        iconCls: (activityItem.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ) ? "icon-quiz" : "icon-assignment"
                        // iconCls: new Skilltron.model.Activity(activityItem).getActivityTypeDisplayMeta().iconCls
                    });
                } else {
                    return;
                }
            } else {
                activityOptions.push({
                    value: activityItem.activityId,
                    label: (!isLiveQuizComponent) ? activityItem.activityName : "{0}-{1}".format(activityItem.className, activityItem.activityName),
                    data: activityItem,
                    iconCls: (activityItem.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ) ? "icon-quiz" : "icon-assignment"
                    // iconCls: new Skilltron.model.Activity(activityItem).getActivityTypeDisplayMeta().iconCls
                });
            }
        }, this);
        var selectedActivity = -1, toSelectActivityId = 0;
        if (this.state.selectedActivity) {
            toSelectActivityId = this.state.selectedActivity.activityId;
        } else if (this.props.selectedGradebookComponent.componentInfo) {
            toSelectActivityId = this.props.selectedGradebookComponent.componentInfo.activityId;
        }
        selectedActivity = activityOptions.find(function (activityItem) {
            return (activityItem.value === toSelectActivityId);
        }, this);

        var optionRenderer = function (dropdownItem) {
            return (
                <div className="user-context-item">
                    <AppIcon iconCls={dropdownItem.iconCls}/>
                    <div className="item-text text-uppercase">{dropdownItem.label}</div>
                </div>);
        };

        return (
            <div className="dropdown-input activity-dropdown">
                <SelectControl
                    onChange={this.triggerActivitySelection}
                    optionRenderer={optionRenderer}
                    placeholder={S.getLocaleText("gradebookView.selectActivityPlaceHolder")}
                    value={selectedActivity}
                    options={activityOptions}/>
            </div>
        );
    },

    isComponentPresentForSameBatch: function (toAddedComponentId) {
        var exisitingActivityIds = [], isPresent = false;
        this.props.gradebook.gradebookComponents.forEach(function (componentItem) {
            if (componentItem.isHomeOrInClassActivity()) {
                exisitingActivityIds.push({componentId: componentItem.componentId, batchId: componentItem.batchId});
            }
        });
        if (this.props.isSubComponent) {
            isPresent = exisitingActivityIds.find(function (item) {
                return (item.componentId === toAddedComponentId && (item.batchId == 0 || item.batchId === this.props.selectedGradebookComponent.batchId));
            }, this);
        } else {
            isPresent = exisitingActivityIds.find(function (item) {
                return (item.componentId === toAddedComponentId);
            });
        }
        return (isPresent);
    },


    triggerActivitySelection: function (toSelect) {
        if (toSelect) {
            this.setState({selectedActivity: toSelect.data}, this.calculateActivityMaxpoints);
        }
    },


    calculateActivityMaxpoints: function () {
        var maxPoint = 0;
        if (this.state.selectedActivity.activityType === Skilltron.model.Activity.ActivityTypes.QUIZ) {
            var me = this;
            var getQuizAnalyticsDetails = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/getQuizMaxPoint/{0}".format(this.state.selectedActivity.activityId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (data) {
                    var quizMaxPoint = JSON.parse(data);
                    me.props.selectedGradebookComponent.setComponentMaxPoints(quizMaxPoint);
                    me.props.selectedGradebookComponent.updateActivity(me.state.selectedActivity);
                    //to-do correct this
                    me.props.selectedGradebookComponent.setComponentType(Skilltron.model.GradebookComponent.ComponentTypes.HOMEACTIVITY);
                    // me.state.selectedGradebookComponent.setComponentId(me.state.selectedActivity.activityId);
                    // me.removeActivityPicker();
                    me.setState({});
                }
            });
            getQuizAnalyticsDetails.submitRequest();
        } else {
            var metaInformation = this.state.selectedActivity.metaData;
            var gradingSettings = (metaInformation) ? JSON.parse(metaInformation) : {};
            if (gradingSettings.grades) {
                gradingSettings.grades.forEach(function (questionGrade) {
                    maxPoint += parseFloat(questionGrade.maxPoint);
                });
            } else if (gradingSettings.maxPoints && gradingSettings.maxPoints !== "") {
                maxPoint = parseFloat(gradingSettings.maxPoints);
            }
            this.props.selectedGradebookComponent.setComponentMaxPoints(maxPoint);
            //to-do
            // this.props.selectedGradebookComponent.setComponentType(Skilltron.model.GradebookComponent.ComponentTypes.HOMEACTIVITY);
            // this.state.selectedGradebookComponent.setComponentId(this.state.selectedActivity.activityId);

            this.props.selectedGradebookComponent.updateActivity(this.state.selectedActivity);
            this.setState({});

            // this.removeActivityPicker();
        }
        //to-do update selectedGradebookComponent
        this.props.onComponentChange(this.props.selectedGradebookComponent);
        // this.setState({selectedGradebookComponent:this.state.selectedGradebookComponent});

    },

    saveThisGradebookComponent: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("gradebookView.addingGradeBookComponentMsg").format(this.props.selectedGradebookComponent.getComponentName())
        });
        if (!this.props.selectedGradebookComponent.isCustomComponent() && !this.props.selectedGradebookComponent.isCustomComponentWithSubComponents() && this.state.selectedActivity) {
            this.props.selectedGradebookComponent.setComponentId(this.state.selectedActivity.activityId);
        }
        var me = this;
        var componentDetails = {
            gradeBookId: this.props.gradebook.gradebookId,
            name: this.props.selectedGradebookComponent.name,
            componentKey: this.props.selectedGradebookComponent.componentKey,

            componentId: this.props.selectedGradebookComponent.componentId,
            componentType: this.props.selectedGradebookComponent.componentType,
            maxPoint: this.props.selectedGradebookComponent.maxPoints,
            weightage: this.props.selectedGradebookComponent.weightage,
            parentComponentId: this.props.selectedGradebookComponent.parentComponentId,
            batchId: this.props.selectedGradebookComponent.batchId,
            metaData: this.props.selectedGradebookComponent.metaData
        }
        var saveGradebookComponentOpertion = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/addGradebookComponent"),
            parameterString: JSON.stringify(componentDetails),
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                var componentData = JSON.parse(data)
                me.props.selectedGradebookComponent.setComponentId(componentData.componentId);
                me.props.selectedGradebookComponent.setComponentKey(componentData.componentKey);
                me.props.onComponentChange(me.props.selectedGradebookComponent);
                me.props.onSave();
            }
        });
        saveGradebookComponentOpertion.submitRequest();
    },


    deleteThisGradebookComponent: function () {
        Skilltron.app.AppHelper.showLoadingMask({
            text: S.getLocaleText("gradebookView.deletingGradeBookComponentMsg").format(this.props.selectedGradebookComponent.getComponentName())
        });
        var me = this;
        var deleteGradebookComponentOpertion = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/gradebook/deleteGradebookComponent/{0}/{1}".format(this.props.gradebook.gradebookId, this.props.selectedGradebookComponent.componentId)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                Skilltron.app.AppHelper.hideLoadingMask();
                me.removeThisGradebookComponent(null, me.props.selectedGradebookComponent.componentId);
            }
        });
        deleteGradebookComponentOpertion.submitRequest();
    },

    removeThisGradebookComponent: function (e, value) {
        var componentIdToRemove;
        if (typeof value === "number") {
            componentIdToRemove = value;
        } else if (this.props.selectedGradebookComponent.componentId === 0) {
            componentIdToRemove = this.props.selectedGradebookComponent.componentId;
        }
        this.props.gradebook.removeComponent(componentIdToRemove);
        this.props.onCancel();
    }

});
