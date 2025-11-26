import CorpSkillsView from "./CorpSkillsView";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.skills");

SkilltronUI.view.skills.SkillsView = React.createClass({
    mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    // , SkilltronUI.mixin.UIStateMixin
    _isMounted: false,
    propTypes: {
        user: React.PropTypes.object.isRequired,
        userContext: React.PropTypes.number,
        viewState: React.PropTypes.number,
        subjectId: React.PropTypes.number, // SkillId or CourseId to Edit
        programId: React.PropTypes.number.isRequired,
        programName: React.PropTypes.string,
        includeProgramNameOnSkills: React.PropTypes.bool,
        isProgramEditable:React.PropTypes.bool,
        programCategoryId: React.PropTypes.number,        
    },

    getDefaultProps: function () {
        return {
            viewState: 1,
            ctrCls: "",
            programName: "",
            includeProgramNameOnSkills: false,
            isProgramEditable:false,
            programCategoryId: 0
        };
    },

    getInitialState: function () {
        return {
            viewState: this.props.viewState, // 1 - Skills Listing, 2 - Add Skill / Enrol for a skill, 3 - Skill Analytics , 4 - skill edit
            skills: [],
            subjectInfo: null, // Skill or Course info (used for Add / Edit)
            skillLevelAnalytics: null,
            notifications: [],
            desktopScroller: null,
            programCategories: [],   //Will Store Available Program Categories.
            skillListingType: {
                value:"all",
                label:"{0} {1}".format(S.getLocaleText("common.all"),S.getLocaleText("common.skills"))
            }
        };
    },

    componentDidMount: function () {
        if (this.state.viewState !== 1 && this.state.viewState !== 4) {
            this.setState({
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
            });
            return;
        }

        var that = this,
            subjectModelClass = this.props.user.getSubjectModelClass(); // Subject represents a Skill or Course entity
        if (this.state.viewState === 4) {
            var subjectInfoMethodName = this.props.user.getSubjectInfoMethodName();
            var getSkillDetail = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl("{0}/{1}".format(subjectInfoMethodName, this.props.subjectId)),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                callback: function (responseText) {
                    var subjectData = JSON.parse(responseText);
                    var subjectInfo = new subjectModelClass(subjectData);

                    that.setState({
                        loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        subjectInfo: subjectInfo
                    });
                }
            });
            getSkillDetail.submitRequest();
        }
        else {
            if(this.props.user.isK12Segment()){
                var apiToCall = "{0}/{1}".format(
                    this.props.user.getSubjectsMethodName(this.props.userContext), this.props.programId);
                var getSkillsOperation = new Heuristix.AjaxCaller({
                serviceUrl: Skilltron.app.AppHelper.getServerUrl(apiToCall),
                callType: Heuristix.AjaxCaller.MethodTypes.GET,
                isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
                userName: this.props.user.userName,
                callback: function (responseText) {
                    var subjectsData = JSON.parse(responseText), subjects = [];
                    subjectsData.forEach(function (subjectData) {
                        subjects.push(new subjectModelClass(subjectData));
                    });
                    that.setState({
                        loadingState: subjects.length === 0 ?
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY :
                            SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                        skills: subjects
                    });
                }
            });
            getSkillsOperation.submitRequest();
            }else{
                this.setState({
                    loadingState:SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE
                }); //Setting this state will trigger CorpSkillsView component to Render
                return;
            }

        }

        var getAllCategoryIds = new Heuristix.AjaxCaller({
            serviceUrl: Skilltron.app.AppHelper.getServerUrl("api/program/getAvailableProgramCategories"),
            callType: Heuristix.AjaxCaller.MethodTypes.GET,
            isOfflineEnabled: Skilltron.app.AppHelper.allowOfflineAccess(),
            userName: this.props.user.userName,
            callback: function (data) {
                var allCategoryIds = JSON.parse(data);
                if (allCategoryIds.length > 0) {
                    var newCategoryList = Object.assign([], allCategoryIds);
                    that.setState({
                        programCategories: newCategoryList
                    });
                }
            }
        });
        getAllCategoryIds.submitRequest(); // Update new categories to state.allCategory
    },

    // componentWillUnmount: function () {
    //     if (this.state.desktopScroller) {
    //         this.state.desktopScroller.destroy();
    //     }
    // },

    showFetchingMessage: function () {
        var msg = "";
        if (this.props.user.isK12Segment()) {
            msg = this.state.viewState === 4 ? S.getLocaleText("coursesView.listing.courseInfoFetchInProgress") :
                S.getLocaleText("coursesView.listing.fetchInProgress");
        } else {
            msg = this.state.viewState === 4 ? S.getLocaleText("skillsView.listing.skillInfoFetchInProgress") :
                S.getLocaleText("skillsView.listing.fetchInProgress");
        }
        return (
            <SkilltronUI.util.EmptyDataView ctrCls={"skill-empty-view " + this.props.ctrCls}
                                            iconCls={"icon-skill-loading"}
                                            displayMsg={msg}/>);
    },

    showEmptyData: function () {
        var toRender;
        if (this.isTrainerContext()) {
            if (this.state.viewState === 1) {
                var emptyMessageTypeName = this.props.user.isK12Segment() ?
                    S.getLocaleText("coursesView.listing.emptyMessageTypeName") :
                    S.getLocaleText("skillsView.listing.emptyMessageTypeName");
                if(this.props.user.isK12Segment()){
                    toRender = (
                        <SkilltronUI.util.EmptyDataView ctrCls={"skill-empty-view " + this.props.ctrCls}
                                                        iconCls={"icon-skill-loading"}
                                                        displayType={emptyMessageTypeName}
                                                        displayAddBtn={this.props.user.canAddSubjects()}
                                                        onAdd={this.getAddNewAction()}/>);
                }else{
                    toRender=this.renderCorpEmptySkillsView();
                }

            } else if (this.state.viewState === 2) {
                toRender = this.showCreationScreen();
            }
        } else {
            var msg = this.props.user.isK12Segment() ?
                S.getLocaleText("coursesView.listing.noCoursesAssigned") :
                S.getLocaleText("skillsView.listing.noSkillsAssigned");
            toRender = (
                <SkilltronUI.util.EmptyDataView ctrCls={"skill-empty-view " + this.props.ctrCls}
                                                iconCls="icon-skill-loading"
                                                displayMsg={msg}/>);
        }
        return toRender;
    },

    showData: function () {
        var toRender;
        switch (this.state.viewState) {
            case 1:
                // Render Logic for Skills Listing here
                /* For Learner / SM, there are several scenarios to test on UI

                     PC - 1 skill (should show 3 blank boxes)
                     PC - 2 skills (should show 2 blank boxes)
                     PC - 3 skills (should show 1 blank box)
                     PC - 4 skills
                     PC - 5 skills (should fit on the screen with 1 empty box without scroll)
                     PC - 6 skills (should fit on the screen without scroll)
                     PC - 7 skills (should show 6 skills on the page and should have 1 blank box after scroll next to the 7th skill


                     Mobile - 1 skill (should show 1 blank box)
                     Mobile - 2 skills (should show in one screen)
                     Mobile - 3 or more skills (should show 2.5 skills on one screen)

                */
                var heading, headingCls = "", listCls = "", ctrCls = this.props.ctrCls;
                var addNewActionButtonCls = "floating-action-button",
                    canAddSkills = this.props.user.canAddSubjects(),
                    isMobileDevice = Heuristix.support.isTablet() || Heuristix.support.isMobilePhone();
                if (this.isTrainerContext()) {
                    addNewActionButtonCls += (!canAddSkills || isMobileDevice) ? " hide" : "";
                }
                else {
                    addNewActionButtonCls += " hide"; // Enroll for Skill button is not currently implemented
                }

                if (this.props.user.isK12Segment()) {
                    // Render Logic for K12 Segment users
                    var skills = [];        // to Store skills
                    headingCls = "hide";
                    listCls = "course-list";
                    ctrCls += " courses-view";
                    heading = this.props.programName ?
                        S.getLocaleText("coursesView.listing.headingWithProgramName").format(this.props.programName) :
                        S.getLocaleText("coursesView.listing.heading");

                    this.state.skills.forEach(function (skillData, i) {
                        var isCourseEditable = skillData.isUserEnrolmentAllowed() || this.props.user.canAddSubjects();
                        skills.push(<SkilltronUI.view.courses.CourseListing key={skillData.courseId}
                                                                            courseData={skillData}
                                                                            programId={this.props.programId}
                                                                            editable={isCourseEditable}
                                                                            userContext={this.props.userContext}/>);
                    }, this);
                    toRender = (
                        <div className={"row full-height " + ctrCls}>
                            <div className={"col-xs-12 panel-header text-uppercase hidden-xs "}>
                                <div className="panel-header-text">
                                    <AppIcon ctrCls="panel-head-icon" iconCls="icon-skill-loading"/>
                                    {heading}
                                </div>
                            </div>
                            <div className={"skill-panel-container skill-panel-ctr position-relative"}
                                 ref={"skillListingCtr"}>
                                <ul ref={"skillslist"} className={"skill-list {0}".format(listCls)}>
                                    {skills}
                                </ul>
                                <AppButton buttonCls={addNewActionButtonCls} buttonIconCls={"icon-add2"}
                                           clickHandler={this.getAddNewAction()}/>
                            </div>
                        </div>
                    );
                } else {
                    heading = this.props.programName ?
                        S.getLocaleText("skillsView.listing.headingWithProgramName").format(this.props.programName) :
                        S.getLocaleText("skillsView.listing.heading");
                    listCls = "course-list"; // Same
                    ctrCls += " courses-view"; // Same
                    var filteredSkills=this.getSkillsForCurrentType();

                    var skillsGroupedByProgramCategory = filteredSkills.groupBy(function (item) {
                        return item.programCategoryId;
                    });
                    var goToJourneyButton = "";
                    if (Skilltron.model.User.isLearner(this.props.userContext)) {
                        goToJourneyButton = (
                            <AppButton buttonCls="learner-journey" buttonIconCls="icon-analytics"
                                       buttonLabel={S.getLocaleText("skillsView.listing.myJourneysButton")} clickHandler={this.openJourneyListing}/>
                        );
                    }

                    // var categorizedSkillListing = [], categorizedSkillListingWithoutImage = [];
                    // var pageContent = [];
                    var skillListingWithImage=[], skillListingWithoutImage=[];
                    skillsGroupedByProgramCategory.forEach(function (skillGroup) {
                        var currentProgramCategoryId = parseInt(skillGroup.key);
                        // var programCategory = this.state.programCategories.find(function (category) {
                        //     return category.categoryId === currentProgramCategoryId;
                        // });
                        // if (programCategory && skillGroup.values.length > 0) {
                        //     pageContent.push(
                        //         <div className="program-category-header-text" key={'title' + currentProgramCategoryId}>
                        //             {"{0} {1}".format(programCategory.categoryName, S.getLocaleText("common.skills"))}
                        //         </div>);
                        // }

                        var me = this;

                        skillGroup.values.forEach(function (item, i) {
                            if (item.imageUrl){
                                skillListingWithImage.push( <SkilltronUI.view.skills.CorporateTrainerSkillItem key={item.skillId}
                                    skillData={item}
                                    programId={me.props.programId}
                                    editable={me.props.user.canAddSubjects()}
                                    userContext={me.props.userContext}
                                    onSkillDeletion={me.deleteSkill}
                                    />);
                            }else{
                                skillListingWithoutImage.push( <SkilltronUI.view.skills.CorporateTrainerSkillItem key={item.skillId}
                                    skillData={item}
                                    programId={me.props.programId}
                                    editable={me.props.user.canAddSubjects()}
                                    userContext={me.props.userContext}
                                    onSkillDeletion={me.deleteSkill}
                                    />);
                            }


                            // if (item.imageUrl) {
                            //     categorizedSkillListing.push(
                            //         // <SkilltronUI.view.skills.SkillListing key={item.skillId}
                            //         //                                       skillData={item}
                            //         //                                       programId={me.props.programId}
                            //         //                                       editable={me.props.user.canAddSubjects()}
                            //         //                                       userContext={me.props.userContext}
                            //         //                                       onSkillDeletion={me.deleteSkill}
                            //         //                                       includeProgramNameOnSkills={me.props.includeProgramNameOnSkills}/>

                            //         <SkilltronUI.view.skills.CorporateTrainerSkillListing key={item.skillId}
                            //                                               skillData={item}
                            //                                               programId={me.props.programId}
                            //                                               editable={me.props.user.canAddSubjects()}
                            //                                               userContext={me.props.userContext}
                            //                                               onSkillDeletion={me.deleteSkill}
                            //                                               />
                            //     );
                            // }
                            // else {
                            //     categorizedSkillListingWithoutImage.push(
                            //         // <SkilltronUI.view.skills.SkillListing key={item.skillId}
                            //         //                                       skillData={item}
                            //         //                                       programId={me.props.programId}
                            //         //                                       editable={me.props.user.canAddSubjects()}
                            //         //                                       userContext={me.props.userContext}
                            //         //                                       onSkillDeletion={me.deleteSkill}
                            //         //                                       includeProgramNameOnSkills={me.props.includeProgramNameOnSkills}/>
                            //         <SkilltronUI.view.skills.CorporateTrainerSkillListing key={item.skillId}
                            //                                               skillData={item}
                            //                                               programId={me.props.programId}
                            //                                               editable={me.props.user.canAddSubjects()}
                            //                                               userContext={me.props.userContext}
                            //                                               onSkillDeletion={me.deleteSkill}
                            //                                               />
                            //     );
                            //     if (categorizedSkillListingWithoutImage.length === 2) {
                            //         categorizedSkillListing.push(
                            //             <div key={"skills-ctr-" + i} className="skill-without-image-container">
                            //                 {categorizedSkillListingWithoutImage}
                            //             </div>);
                            //         categorizedSkillListingWithoutImage = [];
                            //     }
                            // }
                            // if (me.state.skills.length === (i + 1) && categorizedSkillListingWithoutImage.length !== 0) {
                            //     categorizedSkillListing.push(
                            //         <div key={"skills-ctr-" + me.state.skills.length}
                            //              className="skill-without-image-container">
                            //             {categorizedSkillListingWithoutImage}
                            //         </div>);
                            //     categorizedSkillListingWithoutImage = [];
                            // }
                        });
                        // pageContent.push(
                        //     <ul ref="skillslist" className={"skill-list"}
                        //         key={'corp-skill-list' + currentProgramCategoryId}>
                        //         {categorizedSkillListing}
                        //     </ul>);
                        // categorizedSkillListing = [];
                        // categorizedSkillListingWithoutImage = [];
                    }, this);

                    var corpView=(
                        <CorpSkillsView
                        user={this.props.user}
                        userContext={this.props.userContext}
                        deleteSkill={this.deleteSkill}
                        enterSkillAddition={this.enterSkillAddition}
                        programId={this.props.programId}
                        programName={this.props.programName}
                        breadCrumbRenderer={this.props.breadCrumbRenderer}
                        isProgramEditable={this.props.isProgramEditable}
                        />
                    )

                    toRender=corpView;
                }
                break;
            case 2:
                // Render Logic for Adding / Enrolling for a skill here
                if (this.isTrainerContext()) {
                    toRender = this.showCreationScreen();
                } else {
                    toRender = this.getCenteredMessageDisplay("full-height position-relative " + this.props.ctrCls,
                        S.getLocaleText("skillsView.creation.selfEnrollmentNoAvailability"));
                }
                break;
            case 3:
                // Render Logic for Skill Analytics here
                toRender =
                    <SkilltronUI.view.skills.SkillLevelAnalyticsDisplay ctrCls={this.props.ctrCls}
                                                                        analyticsData={this.state.skillLevelAnalytics}/>;
                break;
            case 4:
                // Render Logic for Skill Edit here
                if (this.isTrainerContext()) {
                    toRender = this.showCreationScreen();
                } else {
                    toRender = this.getCenteredMessageDisplay("full-height position-relative " + this.props.ctrCls,
                        S.getLocaleText("skillsView.analytics.editSkillNoAvailability"));
                }
                break;
            default:
                // Default Render Logic for failover
                break;
        }
        // this._isMounted = false;
        // this.resetUIStateFlag();
        return (
            toRender
        );
    },


    renderCorpEmptySkillsView:function(){
        var canCreateSkill=this.props.user.canAddSubjects();
        return (
            <div className="corp-empty-view empty-skills-view">
                <div className="panel-header-text">
                    {this.props.breadCrumbRenderer()}
                </div>
                <div className="corp-empty-content">
                    <AppIcon iconCls={"corp-empty-skills"}
                                         ctrCls={"corp-empty-icon empty-skills-icon show-loading-placeholder"}/>
                    <div className="corp-not-created-msg skill-not-created-msg msg">{"You have not created any {0}".format(S.getLocaleText("common.skill"))}</div>
                    {canCreateSkill ? <AppButton buttonCls="new-btn create-new corp-empty-add-new" clickHandler={this.enterSkillAddition} buttonLabel={"Create new {0}".format(S.getLocaleText("common.skill"))} /> : "" }
                </div>
            </div>
        );
    },

    selectSkillType: function (selectedSkill) {
        this.setState({
            skillListingType: selectedSkill
        })
    },


    getDropdownValue:function(dropDownOptions){
        var currentOption=this.state.skillListingType;

        var optionInDropdown=dropDownOptions.find(function(option){
            return option.value===currentOption.value
        });
        if(currentOption.count!==optionInDropdown.count){
            return optionInDropdown;
        }else{
            return currentOption;
        }

    },

    getDropdownOptions:function(){
        var skillListingTypes = [
            {
                value: "all",
                label:"{0} {1}".format(S.getLocaleText("common.all"),S.getLocaleText("common.skills"))
            },
            {
                value: "me",
                label: "Created By Me"
            },
            {
                value: "others",
                label: "Created By Others"
            }
        ];

        this.setCountForOptions(skillListingTypes);

        return skillListingTypes;

    },

    setCountForOptions:function(options){
        options.forEach(function(option){
            switch(option.value){
                case "all":
                    option.count=this.getCountForType("all");
                    option.label="{0} ({1})".format(option.label, option.count);
                    break;
                case "me":
                    option.count=this.getCountForType("me");
                    option.label="{0} ({1})".format(option.label, option.count);
                    break;
                case "others":
                    option.count=this.getCountForType("others");
                    option.label="{0} ({1})".format(option.label, option.count);
                    break;
            }
            if(option.count===0){
                option.disabled=true;
            }
        },this);
    },

    getSkillsOfType:function(type){
        if(type==="all"){
            return this.state.skills;
        }else if(type==="me"){
            var mySkills=this.state.skills.filter(function(skill){
                 return skill.authorUserId === this.props.user.userId;
            },this);
            return mySkills;
        }else{
            var othersSkills= this.state.skills.filter(function (skill) {
                return skill.authorUserId !== this.props.user.userId;
            }, this);
            return othersSkills;
        }
    },

    getSkillsForCurrentType: function () {
        if (this.state.skillListingType.value === "all") {
            return this.getSkillsOfType("all");
        } else if (this.state.skillListingType.value === "me") {
            return this.getSkillsOfType("me");
        } else {
            return this.getSkillsOfType("others");
        }
    },

    getCountForType:function(type){
        return this.getSkillsOfType(type).length;
    },

    deleteSkill: function (skillToDelete) {
        var skills = this.state.skills;
        var deletedSkill = skills.findAndRemove(function (skill) {
            return skill.skillId === skillToDelete.skillId;
        });
        if (deletedSkill) {
            this.setState({
                skills: skills,
                loadingState:skills.length>0 ? SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE : SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_BUT_EMPTY
            });
        }
    },

    // getScrollState: function () {
    //     var listElement = this.refs.skillslist;
    //     this._isMounted = false;
    //     if (typeof listElement !== 'undefined')
    //         Skilltron.app.AppHelper.persistUIState(this.props.uiStateId, {
    //             x: listElement.scrollLeft,
    //             y: listElement.scrollTop
    //         });
    // },

    // setScrollState: function (scrollState) {
    //     var listElement = this.refs.skillslist;
    //     if (typeof listElement !== 'undefined' && !this._isMounted) {
    //         listElement.scrollTop = scrollState.y;
    //         this._isMounted = true;
    //         if (this.state.desktopScroller) {
    //             var scroller = this.state.desktopScroller;
    //             scroller.updateScrollerPositionByPixel(scrollState.y);
    //         }
    //     }
    // },

    getAddNewAction: function () {
        return this.isTrainerContext() ? this.enterSkillAddition : this.enterSkillEnrollment
    },

    isTrainerContext: function () {
        return (this.props.userContext === Skilltron.app.AppHelper.UserContexts.SKILLMASTER ||
            this.props.userContext === Skilltron.app.AppHelper.UserContexts.TEACHER);
    },

    // // DONT REMOVE THIS - UNCOMMENT below code to replace app scroller with OOTB browser-scrollbar
    // componentDidUpdate: function () {
    //     if (Skilltron.app.AppHelper.isWindows() && !this.state.showManagerReporteeView && this.state.viewState === 1 && this.state.skills.length > 0) {
    //         var listingEl = this.refs.skillListingCtr;
    //         if (!this.state.desktopScroller) {
    //             var desktopScroller = new Skilltron.util.Scroller(listingEl);
    //             this.resetUIStateFlag();
    //             this.setState({
    //                 desktopScroller: desktopScroller
    //             }, function () {
    //                 desktopScroller.render();
    //             });
    //         }
    //     }
    // },

    backToListing: function () {
        var landingUrl = this.props.user.getProgramLandingPageUrl(this.props.programId);
        Skilltron.app.AppHelper.navigateToUrl(landingUrl);
    },

    enterSkillAddition: function () {
        if (this.props.user.isK12Segment()) {
            Skilltron.app.AppHelper.navigateToUrl("/programs/{0}/{1}/course/add".format(this.props.programId, this.props.programCategoryId));
        } else {
            Skilltron.app.AppHelper.navigateToUrl("/programs/{0}/{1}/skill/add".format(this.props.programId, this.props.programCategoryId));
        }
    },

    enterSkillEnrollment: function () {
        this.setState({
            viewState: 2
        });
    },

    showCreationScreen: function () {
        var subjectToCreateOrEdit;
        if (this.state.viewState === 2) {
            var subjectModelClass = this.props.user.getSubjectModelClass(); // Subject represents Skill or Course
            subjectToCreateOrEdit = new subjectModelClass();
            subjectToCreateOrEdit.setImageUrl(""); // User will need to select the image using a selector
        } else {
            subjectToCreateOrEdit = this.state.subjectInfo;
        }

        var toRender;
        if (this.props.user.isK12Segment()) {
            toRender = (
                <SkilltronUI.view.courses.CourseCreationHelper ctrCls={this.props.ctrCls}
                                                               programId={this.props.programId}
                                                               userContext={this.props.userContext}
                                                               courseData={subjectToCreateOrEdit} user={this.props.user}
                                                               onCreate={this.addSkillToList}
                                                               onCancel={this.backToListing}/>);
        } else {
            toRender = (
                <SkilltronUI.view.skill.SkillCreationHelper ctrCls={this.props.ctrCls}
                                                            programId={this.props.programId}
                                                            programCategoryId={this.props.programCategoryId}
                                                            userContext={this.props.userContext}
                                                            skillData={subjectToCreateOrEdit} user={this.props.user}
                                                            onCreate={this.addSkillToList}/>);
        }
        return toRender;
    },

    addSkillToList: function (createdSubject) {
        var encodedSearchText = sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_TEXT);
        var trainerSearchResultViewMode = JSON.parse(sessionStorage.getItem(Skilltron.app.AppHelper.BrowserStorageItems.TRAINER_SEARCH_RESULT_VIEW_MODE));
        if (trainerSearchResultViewMode === 3) {
            Skilltron.app.AppHelper.fire("corporateflow:toRefreshTrainerSearchResult", null);
            var landingUrl = "/s/search/{0}".format(encodedSearchText);
            Skilltron.app.AppHelper.navigateToUrl(landingUrl);
        }
        else {
            var subjectModelClass = this.props.user.getSubjectModelClass(); // Subject represents Skill or Course
            var skills = this.state.skills;
            skills.push(new subjectModelClass(createdSubject));

            this.setState({
                viewState: 1,
                loadingState: SkilltronUI.mixin.DataFetchAndDisplayMixin.DataLoadingStates.FETCHED_AND_AVAILABLE,
                skills: skills
            }, function () {
                // Is this okay, UI already is rendered here as expected and again we navigate
                var landingUrl = this.props.user.getProgramLandingPageUrl(this.props.programId);
                Skilltron.app.AppHelper.navigateToUrl(landingUrl);
            });
        }
    },

    openJourneyListing: function () {
        Skilltron.app.AppHelper.navigateToUrl("/journey/yourJourney");
    }
});
