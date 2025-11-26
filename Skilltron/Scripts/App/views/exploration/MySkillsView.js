Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.MySkillsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        enrollmentMode: React.PropTypes.bool,
        isFirstTime: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            enrollmentMode: false,
            isFirstTime: false
        };
    },

    getInitialState: function () {
        return {
            isProfileShown: false,
            allSkills: [],
            groupedSkills: [], // This can removed from state, needs some work
            selectedProgramIds: null,
            guidingUserDefinedFields: [],
            isUDFUpdated: false,
            competencySelectorShown: false,
            animate: false,
            hideRemainder: false,
            toPreviewSkillId: 0,
            viewState: 1, // 1 : explore screen, 2: skill detailed page
            scrollState: null
        }
    },

    componentDidMount: function () {
        var me = this;
        var getMySkillsOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getSkillExplorationDataForLearner/{0}".format(true)),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (responseText) {
                var response = JSON.parse(responseText), mySkills = [];
                response.skillsData.forEach(function (skillData) {
                    var skillObject = new Skilltron.model.ExplorableSkill(skillData);
                    skillObject.checkAndSetBasicCompetencyLevel();
                    mySkills.push(skillObject);
                });
                var groups = mySkills.groupBy(function (item) {
                    return item.programName;
                });
                me.checkAndSortSkillsAndPrograms(groups);

                var newState = {
                    allSkills: mySkills,
                    groupedSkills: groups,
                    guidingUserDefinedFields: []
                };
                if (me.props.enrollmentMode === true) {
                    newState.loadingState = groups.length > 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY;
                    me.setState(newState);
                } else {
                    response.userDefinedFields.forEach(function (data) {
                        var userDefinedField = new Skilltron.model.UserDefinedField(data);
                        if (userDefinedField.isListType()) {
                            newState.guidingUserDefinedFields.push(userDefinedField);
                        }
                        var fieldKey = Skilltron.model.UserDefinedField.getFormattedFieldKey(userDefinedField.fieldName);
                        newState["metafield_" + userDefinedField.fieldId] = parseInt(this.props.user.metaInformation[fieldKey]);
                    }, me);
                    me.setState(newState, function () {
                        me.updateUIWithSkillAssignments();
                        setTimeout(function () {
                            me.setState({hideRemainder: true});
                        }, 5000);
                    });
                }
            }
        });
        getMySkillsOperation.submitRequest();

        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.checkAndSetSkillEnrollment);
    },

    componentDidUpdate: function(){
        if(this.state.viewState == 1 && this.state.scrollState != null){
            if(this.state.scrollState.scrollContainer){
                this.state.scrollState.scrollContainer.scrollTop = this.state.scrollState.scrollTop || 0;
            }
            this.setState({
                scrollState: null
            });
        }
        Skilltron.app.AppHelper.fire("scrollbar:updateRootScrollbar");
    },

    componentWillUnmount: function() {
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.checkAndSetSkillEnrollment);
    },

    updateUIWithSkillAssignments: function (onComplete) {
        onComplete = onComplete || Utils.emptyFn;

        // AJAX call to get skill assignments and pre-select on UI
        var udfValues = this.state.guidingUserDefinedFields.map(function (field) {
            return {fieldId: field.fieldId, fieldValue: String(this.state["metafield_" + field.fieldId])};
        }, this);

        var me = this;
        var getSkillAssignmentForUser = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/getSkillAssignmentsForUDFValues"),
            parameterString: JSON.stringify(udfValues),
            callback: function (responseText) {
                // var skillIdsToAssign = JSON.parse(responseText);
                var skillMappings = JSON.parse(responseText);

                var groupedSkills = me.state.groupedSkills;
                groupedSkills.forEach(function (skillGroup) {
                    skillGroup.values.forEach(function (skill) {
                        var skillMapping = skillMappings.find(function (mapping) {
                            return mapping.skillId === skill.skillId;
                        });
                        if (skillMapping) {
                            skill.setAssignableToUser(true);
                            skill.setMandatory(skillMapping.isMandatory);
                            skill.setCompetencyLevel(skillMapping.competencyLevel);
                            skill.setSelected(skill.isAssignableToUser() || skill.isAlreadyEnrolled());
                        } else if (!skill.isAlreadyEnrolled()) {
                            skill.setAssignableToUser(false);
                            skill.setMandatory(false);
                            skill.setCompetencyLevel(0);
                            skill.setSelected(false);
                        }
                    });
                });
                me.checkAndSortSkillsAndPrograms(groupedSkills);
                me.setState({
                    loadingState: groupedSkills.length > 0 ?
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE :
                        SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY,
                    groupedSkills: groupedSkills
                }, function () {
                    onComplete.call(me);
                });
            }
        });
        getSkillAssignmentForUser.submitRequest();
    },

    isAnySkillSelectedUnderProgram: function (programSkills) {
        var isPresentIndex = programSkills.findIndex(function (skillItem) {
            return skillItem.isAlreadyEnrolled() || skillItem.isAssignableToUser();
        });
        return isPresentIndex !== -1;
    },

    checkAndSortSkillsAndPrograms: function (skillGroups) {
        skillGroups.forEach(function (skillGroup) {
            // sorting enrolled  skills
            skillGroup.values.sort(function (skillA, skillB) {
                var isAEnrolledOrAssignable = skillA.isAlreadyEnrolled() || skillA.isAssignableToUser();
                var isBEnrolledOrAssignable = skillB.isAlreadyEnrolled() || skillB.isAssignableToUser();
                if (isAEnrolledOrAssignable && !isBEnrolledOrAssignable) {
                    return -1;
                }
                if (!isAEnrolledOrAssignable && isBEnrolledOrAssignable) {
                    return 1;
                }
                return 0;
            });
        });
        // sorting programs which has enrolled skills
        /*var me = this;
        skillGroups.sort(function (skillGroupA, skillGroupB) {
            var isFirstExpanded = me.isAnySkillSelectedUnderProgram(skillGroupA.values),
                isNextExpanded = me.isAnySkillSelectedUnderProgram(skillGroupB.values);
            if (isFirstExpanded && !isNextExpanded) {
                return -1;
            }
            if (isNextExpanded && !isFirstExpanded) {
                return 1;
            }

            var programNameA = JSON.parse(skillGroupA.key).toLowerCase(),
                programNameB = JSON.parse(skillGroupB.key).toLowerCase();
            console.log("programNameA = {0}; programNameB = {1}".format(programNameA, programNameB));
            return programNameA < programNameB ? -1 : programNameA > programNameB ? 1 : 0;
        });*/
    },

    showFetchingMessage: function () {
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={this.props.ctrCls}
                                            iconCls="icon-skill-loading"
                                            displayMsg={S.getLocaleText("mySkillsView.fetchingMessage")}/>);
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView ctrCls={this.props.ctrCls}
                                               iconCls="icon-skill-loading"/>;
    },

    showData: function () {
        return (
            <div className={"v-span-viewport-below-top-bar full-height"}>
                <div className={this.state.viewState == 1 ? '' : 'hidden'}>
                    <div className={"full-screen-header bread-crumb"}>
                        <SkilltronUI.util.BackNavigationControl ctrCls={"init-poisitioned-backbtn"} />
                        <div className="source current element">{S.getLocaleText("mySkillsView.addNewSkills")} </div>
                    </div>
                    {this.showExploreView()}
                </div>
                <div className={this.state.viewState == 2 ? 'full-height' : 'hidden'}>
                    {this.showSkillDetailView()}
                </div>
            </div>
        );
    },

    showSkillDetailView: function () {
        if(this.state.toPreviewSkillId == 0) return (null);
        var toPreviewSkillData = this.state.allSkills.find(function (skillItem) {
            return (skillItem.skillId === this.state.toPreviewSkillId)
        }, this);

        return (
            <SkilltronUI.view.corporate.SkillDetailsPageView
                key={"skill-detail-{0}".format(this.state.toPreviewSkillId)}
                skillId={this.state.toPreviewSkillId}
                skillDetailViewState={2}
                user={this.props.user}
                onBackToExplore={this.backToExploreView}
                onSkillSelection={this.onSkillSelectionFromDetailPage}
                shouldDisplaySelectButton={!toPreviewSkillData.isSelectedOnUI}
                userContext={this.props.userContext}
                fromMySkillsView={true}/>
        );
    },

    showExploreView: function () {
        var enrolCount = this.getSkillIdsForEnrolment().length;
        var proceedButtonLabel = enrolCount === 0 ? S.getLocaleText("common.proceed") :
            S.getLocaleText("mySkillsView.buttons.proceedWithEnrollments").format(enrolCount);

        var overallResults = this.state.allSkills/*.map(function (skill) {
            return new Skilltron.model.ExplorableSkill(skill);
        })*/;
        var onSkillSelectionChange = this.props.enrollmentMode ? Utils.emptyFn : this.updateEnrollmentSkillCount,
            programIdsToSelectOnFilter = this.state.selectedProgramIds;
        return (
            <div
                className={"skill-exploration-container position-relative {0} ".format(this.props.isFirstTime ? "hide-top-offset" : "") + this.props.ctrCls}>
                <div className="scrollable-section">
                    <div className={"banner-container"}>
                        <div className={"form-container"}>
                            <div className="welcome-container">
                                {this.getProfileImage()}
                                <div className="text-container">
                                    <div className="skill-exploration-text">
                                        {this.getAlreadyEnrolledSkillCount() === 0 ?
                                            S.getLocaleText("mySkillsView.preselectionMessage") :
                                            S.getLocaleText("mySkillsView.preselectionMessage2ndTime")}
                                    </div>
                                    <div className="skill-exploration-text smaller">
                                        {this.getAlreadyEnrolledSkillCount() === 0 ?
                                            S.getLocaleText("mySkillsView.selectionAssistMessage") :
                                            S.getLocaleText("mySkillsView.selectionAssistMessage2ndTime")}
                                    </div>
                                </div>
                            </div>
                            {this.state.isProfileShown ? this.renderGuidingUserDefinedFieldDropdowns() : ""}
                        </div>
                    </div>
                    <div className="program-listing">
                        <SkilltronUI.view.explore.ResultsFilter modules={overallResults} ctrCls={"col-xs-3"} user={this.props.user}
                                                                // key={"filters-" + programIdsToSelectOnFilter.join("-")}
                                                                selectedProgramIds={programIdsToSelectOnFilter}
                                                                onProgramSelection={this.filterSkillsByPrograms}/>
                        <SkilltronUI.view.skills.MySkillsSelector ctrCls={"col-xs-9"}
                            //key={"skills-" + this.getExploreViewKeyForReRender()}
                                                                  groupedSkills={this.filterGroupedSkills(this.state.groupedSkills)}
                                                                  user={this.props.user}
                                                                  userContext={this.props.userContext}
                                                                  enrollmentMode={this.props.enrollmentMode}
                                                                  onSkillPreview={this.displaySkillDetailPage}
                                                                  onSkillSelectionChange={onSkillSelectionChange}/>
                    </div>
                </div>
                {this.renderCompetencySelection()}
                <div className="floating-button-container">
                    {this.renderSaveOperationRemainder()}
                    <AppButton buttonLabel="common.proceed"
                               buttonCls={"floating-button proceed-button {0} {1}".format(this.animateOnSelection())}
                               clickHandler={this.displayCompetencySelectionScreen}>
                        {(enrolCount > 0) ?
                            <div className="small-text">{S.getLocaleText("mySkillsView.messages.withNewEnrollmentText").format(enrolCount)}</div> : ""}
                    </AppButton>
                </div>
            </div>);
    },

    /*getExploreViewKeyForReRender: function () {
        var udfValues = this.state.guidingUserDefinedFields.map(function (field) {
            return "f-{0}-v-{1}".format(field.fieldId, this.state["metafield_" + field.fieldId]);
        }, this);
        return udfValues.join("-");
    },*/

    getProfileImage: function () {
        if (this.props.user.userImage === '') {
            return (
                <div className="my-profile-container user-thumbnail-list">
                    <div className="user-thumbnail">
                        <div className="thumbnail-name">
                            {Skilltron.model.User.getProfileAlias(this.props.user.getFullName())}
                        </div>
                    </div>
                    <AppButton buttonLabel={S.getLocaleText("mySkillsView.buttons.myProfile")}
                               clickHandler={this.showUserProfile}
                               buttonIconCls="icon-dropdown"
                               buttonCls={"small-dropdown-icon {0}".format(this.state.isProfileShown ? "expanded" : "")}/>
                </div>
            );
        } else {
            return (
                <div className="my-profile-container">
                    <SkilltronUI.util.SlickImage
                        ctrCls="user-thumbnail clickable"
                        onClick={Utils.emptyFn}
                        imageUrl={this.props.user.getThumbnailUrl()}/>
                    <AppButton buttonLabel={S.getLocaleText("mySkillsView.buttons.myProfile")}
                               clickHandler={this.showUserProfile}
                               buttonIconCls="icon-dropdown"
                               buttonCls={"small-dropdown-icon {0}".format(this.state.isProfileShown ? "expanded" : "")}/>
                </div>
            );
        }
    },

    showUserProfile: function () {
        this.setState({isProfileShown: !this.state.isProfileShown});
    },

    toggleProfileFieldsDisplay: function () {
        this.setState({
            isProfileShown: !this.state.isProfileShown
        });
    },

    filterSkillsByPrograms: function (selectedProgramIds) {
        this.setState({
            selectedProgramIds: [].concat(selectedProgramIds)
        });
    },

    filterGroupedSkills: function (groupedSkills) {
        var toReturn = [].concat(groupedSkills);
        if (this.state.selectedProgramIds && this.state.selectedProgramIds.length > 0) {
            toReturn = toReturn.filter(function (skillGroup) {
                var programId = skillGroup.values[0].programId;
                return this.state.selectedProgramIds.contains(programId);
            }, this);
        }
        return toReturn;
    },

    renderGuidingUserDefinedFieldDropdowns: function () {
        var fieldsToRender = this.state.guidingUserDefinedFields.map(function (field) {
            var allowedValueItems = [];
            field.allowedValues.forEach(function (allowedValue) {
                var listItemCondition = allowedValue.listItemCondition ? JSON.parse(allowedValue.listItemCondition) : null;
                var toIncludeValue = true;
                if (listItemCondition && listItemCondition.criteria) {
                    listItemCondition.criteria.forEach(function (criterion) {
                        var currFieldValueForCriterionField = parseInt(this.state["metafield_" + criterion.fieldId]);
                        toIncludeValue = toIncludeValue & criterion.listItemIds.contains(currFieldValueForCriterionField);
                    }, this);
                }

                if (toIncludeValue) {
                    allowedValueItems.push({
                        value: allowedValue.listItemId,
                        label: allowedValue.listItemValue,
                        fieldId: field.fieldId
                    });
                }
            }, this);

            var selectedListItemValue = 0,
                selectedItem = field.getAllowedValueObject(this.state["metafield_" + field.fieldId]);
            if (selectedItem) {
                selectedListItemValue = selectedItem.listItemId;
            }

            return <div className={"select-control-cover"} key={field.fieldId}>
                <div className={"input-label-item"}>{field.fieldName}</div>
                <SelectControl className="list-type-udf-dropdown" searchable={true}
                               options={allowedValueItems} value={selectedListItemValue} clearable={false}
                               onChange={this.changeGuidingUserDefinedFieldValue}/>
            </div>;
        }, this);

        return <div className="guiding-profile-fields">{fieldsToRender}</div>;
    },

    changeGuidingUserDefinedFieldValue: function (selectedFieldValue) {
        var newState = {isUDFUpdated: true};
        newState["metafield_" + selectedFieldValue.fieldId] = selectedFieldValue.value;

        this.state.guidingUserDefinedFields.forEach(function (field) {
            if (field.fieldId !== selectedFieldValue.fieldId) {
                var allowedListItemIds = [];
                field.allowedValues.forEach(function (allowedValue) {
                    var listItemCondition = allowedValue.listItemCondition ? JSON.parse(allowedValue.listItemCondition) : null;
                    var firstItem;
                    if (listItemCondition && listItemCondition.criteria) {
                        firstItem = listItemCondition.criteria.find(function (criterion) {
                            var currFieldValueForCriterionField = parseInt(selectedFieldValue.value);
                            return criterion.listItemIds.contains(currFieldValueForCriterionField);
                        });
                    }

                    if (firstItem) {
                        allowedListItemIds.push(allowedValue.listItemId);
                    }
                }, this);
                if (allowedListItemIds.length > 0) {
                    newState["metafield_" + field.fieldId] = allowedListItemIds[0];
                }
            }
        }, this);

        this.setState(newState, function () {
            Skilltron.app.AppHelper.showLoadingMask({
                text: S.getLocaleText("mySkillsView.messages.checkingDefaultSkills")
            });
            this.updateUIWithSkillAssignments(function () {
                Skilltron.app.AppHelper.hideLoadingMask();
            });
        });
    },


    updateEnrollmentSkillCount: function () {
        // animate proceed button
        var me = this;
        if (!this.state.animate) {
            this.setState({animate: true}, function () {
                setTimeout(function () {
                    me.setState({animate: false})
                }, 1000);
            });
        } else {
            this.setState({}); //trigger re-render
        }
    },

    animateOnSelection: function () {
        if (this.state.animate) {
            return "animated bounce";
        }
        return "";
    },

    getSkillIdsForEnrolment: function () {
        var skillIdsForEnrolment = [];
        this.state.allSkills.forEach(function (skillItem) {
            if (skillItem.isSelected() && !skillItem.isAlreadyEnrolled()) {
                skillIdsForEnrolment.push(skillItem.skillId);
            }
        });
        return skillIdsForEnrolment;
    },

    getAlreadyEnrolledSkillCount: function () {
        var alreadyEnrolledSkills = this.state.allSkills.filter(function (skillItem) {
            return skillItem.isAlreadyEnrolled();
        });
        return alreadyEnrolledSkills.length;
    },

    saveSkillSelections: function () {
        this.setState({competencySelectorShown: false});

        var groupedSkills = this.state.groupedSkills, allSkills = [], skillIds = this.getSkillIdsForEnrolment();
        groupedSkills.forEach(function (skillGroup) {
            allSkills = allSkills.concat(skillGroup.values);
        }, this);

        if (skillIds.length === 0) {
            this.triggerNavigationToExploreFlow();
            return;
        }

        var currentlyEnrolledSkillsCount = this.getAlreadyEnrolledSkillCount();
        Skilltron.app.AppHelper.showLoadingMask({
            text: currentlyEnrolledSkillsCount > 0 ?
                S.getLocaleText("mySkillsView.messages.enrollingUserToSkills") :
                S.getLocaleText("mySkillsView.messages.enrollingUserToSkillsFirstTime")
        });

        // FOr all skills to be saved, get the skillId and competencyLevel
        var skillsToSave = [];
        allSkills.forEach(function (skillItem) {
            if (skillIds.contains(skillItem.skillId)) {
                skillsToSave.push({
                    skillId: skillItem.skillId,
                    competencyLevel: skillItem.getCurrentCompetencyLevel()
                });
            }
        });

        var dataToSave = {
            skills: skillsToSave,
            userContext: Skilltron.app.AppHelper.UserContexts.LEARNER,
            isSelfEnrolled: true,
            fieldsToUpdate: !this.state.isUDFUpdated ? null : this.state.guidingUserDefinedFields.map(function (field) {
                return {fieldId: field.fieldId, fieldValue: this.state["metafield_" + field.fieldId]}
            }, this)
        };
        var me = this;
        var mapSkillsToUserRequest = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/mapSpecificSkillsToUser"),
            parameterString: JSON.stringify(dataToSave),
            callback: function (data) {
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();
                me.triggerNavigationToExploreFlow();
            }
        });
        mapSkillsToUserRequest.submitRequest();

        Skilltron.app.AppHelper.fire("corporateflow:enrolledToSkill");
    },

    navigateToHomePage: function () {
        var homeUrl = this.props.user.getProgramLandingPageUrl(0); // For learner this is the URL
        Skilltron.app.AppHelper.navigateToUrl(homeUrl);
    },

    triggerNavigationToExploreFlow: function () {
        Skilltron.app.AppHelper.navigateToUrl(this.props.user.getStartPageForUser(this.props.userContext));
        //Skilltron.model.User.goToExplore();
    },

    displaySkillDetailPage: function (previewSkillId) {
        // capture the current state of the scroll position
        var getScrollParent = function(node){
            if(!node || node.scrollTop > 0){
                return node;
            }
            return getScrollParent(node.parentNode);
        }
        var scrollContainer = getScrollParent(document.querySelector('.skill-exploration-container'));
        var scrollTop = !scrollContainer ? 0 : scrollContainer.scrollTop;
        this.setState({
            viewState: 2, 
            toPreviewSkillId: previewSkillId,
            scrollState: {
                scrollContainer: scrollContainer,
                scrollTop: scrollTop
            } 
        });
    },

    onSkillSelectionFromDetailPage: function () {
        var preselectedSkillItem = this.state.allSkills.find(function (skillItem) {
            return skillItem.skillId === this.state.toPreviewSkillId;
        }, this);
        if (preselectedSkillItem) {
            preselectedSkillItem.setSelected(true);
        }
        this.backToExploreView();
    },

    backToExploreView: function () {
        this.setState({viewState: 1, toPreviewSkillId: 0});
    },

    displayCompetencySelectionScreen: function () {
        // Removing Preficiency selection flow, will bring in later
        /*var skillIds = this.getSkillIdsForEnrolment();
        if (skillIds.length > 0) {
            this.setState({competencySelectorShown: true});
        } else {*/
            this.saveSkillSelections();
        //}

    },

    removeCompetencySelectionScreen: function () {
        this.setState({competencySelectorShown: false});
    },

    renderCompetencySelection: function () {
        if (this.state.competencySelectorShown) {
            var skillIds = this.getSkillIdsForEnrolment();
            var selectedSkills = this.state.allSkills.filter(function (skillItem) {
                return (skillIds.contains(skillItem.skillId));
            });
            var competencyLevels = selectedSkills[0].getCompetencyLevels();

            return (
                <div className="my-skills-selector">
                    <div className="program-container">
                        <SkilltronUI.util.LocalizedOverlay ctrCls="compentency-selector">
                            <SkilltronUI.view.skills.SkillsProficiencySelector
                                competencyLevels={competencyLevels}
                                skillCollection={selectedSkills}
                                onSaveButtonClick={this.removeCompetencySelectionScreen}
                                onCloseButtonClick={this.removeCompetencySelectionScreen}
                                onCompetencyChange={this.updateSkillListing}
                                onCompetencyProceeding={this.saveSkillSelections}
                            />
                        </SkilltronUI.util.LocalizedOverlay>
                    </div>
                </div>
            );
        }
        return "";
    },
    updateSkillListing: function () {
        this.setState({});
    },

    renderSaveOperationRemainder: function () {
        var hide = "";
        if (this.state.hideRemainder) {
            hide = "zoomOut";
        }
        return (
            <div className={"proceed-remainder-popup animated wobble {0}".format(hide)}>
                <div
                    className="content">{S.getLocaleText("mySkillsView.messages.onAfterSelectSkills").format(S.getLocaleText("common.conditionalSkills"))}</div>
                <div className="arrow"/>
            </div>
        );
    },

    checkAndSetSkillEnrollment: function (enrolledModule) {
        var allSkills = this.state.allSkills;
        var enrolledSkill = allSkills.find(function (skill) {
            return skill.skillId === enrolledModule.skillId;
        });
        if (enrolledSkill) {
            var toUpdate = false;
            if (!enrolledSkill.isEnrolled) {
                enrolledSkill.setEnrolled(true);
                toUpdate = true;
            }
            if (!enrolledSkill.isSelected()) {
                enrolledSkill.setSelected(true);
                toUpdate = true;
            }
            if (toUpdate) {
                this.setState({
                    allSkills: allSkills
                });
            }
        }
    }

});
