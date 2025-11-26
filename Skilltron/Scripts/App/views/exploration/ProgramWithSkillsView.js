Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.ProgramWithSkillsView = React.createClass({
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        programName: React.PropTypes.string.isRequired,
        skills: React.PropTypes.array,
        collapsable: React.PropTypes.bool,
        enrollmentMode: React.PropTypes.bool,
        isExpandedByDefault: React.PropTypes.bool,
        onCourseSelection: React.PropTypes.func,
        onSkillSelectionChange: React.PropTypes.func,
        onSkillPreview: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            skills: [],
            collapsable: true,
            enrollmentMode: false,
            isExpandedByDefault: true,
            onCourseSelection: Utils.emptyFn,
            onSkillSelectionChange: Utils.emptyFn,
            onSkillPreview:Utils.emptyFn
        };
    },

    getInitialState: function () {
        var selectedSkillIds = [];
        if (!this.props.user.isK12Segment()) {
            this.props.skills.forEach(function (skillItem) {
                if (skillItem.isSelected()) {
                    selectedSkillIds.push(skillItem.skillId);
                }
            });
        }
        return {
            isExpanded: this.props.isExpandedByDefault,
            selectedSkillIds: selectedSkillIds,
            competencySelectorShown: false,
            itemCountPerRow: 0,
            rowNumber: 1
        }
    },

    componentDidMount: function () {
        var skillListingEl = ReactDOM.findDOMNode(this.refs.skillListing);
        if (skillListingEl) {
            var availableWidth = skillListingEl.getBoundingClientRect().width, itemWidth = 220; // hard-coded
            var itemCount = Math.floor(availableWidth / itemWidth);
            this.setState({
                itemCountPerRow: itemCount
            });
        }
    },

    render: function () {
        var mySkills = [],
            itemsToShow = Math.min(this.state.itemCountPerRow * this.state.rowNumber, this.props.skills.length);
        this.props.skills.forEach(function (skillItem, i) {
            if (i >= itemsToShow) {
                return;
            }
            var toRender;
            if (!this.props.user.isK12Segment()) {
                toRender = (
                    <SkilltronUI.view.skills.SkillEnrollView key={skillItem.skillId}
                                                             selectable={!this.props.enrollmentMode && !skillItem.isMandatory}
                                                             includeEnrolButton={this.props.enrollmentMode}
                                                             user={this.props.user}
                                                             userContext={this.props.userContext}
                                                             onCompetencySelection={this.enableCompetencySelector}
                                                             onSelect={this.updateSkillSelectionsLog}
                                                             onPreview={this.props.onSkillPreview}
                                                             skillItem={skillItem}/>);
            } else {
                var courseItem = skillItem;
                toRender = (
                    <SkilltronUI.view.course.CourseEnrollView key={courseItem.courseId}
                                                              selectable={true}
                                                              user={this.props.user}
                                                              userContext={this.props.userContext}
                                                              onSelect={this.props.onCourseSelection}
                                                              courseItem={courseItem}/>);
            }

            mySkills.push(toRender);
        }, this);

        var skillListing = "";
        if (this.state.isExpanded) {
            skillListing = (
                <ul className="explorable-skill-listing" ref="skillListing">
                    {mySkills}
                </ul>);
        }

        var selectedCount = 0,
            groupItemName = this.props.skills.length === 1 ? S.getLocaleText("common.conditionalSkill") : S.getLocaleText("common.conditionalSkills");
        this.props.skills.forEach(function (skillItem) {
            if (skillItem.isSelected() && !skillItem.isAlreadyEnrolled()) {
                selectedCount++;
            }
        });
        if (selectedCount > 0) {
            groupItemName = "{0} ({1} {2})".format(groupItemName, selectedCount,
                S.getLocaleText("mySkillsView.messages.skillsChosenText"));
        }
        return (
            <li className="program-container">
                <SkilltronUI.view.exploration.ExplorableItemsGroupHeader
                    ctrCls="program-with-skills"
                    headingText={S.getLocaleText("mySkillsView.messages.skillsUnderProgram")}
                    groupName={this.props.programName}
                    groupItemIconCls="icon-skill-loading"
                    groupItemCount={this.props.skills.length}
                    groupItemName={groupItemName}/>
                {skillListing}
                {this.getCompetencySelector()}
                {this.showLoadMoreButton()}
            </li>
        );
    },

    showLoadMoreButton: function () {
        var allItemsShown = this.state.itemCountPerRow * this.state.rowNumber >= this.props.skills.length;
        return allItemsShown ? "" :
            <AppButton buttonCls="show-more-button" buttonLabel="common.showAllText" buttonIconCls="icon-dropdown"
                       clickHandler={this.showAllSkills}/>;
    },

    showAllSkills: function () {
        var isSkillsAndItemCountAreBalanced = this.props.skills.length % this.state.itemCountPerRow;
        if (isSkillsAndItemCountAreBalanced === 0) {
            this.setState({
                rowNumber: this.props.skills.length / this.state.itemCountPerRow
            });
        }
        else {
            this.setState({
                rowNumber: parseInt(this.props.skills.length / this.state.itemCountPerRow) + 1
            });
        }
    },

    updateSkillSelectionsLog: function () {
        /*var selectedSkillIds = this.state.selectedSkillIds, isChanged = false;

        if (isSelected && !selectedSkillIds.contains(skillId)) {
            selectedSkillIds.push(skillId);
            isChanged = true;
        } else if (!isSelected && selectedSkillIds.contains(skillId)) {
            selectedSkillIds.findAndRemove(function (existingSkillId) {
                return existingSkillId === skillId;
            });
            isChanged = true;
        }
        if (isChanged) {*/
        this.setState({
            // selectedSkillIds: selectedSkillIds
        }, function () {
            this.props.onSkillSelectionChange();
        });
        //}
    },

    toggleExpand: function () {
        this.setState({isExpanded: !this.state.isExpanded});
    },

    getCompetencySelector: function () {
        if (!this.state.competencySelectorShown) {
            return "";
        }
        var me = this;
        return (
            <SkilltronUI.util.LocalizedOverlay ctrCls="compentency-selector">
                <SkilltronUI.view.skills.SkillsProficiencySelector
                    competencyLevels={this.state.skillToUpdate.getCompetencyLevels()}
                    competencyLevel={this.state.skillToUpdate.getCurrentCompetencyLevel()}
                    onSaveButtonClick={this.saveUserSkillCompetencyLevel}
                    onCloseButtonClick={this.disableCompetencySelector}
                />
            </SkilltronUI.util.LocalizedOverlay>
        );
    },

    saveUserSkillCompetencyLevel: function (selectedCompetencyLevel) {
        this.disableCompetencySelector();
        var me = this;

        /*Skilltron.app.AppHelper.showLoadingMask({
            text: "Setting Competency Level of Skill {0}".format(this.state.skillToUpdate.name)
        });

        var me = this;
        var updateOperation = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/skill/setSkillCompetencyLevelForUser/{0}/{1}/{2}"
                .format(this.state.skillToUpdate.skillId, selectedCompetencyLevel, this.props.user.userId),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            callback: function (data) {
                var result = JSON.parse(data);
                Skilltron.app.AppHelper.hideLoadingMask();*/
        me.state.skillToUpdate.setCompetencyLevel(selectedCompetencyLevel);
        me.setState({skillToUpdate: null});
        /*}
    });
    updateOperation.submitRequest();*/
    },

    enableCompetencySelector: function (e, skillToUpdate) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({
            competencySelectorShown: true,
            skillToUpdate: skillToUpdate
        });
    },

    disableCompetencySelector: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({
            competencySelectorShown: false
        });
        /*},

        getSelectedSkillIds: function (includeEnrolledSkills) {
            var toReturn;
            if (includeEnrolledSkills === false) {
                var skillsToEnrol = this.props.skills.filter(function (skill) {
                    return this.state.selectedSkillIds.contains(skill.skillId) && !skill.isAlreadyEnrolled();
                }, this);
                toReturn = skillsToEnrol.map(function (skill) {
                    return skill.skillId;
                })
            } else {
                toReturn = [].concat(this.state.selectedSkillIds);
            }
            return toReturn;*/
    }
});
