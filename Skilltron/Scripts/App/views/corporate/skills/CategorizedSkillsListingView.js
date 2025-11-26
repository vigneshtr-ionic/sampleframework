import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.corporate.skills");

const CategorizedSkillsListingView = React.createClass({
    displayName: "CategorizedSkillsListingView",

    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin, SkilltronUI.mixin.LogglyMixin],

    propTypes: {
        user: React.PropTypes.object.isRequired,
        updateWidgetTitle: React.PropTypes.func,
        onRendered: React.PropTypes.func,
        isFullScreen: React.PropTypes.bool,
        isDashboardView: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            isFullScreen: false,
            isDashboardView: false
        }
    },

    getInitialState: function () {
        var mockSkills = [];
        [0, 1, 2, 3].forEach(function (pci) {
            var pcName = "Program Category Name " + pci;
            [1, 2, 3, 4].forEach(function (pi) {
                var prName = "{0} - Program Name {1}".format(pcName, pi);
                [1, 2, 3, 4].forEach(function (si) {
                    mockSkills.push(new Skilltron.model.Skill({
                        skillId: si + Math.floor(Math.random() * 1000),
                        name: "{0} - Skill Name {1}".format(prName, si),
                        programId: pi,
                        programName: prName,
                        programCategoryId: pci,
                        programCategoryName: pcName
                    }));
                });
            });
        });

        return {
            skills: mockSkills,
            updateWidgetTitle: Utils.emptyFn,
            onRendered: Utils.emptyFn,
            selectedEnrollmentTypeFilter: 0, // 0 - All Skills, 1 - Role-based, 2 - Interest-based
            selectedProgramCategoryId: null,
            selectedProgramId: 0,
            isLoading: false,
            skillScores: [],
            fetched: false
        };
    },

    componentDidMount: function () {
        Skilltron.app.AppHelper.bind("corporateflow:unenrollFromModule", this.updateModuleCountOnSkills);
        Skilltron.app.AppHelper.bind("corporateflow:enrolledToModule", this.onNewModuleEnrollment);
        Heuristix.appEvents.bind("corporateflow:learnerWidgetInView", this.onWidgetInView);
        if (this.props.isFullScreen) {
            this.initialDataFetch();
        }
        if(this.props.isDashboardView && !this.props.isFullScreen) {
            this.onWidgetInView("categorizedSkillsView");
        }
    },

    componentWillMount: function () {
        Heuristix.appEvents.unbind("corporateflow:learnerWidgetInView", this.onWidgetInView);
    },

    onWidgetInView: function (widgetId) {
        if (widgetId === "categorizedSkillsView") {
            if (!this.state.fetched) {
                this.logInitialTime(this.props.user, this.props.logInfo);
                this.initialDataFetch();
            }
        }
    },

    initialDataFetch: function () {
        if (this.isSkillBasedAssessmentEnabled() || this.props.user.canShowProgramScore()) {
            this.getSkillScoresForLearner();
        } else {
            this.getSkillsForLearner();
        }
    },

    onNewModuleEnrollment: function () {
        if (this.isSkillBasedAssessmentEnabled() || this.props.user.canShowProgramScore()) {
            this.getSkillScoresForLearner(true);
        } else {
            this.getSkillsForLearner(true);
        }
    },

    isSkillBasedAssessmentEnabled: function () {
        var peopleEvalConfig = new Skilltron.model.PeopleEvaluationConfiguration(this.props.user.getPeopleEvaluationConfig());
        return peopleEvalConfig.isSkillBasedAssessmentEnabled();
    },

    getSkillScoresForLearner: function (reFetch) {
        var me = this;
        me.setState({
            fetched: true
        })
        Skilltron.app.StaticDataHelper.getSkillScores(true).then(function (response) {
            me.setState({
                skillScores: response
            }, function () {
                me.getSkillsForLearner(reFetch);
            })
        })
    },

    getSkillsForLearner: function (reFetch) {
        var me = this;
        me.setState({
            fetched: true
        })
        Skilltron.app.StaticDataHelper.getSkillsForLearner({
            userName: me.props.user.userName,
            loggingEnabled: me.props.user.isLoggingEnabled(),
            logSender: "MySkillsListing",
            dbPointer: me.props.user.dbPointer
        }, reFetch).then(function (skills) {
            me.logLoadedTime()
            skills = skills.sort(function (subject1, subject2) {
                var toReturn = subject1.programName !== subject2.programName ? subject1.programName > subject2.programName ? 1 : -1 : 0;
                if (toReturn !== 0) {
                    return toReturn;
                } else {
                    return subject1.name > subject2.name;
                }
            });
            if (!!me.props.user.getSkillsWidgetConfig().excludeDisprzSkills) {
                skills = skills.filter(skill => !skill.isSkillMapped())
            }
            skills.forEach(function (skill) {
                var currentSkillScoreSet = me.state.skillScores.find(function (skillScore) {
                    return skill.skillId === skillScore.skillId;
                });
                if (currentSkillScoreSet) {
                    skill.skillScore = currentSkillScoreSet.skillScore;
                    skill.learningAgilityScore = currentSkillScoreSet.learningAgilityScore;
                    skill.degree360AssessmentScore = currentSkillScoreSet.degree360AssessmentScore
                }
            });
            if (!!me.props.user.canShowContentFolderTile()) {
                skills = skills.filter(skill => !skill.isSkill)
            }
            me.setState({
                loadingState: skills.length === 0 ?
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                    SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                skills: skills
            }, function () {
                var enrollmentTypeFilterToSet = window.sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_ENROLMENT_TYPE_FOR_SKILLS_WIDGET);
                if (enrollmentTypeFilterToSet !== undefined && enrollmentTypeFilterToSet !== null) {
                    enrollmentTypeFilterToSet = parseInt(enrollmentTypeFilterToSet);
                    window.sessionStorage.removeItem(Skilltron.app.AppHelper.BrowserStorageItems.LEARNER_ENROLMENT_TYPE_FOR_SKILLS_WIDGET);
                    if (enrollmentTypeFilterToSet > 0) {
                        me.setState({
                            selectedEnrollmentTypeFilter: enrollmentTypeFilterToSet
                        }, me.determineBaseStateVariables);
                    }
                } else {
                    me.determineBaseStateVariables();
                }
            });
        });
    },

    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("corporateflow:unenrollFromModule", this.updateModuleCountOnSkills);
        Skilltron.app.AppHelper.unbind("corporateflow:enrolledToModule", this.onNewModuleEnrollment);
    },

    determineBaseStateVariables: function () {
        var isEmptyWidget = this.state.skills.length === 0;
        var onRender = {
            isEmptyWidget: isEmptyWidget,
            showViewAll: !isEmptyWidget,
            additionalItemsToRender: isEmptyWidget ? [] : [this.checkAndRenderEnrollmentTypeFilter(), this.addSkillBtn()],
            fullscreenAdditionalItems: isEmptyWidget ? [] : [this.checkAndRenderEnrollmentTypeFilter(), this.addSkillBtn()]
        };
        this.props.onRendered(onRender);

        var programCategoryToSelect = null;
        if (this.doProgramCategoriesExist()) {
            var skills = this.getSkillsFilteredByEnrollmentType();
            var programCategoryGroups = skills.groupBy(function (skill) {
                return skill.programCategoryId;
            });
            if (programCategoryGroups.length > 1) { // there is atleast one tangible program category
                programCategoryGroups.push({
                    key: "-1" // All Programs
                })
            }
            programCategoryGroups.sort(function (g1, g2) {
                var programCategoryId1 = JSON.parse(g1.key), programCategoryId2 = JSON.parse(g2.key);
                return programCategoryId1 - programCategoryId2;
            });
            programCategoryToSelect = JSON.parse(programCategoryGroups[0].key);
        }
        var programIdToSelect = this.getFirstProgramIdUnderProgramCategory(programCategoryToSelect);
        this.setState({
            selectedProgramCategoryId: programCategoryToSelect,
            selectedProgramId: programIdToSelect
        });
    },

    updateModuleCountOnSkills: function (unEnrolledModule) {
        var skillIdOfUnenrolledModule = unEnrolledModule.skillId;
        var skills = this.state.skills;
        var skillInListing = skills.find(function (skill) {
            return skill.skillId === skillIdOfUnenrolledModule
        });
        skillInListing.modulesCount -= 1;
        this.setState({
            skills: skills
        });

    },

    getFirstProgramIdUnderProgramCategory: function (programCategoryId) {
        var me = this;
        var skills = this.getSkillsFilteredByEnrollmentType();
        var programsToConsider = skills;
        if (programCategoryId !== null && programCategoryId >= 0) { // -1 means all skills
            programsToConsider = skills.filter(function (skill) {
                return skill.programCategoryId === programCategoryId;
            }, this);
        }
        programsToConsider.sort(function (p1, p2) {
            return p1.programName.toLowerCase() < p2.programName.toLowerCase() ? -1 :
                (p1.programName.toLowerCase() > p2.programName.toLowerCase() ? 1 : 0);
        });

        var defaultProgramId = programsToConsider[0]?.programId || 0;


        var widgetConfig = this.props.user.getSkillsWidgetConfig() || {};
        if (widgetConfig.sortOrder === "score") {
            var programGroups = programsToConsider.groupBy(function (skill) {
                return skill.programName;
            });
            programGroups.sort(function (g1, g2) {
                var programScore1 = me.calculateProgramScore(g1.values),
                    programScore2 = me.calculateProgramScore(g2.values);
                return programScore1 < programScore2 ? -1 : (programScore1 > programScore2 ? 1 : 0);
            });
            defaultProgramId = programGroups.length > 0 ? programGroups[0].values.length > 0 ? programGroups[0].values[0].programId : 0 : 0;
        }

        return defaultProgramId;
    },

    showFetchingMessage: function () {
        var message = S.getLocaleText("categorizedSkillsView.fetchingContentFolderMessage");
        return (
            <div className="full-height">
                {this.getCenteredMessageDisplay("full-height learner-landing-my-skills-fetching-message", message, true)}
            </div>
        );
    },

    showEmptyData: function () {
        return <SkilltronUI.util.EmptyDataView
                    displayMsg={S.getLocaleText("learnerLanding.emptyWidget.noContentAvailable")}
                    ctrCls={"empty-learner-widget-view"}
                    displayAddBtn={false}
                    iconCls="empty-learner-widget"
                    isNewIcon={true}/>
    },

    showData: function () {
        var toRender;
        if(this.props.isFullScreen && this.props.isDashboardView) {
            toRender = (
                <div className="my-skill-listing-page-view">
                    {this.checkAndDisplayProgramCategories(true)}
                    <div className={`My-new-Skills-Listing-View-ctr row ${this.doProgramCategoriesExist() ? "with-program" : ""}`}>
                        {this.renderPrograms()}
                        {this.renderSkillsUnderCurrentProgram()}
                    </div>
                </div>
            );
        }
        else if (this.props.isFullScreen) {
            toRender = (
                <div className="My-new-Skills-Listing-View-ctr row">
                    {this.checkAndDisplayProgramCategories()}
                    {this.renderPrograms(true)}
                </div>);
        } else if(this.props.isDashboardView) {
            toRender = (
                <div className="my-skill-listing-page-view">
                    {this.checkAndDisplayProgramCategories(true)}
                    <div className={`My-new-Skills-Listing-View-ctr row skill-for-dashboard ${this.doProgramCategoriesExist() ? "with-program" : ""}`}>
                        {this.renderPrograms()}
                        {this.renderSkillsUnderCurrentProgram()}
                    </div>
                </div>
            )
        }
         else {
            toRender = (
                <div className="My-new-Skills-Listing-View-ctr row">
                    {this.checkAndDisplayProgramCategories()}
                    {this.renderPrograms()}
                    {this.renderSkillsUnderCurrentProgram()}
                </div>);
        }
        return toRender;
    },

    navigateToMySkillsView: function () {
        Skilltron.app.AppHelper.navigateToUrl("/l/myskillslandingpage/1");
    },

    addSkillBtn: function () {
        var skillsWidgetConfig = this.props.user.getSkillsWidgetConfig() || {};
        var toAllowAddSkills = !skillsWidgetConfig.disableAddSkills;
        return this.props.user.toDisplayExploreTab() && toAllowAddSkills
            ? (<AppButton
                clickHandler={this.navigateToMySkillsView}
                buttonLabel={S.getLocaleText("categorizedSkillsView.addContentFoldersBtn")}
                buttonCls={"add-skill-btn"}
                key={"add-skill-btn"}
            />)
            : null;
    },

    renderFilterOptions: function (selectOptions, selectedOption) {
        
        var displayRenderer = function() {
            return <div className="filter-button">
                <AppIcon iconCls={"icon-filter"}/>
                <div className="filter-text">{S.getLocaleText("common.filterButton")}</div>
            </div>;
        }
        return <SelectControl name="" className={"sort-field-name"}
                               value={selectedOption} 
                               valueRenderer={displayRenderer} 
                               searchable={false}
                               clearable={false} options={selectOptions}
                               onChange={this.filterSkillsByEnrollmentType}/>
    },

    checkAndRenderEnrollmentTypeFilter: function () {
        var selectOptions = this.getSkillEnrollmentTypeOptions();
        if (selectOptions.length > 0 && !this.props.user.canShowContentFolderTile()) {
            var selectedOption = selectOptions.find(function (o) {
                return o.value === this.state.selectedEnrollmentTypeFilter;
            }, this);
            if(this.props.isDashboardView && this.props.isFullScreen) {
                return this.renderFilterOptions(selectOptions, selectedOption);
            }
            return (
                <div className="learner-sort-ctr" key="skill-enrollment-type-filter">
                    <AppIcon ctrCls="sort-icon" iconCls="icon-filter" isNewIcon={false}/>
                    <SelectControl className={"learner-sort-dropdown"}
                                   value={selectedOption}
                                   options={selectOptions}
                                   onChange={this.filterSkillsByEnrollmentType}
                                   searchable={false}
                                   clearable={false}/>
                </div>);
        } else {
            return null;
        }
    },

    getSkillEnrollmentTypeOptions: function () {
        var roleBasedSkills = this.getSkillsFilteredByEnrollmentType(1),
            interestBasedSkills = this.getSkillsFilteredByEnrollmentType(2),
            filterOptions = [];
        if (roleBasedSkills.length > 0 && interestBasedSkills.length > 0) {
            var skillsText = S.getLocaleText("common.skills");
            filterOptions.push({
                value: 0,
                label: "{0} {1} ({2})".format(S.getLocaleText("common.all"), skillsText, this.state.skills.length)
            });
            filterOptions.push({
                value: 1, label: "{0} ({1})".format(
                    S.getLocaleText("corpLandPageView.learnerProgressWidget.roleBasedSkills").format(skillsText), roleBasedSkills.length)
            });
            filterOptions.push({
                value: 2, label: "{0} ({1})".format(
                    S.getLocaleText("corpLandPageView.learnerProgressWidget.interestBasedSkills").format(skillsText), interestBasedSkills.length)
            });
        }
        return filterOptions;
    },

    filterSkillsByEnrollmentType: function (selectedEnrollmentTypeFilter) {
        this.setState({
            selectedEnrollmentTypeFilter: selectedEnrollmentTypeFilter.value
        }, this.determineBaseStateVariables);
    },

    getSkillsFilteredByEnrollmentType: function (enrollmentTypeFilter) {
        var me = this;
        enrollmentTypeFilter = typeof enrollmentTypeFilter !== "undefined" ? enrollmentTypeFilter : this.state.selectedEnrollmentTypeFilter;
        var filterFn = function () {
            return true;
        };
        if (enrollmentTypeFilter === 1) {
            filterFn = function (s) {
                return !s.isSelfEnrolled;
            };
        } else if (enrollmentTypeFilter === 2) {
            filterFn = function (s) {
                return s.isSelfEnrolled;
            };
        }
        return this.state.skills.filter(filterFn);
    },

    doProgramCategoriesExist: function () {
        var skills = this.getSkillsFilteredByEnrollmentType();
        var skillsWidgetConfig = this.props.user.getSkillsWidgetConfig() || {};
        var toDisableProgramCategoryColumn = skillsWidgetConfig.disableProgramCategoryColumn === true;
        var programCategoriesExist = skills.some(function (skill) {
            return skill.programCategoryId > 0;
        });
        return programCategoriesExist && !toDisableProgramCategoryColumn;
    },

    checkAndDisplayProgramCategories: function (isHorizonatalScroll = false) {
        if (!this.doProgramCategoriesExist()) {
            return "";
        }
        var skills = this.getSkillsFilteredByEnrollmentType();
        var programCategoryGroups = skills.groupBy(function (skill) {
            return skill.programCategoryId;
        });

        if (programCategoryGroups.length > 1) { // there is atleast one tangible program category
            programCategoryGroups.push({
                key: "-1",
                values: [{programCategoryName: S.getLocaleText("categorizedSkillsView.allProgramCategoryLabel")}] // All Programs
            })
        }

        programCategoryGroups.sort(function (g1, g2) {
            var programCategoryId1 = JSON.parse(g1.key), programCategoryId2 = JSON.parse(g2.key);
            return programCategoryId1 - programCategoryId2;
        });
        var iconGroup = ["skateboarder-icon", "boat", "rockclimber"];
        var toRender = programCategoryGroups.map(function (group, index) {
            var programCategoryId = JSON.parse(group.key);
            var cls = programCategoryId === this.state.selectedProgramCategoryId ? "selected" : "";
            var categoryIcon = programCategoryId !== -1 ?
                (<AppIcon isNewIcon={true} iconCls={iconGroup[index % iconGroup.length]}/>) : null;
            return (
                <div className={"program-category-name item-differentiator " + cls} key={index}
                    data-dz-unique-id={`program-category-1743702419690-${programCategoryId}-${index}`}
                     onClick={this.selectProgramCategory.bind(this, programCategoryId)}>
                    {group.values[0].programCategoryName || S.getLocaleText("categorizedSkillsView.otherProgramCategoryLabel")}
                    {categoryIcon}
                </div>);
        }, this);

        if(isHorizonatalScroll) {
            return <SkilltronUI.util.HorizontalScroller ctrCls={"Skills-Listing-View program-categories-list"}>
                <ul className={"program-categories"}>{toRender}</ul>
            </SkilltronUI.util.HorizontalScroller>
        }

        return (<div className={"col-sm-3 Skills-Listing-View"}>
            <Scrollbars>
                <ul className={"program-categories"}>{toRender}</ul>
            </Scrollbars>
        </div>);
    },

    selectProgramCategory: function (programCategoryId) {
        if (this.state.selectedProgramCategoryId !== programCategoryId) {
            var programIdToSelect = this.getFirstProgramIdUnderProgramCategory(programCategoryId);
            this.setState({
                selectedProgramCategoryId: programCategoryId,
                selectedProgramId: programIdToSelect
            });
        }
    },

    calculateProgramScore: function (skills) {
        var programScore = 0;
        skills.forEach(function (item) {
            programScore = programScore + item.skillScore;
        })
        var skillsWithProgramScore = skills.filter(function (skill) {
            return skill.skillScore > 0;
        })
        var averageProgramScore = 0;
        if (skillsWithProgramScore.length > 0) {
            averageProgramScore = (programScore / skillsWithProgramScore.length);
            averageProgramScore = averageProgramScore > 100 ? 100 : averageProgramScore;
        }
        return averageProgramScore;
    },

    renderPrograms: function (withSkills) {
        var me = this;
        var skillsUnderCurrentProgramCategory = this.getSkillsFilteredByEnrollmentType();
        if (this.doProgramCategoriesExist() && this.state.selectedProgramCategoryId >= 0) { // -1 is all skills
            skillsUnderCurrentProgramCategory = skillsUnderCurrentProgramCategory.filter(function (skill) {
                return skill.programCategoryId === this.state.selectedProgramCategoryId;
            }, this);
        }
        var programGroups = skillsUnderCurrentProgramCategory.groupBy(function (skill) {
            return skill.programName;
        });

        var widgetConfig = this.props.user.getSkillsWidgetConfig() || {};
        if (widgetConfig.sortOrder === "score") {
            programGroups.sort(function (g1, g2) {
                var programScore1 = me.calculateProgramScore(g1.values),
                    programScore2 = me.calculateProgramScore(g2.values);
                return programScore1 < programScore2 ? -1 : (programScore1 > programScore2 ? 1 : 0);
            });
        } else {
            programGroups.sort(function (g1, g2) {
                var programName1 = JSON.parse(g1.key).toLowerCase(), programName2 = JSON.parse(g2.key).toLowerCase();
                return programName1 < programName2 ? -1 : (programName1 > programName2 ? 1 : 0);
            });
        }

        var toRender = programGroups.map(function (group, index) {
            var programId = group.values[0].programId, renderDescription = null, programName = JSON.parse(group.key);
            var cls = programId === (!withSkills && this.state.selectedProgramId) ? "selected" : "",
                onProgramSelection = this.selectProgram.bind(this, programId);
            var showProgramScore = this.props.user.canShowProgramScore();
            var programScore = showProgramScore ? this.calculateProgramScore(group.values) : 0;
            if (withSkills === true && this.doProgramCategoriesExist()) {
                cls = "not-clickable";
                onProgramSelection = Utils.emptyFn;
            }
            if (group.values[0].programDescription) {
                renderDescription = (
                    <div className={"description-tooltip-ctr"}>
                        <div className="description-trigger-ctr">
                            <AppIcon iconCls={"icon-info"} ctrCls={"item-image show-loading-placeholder"}/>
                        </div>
                        <div className="program-description" data-dz-unique-id={`program-description-1743702419680-${group.values[0].programId}`}>
                            {group.values[0].programDescription}
                        </div>
                    </div>);
            }
            var programToRender = (
                <div className={"program-name-ctr item-differentiator " + cls} key={"program-name-" + index} data-dz-unique-id={`program-1743654608169-${group.values[0].programId}`}>
                    <div className={"program-name "} key={group.values[0].programId}
                         onClick={onProgramSelection}
                         data-dz-unique-id={`program-name-1743654608160-${group.values[0].programId}`}>
                        {programName}
                    </div>
                    {showProgramScore && programScore > 0 ? <div className="program-score">
                        <SkilltronUI.util.ProgressDisplayElement setCompletionAccents={true}
                                                                 animationDuration={1400}
                                                                 key={group.values[0].programId}
                                                                 progressElementType="Circle" height={35}
                                                                 setPercentageValue={false}
                                                                 width={35} strokeWidth={10}
                                                                 textValue={Math.round(programScore)}
                                                                 value={Math.round(programScore)}
                                                                 identifier={"program-score-{0}".format(group.values[0].programId)}/>
                    </div> : ""}
                    {renderDescription}
                </div>);
            if (withSkills === true) {
                programToRender = (
                    <div className={"program-with-skills-ctr"} key={"program-with-skills-" + index}>
                        {programToRender}
                        {this.renderSkillsUnderCurrentProgram(programId)}
                    </div>
                );
            }
            return programToRender;
        }, this);

        var ctrCls = withSkills === true ? (this.doProgramCategoriesExist() ? "col-sm-9" : "col-sm-12") : "col-sm-3";
        if(this.props.isDashboardView)
            ctrCls += " programs-listing ";
        
        return (
            <div className={"Skills-Listing-View " + ctrCls}>
                <Scrollbars>
                    <ul className={"programs"}>{toRender}</ul>
                </Scrollbars>
            </div>);
    },

    selectProgram: function (programId) {
        if (this.state.selectedProgramId !== programId) {
            this.setState({
                selectedProgramId: programId,
                isLoading: true
            }, function () {
                this.setState({
                    isLoading: false // Re-render skills to check and render Next button in HorizontalScroller
                })
            });
        }
    },

    renderSkillsUnderCurrentProgram: function (specificProgramId) {
        specificProgramId = specificProgramId || this.state.selectedProgramId;
        var skills = this.getSkillsFilteredByEnrollmentType();
        var skillToRender = skills.filter(function (skill) {
            return skill.programId === specificProgramId;
        }, this);

        var widgetConfig = this.props.user.getSkillsWidgetConfig() || {};
        if (widgetConfig.sortOrder === "score") {
            skillToRender.sort(function (s1, s2) { // Order skills based on skill score
                return s1.skillScore < s2.skillScore ? -1 : (s1.skillScore > s2.skillScore ? 1 : 0);
            });
        } else {
            skillToRender.sort(function (s1, s2) { // Order skills alphabetically before rendering
                return s1.name < s2.name ? -1 : (s1.name > s2.name ? 1 : 0);
            });
        }

        var toRender = skillToRender.map(function (skill) {
            return <SkilltronUI.view.corporate.skills.CategorizedSkillItem skill={skill} key={skill.skillId}
                                                                           user={this.props.user}/>;
        }, this);

        var ctrCls = "", scrollerkey;
        if (this.props.isFullScreen) {
            ctrCls = "col-sm-12";
            scrollerkey = this.state.selectedProgramCategoryId;
        } else {
            ctrCls = this.doProgramCategoriesExist() ? "col-sm-6" : "col-sm-9";
            scrollerkey = this.state.selectedProgramId;
        }

        var toRenderTile;

        if(this.props.isDashboardView && this.props.isFullScreen) {
            toRenderTile = <Scrollbars key={scrollerkey}>
                            <ul className={"skills"}>{toRender}</ul>
                        </Scrollbars>
            
        }
        else {
            toRenderTile = <SkilltronUI.util.HorizontalScroller key={scrollerkey} isLoading={this.state.isLoading}>
                                <ul className={"skills"}>{toRender}</ul>
                            </SkilltronUI.util.HorizontalScroller>
        }
        if(this.props.isDashboardView){
            ctrCls += " skills-under-program "
        }
        return (
            <div className={"{0} Skills-Listing-View".format(ctrCls)}>
                {toRenderTile}
            </div>);
    }

});

SkilltronUI.view.corporate.skills.CategorizedSkillsListingView = withUniqueId(CategorizedSkillsListingView, "categorized-skills-listing-view-1743654395557")